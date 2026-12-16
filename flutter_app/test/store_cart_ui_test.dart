import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:nowssb/data/cart_bag.dart';
import 'package:nowssb/screens/store/store_cards.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'Word cards and product detail use cart SVG for add and bag SVG for buy',
    () {
      final cards =
          File('lib/screens/store/store_cards.dart').readAsStringSync();
      expect(cards, contains("label: 'Add to Cart'"));
      expect(cards, contains('NwsbMarks.cart'));
      expect(cards, contains('NwsbMarks.bag'));
      expect(cards, contains('storeAddToCart'));
      expect(cards, contains('storeBuyNow'));
      expect(cards, isNot(contains('Icons.shopping_cart_outlined')));
      expect(cards, isNot(contains('Icons.graphic_eq')));
      expect(cards, contains('height: 132'));
      expect(cards, contains('_CenteredPrice'));
      expect(cards, contains('static const double cardHeight = 228'));
      expect(cards, contains('kWordPriceInr'));
      expect(cards, contains('kWordSaleInr'));
      expect(cards, contains('RmBannerRail'));
      expect(cards, contains('RmRowHeader'));
      expect(cards, isNot(contains('.clamp(1, 999999)')));
      expect(cards, contains('TextDecoration.lineThrough'));
      expect(cards, contains('shape: BoxShape.circle'));
      expect(cards, contains('NwsbMarks.wishlist'));
      expect(cards, contains('StoreViewMoreTap'));
      expect(cards, contains('fontSize: 24'));

      // The four store pages are poster pages now: thin wrappers (store
      // terms host, no intro gate) around posterXPage, which wires every
      // add / buy / bag / subscribe door to the real routes.
      final wrappers = {
        'lib/screens/store/word_atelier.dart': 'posterAtelierPage(',
        'lib/screens/store/meaning_store.dart': 'posterMeaningPage(',
        'lib/screens/store/ebooks_store.dart': 'posterEbooksPage(',
      };
      // Restored to the 18 Oct pages (PageShell), not the poster wrappers.
      wrappers.forEach((path, page) {
        final src = File(path).readAsStringSync();
        expect(src, isNot(contains('IntroGate')), reason: path);
        expect(src, contains('PageShell('), reason: path);
        expect(src, isNot(contains(page)), reason: path);
      });

      final pages =
          File('lib/screens/poster/poster_pages.dart').readAsStringSync();
      // Cart (add) and bag (buy) go through the shared store actions.
      expect(pages, contains('posterAddToCart(x, wordBagItem('));
      expect(pages, contains('await storeAddToCart(x, item);'));
      for (final item in ['wordBagItem(', 'meaningBagItem(', 'ebookBagItem(']) {
        expect(pages, contains('storeBuyNow(x, $item'), reason: item);
      }
      expect(pages, contains('showBagSheet(x, BagKind.cart)'));
      expect('onOpenBag: () => posterBag(x)'.allMatches(pages).length,
          greaterThanOrEqualTo(4),
          reason: 'every poster page opens the bag');
      // Prices are live (StorePrices / Play), never a hard-coded constant.
      expect(pages, contains('StorePrices.instance.priceFor('));
      expect(pages, isNot(contains('kMsSignaturePrice')));
      final atelier =
          File('lib/screens/poster/poster_atelier.dart').readAsStringSync();
      expect(atelier, contains('StorePrices.instance.regularIfOnSale('),
          reason: 'struck "was" price only for a real sale');
      // Subscribe entry: every Own / buy pill lands on the checkout
      // (storeBuyNow → CheckoutPage), which offers the plans.
      final actions =
          File('lib/screens/store/store_actions.dart').readAsStringSync();
      expect(actions, contains('CheckoutPage(items: [item])'));
      final checkout =
          File('lib/screens/store/cart_pages.dart').readAsStringSync();
      expect(checkout, contains("'See plans that include these'"));
      expect(checkout, contains('const SubscriptionScreen()'));

      final storeHome = File('lib/screens/store.dart').readAsStringSync();
      expect(storeHome, contains('16 / 6.4'));
      expect(storeHome, contains('ClipPriority.feature'));
      expect(storeHome, contains('HeavyGlassPanel'));
      // The quick mosaic moved into the shared sections (Word Atelier).
      final sections =
          File('lib/screens/store/store_home_sections.dart').readAsStringSync();
      expect(sections, contains('class StoreQuickMosaic'));
      expect(sections, isNot(contains('assets/video/store-orb-box.mp4')), reason: 'no orb video outside the Player and Sound Library');
      expect(sections, contains('width: 180'));

      final catalog = File('lib/data/store_catalog.dart').readAsStringSync();
      expect(catalog, contains("return 'assets/video/hero-word-store.mp4'"));
      expect(catalog, isNot(contains("=> '\$kNowssbVideoOrigin\$fileName'")));

      final detail =
          File('lib/screens/store/product_detail.dart').readAsStringSync();
      expect(detail, contains("label: 'Add to Cart'"));
      expect(detail, contains('NwsbMarks.cart'));
      expect(detail, contains("'Buy on Google Play'"));
      expect(detail, contains('NwsbMarks.bag'));
      expect(detail, contains('NwsbMarks.wishlist'));
      expect(detail, isNot(contains('Icons.shopping_cart_outlined')));
      expect(detail, isNot(contains('Icons.flash_on_outlined')));

      final flight =
          File('lib/widgets/cart_add_animation.dart').readAsStringSync();
      expect(flight, contains('NwsbMarks.cart'));
      expect(flight, isNot(contains('Icons.shopping_cart_outlined')));
    },
  );

  testWidgets('tapping Add to Cart on a word card increments the bag once', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await CartBag.instance.load();
    for (final e in List<BagItem>.from(CartBag.instance.cart)) {
      await CartBag.instance.removeCart(e.id);
    }

    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: const Scaffold(
          body: Center(
            child: RmWordCard(
              name: 'Fire',
              root: 'Proto-Indo-European',
              imgUrl: 'assets/store/nowssb-bag-headphones.webp',
              price: 25,
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.bySemanticsLabel('Add to Cart'), findsOneWidget);
    expect(find.bySemanticsLabel('Buy Now'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Add to Cart'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));

    expect(CartBag.instance.cartCount, 1);
    expect(CartBag.instance.cart.first.title, 'Fire');
  });
}
