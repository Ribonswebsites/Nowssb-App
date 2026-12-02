/// Server economy. Balances change only on the server: Cloudflare Pages
/// Functions at https://nowssb.com/api/economy/<action> (Firebase stays on
/// the free Spark plan — Auth + Firestore + rules, no Cloud Functions).
library;

import '../../data/app_control.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:math';
import '../progress/progress_center.dart';
import 'coin_collect.dart' show PendingCoins;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/firebase.dart';

class EconomyException implements Exception {
  EconomyException(this.message, {this.code, this.extra = const {}});
  final String message;
  final String? code;
  final Map<String, dynamic> extra;
  @override
  String toString() => message;
}

class EconomyApi {
  EconomyApi._();

  /// The Pages Function router (functions/api/economy/[action].js).
  static const base = 'https://nowssb.com/api/economy/';

  /// True after a 501: the server is waiting for its Firebase service
  /// account in Cloudflare. The app shows a calm "switching on" state.
  static final ValueNotifier<bool> switchingOn = ValueNotifier(false);

  static const switchingOnMessage =
      'Coins are switching on. Nothing was lost — your coins start counting as soon as it is live.';

  static Future<String> installId() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('nwsb_install_id');
    if (saved != null && saved.isNotEmpty) return saved;
    final next = '${DateTime.now().microsecondsSinceEpoch}${Random.secure().nextInt(1 << 32)}';
    await prefs.setString('nwsb_install_id', next);
    return next;
  }

  /// POST an action with the signed-in user's Firebase ID token.
  /// Tests answer server actions here instead of the network.
  @visibleForTesting
  static Future<Map<String, dynamic>> Function(String name, Map<String, dynamic> data)? debugHandler;

  /// Identity of the test fake in use (0 for the real server), so caches
  /// keyed on answers never mix two fakes.
  static int get fakeId => debugHandler == null ? 0 : identityHashCode(debugHandler);

  /// Told after every answered call (the views' cache drops what a change
  /// such as a payout or a claim may have made stale).
  static void Function(String name)? onAnswered;

  static Future<Map<String, dynamic>> call(String name, [Map<String, dynamic>? data]) async {
    final fake = debugHandler;
    if (fake != null) {
      final r = await fake(name, data ?? const {});
      onAnswered?.call(name);
      return r;
    }
    if (!NwsbFirebase.ready) {
      throw EconomyException("Can't reach NowssB right now. Check your connection and try again.");
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw EconomyException('Sign in first. Coins and payouts stay on your account.', code: 'unauthenticated');
    }
    // Admin console blocks, restrictions and feature flags (data/app_control.dart).
    final stop = AppControl.instance.blockForEconomy(name);
    if (stop != null) throw EconomyException(stop, code: 'restricted');
    http.Response res;
    try {
      final token = await user.getIdToken();
      res = await http
          .post(
            Uri.parse('$base$name'),
            headers: {'Content-Type': 'application/json', 'Authorization': 'Bearer $token'},
            body: jsonEncode(data ?? const {}),
          )
          .timeout(const Duration(seconds: 30));
    } on TimeoutException {
      throw EconomyException('The network is slow. Nothing was lost — try again.', code: 'timeout');
    } catch (_) {
      throw EconomyException('You look offline. Nothing was lost — try again.', code: 'offline');
    }
    Map<String, dynamic> body = const {};
    try {
      final decoded = jsonDecode(res.body);
      if (decoded is Map) body = decoded.map((k, v) => MapEntry(k.toString(), v));
    } catch (_) {}
    if (res.statusCode == 501) {
      switchingOn.value = true;
      throw EconomyException(switchingOnMessage, code: 'not-configured');
    }
    if (res.statusCode >= 200 && res.statusCode < 300) {
      if (switchingOn.value) switchingOn.value = false;
      EconomyMirror.instance._afterAction(name, body, data);
      onAnswered?.call(name);
      return body;
    }
    final code = '${body['code'] ?? ''}';
    final message = '${body['error'] ?? ''}';
    if (res.statusCode == 401) throw EconomyException('Sign in again to continue.', code: 'unauthenticated');
    if (res.statusCode >= 500 || message.isEmpty) {
      throw EconomyException('That did not go through. Try again.', code: code.isEmpty ? 'internal' : code);
    }
    throw EconomyException(message, code: code.isEmpty ? 'failed-precondition' : code, extra: body);
  }

  /// The server is not switched on yet (Cloudflare is missing its key).
  static bool isMissing(EconomyException e) => e.code == 'not-configured';

  /// Today's login coins (server streak). 0 when already claimed.
  static Future<int> claimToday() async {
    final result = await call('claimDailyLogin');
    return (result['coins'] as num?)?.toInt() ?? 0;
  }

  /// Everything the program pages show, in one read.
  static Future<Map<String, dynamic>> summary() async {
    await call('summary');
    return EconomyMirror.instance.summary;
  }

  /// Published odds, ladders and caps — readable before sign-in.
  static Future<Map<String, dynamic>> publicConfig() async {
    try {
      final res = await http.get(Uri.parse('${base}config')).timeout(const Duration(seconds: 20));
      final decoded = jsonDecode(res.body);
      if (decoded is Map && decoded['config'] is Map) {
        return (decoded['config'] as Map).map((k, v) => MapEntry(k.toString(), v));
      }
    } catch (_) {}
    return const {};
  }
}

class EconomyMirror extends ChangeNotifier {
  EconomyMirror._();
  static final instance = EconomyMirror._();

  int coins = 0;
  int cash = 0;
  String plan = 'Free';
  int streak = 0;
  int freezesLeft = 2;
  int practice = 0;
  int playerOpens = 0;
  int purchases = 0;
  int practiceCredits = 0;
  String code = '';
  String referredBy = '';
  String circleTier = 'Member';
  int paidReferrals = 0;
  int unitsSold = 0;
  String sellerTier = 'Seller';
  int wordsSold = 0;
  int nextSellerTarget = 100;

  /// People appointed under you (sellerStats/main.teamCount, server-written
  /// when an appointment is accepted).
  int teamCount = 0;
  int subUntil = 0;
  int lifetimeCents = 0;
  bool subscriptionActive = false;
  bool hasSeenEarn = false;
  int unread = 0;
  String upi = '';
  String country = '';
  String payoutRail = '';
  int partnerPoints = 0;
  String partnerPerk = '';
  bool loginToday = false;
  bool scratchToday = false;
  bool capsReady = false;
  bool live = false;
  String? uid;
  int _serverCoins = 0;

  /// Coins shown on top of the last server balance, while a Collect is
  /// still being written. The wallet watch must not wipe these or the
  /// pill jumps back until the write lands.
  int _pendingCredit = 0;

  /// Last `summary` from the server (program pages read from it).
  Map<String, dynamic> summary = const {};
  int partnerPending = 0;
  int holds = 0;
  int freezes = 0;
  int restores = 0;

  StreamSubscription<User?>? _auth;
  final List<StreamSubscription<dynamic>> _docs = [];

  /// Show [delta] coins right away (Collect). A later wallet snapshot
  /// that has already counted them clears the pending amount.
  void creditLocal(int delta) {
    if (delta == 0) return;
    _pendingCredit = (_pendingCredit + delta).clamp(0, 1 << 30);
    _applyTodayCoins(delta);
    coins = _serverCoins + _pendingCredit;
    notifyListeners();
  }

  /// Take back an optimistic Collect the server refused (already earned, or
  /// over today's cap). Pending credits must not stick after a refusal.
  void revertLocal(int amount) {
    if (amount <= 0) return;
    creditLocal(-amount);
  }

  /// Tests: drop any leftover optimistic credit.
  void debugResetWallet() {
    _pendingCredit = 0;
    _serverCoins = 0;
    coins = 0;
  }

  /// The server's wallet total. Pending Collect credits stay on top
  /// until this number has caught up with what we already showed.
  void applyServerCoins(int server) {
    final optimistic = _serverCoins + _pendingCredit;
    _serverCoins = server;
    if (_pendingCredit > 0 && server >= optimistic) {
      _pendingCredit = 0;
    }
    coins = _serverCoins + _pendingCredit;
    notifyListeners();
  }

  void _applyTodayCoins(int delta) {
    if (delta == 0) return;
    final today = summary['today'];
    if (today is! Map) return;
    final next = Map<String, dynamic>.from(today);
    next['freeCoins'] = (((next['freeCoins'] as num?)?.toInt() ?? 0) + delta).clamp(0, 1 << 30);
    summary = Map<String, dynamic>.from(summary)..['today'] = next;
  }

  Future<void> start() async {
    if (!NwsbFirebase.ready || _auth != null) return;
    _auth = FirebaseAuth.instance.authStateChanges().listen(_bind);
  }

  /// Bumped on every account change; async work started for an older
  /// account checks it and stops instead of writing into the new one.
  int _gen = 0;

  /// Everything that belongs to one account, back to a signed-out state.
  /// Only some fields used to be reset on sign-out, so the next account (or
  /// a guest) saw the previous person's streak, UPI id, payout country,
  /// unread count, partner points and seller stats.
  void _clearAccount() {
    coins = 0;
    _serverCoins = 0;
    _pendingCredit = 0;
    cash = 0;
    plan = 'Free';
    streak = 0;
    freezesLeft = 2;
    practice = 0;
    playerOpens = 0;
    purchases = 0;
    practiceCredits = 0;
    code = '';
    referredBy = '';
    circleTier = 'Member';
    paidReferrals = 0;
    unitsSold = 0;
    sellerTier = 'Seller';
    wordsSold = 0;
    nextSellerTarget = 100;
    teamCount = 0;
    subUntil = 0;
    lifetimeCents = 0;
    subscriptionActive = false;
    hasSeenEarn = false;
    unread = 0;
    upi = '';
    country = '';
    payoutRail = '';
    partnerPoints = 0;
    partnerPerk = '';
    partnerPending = 0;
    holds = 0;
    freezes = 0;
    restores = 0;
    loginToday = false;
    scratchToday = false;
    capsReady = false;
    summary = const {};
    _summaryAt = 0;
  }

  Future<void> _bind(User? user) async {
    final gen = ++_gen;
    _refresh?.cancel();
    _midnight?.cancel();
    final old = List<StreamSubscription<dynamic>>.of(_docs);
    _docs.clear();
    final oldToday = _todaySub;
    _todaySub = null;
    uid = user?.uid;
    live = user != null;
    _clearAccount();
    notifyListeners();
    for (final sub in old) {
      await sub.cancel();
    }
    await oldToday?.cancel();
    if (user == null || gen != _gen) return;
    // Local "grants" from older builds are not balances; drop them.
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('nwsb_local_delta_${user.uid}');
    if (gen != _gen) return;
    unawaited(() async {
      try {
        final s = await EconomyApi.call('ensureEconomyProfile', {
          'installId': await EconomyApi.installId(),
        });
        if (gen != _gen) return;
        summary = s;
        notifyListeners();
      } catch (e) {
        debugPrint('ensureEconomyProfile: $e');
      }
    }());
    final id = user.uid;
    _watch('users/$id/wallet/main', (data) {
      _serverCoins = (data['coins'] as num?)?.toInt() ?? 0;
      applyServerCoins(_serverCoins);
      holds = (data['holds'] as num?)?.toInt() ?? 0;
      freezes = (data['freezes'] as num?)?.toInt() ?? 0;
      restores = (data['restores'] as num?)?.toInt() ?? 0;
      plan = (data['plan'] as String?)?.isNotEmpty == true ? data['plan'] as String : 'Free';
      streak = (data['streak'] as num?)?.toInt() ?? 0;
      freezesLeft = (data['freezesLeft'] as num?)?.toInt() ?? 0;
      practice = (data['practice'] as num?)?.toInt() ?? 0;
      playerOpens = (data['playerOpens'] as num?)?.toInt() ?? 0;
      purchases = (data['purchases'] as num?)?.toInt() ?? 0;
      practiceCredits = (data['practiceCredits'] as num?)?.toInt() ?? 0;
      subUntil = (data['subUntil'] as num?)?.toInt() ?? 0;
    });
    _watch('users/$id/payout/main', (data) {
      // cashBalance is rupees on the server; the money widgets take cents.
      cash = (((data['cashBalance'] as num?) ?? 0) * 100).round();
      lifetimeCents = (data['lifetimeCents'] as num?)?.toInt() ?? 0;
      upi = (data['upi'] as String?) ?? '';
      country = (data['country'] as String?) ?? '';
      payoutRail = (data['payoutRail'] as String?) ?? '';
    });
    _watch('users/$id/partner/main', (data) {
      partnerPoints = (data['points'] as num?)?.toInt() ?? 0;
      partnerPending = (data['pending'] as num?)?.toInt() ?? 0;
      partnerPerk = (data['perk'] as String?) ?? '';
    });
    _watchToday(id);
    _scheduleMidnight();
    _watch('users/$id/referral/main', (data) {
      code = (data['code'] as String?) ?? '';
      referredBy = (data['referredBy'] as String?) ?? '';
      circleTier = (data['tier'] as String?) ?? 'Member';
      paidReferrals = (data['paidReferralCount'] as num?)?.toInt() ?? 0;
      unitsSold = (data['unitsSold'] as num?)?.toInt() ?? paidReferrals;
      subscriptionActive = data['subscriptionActive'] == true;
      // A friend joined with this account's link: the server lists them
      // here until the referrer collects the bonus (never auto-credited).
      final friends = data['friendBonusPending'];
      if (friends is List) {
        for (final f in friends.take(10)) {
          final key = '$f'.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '');
          if (key.isNotEmpty) unawaited(PendingCoins.instance.offer('referral_friend', key: key));
        }
      }
    });
    _watch('users/$id/sellerStats/main', (data) {
      sellerTier = (data['tier'] as String?) ?? 'Seller';
      wordsSold = (data['wordsSoldTotal'] as num?)?.toInt() ?? 0;
      nextSellerTarget = (data['nextTierTarget'] as num?)?.toInt() ?? 100;
      teamCount = (data['teamCount'] as num?)?.toInt() ?? 0;
    });
    _watch('users/$id/prefs/earn', (data) {
      hasSeenEarn = data['hasSeenEarnCard'] == true;
    });
    _docs.add(
      FirebaseFirestore.instance
          .collection('users/$id/notifications')
          .where('read', isEqualTo: false)
          .limit(20)
          .snapshots()
          .listen((snap) {
        unread = snap.size;
        notifyListeners();
      }),
    );
  }

  StreamSubscription<dynamic>? _todaySub;
  String _todayBound = '';
  Timer? _midnight;
  int _summaryAt = 0;

  /// Today's caps doc. Re-bound at the server's midnight (IST), so login and
  /// scratch state roll over without restarting the app.
  void _watchToday(String id) {
    _todaySub?.cancel();
    _todayBound = _todayKey();
    _todaySub = FirebaseFirestore.instance.doc('users/$id/earnCaps/$_todayBound').snapshots().listen((snap) {
      final data = snap.data() ?? {};
      final login = data['login'] == true;
      final scratch = data['scratch'] == true;
      final changed = login != loginToday || scratch != scratchToday || !capsReady;
      loginToday = login;
      scratchToday = scratch;
      capsReady = true;
      if (changed) notifyListeners();
    }, onError: (_) {});
  }

  void _scheduleMidnight() {
    _midnight?.cancel();
    final ist = DateTime.now().toUtc().add(const Duration(minutes: 330));
    final next = DateTime.utc(ist.year, ist.month, ist.day).add(const Duration(days: 1, seconds: 3));
    _midnight = Timer(next.difference(ist), _rollDay);
  }

  void _rollDay() {
    final id = uid;
    if (id == null) return;
    loginToday = false;
    scratchToday = false;
    capsReady = false;
    _watchToday(id);
    _scheduleMidnight();
    unawaited(refresh());
  }

  /// Back in the app: roll the day if midnight passed while away, and
  /// refresh the summary only when it is old (no per-minute reloads).
  void onForeground() {
    if (uid == null) return;
    if (_todayBound != _todayKey()) {
      _rollDay();
      return;
    }
    if (DateTime.now().millisecondsSinceEpoch - _summaryAt > 3 * 60 * 1000) unawaited(refresh());
  }

  /// Sets the summary and tells listeners only if something they show changed.
  void _setSummary(Map<String, dynamic> body) {
    _summaryAt = DateTime.now().millisecondsSinceEpoch;
    String sig(Map<String, dynamic> m) {
      final c = Map<String, dynamic>.from(m)..remove('now')..remove('effects');
      try {
        return jsonEncode(c);
      } catch (_) {
        return '${c.length}${DateTime.now()}';
      }
    }
    final same = summary.isNotEmpty && sig(summary) == sig(body);
    summary = body;
    if (!same) notifyListeners();
  }

  bool get subscribed =>
      plan != 'Free' && subUntil > DateTime.now().millisecondsSinceEpoch && subscriptionActive;

  /// The server's day: midnight IST (config dayOffsetMinutes 330).
  String _todayKey() {
    final n = DateTime.now().toUtc().add(const Duration(minutes: 330));
    final m = n.month.toString().padLeft(2, '0');
    final d = n.day.toString().padLeft(2, '0');
    return '${n.year}$m$d';
  }

  /// After any server action: refresh the summary in the background so
  /// every program page shows the new state.
  void _afterAction(String name, Map<String, dynamic> body, [Map<String, dynamic>? data]) {
    if (name == 'summary' || name == 'ensureEconomyProfile') {
      _setSummary(body);
      return;
    }
    if (name == 'registerDevice') return;
    if (name == 'heartbeat') {
      // Minutes tick every beat; only a newly reached ladder step (or a
      // fragment prize) is worth a reload. Everything else stays quiet.
      final today = summary['today'];
      if (today is Map) {
        final before = '${today['ladder']}';
        final t = Map<String, dynamic>.from(today);
        t['minutes'] = body['minutes'] ?? t['minutes'];
        if (body['ladder'] != null) t['ladder'] = body['ladder'];
        summary = {...summary, 'today': t};
        if (before != '${t['ladder']}') notifyListeners();
      }
      if (body['fragment'] != null || body['pass'] == true) _refreshSoon();
      return;
    }
    if (name == 'reportAction' && ((body['coins'] as num?) ?? 0) == 0) return;
    if (name == 'claimDailyLogin') loginToday = true;
    if (name == 'dailyScratch' || name == 'scratchCoupon') scratchToday = true;
    _reportProgress(name, body, data);
    _refreshSoon();
  }

  /// Progress pop-up: daily coins (login + scratch), check-in, quests.
  void _reportProgress(String name, Map<String, dynamic> body, Map<String, dynamic>? data) {
    final pc = ProgressCenter.instance;
    if (name == 'claimDailyLogin' || name == 'dailyScratch') {
      pc.report(ProgressKind.coins, (loginToday ? 1 : 0) + (scratchToday ? 1 : 0), 2);
    }
    if (name == 'claimDailyLogin') pc.report(ProgressKind.checkin, 1, 1);
    if (name == 'claimQuest') {
      final id = '${data?['kind'] ?? ''}:${data?['id'] ?? body['questId'] ?? body['id'] ?? DateTime.now().millisecondsSinceEpoch}';
      final t = body['title'];
      pc.report(ProgressKind.quest, 1, 1, key: id, subtitle: t is String && t.isNotEmpty ? t : '');
    }
  }

  Timer? _refresh;
  void _refreshSoon() {
    _refresh?.cancel();
    // Rewards play on the root overlay (reward_overlay.dart), so this reload
    // can no longer cancel a reveal or a coin flight.
    _refresh = Timer(const Duration(milliseconds: 900), () async {
      try {
        await EconomyApi.call('summary');
      } catch (_) {}
    });
  }

  DateTime? _refreshedAt;

  /// For page opens: a summary fetched in the last [maxAge] is kept as is
  /// (the wallet docs are watched live anyway), so going back and forth
  /// between pages does not ask the server again every time.
  Future<void> refreshIfStale({Duration maxAge = const Duration(seconds: 45)}) {
    final at = _refreshedAt;
    if (at != null && summary['today'] is Map && DateTime.now().difference(at) < maxAge) return Future<void>.value();
    return refresh();
  }

  Future<void> refresh() async {
    _refreshedAt = DateTime.now();
    try {
      await EconomyApi.call('summary');
    } catch (_) {
      notifyListeners();
    }
  }

  /// Older builds kept a local coin bonus here. Coins now come only from the
  /// server, so this never adds anything (kept so callers compile).
  @Deprecated('Coins are server-only.')
  Future<int> grantOnce(String key, int amount, {bool daily = true}) async => 0;

  void _watch(String path, void Function(Map<String, dynamic> data) apply) {
    String? last;
    _docs.add(FirebaseFirestore.instance.doc(path).snapshots().listen((snap) {
      final data = snap.data() ?? {};
      final sig = data.toString();
      if (sig == last) return; // same values: nobody needs to rebuild
      last = sig;
      apply(data);
      notifyListeners();
    }, onError: (_) {}));
  }
}
