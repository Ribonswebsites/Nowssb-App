// Ribon, Dec 18: NowssB Earn simplified to one clean white page (word sales
// and commission, target and promotion, your link) with no background video;
// Subscription has no video background and never shows Subscribe on the tier
// the account already has, whatever name the server stored for it.
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/play_subscriptions.dart';
import 'package:nowssb/features/account/referral_capture.dart';
import 'package:nowssb/features/circle/circle_screen.dart';
import 'package:nowssb/features/earn/earn_kit.dart' show EarnGlass;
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

  group('Earn target and promotion fix', () {
    Map<String, dynamic> zeroNoLevels() => {
          'enabled': true,
          'countryOk': true,
          'words': 0,
          'balances': {'pendingINR': 0, 'availableINR': 0, 'lifetimeINR': 0, 'minPayoutINR': 1250},
          'payoutAccount': <String, dynamic>{},
          'ledger': <Map<String, dynamic>>[],
        };

    double bar(WidgetTester t) => t.widget<LinearProgressIndicator>(find.byKey(const ValueKey('earn-target-bar'))).value ?? -1;
    String line(WidgetTester t) => t.widget<Text>(find.byKey(const ValueKey('earn-target-line'))).data ?? '';

    for (final (name, body) in <(String, Map<String, dynamic>)>[
      ('answer without standing or ranks', zeroNoLevels()),
      ('standing without a next level', {...zeroNoLevels(), 'standing': {'title': 'Assistant Officer', 'ratePct': 0}}),
    ]) {
      testWidgets('0 words sold: bar empty, real next target, all levels ($name)', (t) async {
        EconomyApi.debugHandler = (n, d) async => n == 'earnSummary'
            ? body
            : n == 'linkHub'
                ? {'url': 'https://nowssb.com/w/app?r=SAAAU4938', 'code': 'SAAAU4938'}
                : <String, dynamic>{};
        await _mount(t, const CircleScreen(), h: 2400);
        expect(bar(t), 0.0);
        expect(line(t), '0 of 100 words sold · 100 more to become Officer');
        expect(line(t).contains('top level reached'), isFalse);
        expect(find.textContaining('top level reached'), findsNothing);
        expect(find.text('Starting out'), findsNothing);
        expect(find.byKey(const ValueKey('earn-levels-heading')), findsOneWidget);
        for (var i = 0; i < 6; i++) {
          expect(find.byKey(ValueKey('earn-level-row-$i')), findsOneWidget);
        }
        for (final n in ['Assistant Officer', 'Officer', 'Executive Officer I', 'Executive Officer II', 'Diamond I', 'Diamond II']) {
          expect(find.text(n), findsWidgets, reason: n);
        }
        expect(find.text('From 3000 words'), findsOneWidget);
        expect(find.text('50%'), findsOneWidget);
        expect(_cut(t), isEmpty);
        expect(t.takeException(), isNull);
        await _shot(t, 'earn_zero_words');
      });
    }

    testWidgets('0 words sold while the answer is still loading', (t) async {
      final never = Completer<Map<String, dynamic>>();
      EconomyApi.debugHandler = (n, d) async => n == 'earnSummary' ? never.future : <String, dynamic>{};
      await _mount(t, const CircleScreen(), h: 2400);
      expect(bar(t), 0.0);
      expect(line(t), '0 of 100 words sold · 100 more to become Officer');
      expect(find.textContaining('top level reached'), findsNothing);
      expect(find.byKey(const ValueKey('earn-level-row-5')), findsOneWidget);
      never.complete(zeroNoLevels());
      await _settle(t);
    });

    testWidgets('top level reached only at the highest level', (t) async {
      EconomyApi.debugHandler = (n, d) async => n == 'earnSummary' ? {...zeroNoLevels(), 'words': 3200} : <String, dynamic>{};
      await _mount(t, const CircleScreen(), h: 2400);
      expect(bar(t), 1.0);
      expect(line(t), '3200 words sold · top level reached');
      await _shot(t, 'earn_top_level');
    });

    testWidgets('Withdraw sheet is clean white and closes on outside tap, swipe and back', (t) async {
      EconomyApi.debugHandler = (n, d) async => n == 'earnSummary' ? zeroNoLevels() : <String, dynamic>{};
      await _mount(t, const CircleScreen(), h: 1400);
      final sheet = find.byKey(const ValueKey('earn-payout-sheet'));

      Future<void> open() async {
        await t.tap(find.byKey(const ValueKey('earn-withdraw')));
        await _settle(t);
        expect(sheet, findsOneWidget);
      }

      await open();
      final box = t.widget<Container>(sheet);
      expect((box.decoration! as BoxDecoration).color, Colors.white);
      expect(find.descendant(of: sheet, matching: find.byType(EarnGlass)), findsNothing);
      final title = t.widget<Text>(find.text('Withdraw your cash'));
      expect(title.style!.color, const Color(0xFF111111));
      final invite = find.byKey(const ValueKey('earn-payout-invite'));
      expect(invite, findsOneWidget);
      final mat = t.widget<Material>(find.descendant(of: invite, matching: find.byType(Material)).first);
      expect(mat.color, const Color(0xFF111111));
      expect(_cut(t), isEmpty);
      await _shot(t, 'earn_withdraw_sheet');

      // Outside tap.
      await t.tapAt(const Offset(195, 30));
      await _settle(t);
      expect(sheet, findsNothing);

      // Swipe down.
      await open();
      await t.fling(find.text('Withdraw your cash'), const Offset(0, 400), 1200);
      await _settle(t);
      expect(sheet, findsNothing);

      // Back.
      await open();
      await t.binding.handlePopRoute();
      await _settle(t);
      expect(sheet, findsNothing);
      expect(t.takeException(), isNull);
    });
  });

}
