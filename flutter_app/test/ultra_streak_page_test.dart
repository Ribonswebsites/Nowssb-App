import 'dart:io';
import 'package:flutter/services.dart';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/cart_bag.dart';
import 'package:nowssb/data/content.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/store/normal_store/normal_store_theme.dart';
import 'package:nowssb/screens/ultra/ultra_home.dart';
import 'package:nowssb/screens/ultra/ultra_streak.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/fonts_settle.dart';
import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';
import 'support/test_fonts.dart';

const _shotsDir = String.fromEnvironment('SHOTS');
final _capKey = GlobalKey();

Future<void> _capture(WidgetTester t, String filename) async {
  if (_shotsDir.isEmpty) return;
  for (var k = 0; k < 2; k++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 600)));
    await t.pump();
  }
  await letFontsLand(t);
  await precacheAll(t);
  for (var i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 120));
  }
  final ro = _capKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await ro.toImage(pixelRatio: 2.0);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_shotsDir/$filename')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Future<void> _pumpPage(
  WidgetTester t,
  Widget page, {
  double width = 390,
  double height = 844,
}) async {
  t.view.physicalSize = Size(width, height);
  t.view.devicePixelRatio = 1.0;
  addTearDown(t.view.reset);

  await t.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      builder: (c, child) => NormalStoreHost(
        child: RepaintBoundary(key: _capKey, child: child!),
      ),
      home: page,
    ),
  );
  for (var i = 0; i < 8; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  final sampleDate = DateTime(2026, 12, 24);

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await setUpHomeRender();
    await loadRoboto();
    await loadDmSans();
    final dmFile = File('test/fonts/DMSans.ttf');
    if (dmFile.existsSync()) {
      final bytes = dmFile.readAsBytesSync();
      for (final fam in const [
        'DMSans_regular',
        'DMSans_300',
        'DMSans_400',
        'DMSans_500',
        'DMSans_600',
        'DMSans_700',
      ]) {
        await (FontLoader(fam)
              ..addFont(Future.value(ByteData.sublistView(bytes))))
            .load();
      }
    }
    await setUpOfflineGoogleFonts();
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
    SharedPreferences.setMockInitialValues({});
    await ContentStore.instance.start();
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    UltraStreakStore.instance.resetForTest();
    await Settings.instance.load();
    await Settings.instance.setHomeLook(1);
    await CartBag.instance.load();
  });

  testWidgets('Ultra Simple home shows Streak section card and opens Streak page',
      (t) async {
    await _pumpPage(t, const UltraHome());
    expect(find.byKey(const ValueKey('ultra-streak-card')), findsOneWidget);
    expect(find.text('Your streak'), findsOneWidget);

    await t.ensureVisible(find.byKey(const ValueKey('ultra-streak-card')));
    await t.pump(const Duration(milliseconds: 150));
    await t.tap(find.byKey(const ValueKey('ultra-streak-card')));
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }

    expect(find.byType(UltraStreakPage), findsOneWidget);
    expect(find.byKey(const ValueKey('streak-day-month-toggle')), findsOneWidget);
  });

  testWidgets('Streak Day/Month toggle, metric pills, and Detail navigation work',
      (t) async {
    await _pumpPage(
      t,
      UltraStreakPage(streakOverride: 18, nowOverride: sampleDate),
    );

    expect(find.text('Day 18'), findsOneWidget);
    expect(find.text('Today, 24 December'), findsOneWidget);
    expect(find.text('Steady practice'), findsOneWidget);
    expect(find.text('Energy'), findsNothing);
    expect(find.text('Mood'), findsNothing);
    expect(find.text('Sleep'), findsNothing);
    expect(find.text('Listen'), findsOneWidget);
    expect(find.text('Practice'), findsOneWidget);
    expect(find.text('Stillness'), findsOneWidget);

    // Capture Screen 1 preview (matching phone-left.png)
    await _capture(t, 'built-streak-day.png');

    // Toggle pillar pills (Listen, Practice, Stillness)
    await t.tap(find.byKey(const ValueKey('streak-pill-listen')));
    await t.pump(const Duration(milliseconds: 150));
    expect(UltraStreakStore.instance.metricsFor(sampleDate).contains('listen'), isTrue);

    await t.tap(find.byKey(const ValueKey('streak-pill-practice')));
    await t.pump(const Duration(milliseconds: 150));
    expect(UltraStreakStore.instance.metricsFor(sampleDate).contains('practice'), isTrue);

    await t.tap(find.byKey(const ValueKey('streak-pill-stillness')));
    await t.pump(const Duration(milliseconds: 150));
    expect(UltraStreakStore.instance.metricsFor(sampleDate).contains('stillness'), isTrue);

    // Switch Day -> Month -> Day
    await t.tap(find.byKey(const ValueKey('streak-tab-month')));
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 80));
    }
    expect(find.byKey(const ValueKey('streak-month-calendar')), findsOneWidget);

    await t.tap(find.byKey(const ValueKey('streak-tab-day')));
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 80));
    }
    expect(find.byKey(const ValueKey('streak-pill-listen')), findsOneWidget);

    // Tap charcoal '>' button to open Screen 2 (Streak Detail)
    await t.tap(find.byKey(const ValueKey('streak-open-detail-btn')));
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(UltraStreakDetailPage), findsOneWidget);
    expect(find.byKey(const ValueKey('streak-orb-chart-card')), findsOneWidget);
    expect(find.byKey(const ValueKey('streak-checkin-card')), findsOneWidget);
    expect(find.byKey(const ValueKey('streak-insights-card')), findsOneWidget);
    expect(find.text('24 December'), findsOneWidget);
    expect(find.text('Sound meditation'), findsOneWidget);
    expect(find.text('Steady\npractice'), findsOneWidget);
    expect(find.text('Check-in'), findsNothing);
    expect(find.textContaining('Mood'), findsNothing);
    expect(find.text('No practice'), findsOneWidget);

    // Capture Screen 2 preview (matching phone-right.png)
    await _capture(t, 'built-streak-detail.png');

    // Tap another date in the 5-day row (-1 => 23 December)
    await t.tap(find.byKey(const ValueKey('streak-date-offset--1')));
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 80));
    }
    expect(find.text('23 December'), findsOneWidget);

    // Toggle a check-in icon on the selected date
    await t.tap(find.byKey(const ValueKey('streak-tag-listen')));
    await t.pump(const Duration(milliseconds: 150));
    expect(
      UltraStreakStore.instance
          .tagsFor(DateTime(2026, 12, 23))
          .contains('listen'),
      isTrue,
    );

    // Open Insights bottom sheet
    await t.ensureVisible(find.byKey(const ValueKey('streak-insights-card')));
    await t.pump(const Duration(milliseconds: 100));
    await t.tap(find.byKey(const ValueKey('streak-insights-card')));
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 80));
    }
    expect(find.text('Close'), findsOneWidget);
  });

  testWidgets('Zero overflow on small phone (360x780) and tablet (1024x768)',
      (t) async {
    for (final size in const [Size(360, 780), Size(1024, 768)]) {
      await _pumpPage(
        t,
        UltraStreakPage(streakOverride: 18, nowOverride: sampleDate),
        width: size.width,
        height: size.height,
      );
      expect(t.takeException(), isNull);

      await _pumpPage(
        t,
        UltraStreakDetailPage(streakOverride: 18, nowOverride: sampleDate),
        width: size.width,
        height: size.height,
      );
      expect(t.takeException(), isNull);
    }
  });
}
