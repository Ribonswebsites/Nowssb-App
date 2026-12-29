/// Coins: what you have, what it is worth, how to spend it and how to earn
/// more today, every row with a picture and a button that opens the real
/// place. Every number comes from the server `summary` (EconomyMirror);
/// nothing is a default shown as live. Coins are never money: the Store rule
/// is how much of a price they may cover, enforced by the server checkout.
///
/// Earn rows are shown only for activities the app really reports (the
/// rest have no way to be done yet, so they are left out).
library;

import 'dart:ui' as ui;

import 'package:nowssb/widgets/nowssb_icon.dart';
import 'package:flutter/material.dart';
import 'coins_style.dart';
import '../../screens/nwsb_sign_in_sheet.dart';
import '../../theme/grove.dart';
import '../../shell/tablet.dart' show isTablet, TabletTiles;

import '../../data/content.dart';
import '../../data/home_widget_sync.dart';
import '../../screens/practice_player.dart';
import '../../screens/quotes_live.dart' show QuotesWeekScreen;
import '../../shell/nwsb_links.dart';
import '../../widgets/restyle_kit.dart';
import '../account/complete_profile_page.dart' show YourDetailsPage;
import '../draw/lucky_draw_gate.dart';
import '../draw/lucky_draw_screen.dart';
import '../economy/coin_collect.dart' show PendingCoins, PendingEarn;
import '../economy/economy_api.dart';
import '../economy/economy_theme.dart';
import '../economy/money.dart';
import '../economy/reward_fx.dart' show reportEarn, runReward;
import '../notifications/notif_preferences_screen.dart';
import '../notifications/notif_prefs.dart';
import '../social/echo_wall_screen.dart';
import '../earn/earn_start.dart' show EarnIntro;

const _coinAsset = 'assets/store/nowssb-store-mark.png';
Color get _dim => coinsSubtext;
Color get _faint => coinsSubtext;
Color get _fg => coinsText;
const _ink = Color(0xFF0B0B10);

class CoinsScreen extends StatefulWidget {
  const CoinsScreen({super.key});

  @override
  State<CoinsScreen> createState() => _CoinsScreenState();
}

class _CoinsScreenState extends State<CoinsScreen> {
  @override
  void initState() {
    super.initState();
    if (EconomyMirror.instance.uid != null) EconomyMirror.instance.refreshIfStale();
    PendingCoins.instance.ensureLoaded();
    // A short picture intro, once per person.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) EarnIntro.once(context, 'coins');
    });
  }

  @override
  Widget build(BuildContext context) {
    return CoinsPage(
      header: const CoinsHeader(),
      child: ListenableBuilder(
        listenable: Listenable.merge([EconomyMirror.instance, FxBook.instance, PendingCoins.instance]),
        builder: (context, _) {
          final m = EconomyMirror.instance;
          if (m.uid == null) {
            return _CoinsSignedOut(onSignIn: _signIn);
          }
          final summary = m.summary;
          if (summary['today'] is! Map) return const _CoinsLoading();
          return RefreshIndicator(
            onRefresh: m.refresh,
            color: groveOn ? kGroveDeep : const Color(0xFF073544),
            backgroundColor: Colors.white,
            child: CoinsBody(summary: summary),
          );
        },
      ),
    );
  }

  bool _signingIn = false;

  Future<void> _signIn() async {
    if (_signingIn) return;
    _signingIn = true;
    try {
      final ok = await NwsbSignInPage.open(context);
      if (ok && mounted) {
        await EconomyMirror.instance.refresh();
        setState(() {});
      }
    } finally {
      _signingIn = false;
    }
  }
}

class _CoinsSignedOut extends StatelessWidget {
  const _CoinsSignedOut({required this.onSignIn});
  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final compact = box.maxHeight < 650;
        final scene = compact ? 170.0 : (box.maxHeight * 0.34).clamp(210.0, 280.0);
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, compact ? 8 : 16, 20, 24),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: (box.maxHeight - (compact ? 32 : 40)).clamp(0.0, double.infinity)),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    CoinsHeroScene(height: scene),
                    SizedBox(height: compact ? 16 : 24),
                    CoinsGlass(
                      margin: EdgeInsets.zero,
                      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
                      photo: groveOn ? CoinsPhotos.emerald : CoinsPhotos.ocean,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text('Sign in to see your coins', textAlign: TextAlign.center,
                              style: TextStyle(color: _fg, fontSize: 25, fontWeight: FontWeight.w800, height: 1.15, letterSpacing: -0.4)),
                          const SizedBox(height: 10),
                          Text('Coins are kept on your account, so they follow you to any phone.', textAlign: TextAlign.center,
                              style: TextStyle(color: _dim, fontSize: 15, height: 1.45)),
                          const SizedBox(height: 22),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton(
                              key: const Key('coins-sign-in'),
                              onPressed: onSignIn,
                              style: FilledButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: groveOn ? kGroveInk : _ink,
                                minimumSize: const Size.fromHeight(52),
                                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                                shape: StadiumBorder(side: groveOn ? const BorderSide(color: Color(0x665F8D6A)) : BorderSide.none),
                                textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(fontSize: 16, fontWeight: FontWeight.w800),
                              ),
                              child: Row(mainAxisSize: MainAxisSize.min, children: [
                                NowssbIcon('login', size: 20, color: groveOn ? kGroveInk : _ink),
                                const SizedBox(width: 10),
                                Flexible(child: Text('Sign in', style: TextStyle(color: groveOn ? kGroveInk : _ink, fontSize: 16, fontWeight: FontWeight.w800))),
                              ]),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      for (final (i, item) in [
                        ('Earn', groveOn ? CoinsPhotos.leaves : CoinsPhotos.breath),
                        ('Collect', groveOn ? CoinsPhotos.forest : CoinsPhotos.sunrise),
                        ('Spend', groveOn ? CoinsPhotos.sunlit : CoinsPhotos.blue),
                      ].indexed) ...[
                        if (i > 0) const SizedBox(width: 10),
                        Expanded(
                          child: Container(
                            height: 92 + (MediaQuery.textScalerOf(context).scale(14) - 14).clamp(0.0, 40.0),
                            clipBehavior: Clip.antiAlias,
                            decoration: BoxDecoration(borderRadius: BorderRadius.circular(20)),
                            foregroundDecoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: const Color(0xCCFFFFFF)),
                            ),
                            child: Stack(fit: StackFit.expand, children: [
                              Image.asset(item.$2, fit: BoxFit.cover, cacheWidth: 350),
                              const DecoratedBox(decoration: BoxDecoration(
                                gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
                                  colors: [Color(0x00000000), Color(0xCC031B26)], stops: [0.2, 1]),
                              )),
                              Align(
                                alignment: Alignment.bottomLeft,
                                child: Padding(
                                  padding: const EdgeInsets.all(10),
                                  child: Text(item.$1, maxLines: 1, overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700)),
                                ),
                              ),
                            ]),
                          ),
                        ),
                      ],
                    ]),
                  ],
                ),
              ),
            ),
          ),
        );
      });
}

class _CoinsLoading extends StatelessWidget {
  const _CoinsLoading();

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.only(top: 8, bottom: 24),
        children: [
          CoinsGlass(
            photo: groveOn ? CoinsPhotos.emerald : CoinsPhotos.orange,
            padding: const EdgeInsets.all(24),
            child: Column(children: [
              const CoinsOrb(size: 132),
              const SizedBox(height: 22),
              Text('Loading your coins', textAlign: TextAlign.center,
                  style: TextStyle(color: _fg, fontSize: 22, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Text('Your balance and recent activity will appear here.', textAlign: TextAlign.center,
                  style: TextStyle(color: _dim, fontSize: 14, height: 1.4)),
              const SizedBox(height: 22),
              KitActionPill('Refresh', key: const Key('coins-refresh'), icon: Icons.refresh_rounded,
                  onTap: () => EconomyMirror.instance.refresh()),
            ]),
          ),
        ],
      );
}

/// Back, title and the "?" that opens the simple how-to.
class CoinsHeader extends StatelessWidget {
  const CoinsHeader({super.key});

  @override
  Widget build(BuildContext context) => Row(children: [
        _RoundGlass(icon: Icons.arrow_back, label: 'Back', onTap: () => Navigator.of(context).maybePop()),
        const SizedBox(width: 12),
        Expanded(
          child: Text('Coins', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: groveOn ? kGroveInk : Colors.white, fontSize: 20, fontWeight: FontWeight.w700)),
        ),
        _RoundGlass(
          key: const Key('coins-help'),
          icon: Icons.question_mark_rounded,
          label: 'How coins work',
          onTap: () => showCoinsHowTo(context),
        ),
      ]);
}

class _RoundGlass extends StatelessWidget {
  const _RoundGlass({super.key, required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: ClipOval(
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
              child: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: groveOn ? kGroveDeep : const Color(0x66031F30),
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xD9FFFFFF)),
                ),
                child: IconlyIcon(icon, size: 18, color: groveOn ? kGroveCream : Colors.white),
              ),
            ),
          ),
        ),
      );
}

/// The simple how-to pop-up. Closes on an outside tap, a swipe down or Back.
Future<void> showCoinsHowTo(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      isDismissible: true,
      enableDrag: true,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0x99000000),
      builder: (c) => const _HowToSheet(),
    );

class _HowToSheet extends StatelessWidget {
  const _HowToSheet();

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).padding.bottom;
    Widget step(String n, String title, String body) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
              child: Text(n, style: const TextStyle(color: _ink, fontWeight: FontWeight.w800)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15)),
                const SizedBox(height: 2),
                Text(body, style: const TextStyle(color: Color(0xFFF0F6FA), fontSize: 13, height: 1.35)),
              ]),
            ),
          ]),
        );
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
      key: const Key('coins-howto-sheet'),
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
      decoration: BoxDecoration(
        color: groveOn ? const Color(0xFF234C35) : const Color(0xFF073544),
        image: DecorationImage(
          image: ResizeImage(AssetImage(groveOn ? CoinsPhotos.emerald : CoinsPhotos.ocean), width: 800),
          fit: BoxFit.cover,
          colorFilter: ColorFilter.mode(groveOn ? const Color(0xDD234C35) : const Color(0xDD073544), BlendMode.srcOver),
        ),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        border: const Border(top: BorderSide(color: Color(0xD9FFFFFF))),
      ),
      padding: EdgeInsets.fromLTRB(20, 10, 20, 16 + bottom),
      // When the steps are taller than the sheet (large text, small phone)
      // the scroll view takes the drag, so a swipe down from the top of the
      // list would never reach the sheet. Pulling down past the top closes it.
      child: NotificationListener<ScrollNotification>(
        onNotification: (n) {
          final pulledDown = (n is OverscrollNotification && n.overscroll < 0 && n.dragDetails != null) ||
              (n is ScrollUpdateNotification && n.dragDetails != null && n.metrics.pixels < -24);
          if (pulledDown && (ModalRoute.of(context)?.isCurrent ?? false)) {
            Navigator.of(context).maybePop();
          }
          return false;
        },
        child: SingleChildScrollView(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          Center(
            child: Container(width: 40, height: 4, decoration: BoxDecoration(color: const Color(0x55FFFFFF), borderRadius: BorderRadius.circular(9))),
          ),
          const SizedBox(height: 16),
          Row(children: [
            ClipOval(child: Image.asset(groveOn ? CoinsPhotos.sunlit : CoinsPhotos.orange, width: 44, height: 44, fit: BoxFit.cover, cacheWidth: 132)),
            const SizedBox(width: 12),
            const Expanded(child: Text('How coins work', style: TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w800))),
          ]),
          const SizedBox(height: 10),
          step('1', 'Earn', 'Practise in the app: listen to a word, say it aloud, do the word of the day. Each activity on this page has a Do it button that takes you there.'),
          step('2', 'Collect', 'When you finish one, a Collect card pops up. Tap Collect and the coins go into your wallet.'),
          step('3', 'Spend', 'Open the Store and add something to your cart. Coins come off the price by themselves at checkout: up to 30%, or 40% with a coupon. 10 coins take ${FxBook.instance.formatPrice(1, whole: true)} off.'),
          step('4', 'Good to know', 'Coins are not money. They can\u2019t be cashed out or sent, and there is a daily limit on how many you can earn.'),
          const SizedBox(height: 14),
          KitActionPill('Got it', key: const Key('coins-howto-close'), onTap: () => Navigator.of(context).maybePop()),
        ]),
        ),
      ),
        ),
      ),
    );
  }
}

/// One earn activity the app really reports, and where to go to do it.
class _EarnSpec {
  const _EarnSpec(this.title, this.how, this.image, this.button, this.go);
  final String title;
  final String how;
  final String image;
  final String button;
  final void Function(BuildContext) go;
}

void _openTodaysWord(BuildContext c) {
  final w = HomeWidgetSync.wordFor(DateTime.now(), ContentStore.instance.library);
  if (w == null) {
    NwsbLinks.tab(c, 1);
    return;
  }
  NwsbLinks.push(c, PracticePlayerScreen(words: [w], title: 'Word of the day', showIntro: false));
}

/// Reminders already on: this tap collects the one-time coins (the server
/// checks this phone is registered). Off: opens the reminder settings.
Future<void> _remindersOn(BuildContext c) async {
  final p = NotifPrefs.instance;
  await p.load(fresh: true);
  if (!c.mounted) return;
  if (p.master) {
    reportEarn('reminders_on');
  } else {
    await NwsbLinks.push(c, const NotifPreferencesScreen());
  }
}

void _openProfile(BuildContext c) {
  final uid = EconomyMirror.instance.uid;
  if (uid == null) return;
  YourDetailsPage.open(c, uid);
}

final Map<String, _EarnSpec> _earnSpecs = {
  'open': _EarnSpec('Daily check-in', 'Open NowssB once a day. Your coins are offered as soon as you open the app.', CoinsPhotos.sunrise, 'Collect',
      (c) => reportEarn('open')),
  'ring_listen': _EarnSpec('Listen to a word', 'Play any word in Practice and let it finish to the end.', CoinsPhotos.ocean, 'Do it',
      (c) => NwsbLinks.tab(c, 1)),
  'ring_say': const _EarnSpec('Say a word aloud', 'In the player tap Practice, then say the word after the 3-2-1.', CoinsPhotos.breath, 'Do it',
      _openTodaysWord),
  'word_of_day': const _EarnSpec('Word of the day', 'Play today\u2019s word to the end.', CoinsPhotos.dusk, 'Do it', _openTodaysWord),
  'pronounce80': const _EarnSpec('Score 80 or more', 'Say a word in Practice and get a score of 80+. Counts up to 5 times a day.', CoinsPhotos.orange, 'Do it',
      _openTodaysWord),
  'quote': _EarnSpec('Today\u2019s quote', 'Open today\u2019s quote and tap Like or Save.', CoinsPhotos.pink, 'Do it',
      (c) => NwsbLinks.push(c, const QuotesWeekScreen())),
  'first_share': _EarnSpec('Share a word', 'Open a word in the Store and share it with a friend.', CoinsPhotos.blue, 'Do it',
      (c) => NwsbLinks.tab(c, 3)),
  'profile_complete': const _EarnSpec('Complete your profile', 'Add your name and a photo.', CoinsPhotos.sunlit, 'Do it', _openProfile),
  'reminders_on': const _EarnSpec('Turn on reminders', 'Let NowssB remind you to practise. Tap Do it: if reminders are already on, collect straight away.', CoinsPhotos.mist, 'Do it',
      _remindersOn),
  'echo_first_post': _EarnSpec('First Echo Wall post', 'Write your first post on the Echo Wall.', CoinsPhotos.forest, 'Do it',
      (c) => NwsbLinks.push(c, const EchoWallScreen())),
};

const _groveEarnPhotos = <String, String>{
  'open': CoinsPhotos.sunlit,
  'ring_listen': CoinsPhotos.forest,
  'ring_say': CoinsPhotos.breath,
  'word_of_day': CoinsPhotos.leaves,
  'pronounce80': CoinsPhotos.emerald,
  'quote': CoinsPhotos.pink,
  'first_share': CoinsPhotos.ocean,
  'profile_complete': CoinsPhotos.sunlit,
  'reminders_on': CoinsPhotos.mist,
  'echo_first_post': CoinsPhotos.emerald,
};

/// The page content for one server summary (split out so tests can render it).
class CoinsBody extends StatefulWidget {
  const CoinsBody({super.key, required this.summary});
  final Map<String, dynamic> summary;

  /// Human label for a coin-ledger reason (never a raw key like `act:open`).
  static String reasonLabel(String r) {
    if (r.startsWith('Admin:')) return 'Added by NowssB support';
    final cut = r.indexOf(':');
    final head = cut < 0 ? r : r.substring(0, cut);
    final tail = cut < 0 ? '' : r.substring(cut + 1);
    if (head == 'act' || head == 'action') return _actLabels[tail.split(':').first] ?? 'An activity in the app';
    String num(String prefix) => r.substring(prefix.length);
    if (r.startsWith('time-')) return '${num('time-')} minutes in the app';
    if (r.startsWith('streak-')) return '${num('streak-')}-day streak reward';
    if (r.startsWith('sharer-')) return 'Shared with ${num('sharer-')} friends';
    if (r.startsWith('echo-likes-')) return 'Echo Wall post got ${num('echo-likes-')} likes';
    if (r.startsWith('renewal-')) return 'Renewed your plan';
    if (r.startsWith('target-')) return 'Hit a sales target';
    if (r.startsWith('partner')) return 'Partner level reward';
    if (r.startsWith('spend:scratch')) return 'Bought a scratch card';
    if (r == 'spend:streak-restore') return 'Repaired your streak';
    if (head == 'spend') return 'Spent in the app';
    if (head == 'mastery') return tail.isEmpty ? 'Word mastery' : 'Word mastery: ${_cap(tail.split(':').first)}';
    const exact = {
      'daily-login': 'Daily check-in', 'login': 'Daily check-in', 'ladder': 'Time in the app', 'time': 'Time in the app',
      'comeback': 'Welcome back gift', 'friend-active': 'A friend you invited practised', 'quest': 'Finished a quest',
      'weekly-chest': 'Weekly chest', 'monthly-mark': 'Monthly practice reward', 'set': 'Finished a word set',
      'season': 'Season reward', 'league': 'Weekly league prize', 'welcome': 'Welcome gift', 'welcome-ticket': 'Welcome ticket',
      'scratch-floor': 'Scratch card prize', 'scratch': 'Scratch card prize', 'reverse': 'Taken back after a refund',
      'pass-swap': 'Gift swapped for coins', 'fragment25': '25 minutes in the app: bonus draw', 'luckyDraw': 'Lucky draw prize',
      'gift': 'Gift code', 'chance': 'Ticket prize', 'ticket': 'Ticket prize', 'spin-free': 'Free spin', 'badge': 'Badge reward',
      'coins-back': 'Coins back on a purchase', 'first-purchase': 'First purchase bonus', 'sale-coins': 'Coins for a sale you made',
      'checkout-hold': 'Used at Store checkout', 'checkout': 'Used at Store checkout', 'checkout-release': 'Returned from an unfinished checkout',
      'expired': 'Expired after a long time away', 'buy': 'Came with a purchase', 'streak': 'Streak reward', 'draw': 'Lucky draw prize',
      'ref': 'Friend invite', 'box': 'Gift box', 'explore': 'Visited a program page',
    };
    final hit = exact[r] ?? exact[head];
    if (hit != null) return hit;
    return r.isEmpty ? 'Coins' : _cap(r.replaceAll(RegExp(r'[_:\-.]+'), ' ').trim());
  }

  static const _actLabels = {
    'open': 'Daily check-in', 'ring_listen': 'Listened to a word to the end', 'ring_say': 'Said a word aloud',
    'ring_reflect': 'Saved or reflected on a word', 'word_of_day': 'Practised the word of the day', 'sound_bath': 'Sound Bath session',
    'pronounce80': 'Pronunciation score 80+', 'quote': 'Read the daily quote', 'read_meaning': 'Read a meaning to the end',
    'explore': 'Visited a program page', 'first_share': 'Shared a word', 'close_stage': 'Closed a practice stage',
    'profile_complete': 'Completed your profile', 'reminders_on': 'Turned on reminders', 'echo_first_post': 'First Echo Wall post',
    'feedback': 'Sent feedback', 'referral_welcome': 'Welcome gift from a friend\u2019s link', 'referral_friend': 'A friend joined with your link',
  };

  static String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

  static const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

  /// "30 Nov, 3:40 PM" in the phone's time.
  static String when(int ms) {
    if (ms <= 0) return '';
    final d = DateTime.fromMillisecondsSinceEpoch(ms).toLocal();
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    return '${d.day} ${_months[d.month - 1]}, $h:${d.minute.toString().padLeft(2, '0')} ${d.hour < 12 ? 'AM' : 'PM'}';
  }

  @override
  State<CoinsBody> createState() => _CoinsBodyState();
}

class _CoinsBodyState extends State<CoinsBody> {
  final _earnKey = GlobalKey();
  final _historyKey = GlobalKey();

  Map get _today => (widget.summary['today'] as Map?) ?? const {};
  Map get _config => (widget.summary['config'] as Map?) ?? const {};
  int get _coins => ((widget.summary['wallet'] as Map?)?['coins'] as num?)?.toInt() ?? 0;
  double? get _perRupee {
    final v = (_config['coinsPerRupee'] as num?)?.toDouble();
    return v != null && v > 0 ? v : null;
  }

  void _scrollTo(GlobalKey k) {
    final c = k.currentContext;
    if (c != null) Scrollable.ensureVisible(c, duration: const Duration(milliseconds: 450), curve: Curves.easeOutCubic, alignment: 0.02);
  }

  void _openStore() => NwsbLinks.tab(context, 3);

  /// Phone: one column, as always. Tablet with room: the wallet across the
  /// top, then the panes two by two.
  Widget _tabletPanes(BuildContext context, List<Widget> panes) {
    if (!isTablet(context) || MediaQuery.sizeOf(context).width < 860 || panes.length < 3) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: panes);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      panes.first,
      TabletTiles(minTile: 380, max: 2, gap: 0, children: panes.sublist(1)),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final acts = [for (final a in (_today['actions'] as List? ?? const [])) if (a is Map && _earnSpecs.containsKey(a['id'])) a];
    final daily = [for (final a in acts) if (a['per'] != 'once' && a['per'] != 'month') a];
    final once = [for (final a in acts) if (a['per'] == 'once' || a['per'] == 'month') a];
    final waiting = List<PendingEarn>.of(PendingCoins.instance.items);
    // Built in full (not lazily) so "Earn more" and the step buttons can
    // always scroll to their section.
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(0, 0, 0, 32),
      child: _tabletPanes(context, [
        _wallet(),
        if (waiting.isNotEmpty) _waiting(waiting),
        _howItWorks(waiting.isNotEmpty),
        _spend(),
        LuckyDrawGate(
          child: CoinsPane(
            eyebrow: 'Free to enter',
            title: 'Daily lucky draw',
            icon: 'gift',
            photo: groveOn ? CoinsPhotos.sunlit : CoinsPhotos.pink,
            child: Column(children: [
              _PictureCard(
                image: groveOn ? CoinsPhotos.sunlit : CoinsPhotos.pink,
                title: 'Enter today\u2019s draw',
                body: 'Free to enter. Winners are picked at random.',
                button: 'Enter',
                onTap: () => NwsbLinks.push(context, const LuckyDrawScreen()),
              ),
              _PictureCard(
                icon: Icons.emoji_events_rounded,
                title: 'Winners and reviews',
                body: 'See who won what and what they said.',
                button: 'See',
                onTap: () => NwsbLinks.push(context, const LuckyDrawWinnersScreen()),
              ),
            ]),
          ),
        ),
        KeyedSubtree(
          key: _earnKey,
          child: CoinsPane(
            key: const ValueKey('coins-earn'),
            eyebrow: 'Earn coins today',
            title: 'Things to do',
            icon: 'headphones',
            photo: groveOn ? CoinsPhotos.leaves : CoinsPhotos.blue,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (final a in daily) _earnCard(a),
              if (daily.isEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text('No coin activities are switched on today.', style: TextStyle(color: _dim))),
            ]),
          ),
        ),
        if (_ladder.isNotEmpty) _timeCard(),
        if (once.isNotEmpty)
          CoinsPane(
            key: const ValueKey('coins-once'),
            eyebrow: 'Once only',
            title: 'Bonus coins',
            icon: 'trophy',
            photo: groveOn ? CoinsPhotos.sunlit : CoinsPhotos.red,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [for (final a in once) _earnCard(a)]),
          ),
        KeyedSubtree(key: _historyKey, child: _history()),
      ]),
    );
  }

  /* ── wallet ── */

  Widget _wallet() {
    final earned = (_today['freeCoins'] as num?)?.toInt() ?? 0;
    final cap = ((_today['ceilingNow'] ?? _today['ceiling']) as num?)?.toInt() ?? 0;
    final left = (cap - earned).clamp(0, cap);
    final fx = FxBook.instance;
    final pr = _perRupee;
    return CoinsGlass(
      key: const ValueKey('coins-hero'),
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
      photo: groveOn ? CoinsPhotos.emerald : CoinsPhotos.blue,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        LayoutBuilder(builder: (context, box) {
          final details = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('IN YOUR WALLET', style: kKitEyebrow.copyWith(color: _dim)),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text('$_coins', style: TextStyle(color: _fg, fontSize: 42, fontWeight: FontWeight.w800, height: 1.05)),
            ),
            Text('coins', style: TextStyle(color: _dim, fontSize: 13)),
            if (pr != null) ...[
              const SizedBox(height: 6),
              Text('Worth up to ${fx.formatPrice((_coins / pr).floor(), whole: true)} off in the Store',
                  maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: _fg, fontSize: 13, fontWeight: FontWeight.w600)),
            ],
          ]);
          final size = box.maxWidth < 290 ? 108.0 : 136.0;
          return Row(children: [
            Expanded(child: details),
            const SizedBox(width: 12),
            SizedBox(
              width: size + 12,
              height: size + 16,
              child: Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
                Positioned(
                  right: 0,
                  top: 0,
                  child: Transform.rotate(
                    angle: 0.14,
                    child: CoinsPhoto(image: groveOn ? CoinsPhotos.sunlit : CoinsPhotos.pink,
                        width: size * 0.56, height: size * 0.74, radius: 16),
                  ),
                ),
                Positioned(
                  left: 0,
                  bottom: 0,
                  child: CoinsOrb(size: size),
                ),
              ]),
            ),
          ]);
        }),
        if (pr != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(color: coinsFill, borderRadius: BorderRadius.circular(12), border: Border.all(color: coinsLine)),
            child: Row(children: [
              IconlyIcon(Icons.swap_horiz_rounded, size: 16, color: _fg),
              const SizedBox(width: 8),
              Expanded(
                child: Text('${pr.round()} coins = ${fx.formatPrice(1, whole: true)} off \u00b7 used at Store checkout',
                    maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: _dim, fontSize: 12.5)),
              ),
            ]),
          ),
        ],
        const SizedBox(height: 14),
        LayoutBuilder(builder: (context, box) {
          final spend = KitActionPill('Spend coins', key: const Key('coins-spend'), icon: Icons.storefront_rounded, onTap: _openStore);
          final Widget earn = groveOn
            ? _CoinsGroveAction('Earn more', key: const Key('coins-earn-more'), onTap: () => _scrollTo(_earnKey))
            : KitActionPill('Earn more', key: const Key('coins-earn-more'), icon: Icons.south_rounded, primary: false, onTap: () => _scrollTo(_earnKey));
          // Side by side when both labels fit; stacked on narrow phones or large text.
          if (box.maxWidth < MediaQuery.textScalerOf(context).scale(280)) {
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [spend, const SizedBox(height: 10), earn]);
          }
          return Row(children: [Expanded(child: spend), const SizedBox(width: 10), Expanded(child: earn)]);
        }),
        if (cap > 0) ...[
          const SizedBox(height: 16),
          Text('Earned today $earned of $cap', style: TextStyle(color: _fg, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(left > 0 ? 'You can still earn $left coins today' : 'Today\u2019s limit reached. More tomorrow.', style: TextStyle(color: _dim, fontSize: 12.5)),
          const SizedBox(height: 8),
          _bar(earned / cap),
        ],
      ]),
    );
  }

  /// Coins earned but not collected yet: one tap opens the Collect card.
  Widget _waiting(List<PendingEarn> items) {
    final total = items.fold(0, (s, e) => s + e.coins);
    return CoinsPane(
      key: const ValueKey('coins-waiting'),
      eyebrow: 'Ready for you',
      title: 'Waiting to collect',
      icon: 'gift',
            photo: groveOn ? CoinsPhotos.sunlit : CoinsPhotos.orange,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final e in items)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: Row(children: [
              Expanded(child: Text(e.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: _fg, fontWeight: FontWeight.w600))),
              _CoinAmount(e.coins),
            ]),
          ),
        const SizedBox(height: 10),
        KitActionPill('Collect $total coins', key: const Key('coins-waiting-collect'), onTap: () => PendingCoins.instance.showWaiting()),
      ]),
    );
  }

  /* ── how it works ── */

  Widget _howItWorks(bool hasWaiting) {
    final steps = [
      _StepCard(
        n: '1',
        image: groveOn ? CoinsPhotos.leaves : CoinsPhotos.breath,
        title: 'Earn',
        body: 'Practise words, do the word of the day and more.',
        button: 'See what to do',
        onTap: () => _scrollTo(_earnKey),
      ),
      _StepCard(
        n: '2',
        image: groveOn ? CoinsPhotos.forest : CoinsPhotos.sunrise,
        title: 'Collect',
        body: 'Tap Collect on the card that pops up. Coins land here.',
        button: hasWaiting ? 'Collect now' : 'See my coins',
        onTap: hasWaiting ? () => PendingCoins.instance.showWaiting() : () => _scrollTo(_historyKey),
      ),
      _StepCard(
        n: '3',
        image: groveOn ? CoinsPhotos.sunlit : CoinsPhotos.blue,
        title: 'Spend',
        body: 'In the Store coins come off the price at checkout.',
        button: 'Open the Store',
        onTap: _openStore,
      ),
    ];
    return CoinsPane(
      key: const ValueKey('coins-how'),
      eyebrow: 'Three steps',
      title: 'How coins work',
      icon: 'sun',
            photo: groveOn ? CoinsPhotos.forest : CoinsPhotos.sunrise,
      padding: const EdgeInsets.fromLTRB(14, 16, 0, 14),
      child: SizedBox(
        // Grows with the phone's text size so no step text is cut off.
        height: 168 + MediaQuery.textScalerOf(context).scale(132),
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.only(right: 14),
          itemCount: steps.length,
          separatorBuilder: (_, __) => const SizedBox(width: 10),
          itemBuilder: (_, i) => steps[i],
        ),
      ),
    );
  }

  /* ── spend ── */

  Widget _spend() {
    final cart = (_config['cart'] as Map?) ?? const {};
    final noCoupon = (cart['noCouponCoinPct'] as num?)?.toInt() ?? 30;
    final bands = (cart['coinCapBands'] as List? ?? const []).whereType<Map>().map((b) => (b['pct'] as num?)?.toInt() ?? 0).toList();
    final withCoupon = bands.isEmpty ? null : bands.reduce((a, b) => a > b ? a : b);
    final pct = 'Up to $noCoupon% off${withCoupon != null && withCoupon > noCoupon ? ' ($withCoupon% with a coupon)' : ''}.';
    return CoinsPane(
      key: const ValueKey('coins-spend-pane'),
      eyebrow: 'Use them',
      title: 'Spend your coins',
      icon: 'store',
            photo: groveOn ? CoinsPhotos.sunlit : CoinsPhotos.pink,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _PictureCard(
          key: const Key('spend-store'),
          image: groveOn ? CoinsPhotos.sunlit : CoinsPhotos.blue,
          title: 'Store discount',
          body: '$pct Coins come off at checkout by themselves.',
          button: 'Open Store',
          onTap: _openStore,
        ),
        _PictureCard(
          key: const Key('spend-meanings'),
          image: groveOn ? CoinsPhotos.forest : CoinsPhotos.mist,
          alignment: const Alignment(0, 0.82),
          title: 'Meanings',
          body: 'Use coins on a word\u2019s full meaning.',
          button: 'Open',
          onTap: () => NwsbLinks.meanings(context),
        ),
        _PictureCard(
          key: const Key('spend-ebooks'),
          image: groveOn ? CoinsPhotos.emerald : CoinsPhotos.dusk,
          title: 'eBooks',
          body: 'Use coins on any NowssB eBook.',
          button: 'Open',
          onTap: () => NwsbLinks.ebooks(context),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text('Coins are not money: they can\u2019t be cashed out or sent, and expire after a long time without opening the app.',
              style: TextStyle(color: _faint, fontSize: 11.5, height: 1.35)),
        ),
      ]),
    );
  }

  /* ── earn ── */

  Widget _earnCard(Map a) {
    final id = '${a['id']}';
    final spec = _earnSpecs[id]!;
    final coins = (a['coins'] as num?)?.toInt() ?? 0;
    final limit = (a['limit'] as num?)?.toInt() ?? 1;
    final done = ((a['done'] as num?)?.toInt() ?? 0).clamp(0, limit);
    final per = '${a['per']}';
    final finished = done >= limit;
    final count = switch (per) {
      'once' => finished ? 'Done' : 'One time',
      'month' => '$done of $limit this month',
      _ => '$done of $limit today',
    };
    final waitingHere = PendingCoins.instance.items.any((e) => e.action == id);
    return _PictureCard(
      key: Key('earn-$id'),
      image: groveOn ? _groveEarnPhotos[id] ?? CoinsPhotos.leaves : spec.image,
      title: spec.title,
      body: spec.how,
      coins: coins,
      progress: per == 'once' ? null : (limit == 0 ? 0 : done / limit),
      count: count,
      done: finished && !waitingHere,
      button: waitingHere ? 'Collect' : spec.button,
      onTap: waitingHere ? () => PendingCoins.instance.showWaiting() : () => spec.go(context),
    );
  }

  List<Map> get _ladder {
    final live = (_today['ladder'] as List? ?? const []).whereType<Map>().toList();
    if (live.isNotEmpty) return live;
    return (_today['timeLadder'] as List? ?? const []).whereType<Map>().toList();
  }

  Widget _timeCard() {
    final now = (_today['minutes'] as num?)?.toInt() ?? 0;
    return CoinsPane(
      key: const ValueKey('coins-time'),
      eyebrow: 'Minutes add up',
      title: 'Time in the app',
      icon: 'hourglass',
            photo: groveOn ? CoinsPhotos.emerald : CoinsPhotos.forest,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _PictureCard(
          image: groveOn ? CoinsPhotos.leaves : CoinsPhotos.forest,
          title: 'You\u2019ve spent $now min today',
          body: 'Stay in NowssB (practise, listen, read) and collect coins at each step.',
          button: 'Keep practising',
          onTap: () => NwsbLinks.tab(context, 1),
        ),
        const SizedBox(height: 4),
        for (final t in _ladder) _ladderRow(t, now),
      ]),
    );
  }

  Widget _ladderRow(Map t, int now) {
    final mins = (t['minutes'] as num?)?.toInt() ?? 0;
    final coins = (t['coins'] as num?)?.toInt() ?? 0;
    final reached = t['reached'] == true || now >= mins;
    final claimed = t['claimed'] == true;
    Widget trailing;
    if (claimed) {
      trailing = const _DoneTag('Collected');
    } else if (reached) {
      trailing = _SmallButton('Collect', key: Key('ladder-$mins'), onTap: () async {
        await runReward(context, () => EconomyApi.call('claimTimeStep', {'minutes': mins}), title: '$mins minutes in the app');
        await EconomyMirror.instance.refresh();
      });
    } else {
      trailing = Text('${mins - now} min to go', style: TextStyle(color: _faint, fontSize: 12));
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(children: [
        IconlyIcon(claimed ? Icons.check_circle_rounded : Icons.timer_outlined, size: 18, color: claimed ? _fg : _dim),
        const SizedBox(width: 10),
        Expanded(child: Text('$mins minutes', overflow: TextOverflow.ellipsis, style: TextStyle(color: _fg, fontWeight: FontWeight.w600))),
        _CoinAmount(coins),
        const SizedBox(width: 10),
        trailing,
      ]),
    );
  }

  /* ── history ── */

  Widget _history() {
    final rows = [for (final r in (widget.summary['recentCoins'] as List? ?? const [])) if (r is Map && ((r['delta'] as num?) ?? 0) != 0) r];
    return CoinsPane(
      key: const ValueKey('coins-history'),
      eyebrow: 'Your latest coins',
      title: 'Where your coins came from',
      icon: 'history',
            photo: groveOn ? CoinsPhotos.leaves : CoinsPhotos.ocean,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (rows.isEmpty)
          Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: Text('Coins you earn and spend will be listed here.', style: TextStyle(color: _dim))),
        for (final r in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(color: coinsFill, shape: BoxShape.circle, border: Border.all(color: coinsLine)),
                child: IconlyIcon(((r['delta'] as num?) ?? 0) > 0 ? Icons.add_rounded : Icons.remove_rounded, size: 18, color: _fg),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(CoinsBody.reasonLabel('${r['reason'] ?? ''}'), maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: _fg, fontWeight: FontWeight.w600)),
                  if (CoinsBody.when((r['at'] as num?)?.toInt() ?? 0).isNotEmpty)
                    Text(CoinsBody.when((r['at'] as num?)?.toInt() ?? 0), style: TextStyle(color: _faint, fontSize: 11.5)),
                ]),
              ),
              const SizedBox(width: 8),
              _CoinAmount((r['delta'] as num).toInt(), signed: true),
            ]),
          ),
      ]),
    );
  }

  static Widget _bar(double v) => ClipRRect(
        borderRadius: BorderRadius.circular(99),
        child: LinearProgressIndicator(value: v.clamp(0.0, 1.0), minHeight: 4, color: _fg, backgroundColor: coinsLine),
      );
}

/// "+5" with the small NowssB coin; minus amounts read "−5".
class _CoinAmount extends StatelessWidget {
  const _CoinAmount(this.coins, {this.signed = false});
  final int coins;
  final bool signed;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        ClipOval(child: Image.asset(_coinAsset, width: 16, height: 16, fit: BoxFit.cover, cacheWidth: 48)),
        const SizedBox(width: 4),
        Text(coins < 0 ? '\u2212${-coins}' : '+$coins',
            style: TextStyle(color: coins < 0 && signed ? _dim : _fg, fontWeight: FontWeight.w800, fontSize: 14)),
      ]);
}

class _DoneTag extends StatelessWidget {
  const _DoneTag(this.label);
  final String label;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        IconlyIcon(Icons.check_circle_rounded, size: 16, color: _fg),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(color: _fg, fontWeight: FontWeight.w700, fontSize: 12.5)),
      ]);
}

/// A compact white pill button.
class _SmallButton extends StatelessWidget {
  const _SmallButton(this.label, {super.key, required this.onTap, this.primary = true});
  final String label;
  final VoidCallback onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            customBorder: const StadiumBorder(),
            child: Ink(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: ShapeDecoration(
                color: primary ? Colors.white : const Color(0x24FFFFFF),
                shape: StadiumBorder(side: primary ? BorderSide.none : const BorderSide(color: Color(0x40FFFFFF))),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                // Long labels or large text shrink to an ellipsis instead of
                // pushing the arrow off the pill.
                Flexible(
                  child: Text(label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: primary ? _ink : _fg, fontWeight: FontWeight.w800, fontSize: 13)),
                ),
                const SizedBox(width: 4),
                IconlyIcon(Icons.arrow_forward_rounded, size: 15, color: primary ? _ink : _fg),
              ]),
            ),
          ),
        ),
      );
}

/// A row card: picture, title, plain line, optional progress, and a button.
class _PictureCard extends StatelessWidget {
  const _PictureCard({
    super.key,
    this.image,
    this.icon,
    required this.title,
    required this.body,
    required this.button,
    required this.onTap,
    this.coins,
    this.progress,
    this.count,
    this.done = false,
    this.alignment = Alignment.center,
  });
  final Alignment alignment;
  final String? image;
  final IconData? icon;
  final String title;
  final String body;
  final String button;
  final VoidCallback onTap;
  final int? coins;
  final double? progress;
  final String? count;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final art = ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        width: 64,
        height: 64,
        child: image != null
            ? Image.asset(image!, fit: BoxFit.cover, alignment: alignment, cacheWidth: 200, errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFF15151A)))
            : Stack(fit: StackFit.expand, children: [
                Image.asset(groveOn ? CoinsPhotos.emerald : CoinsPhotos.orange, fit: BoxFit.cover, cacheWidth: 200),
                const ColoredBox(color: Color(0x59031F2B)),
                const Center(child: NowssbIcon('trophy', size: 24, color: Colors.white)),
              ]),
      ),
    );
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 5),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: coinsFill,
        image: DecorationImage(
          image: ResizeImage(AssetImage(image ?? CoinsPhotos.orange), width: 300),
          fit: BoxFit.cover,
          opacity: groveOn ? 0.10 : 0.20,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: coinsLine),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Opacity(opacity: done ? 0.55 : 1, child: art),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: _fg, fontWeight: FontWeight.w700, fontSize: 15))),
              if (coins != null) ...[const SizedBox(width: 6), _CoinAmount(coins!)],
            ]),
            const SizedBox(height: 3),
            Text(body, style: TextStyle(color: _dim, fontSize: 12.5, height: 1.3)),
            if (progress != null) ...[
              const SizedBox(height: 8),
              _CoinsBodyState._bar(progress!),
            ],
            const SizedBox(height: 8),
            LayoutBuilder(
              builder: (context, box) => Row(children: [
                Expanded(child: Text(count ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: _faint, fontSize: 11.5))),
                if (done)
                  const _DoneTag('Done')
                else
                  // Never wider than the card: with large text the label
                  // ellipsizes instead of overflowing.
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: box.maxWidth * 0.7),
                    child: _SmallButton(button, onTap: onTap),
                  ),
              ]),
            ),
          ]),
        ),
      ]),
    );
  }
}

/// One of the three "How coins work" steps: a picture on top, then the step.
class _StepCard extends StatelessWidget {
  const _StepCard({required this.n, required this.image, required this.title, required this.body, required this.button, required this.onTap, this.contain = false});
  final String n;
  final String image;
  final String title;
  final String body;
  final String button;
  final VoidCallback onTap;
  final bool contain;

  @override
  Widget build(BuildContext context) => Container(
        width: 210,
        decoration: BoxDecoration(
          color: coinsFill,
          borderRadius: BorderRadius.circular(20),
        ),
        foregroundDecoration: BoxDecoration(borderRadius: BorderRadius.circular(20), border: Border.all(color: coinsLine),),
        clipBehavior: Clip.antiAlias,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(
            height: 118,
            child: Stack(fit: StackFit.expand, children: [
              ColoredBox(
                color: const Color(0xFF0A0A0D),
                child: Padding(
                  padding: EdgeInsets.all(contain ? 12 : 0),
                  child: contain
                      ? Center(child: ClipOval(child: Image.asset(image, fit: BoxFit.cover, cacheWidth: 300)))
                      : Image.asset(image, fit: BoxFit.cover, cacheWidth: 420),
                ),
              ),
              Positioned(
                left: 10,
                top: 10,
                child: Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  child: Text(n, style: const TextStyle(color: _ink, fontWeight: FontWeight.w800)),
                ),
              ),
            ]),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: _fg, fontWeight: FontWeight.w800, fontSize: 17)),
                const SizedBox(height: 4),
                Expanded(child: Text(body, style: TextStyle(color: _dim, fontSize: 12.5, height: 1.3))),
                _SmallButton(button, onTap: onTap),
              ]),
            ),
          ),
        ]),
      );
}

class _CoinsGroveAction extends StatelessWidget {
  const _CoinsGroveAction(this.label, {super.key, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 46,
        child: OutlinedButton(
          onPressed: onTap,
          style: OutlinedButton.styleFrom(
            foregroundColor: kGroveInk,
            backgroundColor: const Color(0x80FFFFFF),
            side: const BorderSide(color: kGroveDeep),
            shape: const StadiumBorder(),
            padding: const EdgeInsets.symmetric(horizontal: 12),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            const IconlyIcon(Icons.south_rounded, size: 18, color: kGroveInk),
            const SizedBox(width: 8),
            Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: kGroveInk, fontWeight: FontWeight.w800, fontSize: 14.5))),
          ]),
        ),
      );
}
