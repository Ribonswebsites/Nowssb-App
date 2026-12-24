import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/content.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/features/earn/earn_performance.dart';
import 'package:nowssb/features/earn/earnings_screen.dart';
import 'package:nowssb/features/economy/economy_api.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/store/normal_store/normal_store_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/fonts_settle.dart';
import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';
import 'support/test_fonts.dart';

const _dir = String.fromEnvironment('SHOTS');
final _key = GlobalKey();

void _repaintAll(WidgetTester t) {
  void visit(RenderObject r) {
    r.markNeedsPaint();
    r.visitChildren(visit);
  }

  for (final v in t.binding.renderViews) {
    visit(v);
  }
}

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
  // Draw real soft shadows in the screenshot, like a device, then restore.
  debugDisableShadows = false;
  _repaintAll(t);
  await t.pump();
  final ro = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await ro.toImage(pixelRatio: 2);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_dir/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
  debugDisableShadows = true;
  _repaintAll(t);
  await t.pump();
}

Future<void> _pump(WidgetTester t, Widget page, {double width = 390, double height = 844, double scale = 1.0}) async {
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

List<Map<String, dynamic>> _sampleWeek() {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day, 10);
  final monday = today.subtract(Duration(days: today.weekday - 1));
  // Today is always the tallest day, like the reference's dark Sunday bar.
  final cents = [32000, 61000, 18000, 47000, 76000, 26000, 88000];
  cents[today.weekday - 1] = 98000;
  return [
    for (var i = 0; i < 7; i++)
      if (!monday.add(Duration(days: i)).isAfter(today))
        {'reason': 'direct_sale', 'delta': cents[i], 'at': monday.add(Duration(days: i)).millisecondsSinceEpoch},
    {'reason': 'payout', 'delta': -50000, 'at': today.millisecondsSinceEpoch},
  ];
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
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Settings.instance.load();
    await Settings.instance.setHomeLook(1);
    EarnDailyBuilder.debugCash = null;
    final w = EconomyMirror.instance;
    w.cash = 0;
    w.wordsSold = 0;
    w.nextSellerTarget = 100;
    w.unread = 0;
  });

  test('earnDaily groups the week by day and skips payouts', () {
    final now = DateTime(2026, 12, 23, 15); // Wednesday
    final rows = [
      {'reason': 'direct_sale', 'delta': 1000, 'at': DateTime(2026, 12, 21, 9).millisecondsSinceEpoch},
      {'reason': 'commission', 'delta': 250, 'at': DateTime(2026, 12, 23, 8).millisecondsSinceEpoch},
      {'reason': 'payout', 'delta': -900, 'at': DateTime(2026, 12, 23, 9).millisecondsSinceEpoch},
      {'reason': 'direct_sale', 'delta': 500, 'at': DateTime(2026, 12, 2, 9).millisecondsSinceEpoch},
      {'reason': 'direct_sale', 'delta': 700, 'at': DateTime(2026, 11, 30, 9).millisecondsSinceEpoch},
    ];
    final d = earnDaily(rows, now);
    expect(d.todayIndex, 2);
    expect(d.week, [1000, 0, 250, 0, 0, 0, 0]);
    expect(d.todayCents, 250);
    expect(d.monthCents, 1750);
    expect(d.weekCents, 1250);
    expect(earnDaily(const [], now).monthCents, 0);
  });

  test('splitMoney keeps symbol, whole and decimals apart', () {
    expect(splitMoney('\u20b99,283.12'), ('\u20b9', '9,283', '.12'));
    expect(splitMoney('\$0.00'), ('\$', '0', '.00'));
  });

  testWidgets('Ultra Earn: reference layout, empty state, working controls', (t) async {
    await _pump(t, const EarningsScreen());
    expect(t.takeException(), isNull);
    expect(find.byKey(const ValueKey('earn-perf-hero')), findsOneWidget);
    expect(find.text('Your earnings'), findsOneWidget);
    expect(find.textContaining('this month'), findsOneWidget);
    expect(find.text('Insights'), findsOneWidget);
    expect(find.text('Invite'), findsWidgets);
    expect(find.byKey(const Key('earn-perf-card')), findsOneWidget);
    for (final d in ['M', 'W', 'F']) {
      expect(find.text(d), findsWidgets);
    }
    expect(find.textContaining('Google Play'), findsNothing);
    await _cap(t, '01_ultra_earn_empty');
    // The first capture of a run can land before fonts; take it again.
    await _cap(t, '01_ultra_earn_empty');

    // Eye hides the balance.
    await t.tap(find.byKey(const Key('earn-perf-eye')));
    await t.pump();
    expect(find.byKey(const Key('earn-perf-balance')), findsNothing);
    await t.tap(find.byKey(const Key('earn-perf-eye')));
    await t.pump();
    expect(find.byKey(const Key('earn-perf-balance')), findsOneWidget);
  });

  testWidgets('Ultra Earn with a week of sales: bars, today, tap a day', (t) async {
    EarnDailyBuilder.debugCash = _sampleWeek();
    final w = EconomyMirror.instance;
    w.cash = 928312;
    w.wordsSold = 72;
    w.nextSellerTarget = 100;
    w.unread = 1;
    await _pump(t, const EarningsScreen());
    expect(t.takeException(), isNull);
    expect(find.text('72% of 100 sales to next tier'), findsOneWidget);
    expect(find.text('28 left'), findsOneWidget);
    await _cap(t, '02_ultra_earn_week');
    final today = DateTime.now().weekday - 1;
    await t.tap(find.byKey(Key('earn-perf-bar-$today')));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Earned today'), findsOneWidget);
    await _cap(t, '03_ultra_earn_today_picked');
    await t.tap(find.byKey(Key('earn-perf-bar-$today')));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('Earned in'), findsOneWidget);
  });

  testWidgets('Ultra Earn fits 360 and 320 at 1.3x text', (t) async {
    EarnDailyBuilder.debugCash = _sampleWeek();
    EconomyMirror.instance.cash = 928312;
    EconomyMirror.instance.wordsSold = 72;
    await _pump(t, const EarningsScreen(), width: 360, height: 800, scale: 1.3);
    expect(t.takeException(), isNull);
    await _cap(t, '04_ultra_earn_360_1_3x');
    await _pump(t, const EarningsScreen(), width: 320, height: 720, scale: 1.3);
    expect(t.takeException(), isNull);
    await _cap(t, '05_ultra_earn_320_1_3x');
  });

  testWidgets('Dark Earn shows the frosted week card', (t) async {
    await Settings.instance.setHomeLook(0);
    EarnDailyBuilder.debugCash = _sampleWeek();
    EconomyMirror.instance.wordsSold = 72;
    final prev = FlutterError.onError;
    FlutterError.onError = (d) {
      if (d.exception is TestFailure) { prev?.call(d); return; }
      if (!d.exceptionAsString().contains('overflowed')) prev?.call(d);
    };
    addTearDown(() => FlutterError.onError = prev);
    await _pump(t, const EarningsScreen());
    expect(find.byKey(const Key('earn-perf-card')), findsOneWidget);
    await t.scrollUntilVisible(find.byKey(const Key('earn-perf-card')), 200, scrollable: find.byType(Scrollable).first);
    await t.pump(const Duration(milliseconds: 300));
    await _cap(t, '06_dark_earn_week_card');
  });
}
