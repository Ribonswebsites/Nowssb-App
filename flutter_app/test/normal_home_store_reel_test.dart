import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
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
import 'package:nowssb/screens/store/normal_store/normal_store_theme.dart';
import 'package:nowssb/screens/store/normal_store/normal_store_word_detail.dart';
import 'package:nowssb/screens/store/product_detail.dart';
import 'package:nowssb/screens/store/store_word_page.dart';
import 'package:nowssb/shell/nav_shell.dart';
import 'package:nowssb/widgets/routine_deck.dart' show StoreWordTextCard;
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';
import 'support/test_fonts.dart';

const _dir = String.fromEnvironment('SHOTS');
final _key = GlobalKey();

Future<void> _cap(WidgetTester t, String name) async {
  if (_dir.isEmpty) return;
  await precacheAll(t);
  await t.pump(const Duration(milliseconds: 200));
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

  testWidgets('01: Normal Store Home matches reel (green hero, off-white canvas, zero video)', (t) async {
    await _pumpNormal(t, const StoreScreen());
    expect(find.byType(NormalStoreHomeScreen), findsOneWidget);
    expect(find.byType(NwsbVideo), findsNothing);
    expect(find.byKey(const ValueKey('normal-store-hero')), findsOneWidget);
    expect(find.byKey(const ValueKey('normal-store-bottom-nav')), findsOneWidget);
    expect(find.text('EXPLORE STORE'), findsOneWidget);
    expect(t.takeException(), isNull);
    await _cap(t, '01_store_home');
  });

  testWidgets('02-04: Normal Store Word Detail (terracotta bg, flip card, world map, zero video)', (t) async {
    await _pumpNormal(t, _ohayo);
    expect(find.byType(NormalStoreWordDetailScreen), findsOneWidget);
    expect(find.byType(NwsbVideo), findsNothing);
    expect(find.byKey(const ValueKey('word-flip-front')), findsOneWidget);
    expect(find.byKey(const ValueKey('word-wish')), findsOneWidget);
    expect(t.takeException(), isNull);
    await _cap(t, '02_word_detail_front');

    // Tap to flip card to white with black text
    await t.tap(find.byKey(const ValueKey('word-flip-front')));
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 120));
    }
    expect(find.byKey(const ValueKey('word-flip-back')), findsOneWidget);
    expect(find.byType(StoreWordTextCard), findsOneWidget);
    await _cap(t, '03_word_detail_flipped');

    // Scroll down to verify World Map + Origin details
    await t.drag(find.byType(CustomScrollView), const Offset(0, -420));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('word-origin-map')), findsOneWidget);
    expect(find.text('Japan'), findsWidgets);
    expect(find.text('Tokyo'), findsOneWidget);
    expect(find.text('Japanese Yen (JPY)'), findsOneWidget);
    expect(find.text('10 Famous Words · Japanese'), findsOneWidget);
    expect(t.takeException(), isNull);
    await _cap(t, '04_word_detail_map_scrolled');
  });

  testWidgets('05: Normal Word Store 2-column alternating terracotta/green grid, zero video', (t) async {
    await _pumpNormal(t, const WordAtelierScreen());
    expect(find.byType(NormalWordStoreScreen), findsOneWidget);
    expect(find.byType(NwsbVideo), findsNothing);
    expect(find.text('WORD STORE'), findsOneWidget);
    expect(find.text('CATEGORIES'), findsOneWidget);
    expect(find.byType(NormalStoreGridCard), findsWidgets);
    expect(t.takeException(), isNull);
    await _cap(t, '05_word_store_grid');
  });

  testWidgets('06: Normal Meaning Store 2-column grid, zero video', (t) async {
    await _pumpNormal(t, const MeaningStoreScreen());
    expect(find.byType(NormalMeaningStoreScreen), findsOneWidget);
    expect(find.byType(NwsbVideo), findsNothing);
    expect(find.text('MEANING STORE'), findsOneWidget);
    expect(find.byType(NormalStoreGridCard), findsWidgets);
    expect(t.takeException(), isNull);
    await _cap(t, '06_meaning_store');
  });

  testWidgets('07: Normal Cart renders notched forest green ticket card, zero video', (t) async {
    await CartBag.instance.addCart(BagItem(
      id: 'word:ohayo',
      title: 'Ohayo',
      subtitle: 'Natural Origin',
      image: '',
      price: 99,
      kind: 'Word',
    ));
    await CartBag.instance.addCart(BagItem(
      id: 'word:konnichiwa',
      title: 'Konnichiwa',
      subtitle: 'Natural Origin',
      image: '',
      price: 99,
      kind: 'Word',
    ));
    await _pumpNormal(t, const CartPage());
    expect(find.byType(NormalCartPage), findsOneWidget);
    expect(find.byType(NwsbVideo), findsNothing);
    expect(find.byKey(const ValueKey('normal-store-ticket')), findsOneWidget);
    expect(find.text('Checkout'), findsOneWidget);
    expect(t.takeException(), isNull);
    await _cap(t, '07_cart_ticket');
  });

  testWidgets('08: Normal Wishlist renders saved cards & ticket, zero video', (t) async {
    await CartBag.instance.addWishlist(BagItem(
      id: 'word:ohayo',
      title: 'Ohayo',
      subtitle: 'Natural Origin',
      image: '',
      price: 99,
      kind: 'Word',
    ));
    await CartBag.instance.addWishlist(BagItem(
      id: 'meaning:konnichiwa',
      title: 'Konnichiwa',
      subtitle: 'Japanese',
      image: '',
      price: 49,
      kind: 'Meaning',
    ));
    await _pumpNormal(t, const WishlistPage());
    expect(find.byType(NormalWishlistPage), findsOneWidget);
    expect(find.byType(NwsbVideo), findsNothing);
    expect(find.text('WISHLIST'), findsOneWidget);
    expect(find.byKey(const ValueKey('normal-store-ticket')), findsOneWidget);
    expect(t.takeException(), isNull);
    await _cap(t, '08_wishlist');
  });

  testWidgets('09: Normal Store Home fits 360px at 1.3x text scale with zero overflow', (t) async {
    await _pumpNormal(t, const StoreScreen(), width: 360, height: 780, scale: 1.3);
    expect(find.byType(NormalStoreHomeScreen), findsOneWidget);
    expect(find.byType(NwsbVideo), findsNothing);
    expect(t.takeException(), isNull);
    await _cap(t, '09_store_home_360_1.3x');
  });

  testWidgets('10: NormalStoreHost toggles cleanly between Normal home and Dark home', (t) async {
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
}

void _noop(int _) {}
