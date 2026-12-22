import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/cart_bag.dart';
import 'package:nowssb/data/content.dart';
import 'package:nowssb/data/entitlements.dart';
import 'package:nowssb/screens/store/product_detail.dart';
import 'package:nowssb/screens/store/word_atelier.dart';
import 'package:nowssb/screens/store/store_word_page.dart';
import 'package:nowssb/widgets/routine_deck.dart';
import 'package:nowssb/data/word_origin.dart';
import 'package:nowssb/shell/nav_shell.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';
import 'support/test_fonts.dart';

const _dir = String.fromEnvironment('SHOTS');
final _key = GlobalKey();

Future<void> cap(WidgetTester t, String name) async {
  if (_dir.isEmpty) return;
  await precacheAll(t);
  await t.pump(const Duration(milliseconds: 200));
  final ro = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await ro.toImage(pixelRatio: 1.5);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_dir/$name.png')..createSync(recursive: true)..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Future<void> pump(WidgetTester t, Widget page, {double width = 390, double scale = 1.0}) async {
  t.view.physicalSize = Size(width, 844);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    builder: (c, child) => MediaQuery(
        data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)),
        child: RepaintBoundary(key: _key, child: child!),
      ),
    home: NavScope(go: (_) {}, child: page),
  ));
  for (var i = 0; i < 8; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}


const _ohayo = StoreProductPage(
  kind: 'Natural Origin',
  title: 'Ohayo',
  root: 'Natural Origin',
  img: '',
  price: 99,
  about: 'Three stages to listen and practise. Pick a stage in the Player, listen, say it back, and NowssB scores your take.',
  highlights: ['3 stages, voice only or with music', 'Scored on your phone with what to fix', 'Permanent access — owned words never expire'],
);

Future<void> settleFlip(WidgetTester t) async {
  await t.pump();
  for (var i = 0; i < 4; i++) {
    await t.pump(const Duration(milliseconds: 200));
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
    SharedPreferences.setMockInitialValues({'nwsb_terms_word': '1', 'nwsb_terms_meaning': '1', 'nwsb_terms_hub': '1', 'nwsb_terms_ebooks': '1'});
    await ContentStore.instance.start();
  });
  setUp(() async {
    SharedPreferences.setMockInitialValues({'nwsb_terms_word': '1', 'nwsb_terms_meaning': '1', 'nwsb_terms_hub': '1', 'nwsb_terms_ebooks': '1'});
    await CartBag.instance.load();
    Entitlements.instance.debugSet(uid: 'u-test', owned: {});
  });

  test('origin facts: Japan for Ohayo, India for Sanskrit words, USA for America', () {
    final o = wordOriginFor('Ohayo', 'Natural Origin');
    expect(o.country, 'Japan');
    expect(o.capital, 'Tokyo');
    expect(o.currency, 'Japanese Yen (JPY)');
    expect(o.language, 'Japanese');
    expect(o.category, '10 Famous Words · Japanese');
    final p = wordOriginFor('Prana', 'Natural Origin');
    expect(p.country, 'India');
    expect(p.capital, 'New Delhi');
    expect(p.language, 'Sanskrit');
    final a = wordOriginFor('America', 'Natural Origin');
    expect(a.country, 'United States');
    expect(a.currency, 'US Dollar (USD)');
    final e = wordOriginFor('Earth', 'Proto-Germanic');
    expect(e.country, isNotEmpty);
    expect(e.capital, isNot(contains('—')));
  });

  testWidgets('Store word page: picture front, tap flips to white word card, map + origin facts, no repeated word image', (t) async {
    await pump(t, _ohayo);
    expect(find.byType(StoreWordScreen), findsOneWidget);
    // Original layout restored.
    expect(find.text('Hi there'), findsOneWidget);
    expect(find.byKey(const ValueKey('word-wish')), findsOneWidget);
    expect(find.byKey(const ValueKey('word-buy')), findsOneWidget);
    // Front is the word picture, not the white text card.
    expect(find.byKey(const ValueKey('word-flip-front')), findsOneWidget);
    expect(find.byKey(const ValueKey('word-flip-back')), findsNothing);
    expect(find.byType(StoreWordTextCard), findsNothing);
    await cap(t, '01_detail_front');

    // 1st tap -> Card 2 (Word visual photo)
    await t.tap(find.byKey(const ValueKey('word-flip-card')));
    await settleFlip(t);
    expect(find.byKey(const ValueKey('word-flip-visual')), findsOneWidget);
    expect(find.byKey(const ValueKey('word-flip-front')), findsNothing);

    // 2nd tap -> Card 3 (White card with bold black word)
    await t.tap(find.byKey(const ValueKey('word-flip-card')));
    await settleFlip(t);
    expect(find.byKey(const ValueKey('word-flip-back')), findsOneWidget);
    expect(find.byKey(const ValueKey('word-flip-front')), findsNothing);
    final back = t.widget<StoreWordTextCard>(find.byType(StoreWordTextCard));
    expect(back.word.toUpperCase(), 'OHAYO');
    await cap(t, '02_detail_flipped');

    // 3rd tap -> back to Card 1 (Uncropped NOWSSB STORE image)
    await t.tap(find.byKey(const ValueKey('word-flip-card')));
    await settleFlip(t);
    expect(find.byKey(const ValueKey('word-flip-front')), findsOneWidget);

    // Map and origin facts, and no second copy of the word image.
    await t.scrollUntilVisible(find.byKey(const ValueKey('word-origin-map')), 300,
        scrollable: find.descendant(of: find.byKey(const ValueKey('store-word-list')), matching: find.byType(Scrollable)).first);
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('10 Famous Words · Japanese'), findsOneWidget);
    expect(find.byKey(const ValueKey('origin-country')), findsOneWidget);
    expect(find.text('Japan'), findsWidgets);
    expect(find.text('Tokyo'), findsOneWidget);
    expect(find.text('Japanese Yen (JPY)'), findsOneWidget);
    expect(find.text('Japanese'), findsOneWidget);
    expect(find.textContaining('Teacher'), findsNothing);
    expect(find.textContaining('teacher'), findsNothing);
    expect(find.textContaining('vibrational'), findsNothing);
    expect(find.textContaining('PRACTICES'), findsNothing);
    // The word picture appears once on the page (the flip front) — the back
    // is the only white word card, and only while flipped.
    expect(find.byType(StoreWordTextCard), findsNothing);
    await cap(t, '03_detail_map');

    // Wishlist tall pill works.
    await t.scrollUntilVisible(find.byKey(const ValueKey('word-wish')), -300,
        scrollable: find.descendant(of: find.byKey(const ValueKey('store-word-list')), matching: find.byType(Scrollable)).first);
    await t.tap(find.byKey(const ValueKey('word-wish')));
    await t.pump(const Duration(milliseconds: 200));
    expect(CartBag.instance.inWish('word:ohayo'), isTrue);
  });

  testWidgets('Word Atelier card flips from the word picture to the white word card', (t) async {
    await pump(t, const WordAtelierScreen());
    await t.pump(const Duration(milliseconds: 400));
    final f = find.byKey(const ValueKey('card-flip'));
    expect(f, findsWidgets);
    await cap(t, '04_atelier_front');
    await t.ensureVisible(f.first);
    await t.tap(f.first);
    await settleFlip(t);
    expect(find.byKey(const ValueKey('card-flip-visual')), findsWidgets);
    await t.tap(f.first);
    await settleFlip(t);
    expect(find.byKey(const ValueKey('card-flip-back')), findsWidgets);
    await cap(t, '05_atelier_flipped');
  });

  testWidgets('no overflow at 360 px and 1.3x text', (t) async {
    await pump(t, _ohayo, width: 360, scale: 1.3);
    expect(t.takeException(), isNull);
    await t.drag(find.byKey(const ValueKey('store-word-list')), const Offset(0, -900));
    await t.pump(const Duration(milliseconds: 400));
    expect(t.takeException(), isNull);
    await cap(t, '06_detail_360_1.3x');
    await pump(t, _ohayo);
    await t.drag(find.byKey(const ValueKey('store-word-list')), const Offset(0, -2000));
    await t.pump(const Duration(milliseconds: 500));
    await cap(t, '07_detail_bottom');
    await pump(t, const WordAtelierScreen(), width: 360, scale: 1.3);
    expect(t.takeException(), isNull);
  });
}
