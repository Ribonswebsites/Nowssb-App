// Earn made simple (Ribon, Nov 30). Older header:
// Earn pages in the betting-reference layout, NowssB black glass and white (Ribon, Nov 23): the Your Earnings sheet, the
// Your day card, Complete your profile, every NowssB Earn Programmes tab and
// the coin pill that drops over the page header. Fit checks at 360 and 390,
// text scale 1.0 and 1.3. Shots: --dart-define=ES_SHOTS=<dir>.
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/features/account/referral_capture.dart';
import 'package:nowssb/features/circle/circle_screen.dart';
import 'package:nowssb/features/earn/earn_kit.dart';
import 'package:nowssb/features/earn/earn_start.dart';
import 'package:nowssb/features/coins/coins_screen.dart';
import 'package:nowssb/features/economy/coin_collect.dart';
import 'package:nowssb/features/economy/economy_api.dart';
import 'package:nowssb/features/programs/program_kit.dart' show ServerViewCache;
import 'package:nowssb/media/video_pool.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';
import 'support/test_fonts.dart';

const _out = String.fromEnvironment('EF_SHOTS');
final _key = GlobalKey();

/// A brand-new account as the server starts it (Ribon's own screenshots).
Map<String, dynamic> _summary() => {
      'enabled': true,
      'countryOk': true,
      'words': 0,
      'words90': 0,
      'standing': {'metal': 'Bronze', 'title': 'Assistant Officer', 'ratePct': 0, 'nextWords': 100, 'nextTitle': 'Officer', 'keep90': 5, 'canEarn': false, 'teamMax': 0, 'leg': [0, 0], 'appoints': <String>[]},
      'balances': {'pendingINR': 0, 'availableINR': 0, 'lifetimeINR': 0, 'minPayoutINR': 1250},
      'payoutAccount': <String, dynamic>{},
      'ledger': <Map<String, dynamic>>[],
      'targets': [
        for (final (w, cash, coins, card) in const [(100, 1000, 300, 'rare'), (500, 3500, 1000, 'epic'), (1000, 4500, 2000, 'legendary'), (2000, 9000, 4000, 'legendary'), (3000, 10500, 6000, 'mythic')])
          {'words': w, 'cashINR': cash, 'coins': coins, 'coupon': card, 'reached': false},
      ],
      'ranks': [
        {'title': 'Assistant Officer', 'minWords': 0, 'ratePct': 0, 'leg': [0, 0], 'plan': 'any', 'metal': 'Bronze'},
        {'title': 'Officer', 'minWords': 100, 'ratePct': 10, 'leg': [3, 1], 'plan': 'any', 'metal': 'Silver'},
        {'title': 'Senior Officer', 'minWords': 500, 'ratePct': 15, 'leg': [4, 2], 'plan': 'top', 'metal': 'Gold'},
      ],
      'team': <Map<String, dynamic>>[],
      'invites': <Map<String, dynamic>>[],
      'sentInvites': <Map<String, dynamic>>[],
    };

Completer<Map<String, dynamic>>? _hold;
final _calls = <String>[];
Map<String, dynamic>? _summaryOverride;

void _fake() {
  EconomyApi.debugHandler = (name, data) async {
    _calls.add(name);
    if (name == 'earnSummary') return _summaryOverride ?? _summary();
    if (name == 'linkHub') {
      if (_hold != null) return _hold!.future;
      return {'url': 'https://nowssb.com/w/app?r=SAAAU4938', 'code': 'SAAAU4938', 'links': <Map<String, dynamic>>[{'opens': 3, 'signups': 1, 'buyers': 0}]};
    }
    return <String, dynamic>{};
  };
  final m = EconomyMirror.instance;
  m.live = true;
  m.uid = 'new-user';
  m.coins = 656;
  m.code = 'SAAAU4938';
  m.summary = {'earn': {'ranks': _summary()['ranks']}, 'today': {'freeCoins': 7, 'ceiling': 250, 'actions': []}};
}

Future<void> _mount(WidgetTester t, Widget home, {double w = 390, double h = 844, double scale = 1}) async {
  t.view.physicalSize = Size(w, h);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(milliseconds: 600));
  await t.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(fontFamily: 'DM Sans', brightness: Brightness.dark),
    builder: (c, child) => MediaQuery(
      data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale), padding: const EdgeInsets.only(top: 32, bottom: 16), disableAnimations: true),
      child: RepaintBoundary(key: _key, child: child!),
    ),
    home: home,
  ));
  await _settle(t);
}

Future<void> _settle(WidgetTester t, [int n = 16]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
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


const _ids = ['start', 'invite', 'sales', 'payouts', 'targets', 'overview', 'team', 'rules'];
const _titles = {'start': 'How Earn works', 'invite': 'Invite friends', 'sales': 'Your sales', 'payouts': 'Get paid', 'targets': 'Bonuses', 'overview': 'Your level', 'team': 'Your team', 'rules': 'Rules'};

List<String> _cut(WidgetTester t) {
  final out = <String>[];
  void visit(RenderObject r) {
    if (r is RenderParagraph && r.didExceedMaxLines) out.add(r.text.toPlainText());
    if (r is RenderIndexedStack) {
      var i = 0;
      r.visitChildren((c) {
        if (i++ == r.index) visit(c);
      });
      return;
    }
    r.visitChildren(visit);
  }
  visit(t.binding.rootElement!.renderObject!);
  return out;
}

String _allText(WidgetTester t) => t.widgetList<Text>(find.byType(Text)).map((x) => x.data ?? x.textSpan?.toPlainText() ?? '').join('\n');

Future<void> _done(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 5));
}

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await _settle(t, 4);
  await t.tap(f);
  await _settle(t);
}

void main() {
  SharedPreferences.setMockInitialValues({'nwsb_terms_hub': '1'});
  final shared = <String>[];
  setUpAll(() async {
    await setUpHomeRender();
    await loadRoboto();
    await setUpOfflineGoogleFonts();
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
  });
  setUp(() async {
    SharedPreferences.setMockInitialValues({'nwsb_terms_hub': '1'});
    VideoPool.instance.debugDropAll();
    await ReferralCapture.instance.debugReset();
    await PendingCoins.instance.debugReset();
    PendingCoins.debugIgnoreGates = true;
    PendingCoins.debugAutoShow = () => false;
    ReferralCapture.debugLinks = const Stream<Uri>.empty();
    ReferralCapture.debugInstallReferrer = () async => null;
    _hold = null;
    _summaryOverride = null;
    _calls.clear();
    shared.clear();
    debugShareHook = shared.add;
    EarnIntro.debugShow = false;
    debugEarnName = 'Ribon';
    _fake();
  });
  tearDown(() {
    EconomyApi.debugHandler = null;
    debugShareHook = null;
    EarnIntro.debugShow = null;
    ReferralCapture.debugLinks = null;
    ReferralCapture.debugInstallReferrer = null;
    PendingCoins.debugAutoShow = null;
    PendingCoins.debugIgnoreGates = false;
    VideoPool.instance.debugDropAll();
  });

  testWidgets('main screen: white, no video, only sales + commission, target + promotion, your link', (t) async {
    await _mount(t, const CircleScreen(), h: 2200);
    final page = t.widget<Scaffold>(find.byKey(const ValueKey('earn-white-page')));
    expect(page.backgroundColor, Colors.white);
    expect(find.byType(EarnImageCard), findsNothing);
    for (final k in ['earn-sales-card', 'earn-target-card', 'earn-link-card', 'earn-withdraw', 'earn-payout-details-row', 'earn-copy-link', 'earn-share-link']) {
      expect(find.byKey(ValueKey(k)), findsOneWidget, reason: k);
    }
    final text = _allText(t);
    for (final gone in ['Your team', 'Bonuses', 'Explore Earn', 'How Earn works', 'Rules', 'Invite friends', 'Get paid']) {
      expect(text.contains(gone), isFalse, reason: gone);
    }
    expect(find.text('Target and promotion'), findsOneWidget);
    expect(find.text('Word sales and commission'), findsOneWidget);
    expect(find.text('Your link'), findsOneWidget);
    expect(find.text('SAAAU4938', findRichText: true), findsNothing);
    expect(find.text('Code SAAAU4938'), findsOneWidget);
    await _done(t);
  });

  testWidgets('old section links open the same single Earn page', (t) async {
    for (final id in _ids) {
      await _mount(t, EarnTabsPage(initialTab: id), h: 2200);
      expect(find.byKey(const ValueKey('earn-sales-card')), findsOneWidget, reason: id);
      expect(find.byKey(const ValueKey('earn-link-card')), findsOneWidget, reason: id);
    }
    await _mount(t, const CircleScreen(initialTab: 'invite'), h: 2200);
    expect(find.byKey(const ValueKey('earn-target-card')), findsOneWidget);
    await _done(t);
  });

  testWidgets('target shows level and words to go; Share link shares the real link and code; Withdraw opens the sheet', (t) async {
    await _mount(t, const CircleScreen(), h: 2000);
    expect(find.text('Assistant Officer'), findsWidgets);
    expect(t.widget<Text>(find.byKey(const ValueKey('earn-target-line'))).data, '0 of 100 words sold · 100 more to become Officer');
    await _tap(t, find.byKey(const ValueKey('earn-share-link')));
    expect(shared, hasLength(1));
    expect(shared.single, contains('https://nowssb.com/w/app?r=SAAAU4938'));
    expect(shared.single, contains('SAAAU4938'));
    await _tap(t, find.byKey(const ValueKey('earn-copy-link')));
    await _tap(t, find.byKey(const ValueKey('earn-withdraw')));
    expect(find.byKey(const ValueKey('earn-payout-sheet')), findsOneWidget);
    expect(_allText(t), contains('You can withdraw when you reach'));
    // Closes on an outside tap.
    await t.tapAt(const Offset(195, 30));
    await _settle(t);
    expect(find.byKey(const ValueKey('earn-payout-sheet')), findsNothing);
    await _done(t);
  });

  testWidgets('payout sheet: enough cash but no details asks for details; with details it withdraws', (t) async {
    final s = _summary();
    s['balances'] = {'pendingINR': 0, 'availableINR': 2000, 'lifetimeINR': 2000, 'minPayoutINR': 1250};
    _summaryOverride = s;
    await _mount(t, const EarnTabsPage(initialTab: 'payouts'), h: 1600);
    await _tap(t, find.byKey(const ValueKey('earn-withdraw')));
    expect(find.byKey(const ValueKey('earn-payout-details')), findsOneWidget);
    await t.tapAt(const Offset(195, 30));
    await _settle(t);
    final s2 = Map<String, dynamic>.of(s)..['payoutAccount'] = {'ready': true, 'method': 'wise'};
    _summaryOverride = s2;
    ServerViewCache.debugClear();
    await _mount(t, const EarnTabsPage(initialTab: 'payouts'), h: 1600);
    await _tap(t, find.byKey(const ValueKey('earn-withdraw')));
    expect(find.byKey(const ValueKey('earn-payout-request')), findsOneWidget);
    await _tap(t, find.byKey(const ValueKey('earn-payout-request')));
    expect(_calls, contains('requestPayout'));
    await _done(t);
  });

  testWidgets('never blank: while the link loads the link card still shows', (t) async {
    _hold = Completer();
    ServerViewCache.debugClear();
    await _mount(t, const EarnTabsPage(initialTab: 'invite'), h: 1600);
    expect(find.byKey(const ValueKey('earn-link-card')), findsOneWidget);
    expect(find.byKey(const ValueKey('earn-share-link')), findsOneWidget);
    expect(find.byType(EarnLoading), findsNothing);
    _hold!.complete({'url': 'https://nowssb.com/w/app?r=SAAAU4938', 'code': 'SAAAU4938', 'links': <Map<String, dynamic>>[]});
    await _settle(t);
    expect(find.text('Code SAAAU4938'), findsOneWidget);
    await _done(t);
  });

  for (final w in const [360.0, 390.0]) {
    for (final s in const [1.0, 1.3]) {
      testWidgets('no overflow or cut-off text at ${w.toInt()}@$s', (t) async {
        await _mount(t, const CircleScreen(), w: w, h: 2600, scale: s);
        expect(t.takeException(), isNull, reason: 'main');
        expect(_cut(t), isEmpty, reason: 'main');
        for (final id in _ids) {
          await _mount(t, EarnTabsPage(initialTab: id), w: w, h: 3200, scale: s);
          expect(t.takeException(), isNull, reason: id);
          expect(_cut(t), isEmpty, reason: id);
        }
        await _mount(t, const CircleScreen(), w: w, h: 1000, scale: s);
        await _tap(t, find.byKey(const ValueKey('earn-withdraw')));
        expect(t.takeException(), isNull, reason: 'payout sheet');
        expect(_cut(t), isEmpty, reason: 'payout sheet');
        // Back closes the sheet.
        await t.binding.handlePopRoute();
        await _settle(t);
        expect(find.byKey(const ValueKey('earn-payout-sheet')), findsNothing);
        await t.drag(find.byType(ListView).first, const Offset(0, 1500));
        await _settle(t);
        expect(_cut(t), isEmpty, reason: 'intro');
        await _done(t);
      });
    }
  }

  testWidgets('shots', (t) async {
    if (_out.isEmpty) return;
    debugDisableShadows = false;
    await _mount(t, const CircleScreen(), h: 1700);
    await _shot(t, '01_earn_main');
    await _mount(t, const CircleScreen());
    await _shot(t, '02_earn_main_top');
    await _tap(t, find.byKey(const ValueKey('earn-withdraw')));
    await _shot(t, '03_payout_sheet');
    await _mount(t, const CircleScreen(), w: 360, h: 2000, scale: 1.3);
    await _shot(t, '04_earn_main_360_x1.3');
    await _done(t);
  });

}
