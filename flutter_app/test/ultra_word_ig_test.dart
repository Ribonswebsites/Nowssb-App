import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/cart_bag.dart';
import 'package:nowssb/data/content.dart';
import 'package:nowssb/data/entitlements.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/data/store_catalog.dart';
import 'package:nowssb/data/word_photos.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/store/normal_store/normal_store_theme.dart';
import 'package:nowssb/screens/store/product_detail.dart';
import 'package:nowssb/screens/ultra/ultra_detail.dart';
import 'package:nowssb/screens/word_detail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/fonts_settle.dart';
import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';
import 'support/test_fonts.dart';

/// Ultra Simple opened Word page laid out like slide 3 of the DINEOS post.
const _dir = String.fromEnvironment('SHOTS');
final _key = GlobalKey();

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
  await precacheAll(t);
  await t.pump(const Duration(milliseconds: 200));
  final ro = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await ro.toImage(pixelRatio: 2);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_dir/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Future<void> _pump(WidgetTester t, Widget page,
    {double width = 390, double height = 844, double scale = 1.0}) async {
  t.view.physicalSize = Size(width, height);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    builder: (c, child) => MediaQuery(
      data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)),
      child: NormalStoreHost(child: RepaintBoundary(key: _key, child: child!)),
    ),
    home: page,
  ));
  for (var i = 0; i < 8; i++) {
    await t.pump(const Duration(milliseconds: 120));
  }
}

Widget _storePage(RmWordEntry e) => StoreProductPage(
      kind: 'Natural Origin',
      title: e.word,
      root: e.root,
      img: '',
      price: 99,
      about: 'Three stages to listen and practise.',
      highlights: const ['3 stages, voice only or with music'],
    );

/// "What you get" / status card is frosted glass; both boxes inside are pure black.
void _expectGlassCardBlackTiles(WidgetTester t) {
  final card = find.byKey(const ValueKey('ultra-word-card'));
  final glass = find.byKey(const ValueKey('ultra-word-card-glass'));
  expect(glass, findsOneWidget);
  expect(find.descendant(of: card, matching: find.byType(ClipRRect)),
      findsWidgets);
  final bf = t.widget<BackdropFilter>(glass);
  expect(bf.filter, isNotNull);
  // Glass fill is a translucent gradient, never a solid opaque colour.
  final fill = t
      .widgetList<Container>(
          find.descendant(of: glass, matching: find.byType(Container)))
      .first;
  final deco = fill.decoration! as BoxDecoration;
  expect(deco.color, isNull);
  expect(deco.gradient, isA<LinearGradient>());
  for (final c in (deco.gradient! as LinearGradient).colors) {
    expect(c.a, lessThan(0.6));
  }
  final border = deco.border! as Border;
  expect(border.top.width, 1);
  final tiles = find.byKey(const ValueKey('ultra-word-tile'));
  expect(tiles, findsNWidgets(2));
  for (final tile in t.widgetList<Container>(tiles)) {
    final d = tile.decoration! as BoxDecoration;
    expect(d.color, const Color(0xFF000000));
    final line = (d.border! as Border).top.color;
    expect(line.r, 1.0);
    expect(line.a, closeTo(0.12, 0.01));
  }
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
    SharedPreferences.setMockInitialValues({
      'nwsb_terms_word': '1',
      'nwsb_terms_meaning': '1',
    });
    await Settings.instance.load();
    await Settings.instance.setHomeLook(1);
    await CartBag.instance.load();
    Entitlements.instance.debugSet();
  });

  test('word page uses the Store photo, never a text poster', () {
    for (final w in ContentStore.instance.library) {
      final p = ultraWordPhoto(w.word);
      expect(
          p.startsWith('nwsb-poster:') || p.contains('word_posters/'), isFalse,
          reason: w.word);
    }
    // Only the NowssB Store bag-with-headphones image (Ribon, Dec 23).
    for (final w in ContentStore.instance.library) {
      expect(ultraWordPhoto(w.word), 'assets/store/nowssb-store-mark.png');
    }
  });

  testWidgets('owned word page: slide 3 layout and working controls',
      (t) async {
    final w = ContentStore.instance.library
        .firstWhere((w) => wordPhotoFor(w.word) != null);
    Entitlements.instance.debugSet(
        uid: 'u',
        tier: 'resonance',
        until: DateTime.now().add(const Duration(days: 30)));
    await _pump(t, WordDetail(word: w));
    expect(t.takeException(), isNull);
    expect(find.byKey(const ValueKey('ultra-word-detail')), findsOneWidget);
    for (final k in [
      'ultra-word-tag',
      'ultra-word-title',
      'ultra-word-tab-glass',
      'ultra-word-glass',
      'ultra-word-card',
      'ultra-word-arrow',
      'ultra-word-listen',
      'ultra-word-save',
      'ultra-word-practise'
    ]) {
      expect(find.byKey(ValueKey(k)), findsOneWidget, reason: k);
    }
    expect(find.text('Practice status'), findsOneWidget);
    expect(find.text('NowssB'), findsOneWidget);
    expect(find.text('NOWSSB'), findsNothing);
    expect(find.byKey(const ValueKey('ultra-word-back')), findsOneWidget);
    expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);
    expect(find.textContaining('Google Play'), findsNothing);
    expect(find.textContaining('Apple'), findsNothing);
    _expectGlassCardBlackTiles(t);
    await _cap(t, '01_owned_word');

    await t.tap(find.byKey(const ValueKey('ultra-word-save')));
    await t.pump(const Duration(milliseconds: 200));
    expect(
        CartBag.instance.inWish('word:${w.word.trim().toLowerCase()}'), isTrue);

    await t.drag(find.byType(ListView).first, const Offset(0, -700));
    await t.pump(const Duration(milliseconds: 300));
    expect(t.takeException(), isNull);
    await _cap(t, '02_owned_word_scrolled');
  });

  testWidgets('store word page: Buy now, Add to Cart, Save', (t) async {
    final e =
        wordStoreEntries().firstWhere((e) => wordPhotoFor(e.word) != null);
    await _pump(t, _storePage(e));
    expect(t.takeException(), isNull);
    expect(find.byKey(const ValueKey('ultra-product-detail')), findsOneWidget);
    expect(find.text('Buy now'), findsOneWidget);
    expect(find.text('Add to Cart'), findsOneWidget);
    expect(find.text('What you get'), findsOneWidget);
    expect(find.textContaining('Google Play'), findsNothing);
    expect(find.textContaining('Apple'), findsNothing);
    _expectGlassCardBlackTiles(t);
    await _cap(t, '03_store_word');

    await t.tap(find.byKey(const ValueKey('ultra-word-save')));
    await t.pump(const Duration(milliseconds: 200));
    await t.tap(find.byKey(const ValueKey('ultra-word-addcart')));
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 150));
    }
    expect(CartBag.instance.cartCount, greaterThan(0));
    expect(find.text('In Cart'), findsOneWidget);
    expect(t.takeException(), isNull);
    await _cap(t, '04_store_word_in_cart');
  });

  for (final cfg in [(360.0, 1.3), (320.0, 1.3)]) {
    testWidgets('no overflow at ${cfg.$1}px x ${cfg.$2}', (t) async {
      final w = ContentStore.instance.library.first;
      await _pump(t, WordDetail(word: w),
          width: cfg.$1, height: 760, scale: cfg.$2);
      expect(t.takeException(), isNull);
      if (cfg.$1 == 360) await _cap(t, '05_owned_word_360_13');
      final e = wordStoreEntries().first;
      await _pump(t, _storePage(e), width: cfg.$1, height: 760, scale: cfg.$2);
      expect(t.takeException(), isNull);
      if (cfg.$1 == 360) await _cap(t, '06_store_word_360_13');
    });
  }
}
