import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/cart_bag.dart';
import 'package:nowssb/data/entitlements.dart';
import 'package:nowssb/widgets/top_picks_3d_pages.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fonts_settle.dart';
import 'support/test_fonts.dart';

const _shotsDir = String.fromEnvironment('SHOTS');
final _capKey = GlobalKey();

List<TopPick3dItem> _sampleItems() => const <TopPick3dItem>[
      TopPick3dItem(
        word: 'Aarogya',
        root: 'Sanskrit · Health & Wholeness',
        assetPath: 'assets/top_picks_3d/rosette_olive.png',
        category: 'Sanskrit',
        originLabel: 'Sanskrit · India',
        description:
            'A classical Sanskrit sound of steady vitality and balance. Practiced slowly with soft diaphragmatic breath to settle nervous tension.',
        stageCount: 4,
        resonanceLabel: 'Heart & Breath',
      ),
      TopPick3dItem(
        word: 'Ananda',
        root: 'Sanskrit · Quiet Joy',
        assetPath: 'assets/top_picks_3d/rosette_silver.png',
        category: 'Sanskrit',
        originLabel: 'Sanskrit · India',
        description:
            'Warm open-vowel resonance rooted in stillness and ease, crafted for calm morning focus and clear vocal tone.',
        stageCount: 5,
        resonanceLabel: 'Chest Resonance',
      ),
      TopPick3dItem(
        word: 'Komorebi',
        root: 'Japanese · Filtered Sunlight',
        assetPath: 'assets/top_picks_3d/jade_lotus.png',
        category: 'Japanese',
        originLabel: 'Japanese · Japan',
        description:
            'Soft rhythmic syllables inspired by sunlight moving through forest leaves, guiding a gentle evening wind-down.',
        stageCount: 4,
        resonanceLabel: 'Soft Palate',
      ),
      TopPick3dItem(
        word: 'Prana',
        root: 'Sanskrit · Life Breath',
        assetPath: 'assets/top_picks_3d/moss_olive.png',
        category: 'Calm',
        originLabel: 'Sanskrit · India',
        description:
            'Grounded breath-led cadence for clearing mental fog and restoring unhurried presence across every stage.',
        stageCount: 3,
        resonanceLabel: 'Deep Breath',
      ),
      TopPick3dItem(
        word: 'Soma',
        root: 'Sanskrit · Lunar Calm',
        assetPath: 'assets/top_picks_3d/boxwood.png',
        category: 'Calm',
        originLabel: 'Sanskrit · India',
        description:
            'Cooling nocturnal resonance designed to quiet late-day thoughts and ease the body into restful stillness.',
        stageCount: 4,
        resonanceLabel: 'Throat & Calm',
      ),
    ];

Future<void> _pumpPage(
  WidgetTester t,
  Widget page, {
  double width = 390,
  double height = 844,
  double textScale = 1.0,
}) async {
  t.view.devicePixelRatio = 2.0;
  t.view.physicalSize = Size(width * 2.0, height * 2.0);
  addTearDown(() {
    t.view.resetPhysicalSize();
    t.view.resetDevicePixelRatio();
  });

  await t.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'DM Sans',
      ),
      home: MediaQuery(
        data: MediaQueryData(
          size: Size(width, height),
          devicePixelRatio: 2.0,
          textScaler: TextScaler.linear(textScale),
          padding: const EdgeInsets.only(top: 12),
        ),
        child: RepaintBoundary(key: _capKey, child: page),
      ),
    ),
  );
  await t.pump(const Duration(milliseconds: 350));
}

Future<void> _capture(WidgetTester t, String filename) async {
  if (_shotsDir.isEmpty) return;
  await letFontsLand(t);
  await t.runAsync(() async {
    final ctx = _capKey.currentContext;
    if (ctx != null) {
      for (final p in kTopPicks3dAssets) {
        await precacheImage(AssetImage(p), ctx);
      }
    }
  });
  for (var i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 100));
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await loadDmSans();
    await loadMaterialIcons();
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await CartBag.instance.load();
    Entitlements.instance.debugSet(owned: const {});
  });

  testWidgets('TopPicks3dPage renders, filters tabs, searches & toggles cart', (t) async {
    final items = _sampleItems();
    await _pumpPage(t, TopPicks3dPage(items: items));

    expect(find.byKey(const ValueKey('top-picks-3d-page')), findsOneWidget);
    expect(find.text('Top\npicks'), findsOneWidget);
    expect(find.text('Aarogya'), findsOneWidget);
    expect(find.text('Ananda'), findsOneWidget);

    await _capture(t, 'top_picks_left.png');

    // Switch to Japanese tab
    await t.tap(find.byKey(const ValueKey('top-picks-3d-tab-Japanese')));
    await t.pumpAndSettle();
    expect(find.text('Komorebi'), findsOneWidget);
    expect(find.text('Aarogya'), findsNothing);

    // Switch back to All
    await t.tap(find.byKey(const ValueKey('top-picks-3d-tab-All')));
    await t.pumpAndSettle();

    // Toggle cart on Aarogya via + button
    expect(CartBag.instance.cartCount, 0);
    await t.tap(find.byKey(const ValueKey('top-picks-3d-add-aarogya')));
    await t.pumpAndSettle();
    expect(CartBag.instance.cartCount, 1);

    // Toggle off
    await t.tap(find.byKey(const ValueKey('top-picks-3d-add-aarogya')));
    await t.pumpAndSettle();
    expect(CartBag.instance.cartCount, 0);

    // Open search and filter
    await t.tap(find.byKey(const ValueKey('top-picks-3d-search-btn')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey('top-picks-3d-search-field')), 'komo');
    await t.pumpAndSettle();
    expect(find.text('Komorebi'), findsOneWidget);
    expect(find.text('Ananda'), findsNothing);
  });

  testWidgets('TopPick3dDetailPage notched rail switches items & captures right screen', (t) async {
    final items = _sampleItems();
    // Start at index 2 (or 0 -> tap slot 2 to match reference notch position at 3rd slot!)
    final railOrder = <TopPick3dItem>[
      items[4], // boxwood (slot 0)
      items[3], // moss_olive (slot 1)
      items[0], // rosette_olive Aarogya (slot 2 - selected like reference!)
      items[1], // rosette_silver Ananda (slot 3)
      items[2], // jade_lotus Komorebi
    ];
    await _pumpPage(t, TopPick3dDetailPage(items: railOrder, initialIndex: 2));

    expect(find.byKey(const ValueKey('top-pick-3d-detail-page')), findsOneWidget);
    expect(find.text('Aarogya'), findsOneWidget);
    expect(find.text('Buy now'), findsOneWidget);

    await _capture(t, 'top_picks_right.png');

    // Tap slot 3 (Ananda) in notched rail
    await t.tap(find.byKey(const ValueKey('top-pick-rail-item-3')));
    await t.pumpAndSettle();
    expect(find.text('Ananda'), findsOneWidget);

    // Tap chevron down to cycle
    await t.tap(find.byKey(const ValueKey('top-pick-rail-next')));
    await t.pumpAndSettle();
    expect(find.text('Komorebi'), findsOneWidget);

    // Toggle bag icon in detail view
    await t.tap(find.byKey(const ValueKey('top-pick-detail-bag-toggle')));
    await t.pumpAndSettle();
    expect(CartBag.instance.cartCount, 1);
  });

  testWidgets('Card tap navigates from TopPicks3dPage into TopPick3dDetailPage', (t) async {
    final items = _sampleItems();
    await _pumpPage(t, TopPicks3dPage(items: items));
    await t.tap(find.byKey(const ValueKey('top-picks-3d-card-aarogya')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('top-pick-3d-detail-page')), findsOneWidget);
    expect(find.text('Aarogya'), findsOneWidget);
  });

  testWidgets('TopPicks3dEntryCard renders and launches TopPicks3dPage', (t) async {
    await _pumpPage(
      t,
      const Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(child: TopPicks3dEntryCard()),
      ),
    );
    expect(find.byKey(const ValueKey('top-picks-3d-entry-card')), findsOneWidget);
    expect(find.text('Top Picks'), findsOneWidget);
  });

  for (final spec in const [
    (name: '360x780', w: 360.0, h: 780.0, scale: 1.0),
    (name: '360x780@1.3x', w: 360.0, h: 780.0, scale: 1.3),
    (name: '390x844', w: 390.0, h: 844.0, scale: 1.0),
    (name: '1024x768', w: 1024.0, h: 768.0, scale: 1.0),
  ]) {
    testWidgets('No overflow on TopPicks3dPage at ${spec.name}', (t) async {
      await _pumpPage(
        t,
        TopPicks3dPage(items: _sampleItems()),
        width: spec.w,
        height: spec.h,
        textScale: spec.scale,
      );
      expect(t.takeException(), isNull);
    });

    testWidgets('No overflow on TopPick3dDetailPage at ${spec.name}', (t) async {
      await _pumpPage(
        t,
        TopPick3dDetailPage(items: _sampleItems(), initialIndex: 0),
        width: spec.w,
        height: spec.h,
        textScale: spec.scale,
      );
      expect(t.takeException(), isNull);
    });
  }
}
