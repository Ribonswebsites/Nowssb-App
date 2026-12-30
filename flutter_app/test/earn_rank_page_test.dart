import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/features/earn/earn_rank_page.dart';
import 'package:nowssb/features/earn/earn_team_page.dart';
import 'package:nowssb/features/earn/earn_v2_subpages.dart';
import 'package:nowssb/features/economy/economy_api.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fonts_settle.dart';
import 'support/offline_google_fonts.dart';
import 'support/test_fonts.dart';

const _dir = String.fromEnvironment('SHOTS');
final _key = GlobalKey();

Future<void> _cap(WidgetTester t, String name) async {
  if (_dir.isEmpty) return;
  await t.runAsync(() async {
    final ctx = _key.currentContext!;
    for (final a in const [
      'assets/earn_rank/pearl_yellow.jpg',
      'assets/earn_rank/bronze_dark.jpg',
      'assets/earn_rank/silver_dark.jpg',
      'assets/earn_rank/gold_dark.jpg',
      'assets/earn_rank/ice_dark.jpg',
      'assets/earn_rank/platinum_dark.jpg',
    ]) {
      await precacheImage(AssetImage(a), ctx);
    }
  });
  await t.pumpAndSettle(const Duration(milliseconds: 200));
  await t.runAsync(() async {
    final ro = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final img = await ro.toImage(pixelRatio: 2);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_dir/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await setUpOfflineGoogleFonts();
    await loadTestFont('Outfit', [
      'assets/google_fonts/Outfit-Light.ttf',
      'assets/google_fonts/Outfit-Regular.ttf',
      'assets/google_fonts/Outfit-Medium.ttf',
      'assets/google_fonts/Outfit-SemiBold.ttf',
      'assets/google_fonts/Outfit-Bold.ttf',
    ]);
    await loadMaterialIcons();
  });

  setUp(() {
    final w = EconomyMirror.instance;
    w.uid = null;
    w.wordsSold = 70;
    w.nextSellerTarget = 100;
    w.sellerTier = 'Assistant Officer';
    w.summary = const {};
  });

  testWidgets('rank page shows real ladder cards and closes', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);

    await t.pumpWidget(MaterialApp(
      home: Builder(
        builder: (ctx) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => Navigator.of(ctx).push(
                MaterialPageRoute<void>(
                    builder: (_) => const EarnTargetsDetailPage()),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    ));
    await t.tap(find.text('Open'));
    await t.pumpAndSettle();

    expect(find.byKey(const ValueKey('earn-targets-detail')), findsOneWidget);
    expect(find.text('Your'), findsOneWidget);
    expect(find.text('Rank'), findsOneWidget);
    expect(find.text('Assistant Officer'), findsWidgets);
    expect(find.text('Officer'), findsWidgets);
    expect(find.text('15%'), findsWidgets);
    expect(find.textContaining('Silver · 100 words'), findsNothing);

    await t.tap(find.byKey(const ValueKey('earn-sub-close')));
    await t.pumpAndSettle();
    expect(find.text('Open'), findsOneWidget);
    await letFontsLand(t);
  });

  testWidgets('rank page capture', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      home: RepaintBoundary(
        key: _key,
        child: const EarnTargetsDetailPage(),
      ),
    ));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('earn-targets-detail')), findsOneWidget);
    await _cap(t, 'earn_rank_390');
    await letFontsLand(t);
  });

  testWidgets('plus opens the real team page', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const MaterialApp(home: EarnRankPage()));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('earn-rank-team')));
    await t.pumpAndSettle();
    expect(find.byType(EarnTeamPage), findsOneWidget);
    // System-font fallback can schedule one more relayout after the route opens.
    await letFontsLand(t);
  });
}
