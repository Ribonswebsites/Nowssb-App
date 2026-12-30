// NowssB Earn restyled dot-to-dot from Instagram Da8Eg6WDEM0 (Ribon,
// Dec 28): dark dot-grid canvas with the ember glow, smoked / ember glass
// tiles, the node Lifetime card and the prompt-style progress card. The
// Register card stays BELOW the Earn content and only while not signed up.
// Shots: --dart-define=DA8E_SHOTS=<dir>.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/features/account/earn_register_page.dart';
import 'package:nowssb/features/account/profile_details.dart';
import 'package:nowssb/features/earn/earn_performance.dart';
import 'package:nowssb/features/earn/earn_v2_page.dart';
import 'package:nowssb/features/economy/economy_api.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fonts_settle.dart';
import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';
import 'support/test_fonts.dart';

const _out = String.fromEnvironment('DA8E_SHOTS');
final _key = GlobalKey();

Future<void> _mount(WidgetTester t, {double w = 390, double h = 844, double scale = 1}) async {
  t.view.physicalSize = Size(w, h);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(const SizedBox());
  await t.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(fontFamily: 'DM Sans'),
    builder: (c, child) => MediaQuery(
      data: MediaQuery.of(c).copyWith(
        textScaler: TextScaler.linear(scale),
        padding: const EdgeInsets.only(top: 32, bottom: 16),
        disableAnimations: true,
      ),
      child: RepaintBoundary(key: _key, child: child!),
    ),
    home: const NowssbEarnV2Page(),
  ));
  for (var i = 0; i < 8; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _shot(WidgetTester t, String name) async {
  if (_out.isEmpty) return;
  try {
    await precacheAll(t);
  } catch (_) {}
  await t.pump(const Duration(milliseconds: 100));
  final ro = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await ro.toImage(pixelRatio: 2);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await setUpHomeRender();
    await loadRoboto();
    await setUpOfflineGoogleFonts();
    await loadTestFont('Outfit', [
      'assets/google_fonts/Outfit-Light.ttf',
      'assets/google_fonts/Outfit-Regular.ttf',
      'assets/google_fonts/Outfit-Medium.ttf',
    ]);
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    final w = EconomyMirror.instance;
    w.wordsSold = 70;
    w.nextSellerTarget = 100;
    w.unitsSold = 70;
    w.sellerTier = 'Silver';
    w.code = 'RIBON25';
    w.cash = 0;
    w.lifetimeCents = 14000;
    w.holds = 0;
    w.payoutRail = 'upi';
    w.teamCount = 4;
    EarnDailyBuilder.debugCash = const [];
    EarnRegisterGate.enabled = false;
  });

  tearDown(() {
    EarnDailyBuilder.debugCash = null;
    EarnRegisterGate.enabled = true;
    EarnRegisterState.instance
      ..loaded = false
      ..needs = null
      ..openedBefore = false;
  });

  testWidgets('signed-in Earn page at 390x844 shows the Da8Eg6WDEM0 surfaces with live data', (t) async {
    await _mount(t);
    expect(t.takeException(), isNull);
    expect(find.byKey(const ValueKey('earn-v2-tab-earn')), findsOneWidget);
    expect(find.byKey(const ValueKey('earn-lifetime-orb')), findsOneWidget);
    expect(find.text('Your team · 4 people'), findsOneWidget);
    expect(find.text('70 of 100'), findsWidgets);
    expect(find.byKey(const ValueKey('earn-v2-hero-card')), findsNothing, reason: 'no floating progress drawer over the cards');
    expect(find.byKey(const Key('earn-register-card')), findsNothing);
    expect(find.textContaining('NOWSSB'), findsNothing);
    await _shot(t, 'earn_da8e_390');
    // Tiles scroll into view and open nothing broken.
    await t.scrollUntilVisible(find.byKey(const ValueKey('earn-card-payout')), 200, scrollable: find.byType(Scrollable).first);
    await t.pump(const Duration(milliseconds: 200));
    expect(find.text('Payout\nAccount'), findsOneWidget);
    expect(t.takeException(), isNull);
    await _shot(t, 'earn_da8e_390_scrolled');
  });

  testWidgets('360x800 at 1.3x text has zero overflow, all tabs', (t) async {
    await _mount(t, w: 360, h: 800, scale: 1.3);
    expect(t.takeException(), isNull);
    await _shot(t, 'earn_da8e_360_1.3x');
    await t.scrollUntilVisible(find.byKey(const ValueKey('earn-card-payout')), 250, scrollable: find.byType(Scrollable).first);
    await t.pump(const Duration(milliseconds: 200));
    expect(t.takeException(), isNull);
    await _shot(t, 'earn_da8e_360_1.3x_scrolled');
    await t.drag(find.byType(ListView).first, const Offset(0, 3000));
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.byKey(const ValueKey('earn-v2-tab-score')));
    for (var i = 0; i < 4; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(t.takeException(), isNull);
    await _shot(t, 'earn_da8e_360_1.3x_score');
    await t.tap(find.byKey(const ValueKey('earn-v2-tab-records')));
    for (var i = 0; i < 4; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(t.takeException(), isNull);
    await _shot(t, 'earn_da8e_360_1.3x_records');
  });

  testWidgets('unregistered: Register card only at the BOTTOM, below the Earn content', (t) async {
    EarnRegisterGate.enabled = true;
    EarnRegisterState.instance
      ..loaded = true
      ..needs = const EarnRegisterNeeds(uid: 'u1', details: ProfileDetails(name: 'Ribon Patil'), localName: 'Ribon Patil')
      ..openedBefore = true;
    await _mount(t, h: 1900);
    expect(t.takeException(), isNull);
    final card = find.byKey(const Key('earn-register-card'));
    expect(card, findsOneWidget);
    expect(t.getTopLeft(card).dy, greaterThan(t.getBottomLeft(find.byKey(const ValueKey('earn-card-payout'))).dy - 1));
    expect(t.getTopLeft(card).dy, greaterThan(t.getBottomLeft(find.byKey(const ValueKey('earn-v2-tab-earn'))).dy));
    expect(find.text('Register'), findsOneWidget);
    // Real phone height: the card stays below the Earn content, never at the top.
    await _mount(t);
    await t.drag(find.byType(ListView).first, const Offset(0, -3000));
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(card, findsOneWidget);
    expect(t.getTopLeft(card).dy,
        greaterThan(t.getBottomLeft(find.byKey(const ValueKey('earn-lifetime-orb'))).dy));
    expect(t.takeException(), isNull);
    await _shot(t, 'earn_da8e_unregistered_bottom');

    // Signed up for NowssB Earn: the card is gone.
    EarnRegisterState.instance.needs = const EarnRegisterNeeds(
        uid: 'u1', details: ProfileDetails(name: 'Ribon Patil'), localName: 'Ribon Patil', signedUp: true);
    EarnRegisterState.instance.notifyListeners();
    await t.pump(const Duration(milliseconds: 200));
    expect(card, findsNothing);
    await letFontsLand(t);
  });
}
