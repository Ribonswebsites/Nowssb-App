// Ultra Simple glass sidebar (Ribon's reel DhJWOLwIhDp): opens from the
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

  testWidgets('menu opens the glass sidebar; tabs switch with the green bar',
      (t) async {
    await _phone(t);
    await _cap(t, '01_closed_home');
    await _open(t);
    // Menu and Settings in one place.
    expect(find.text('MENU'), findsOneWidget);
    expect(find.text('PLAYLISTS'), findsOneWidget);
    expect(find.byKey(const ValueKey('glass-active-bar')), findsOneWidget);
    expect(find.byKey(const ValueKey('glass-mini-player')), findsOneWidget);
    expect(t.takeException(), isNull);
    await _cap(t, '02_open_expanded_home_active');

    // Library tab: sidebar closes, shell switches, bar moves on reopen.
    await t.tap(find.byKey(const ValueKey('glass-tab-2')));
    await _settle(t);
    expect(_expanded, findsNothing);
    expect(TabletShellGate.tab.value, 2);
    await _cap(t, '03_closed_library_tab');
    final ctx = t.element(find.byType(NavShell));
    showGlassSidebar(ctx, goTab: (i) => NavScope.goTo(ctx, i));
    await t.pump(const Duration(milliseconds: 150));
    await _cap(t, '04_opening_motion');
    await _settle(t);
    final bar = t.getTopLeft(find.byKey(const ValueKey('glass-active-bar')));
    final lib = t.getTopLeft(find.byKey(const ValueKey('glass-tab-2')));
    expect((bar.dy - lib.dy).abs() < 44, isTrue);
    await _cap(t, '05_open_library_active');

    // Store tab from the sidebar, then back to Home.
    await t.tap(find.byKey(const ValueKey('glass-tab-3')));
    await _settle(t);
    expect(TabletShellGate.tab.value, 3);
    await _openFrom(t);
    await t.tap(find.byKey(const ValueKey('glass-tab-0')));
    await _settle(t);
    expect(TabletShellGate.tab.value, 0);
    expect(t.takeException(), isNull);
  });

  testWidgets('collapse to rail, night mode, search, settings page',
      (t) async {
    await _phone(t);
    await _open(t);
    await t.tap(find.byKey(const ValueKey('glass-sidebar-toggle')));
    await _settle(t);
    expect(_rail, findsOneWidget);
    expect(_expanded, findsNothing);
    await _cap(t, '06_rail_collapsed');
    await t.tap(find.byKey(const ValueKey('glass-sidebar-toggle')));
    await _settle(t);
    expect(_expanded, findsOneWidget);

    await t.tap(find.byKey(const ValueKey('glass-night-row')));
    await _settle(t);
    expect(GlassSidebarPrefs.instance.night, isTrue);
    await _cap(t, '07_night_expanded');
    await t.tap(find.byKey(const ValueKey('glass-sidebar-toggle')));
    await _settle(t);
    await _cap(t, '08_night_rail');
    await t.tap(find.byKey(const ValueKey('glass-rail-night')));
    await _settle(t);
    expect(GlassSidebarPrefs.instance.night, isFalse);
    // Rail search tile expands and focuses search.
    await t.tap(find.byKey(const ValueKey('glass-rail-search')));
    await _settle(t);
    expect(_expanded, findsOneWidget);
    await t.enterText(find.byKey(const ValueKey('glass-sidebar-search')), 'voice');
    await _settle(t);
    expect(find.byKey(const ValueKey('glass-result-player')), findsOneWidget);
    await _cap(t, '09_search_settings');
    await t.tap(find.byKey(const ValueKey('glass-result-player')));
    await _settle(t, 12);
    expect(find.byType(PlayerSettingsScreen), findsOneWidget);
    expect(_expanded, findsNothing);
  });

  testWidgets('closes on outside tap, swipe and back', (t) async {
    await _phone(t);
    await _open(t);
    await t.tapAt(const Offset(380, 420));
    await _settle(t);
    expect(_expanded, findsNothing);

    await _open(t);
    await t.fling(_expanded, const Offset(-240, 0), 1200);
    await _settle(t);
    expect(_expanded, findsNothing);

    await _open(t);
    await t.binding.handlePopRoute();
    await _settle(t);
    expect(_expanded, findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('360 wide at 1.3x text: no overflow, expanded and rail',
      (t) async {
    await _phone(t, width: 360, height: 780, scale: 1.3);
    await _open(t);
    expect(t.takeException(), isNull);
    await _cap(t, '10_360_1_3x_expanded');
    await t.scrollUntilVisible(
        find.byKey(const ValueKey('glass-setting-request')), 200,
        scrollable: find.descendant(
            of: find.byKey(const ValueKey('glass-sidebar-list')),
            matching: find.byType(Scrollable)));
    await _settle(t);
    expect(t.takeException(), isNull);
    await _cap(t, '11_360_1_3x_scrolled_settings');
    await t.tap(find.byKey(const ValueKey('glass-sidebar-toggle')));
    await _settle(t);
    expect(_rail, findsOneWidget);
    expect(t.takeException(), isNull);
    await _cap(t, '12_360_1_3x_rail');
  });

}
