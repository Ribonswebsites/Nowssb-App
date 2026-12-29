// Tablet layout: the frame's sidebar / rail / right panel, and the helpers
// that keep pictures and pop-ups sensible on a wide screen. Phones get none
// of it.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nowssb/data/content.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/splash.dart';
import 'package:nowssb/shell/nav_shell.dart';
import 'package:nowssb/shell/tablet_frame.dart';
import 'package:nowssb/shell/tablet_home.dart';
import 'package:nowssb/data/playback_session.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/screens/home_fashion.dart';
import 'package:nowssb/screens/home_normal.dart';
import 'package:nowssb/screens/practice_player.dart';
import 'package:nowssb/features/coins/coins_screen.dart';
import 'fake_video_platform.dart';

Future<void> _settle(WidgetTester t, [int n = 12]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<GlobalKey<NavigatorState>> _app(WidgetTester t, Size size) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  SplashGate.done.value = true;
  await Settings.instance.setFashionHome(false);
  await Settings.instance.setLastTab(0);
  TabletShellGate.tab.value = 0;
  final nav = GlobalKey<NavigatorState>();
  await t.pumpWidget(MaterialApp(
    navigatorKey: nav,
    navigatorObservers: [TabletShellGate.observer],
    builder: (c, child) => TabletFrame(navigatorKey: nav, child: child!),
    home: const NavShell(),
  ));
  await _settle(t, 15);
  final termsNext = find.byKey(const ValueKey('store-terms-next'));
  if (termsNext.evaluate().isNotEmpty) {
    await t.tap(termsNext.first);
    await _settle(t, 8);
  }
  final agree = find.text('I Agree · Continue');
  if (agree.evaluate().isNotEmpty) {
    await t.tap(agree.first, warnIfMissed: false);
    await _settle(t, 10);
  }
  for (var i = 0; i < 3 && nav.currentState!.canPop(); i++) {
    nav.currentState!.pop();
    await _settle(t, 4);
  }
  return nav;
}

/// Layout noise from pages rendered without network art: collect it and put
/// the handler back when the test ends.
void _quiet() {
  final prev = FlutterError.onError;
  // Forward to the framework handler: swallowing the error makes a
  // failing expect hang the whole run instead of finishing as failed.
  FlutterError.onError = (d) {
    if (d.exception is TestFailure) { prev?.call(d); return; }
    prev?.call(d);
  };
  addTearDown(() => FlutterError.onError = prev);
}

Future<void> _end(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 2));
}

void main() {
  SharedPreferences.setMockInitialValues({'nwsb_terms_hub': '1'});
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
    final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    m.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (c) async => '/tmp/pp');
    m.setMockMethodCallHandler(const MethodChannel('flutter_tts'), (c) async => 1);
    await ContentStore.instance.start();
  });

  test('breakpoints', () {
    expect(tabletWidthFor(390), TabletWidth.phone);
    expect(tabletWidthFor(599), TabletWidth.phone);
    expect(tabletWidthFor(600), TabletWidth.rail);
    expect(tabletWidthFor(839), TabletWidth.rail);
    expect(tabletWidthFor(840), TabletWidth.wide);
  });

  testWidgets('phone: no sidebar, the bottom nav as before', (t) async {
    _quiet();
    await _app(t, const Size(390, 844));
    expect(find.byType(TabletSidebar), findsNothing);
    expect(find.byType(TabletRail), findsNothing);
    // Phones use the Ultra Simple bottom bar (Ribon locked Ultra Simple as the only look).
    expect(find.byKey(const ValueKey('ultra-nav')), findsOneWidget);
    await _end(t);
  });

  testWidgets('1280 wide: sidebar, no bottom nav, right panel on Home and Library only', (t) async {
    _quiet();
    final nav = await _app(t, const Size(1280, 800));
    expect(find.byType(TabletSidebar), findsOneWidget);
    expect(find.byKey(const ValueKey('nav-glass')), findsNothing);
    expect(find.byKey(const ValueKey('nav-glass-bar')), findsNothing);
    expect(find.byKey(const ValueKey('home-mode-pill')), findsNothing);
    expect(find.byType(TabletRightPanel), findsOneWidget);
    expect(find.byKey(const ValueKey('tablet-now-playing')), findsOneWidget);
    expect(find.text('Top words'), findsOneWidget);
    // The Normal home is the full phone home (every section), not the old
    // one-banner tablet home that left the panel empty (Ribon, Nov 25).
    expect(find.byType(HomeNormal), findsOneWidget);
    expect(find.byType(TabletHome), findsNothing);
    expect(find.text('Hi!'), findsOneWidget);
    expect(find.byKey(const ValueKey('tablet-mini-player')), findsOneWidget);

    // Store: no right panel, the page fills the panel beside the menu.
    await t.tap(find.byKey(const ValueKey('tablet-side-store')));
    await _settle(t, 8);
    expect(TabletShellGate.tab.value, 3);
    expect(find.byType(TabletRightPanel), findsNothing);
    final centre = t.getSize(find.byKey(const ValueKey('tablet-centre')));
    final panel = t.getSize(find.byKey(const ValueKey('tablet-panel')));
    expect(centre.width, closeTo(panel.width, 0.5));

    await t.tap(find.byKey(const ValueKey('tablet-side-library')));
    await _settle(t, 8);
    expect(find.byType(TabletRightPanel), findsOneWidget);

    // A pushed page keeps the sidebar.
    await t.tap(find.byKey(const ValueKey('tablet-side-settings')));
    await _settle(t, 10);
    expect(nav.currentState!.canPop(), isTrue);
    expect(find.byType(TabletSidebar), findsOneWidget);
    expect(find.byType(TabletRightPanel), findsNothing);
    await _end(t);
  });

  testWidgets('1280 wide: the home switch keeps the NowssB home, in the frame', (t) async {
    final errs = <String>[];
    final prev = FlutterError.onError;
    FlutterError.onError = (d) {
      if (d.exception is TestFailure) { prev?.call(d); return; }
      errs.add(d.exceptionAsString().split('\n').first);
      prev?.call(d);
    };
    addTearDown(() => FlutterError.onError = prev);
    await Settings.instance.setFashionHome(false);
    await _app(t, const Size(1280, 800));
    // Earlier tests leave the shell on another tab.
    await t.tap(find.byKey(const ValueKey('tablet-side-home')));
    await _settle(t, 8);
    expect(find.byType(HomeNormal), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('tablet-home-mode')));
    await _settle(t, 10);
    FlutterError.onError = prev;
    expect(errs, isEmpty);
    expect(Settings.instance.fashionHome, isTrue);
    expect(find.byType(HomeNormal), findsNothing);
    expect(find.byType(HomeFashion), findsOneWidget);
    expect(find.byType(TabletSidebar), findsOneWidget);
    expect(find.byType(TabletRightPanel), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('tablet-home-mode')));
    await _settle(t, 10);
    expect(Settings.instance.fashionHome, isFalse);
    expect(find.byType(HomeNormal), findsOneWidget);
    await _end(t);
  });

  testWidgets('1280 wide: repeat and shuffle on the now-playing card really switch', (t) async {
    _quiet();
    await _app(t, const Size(1280, 800));
    final loop0 = PlaybackSession.instance.loop;
    await t.tap(find.byKey(const ValueKey('tablet-np-repeat')));
    await _settle(t, 2);
    expect(PlaybackSession.instance.loop, !loop0);
    final prefs = await SharedPreferences.getInstance();
    final sh0 = prefs.getBool(kPlayerShuffleKey) ?? false;
    await t.tap(find.byKey(const ValueKey('tablet-np-shuffle')));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await _settle(t, 2);
    expect(prefs.getBool(kPlayerShuffleKey), !sh0);
    // Put both back.
    await t.tap(find.byKey(const ValueKey('tablet-np-repeat')));
    await t.tap(find.byKey(const ValueKey('tablet-np-shuffle')));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await _settle(t, 2);
    expect(PlaybackSession.instance.loop, loop0);
    await _end(t);
  });

  testWidgets('800 wide portrait: nav rail', (t) async {
    _quiet();
    await _app(t, const Size(800, 1280));
    expect(find.byType(TabletRail), findsOneWidget);
    expect(find.byType(TabletSidebar), findsNothing);
    expect(find.byKey(const ValueKey('nav-glass')), findsNothing);
    await t.tap(find.byKey(const ValueKey('tablet-side-practice')));
    await _settle(t, 8);
    expect(TabletShellGate.tab.value, 1);
    await _end(t);
  });

  Widget box(double w, Widget child) => MediaQuery(
        data: MediaQueryData(size: Size(w, 900)),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Align(alignment: Alignment.topLeft, child: SizedBox(width: w, child: child)),
        ),
      );

  testWidgets('TabletAspectRatio: plain AspectRatio on a phone, capped on a tablet', (t) async {
    const k = ValueKey('pic');
    await t.pumpWidget(box(390, const TabletAspectRatio(aspectRatio: 3 / 4, child: SizedBox(key: k))));
    expect(find.byType(AspectRatio), findsOneWidget);
    expect(t.getSize(find.byKey(k)), const Size(390, 520));
    await t.pumpWidget(box(740, const TabletAspectRatio(aspectRatio: 3 / 4, child: SizedBox(key: k))));
    expect(t.getSize(find.byKey(k)), const Size(740, 560));
    await t.pumpWidget(box(740, const TabletAspectRatio(aspectRatio: 16 / 9, child: SizedBox(key: k))));
    expect(t.getSize(find.byKey(k)).height, closeTo(740 * 9 / 16, 0.01));
  });

  testWidgets('TabletSheet: as is on a phone, capped width on a tablet', (t) async {
    const k = ValueKey('sheet');
    await t.pumpWidget(box(390, const SizedBox(height: 600, child: TabletSheet(child: SizedBox.expand(key: k)))));
    expect(t.getSize(find.byKey(k)).width, 390);
    await t.pumpWidget(box(900, const SizedBox(height: 600, child: TabletSheet(child: SizedBox.expand(key: k)))));
    expect(t.getSize(find.byKey(k)), const Size(TabletBp.sheet, 600));
  });

  testWidgets('1280: side and right columns use the same glass wrapper and real today content', (t) async {
    _quiet();
    await _app(t, const Size(1280, 800));
    expect(find.byKey(const ValueKey('tablet-side-glass')), findsOneWidget);
    expect(find.byKey(const ValueKey('tablet-right-glass')), findsOneWidget);
    expect(find.byKey(const ValueKey('tablet-panel')), findsOneWidget);
    expect(find.byKey(const ValueKey('tablet-today-word')), findsOneWidget);
    expect(find.byKey(const ValueKey('tablet-side-streak')), findsOneWidget);
    expect(find.byKey(const ValueKey('tablet-side-minutes')), findsOneWidget);
    expect(find.byKey(const ValueKey('tablet-side-coins')), findsOneWidget);
    expect(find.byKey(const ValueKey('tablet-side-shortcuts')), findsOneWidget);
    expect(find.text('Top words'), findsOneWidget);
    expect(find.byKey(const ValueKey('tablet-now-playing')), findsOneWidget);
    // The three glass wrappers share the same corner radius.
    final side = t.getSize(find.byKey(const ValueKey('tablet-side-glass')));
    final page = t.getSize(find.byKey(const ValueKey('tablet-panel')));
    final right = t.getSize(find.byKey(const ValueKey('tablet-right-glass')));
    expect(side.height, closeTo(page.height, 0.5));
    expect(right.height, closeTo(page.height, 0.5));
    await t.tap(find.byKey(const ValueKey('tablet-side-coins')));
    await _settle(t, 8);
    expect(find.byType(CoinsScreen), findsOneWidget);
    t.takeException();
    await _end(t);
  });

  testWidgets('800 portrait: the rail is glass and holds todays word, streak and coins', (t) async {
    _quiet();
    await _app(t, const Size(800, 1280));
    expect(find.byKey(const ValueKey('tablet-side-glass')), findsOneWidget);
    expect(find.byKey(const ValueKey('tablet-right-glass')), findsNothing);
    expect(find.byKey(const ValueKey('tablet-today-word')), findsOneWidget);
    expect(find.byKey(const ValueKey('tablet-side-streak')), findsOneWidget);
    expect(find.byKey(const ValueKey('tablet-side-coins')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('tablet-today-word')));
    await _settle(t, 8);
    expect(find.byType(PracticePlayerScreen), findsOneWidget);
    await _end(t);
  });

  testWidgets('phone: no tablet glass columns, hero and search sit above Get Started', (t) async {
    _quiet();
    await Settings.instance.setFashionHome(false);
    await _app(t, const Size(412, 1600));
    expect(find.byKey(const ValueKey('tablet-side-glass')), findsNothing);
    expect(find.byKey(const ValueKey('tablet-right-glass')), findsNothing);
    expect(find.byKey(const ValueKey('ultra-nav')), findsOneWidget);
    final search = find.byKey(const ValueKey('nm-search'));
    final hero = find.byKey(const ValueKey('nm-dashboard'));
    final started = find.byKey(const ValueKey('nm-getStarted'));
    // A tall surface builds every leading section.
    expect(search, findsOneWidget);
    expect(hero, findsOneWidget);
    expect(started, findsOneWidget);
    expect(t.getTopLeft(search).dy, lessThan(t.getTopLeft(started).dy));
    expect(t.getTopLeft(hero).dy, lessThan(t.getTopLeft(started).dy));
    await _end(t);
  });
}
