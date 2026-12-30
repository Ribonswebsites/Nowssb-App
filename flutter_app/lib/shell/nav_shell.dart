/// The bottom nav — #ig-bottomnav. Five destinations, the active one gold.
library;
import 'package:nowssb/widgets/nowssb_icon.dart';
import '../screens/ultra/ultra_home.dart';
import '../screens/ultra/ultra_kit.dart' show ultraSimpleOn;
import '../screens/ultra/ultra_nav.dart';

import '../theme/fashion_trending.dart';
import '../features/economy/coin_collect.dart';
import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import '../widgets/hero_glass.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/tokens.dart';
import 'shell_back.dart';
import 'open_profile.dart';
import 'tablet_frame.dart';
import 'tablet_dashboard.dart';
import '../data/settings.dart';
import '../data/content.dart';
import '../data/home_widget_sync.dart';
import '../data/models.dart';
import '../screens/home_fashion.dart';
import '../screens/fashion_v2/trend_v2_kit.dart' show TrendV2BottomDock;
import '../data/app_haptics.dart';
import '../screens/home_normal.dart';
import '../screens/sound_library.dart';
import '../screens/practice.dart';
import '../screens/practice_player.dart';
import '../screens/mini_expand_page.dart';
import '../screens/profile.dart';
import '../screens/quotes_live.dart';
import '../screens/splash.dart';
import '../screens/store.dart';
import '../screens/store/normal_store/normal_store_theme.dart';
import '../screens/app_settings.dart';
import '../screens/store/cart_pages.dart';
import '../screens/store/meaning_store.dart';
import '../features/notifications/notif_router.dart';
import '../widgets/pool_hud.dart';
import '../widgets/mini_player_pill.dart';
import '../widgets/mini_player_word_list.dart';
import '../widgets/nwsb_icon.dart';
import '../data/phone_notifications.dart';
import '../data/playback_session.dart';
import '../admin/template/editable.dart';
import '../features/economy/reward_fx.dart';

class NavShell extends StatefulWidget {
  const NavShell({super.key});
  @override
  State<NavShell> createState() => _NavShellState();
}

/// Lets any screen move the shell to another destination without knowing how
/// the shell is built. The home's sections use it: pressing "Enter the Store"
/// goes to the Store tab rather than nowhere.
bool _installOpenUserProfile() {
  kOpenUserProfile ??= (context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const ProfileScreen()),
    );
  };
  return true;
}

// ignore: unused_element
final _openProfileInstalled = _installOpenUserProfile();

class NavScope extends InheritedWidget {

  const NavScope({super.key, required this.go, required super.child});

  /// 0 Connect · 1 Practice · 2 Library · 3 Store · 4 Profile
  final void Function(int) go;

  /// Switch the bottom-nav tab from anywhere — including pages pushed on
  /// the root navigator (Progress, Settings → Profile, Library, Routines,
  /// admin preview), where there is no NavScope above: pop back to the
  /// shell first, then switch.
  static void goTo(BuildContext context, int i) {
    final local = context.getInheritedWidgetOfExactType<NavScope>();
    if (local != null) {
      local.go(i);
      return;
    }
    final go = _global;
    if (go == null) return;
    final nav = Navigator.maybeOf(context, rootNavigator: true);
    final route = _shellRoute;
    if (nav != null) nav.popUntil((r) => r == route || r.isFirst);
    go(i);
  }

  static void Function(int)? _global;
  static Route<dynamic>? _shellRoute;

  @override
  bool updateShouldNotify(NavScope old) => false;
}

/// How much of the bottom of a tab the floating nav bar (and the mode pill /
/// mini player row above it) covers, safe area included. A tab's main scroll
/// view ends with [NavClearanceSpacer] so its last item (the footer) can be
/// scrolled fully above the nav. Zero on pages pushed above the shell.
class NavClearance extends InheritedWidget {
  const NavClearance({super.key, required this.height, required super.child});

  final double height;

  /// Nav bar: 14 from the bottom + 58 tall, plus 12 breathing room.
  static const double navOnly = 14 + 58 + 12;

  /// Nav bar plus the mini-player row, lifted clear of the glass nav.
  static const double navAndPill = 118 + 72 + 16;

  static double of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<NavClearance>()?.height ?? 0;

  @override
  bool updateShouldNotify(NavClearance old) => old.height != height;
}

/// Empty space at the end of a tab's scroll view, as tall as [NavClearance].
class NavClearanceSpacer extends StatelessWidget {
  const NavClearanceSpacer({super.key, this.extra = 0});
  final double extra;
  @override
  Widget build(BuildContext context) =>
      SizedBox(key: const ValueKey('nav-clearance'), height: NavClearance.of(context) + extra);
}

class _NavShellState extends State<NavShell> {
  int _i = Settings.instance.lastTab;

  /// `welcome`, or a tab index as text, while a one-time guide is up.
  String? _coach;
  var _dayLock = false;

  /// Which home. The website keeps both in the DOM and switches a class;
  /// here it is two different screens rather than two skins — see
  /// lib/screens/home_fashion.dart. The answer is remembered between
  /// launches, and Settings is the other place it can be changed, so this
  /// reads the setting rather than keeping a copy that could disagree.
  bool get _fashion => Settings.instance.fashionHome;

  @override
  void initState() {
    super.initState();
    Settings.instance.addListener(_onSettings);
    PlaybackSession.instance.addListener(_onSettings);
    NotificationBanner.setOnHome(_i == 0);
    // Tablet: the frame's sidebar shows once this shell is up.
    TabletShellGate.tab.value = _i;
    TabletShellGate.live.value = true;
    unawaited(PlaybackSession.instance.ensureLoaded());
    // Home-screen widget taps (Android): nowssb://widget/practice?word=…
    _widgetTaps = HomeWidgetSync.instance.clicks.listen(_onWidgetTap);
    // Daily check-in: the first launch of the IST day offers its coins once
    // (saved on the phone; the server caps it at once a day per account).
    reportEarn('open');
    // Coins still waiting are offered once per launch, never per page.
    unawaited(PendingCoins.instance.showOnLaunch());
    NotifRouter.instance.attach(context, goTab: _goToTab, popToRoot: _popShellOverlays);
    // Open today's quote film while the splash is still up, so the pop-up
    // plays the moment it appears.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(warmDailyQuote(context));
    });
    if (SplashGate.done.value) {
      WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_openDay()));
    } else {
      SplashGate.done.addListener(_onSplashDone);
    }
  }

  StreamSubscription<Uri>? _widgetTaps;

  void _onWidgetTap(Uri uri) {
    if (!mounted || uri.host != 'widget') return;
    final what = uri.pathSegments.isEmpty ? 'home' : uri.pathSegments.first;
    if (what == 'practice') {
      final name = (uri.queryParameters['word'] ?? '').toLowerCase();
      final lib = ContentStore.instance.library;
      Word? w;
      for (final x in lib) {
        if (x.word.toLowerCase() == name) {
          w = x;
          break;
        }
      }
      w ??= HomeWidgetSync.wordFor(DateTime.now(), lib);
      if (w == null) return;
      _popShellOverlays();
      Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => PracticePlayerScreen(words: [w!], title: 'Word of the day', showIntro: false),
      ));
    }
  }

  @override
  void dispose() {
    SplashGate.done.removeListener(_onSplashDone);
    Settings.instance.removeListener(_onSettings);
    PlaybackSession.instance.removeListener(_onSettings);
    unawaited(_widgetTaps?.cancel());
    TabletShellGate.live.value = false;
    if (NavScope._global == _goToTab) {
      NavScope._global = null;
      NavScope._shellRoute = null;
    }
    NotifRouter.instance.detach(context);
    _miniReturn?.cancel();
    super.dispose();
  }

  void _onSplashDone() {
    if (!SplashGate.done.value) return;
    SplashGate.done.removeListener(_onSplashDone);
    unawaited(_openDay());
  }

  Future<void> _openDay() async {
    if (_dayLock || !mounted) return;
    _dayLock = true;
    try {
      await Future<void>.delayed(const Duration(milliseconds: 420));
      if (!mounted) return;
      await showDailyQuoteIfNeeded(context);
    } finally {
      _dayLock = false;
      DailyQuoteGate.done.value = true;
    }
  }

  Future<void> _offerGuide() async {
    if (!mounted || _coach != null) return;
    final prefs = await SharedPreferences.getInstance();
    final welcome = prefs.getBool('nwsb_guide_welcome_v1') ?? false;
    if (!mounted) return;
    if (!welcome) {
      setState(() => _coach = 'welcome');
      return;
    }
    final seen = prefs.getStringList('nwsb_tab_guide_v1') ?? const <String>[];
    final id = '$_i';
    if (seen.contains(id)) return;
    setState(() => _coach = id);
  }

  Future<void> _dismissCoach() async {
    final id = _coach;
    if (id == null || !mounted) return;
    setState(() => _coach = null);
    final prefs = await SharedPreferences.getInstance();
    if (id == 'welcome') {
      await prefs.setBool('nwsb_guide_welcome_v1', true);
    } else {
      final seen = List<String>.from(prefs.getStringList('nwsb_tab_guide_v1') ?? const <String>[]);
      if (!seen.contains(id)) {
        seen.add(id);
        await prefs.setStringList('nwsb_tab_guide_v1', seen);
      }
    }
    if (!mounted) return;
    await _offerGuide();
  }

  void _onSettings() {
    if (mounted) setState(() {});
    _ensureMiniOpen();
  }

  Timer? _miniReturn;
  bool _miniOpening = false;

  final GlobalKey _miniPillKey = GlobalKey(debugLabel: 'mini-player-pill');

  void _ensureMiniOpen() {
    if (!mounted || _miniOpening || miniExpandOpen.value || _miniReturn != null) return;
    if (TabletScope.framedOf(context)) return;
    if (!PlaybackSession.instance.showPill) return;
    _miniOpening = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _miniOpening = false;
      if (!mounted || miniExpandOpen.value || _miniReturn != null) return;
      if (!PlaybackSession.instance.showPill) return;
      _openMiniPlayer();
    });
  }

  void _openMiniPlayer() {
    final session = PlaybackSession.instance;
    if (!session.active || session.words.isEmpty) return;
    // Grow the tile up in place from the mini player's own rect, so it
    // sits exactly where the bar is, right above the nav (Ribon, Dec 28).
    // It stays fully open for 30s, folds back, then opens again after 30s.
    final box = _miniPillKey.currentContext?.findRenderObject() as RenderBox?;
    final anchor = (box != null && box.hasSize && box.attached)
        ? box.localToGlobal(Offset.zero) & box.size
        : null;
    openMiniPlayerExpand(context, anchor: anchor, hold: const Duration(seconds: 30))
        .whenComplete(() {
      if (!mounted) return;
      _miniReturn?.cancel();
      _miniReturn = Timer(const Duration(seconds: 30), () {
        _miniReturn = null;
        _ensureMiniOpen();
      });
    });
  }

  /// Progress (and other sub-screens) are pushed on the shell navigator, so
  /// they cover every tab. Without popping them, tapping Profile after opening
  /// Progress still shows My Progress / orb / YOUR NUMBERS — the two feel like
  /// the same screen. Always clear overlays when selecting a primary tab
  /// (including re-tapping the current one).
  void _popShellOverlays() {
    final nav = Navigator.of(context);
    if (nav.canPop()) {
      nav.popUntil((route) => route.isFirst);
    }
  }

  void _goToTab(int tab) {
    _popShellOverlays();
    NotificationBanner.setOnHome(tab == 0);
    if (tab == _i) return;
    Settings.instance.fadeBackgroundForNavigation();
    setState(() {
      _i = tab;
      if (_coach != null && _coach != 'welcome') _coach = null;
    });
    TabletShellGate.tab.value = tab;
    Settings.instance.setLastTab(tab);
  }

  static const _navFeatures = <String, Map<String, String>>{
    'connect': {
      // The Home tab (it was labelled Connect; Ribon removed NowssB Connect, Dec 18).
      'label': 'Home',
      'img':
          'https://nowssb.com/assets/store/nowssb-store-mark.png'
    },
    'practice': {
      'label': 'Practice',
      'img':
          'https://nowssb.com/assets/store/nowssb-store-mark.png'
    },
    'library': {
      'label': 'Library',
      'img':
          'https://nowssb.com/assets/store/nowssb-store-mark.png'
    },
    'store': {
      'label': 'Store',
      'img':
          'https://nowssb.com/assets/store/nowssb-store-mark.png'
    },
    'profile': {
      'label': 'Profile',
      'img':
          'https://nowssb.com/assets/store/nowssb-store-mark.png'
    },
    'wordscience': {
      'label': 'Word Sci',
      'img':
          'https://nowssb.com/assets/store/nowssb-store-mark.png'
    },
    'meaningstore': {
      'label': 'Meaning',
      'img':
          'https://nowssb.com/assets/store/nowssb-store-mark.png'
    },
    'search': {
      'label': 'Search',
      'img':
          'https://nowssb.com/assets/store/nowssb-store-mark.png'
    },
    'cart': {
      'label': 'Cart',
      'img':
          'https://nowssb.com/assets/store/nowssb-store-mark.png'
    },
    'wishlist': {
      'label': 'Wishlist',
      'img':
          'https://nowssb.com/assets/store/nowssb-store-mark.png'
    },
    'chat': {
      'label': 'Chat',
      'img':
          'https://nowssb.com/assets/store/nowssb-store-mark.png'
    },
    'ai': {
      'label': 'AI Rx',
      'img':
          'https://nowssb.com/assets/store/nowssb-store-mark.png'
    },
    'streak': {
      'label': 'Streak',
      'img':
          'https://nowssb.com/assets/store/nowssb-store-mark.png'
    },
    'settings': {
      'label': 'Settings',
      'img':
          'https://nowssb.com/assets/store/nowssb-store-mark.png'
    },
    'everything': {
      'label': 'Everything',
      'img':
          'https://nowssb.com/assets/store/nowssb-store-mark.png'
    },
  };
  int? _primaryTab(String id) => const {
        'connect': 0,
        'practice': 1,
        'library': 2,
        'store': 3,
        'profile': 4
      }[id];
  void _goToSlot(String id) {
    final tab = _primaryTab(id);
    if (tab != null) {
      // Profile / Connect / Practice / Library / Store — never Progress.
      _goToTab(tab);
      return;
    }
    // Shortcuts with their own page open it; anything else opens Settings.
    final Widget? page = switch (id) {
      'cart' => const CartPage(),
      'wishlist' => const WishlistPage(),
      'settings' => const AppSettingsScreen(),
      'meaningstore' => const MeaningStoreScreen(),
      _ => null,
    };
    _popShellOverlays();
    Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => page ?? const AppSettingsScreen()));
  }

  /// Keep inactive tabs mounted (IndexedStack) but off-stage so their videos
  /// do not claim VideoPool decoders. NwsbVideo already respects Offstage.
  Widget _tabAlive(int index, Widget child) {
    final on = _i == index;
    final pill = PlaybackSession.instance.showPill;
    // Tablet frame: no bottom nav or mini player row to clear.
    final framed = TabletScope.framedOf(context);
    final ultra = ultraSimpleOn && !framed;
    final clearance = framed
        ? 16 + MediaQuery.viewPaddingOf(context).bottom
        : (pill
                ? NavClearance.navAndPill
                : (ultra ? 112.0 : NavClearance.navOnly)) +
            MediaQuery.viewPaddingOf(context).bottom;
    return TickerMode(
      enabled: on,
      child: Offstage(
        offstage: !on,
        // Keyed by the look and the Grove/Classic skin so every tab
        // rebuilds as that theme's own page the moment Settings → Themes
        // changes it (no Grove page left behind under Classic, or the reverse).
        child: NavClearance(
            height: clearance,
            child: KeyedSubtree(
                key: ValueKey(
                    'tab-$index-${Settings.instance.homeLook}-${Settings.instance.topPicksSkin}'),
                child: child)),
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    NavScope._global = _goToTab;
    NavScope._shellRoute = ModalRoute.of(context);
    TabletShellGate.shellRoute = NavScope._shellRoute;
  }

  DateTime? _backAt;

  /// Android back on the shell itself (no page pushed on top): a non-Home
  /// tab goes to Home; on Home, the first press warns and a second press
  /// within 2 s exits. Before this the shell had no back handling at all,
  /// so the root route popped and Android closed the app from any tab.
  void _onShellBack() {
    if (ShellBack.handle()) return; // an in-page guide closes first
    if (_coach != null) {
      unawaited(_dismissCoach()); // back closes the tab guide first
      return;
    }
    if (_i != 0) {
      _goToTab(0);
      return;
    }
    final now = DateTime.now();
    if (_backAt != null && now.difference(_backAt!) < const Duration(seconds: 2)) {
      _backAt = null;
      SystemNavigator.pop();
      return;
    }
    _backAt = now;
    final m = ScaffoldMessenger.maybeOf(context);
    m?.hideCurrentSnackBar();
    m?.showSnackBar(const SnackBar(
      key: ValueKey('press-back-again'),
      content: Text('Press back again to exit'),
      behavior: SnackBarBehavior.floating,
      duration: Duration(seconds: 2),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onShellBack();
      },
      child: NavScope(
        go: _goToTab,
        child: _build(context),
      ),
    );
  }

  Widget _build(BuildContext context) {
    final framed = TabletScope.framedOf(context);
    final normalStoreTab = _i == 3 && !_fashion && !ultraSimpleOn;
    final trendingLight = Settings.instance.zenTrendingActive && !framed;
    final lightHome =
        ((_i == 0 || _i == 3) && !_fashion && !framed) || (ultraSimpleOn && !framed) || trendingLight;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: lightHome ? Brightness.dark : Brightness.light,
        systemNavigationBarColor:
            lightHome ? NwsbColors.surface : NwsbColors.deep,
        systemNavigationBarIconBrightness:
            lightHome ? Brightness.dark : Brightness.light,
        systemNavigationBarDividerColor: Colors.transparent,
      ),
      child: NormalStoreScope(
        active: !_fashion,
        child: Scaffold(
        // Match the visible tab so the home-indicator strip is never a black
        // chin on Normal home, and never a white line on dark tabs.
        // A tablet's home sits on the frame's glass panel.
        backgroundColor: framed && _i == 0 && !_fashion
            ? Colors.transparent
            : lightHome
                ? NwsbColors.surface
                : NwsbColors.deep,
        body: Stack(
          children: [
            // IndexedStack rather than swapping the child: it keeps each tab's
            // scroll position and state alive, which is what the website does
            // (its screens are all in the DOM at once, one of them .active).
            IndexedStack(
              index: _i,
              children: [
                // Offstage + TickerMode: inactive IndexedStack tabs still layout,
                // so without this their NwsbVideos keep claiming VideoPool seats
                // and the visible tab (and player overlays) starve — "playing 1".
                // Tablet (sidebar or rail): the Normal home is the reference's
                // home column.
                _tabAlive(
                    0,
                    // Both homes are the full phone homes on a tablet too,
                    // laid out in the frame's centre column: the old
                    // tablet-only home showed one banner and one playlist
                    // card over an empty panel (Ribon, Nov 25).
                    _fashion
                            ? const TrendHueScope(
                                hue: TrendHue.ember, child: HomeFashion())
                        : ultraSimpleOn
                            ? (isTablet(context) ? const TabletDashboardScreen() : const UltraHome())
                            : const HomeNormal()),
                _tabAlive(
                    1,
                    const TrendHueScope(
                        hue: TrendHue.cobalt, child: PracticeScreen())),
                // Bottom-nav Library must be the media-rich Sound Library (website
                // SLM), NOT the old plain letter list in library.dart.
                _tabAlive(
                    2,
                    const TrendHueScope(
                        hue: TrendHue.amber,
                        child: SoundLibraryScreen(embedded: true))),
                _tabAlive(
                    3,
                    const TrendHueScope(
                        hue: TrendHue.emerald, child: StoreScreen())),
                // Tab 4 is always account Profile.
                _tabAlive(
                    4,
                    const TrendHueScope(
                        hue: TrendHue.platinum, child: ProfileScreen())),
              ],
            ),
            // Normal/NowssB switch + mini player share one row above the nav.
            if (!framed && PlaybackSession.instance.showPill)
              Positioned(
                left: 20,
                right: 20,
                bottom: 118,
                child: SafeArea(
                  top: false,
                  child: Row(
                    children: [
                      // No look switch on the home (Ribon, Dec 23): the
                      // four looks are picked in Settings.
                      if (PlaybackSession.instance.showPill) ...[
                        // Image-backed liquid-glass word-list circle on the
                        // left; the mini player is shorter beside it, as it
                        // was beside the old left switch (Ribon, Dec 24).
                        const MiniPlayerWordListButton(),
                        const SizedBox(width: kMiniPlayerGlassCircleGap),
                        Expanded(
                          // Hidden (not removed) while the expanded tile is
                          // open: the tile's bar takes this exact spot.
                          child: ValueListenableBuilder<bool>(
                            valueListenable: miniExpandOpen,
                            builder: (context, open, child) => IgnorePointer(
                              ignoring: open,
                              child: Opacity(opacity: open ? 0 : 1, child: child),
                            ),
                            child: MiniPlayerPill(
                              key: _miniPillKey,
                              onOpen: _openMiniPlayer,
                              // Home already has the mode chip on the left.
                              showLoader: _i != 0,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

            // Debug only, and compiled out of a release build: the decoder
            // count, live, so the ceiling is something you can watch rather
            // than something you have to take on trust.
            const Positioned(
                top: 4, right: 8, child: SafeArea(child: PoolHud())),
            // On a tablet the frame's sidebar is the nav.
            if (!framed && !normalStoreTab && Settings.instance.zenTrendingActive)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: TrendV2BottomDock(
                  activeTab: _i,
                  onSelectTab: _goToTab,
                ),
              )
            else if (!framed && !normalStoreTab && ultraSimpleOn)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: UltraNavBar(
                  slots: [for (final s in Settings.instance.navSlots) if (s != 'routines') s],
                  activeOf: (slot) => _primaryTab(slot) == _i,
                  labelOf: (slot) => _navFeatures[slot]?['label'] ?? slot,
                  onTap: _goToSlot,
                ),
              )
            else if (!framed && !normalStoreTab) Positioned(
              left: 0,
              right: 0,
              bottom: 14,
              child: SafeArea(
                top: false,
                child: Center(
                  child: ConstrainedBox(
                    constraints:
                        const BoxConstraints(maxWidth: double.infinity),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Builder(builder: (context) {
                        final settings = Settings.instance;
                        final radius = settings.navShape == 'pill'
                            ? 40.0
                            : settings.navShape == 'rect'
                                ? (settings.navCorner == 'rounded' ? 20.0 : 2.0)
                                : 33.0;
                        final background = settings.navColor == 'black'
                            ? const Color(0xF5000000)
                            : const Color(0xF5182033);
                        final slots = [for (final s in settings.navSlots) if (s != 'routines') s];
                        // Normal home: the same plain black bar the Zen home
                        // (and every other tab) uses, inside one glass wrapper
                        // (HeroGlassRecipe — blur, 8% fill, hairline, no top
                        // highlight). Same 58px outside, so the nav never
                        // changes height between tabs. The Zen home gets the
                        // same glass wrapper around its black bar.
                        final glassed = _i == 0;
                        final inner = glassed ? 4.0 : 0.0;
                        final barRadius = radius - inner;
                        final row = Row(children: [
                          for (var i = 0; i < slots.length; i++) ...[
                            if (i > 0)
                              Container(
                                width: 1,
                                height: 18,
                                margin:
                                    const EdgeInsets.symmetric(horizontal: 2),
                                color: const Color(0x33FFFFFF),
                              ),
                            Expanded(
                              child: _NavSlot(
                                active: _primaryTab(slots[i]) == _i,
                                image: _navFeatures[slots[i]]?['img'] ?? '',
                                label: _navFeatures[slots[i]]?['label'] ?? slots[i],
                                onTap: () => _goToSlot(slots[i]),
                              ),
                            ),
                          ],
                        ]);
                        if (!glassed) {
                          return Container(
                            height: 58,
                            decoration: BoxDecoration(
                              color: background,
                              borderRadius: BorderRadius.circular(radius),
                              border: Border.all(color: const Color(0x22FFFFFF)),
                            ),
                            child: row,
                          );
                        }
                        return Container(
                          key: const ValueKey('nav-glass'),
                          height: 58,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(radius),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x33000000),
                                offset: Offset(0, 6),
                                blurRadius: 18,
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(radius),
                            child: BackdropFilter(
                              filter: ui.ImageFilter.blur(
                                  sigmaX: HeroGlassRecipe.blurSigma,
                                  sigmaY: HeroGlassRecipe.blurSigma),
                              child: Container(
                                padding: EdgeInsets.all(inner),
                                decoration: BoxDecoration(
                                  color: HeroGlassRecipe.fill,
                                  borderRadius: BorderRadius.circular(radius),
                                  border: Border.all(color: HeroGlassRecipe.line),
                                ),
                                child: Container(
                                  key: const ValueKey('nav-glass-bar'),
                                  decoration: BoxDecoration(
                                    color: const Color(0xF5000000),
                                    borderRadius:
                                        BorderRadius.circular(barRadius),
                                  ),
                                  child: row,
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                ),
              ),
            ),
            if (_coach != null)
              Positioned.fill(
                child: _RoomGuide(
                  coach: _coach!,
                  tab: _i,
                  onDone: () => unawaited(_dismissCoach()),
                ),
              ),
          ],
        ),
      ),
      ),
    );
  }
}

class _NavSlot extends StatelessWidget {
  const _NavSlot({
    required this.active,
    required this.image,
    required this.label,
    required this.onTap,
    this.light = false,
  });

  final bool light;
  final bool active;
  final String image;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = light
        ? (active ? NwsbColors.ink : const Color(0x99111522))
        : (active ? NwsbColors.goldLight : const Color(0x99FFFFFF));
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (image.startsWith('asset:'))
            EditableImage.asset(
              image.substring(6),
              width: 28,
              height: 28,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => IconlyIcon(Icons.circle_outlined, size: 22, color: color),
              slot: 'nav_shell.NavShell',
            )
          else
            Image.network(
              image,
              width: 28,
              height: 28,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => IconlyIcon(Icons.circle_outlined, size: 22, color: color),
            ),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 9,
              fontWeight: active ? FontWeight.w700 : FontWeight.w400,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _RoomGuide extends StatelessWidget {
  const _RoomGuide({required this.coach, required this.tab, required this.onDone});

  final String coach;
  final int tab;
  final VoidCallback onDone;

  static const _rooms = <(String, String)>[
    ('Home', 'This is the day. The session sits up here. The other rooms are on the bar.'),
    ('Practice', 'These are today\'s words. Tap one and the player opens on it.'),
    ('Library', 'Everything you can hear. The chips filter it. Now playing is the card under them.'),
    ('Store', 'Ebooks, words, and plans. The black card under each film is the way in.'),
    ('Profile', 'Streak, account, and settings. The gear on this page opens the rest.'),
  ];

  @override
  Widget build(BuildContext context) {
    final welcome = coach == 'welcome';
    final room = _rooms[tab.clamp(0, _rooms.length - 1)];
    final title = welcome ? 'Five rooms' : room.$1;
    final body = welcome
        ? 'Home, Practice, Library, Store, and Profile. Each one gets a short mark the first time you open it.'
        : room.$2;
    final x = ((tab.clamp(0, 4) + 0.5) / 5) * 2 - 1;
    return Material(
      color: const Color(0x66000000),
      child: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(onTap: onDone, behavior: HitTestBehavior.opaque),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 0,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 84),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: const Color(0xF0141418),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: const Color(0x33E8D5A3)),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'GUIDE',
                              style: TextStyle(
                                color: Color(0xFFE8D5A3),
                                fontSize: 11,
                                letterSpacing: 2.2,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              title,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              body,
                              style: const TextStyle(
                                color: Color(0xCCFFFFFF),
                                fontSize: 14,
                                height: 1.35,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Align(
                              alignment: Alignment.centerRight,
                              child: FilledButton(
                                onPressed: onDone,
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFFE8D5A3),
                                  foregroundColor: const Color(0xFF14110A),
                                  minimumSize: const Size(96, 40),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                ),
                                child: const Text('Got it', style: TextStyle(fontWeight: FontWeight.w800)),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Align(
                      alignment: Alignment(x, 0),
                      child: CustomPaint(
                        size: const Size(16, 9),
                        painter: const _GuideTail(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GuideTail extends CustomPainter {
  const _GuideTail();

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = const Color(0xF0141418));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
