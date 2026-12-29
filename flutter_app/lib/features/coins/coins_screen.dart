/// Coins: what you have, what it is worth, how to spend it and how to earn
/// more today, every row with an icon and an action that opens the real
/// place. Every number comes from the server `summary` (EconomyMirror);
/// nothing is a default shown as live. Coins are never money: the Store rule
/// is how much of a price they may cover, enforced by the server checkout.
///
/// Earn rows are shown only for activities the app really reports (the
/// rest have no way to be done yet, so they are left out).
library;

import 'package:nowssb/widgets/nowssb_icon.dart';
import 'package:flutter/material.dart';
import 'coins_style.dart';
import '../../screens/ultra/ultra_kit.dart';
import '../../widgets/top_picks_3d_pages.dart' show TopPicks3dPalette;
import '../../screens/nwsb_sign_in_sheet.dart';
import '../../theme/grove.dart';
import '../../shell/tablet.dart' show isTablet, TabletTiles;

import '../../data/content.dart';
import '../../data/home_widget_sync.dart';
import '../../screens/practice_player.dart';
import '../../screens/quotes_live.dart' show QuotesWeekScreen;
import '../../shell/nwsb_links.dart';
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

Color get _dim => coinsSubtext;
Color get _fg => coinsText;

class CoinsScreen extends StatefulWidget {
  const CoinsScreen({super.key});

  @override
  State<CoinsScreen> createState() => _CoinsScreenState();
}

class _CoinsScreenState extends State<CoinsScreen> {
  @override
  void initState() {
    super.initState();
    if (EconomyMirror.instance.uid != null)
      EconomyMirror.instance.refreshIfStale();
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
        listenable: Listenable.merge(
            [EconomyMirror.instance, FxBook.instance, PendingCoins.instance]),
        builder: (context, _) {
          final m = EconomyMirror.instance;
          if (m.uid == null) {
            return _CoinsSignedOut(onSignIn: _signIn);
          }
          final summary = m.summary;
          if (summary['today'] is! Map) return const _CoinsLoading();
          return RefreshIndicator(
            onRefresh: m.refresh,
            color: groveOn ? kGroveDeep : U.ink,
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
  Widget build(BuildContext context) => ListView(
        padding: EdgeInsets.fromLTRB(
            20, 16, 20, 32 + MediaQuery.paddingOf(context).bottom),
        children: [
          CoinsCard(
            seed: 'Sign in to see your coins',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(children: [
                  Container(
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: groveOn
                          ? Colors.white.withValues(alpha: 0.18)
                          : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: NowssbIcon('wallet',
                        size: 21, color: groveOn ? _fg : U.ink),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text('Sign in to see your coins',
                        style: uText(16, FontWeight.w600, color: _fg)),
                  ),
                ]),
                const SizedBox(height: 10),
                Text(
                    'Sign in to see your coins. Coins are kept on your account, so they follow you to any phone.',
                    style:
                        uText(13.5, FontWeight.w500, color: _dim, height: 1.4)),
                const SizedBox(height: 16),
                CoinsButton('Sign in',
                    key: const Key('coins-sign-in'),
                    onTap: onSignIn,
                    expand: true,
                    white: true),
              ],
            ),
          ),
          const SizedBox(height: 8),
          URow(
            title: 'How coins work',
            subtitle: 'Earn, collect and spend coins',
            icon: Icons.info_rounded,
            onTap: () => showCoinsHowTo(context),
            fullText: true,
          ),
        ],
      );
}

class _CoinsLoading extends StatelessWidget {
  const _CoinsLoading();

  @override
  Widget build(BuildContext context) => ListView(
        padding:
            EdgeInsets.only(bottom: 32 + MediaQuery.paddingOf(context).bottom),
        children: [
          CoinsSection(
            title: 'Your wallet',
            children: [
              CoinsRow(
                icon: 'hourglass',
                title: 'Loading your coins',
                subtitle: 'Your balance and recent activity will appear here.',
              ),
              CoinsRow(
                key: const Key('coins-refresh'),
                icon: 'refresh',
                title: 'Refresh',
                subtitle: 'Check your coins again',
                onTap: () => EconomyMirror.instance.refresh(),
              ),
            ],
          ),
        ],
      );
}

/// Back, title and the "?" that opens the simple how-to.
class CoinsHeader extends StatelessWidget {
  const CoinsHeader({super.key});

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: Colors.white,
        child: UTopBar(
          title: 'Coins',
          onBack: () => Navigator.of(context).maybePop(),
          actions: [
            Semantics(
              button: true,
              label: 'How coins work',
              child: URoundIcon(
                key: const Key('coins-help'),
                icon: Icons.question_mark_rounded,
                tooltip: 'How coins work',
                onTap: () => showCoinsHowTo(context),
              ),
            ),
          ],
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
    return Container(
      key: const Key('coins-howto-sheet'),
      constraints:
          BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      padding: EdgeInsets.fromLTRB(20, 10, 20, 16 + bottom),
      // When the steps are taller than the sheet (large text, small phone)
      // the scroll view takes the drag, so a swipe down from the top of the
      // list would never reach the sheet. Pulling down past the top closes it.
      child: NotificationListener<ScrollNotification>(
        onNotification: (n) {
          final pulledDown = (n is OverscrollNotification &&
                  n.overscroll < 0 &&
                  n.dragDetails != null) ||
              (n is ScrollUpdateNotification &&
                  n.dragDetails != null &&
                  n.metrics.pixels < -24);
          if (pulledDown && (ModalRoute.of(context)?.isCurrent ?? false)) {
            Navigator.of(context).maybePop();
          }
          return false;
        },
        child: SingleChildScrollView(
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                          color: U.line,
                          borderRadius: BorderRadius.circular(9))),
                ),
                const SizedBox(height: 16),
                Text('How coins work',
                    style: uText(21, FontWeight.w700,
                        color: U.ink, spacing: -0.3)),
                const SizedBox(height: 10),
                const CoinsRow(
                  icon: 'meditate',
                  title: 'Earn',
                  subtitle:
                      'Practise in the app: listen to a word, say it aloud, do the word of the day. Each activity on this page has a Do it button that takes you there.',
                ),
                const CoinsRow(
                  icon: 'add_circle',
                  title: 'Collect',
                  subtitle:
                      'When you finish one, a Collect card pops up. Tap Collect and the coins go into your wallet.',
                ),
                CoinsRow(
                  icon: 'cart',
                  title: 'Spend',
                  subtitle:
                      'Open the Store and add something to your cart. Coins come off the price by themselves at checkout: up to 30%, or 40% with a coupon. 10 coins take ${FxBook.instance.formatPrice(1, whole: true)} off.',
                ),
                const CoinsRow(
                  icon: 'info',
                  title: 'Good to know',
                  subtitle:
                      'Coins are not money. They can’t be cashed out or sent, and there is a daily limit on how many you can earn.',
                ),
                const SizedBox(height: 14),
                UPillButton(
                  key: const Key('coins-howto-close'),
                  label: 'Got it',
                  light: false,
                  solid: true,
                  height: 48,
                  expand: true,
                  onTap: () => Navigator.of(context).maybePop(),
                ),
              ]),
        ),
      ),
    );
  }
}

/// One earn activity the app really reports, and where to go to do it.
class _EarnSpec {
  const _EarnSpec(this.title, this.how, this.button, this.go);
  final String title;
  final String how;
  final String button;
  final void Function(BuildContext) go;
}

void _openTodaysWord(BuildContext c) {
  final w =
      HomeWidgetSync.wordFor(DateTime.now(), ContentStore.instance.library);
  if (w == null) {
    NwsbLinks.tab(c, 1);
    return;
  }
  NwsbLinks.push(
      c,
      PracticePlayerScreen(
          words: [w], title: 'Word of the day', showIntro: false));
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
  'open': _EarnSpec(
      'Daily check-in',
      'Open NowssB once a day. Your coins are offered as soon as you open the app.',
      'Collect',
      (c) => reportEarn('open')),
  'ring_listen': _EarnSpec(
      'Listen to a word',
      'Play any word in Practice and let it finish to the end.',
      'Do it',
      (c) => NwsbLinks.tab(c, 1)),
  'ring_say': const _EarnSpec(
      'Say a word aloud',
      'In the player tap Practice, then say the word after the 3-2-1.',
      'Do it',
      _openTodaysWord),
  'word_of_day': const _EarnSpec('Word of the day',
      'Play today\u2019s word to the end.', 'Do it', _openTodaysWord),
  'pronounce80': const _EarnSpec(
      'Score 80 or more',
      'Say a word in Practice and get a score of 80+. Counts up to 5 times a day.',
      'Do it',
      _openTodaysWord),
  'quote': _EarnSpec(
      'Today\u2019s quote',
      'Open today\u2019s quote and tap Like or Save.',
      'Do it',
      (c) => NwsbLinks.push(c, const QuotesWeekScreen())),
  'first_share': _EarnSpec(
      'Share a word',
      'Open a word in the Store and share it with a friend.',
      'Do it',
      (c) => NwsbLinks.tab(c, 3)),
  'profile_complete': const _EarnSpec('Complete your profile',
      'Add your name and a photo.', 'Do it', _openProfile),
  'reminders_on': const _EarnSpec(
      'Turn on reminders',
      'Let NowssB remind you to practise. Tap Do it: if reminders are already on, collect straight away.',
      'Do it',
      _remindersOn),
  'echo_first_post': _EarnSpec(
      'First Echo Wall post',
      'Write your first post on the Echo Wall.',
      'Do it',
      (c) => NwsbLinks.push(c, const EchoWallScreen())),
};

const _earnIcons = <String, String>{
  'open': 'calendar',
  'ring_listen': 'headphones',
  'ring_say': 'mic',
  'word_of_day': 'sun',
  'pronounce80': 'target',
  'quote': 'quote',
  'first_share': 'share',
  'profile_complete': 'profile',
  'reminders_on': 'bell',
  'echo_first_post': 'chat',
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
    if (head == 'act' || head == 'action')
      return _actLabels[tail.split(':').first] ?? 'An activity in the app';
    String num(String prefix) => r.substring(prefix.length);
    if (r.startsWith('time-')) return '${num('time-')} minutes in the app';
    if (r.startsWith('streak-')) return '${num('streak-')}-day streak reward';
    if (r.startsWith('sharer-')) return 'Shared with ${num('sharer-')} friends';
    if (r.startsWith('echo-likes-'))
      return 'Echo Wall post got ${num('echo-likes-')} likes';
    if (r.startsWith('renewal-')) return 'Renewed your plan';
    if (r.startsWith('target-')) return 'Hit a sales target';
    if (r.startsWith('partner')) return 'Partner level reward';
    if (r.startsWith('spend:scratch')) return 'Bought a scratch card';
    if (r == 'spend:streak-restore') return 'Repaired your streak';
    if (head == 'spend') return 'Spent in the app';
    if (head == 'mastery')
      return tail.isEmpty
          ? 'Word mastery'
          : 'Word mastery: ${_cap(tail.split(':').first)}';
    const exact = {
      'daily-login': 'Daily check-in',
      'login': 'Daily check-in',
      'ladder': 'Time in the app',
      'time': 'Time in the app',
      'comeback': 'Welcome back gift',
      'friend-active': 'A friend you invited practised',
      'quest': 'Finished a quest',
      'weekly-chest': 'Weekly chest',
      'monthly-mark': 'Monthly practice reward',
      'set': 'Finished a word set',
      'season': 'Season reward',
      'league': 'Weekly league prize',
      'welcome': 'Welcome gift',
      'welcome-ticket': 'Welcome ticket',
      'scratch-floor': 'Scratch card prize',
      'scratch': 'Scratch card prize',
      'reverse': 'Taken back after a refund',
      'pass-swap': 'Gift swapped for coins',
      'fragment25': '25 minutes in the app: bonus draw',
      'luckyDraw': 'Lucky draw prize',
      'gift': 'Gift code',
      'chance': 'Ticket prize',
      'ticket': 'Ticket prize',
      'spin-free': 'Free spin',
      'badge': 'Badge reward',
      'coins-back': 'Coins back on a purchase',
      'first-purchase': 'First purchase bonus',
      'sale-coins': 'Coins for a sale you made',
      'checkout-hold': 'Used at Store checkout',
      'checkout': 'Used at Store checkout',
      'checkout-release': 'Returned from an unfinished checkout',
      'expired': 'Expired after a long time away',
      'buy': 'Came with a purchase',
      'streak': 'Streak reward',
      'draw': 'Lucky draw prize',
      'ref': 'Friend invite',
      'box': 'Gift box',
      'explore': 'Visited a program page',
    };
    final hit = exact[r] ?? exact[head];
    if (hit != null) return hit;
    return r.isEmpty
        ? 'Coins'
        : _cap(r.replaceAll(RegExp(r'[_:\-.]+'), ' ').trim());
  }

  static const _actLabels = {
    'open': 'Daily check-in',
    'ring_listen': 'Listened to a word to the end',
    'ring_say': 'Said a word aloud',
    'ring_reflect': 'Saved or reflected on a word',
    'word_of_day': 'Practised the word of the day',
    'sound_bath': 'Sound Bath session',
    'pronounce80': 'Pronunciation score 80+',
    'quote': 'Read the daily quote',
    'read_meaning': 'Read a meaning to the end',
    'explore': 'Visited a program page',
    'first_share': 'Shared a word',
    'close_stage': 'Closed a practice stage',
    'profile_complete': 'Completed your profile',
    'reminders_on': 'Turned on reminders',
    'echo_first_post': 'First Echo Wall post',
    'feedback': 'Sent feedback',
    'referral_welcome': 'Welcome gift from a friend\u2019s link',
    'referral_friend': 'A friend joined with your link',
  };

  static String _cap(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec'
  ];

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
  int get _coins =>
      ((widget.summary['wallet'] as Map?)?['coins'] as num?)?.toInt() ?? 0;
  double? get _perRupee {
    final v = (_config['coinsPerRupee'] as num?)?.toDouble();
    return v != null && v > 0 ? v : null;
  }

  void _scrollTo(GlobalKey k) {
    final c = k.currentContext;
    if (c != null)
      Scrollable.ensureVisible(c,
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeOutCubic,
          alignment: 0.02);
  }

  void _openStore() => NwsbLinks.tab(context, 3);

  /// Phone: one column, as always. Tablet with room: the wallet across the
  /// top, then the panes two by two.
  Widget _tabletPanes(BuildContext context, List<Widget> panes) {
    if (!isTablet(context) ||
        MediaQuery.sizeOf(context).width < 860 ||
        panes.length < 3) {
      return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch, children: panes);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      panes.first,
      TabletTiles(minTile: 380, max: 2, gap: 0, children: panes.sublist(1)),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final acts = [
      for (final a in (_today['actions'] as List? ?? const []))
        if (a is Map && _earnSpecs.containsKey(a['id'])) a
    ];
    final daily = [
      for (final a in acts)
        if (a['per'] != 'once' && a['per'] != 'month') a
    ];
    final once = [
      for (final a in acts)
        if (a['per'] == 'once' || a['per'] == 'month') a
    ];
    final waiting = List<PendingEarn>.of(PendingCoins.instance.items);
    // Built in full (not lazily) so "Earn more" and the step buttons can
    // always scroll to their section.
    return ColoredBox(
      color: Colors.white,
      child: DefaultTextStyle.merge(
        style: uText(14, FontWeight.w500, color: U.ink),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
              0, 0, 0, 32 + MediaQuery.paddingOf(context).bottom),
          child: _tabletPanes(context, [
            _wallet(),
            if (waiting.isNotEmpty) _waiting(waiting),
            _howItWorks(waiting.isNotEmpty),
            _spend(),
            LuckyDrawGate(
              child: CoinsSection(
                title: 'Daily lucky draw',
                children: [
                  CoinsRow(
                    icon: 'ticket',
                    title: 'Enter today’s draw',
                    subtitle: 'Free to enter. Winners are picked at random.',
                    onTap: () =>
                        NwsbLinks.push(context, const LuckyDrawScreen()),
                  ),
                  CoinsRow(
                    icon: 'trophy',
                    title: 'Winners and reviews',
                    subtitle: 'See who won what and what they said.',
                    onTap: () =>
                        NwsbLinks.push(context, const LuckyDrawWinnersScreen()),
                  ),
                ],
              ),
            ),
            KeyedSubtree(
              key: _earnKey,
              child: CoinsSection(
                key: const ValueKey('coins-earn'),
                title: 'Things to do',
                children: [
                  for (final a in daily) _earnCard(a),
                  if (daily.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text('No coin activities are switched on today.',
                          style: uText(12.5, FontWeight.w500, color: U.ink2)),
                    ),
                ],
              ),
            ),
            if (_ladder.isNotEmpty) _timeCard(),
            if (once.isNotEmpty)
              CoinsSection(
                key: const ValueKey('coins-once'),
                title: 'Bonus coins',
                children: [for (final a in once) _earnCard(a)],
              ),
            KeyedSubtree(key: _historyKey, child: _history()),
          ]),
        ),
      ),
    );
  }

  /* ── wallet ── */

  Widget _wallet() {
    final earned = (_today['freeCoins'] as num?)?.toInt() ?? 0;
    final cap =
        ((_today['ceilingNow'] ?? _today['ceiling']) as num?)?.toInt() ?? 0;
    final left = (cap - earned).clamp(0, cap);
    final fx = FxBook.instance;
    final pr = _perRupee;
    return Column(
      key: const ValueKey('coins-hero'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CoinsSection(
          title: 'Your wallet',
          children: [
            CoinsRow(
              icon: 'wallet',
              title: '$_coins coins',
              titleWidget: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 5,
                children: [
                  Text('$_coins',
                      style: uText(18, FontWeight.w700, color: _fg)),
                  Text('coins',
                      style: uText(15.5, FontWeight.w600, color: _fg)),
                ],
              ),
              subtitle: pr == null
                  ? null
                  : 'Worth up to ${fx.formatPrice((_coins / pr).floor(), whole: true)} off in the Store',
            ),
            if (pr != null)
              CoinsRow(
                icon: 'swap',
                title:
                    '${pr.round()} coins = ${fx.formatPrice(1, whole: true)} off',
                subtitle: 'Used at Store checkout',
              ),
            if (cap > 0)
              CoinsRow(
                icon: 'chart',
                title: 'Earned today $earned of $cap',
                subtitle: left > 0
                    ? 'You can still earn $left coins today'
                    : 'Today’s limit reached. More tomorrow.',
                supplement: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: _bar(earned / cap)),
              ),
            CoinsRow(
              key: const Key('coins-spend'),
              icon: 'store',
              title: 'Spend coins',
              subtitle: 'Go to the Store',
              onTap: _openStore,
            ),
            CoinsRow(
              key: const Key('coins-earn-more'),
              icon: 'trending_up',
              title: 'Earn more',
              subtitle: 'See things to do today',
              onTap: () => _scrollTo(_earnKey),
            ),
          ],
        ),
      ],
    );
  }

  /// Coins earned but not collected yet: one tap opens the Collect card.
  Widget _waiting(List<PendingEarn> items) {
    final total = items.fold(0, (s, e) => s + e.coins);
    return CoinsSection(
      key: const ValueKey('coins-waiting'),
      title: 'Waiting to collect',
      children: [
        for (final e in items)
          CoinsRow(
            icon: _earnIcons[e.action] ?? 'inbox',
            title: e.label,
            trailing: _CoinAmount(e.coins),
          ),
        CoinsRow(
          key: const Key('coins-waiting-collect'),
          icon: 'coin',
          title: 'Collect $total coins',
          subtitle: 'Add them to your wallet',
          onTap: () => PendingCoins.instance.showWaiting(),
        ),
      ],
    );
  }

  /* ── how it works ── */

  Widget _howItWorks(bool hasWaiting) => CoinsSection(
        key: const ValueKey('coins-how'),
        title: 'How coins work',
        children: [
          CoinsRow(
            icon: 'meditate',
            title: 'Earn',
            subtitle: 'Practise words, do the word of the day and more.',
            onTap: () => _scrollTo(_earnKey),
          ),
          CoinsRow(
            icon: 'add_circle',
            title: 'Collect',
            subtitle: 'Tap Collect on the card that pops up. Coins land here.',
            onTap: hasWaiting
                ? () => PendingCoins.instance.showWaiting()
                : () => _scrollTo(_historyKey),
          ),
          CoinsRow(
            icon: 'cart',
            title: 'Spend',
            subtitle: 'In the Store coins come off the price at checkout.',
            onTap: _openStore,
          ),
        ],
      );

  /* ── spend ── */

  Widget _spend() {
    final cart = (_config['cart'] as Map?) ?? const {};
    final noCoupon = (cart['noCouponCoinPct'] as num?)?.toInt() ?? 30;
    final bands = (cart['coinCapBands'] as List? ?? const [])
        .whereType<Map>()
        .map((b) => (b['pct'] as num?)?.toInt() ?? 0)
        .toList();
    final withCoupon =
        bands.isEmpty ? null : bands.reduce((a, b) => a > b ? a : b);
    final pct =
        'Up to $noCoupon% off${withCoupon != null && withCoupon > noCoupon ? ' ($withCoupon% with a coupon)' : ''}.';
    return CoinsSection(
      key: const ValueKey('coins-spend-pane'),
      title: 'Spend your coins',
      children: [
        CoinsRow(
          key: const Key('spend-store'),
          icon: 'tag',
          title: 'Store discount',
          subtitle: '$pct Coins come off at checkout by themselves.',
          onTap: _openStore,
        ),
        CoinsRow(
          key: const Key('spend-meanings'),
          icon: 'translate',
          title: 'Meanings',
          subtitle: 'Use coins on a word’s full meaning.',
          onTap: () => NwsbLinks.meanings(context),
        ),
        CoinsRow(
          key: const Key('spend-ebooks'),
          icon: 'book',
          title: 'eBooks',
          subtitle: 'Use coins on any NowssB eBook.',
          onTap: () => NwsbLinks.ebooks(context),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
              'Coins are not money: they can’t be cashed out or sent, and expire after a long time without opening the app.',
              style: uText(12.5, FontWeight.w500, color: U.ink2, height: 1.35)),
        ),
      ],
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
    final completed = finished && !waitingHere;
    final VoidCallback act = waitingHere
        ? () => PendingCoins.instance.showWaiting()
        : () => spec.go(context);
    return CoinsRow(
      key: Key('earn-$id'),
      icon: _earnIcons[id] ?? 'coin',
      title: spec.title,
      subtitle: spec.how,
      supplement: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('+$coins coins · $count',
                style: uText(12.5, FontWeight.w600, color: _fg, height: 1.3)),
            if (per != 'once') ...[
              const SizedBox(height: 6),
              _bar(limit == 0 ? 0 : done / limit),
            ],
          ],
        ),
      ),
      trailing: completed
          ? const _DoneTag('Done')
          : CoinsButton(waitingHere ? 'Collect' : spec.button, onTap: act),
    );
  }

  List<Map> get _ladder {
    final live =
        (_today['ladder'] as List? ?? const []).whereType<Map>().toList();
    if (live.isNotEmpty) return live;
    return (_today['timeLadder'] as List? ?? const [])
        .whereType<Map>()
        .toList();
  }

  Widget _timeCard() {
    final now = (_today['minutes'] as num?)?.toInt() ?? 0;
    return CoinsSection(
      key: const ValueKey('coins-time'),
      title: 'Time in the app',
      children: [
        CoinsRow(
          icon: 'clock',
          title: 'You’ve spent $now min today',
          subtitle:
              'Stay in NowssB (practise, listen, read) and collect coins at each step.',
          onTap: () => NwsbLinks.tab(context, 1),
        ),
        for (final (i, t) in _ladder.indexed) _ladderRow(t, now, i),
      ],
    );
  }

  static const _ladderIcons = [
    'timer',
    'hourglass',
    'fire',
    'lightning',
    'star',
    'moon',
    'flag'
  ];

  Widget _ladderRow(Map t, int now, int index) {
    final mins = (t['minutes'] as num?)?.toInt() ?? 0;
    final coins = (t['coins'] as num?)?.toInt() ?? 0;
    final reached = t['reached'] == true || now >= mins;
    final claimed = t['claimed'] == true;
    final Widget trailing;
    if (claimed) {
      trailing = const _DoneTag('Collected');
    } else if (reached) {
      trailing =
          CoinsButton('Collect', key: Key('ladder-$mins'), onTap: () async {
        await runReward(
            context, () => EconomyApi.call('claimTimeStep', {'minutes': mins}),
            title: '$mins minutes in the app');
        await EconomyMirror.instance.refresh();
      });
    } else {
      trailing = Text('${mins - now} min to go',
          style: uText(12.5, FontWeight.w500, color: _dim));
    }
    return CoinsRow(
      icon: index < _ladderIcons.length ? _ladderIcons[index] : null,
      title: '$mins minutes',
      subtitle: '+$coins coins',
      trailing: trailing,
    );
  }

  /* ── history ── */

  static String _historyIcon(Map r) {
    final reason = '${r['reason'] ?? ''}';
    final cut = reason.indexOf(':');
    final head = cut < 0 ? reason : reason.substring(0, cut);
    final tail = cut < 0 ? '' : reason.substring(cut + 1).split(':').first;
    if ((head == 'act' || head == 'action') && _earnIcons.containsKey(tail))
      return _earnIcons[tail]!;
    if (reason.startsWith('time-') || reason.startsWith('fragment'))
      return 'clock';
    if (head == 'checkout' || head == 'checkout-hold') return 'cart';
    if (head == 'explore' ||
        ((head == 'act' || head == 'action') && tail == 'explore'))
      return 'globe';
    return ((r['delta'] as num?) ?? 0) > 0 ? 'plus' : 'minus';
  }

  Widget _history() {
    final rows = [
      for (final r in (widget.summary['recentCoins'] as List? ?? const []))
        if (r is Map && ((r['delta'] as num?) ?? 0) != 0) r
    ];
    return CoinsSection(
      key: const ValueKey('coins-history'),
      title: 'Where your coins came from',
      children: [
        if (rows.isEmpty)
          const CoinsRow(
            icon: 'history',
            title: 'No coin history yet',
            subtitle: 'Coins you earn and spend will be listed here.',
          ),
        for (final r in rows)
          CoinsRow(
            icon: _historyIcon(r),
            title: CoinsBody.reasonLabel('${r['reason'] ?? ''}'),
            subtitle: CoinsBody.when((r['at'] as num?)?.toInt() ?? 0),
            trailing: _CoinAmount((r['delta'] as num).toInt()),
          ),
      ],
    );
  }

  static Widget _bar(double v) => ClipRRect(
        borderRadius: BorderRadius.circular(99),
        child: LinearProgressIndicator(
          value: v.clamp(0.0, 1.0),
          minHeight: 4,
          color: groveOn ? TopPicks3dPalette.cream : U.ink,
          backgroundColor:
              groveOn ? Colors.white.withValues(alpha: 0.25) : U.line,
        ),
      );
}

class _CoinAmount extends StatelessWidget {
  const _CoinAmount(this.coins);
  final int coins;

  @override
  Widget build(BuildContext context) => Text(
        coins < 0 ? '−${-coins}' : '+$coins',
        style: uText(14, FontWeight.w600, color: _fg),
      );
}

class _DoneTag extends StatelessWidget {
  const _DoneTag(this.label);
  final String label;

  @override
  Widget build(BuildContext context) => Text(
        label,
        style: uText(12.5, FontWeight.w600, color: _fg),
      );
}
