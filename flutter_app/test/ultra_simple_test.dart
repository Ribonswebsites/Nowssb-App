import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/cart_bag.dart';
import 'package:nowssb/data/content.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/media/nwsb_video.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/app_settings.dart';
import 'package:nowssb/screens/first_setup.dart';
import 'package:nowssb/features/earn/earnings_screen.dart';
import 'package:nowssb/screens/home_normal.dart';
import 'package:nowssb/screens/store/cart_pages.dart';
import 'package:nowssb/screens/store/product_detail.dart';
import 'package:nowssb/screens/store/meaning_store.dart';
import 'package:nowssb/screens/store/ebooks_store.dart';
import 'package:nowssb/screens/subscription.dart';
import 'package:nowssb/screens/word_detail.dart';
import 'package:nowssb/data/store_catalog.dart';
import 'package:nowssb/screens/ultra/ultra_home.dart';
import 'package:nowssb/screens/ultra/ultra_syllabus.dart';
import 'package:nowssb/shell/nav_shell.dart';
import 'package:nowssb/screens/store/normal_store/normal_store_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';
import 'support/fonts_settle.dart';
import 'support/test_fonts.dart';

const _dir = String.fromEnvironment('SHOTS');
final _key = GlobalKey();

Future<void> _cap(WidgetTester t, String name) async {
  if (_dir.isEmpty) return;
  // Give google_fonts real time to load so text is drawn, not blank boxes.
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

Future<void> _pump(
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
        child: NormalStoreHost(
          child: RepaintBoundary(key: _key, child: child!),
        ),
      ),
      home: page,
    ),
  );
  for (var i = 0; i < 8; i++) {
    await t.pump(const Duration(milliseconds: 120));
  }
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.pump(const Duration(milliseconds: 120));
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
      'nwsb_terms_hub': '1',
      'nwsb_terms_ebooks': '1',
      'nwsb_terms_subscription': '1',
    });
    await Settings.instance.load();
    await Settings.instance.setHomeLook(1);
    await CartBag.instance.load();
  });

  test('four looks: model keeps families apart', () async {
    await Settings.instance.setHomeLook(0);
    expect(Settings.instance.ultraSimple, isFalse);
    expect(Settings.instance.fashionHome, isFalse);
    await Settings.instance.setHomeLook(1);
    expect(Settings.instance.ultraSimple, isTrue);
    expect(Settings.instance.fashionHome, isFalse);
    await Settings.instance.setHomeLook(3);
    expect(Settings.instance.fashionHome, isTrue);
    expect(Settings.instance.fashionLook, 1);
    expect(Settings.instance.ultraSimple, isFalse);
    // Switching family with the old toggle keeps each family's own look.
    await Settings.instance.setFashionHome(false);
    expect(Settings.instance.homeLook, 1);
    await Settings.instance.setFashionHome(true);
    expect(Settings.instance.homeLook, 3);
  });

  testWidgets('shell shows Ultra Simple home and white nav', (t) async {
    await _pump(t, const NavShell());
    expect(find.byType(UltraHome), findsOneWidget);
    expect(find.byType(HomeNormal), findsNothing);
    expect(find.byKey(const ValueKey('ultra-nav')), findsOneWidget);
    expect(find.byType(NwsbVideo), findsNothing);
    expect(t.takeException(), isNull);
    await _cap(t, '02_home');

    for (final tab in ['Practice', 'Library', 'Store', 'Profile']) {
      final f = find.descendant(
          of: find.byKey(const ValueKey('ultra-nav')), matching: find.text(tab));
      if (f.evaluate().isEmpty) continue;
      await t.tap(f.first);
      await _settle(t);
      expect(t.takeException(), isNull, reason: tab);
      await _cap(t, 'tab_${tab.toLowerCase()}');
    }
    final home = find.descendant(
        of: find.byKey(const ValueKey('ultra-nav')), matching: find.text('Home'));
    await t.tap(home.first);
    await _settle(t);
    await _cap(t, '02b_home_again');

  });

  testWidgets('setup offers four looks and Ultra Simple footer', (t) async {
    await Settings.instance.setHomeLook(0);
    await _pump(t, const FirstSetupScreen());
    expect(find.byKey(const ValueKey('setup-look-simple')), findsOneWidget);
    expect(find.byKey(const ValueKey('setup-look-ultra')), findsOneWidget);
    expect(find.byKey(const ValueKey('setup-look-nowssb')), findsOneWidget);
    expect(find.byKey(const ValueKey('setup-look-nowssb2')), findsOneWidget);
    await _cap(t, '01_setup_looks');
    await t.tap(find.byKey(const ValueKey('setup-look-ultra')));
    await _settle(t);
    expect(Settings.instance.ultraSimple, isTrue);
    expect(find.byKey(const ValueKey('setup-ultra-panel')), findsOneWidget);
    await _cap(t, '01b_setup_ultra_selected');
    await t.tap(find.byKey(const ValueKey('setup-next')));
    await _settle(t);
    expect(find.text('What should we call you?'), findsOneWidget);
    await _cap(t, '01c_setup_name');
    expect(t.takeException(), isNull);
  });

  testWidgets('settings lists the four looks', (t) async {
    await _pump(t, const AppSettingsScreen());
    // Ultra Simple: Settings and Menu are one page; the looks live in Themes.
    expect(find.byKey(const ValueKey('ultra-settings-menu-page')), findsOneWidget);
    expect(find.text('Ultra Simple'), findsWidgets);
    await _cap(t, '06_settings');
    expect(t.takeException(), isNull);
  });

  testWidgets('detail, cart, checkout, plans, earn, catalogues', (t) async {
    final words = ContentStore.instance.library;
    await _pump(t, WordDetail(word: words.first));
    expect(t.takeException(), isNull);
    await _cap(t, '07_word_detail');

    final e = wordStoreEntries().first;
    await _pump(
        t,
        StoreProductPage(
          kind: 'Natural Origin',
          title: e.word,
          root: e.root,
          img: '',
          price: 99,
          about: 'Three stages to listen and practise.',
          highlights: const ['3 stages, voice only or with music'],
        ));
    expect(t.takeException(), isNull);
    await _cap(t, '08_store_word_detail');

    await CartBag.instance.addCart(BagItem(
        id: 'word:${e.word.toLowerCase()}',
        title: e.word,
        subtitle: e.root,
        image: '',
        price: 99,
        kind: 'Word'));
    await _pump(t, const CartPage());
    expect(t.takeException(), isNull);
    await _cap(t, '09_cart');

    await _pump(t, const CheckoutPage());
    expect(t.takeException(), isNull);
    expect(find.textContaining('Google Play'), findsNothing);
    await _cap(t, '10_checkout');

    await _pump(t, const SubscriptionScreen());
    expect(t.takeException(), isNull);
    await _cap(t, '11_plans');

    await _pump(t, const EarningsScreen());
    expect(t.takeException(), isNull);
    await _cap(t, '12_earn');

    await _pump(t, const MeaningStoreScreen());
    expect(t.takeException(), isNull);
    await _cap(t, '13_meaning_store');

    await _pump(t, const EbooksStoreScreen());
    expect(t.takeException(), isNull);
    await _cap(t, '14_ebooks');
  });


  testWidgets('practice is monochrome glass with a stacked word deck', (t) async {
    await _pump(t, const UltraSyllabus());
    expect(t.takeException(), isNull);
    expect(find.text('Your Practice\nPlan'), findsOneWidget);
    expect(find.byKey(const ValueKey('ig-course-card')), findsOneWidget);
    expect(find.byType(NwsbVideo), findsNothing);
    await _cap(t, '20_ig_practice');
    // Only the Store bag-with-headphones image; no ultra_ig artwork.
    for (final img in t.widgetList<Image>(find.byType(Image))) {
      final p = img.image;
      if (p is AssetImage) {
        expect(p.assetName.contains('ultra_ig'), isFalse);
      }
    }
    await _pump(t, const UltraSyllabus(), height: 2300);
    expect(t.takeException(), isNull);
    expect(find.byKey(const ValueKey('ig-calendar')), findsOneWidget);
    expect(find.byKey(const ValueKey('ig-word-deck')), findsOneWidget);
    await _cap(t, '21_ig_practice_full');
    final count = find.byKey(const ValueKey('ig-deck-count'));
    final before = (t.widget<Text>(count)).data;
    final peeks = find.byWidgetPredicate((w) =>
        w.key is ValueKey<String> &&
        (w.key! as ValueKey<String>).value.startsWith('ig-deck-peek-'));
    if (peeks.evaluate().isNotEmpty) {
      await t.tapAt(t.getTopLeft(peeks.last) + const Offset(40, 10));
      await _settle(t);
      expect(t.widget<Text>(count).data, isNot(before));
      await _cap(t, '21b_ig_practice_deck_next');
    }
    expect(find.textContaining('Restoration'), findsNothing);
    expect(find.textContaining('breath'), findsNothing);

    await _pump(t, const UltraSessionPage(slot: 'evening'));
    expect(t.takeException(), isNull);
    expect(find.byKey(const ValueKey('ig-progress-card')), findsOneWidget);
    expect(find.textContaining('Google Play'), findsNothing);
    await _cap(t, '22_ig_session');
    await t.tap(find.byKey(const ValueKey('ig-tab-Meanings')));
    await _settle(t);
    expect(t.takeException(), isNull);
    await _cap(t, '23_ig_session_meanings');

    await _pump(t, const UltraSyllabus(), width: 360, height: 2300, scale: 1.3);
    expect(t.takeException(), isNull);
    await _cap(t, '24_ig_practice_360_1_3x');
    await _pump(t, const UltraSessionPage(slot: 'morning'), width: 360, height: 760, scale: 1.3);
    expect(t.takeException(), isNull);
    await _cap(t, '25_ig_session_360_1_3x');
    await _pump(t, const UltraSyllabus(), width: 320, height: 2300, scale: 1.3);
    expect(t.takeException(), isNull);
    await _pump(t, const UltraSessionPage(slot: 'night'), width: 320, height: 700, scale: 1.3);
    expect(t.takeException(), isNull);

    await _pump(t, const SizedBox());
    await _pump(t, const UltraSyllabus(), height: 2300);
    await t.tap(find.byKey(const ValueKey('ig-filter-all')));
    await _settle(t);
    expect(t.takeException(), isNull);
    await t.tap(find.byKey(const ValueKey('ig-course-open')));
    await _settle(t);
    expect(find.byType(UltraSessionPage), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  for (final cfg in [(360.0, 1.3), (320.0, 1.3)]) {
    testWidgets('no overflow at ${cfg.$1}px x ${cfg.$2}', (t) async {
      await _pump(t, const NavShell(), width: cfg.$1, height: 760, scale: cfg.$2);
      expect(t.takeException(), isNull);
      for (final tab in ['Practice', 'Library', 'Store', 'Profile']) {
        final f = find.descendant(
            of: find.byKey(const ValueKey('ultra-nav')), matching: find.text(tab));
        if (f.evaluate().isEmpty) continue;
        await t.tap(f.first);
        await _settle(t);
        expect(t.takeException(), isNull, reason: tab);
      }
      await _pump(t, const FirstSetupScreen(), width: cfg.$1, height: 700, scale: cfg.$2);
      expect(t.takeException(), isNull);
    });
  }
}
