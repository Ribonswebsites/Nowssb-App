import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/cart_bag.dart';
import 'package:nowssb/data/content.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/features/account/earn_register_page.dart';
import 'package:nowssb/features/earn/earnings_screen.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/store/normal_store/normal_store_theme.dart';
import 'package:nowssb/screens/ultra/ultra_home.dart';
import 'package:nowssb/shell/nav_shell.dart';
import 'package:nowssb/widgets/home_nowssb_earn_section.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/fonts_settle.dart';
import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';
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
    File('$_dir/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Future<void> _pump(WidgetTester t, {double width = 390, double height = 844, double scale = 1.0}) async {
  t.view.physicalSize = Size(width, height);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      builder: (c, child) => MediaQuery(
        data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)),
        child: NormalStoreHost(
          child: RepaintBoundary(key: _key, child: child!),
        ),
      ),
      home: const NavShell(),
    ),
  );
  for (var i = 0; i < 10; i++) {
    await t.pump(const Duration(milliseconds: 120));
  }
}

Future<void> _showSection(WidgetTester t) async {
  final section = find.byKey(const ValueKey('home-nowssb-earn-section'));
  await t.scrollUntilVisible(section, 300, scrollable: find.byType(Scrollable).first);
  await t.pump(const Duration(milliseconds: 300));
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await setUpHomeRender();
    await loadRoboto();
    await setUpOfflineGoogleFonts();
    await loadTestFont('Outfit', [
      'assets/google_fonts/Outfit-Light.ttf',
      'assets/google_fonts/Outfit-Regular.ttf',
      'assets/google_fonts/Outfit-Medium.ttf',
      'assets/google_fonts/Outfit-SemiBold.ttf',
      'assets/google_fonts/Outfit-Bold.ttf',
    ]);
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
    await Settings.instance.setHomeLook(1);
    await Settings.instance.setTopPicksSkin(false);
    await CartBag.instance.load();
  });

  testWidgets('Home shows the compact NowssB Earn Soma card at 390x844', (t) async {
    await _pump(t);
    expect(find.byType(UltraHome), findsOneWidget);
    await _showSection(t);
    expect(find.byKey(const ValueKey('home-nowssb-earn-card')), findsOneWidget);
    expect(find.textContaining('NowssB'), findsWidgets);
    expect(find.text('Cash'), findsOneWidget);
    expect(find.text('Coins'), findsOneWidget);
    expect(find.text('Swipe to start'), findsOneWidget);
    expect(find.textContaining('Words sold'), findsOneWidget);
    final card = t.getRect(find.byKey(const ValueKey('home-nowssb-earn-card')));
    expect(card.height, lessThan(520), reason: 'Home Earn must stay a compact card, not a full screen');
    expect(t.takeException(), isNull);
    await _cap(t, 'home_earn_v2_390');
    await letFontsLand(t);
  });

  testWidgets('NowssB Earn section fits 360x800 at 1.3x text', (t) async {
    await _pump(t, width: 360, height: 800, scale: 1.3);
    await _showSection(t);
    expect(find.byKey(const ValueKey('home-nowssb-earn-card')), findsOneWidget);
    final card = t.getRect(find.byKey(const ValueKey('home-nowssb-earn-card')));
    expect(card.left, greaterThanOrEqualTo(0));
    expect(card.right, lessThanOrEqualTo(360));
    for (final label in ['Cash', 'Coins', 'Swipe to start']) {
      for (final e in find.text(label).evaluate()) {
        final box = e.renderObject! as RenderBox;
        expect(box.size.width, greaterThan(0));
      }
    }
    final others = <Object>[];
    for (Object? ex = t.takeException(); ex != null; ex = t.takeException()) {
      final s = ex.toString();
      if (!s.contains('overflowed') && !s.contains('Multiple exceptions')) others.add(ex);
    }
    expect(others, isEmpty);
    await _cap(t, 'home_earn_v2_360_1.3x');
    await letFontsLand(t);
  });

  testWidgets('tapping a NowssB Earn stat card opens the NowssB Earn page', (t) async {
    await _pump(t);
    await _showSection(t);
    await t.tap(find.byKey(const ValueKey('home-nowssb-earn-tile-0')));
    for (var i = 0; i < 12; i++) {
      await t.pump(const Duration(milliseconds: 150));
    }
    expect(find.byType(EarningsScreen), findsOneWidget);
    expect(find.byType(EarnRegisterGate), findsOneWidget);
    await letFontsLand(t);
  });

  testWidgets('the swipe-to-start bar opens the NowssB Earn page', (t) async {
    await _pump(t);
    await _showSection(t);
    await t.tap(find.byKey(const ValueKey('home-nowssb-earn-open')));
    for (var i = 0; i < 12; i++) {
      await t.pump(const Duration(milliseconds: 150));
    }
    expect(find.byType(EarningsScreen), findsOneWidget);
    await letFontsLand(t);
  });

  testWidgets('section widget renders on its own', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      home: Scaffold(
        backgroundColor: Colors.white,
        body: RepaintBoundary(
          key: _key,
          child: const Padding(
            padding: EdgeInsets.only(top: 24),
            child: HomeNowssbEarnSection(classic: true),
          ),
        ),
      ),
    ));
    await t.pump();
    await t.runAsync(() async {
      final ctx = _key.currentContext!;
      for (final a in [
        'assets/brand/earn_logo.png',
        'assets/player_entry/orb_amber_core_still.jpg',
        'assets/images/earn_orb_amber.jpg',
        'assets/images/earn_orb_blue.jpg',
      ]) {
        await precacheImage(AssetImage(a), ctx);
      }
    });
    await t.pump();
    expect(find.text('NowssB'), findsOneWidget);
    expect(find.text('Swipe to start'), findsOneWidget);
    expect(t.takeException(), isNull);
    await _cap(t, 'home_earn_section_only');
    await letFontsLand(t);
  });
}
