// Ribon, Dec 18: NowssB Earn simplified to one clean white page (word sales
// and commission, target and promotion, your link) with no background video;
// Subscription has no video background and never shows Subscribe on the tier
// the account already has, whatever name the server stored for it.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/play_subscriptions.dart';
import 'package:nowssb/features/account/referral_capture.dart';
import 'package:nowssb/features/circle/circle_screen.dart';
import 'package:nowssb/features/earn/earn_start.dart';
import 'package:nowssb/features/economy/economy_api.dart';
import 'package:nowssb/features/programs/program_kit.dart' show ServerViewCache;
import 'package:nowssb/media/nwsb_video.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/subscription.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';
import 'support/test_fonts.dart';

const _out = String.fromEnvironment('FIX_SHOTS');
final _key = GlobalKey();

Map<String, dynamic> _summary() => {
      'enabled': true,
      'countryOk': true,
      'words': 240,
      'words90': 40,
      'standing': {'title': 'Officer', 'ratePct': 10, 'nextWords': 500, 'nextTitle': 'Senior Officer', 'canEarn': true},
      'balances': {'pendingINR': 120, 'availableINR': 640, 'lifetimeINR': 1800, 'minPayoutINR': 1250},
      'payoutAccount': {'ready': true, 'method': 'wise'},
      'ledger': [
        {'type': 'commission', 'note': 'Word sale commission', 'inr': 45, 'status': 'available', 'availableAt': 0},
        {'type': 'commission', 'note': 'Word sale commission', 'inr': 30, 'status': 'held', 'availableAt': 4102444800000},
      ],
      'ranks': [
        {'title': 'Assistant Officer', 'minWords': 0, 'ratePct': 0},
        {'title': 'Officer', 'minWords': 100, 'ratePct': 10},
        {'title': 'Senior Officer', 'minWords': 500, 'ratePct': 15},
      ],
    };

Future<void> _settle(WidgetTester t, [int n = 16]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _mount(WidgetTester t, Widget home, {double w = 390, double h = 844, double scale = 1}) async {
  t.view.physicalSize = Size(w, h);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(milliseconds: 300));
  await t.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(fontFamily: 'DM Sans'),
    builder: (c, child) => MediaQuery(
      data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale), disableAnimations: true),
      child: RepaintBoundary(key: _key, child: child!),
    ),
    home: home,
  ));
  await _settle(t);
}

Future<void> _shot(WidgetTester t, String name) async {
  if (_out.isEmpty) return;
  try {
    await precacheAll(t);
  } catch (_) {}
  await _settle(t, 4);
  final ro = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await ro.toImage(pixelRatio: 2);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Future<void> _toPlan(WidgetTester tester, int index) async {
  final pager = tester.widget<PageView>(find.byType(PageView).first);
  pager.controller!.jumpToPage(index);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

List<String> _cut(WidgetTester t) {
  final out = <String>[];
  void visit(RenderObject r) {
    if (r is RenderParagraph && r.didExceedMaxLines) out.add(r.text.toPlainText());
    r.visitChildren(visit);
  }
  visit(t.binding.rootElement!.renderObject!);
  return out;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await setUpHomeRender();
    await loadRoboto();
    await loadDmSans();
    await loadMaterialIcons();
    await setUpOfflineGoogleFonts();
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
  });
  setUp(() async {
    SharedPreferences.setMockInitialValues({'nwsb_terms_subscription': '1', 'nwsb_terms_hub': '1'});
    VideoPool.instance.debugDropAll();
    ServerViewCache.debugClear();
    await ReferralCapture.instance.debugReset();
    EarnIntro.debugShow = false;
    final m = EconomyMirror.instance;
    m.live = true;
    m.uid = 'seller';
    m.code = 'SAAAU4938';
    EconomyApi.debugHandler = (name, data) async {
      if (name == 'earnSummary') return _summary();
      if (name == 'linkHub') {
        return {
          'url': 'https://nowssb.com/w/app?r=SAAAU4938',
          'code': 'SAAAU4938',
          'links': <Map<String, dynamic>>[
            {'opens': 12, 'signups': 5, 'buyers': 3}
          ],
        };
      }
      return <String, dynamic>{};
    };
  });
  tearDown(() {
    EconomyApi.debugHandler = null;
    EarnIntro.debugShow = null;
    PlaySubscriptions.instance.debugSetEntitlement(tier: null);
    VideoPool.instance.debugDropAll();
  });

  group('Earn', () {
    for (final (w, s) in const [(360.0, 1.0), (360.0, 1.3), (390.0, 1.0), (390.0, 1.3), (800.0, 1.0)]) {
      testWidgets('white page, no video, three working parts at ${w.toInt()}@$s', (t) async {
        await _mount(t, const CircleScreen(), w: w, h: 2400, scale: s);
        expect(t.widget<Scaffold>(find.byKey(const ValueKey('earn-white-page'))).backgroundColor, Colors.white);
        expect(find.byType(NwsbVideo), findsNothing);
        expect(find.byType(EarnImageCard), findsNothing);
        expect(find.byKey(const ValueKey('earn-sales-card')), findsOneWidget);
        expect(find.byKey(const ValueKey('earn-target-card')), findsOneWidget);
        expect(find.byKey(const ValueKey('earn-link-card')), findsOneWidget);
        expect(t.widget<Text>(find.byKey(const ValueKey('earn-target-line'))).data, '240 of 500 words sold · 260 more to become Senior Officer');
        expect(find.text('Code SAAAU4938'), findsOneWidget);
        expect(find.text('Your team'), findsNothing);
        expect(find.text('Bonuses'), findsNothing);
        expect(t.takeException(), isNull);
        expect(_cut(t), isEmpty);
        await _shot(t, 'earn_${w.toInt()}_x$s');
      });
    }

    testWidgets('Withdraw, payout details, copy and share are on the page', (t) async {
      await _mount(t, const CircleScreen(), h: 2400);
      await t.ensureVisible(find.byKey(const ValueKey('earn-withdraw')));
      await t.tap(find.byKey(const ValueKey('earn-withdraw')));
      await _settle(t);
      expect(find.byKey(const ValueKey('earn-payout-sheet')), findsOneWidget);
      await t.binding.handlePopRoute();
      await _settle(t);
      expect(find.byKey(const ValueKey('earn-payout-sheet')), findsNothing);
      await _shot(t, 'earn_full');
    });
  });

  group('Subscription tier names', () {
    test('normalizeTier accepts older names and product ids', () {
      expect(PlaySubscriptions.normalizeTier('frequency'), 'frequency');
      expect(PlaySubscriptions.normalizeTier('Frequency'), 'frequency');
      expect(PlaySubscriptions.normalizeTier('Frequency X'), 'frequencyX');
      expect(PlaySubscriptions.normalizeTier('frequency_x'), 'frequencyX');
      expect(PlaySubscriptions.normalizeTier('frequencyx'), 'frequencyX');
      expect(PlaySubscriptions.normalizeTier('premium'), 'frequencyX');
      expect(PlaySubscriptions.normalizeTier('plus'), 'frequency');
      expect(PlaySubscriptions.normalizeTier('basic'), 'resonance');
      expect(PlaySubscriptions.normalizeTier('', productId: 'nowssb_resonance_yearly'), 'resonance');
      expect(PlaySubscriptions.normalizeTier('nowssb_frequencyx_monthly'), 'frequencyX');
      expect(PlaySubscriptions.normalizeTier(''), isNull);
      expect(PlaySubscriptions.normalizeTier(null), isNull);
    });
  });

  group('Subscription screen', () {
    const tiers = [('resonance', 1), ('frequency', 2), ('frequencyX', 3)];
    const stored = {
      'resonance': ['resonance', 'Resonance', 'basic'],
      'frequency': ['frequency', 'Frequency', 'plus'],
      'frequencyX': ['frequencyX', 'Frequency X', 'frequency_x', 'premium'],
    };
    for (final (tier, idx) in tiers) {
      for (final name in stored[tier]!) {
        testWidgets('holds "$name": plan $idx never shows Subscribe', (t) async {
          PlaySubscriptions.instance.debugSetEntitlement(tier: PlaySubscriptions.normalizeTier(name), billing: 'yearly');
          await _mount(t, const SubscriptionScreen());
          expect(find.byType(NwsbVideo), findsNothing);
          await _toPlan(t, idx);
          expect(find.text('Your current plan'), findsOneWidget, reason: name);
          expect(find.text('Subscribe'), findsNothing, reason: name);
          expect(find.ancestor(of: find.text('Your current plan'), matching: find.byType(ElevatedButton)), findsNothing);
          await t.tap(find.textContaining('Yearly').first);
          await t.pump(const Duration(milliseconds: 300));
          expect(find.text('Your current plan'), findsOneWidget);
          expect(find.text('Subscribe'), findsNothing);
          if (name == tier) await _shot(t, 'subscription_current_$tier');
        });
      }
    }

    testWidgets('not subscribed: paid tiers still say Subscribe; no video', (t) async {
      PlaySubscriptions.instance.debugSetEntitlement(tier: null);
      await _mount(t, const SubscriptionScreen());
      expect(find.byType(NwsbVideo), findsNothing);
      await _shot(t, 'subscription_top_no_video');
      await _toPlan(t, 2);
      expect(find.text('Subscribe'), findsWidgets);
      await _shot(t, 'subscription_not_subscribed');
    });

    for (final s in const [1.0, 1.3]) {
      testWidgets('360@$s: current plan badge fits', (t) async {
        PlaySubscriptions.instance.debugSetEntitlement(tier: 'frequencyX', billing: 'monthly');
        await _mount(t, const SubscriptionScreen(), w: 360, scale: s);
        await _toPlan(t, 3);
        expect(find.text('Your current plan'), findsOneWidget);
        expect(find.text('Subscribe'), findsNothing);
        expect(t.takeException(), isNull);
        expect(_cut(t).where((x) => x.contains('current plan')), isEmpty);
        await _shot(t, 'subscription_current_frequencyX_360_x$s');
      });
    }

    testWidgets('terms page has no video', (t) async {
      await _mount(t, const SubscriptionTermsScreen());
      expect(find.byType(NwsbVideo), findsNothing);
      await _shot(t, 'subscription_terms_no_video');
    });
  });
}
