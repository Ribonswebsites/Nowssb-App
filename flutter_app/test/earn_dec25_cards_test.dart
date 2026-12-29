// Earn tab: current top (tabs, filter, Lifetime card) and the 25 Dec 2026
// orb cards from 9a871aba for Word Sales, Target & Rank, Referral Link,
// and Payout Account.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/features/account/earn_register_page.dart';
import 'package:nowssb/features/earn/earn_performance.dart';
import 'package:nowssb/features/earn/earn_v2_page.dart';
import 'package:nowssb/features/economy/economy_api.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';
import 'support/test_fonts.dart';

const _out = String.fromEnvironment('EARN_SHOTS');
final _key = GlobalKey();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await setUpHomeRender();
    await setUpOfflineGoogleFonts();
    await loadTestFont('Outfit', [
      'assets/google_fonts/Outfit-Light.ttf',
      'assets/google_fonts/Outfit-Regular.ttf',
      'assets/google_fonts/Outfit-Medium.ttf',
    ]);
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({'nwsb_top_picks_skin': false});
    await Settings.instance.load();
    await Settings.instance.setTopPicksSkin(false);
    final w = EconomyMirror.instance;
    w.wordsSold = 0;
    w.nextSellerTarget = 100;
    w.unitsSold = 0;
    w.sellerTier = 'Starter';
    w.code = '';
    w.cash = 0;
    w.lifetimeCents = 0;
    w.holds = 0;
    w.payoutRail = '';
    w.teamCount = 0;
    EarnDailyBuilder.debugCash = const [];
    EarnRegisterGate.enabled = false;
  });

  tearDown(() {
    EarnDailyBuilder.debugCash = null;
    EarnRegisterGate.enabled = true;
  });

  testWidgets('Earn tab keeps the current top and restores the 25 Dec orb cards',
      (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);

    await t.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      home: RepaintBoundary(key: _key, child: const NowssbEarnV2Page()),
    ));
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }

    expect(t.takeException(), isNull);
    expect(find.byKey(const ValueKey('earn-v2-tab-earn')), findsOneWidget);
    expect(find.text('All Earnings'), findsOneWidget);
    expect(find.byKey(const ValueKey('earn-lifetime-orb')), findsOneWidget);
    expect(find.text('Lifetime'), findsOneWidget);
    final filterBottom =
        t.getBottomLeft(find.byKey(const ValueKey('earn-v2-filter-pill'))).dy;
    final lifetimeTop =
        t.getTopLeft(find.byKey(const ValueKey('earn-lifetime-orb'))).dy;
    expect(lifetimeTop, greaterThan(filterBottom + 8),
        reason: 'Lifetime card must sit clear of the filter bar');
    expect(find.byKey(const ValueKey('earn-dec25-canvas')), findsOneWidget);

    await t.scrollUntilVisible(
      find.byKey(const ValueKey('earn-card-payout')),
      240,
      scrollable: find.byType(Scrollable).first,
    );
    await t.pump(const Duration(milliseconds: 200));

    expect(find.text('Word Sales\nRates'), findsOneWidget);
    expect(find.text('Target &\nRank'), findsOneWidget);
    expect(find.text('Referral\nLink'), findsOneWidget);
    expect(find.text('Payout\nAccount'), findsOneWidget);
    expect(find.text('0 sold'), findsOneWidget);
    expect(find.text('0/100'), findsOneWidget);
    expect(find.text('Share'), findsWidgets);
    expect(find.text('Setup'), findsOneWidget);

    // The restored cards use the 25 Dec orbs, not the folder stack.
    expect(
      find.image(const AssetImage('assets/player_entry/orb_calm.png')),
      findsWidgets,
    );
    expect(
      find.image(const AssetImage('assets/player_entry/orb_clarity.png')),
      findsOneWidget,
    );
    expect(
      find.image(const AssetImage('assets/player_entry/orb_evening.png')),
      findsOneWidget,
    );
    expect(
      find.image(const AssetImage('assets/images/earn_orb_amber.jpg')),
      findsOneWidget,
    );

    await t.ensureVisible(find.byKey(const ValueKey('earn-card-sales')));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('earn-card-sales')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(t.takeException(), isNull);
    expect(find.textContaining('Word Sales'), findsWidgets);

    if (_out.isNotEmpty) {
      // Re-open for the screenshot after the tap check.
    }
  });

  testWidgets('Earn cards screenshot', (t) async {
    if (_out.isEmpty) return;
    t.view.physicalSize = const Size(390, 1100);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: 'Outfit'),
      home: RepaintBoundary(key: _key, child: const NowssbEarnV2Page()),
    ));
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    await t.runAsync(() async {
      final ctx = _key.currentContext!;
      for (final a in [
        'assets/player_entry/orb_calm.png',
        'assets/player_entry/orb_clarity.png',
        'assets/player_entry/orb_evening.png',
        'assets/images/earn_orb_amber.jpg',
      ]) {
        await precacheImage(AssetImage(a), ctx);
      }
    });
    await t.pump(const Duration(milliseconds: 200));
    final ro = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    await t.runAsync(() async {
      final img = await ro.toImage(pixelRatio: 2);
      final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
      Directory(_out).createSync(recursive: true);
      File('$_out/earn_restored.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  });
}
