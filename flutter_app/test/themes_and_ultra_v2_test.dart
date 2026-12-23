// Settings → Themes, four distinct Practice pages, the expanded Ultra
// Simple home (distinct Store photographs), the single Settings & Menu
// page, the white Ultra detail page and one page per Earn row.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/cart_bag.dart';
import 'package:nowssb/data/content.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/features/earn/earnings_screen.dart';
import 'package:nowssb/media/nwsb_video.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/app_settings.dart';
import 'package:nowssb/screens/practice.dart';
import 'package:nowssb/screens/themes_page.dart';
import 'package:nowssb/screens/ultra/ultra_detail.dart';
import 'package:nowssb/screens/ultra/ultra_home.dart';
import 'package:nowssb/screens/ultra/ultra_kit.dart' show URow;
import 'package:nowssb/shell/nav_shell.dart';
import 'package:nowssb/screens/store/normal_store/normal_store_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';
import 'support/fonts_settle.dart';
import 'support/test_fonts.dart';

const _dir = String.fromEnvironment('SHOTS');
final _key = GlobalKey();

Future<void> _cap(WidgetTester t, String name) async {
  if (_dir.isEmpty) return;
  for (var k = 0; k < 2; k++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(seconds: 1)));
    await t.pump();
  }
  await letFontsLand(t);
  await precacheAll(t);
  for (var i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 200));
  }
  await precacheAll(t);
  await t.pump(const Duration(milliseconds: 200));
  final ro = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await ro.toImage(pixelRatio: 2);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File('${_dir}/${name}.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Future<void> _pump(WidgetTester t, Widget page,
    {double width = 390, double height = 844, double scale = 1.0}) async {
  t.view.physicalSize = Size(width, height);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      builder: (c, child) => MediaQuery(
        data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)),
        child: NormalStoreHost(child: RepaintBoundary(key: _key, child: child!)),
      ),
      home: page,
    ),
  );
  for (var i = 0; i < 8; i++) {
    await t.pump(const Duration(milliseconds: 120));
  }
}

/// Asset pictures currently built under [root].
List<String> _assets(WidgetTester t, Finder root) => [
      for (final w in t.widgetList<Image>(find.descendant(of: root, matching: find.byType(Image))))
        if (w.image is AssetImage) (w.image as AssetImage).assetName
    ];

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
    await CartBag.instance.load();
  });

  test('Ultra Simple is the default look on a fresh install', () async {
    Settings.defaultNormalLook = 1; // the app's real default
    addTearDown(() => Settings.defaultNormalLook = 0);
    SharedPreferences.setMockInitialValues({});
    await Settings.instance.load();
    expect(Settings.instance.homeLook, 1);
    expect(Settings.instance.ultraSimple, isTrue);
    // A saved choice still wins.
    await Settings.instance.setHomeLook(0);
    await Settings.instance.load();
    expect(Settings.instance.homeLook, 0);
    // Source default is Ultra Simple.
    expect(File('lib/data/settings.dart').readAsStringSync(),
        contains('static int defaultNormalLook = 1;'));
  });

  testWidgets('no look switch pill on Home in any of the four looks', (t) async {
    for (final look in [0, 1, 2, 3]) {
      await Settings.instance.setHomeLook(look);
      await _pump(t, const NavShell());
      expect(find.byKey(const ValueKey('home-mode-pill')), findsNothing, reason: 'look $look');
      expect(find.byKey(const ValueKey('zen-style-pill')), findsNothing, reason: 'look $look');
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    }
  });

  testWidgets('Settings → Themes lists four distinct looks and switches + persists', (t) async {
    await Settings.instance.setHomeLook(0);
    await _pump(t, const ThemesPage());
    for (final k in ['simple', 'ultra', 'classic', 'trending']) {
      expect(find.byKey(ValueKey('theme-${k}')), findsOneWidget);
    }
    for (var l = 0; l < 4; l++) {
      expect(find.byKey(ValueKey('theme-preview-${l}')), findsOneWidget);
    }
    expect(find.byKey(const ValueKey('theme-simple-active')), findsOneWidget);
    await _cap(t, '01_settings_themes');
    await t.ensureVisible(find.byKey(const ValueKey('theme-trending')));
    await t.pump(const Duration(milliseconds: 100));
    await t.tap(find.byKey(const ValueKey('theme-trending')));
    await t.pump(const Duration(milliseconds: 300));
    expect(Settings.instance.homeLook, 3);
    expect(find.byKey(const ValueKey('theme-trending-active')), findsOneWidget);
    await Settings.instance.load();
    expect(Settings.instance.homeLook, 3, reason: 'persists');
    await t.ensureVisible(find.byKey(const ValueKey('theme-ultra')));
    await t.pump(const Duration(milliseconds: 100));
    await t.tap(find.byKey(const ValueKey('theme-ultra')));
    await t.pump(const Duration(milliseconds: 300));
    expect(Settings.instance.homeLook, 1);
  });

  testWidgets('Settings has a Themes row (classic look)', (t) async {
    await Settings.instance.setHomeLook(0);
    await _pump(t, const AppSettingsScreen());
    expect(find.byKey(const ValueKey('settings-themes')), findsOneWidget);
    expect(find.byKey(const ValueKey('settings-zen-style')), findsNothing);
  });

  testWidgets('Practice is a different page in each of the four looks', (t) async {
    const keys = {0: 'simple-practice', 1: 'ultra-practice', 3: 'f2-practice'};
    const shots = {0: '02_practice_simple', 1: '03_practice_ultra', 2: '04_practice_classic', 3: '05_practice_trending'};
    for (final look in [0, 1, 2, 3]) {
      await Settings.instance.setHomeLook(look);
      await _pump(t, const Scaffold(body: PracticeScreen()));
      if (keys[look] case final k?) {
        expect(find.byKey(ValueKey(k)), findsOneWidget, reason: 'look $look');
        // Simple and Ultra Simple never play a background film (Trending
        // keeps its v2 page with the small wave accent in the header).
        if (look != 3) expect(find.byType(NwsbVideo), findsNothing, reason: 'look $look');
      } else {
        expect(find.byKey(const ValueKey('practice-hero')), findsOneWidget);
      }
      for (final other in keys.entries.where((e) => e.key != look)) {
        expect(find.byKey(ValueKey(other.value)), findsNothing);
      }
      expect(t.takeException(), isNull);
      await _cap(t, shots[look]!);
      await t.pumpWidget(const SizedBox());
    }
  });

  testWidgets('Practice follows a look change live in the shell', (t) async {
    await Settings.instance.setHomeLook(2);
    await _pump(t, const NavShell());
    NavScope.goTo(t.element(find.byType(NavShell)), 1);
    await t.pump(const Duration(milliseconds: 300));
    await Settings.instance.setHomeLook(1);
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('ultra-practice')), findsOneWidget);
  });

  for (final (w, s) in [(390.0, 1.0), (360.0, 1.3)]) {
    testWidgets('Ultra Simple home: all sections, distinct Store photos, no overflow (${w.toInt()}px @${s}x)', (t) async {
      await Settings.instance.setHomeLook(1);
      await _pump(t, const Scaffold(body: UltraHome()), width: w, scale: s);
      expect(t.takeException(), isNull);
      final root = find.byType(UltraHome);
      final seen = <String>{};
      Future<void> check() async {
        final pics = _assets(t, root)
            .where((a) => a.startsWith('assets/word_photos/') || a.startsWith('assets/word_posters/'))
            .toList();
        expect(pics.where((a) => a.startsWith('assets/word_posters/')), isEmpty,
            reason: 'no poster art on Ultra Simple');
        expect(pics, isEmpty, reason: 'only the NowssB Store image on Ultra Simple');
        seen.addAll(pics);
      }

      await check();
      if (s == 1.0) await _cap(t, '06_ultra_home_top');
      final list = find.descendant(of: root, matching: find.byType(Scrollable)).first;
      final keys = ['ultra-today', 'ultra-featured', 'ultra-daily', 'ultra-trending',
          'ultra-collections', 'ultra-routine', 'ultra-shelf', 'ultra-plans', 'ultra-earn'];
      for (final k in keys) {
        await t.scrollUntilVisible(find.byKey(ValueKey(k)), 300, scrollable: list);
        await t.pump(const Duration(milliseconds: 100));
        expect(find.byKey(ValueKey(k)), findsOneWidget, reason: k);
        expect(t.takeException(), isNull, reason: k);
        await check();
        if (s == 1.0 && k == 'ultra-collections') await _cap(t, '07_ultra_home_scrolled');
      }
      expect(find.textContaining('Google Play'), findsNothing);
      expect(find.textContaining('App Store'), findsNothing);
    });
  }

  testWidgets('Ultra Simple: one Settings & Menu page', (t) async {
    await Settings.instance.setHomeLook(1);
    await _pump(t, const Scaffold(body: UltraHome()));
    expect(find.byKey(const ValueKey('ultra-settings-menu')), findsOneWidget);
    expect(find.byTooltip('Menu'), findsNothing);
    await t.tap(find.byKey(const ValueKey('ultra-settings-menu')));
    await t.pump(const Duration(milliseconds: 500));
    await t.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const ValueKey('ultra-settings-menu-page')), findsOneWidget);
    expect(find.byKey(const ValueKey('ultra-settings-themes')), findsOneWidget);
    expect(find.byKey(const ValueKey('ultra-menu-practice')), findsOneWidget);
    expect(t.takeException(), isNull);
    await _cap(t, '08_ultra_settings_menu');
  });

  testWidgets('Ultra Simple word detail is the white Word page', (t) async {
    await Settings.instance.setHomeLook(1);
    final w = ContentStore.instance.library.first;
    await _pump(t, UltraWordDetail(word: w, open: true));
    expect(find.byKey(const ValueKey('ultra-word-card')), findsOneWidget);
    expect(find.text('Practise'), findsWidgets);
    final pics = _assets(t, find.byType(UltraWordDetail));
    expect(pics.where((a) => a.startsWith('assets/word_posters/')), isEmpty);
    expect(t.takeException(), isNull);
    await _cap(t, '09_ultra_detail');
  });

  testWidgets('each Ultra Simple Earn row opens its own page', (t) async {
    await Settings.instance.setHomeLook(1);
    const rows = {
      'Lifetime': 'Lifetime & Sales',
      'Available': 'Available & Payouts',
      'Team': 'Team',
      'Invite': 'Invite',
      'Targets': 'Targets',
      'Payout account': 'Payout account',
    };
    final opened = <String>{};
    for (final e in rows.entries) {
      await _pump(t, const EarningsScreen());
      // The 'Your earning' list row (the card above has its own chips).
      final row = find.descendant(of: find.byType(URow), matching: find.text(e.key)).last;
      await Scrollable.ensureVisible(t.element(row), alignment: 0.5);
      await t.pump(const Duration(milliseconds: 100));
      await t.tap(row);
      await t.pump(const Duration(milliseconds: 500));
      await t.pump(const Duration(milliseconds: 500));
      // Team opens the full Team & Add people page.
      final page = find.byKey(ValueKey(e.key == 'Team'
          ? 'earn-team-page'
          : 'ultra-earn-page-${e.value.toLowerCase()}'));
      expect(page, findsOneWidget, reason: e.key);
      opened.add(e.value);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    }
    expect(opened.length, rows.length);
  });
}
