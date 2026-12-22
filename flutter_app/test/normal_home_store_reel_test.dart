import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/cart_bag.dart';
import 'package:nowssb/data/content.dart';
import 'package:nowssb/data/entitlements.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/media/nwsb_video.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/store.dart';
import 'package:nowssb/screens/store/cart_pages.dart';
import 'package:nowssb/screens/store/normal_store/normal_store_bag.dart';
import 'package:nowssb/screens/store/normal_store/normal_store_catalog.dart';
import 'package:nowssb/screens/store/normal_store/normal_store_home.dart';
import 'package:nowssb/screens/store/normal_store/normal_store_svg.dart';
import 'package:nowssb/screens/store/normal_store/normal_store_theme.dart';
import 'package:nowssb/screens/store/normal_store/normal_store_word_detail.dart';
import 'package:nowssb/screens/store/product_detail.dart';
import 'package:nowssb/screens/store/store_cards.dart' show StoreNetImage;
import 'package:nowssb/screens/store/store_word_page.dart';
import 'package:nowssb/shell/nav_shell.dart';
import 'package:nowssb/widgets/routine_deck.dart' show StoreWordTextCard;
import 'package:nowssb/widgets/store_word_three_card_stack.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';
import 'support/test_fonts.dart';

const _dir = String.fromEnvironment('SHOTS');
final _key = GlobalKey();

Future<void> _cap(WidgetTester t, String name, {bool precache = true}) async {
  if (_dir.isEmpty) return;
  if (precache) {
    await precacheAll(t);
    await t.pump(const Duration(milliseconds: 160));
  }
  final ro = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await ro.toImage(pixelRatio: 1.5);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_dir/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Future<void> _pumpNormal(
  WidgetTester t,
  Widget page, {
  double width = 390,
  double height = 844,
  double scale = 1.0,
}) async {
  t.view.physicalSize = Size(width, height);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      builder: (c, child) => MediaQuery(
        data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)),
        child: NormalStoreScope(
          active: true,
          child: RepaintBoundary(key: _key, child: child!),
        ),
      ),
      home: NavScope(go: (_) {}, child: page),
    ),
  );
  for (var i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

const _ohayo = StoreProductPage(
  kind: 'Natural Origin',
  title: 'Ohayo',
  root: 'Natural Origin',
  img: '',
  price: 99,
  about:
      'Three stages to listen and practise. Pick a stage in the Player, listen, say it back, and NowssB scores your take.',
  highlights: [
    '3 stages, voice only or with music',
    'Permanent access — owned words never expire',
  ],
);

const _manat = StoreProductPage(
  kind: 'Azerbaijani',
  title: 'Manat',
  root: 'Azerbaijani',
  img: '',
  price: 99,
  about:
      'The official currency of Azerbaijan (AZN), issued by the Central Bank of Azerbaijan in Baku. Three stages to listen and practise.',
  highlights: [
    '3 stages, voice only or with music',
    'Permanent access — owned words never expire',
  ],
);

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
    for (final it in List.of(CartBag.instance.cart)) {
      await CartBag.instance.removeCart(it.id);
    }
    for (final it in List.of(CartBag.instance.wishlist)) {
      await CartBag.instance.removeWishlist(it.id);
    }
    Entitlements.instance.debugSet(uid: 'u-test', owned: {});
  });

  testWidgets('01: Normal Store Home (obsidian hero, Buy & Add to Cart, zero star animations, zero video)', (t) async {
    await _pumpNormal(t, const StoreScreen());
    expect(find.byType(NormalStoreHomeScreen), findsOneWidget);
    expect(find.byType(NwsbVideo), findsNothing);
    expect(find.byType(SvgPicture), findsWidgets);
    expect(find.byKey(const ValueKey('normal-store-cart-btn')), findsOneWidget);
    expect(find.byKey(const ValueKey('normal-hero-buy')), findsOneWidget);
    expect(find.byKey(const ValueKey('normal-hero-cart')), findsOneWidget);
    expect(find.byKey(const ValueKey('normal-featured-buy')), findsOneWidget);
    expect(find.byKey(const ValueKey('normal-featured-cart')), findsOneWidget);
    expect(find.textContaining('Buy now'), findsWidgets);
    expect(find.text('Add to Cart'), findsWidgets);
    expect(find.textContaining('Google Play'), findsNothing);
    expect(find.textContaining('Apple'), findsNothing);
    expect(find.byKey(const ValueKey('normal-store-hero')), findsOneWidget);
    expect(find.byType(CountryFlagVerticalStripe), findsNothing);
    expect(find.byKey(const ValueKey('store-search-bar')), findsOneWidget);
    expect(find.byKey(const ValueKey('store-filter-azerbaijani')), findsOneWidget);
    final heroBox = t.widget<Container>(find.byKey(const ValueKey('normal-store-hero')));
    expect((heroBox.decoration! as BoxDecoration).color, kReelObsidian);
    expect(find.byType(StoreWordThreeCardStack), findsWidgets);
    expect(find.byKey(const ValueKey('hero-flip-front')), findsOneWidget);
    expect(find.byType(UncroppedStoreMarkBox), findsWidgets);
    expect(find.byKey(const ValueKey('hero-category-svg')), findsOneWidget);
    expect(find.byType(AnimatedCategorySvg), findsOneWidget);
    final heroRect = t.getRect(find.byKey(const ValueKey('normal-store-hero')));
    final heroCatRect = t.getRect(find.byKey(const ValueKey('hero-category-svg')));
    expect(heroCatRect.right, greaterThan(heroRect.width * 0.65));
    expect(find.byType(CountryFlagSvg), findsOneWidget);
    expect(find.byKey(const ValueKey('normal-store-bottom-nav')), findsOneWidget);
    expect(find.byKey(const ValueKey('normal-nav-sliding-pill')), findsOneWidget);
    expect(find.text('EXPLORE STORE'), findsOneWidget);
    expect(t.takeException(), isNull);
    await _cap(t, '01_store_home');

    // Tap Hero Add to Cart -> adds to real CartBag and flips label to In Cart
    await t.tap(find.byKey(const ValueKey('normal-hero-cart')));
    await t.pump(const Duration(milliseconds: 220));
    expect(CartBag.instance.cart.length, 1);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('normal-hero-cart')),
        matching: find.text('In Cart'),
      ),
      findsOneWidget,
    );

    // Tap again -> removes from CartBag
    await t.tap(find.byKey(const ValueKey('normal-hero-cart')));
    await t.pump(const Duration(milliseconds: 220));
    expect(CartBag.instance.cart.length, 0);

    // Tap Hero Buy now -> navigates to CheckoutPage
    await t.tap(find.byKey(const ValueKey('normal-hero-buy')));
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(CheckoutPage), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('02-04: Normal Store Word Detail (clean hero, tabs, flip card, warm map, Discover card, zero video)', (t) async {
    await _pumpNormal(t, _ohayo);
    expect(find.byType(NormalStoreWordDetailScreen), findsOneWidget);
    expect(find.byType(NwsbVideo), findsNothing);
    expect(find.byType(SvgPicture), findsWidgets);
    final detailScaffold = t.widget<Scaffold>(find.byKey(const ValueKey('normal-store-word-detail')));
    expect(detailScaffold.backgroundColor, kReelObsidian);
    expect(find.byType(CountryFlagVerticalStripe), findsNothing);
    expect(find.byKey(const ValueKey('detail-word-world-box')), findsOneWidget);
    expect(find.byKey(const ValueKey('detail-mini-world-map')), findsOneWidget);
    expect(find.byKey(const ValueKey('detail-category-svg')), findsOneWidget);
    expect(find.byType(AnimatedCategorySvg), findsOneWidget);
    expect(find.byType(StoreWordFlipCard), findsOneWidget);
    expect(find.byType(StoreWordThreeCardStack), findsOneWidget);
    expect(find.byKey(const ValueKey('word-flip-front')), findsOneWidget);
    expect(find.byType(UncroppedStoreMarkBox), findsOneWidget);
    final detailCatRect = t.getRect(find.byKey(const ValueKey('detail-category-svg')));
    expect(detailCatRect.right, greaterThan(390 * 0.65));
    expect(find.byKey(const ValueKey('detail-top-flag')), findsOneWidget);
    expect(find.text('Includes'), findsOneWidget);
    expect(find.text('All 3 stages'), findsWidgets);
    expect(find.textContaining('Google Play'), findsNothing);
    expect(find.textContaining('Apple'), findsNothing);
    expect(find.byKey(const ValueKey('normal-detail-buy')), findsOneWidget);
    expect(find.byKey(const ValueKey('normal-detail-cart')), findsOneWidget);
    expect(find.byKey(const ValueKey('word-detail-cart-btn')), findsOneWidget);
    expect(find.byKey(const ValueKey('word-wish')), findsOneWidget);
    expect(find.byKey(const ValueKey('normal-detail-tabs')), findsOneWidget);
    expect(find.text('Meaning'), findsOneWidget);
    expect(find.text('Listen'), findsOneWidget);
    expect(find.text('Practice'), findsOneWidget);
    expect(t.takeException(), isNull);
    await _cap(t, '02_word_detail');

    // Toggle Add to Cart <-> In Cart on Word Detail
    await t.tap(find.byKey(const ValueKey('normal-detail-cart')));
    await t.pump(const Duration(milliseconds: 220));
    expect(CartBag.instance.inCart('word:ohayo'), isTrue);
    expect(find.text('In Cart'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('normal-detail-cart')));
    await t.pump(const Duration(milliseconds: 220));
    expect(CartBag.instance.inCart('word:ohayo'), isFalse);

    // Switch tab to Listen & back to Meaning
    await t.tap(find.text('Listen'));
    await t.pump(const Duration(milliseconds: 260));
    expect(find.text('Hear Ohayo said right'), findsOneWidget);
    await t.tap(find.text('Meaning'));
    await t.pump(const Duration(milliseconds: 260));

    // Tap tall Wishlist heart SVG
    await t.tap(find.byKey(const ValueKey('word-wish')));
    await t.pump(const Duration(milliseconds: 250));
    expect(CartBag.instance.inWish('word:ohayo'), isTrue);

    // 1st tap -> Card 2 (Word visual photo)
    await t.tap(find.byKey(const ValueKey('word-flip-front')));
    for (var i = 0; i < 4; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.byKey(const ValueKey('word-flip-visual')), findsOneWidget);

    // 2nd tap -> Card 3 (White card with bold black word)
    await t.tap(find.byKey(const ValueKey('word-flip-visual')));
    for (var i = 0; i < 4; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.byKey(const ValueKey('word-flip-back')), findsOneWidget);
    expect(find.byType(StoreWordTextCard), findsOneWidget);

    // Scroll down to warm editorial Origin & Map + Discover section
    await t.drag(find.byType(CustomScrollView), const Offset(0, -640));
    for (var i = 0; i < 5; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(NormalStoreOriginMapCard), findsOneWidget);
    expect(find.byKey(const ValueKey('word-origin-map')), findsOneWidget);
    expect(find.byKey(const ValueKey('origin-header-flag')), findsOneWidget);
    expect(find.byKey(const ValueKey('origin-country-map-svg')), findsOneWidget);
    expect(find.byType(CountryMapSvg), findsWidgets);
    expect(find.byType(CountryFlagSvg), findsWidgets);
    expect(find.byKey(const ValueKey('origin-country')), findsOneWidget);
    expect(find.byKey(const ValueKey('origin-capital')), findsOneWidget);
    expect(find.byKey(const ValueKey('origin-currency')), findsOneWidget);
    expect(find.byKey(const ValueKey('origin-language')), findsOneWidget);
    expect(find.byKey(const ValueKey('normal-detail-discover')), findsOneWidget);
    expect(t.takeException(), isNull);
    await _cap(t, '03b_word_detail_map_and_details');
  });

  testWidgets('05: Normal Word Store renders 2-col black cards with right-side flag stripes & real images', (t) async {
    await _pumpNormal(t, const WordAtelierScreen());
    expect(find.byType(NormalWordStoreScreen), findsOneWidget);
    expect(find.byType(NwsbVideo), findsNothing);
    expect(find.byType(SvgPicture), findsWidgets);
    expect(find.byType(NormalStoreGridCard), findsWidgets);
    expect(find.byType(CountryFlagVerticalStripe), findsNothing);
    expect(find.byKey(const ValueKey('store-search-bar')), findsOneWidget);
    expect(find.byKey(const ValueKey('store-filter-azerbaijani')), findsOneWidget);
    expect(find.byType(AnimatedCategorySvg), findsWidgets);
    expect(find.text('WORD STORE'), findsOneWidget);
    expect(countryFlagColors('Azerbaijan').length, 3);
    expect(countryFlagColors('Japan').length, 3);
    expect(countryFlagColors('India').length, 3);
    expect(find.text('Buy'), findsWidgets);
    expect(find.text('Add to Cart'), findsWidgets);
    expect(find.textContaining('Google Play'), findsNothing);
    expect(find.textContaining('Apple'), findsNothing);
    expect(t.takeException(), isNull);
    await _cap(t, '03_word_store_grid');

    // Tap first grid card Add to Cart -> updates real CartBag
    final firstCart = find.text('Add to Cart').first;
    await t.tap(firstCart);
    await t.pump(const Duration(milliseconds: 220));
    expect(CartBag.instance.cart.isNotEmpty, isTrue);
    expect(find.text('In Cart'), findsWidgets);
    expect(t.takeException(), isNull);
  });

  testWidgets('06-07: Normal Cart renders notched green ticket and plays Checkout celebration animation', (t) async {
    await CartBag.instance.addCart(BagItem(
      id: 'word:ohayo',
      title: 'Ohayo',
      subtitle: 'Natural Origin',
      image: '',
      price: 99,
      kind: 'Word',
    ));
    await CartBag.instance.addCart(BagItem(
      id: 'word:aarogya',
      title: 'Aarogya',
      subtitle: 'Natural Origin',
      image: '',
      price: 99,
      kind: 'Word',
    ));
    await _pumpNormal(t, const CartPage());
    expect(find.byType(NormalCartPage), findsOneWidget);
    expect(find.byType(NwsbVideo), findsNothing);
    expect(find.byKey(const ValueKey('normal-store-ticket')), findsOneWidget);
    expect(find.byType(CountryFlagVerticalStripe), findsNothing);
    expect(find.text('YOUR CART'), findsOneWidget);
    expect(find.text('All 3 stages'), findsWidgets);
    expect(find.text('1'), findsNothing);
    expect(find.byIcon(Icons.delete_outline_rounded), findsWidgets);
    expect(find.textContaining('Google Play'), findsNothing);
    expect(t.takeException(), isNull);
    await _cap(t, '05_cart_ticket');

    // Tap Checkout to trigger the reel-style pill -> circle checkmark + sparkle burst animation
    await t.tap(find.byKey(const ValueKey('normal-ticket-cta')));
    await t.pump(const Duration(milliseconds: 50));
    await t.pump(const Duration(milliseconds: 380));
    expect(find.byKey(const ValueKey('normal-ticket-check')), findsOneWidget);
    expect(t.takeException(), isNull);
    await _cap(t, '07_cart_checkout_anim', precache: false);

    // Let celebration finish cleanly
    await t.pump(const Duration(milliseconds: 400));
  });

  testWidgets('08: Normal Store Home fits 360px at 1.3x text scale with zero overflow', (t) async {
    await _pumpNormal(t, const StoreScreen(), width: 360, height: 780, scale: 1.3);
    expect(find.byType(NormalStoreHomeScreen), findsOneWidget);
    expect(find.byType(NwsbVideo), findsNothing);
    expect(t.takeException(), isNull);
    await _cap(t, '06_store_home_360_1.3x');

    await _pumpNormal(t, _ohayo, width: 360, height: 780, scale: 1.3);
    expect(find.byType(NormalStoreWordDetailScreen), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('09: NormalStoreHost toggles cleanly between Normal home and Dark home', (t) async {
    await Settings.instance.setFashionHome(false);
    await t.pumpWidget(
      const MaterialApp(
        home: NormalStoreHost(
          child: NavScope(go: _noop, child: StoreScreen()),
        ),
      ),
    );
    await t.pump(const Duration(milliseconds: 200));
    expect(find.byType(NormalStoreHomeScreen), findsOneWidget);

    await Settings.instance.setFashionHome(true);
    await t.pump(const Duration(milliseconds: 200));
    expect(find.byType(NormalStoreHomeScreen), findsNothing);

    await Settings.instance.setFashionHome(false);
  });

  testWidgets('10: Manat Word Detail (Azerbaijan) 3-card stack + Dark Store Home shots', (t) async {
    await _pumpNormal(t, _manat);
    expect(find.byType(NormalStoreWordDetailScreen), findsOneWidget);
    expect(find.byType(CountryFlagVerticalStripe), findsNothing);
    expect(find.byKey(const ValueKey('word-flip-front')), findsOneWidget);
    expect(find.textContaining('AZERBAIJAN'), findsWidgets);
    expect(t.takeException(), isNull);
    await _cap(t, '02_word_detail_card1_store');

    // Tap -> Card 2: Azerbaijani Manat currency visual
    await t.tap(find.byKey(const ValueKey('word-flip-front')));
    for (var i = 0; i < 4; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.byKey(const ValueKey('word-flip-visual')), findsOneWidget);
    await _cap(t, '03_word_detail_card2_manat_visual');

    // Tap -> Card 3: Pure white + bold black MANAT text
    await t.tap(find.byKey(const ValueKey('word-flip-visual')));
    for (var i = 0; i < 4; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.byKey(const ValueKey('word-flip-back')), findsOneWidget);
    expect(find.byType(StoreWordTextCard), findsOneWidget);
    await _cap(t, '04_word_detail_card3_white_text');

    // Dark / Zen Plus Store Home (NormalStoreScope active: false)
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    await t.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        builder: (c, child) => NormalStoreScope(
          active: false,
          child: RepaintBoundary(key: _key, child: child!),
        ),
        home: NavScope(go: (_) {}, child: const WordAtelierScreen()),
      ),
    );
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(NormalWordStoreScreen), findsNothing);
    expect(find.byType(UncroppedStoreMarkBox), findsWidgets);
    expect(find.textContaining('Google Play'), findsNothing);
    expect(find.textContaining('Apple'), findsNothing);
    expect(t.takeException(), isNull);
    await _cap(t, '04_dark_store_home');
  });

  testWidgets('09: Zero overflow at 360px width & 1.3x text scale across Store Home, Word Detail, and Word Store grid', (t) async {
    for (final page in <Widget>[
      const StoreScreen(),
      _ohayo,
      const WordAtelierScreen(),
    ]) {
      await _pumpNormal(t, page, width: 360, height: 800, scale: 1.3);
      expect(t.takeException(), isNull);
      expect(find.textContaining('Google Play'), findsNothing);
      expect(find.textContaining('Apple'), findsNothing);
    }
  });
}

void _noop(int _) {}
