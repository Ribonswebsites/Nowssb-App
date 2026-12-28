import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/cart_bag.dart';
import 'package:nowssb/data/content.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/explore_concepts.dart';
import 'package:nowssb/screens/word_detail.dart';
import 'package:nowssb/widgets/app_destinations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/fonts_settle.dart';
import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';
import 'support/test_fonts.dart';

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

Future<void> _pump(WidgetTester t,
    {double width = 390, double height = 844, double scale = 1.0, bool autoTurn = false}) async {
  t.view.physicalSize = Size(width, height);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      builder: (c, child) => MediaQuery(
        data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)),
        child: RepaintBoundary(key: _key, child: child!),
      ),
      home: ExploreConceptsPage(autoTurn: autoTurn),
    ),
  );
  for (var i = 0; i < 10; i++) {
    await t.pump(const Duration(milliseconds: 120));
  }
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await setUpHomeRender();
    await loadRoboto();
    await loadInter();
    await loadTestFont('NotoSansDevanagari', ["/usr/share/fonts/truetype/sand-box/google/Noto Sans Devanagari/NotoSansDevanagari-VariableFont_wdth,wght.ttf"]);
    await setUpOfflineGoogleFonts();
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
    SharedPreferences.setMockInitialValues({});
    await ContentStore.instance.start();
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Settings.instance.load();
    await CartBag.instance.load();
  });

  testWidgets('Explore shows every part of the DK96urzN6kx cover flow at 390x844', (t) async {
    await _pump(t);
    expect(find.text('Trending Words'), findsOneWidget);
    expect(find.text('Personalized Word Feed'), findsOneWidget);
    expect(find.text('CREATE'), findsOneWidget);
    expect(find.text('EXPLORE'), findsOneWidget);
    expect(find.text('BROWSE'), findsOneWidget);
    expect(find.text('Your daily words, picked for you'), findsOneWidget);
    expect(find.byKey(const ValueKey('explore-coverflow')), findsOneWidget);
    expect(find.byKey(const ValueKey('explore-action-open')), findsOneWidget);
    expect(find.byKey(const ValueKey('explore-action-heart')), findsOneWidget);
    expect(find.byKey(const ValueKey('explore-action-share')), findsOneWidget);
    expect(find.byKey(const ValueKey('explore-sliders')), findsOneWidget);
    expect(find.byKey(const ValueKey('explore-orb-close')), findsOneWidget);
    // No bottom navigation bar on Explore.
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byType(BottomNavigationBar), findsNothing);
    expect(t.takeException(), isNull);
    await _cap(t, 'explore_top_390');
  });

  testWidgets('The cover flow keeps turning by itself', (t) async {
    await _pump(t, autoTurn: true);
    final before = t.widgetList<Text>(find.byType(Text)).map((e) => e.data).toList();
    for (var i = 0; i < 40; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    final after = t.widgetList<Text>(find.byType(Text)).map((e) => e.data).toList();
    expect(after.join('|') == before.join('|'), isFalse);
    await _cap(t, 'explore_mid_390');
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('EXPLORE / BROWSE open the FEED view, card opens the word page', (t) async {
    await _pump(t);
    await t.tap(find.byKey(const ValueKey('explore-browse')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('feed-mode')), findsOneWidget);
    expect(find.text('FEED'), findsOneWidget);
    expect(find.text('@NowssB'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    await _cap(t, 'explore_feed_390');

    await t.tap(find.byKey(const ValueKey('feed-card')));
    await t.pumpAndSettle();
    expect(find.byType(WordDetail), findsOneWidget);
    await _cap(t, 'explore_word_detail_390');
    Navigator.of(t.element(find.byType(WordDetail))).pop();
    await t.pumpAndSettle();

    // Sparkle goes back to the cover flow.
    await t.tap(find.byKey(const ValueKey('explore-back')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('explore-mode')), findsOneWidget);
  });

  testWidgets('Heart saves the centre word to the wishlist', (t) async {
    await _pump(t);
    await t.tap(find.byKey(const ValueKey('explore-action-heart')));
    await t.pumpAndSettle();
    expect(CartBag.instance.wishlist, isNotEmpty);
  });

  testWidgets('Sliders open search and origin filters that filter live', (t) async {
    await _pump(t);
    await t.tap(find.byKey(const ValueKey('explore-sliders')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('explore-filter-sheet')), findsOneWidget);
    await _cap(t, 'explore_filters_390');
    await t.enterText(find.byKey(const ValueKey('explore-search-field')), 'amor');
    await t.tap(find.byKey(const ValueKey('explore-filter-apply')));
    await t.pumpAndSettle();
    expect(find.text('AMOR'), findsWidgets);
    await _cap(t, 'explore_search_amor_390');

    // Outside tap closes the sheet.
    await t.tap(find.byKey(const ValueKey('explore-sliders')));
    await t.pumpAndSettle();
    await t.tapAt(const Offset(10, 10));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('explore-filter-sheet')), findsNothing);
  });

  testWidgets('Explore fits 360x800 at 1.3x text in both views', (t) async {
    await _pump(t, width: 360, height: 800, scale: 1.3);
    expect(t.takeException(), isNull);
    await _cap(t, 'explore_360_1.3x');
    await t.tap(find.byKey(const ValueKey('explore-browse')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('feed-mode')), findsOneWidget);
    expect(t.takeException(), isNull);
    await _cap(t, 'explore_feed_360_1.3x');
  });

  test('Menu lists Explore', () {
    expect(menuDestinations.any((d) => d.id == 'explore'), isTrue);
  });
}
