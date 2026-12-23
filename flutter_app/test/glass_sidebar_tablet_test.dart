// Tablet: Ultra Simple glass sidebar (Ribon's reel DhJWOLwIhDp): opens from the
// Menu button, the five tabs switch with a green bar on the active one,
// collapses to the icon rail, Night mode, search across Menu + Settings,
// closes on outside tap / swipe / back, fits 360 wide at 1.3x text, and is
// the tablet's sidebar / rail.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/cart_bag.dart';
import 'package:nowssb/data/content.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/media/quote_film.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/player_settings.dart';
import 'package:nowssb/screens/splash.dart';
import 'package:nowssb/shell/nav_shell.dart';
import 'package:nowssb/shell/tablet_frame.dart';
import 'package:nowssb/screens/store/normal_store/normal_store_theme.dart';
import 'package:nowssb/widgets/glass_sidebar.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/fonts_settle.dart';
import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';
import 'support/shot_dir.dart';
import 'support/tablet_hook.dart';
import 'support/test_fonts.dart';

const _shots = bool.fromEnvironment('GLASS_SHOTS');
final _key = GlobalKey();
var _warm = false;

Future<void> _cap(WidgetTester t, String name) async {
  if (!_shots) return;
  final rounds = _warm ? 4 : 6;
  _warm = true;
  for (var k = 0; k < rounds; k++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 600)));
    await t.pump();
  }
  await letFontsLand(t);
  await precacheAll(t);
  for (var i = 0; i < 4; i++) {
    await t.pump(const Duration(milliseconds: 150));
  }
  final ro = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await ro.toImage(pixelRatio: 2);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File('${shotDir('reel_sidebar_tab')}/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Future<void> _settle(WidgetTester t, [int n = 8]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 120));
  }
}

Future<void> _phone(WidgetTester t,
    {double width = 390, double height = 844, double scale = 1}) async {
  t.view.physicalSize = Size(width, height);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    builder: (c, child) => MediaQuery(
      data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)),
      child: NormalStoreHost(child: RepaintBoundary(key: _key, child: child!)),
    ),
    home: const NavShell(),
  ));
  await _settle(t);
}

Finder get _menuBtn => find.byTooltip('Menu');
Finder get _expanded => find.byKey(const ValueKey('glass-sidebar-expanded'));
Finder get _rail => find.byKey(const ValueKey('glass-sidebar-rail'));

/// Opens the sidebar from whichever tab is showing (only Home has the
/// Menu button in its top bar).
Future<void> _openFrom(WidgetTester t) async {
  final ctx = t.element(find.byType(NavShell));
  showGlassSidebar(ctx, goTab: (i) => NavScope.goTo(ctx, i));
  await _settle(t);
  expect(_expanded, findsOneWidget);
}

Future<void> _open(WidgetTester t) async {
  await t.tap(_menuBtn.first);
  await _settle(t);
  expect(_expanded, findsOneWidget);
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await setUpHomeRender();
    await loadRoboto();
    await setUpOfflineGoogleFonts();
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
    SharedPreferences.setMockInitialValues({});
    await ContentStore.instance.start();
    final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    m.setMockMethodCallHandler(const MethodChannel('flutter_tts'), (c) async => 1);
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'nwsb_terms_word': '1',
      'nwsb_terms_meaning': '1',
      'nwsb_terms_hub': '1',
      'nwsb_terms_ebooks': '1',
      'nwsb_terms_subscription': '1',
    });
    await Settings.instance.load();
    await Settings.instance.setHomeLook(1);
    await CartBag.instance.load();
    await GlassSidebarPrefs.instance.load();
    await GlassSidebarPrefs.instance.setNight(false);
    await GlassSidebarPrefs.instance.setCollapsed(false);
  });

  for (final size in const [Size(1280, 800), Size(720, 1000)]) {
    testWidgets('tablet ${size.width.toInt()}: glass sidebar is the frame menu',
        (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      SplashGate.done.value = true;
      final nav = GlobalKey<NavigatorState>();
      await t.pumpWidget(MaterialApp(
        navigatorKey: nav,
        navigatorObservers: appFrameObservers(),
        debugShowCheckedModeBanner: false,
        builder: (c, child) => RepaintBoundary(
          key: _key,
          child: Stack(children: [
            const Positioned.fill(child: ColoredBox(color: Colors.black)),
            wrapAppFrame(nav, child ?? const SizedBox()),
          ]),
        ),
        home: const NavShell(),
      ));
      await _settle(t, 14);
      final wide = size.width >= 840;
      expect(wide ? _expanded : _rail, findsOneWidget);
      expect(t.takeException(), isNull);
      await _cap(t, 'tablet_${size.width.toInt()}_${wide ? 'sidebar' : 'rail'}');
      if (wide) {
        // One player only: the right glass panel's black-wrapped Now
        // Playing card; the sidebar drops its own mini player.
        expect(find.byKey(const ValueKey('tablet-right-glass')), findsOneWidget);
        expect(find.byKey(const ValueKey('tablet-now-playing')), findsOneWidget);
        expect(
            find.descendant(
                of: _expanded,
                matching: find.byKey(const ValueKey('glass-mini-player'))),
            findsNothing);
        expect(find.text('Tasks'), findsNothing);
        expect(find.text('Coins'), findsOneWidget);
      }
      for (final bad in const ['Fitness', 'Muscle', 'Mental Clarity', 'Heart Health']) {
        expect(find.textContaining(bad), findsNothing, reason: bad);
      }
      if (wide) {
        await t.tap(find.byKey(const ValueKey('glass-tab-4')));
        await _settle(t, 10);
        expect(TabletShellGate.tab.value, 4);
        await _cap(t, 'tablet_1280_profile_active');
        await t.tap(find.byKey(const ValueKey('glass-tab-0')));
        await _settle(t, 10);
        expect(TabletShellGate.tab.value, 0);
        await t.tap(find.byKey(const ValueKey('glass-sidebar-toggle')));
        await _settle(t, 10);
        expect(GlassSidebarPrefs.instance.collapsed, isTrue);
        expect(_rail, findsOneWidget);
        await _cap(t, 'tablet_1280_collapsed_rail');
        await t.tap(find.byKey(const ValueKey('glass-sidebar-toggle')));
        await _settle(t, 10);
        expect(_expanded, findsOneWidget);
      }
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
      for (var k = 0; k < 3; k++) {
        await t.pump(const Duration(seconds: 1));
        VideoPool.instance.debugDropAll();
        final release = QuoteFilm.debugReset();
        await t.pump(const Duration(seconds: 1));
        await release;
      }
      await t.pump(const Duration(minutes: 5));
    });
  }
}
