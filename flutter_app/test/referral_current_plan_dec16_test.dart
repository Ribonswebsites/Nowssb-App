// Ribon, 16 Dec: a person already subscribed still saw "Subscribe" on the
// tier they already have. The tier they hold now says "Your current plan"
// and never starts a purchase; other tiers say Upgrade or Switch plan.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/play_subscriptions.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/subscription.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/test_fonts.dart';

const _shots = String.fromEnvironment('REF_SHOTS');

Future<void> _shot(WidgetTester tester, String name) async {
  if (_shots.isEmpty) return;
  final ro = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot-root')));
  await tester.runAsync(() async {
    final img = await ro.toImage(pixelRatio: 1.5);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    Directory(_shots).createSync(recursive: true);
    File('$_shots/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Future<void> _open(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size * 2;
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const MaterialApp(
    home: RepaintBoundary(key: ValueKey('shot-root'), child: SubscriptionScreen()),
  ));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> _toPlan(WidgetTester tester, int index) async {
  final pager = tester.widget<PageView>(find.byType(PageView).first);
  pager.controller!.jumpToPage(index);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({'nwsb_terms_subscription': '1'}));
  setUpAll(() async {
    FakeVideoPlatform();
    await loadRoboto();
    await loadDmSans();
    await loadMaterialIcons();
    VideoPool.debugDeadlines = false;
  });
  setUp(VideoPool.instance.debugDropAll);
  tearDown(() {
    VideoPool.instance.debugDropAll();
    PlaySubscriptions.instance.debugSetEntitlement(tier: null);
  });

  test('holdsTier: same tier on either billing period, nothing when ended', () {
    final ps = PlaySubscriptions.instance;
    ps.debugSetEntitlement(tier: 'frequency', productId: 'nowssb_frequency_yearly', billing: 'yearly');
    expect(ps.holdsTier('frequency'), isTrue);
    expect(ps.isActivePlan('frequency', yearly: false), isFalse);
    expect(ps.holdsTier('resonance'), isFalse);
    ps.debugSetEntitlement(tier: 'frequency', billing: 'monthly', until: DateTime.now().subtract(const Duration(days: 1)));
    expect(ps.holdsTier('frequency'), isFalse);
    ps.debugSetEntitlement(tier: null);
    expect(ps.holdsTier('frequency'), isFalse);
  });

  for (final (label, size) in [('phone', const Size(390, 844)), ('tablet', const Size(800, 1280))]) {
    testWidgets('$label: not subscribed — paid tiers say Subscribe', (tester) async {
      PlaySubscriptions.instance.debugSetEntitlement(tier: null);
      await _open(tester, size);
      await _toPlan(tester, 2);
      expect(find.text('Subscribe'), findsWidgets);
      expect(find.text('Your current plan'), findsNothing);
      await _shot(tester, label + '_not_subscribed_frequency');
    });

    testWidgets('$label: on Frequency yearly — Frequency says Your current plan on Monthly and Yearly', (tester) async {
      PlaySubscriptions.instance.debugSetEntitlement(tier: 'frequency', productId: 'nowssb_frequency_yearly', billing: 'yearly');
      await _open(tester, size);
      await _toPlan(tester, 2);
      expect(find.text('Your current plan'), findsOneWidget);
      expect(find.text('Subscribe'), findsNothing);
      await _shot(tester, label + '_frequency_current_monthly_view');
      await tester.tap(find.textContaining('Yearly').first);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Your current plan'), findsOneWidget);
      expect(find.text('Subscribe'), findsNothing);
      await _shot(tester, label + '_frequency_current_yearly_view');
      // Tapping it does not start a purchase; it explains.
      await tester.ensureVisible(find.text('Your current plan'));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.text('Your current plan'), warnIfMissed: true);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('already your plan'), findsOneWidget);
    });

    testWidgets('$label: on Frequency — lower tier says Switch plan, higher says Upgrade', (tester) async {
      PlaySubscriptions.instance.debugSetEntitlement(tier: 'frequency', billing: 'monthly');
      await _open(tester, size);
      await _toPlan(tester, 1);
      expect(find.text('Switch plan'), findsOneWidget);
      await _shot(tester, label + '_frequency_holder_resonance');
      await _toPlan(tester, 3);
      expect(find.text('Upgrade'), findsOneWidget);
      expect(find.text('Subscribe'), findsNothing);
      await _shot(tester, label + '_frequency_holder_frequencyx');
    });
  }
}
