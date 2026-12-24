import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:nowssb/data/cart_bag.dart';
import 'package:nowssb/data/content.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/screens/sotto/sotto_store.dart';
import 'package:nowssb/screens/store/cart_pages.dart';
import 'package:nowssb/screens/store/product_detail.dart';
import 'package:nowssb/screens/ultra/ultra_tabs.dart';
import 'package:nowssb/widgets/liquid_glass_store_word_box.dart';

import 'support/fonts_settle.dart';
import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';
import 'support/test_fonts.dart';

const _shotDir = String.fromEnvironment('STORE_SHOTS');
final _capKey = GlobalKey();

Future<void> _pumpPage(
  WidgetTester t,
  Widget page, {
  double width = 390,
  double height = 844,
  double scale = 1.0,
}) async {
  t.view.physicalSize = Size(width, height);
  t.view.devicePixelRatio = 1.0;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: 'Roboto'),
      builder: (ctx, child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: RepaintBoundary(key: _capKey, child: page),
    ),
  );
  await t.pump(const Duration(milliseconds: 250));
  await t.pump(const Duration(milliseconds: 250));
}

Future<void> _capture(WidgetTester t, String fileName) async {
  if (_shotDir.isEmpty) return;
  for (var k = 0; k < 4; k++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 900)));
    await t.pump();
  }
  await letFontsLand(t);
  await precacheAll(t);
  for (var i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 120));
  }
  final ro = _capKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await ro.toImage(pixelRatio: 2.0);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_shotDir/$fileName')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await setUpHomeRender();
    await loadRoboto();
    await setUpOfflineGoogleFonts();
    final ab = FontLoader('ArchivoBlack');
    final abFile = File('assets/fonts/ArchivoBlack-Regular.ttf');
    if (abFile.existsSync()) {
      ab.addFont(Future.value(ByteData.sublistView(abFile.readAsBytesSync())));
      await ab.load();
    }
    final dm = FontLoader('DMSans');
    final dmFile = File('test/fonts/DMSans.ttf');
    if (dmFile.existsSync()) {
      dm.addFont(Future.value(ByteData.sublistView(dmFile.readAsBytesSync())));
      await dm.load();
    }
    SharedPreferences.setMockInitialValues({
      'nwsb_terms_word': '1',
      'nwsb_terms_meaning': '1',
      'nwsb_terms_hub': '1',
    });
    await ContentStore.instance.start();
    await Settings.instance.load();
    await Settings.instance.setHomeLook(1);
  });

  testWidgets('LiquidGlassStoreWordBox is a rounded box with its own photo, glass above it and 3 photo folder cards', (t) async {
    var tapped = false;
    await _pumpPage(
      t,
      Scaffold(
        backgroundColor: const Color(0xFFFBFBFC),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: SizedBox(
              height: 212,
              child: Row(
                children: [
                  Expanded(
                    child: LiquidGlassStoreWordBox(
                      word: 'America',
                      deva: 'ळमेरिका',
                      subtitle: '3 stages · ₹99',
                      variantIndex: 0,
                      onTap: () => tapped = true,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: LiquidGlassStoreWordBox(
                      word: 'Ohayo',
                      deva: 'ओहायो',
                      subtitle: '3 stages · ₹99',
                      variantIndex: 1,
                      onTap: () {},
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    expect(t.takeException(), isNull);
    expect(find.text('America'), findsOneWidget);
    expect(find.text('Ohayo'), findsOneWidget);
    // The rejected inner collage art is gone: no 01/03 labels, no stacked poster.
    expect(find.text('01'), findsNothing);
    expect(find.text('03'), findsNothing);
    // Each box: 1 full-bleed background photo + 3 fanned photo cards.
    expect(find.byType(Image), findsNWidgets(8));
    expect(find.byType(BackdropFilter), findsWidgets);
    expect(find.byIcon(Icons.north_east_rounded), findsNWidgets(2));
    // Clean rounded rectangular box, not an oval.
    final clips = t.widgetList<ClipRRect>(find.descendant(
        of: find.byType(LiquidGlassStoreWordBox), matching: find.byType(ClipRRect)));
    expect(
      clips.any((c) => c.borderRadius == BorderRadius.circular(24)),
      isTrue,
    );
    // Neighbouring boxes use different background photographs.
    // The real Store image is the centre card of each folder.
    expect(find.byKey(const ValueKey('store-box-store-image')), findsNWidgets(2));
    // Grid positions give every neighbour a different mood, across 2/3/4 columns.
    expect(kStoreBoxBackgrounds.length, 12);
    for (var cols = 2; cols <= 4; cols++) {
      for (var i = 0; i < 40; i++) {
        final here = storeBoxBackgroundIndex('w$i', i);
        expect(here == storeBoxBackgroundIndex('w', i + 1), isFalse);
        expect(here == storeBoxBackgroundIndex('w', i + cols), isFalse);
      }
    }

    await _capture(t, 'built-store-boxes-pair.png');

    await t.tap(find.byKey(const ValueKey('liquid-store-word-box-america')));
    await t.pump();
    expect(tapped, isTrue);
  });

  testWidgets('UltraStore grid sits on the Store page background (no dark stage)', (t) async {
    await _pumpPage(t, const UltraStore(), width: 390, height: 844);
    expect(t.takeException(), isNull);
    final scaffold = t.widget<Scaffold>(find.byKey(const ValueKey('ultra-store')));
    expect(scaffold.backgroundColor, isNot(const Color(0xFF090D16)));
  });

  testWidgets('UltraStore renders liquid glass word boxes and opens word detail on tap', (t) async {
    await _pumpPage(t, const UltraStore(), width: 390, height: 844);
    expect(t.takeException(), isNull);
    expect(find.byType(LiquidGlassStoreWordBox), findsWidgets);

    // Scroll so the Featured boxes and the 2-column All words grid are showcased.
    await t.drag(find.byType(ListView).first, const Offset(0, -170));
    await t.pump(const Duration(milliseconds: 300));
    expect(t.takeException(), isNull);
    await _capture(t, 'built-store-boxes.png');

    // Tap first visible LiquidGlassStoreWordBox to verify navigation to detail
    await t.tap(find.byType(LiquidGlassStoreWordBox).hitTestable().first);
    await t.pumpAndSettle(const Duration(milliseconds: 300));
    expect(find.byType(StoreProductPage), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('Top-right heart toggles the real wishlist without opening the word', (t) async {
    await _pumpPage(t, const UltraStore(), width: 390, height: 844);
    await t.drag(find.byType(ListView).first, const Offset(0, -170));
    await t.pump(const Duration(milliseconds: 300));
    final heart = find.byWidgetPredicate((w) =>
        w.key is ValueKey<String> &&
        (w.key! as ValueKey<String>).value.startsWith('store-box-wish-')).hitTestable();
    expect(heart, findsWidgets);
    final key = (t.widget(heart.first).key! as ValueKey<String>).value;
    final id = 'word:${key.substring('store-box-wish-'.length)}';
    final before = CartBag.instance.inWish(id);
    await t.tap(heart.first);
    await t.pump(const Duration(milliseconds: 300));
    expect(CartBag.instance.inWish(id), !before);
    expect(find.byType(StoreProductPage), findsNothing);
    await t.tap(heart.first);
    await t.pump(const Duration(milliseconds: 300));
    expect(CartBag.instance.inWish(id), before);
    expect(t.takeException(), isNull);
  });

  testWidgets('Folder Buy now adds the word to the cart and opens checkout', (t) async {
    await _pumpPage(t, const UltraStore(), width: 390, height: 844);
    await t.drag(find.byType(ListView).first, const Offset(0, -170));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Buy now').hitTestable(), findsWidgets);
    final pill = find.byWidgetPredicate((w) =>
        w.key is ValueKey<String> &&
        (w.key! as ValueKey<String>).value.startsWith('store-box-action-')).hitTestable();
    final key = (t.widget(pill.first).key! as ValueKey<String>).value;
    final id = 'word:${key.substring('store-box-action-'.length)}';
    expect(CartBag.instance.inCart(id), isFalse);
    await t.tap(pill.first);
    await t.pumpAndSettle(const Duration(milliseconds: 300));
    expect(CartBag.instance.inCart(id), isTrue);
    expect(find.byType(CheckoutPage), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('SottoStore renders liquid glass word boxes cleanly', (t) async {
    await _pumpPage(t, const Scaffold(body: SottoStore()), width: 390, height: 844);
    expect(t.takeException(), isNull);
    expect(find.byType(LiquidGlassStoreWordBox), findsWidgets);
  });

  for (final vp in [
    (360.0, 780.0, 1.0),
    (360.0, 780.0, 1.3),
    (390.0, 844.0, 1.0),
    (1024.0, 768.0, 1.0),
  ]) {
    testWidgets('UltraStore zero overflow at ${vp.$1.toInt()}x${vp.$2.toInt()} @ ${vp.$3}x', (t) async {
      await _pumpPage(t, const UltraStore(), width: vp.$1, height: vp.$2, scale: vp.$3);
      expect(t.takeException(), isNull);
      await t.drag(find.byType(ListView).first, const Offset(0, -300));
      await t.pump(const Duration(milliseconds: 200));
      expect(t.takeException(), isNull);
    });
  }
}
