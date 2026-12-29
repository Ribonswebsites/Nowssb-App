import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/cart_bag.dart';
import 'package:nowssb/data/content.dart';
import 'package:nowssb/data/entitlements.dart';
import 'package:nowssb/data/store_catalog.dart';
import 'package:nowssb/data/store_prices.dart';
import 'package:nowssb/screens/store/cart_pages.dart';
import 'package:nowssb/screens/store/meaning_store.dart';
import 'package:nowssb/screens/store/product_detail.dart';
import 'package:nowssb/screens/store/store_routes.dart';
import 'package:nowssb/screens/store/store_terms_sheet.dart';
import 'package:nowssb/screens/store/store_word_page.dart';
import 'package:nowssb/screens/store/word_atelier.dart';
import 'package:nowssb/screens/word_detail.dart';
import 'package:nowssb/shell/nav_shell.dart';
import 'package:nowssb/widgets/routine_deck.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';
import 'support/test_fonts.dart';

const _shotsDir = String.fromEnvironment('STORE_SHOTS');
final _shotKey = GlobalKey();

Future<void> _capture(WidgetTester t, String name) async {
  if (_shotsDir.isEmpty) return;
  await precacheAll(t);
  await t.pump(const Duration(milliseconds: 120));
  final ro = _shotKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await ro.toImage(pixelRatio: 1);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_shotsDir/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Future<void> _pumpPage(
  WidgetTester t,
  Widget page, {
  double width = 390,
  double height = 844,
  double textScale = 1.0,
}) async {
  t.view.physicalSize = Size(width, height);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      builder: (c, child) => MediaQuery(
        data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(textScale)),
        child: RepaintBoundary(key: _shotKey, child: child!),
      ),
      home: NavScope(go: (_) {}, child: page),
    ),
  );
  for (var i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 80));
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
    SharedPreferences.setMockInitialValues({
      'nwsb_terms_word': '1',
      'nwsb_terms_meaning': '1',
      'nwsb_terms_hub': '1',
      'nwsb_terms_ebooks': '1',
    });
    await ContentStore.instance.start();
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'nwsb_terms_word': '1',
      'nwsb_terms_meaning': '1',
      'nwsb_terms_hub': '1',
      'nwsb_terms_ebooks': '1',
    });
    await CartBag.instance.load();
    Entitlements.instance.debugSet(uid: 'u-test', owned: {});
  });

  testWidgets('Word Atelier uses white word cards, no teacher jargon, no StoreRoomDeck, working wishlist/cart/buy', (t) async {
    await _pumpPage(t, const WordAtelierScreen(), width: 390, height: 844);

    // Cards show the word's own picture first and flip to the white word card.
    expect(find.byType(StoreWordFlipPicture), findsWidgets);
    expect(find.byKey(const ValueKey('card-flip-front')), findsWidgets);

    // No StoreRoomDeck ("The stores" / "Open the atelier")
    expect(find.byType(StoreRoomDeck), findsNothing);
    expect(find.text('The stores'), findsNothing);
    expect(find.text('Open the atelier'), findsNothing);

    // Zero teacher-recording jargon
    expect(find.textContaining('Teacher'), findsNothing);
    expect(find.textContaining('teacher'), findsNothing);
    expect(find.text('Recorded stages'), findsNothing);

    await _capture(t, '01_word_store');

    // Toggle wishlist on first card
    final wishFinder = find.bySemanticsLabel('Save to wishlist').first;
    await t.tap(wishFinder);
    await t.pump(const Duration(milliseconds: 100));
    expect(CartBag.instance.wishCount, 1);

    // Add to cart on first card
    final cartFinder = find.bySemanticsLabel('Add to cart').first;
    await t.tap(cartFinder);
    await t.pump(const Duration(milliseconds: 100));
    expect(CartBag.instance.cartCount, 1);

    // Tap Buy Now -> opens CheckoutPage
    await t.tap(find.text('Buy Now').first);
    await t.pumpAndSettle();
    expect(find.byType(CheckoutPage), findsOneWidget);
    await _capture(t, '04_checkout');

    // Simulate completed purchase -> ownership updates live to "Yours · Open"
    final boughtId = CartBag.instance.cart.first.id;
    Entitlements.instance.markPaid([boughtId]);
    await t.pump(const Duration(milliseconds: 100));
    Navigator.of(t.element(find.byType(CheckoutPage))).pop();
    await t.pumpAndSettle();
    expect(find.text('Yours · Open'), findsWidgets);
  });

  testWidgets('Meaning Store matches Word Store 1-to-1 with white word cards and no StoreRoomDeck', (t) async {
    await _pumpPage(t, const MeaningStoreScreen(), width: 390, height: 844);

    expect(find.byType(StoreRoomDeck), findsNothing);
    expect(find.byType(StoreWordFlipPicture), findsWidgets);

    final expectedWords = wordStoreEntries().map((e) => e.word.toUpperCase()).toSet();
    final renderedCards = t.widgetList<StoreWordFlipPicture>(find.byType(StoreWordFlipPicture));
    for (final card in renderedCards) {
      expect(expectedWords.contains(card.word.trim().toUpperCase()), isTrue,
          reason: 'Meaning Store rendered ${card.word} which is not in Word Store');
    }

    await _capture(t, '02_meaning_store');
  });

  testWidgets('Store Word detail has white word card, no teacher wording, no Practices stack, clean actions, opens Library when owned', (t) async {
    final firstWord = wordStoreEntries().first;
    final id = 'word:${firstWord.word.toLowerCase()}';
    final price = StorePrices.instance.priceFor(id, shown: 99);

    await _pumpPage(
      t,
      StoreProductPage(
        kind: 'Natural Origin',
        title: firstWord.word,
        root: firstWord.root,
        img: '',
        price: price,
        about: 'Three stages to listen and practise.',
        highlights: const [
          '3 stages, voice only or with music',
          'Scored on your phone with what to fix',
          'Permanent access — owned words never expire',
        ],
      ),
      width: 390,
      height: 844,
    );

    expect(find.byType(StoreWordScreen), findsOneWidget);
    expect(find.byType(StoreWordFlipCard), findsOneWidget);
    expect(find.byKey(const ValueKey('word-flip-front')), findsOneWidget);
    expect(find.textContaining('Teacher'), findsNothing);
    expect(find.textContaining('teacher'), findsNothing);
    expect(find.textContaining('PRACTICES ·'), findsNothing);
    expect(find.byKey(const ValueKey('word-wish')), findsOneWidget);
    expect(find.byKey(const ValueKey('word-buy')), findsOneWidget);

    await _capture(t, '03_word_detail');

    // Wishlist toggle works
    await t.tap(find.byKey(const ValueKey('word-wish')));
    await t.pump(const Duration(milliseconds: 100));
    expect(CartBag.instance.inWish(id), isTrue);
    expect(find.byKey(const ValueKey('word-wish')), findsOneWidget);

    // 1st tap -> Card 2 word visual, 2nd tap -> Card 3 white card with bold black word.
    await t.ensureVisible(find.byKey(const ValueKey('word-flip-card')));
    await t.tap(find.byKey(const ValueKey('word-flip-card')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const ValueKey('word-flip-visual')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('word-flip-card')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const ValueKey('word-flip-back')), findsOneWidget);

    // Mark owned -> updates to "Yours · Open in Library" and opens WordDetail
    Entitlements.instance.markPaid([id]);
    await t.pump(const Duration(milliseconds: 100));
    expect(find.text('Yours, open in Library'), findsOneWidget);
    await t.ensureVisible(find.byKey(const ValueKey('word-buy')));
    await t.pump(const Duration(milliseconds: 100));
    await t.tap(find.byKey(const ValueKey('word-buy')));
    await t.pumpAndSettle();
    expect(find.byType(WordDetail), findsOneWidget);
  });

  testWidgets('Store terms disclaimer sheet has no hands-offer image and closes cleanly', (t) async {
    SharedPreferences.setMockInitialValues({});
    await _pumpPage(t, const WordAtelierScreen(), width: 390, height: 844);
    await t.pump(const Duration(milliseconds: 350));

    expect(find.text('1 of 2'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('store-terms-next')));
    await t.pumpAndSettle();
    expect(find.text('I Agree · Continue'), findsOneWidget);
    // No Image widgets inside the terms sheet
    expect(
      find.byWidgetPredicate((w) => w is Image && w.image is AssetImage && (w.image as AssetImage).assetName.contains('hands-offer')),
      findsNothing,
    );

    await t.tap(find.text('I Agree · Continue'));
    await t.pumpAndSettle();
    expect(find.text('I Agree · Continue'), findsNothing);
  });

  testWidgets('No overflow at 360px width and 1.3x text scale', (t) async {
    await _pumpPage(t, const WordAtelierScreen(), width: 360, height: 780, textScale: 1.3);
    expect(t.takeException(), isNull);

    await _pumpPage(t, const MeaningStoreScreen(), width: 360, height: 780, textScale: 1.3);
    expect(t.takeException(), isNull);
  });
}
