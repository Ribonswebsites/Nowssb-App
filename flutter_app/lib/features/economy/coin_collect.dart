/// Coins are never credited silently. Only two kinds of thing earn coins:
/// finishing a real task (a full practice, a share, a first post, a finished
/// profile, a friend's link) and the daily check-in (the first launch of
/// the IST day, once). Opening or visiting a page never earns coins. A
/// reward only *offers* its coins: a frosted glass card asks "Collect".
/// Only that tap calls the server (reportAction). The balance and today's
/// bar update immediately; the server write runs in the background and
/// retries if the phone is offline. The same reward is never collected
/// twice. The Collect button always keeps its label.
///
/// Later (or tapping outside) puts the card away for the rest of this run:
/// it does not come back when another page opens. Waiting coins can be
/// collected any time from the Coins wallet, and the card is offered again
/// at most once, on the next app launch.
///
/// Uncollected offers wait on this phone (SharedPreferences) for the rest of
/// the IST day; the server's daily limits are per day, so an offer from an
/// earlier day is dropped instead of being paid against today.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../screens/quotes_live.dart' show DailyQuoteGate;
import '../../screens/splash.dart' show SplashGate;
import '../../widgets/swipe_away.dart';
import '../../widgets/nwsb_icon.dart';
import 'economy_api.dart';
import 'reward_fx.dart' show balanceIn, coinsIn, playCoins;
import 'reward_overlay.dart';
import 'package:nowssb/data/app_haptics.dart';

/// One activity's coins waiting for a Collect tap.
class PendingEarn {
  const PendingEarn({required this.action, this.key = '', required this.coins, required this.title});
  final String action;
  final String key;
  final int coins;
  final String title;
  String get id => '$action:$key';

  /// What the card says for this reward (real copy, not the server's id).
  String get label => action == 'open' ? 'Daily check-in' : title;
  Map<String, dynamic> toJson() => {'action': action, 'key': key, 'coins': coins, 'title': title};
  static PendingEarn fromJson(Map m) => PendingEarn(
        action: '${m['action'] ?? ''}',
        key: '${m['key'] ?? ''}',
        coins: (m['coins'] as num?)?.toInt() ?? 0,
        title: '${m['title'] ?? ''}',
      );
}

/// Today's coin picture, all from the server summary (no made-up numbers).
class CoinDay {
  const CoinDay({required this.collected, required this.left, required this.ceiling});
  final int collected;

  /// Coins still earnable today: the open daily activities, capped by what
  /// is left under the server's daily free-coin ceiling.
  final int left;
  final int ceiling;
  int get total => collected + left;
  double get fraction => total <= 0 ? 0 : (collected / total).clamp(0.0, 1.0);

  /// Null until the server summary has loaded.
  static CoinDay? fromSummary(Map<String, dynamic> summary, {int pending = 0}) {
    final today = summary['today'];
    if (today is! Map) return null;
    final collected = (today['freeCoins'] as num?)?.toInt();
    final ceiling = ((today['ceilingNow'] ?? today['ceiling']) as num?)?.toInt();
    if (collected == null || ceiling == null || ceiling <= 0) return null;
    var open = 0;
    for (final a in (today['actions'] as List?) ?? const []) {
      if (a is! Map || a['free'] == false || PendingCoins._pageVisits.contains(a['id'])) continue;
      final per = '${a['per'] ?? 'day'}';
      if (per != 'day' && per != 'key') continue;
      final limit = (a['limit'] as num?)?.toInt() ?? 1;
      final done = (a['done'] as num?)?.toInt() ?? 0;
      open += math.max(0, limit - done) * ((a['coins'] as num?)?.toInt() ?? 0);
    }
    final room = math.max(0, ceiling - collected);
    return CoinDay(collected: collected, left: math.min(room, math.max(open, pending)), ceiling: ceiling);
  }
}

class PendingCoins extends ChangeNotifier {
  PendingCoins._();
  static final instance = PendingCoins._();

  static const _prefsKey = 'nwsb_pending_coins_v1';
  static const _outboxKey = 'nwsb_collect_outbox_v1';

  /// The server's default amounts (functions/_lib/economy/config.js), used
  /// only for the card's label until the summary loads. The flight always
  /// uses what the server actually credited.
  static const _fallback = <String, (int, String)>{
    'open': (5, 'Open the app'),
    'ring_listen': (5, 'Practice Ring · listen'),
    'ring_say': (8, 'Practice Ring · say it aloud'),
    'ring_reflect': (12, 'Practice Ring · save or reflect'),
    'word_of_day': (10, 'Word of the day'),
    'sound_bath': (10, 'Sound Bath session'),
    'quote': (3, 'Read or share the daily quote'),
    'read_meaning': (8, 'Read one meaning to the end'),
    'first_share': (15, 'First share of a word'),
    'echo_first_post': (10, 'First Echo Wall post'),
    'profile_complete': (50, 'Complete your profile'),
    'referral_welcome': (100, 'Welcome gift from a friend’s link'),
    'referral_friend': (50, 'A friend joined with your link'),
  };

  /// Server actions that are page visits, not tasks. They are never offered.
  static const _pageVisits = {'explore'};

  final List<PendingEarn> items = [];
  final Set<String> _handled = {}; // collected (or offered) today
  /// Tapped Collect, waiting to be written (or retried) on the server.
  final List<PendingEarn> _outbox = [];
  Future<void>? _flushing;
  String _day = '';
  bool _loaded = false;
  Future<void>? _loading;
  bool _showing = false;
  bool busy = false;

  /// Screens that are in the middle of a recording take ask for the collect
  /// popup to wait. Coins are still earned and kept; only the popup is held
  /// until every holder lets go (the take has finished).
  final Set<Object> _holders = {};
  bool get popupHeld => _holders.isNotEmpty;

  void holdPopup(Object who) => _holders.add(who);

  void releasePopup(Object who) {
    if (!_holders.remove(who) || _holders.isNotEmpty) return;
    if (items.isEmpty) return;
    // The take is over: the card may come now.
    scheduleMicrotask(() => unawaited(show()));
  }
  /// Snapshot taken at the start of a credit, used only after it confirms.
  int? _balanceBefore;
  CoinDay? _dayBefore;
  Timer? _debounce;
  Timer? _retry;
  int _retries = 0;

  /// Ids already put in front of the user this run (so "Later" is not asked
  /// again in a loop, but a reward that arrives while the card is up is).
  final Set<String> _shownIds = {};

  /// Ids put away with Later this run. They are not shown again until the
  /// next launch (or the user opens them from the Coins wallet).
  final Set<String> _snoozed = {};

  /// The launch card has been offered this run (the home shell can be
  /// rebuilt many times in one run; the launch card is offered once).
  bool _launchShown = false;

  /// Tests: do not wait for the splash and the daily quote.
  @visibleForTesting
  static bool debugIgnoreGates = false;

  /// Tests: skip the overlay and storage timing.
  @visibleForTesting
  static bool Function()? debugAutoShow;

  int get total => items.fold(0, (s, e) => s + e.coins);

  static String today() {
    final n = DateTime.now().toUtc().add(const Duration(minutes: 330));
    return '${n.year}-${n.month.toString().padLeft(2, '0')}-${n.day.toString().padLeft(2, '0')}';
  }

  /// One load at a time: an offer and a show that start together used to
  /// both clear and refill the list, which could drop or double an offer.
  Future<void> _load() {
    if (_loaded && _day == today()) return Future<void>.value();
    return _loading ??= _doLoad().whenComplete(() => _loading = null);
  }

  Future<void> _doLoad() async {
    final d = today();
    if (_loaded && _day == d) return;
    _day = d;
    items.clear();
    _handled.clear();
    _shownIds.clear();
    try {
      final p = await SharedPreferences.getInstance();
      final raw = p.getString(_prefsKey);
      if (raw != null) {
        final m = jsonDecode(raw);
        if (m is Map && m['day'] == d) {
          for (final i in (m['items'] as List?) ?? const []) {
            if (i is Map) items.add(PendingEarn.fromJson(i));
          }
          _handled.addAll(((m['handled'] as List?) ?? const []).map((e) => '$e'));
        }
      }
      // In-flight Collect writes are kept until the server accepts or
      // refuses them, even if midnight has passed — they are not a
      // "today's offer".
      final rawOut = p.getString(_outboxKey);
      if (rawOut != null) {
        final m = jsonDecode(rawOut);
        if (m is Map) {
          for (final i in (m['items'] as List?) ?? const []) {
            if (i is Map) {
              final e = PendingEarn.fromJson(i);
              if (_outbox.every((x) => x.id != e.id)) _outbox.add(e);
            }
          }
        }
      }
    } catch (_) {}
    _loaded = true;
    if (_outbox.isNotEmpty) unawaited(_flushOutbox());
  }

  Future<void> _save() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(_prefsKey, jsonEncode({'day': _day, 'items': items.map((e) => e.toJson()).toList(), 'handled': _handled.toList()}));
      await p.setString(_outboxKey, jsonEncode({'items': _outbox.map((e) => e.toJson()).toList()}));
    } catch (_) {}
  }

  @visibleForTesting
  Future<void> debugReset() async {
    items.clear();
    _handled.clear();
    _outbox.clear();
    _flushing = null;
    _loaded = false;
    _loading = null;
    _showing = false;
    busy = false;
    _shownIds.clear();
    _snoozed.clear();
    _launchShown = false;
    _retries = 0;
    _balanceBefore = null;
    _dayBefore = null;
    _debounce?.cancel();
    _retry?.cancel();
  }

  Map? _serverAction(String action) {
    final acts = ((EconomyMirror.instance.summary['today'] as Map?)?['actions'] as List?) ?? const [];
    for (final a in acts) {
      if (a is Map && a['id'] == action) return a;
    }
    return null;
  }

  /// A real activity happened: hold its coins and ask the user to collect.
  /// Nothing is credited here.
  Future<void> offer(String action, {String? key}) async {
    if (_pageVisits.contains(action)) return; // visiting a page earns nothing
    await _load();
    final k = key ?? '';
    final id = '$action:$k';
    if (_handled.contains(id) || items.any((e) => e.id == id) || _outbox.any((e) => e.id == id)) return;
    var server = _serverAction(action);
    if (server == null && action == 'open' && EconomyMirror.instance.uid != null) {
      // A fresh install has no record of today's check-in on the phone:
      // ask the server first, so a reinstall the same day offers nothing.
      try {
        await EconomyApi.call('summary').timeout(const Duration(seconds: 5));
      } catch (_) {}
      server = _serverAction(action);
      if (_handled.contains(id) || items.any((e) => e.id == id) || _outbox.any((e) => e.id == id)) return;
    }
    if (server != null) {
      final limit = (server['limit'] as num?)?.toInt() ?? 1;
      final done = (server['done'] as num?)?.toInt() ?? 0;
      if (done >= limit) return; // already earned today on the server
    }
    final fb = _fallback[action];
    final coins = (server?['coins'] as num?)?.toInt() ?? fb?.$1 ?? 0;
    if (coins <= 0) return;
    items.add(PendingEarn(action: action, key: k, coins: coins, title: '${server?['title'] ?? fb?.$2 ?? 'NowssB activity'}'));
    _handled.add(id);
    await _save();
    notifyListeners();
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 700), () => unawaited(show()));
  }

  /// Resolves once the splash and the daily quote are out of the way (the
  /// card used to open underneath them and was never seen), or after a
  /// failsafe so it can never wait forever.
  Future<void> _whenClear() {
    bool clear() => debugIgnoreGates || (SplashGate.done.value && DailyQuoteGate.done.value);
    if (clear()) return Future<void>.value();
    final c = Completer<void>();
    late VoidCallback on;
    Timer? cap;
    void finish() {
      SplashGate.done.removeListener(on);
      DailyQuoteGate.done.removeListener(on);
      cap?.cancel();
      if (!c.isCompleted) c.complete();
    }
    on = () {
      if (clear()) finish();
    };
    SplashGate.done.addListener(on);
    DailyQuoteGate.done.addListener(on);
    cap = Timer(const Duration(seconds: 12), finish);
    return c.future;
  }

  void _retryLater({bool includeSnoozed = false, bool asked = false}) {
    if (RewardOverlay.quiet || popupHeld || _retries >= 40) return;
    _retries++;
    _retry?.cancel();
    _retry = Timer(const Duration(milliseconds: 600),
        () => unawaited(show(includeSnoozed: includeSnoozed, asked: asked)));
  }

  /// Loads what is waiting on this phone (the Coins wallet lists it).
  Future<void> ensureLoaded() async {
    await _load();
    notifyListeners();
  }

  /// The home shell is up. Offers the card for what is waiting once per
  /// run, including coins put away with Later on an earlier launch.
  Future<void> showOnLaunch() {
    if (_launchShown) return Future<void>.value();
    _launchShown = true;
    return show(includeSnoozed: true);
  }

  /// The Coins wallet's Collect: everything waiting, Later or not.
  /// Admins get it too: only the automatic cards stay off for them.
  Future<void> showWaiting() => show(includeSnoozed: true, asked: true);

  /// Shows the Collect card for everything waiting (no-op when empty).
  /// Rewards put away with Later this run are left out unless
  /// [includeSnoozed] (launch and the wallet).
  ///
  /// It always shows for an uncollected reward: if the screen is not ready
  /// (no navigator yet, splash or the daily quote still up) it waits and
  /// tries again instead of silently giving up. Coins move only on the
  /// Collect tap; Later and a dismissed card leave them waiting.
  ///
  /// Admin accounts get no automatic card (launch, a new reward); only
  /// [asked] (the wallet's Collect button) shows it for them.
  Future<void> show({bool includeSnoozed = false, bool asked = false}) async {
    await _load();
    List<PendingEarn> due() => [for (final e in items) if (includeSnoozed || !_snoozed.contains(e.id)) e];
    // Widget tests switch plays off: no gate waits or retries to leave behind.
    if (due().isEmpty || _showing || popupHeld || RewardOverlay.quiet || (RewardOverlay.adminSilenced && !asked)) return;
    _showing = true;
    Future<int>? collecting;
    List<PendingEarn> shown = const [];
    var played = false;
    try {
      await _whenClear();
      if (due().isEmpty || popupHeld) return;
      shown = due();
      await RewardOverlay.enqueue((nav) async {
        played = true;
        _launchShown = true; // a card this run counts as this launch's card
        _shownIds.addAll(shown.map((e) => e.id));
        await nav.push<bool>(RawDialogRoute<bool>(
          // A tap on the dim area is the same as Later: the coins stay
          // pending and nothing is collected.
          barrierDismissible: true,
          barrierLabel: 'coins',
          barrierColor: const Color(0x8C03060C),
          transitionDuration: const Duration(milliseconds: 420),
          transitionBuilder: (context, a, _, child) => FadeTransition(
            opacity: a,
            child: SlideTransition(
              position: Tween(begin: const Offset(0, 0.08), end: Offset.zero)
                  .animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
              child: child,
            ),
          ),
          pageBuilder: (context, _, __) => Center(
            child: SwipeAway(
              onDismissed: () => Navigator.of(context).maybePop(false),
              child: CoinOfferCard(
                items: shown,
                day: CoinDay.fromSummary(EconomyMirror.instance.summary, pending: shown.fold(0, (s, e) => s + e.coins)),
                onCollect: () {
                  // Credit first; the fly-in starts only after this
                  // resolves with a confirmed gain (see after the route).
                  collecting ??= collectBatch(shown, animate: false);
                  return collecting!;
                },
                onLater: () => Navigator.of(context).pop(false),
              ),
            ),
          ),
        ));
      });
    } finally {
      _showing = false;
    }
    if (!played) {
      // The overlay could not play (no navigator yet): try again soon.
      _retryLater(includeSnoozed: includeSnoozed, asked: asked);
      return;
    }
    _retries = 0;
    final pending = collecting;
    if (pending != null) {
      final gained = await pending;
      // The card pops itself once the credit is confirmed; the fly-in
      // runs only now, on the confirmed amount, never on an optimistic one.
      if (gained > 0) await _playConfirmed(gained);
    }
    // Later, a tap outside or a swipe: put away for the rest of this run.
    for (final e in shown) {
      if (items.any((x) => x.id == e.id)) _snoozed.add(e.id);
    }
    notifyListeners();
    // A reward that arrived while the card was open gets its own card.
    if (items.any((e) => !_shownIds.contains(e.id) && !_snoozed.contains(e.id))) unawaited(show());
  }

  /// Credits everything waiting. Tests and the card's tap both land here.
  Future<int> collect() => collectBatch(List.of(items));

  /// The user tapped Collect for [batch]: the wallet and today's bar
  /// update immediately, the card can close, and the server write runs
  /// in the background (with a retry if the phone is offline).
  Future<int> collectBatch(List<PendingEarn> batch, {bool animate = true}) async {
    await _load();
    final todo = [
      for (final e in batch)
        if (items.any((x) => x.id == e.id) && _outbox.every((x) => x.id != e.id)) e
    ];
    if (todo.isEmpty) return 0;
    final offered = todo.fold(0, (s, e) => s + e.coins);
    final mirror = EconomyMirror.instance;
    _balanceBefore = mirror.coins;
    _dayBefore = CoinDay.fromSummary(mirror.summary, pending: offered);
    for (final e in todo) {
      items.removeWhere((x) => x.id == e.id);
      _handled.add(e.id);
      _outbox.add(e);
    }
    await _save();
    if (offered > 0) mirror.creditLocal(offered);
    notifyListeners();
    if (animate && offered > 0) unawaited(_playConfirmed(offered));
    unawaited(_flushOutbox());
    return offered;
  }

  /// Tests: wait until the background write (or retry) finishes a pass.
  @visibleForTesting
  Future<void> flushOutbox() => _flushOutbox();

  Future<void> _flushOutbox() async {
    await _load();
    return _flushing ??= _doFlushOutbox().whenComplete(() => _flushing = null);
  }

  Future<void> _doFlushOutbox() async {
    var i = 0;
    while (i < _outbox.length) {
      final e = _outbox[i];
      try {
        final r = await EconomyApi.call('reportAction', {'action': e.action, if (e.key.isNotEmpty) 'key': e.key});
        final gained = coinsIn(r);
        if (r['already'] == true || gained <= 0) {
          // Already earned or over today's cap: take the optimistic coins back.
          EconomyMirror.instance.revertLocal(e.coins);
        } else {
          final bal = balanceIn(r);
          if (bal != null) EconomyMirror.instance.applyServerCoins(bal);
        }
        _outbox.removeAt(i);
        await _save();
      } on EconomyException catch (x) {
        if (x.code == 'offline' || x.code == 'timeout' || x.code == 'not-configured' || x.code == 'unauthenticated') {
          // Stay in the outbox and try again shortly. The coins already
          // show in the wallet.
          i++;
          continue;
        }
        // Already earned, over the cap, or otherwise refused: drop the
        // write and undo the optimistic credit so fake coins cannot stick.
        EconomyMirror.instance.revertLocal(e.coins);
        _outbox.removeAt(i);
        await _save();
      } catch (_) {
        i++;
      }
    }
    if (_outbox.isEmpty) {
      unawaited(EconomyApi.call('summary').then((_) {}, onError: (_) {}));
    } else {
      _retry?.cancel();
      _retry = Timer(const Duration(seconds: 3), () {
        if (_outbox.isNotEmpty) unawaited(_flushOutbox());
      });
    }
  }

  /// Fly-in and wallet count-up for a confirmed credit only. Never called
  /// with an optimistic amount, and never when the coins were only saved.
  Future<void> _playConfirmed(int gained) async {
    if (gained <= 0) return;
    AppHaptics.medium();
    final before = _balanceBefore ?? 0;
    final day0 = _dayBefore;
    final dayAfter = day0 == null
        ? null
        : CoinDay(collected: day0.collected + gained, left: math.max(0, day0.left - gained), ceiling: day0.ceiling);
    await playCoins(null, gained, balanceAfter: before + gained, day: dayAfter, immediate: true);
  }

  void _tell(String text) {
    final ctx = RewardOverlay.navigatorKey.currentContext;
    final m = ctx == null ? null : ScaffoldMessenger.maybeOf(ctx);
    m?.showSnackBar(SnackBar(content: Text(text)));
  }
}

/// The Collect card: milky liquid glass, a moving orb with the coin SVG,
/// the amount, a dark Collect pill, and Not now.
class CoinOfferCard extends StatefulWidget {
  const CoinOfferCard({super.key, required this.items, required this.day, required this.onCollect, this.onLater});
  final List<PendingEarn> items;
  final CoinDay? day;
  /// Credits the shown coins. Returns how many the server actually granted.
  final Future<int> Function() onCollect;
  final VoidCallback? onLater;

  @override
  State<CoinOfferCard> createState() => _CoinOfferCardState();
}

class _CoinOfferCardState extends State<CoinOfferCard> {
  bool _tapped = false;
  bool _saved = false;

  int get _total => widget.items.fold(0, (s, e) => s + e.coins);

  Future<void> _collect() async {
    if (_tapped) return;
    setState(() => _tapped = true);
    final nav = Navigator.of(context);
    final gained = await widget.onCollect();
    if (!mounted) return;
    if (gained > 0) {
      nav.maybePop(true);
      return;
    }
    final still = widget.items.any((e) => PendingCoins.instance.items.any((x) => x.id == e.id));
    if (still) {
      setState(() => _saved = true);
    } else {
      nav.maybePop(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final day = widget.day;
    final one = widget.items.length == 1;
    return Material(
      color: Colors.transparent,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              boxShadow: const [
                BoxShadow(color: Color(0x40000000), blurRadius: 36, offset: Offset(0, 16)),
              ],
            ),
            child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xCFFFFFFF), Color(0xA8FFFFFF)],
                  ),
                  border: Border.all(color: const Color(0xF2FFFFFF), width: 1.2),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 18, 22, 12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Center(child: _CoinOrb()),
                      const SizedBox(height: 10),
                      Text(
                        '+$_total',
                        key: const Key('coin-collect-amount'),
                        style: const TextStyle(color: Color(0xFF17171C), fontSize: 44, fontWeight: FontWeight.w600, height: 1, letterSpacing: -1.4),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        one ? widget.items.first.label : '${widget.items.length} rewards ready',
                        style: const TextStyle(color: Color(0xFF17171C), fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                      if (one && widget.items.first.action == 'open') ...[
                        const SizedBox(height: 6),
                        const Text(
                          'For opening NowssB today. Once.',
                          style: TextStyle(color: Color(0xFF8A847C), fontSize: 13, height: 1.3),
                        ),
                      ],
                      if (!one) ...[
                        const SizedBox(height: 12),
                        for (final e in widget.items)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 3),
                            child: Row(children: [
                              Expanded(child: Text(e.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFF3A3A42), fontSize: 14))),
                              Text('+${e.coins}', style: const TextStyle(color: Color(0xFF17171C), fontWeight: FontWeight.w700, fontSize: 14)),
                            ]),
                          ),
                      ],
                      if (day != null) ...[
                        const SizedBox(height: 16),
                        CoinDayBar(day: day),
                      ],
                      const SizedBox(height: 18),
                      if (_saved)
                        const Text(
                          'Saved. It collects when you are online.',
                          key: Key('coin-collect-saved'),
                          style: TextStyle(color: Color(0xFF17171C), fontWeight: FontWeight.w600, fontSize: 14, height: 1.3),
                        )
                      else
                        SizedBox(
                          width: double.infinity,
                          child: Material(
                            color: const Color(0xFF17171C),
                            borderRadius: BorderRadius.circular(999),
                            child: InkWell(
                              key: const Key('coin-collect-button'),
                              onTap: _tapped ? null : _collect,
                              borderRadius: BorderRadius.circular(999),
                              child: const SizedBox(
                                height: 50,
                                child: Center(
                                  child: Text(
                                    'Collect',
                                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      if (widget.onLater != null && (!_tapped || _saved))
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton(
                            onPressed: widget.onLater,
                            style: TextButton.styleFrom(
                              foregroundColor: const Color(0xFF17171C),
                              padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 8),
                            ),
                            child: Text(_saved ? 'Close' : 'Not now'),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        ),
      ),
    );
  }
}

class CoinDayBar extends StatelessWidget {
  const CoinDayBar({super.key, required this.day});
  final CoinDay day;
  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        const Text('TODAY', style: TextStyle(color: Color(0xFF8A847C), letterSpacing: 2.2, fontSize: 10, fontWeight: FontWeight.w700)),
        const SizedBox(width: 10),
        Expanded(
          child: Align(
            alignment: Alignment.centerRight,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text('${day.collected} collected · ${day.left} left',
                  key: const Key('coin-day-label'),
                  maxLines: 1,
                  style: const TextStyle(color: Color(0xFF17171C), fontSize: 12, fontWeight: FontWeight.w600)),
            ),
          ),
        ),
      ]),
      const SizedBox(height: 7),
      ClipRRect(
        borderRadius: BorderRadius.circular(99),
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: day.fraction),
          duration: const Duration(milliseconds: 900),
          curve: Curves.easeOutCubic,
          builder: (context, v, _) => LinearProgressIndicator(
            value: v,
            minHeight: 6,
            color: const Color(0xFF17171C),
            backgroundColor: const Color(0x1A17171C),
          ),
        ),
      ),
    ]);
  }
}

/// Moving orb with the coin SVG in the middle.
class _CoinOrb extends StatefulWidget {
  const _CoinOrb();

  @override
  State<_CoinOrb> createState() => _CoinOrbState();
}

class _CoinOrbState extends State<_CoinOrb> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3400),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        final dy = math.sin(_c.value * math.pi * 2) * 7;
        return Transform.translate(offset: Offset(0, dy), child: child);
      },
      child: const DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(color: Color(0x3317171C), blurRadius: 16, offset: Offset(0, 8)),
          ],
        ),
        child: MarkOrb(mark: NwsbMarks.earn, seed: 'coin', size: 72),
      ),
    );
  }
}

