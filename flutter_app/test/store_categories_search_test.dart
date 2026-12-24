import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:nowssb/data/content.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/data/store_catalog.dart';
import 'package:nowssb/data/store_categories.dart';
import 'package:nowssb/screens/ultra/ultra_kit.dart';
import 'package:nowssb/screens/ultra/ultra_tabs.dart';
import 'package:nowssb/widgets/store_search_glass.dart';

import 'support/fonts_settle.dart';
import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';
import 'support/test_fonts.dart';

const _shotDir = String.fromEnvironment('STORE_SHOTS');
final _capKey = GlobalKey();

Future<void> _pump(WidgetTester t, Widget page) async {
  t.view.physicalSize = const Size(390, 844);
  t.view.devicePixelRatio = 1.0;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: 'Roboto'),
      home: RepaintBoundary(key: _capKey, child: page),
    ),
  );
  await t.pump(const Duration(milliseconds: 250));
  await t.pump(const Duration(milliseconds: 250));
}

Future<void> _capture(WidgetTester t, String name) async {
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
    File('$_shotDir/$name')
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
    SharedPreferences.setMockInitialValues({
      'nwsb_terms_word': '1',
      'nwsb_terms_meaning': '1',
      'nwsb_terms_hub': '1',
    });
    ContentStore.recordedWordsOnly = true;
    await ContentStore.instance.start();
    await Settings.instance.load();
    await Settings.instance.setHomeLook(1);
  });

  test('words are sorted into Countries, Famous Words, Currencies, Capitals', () {
    expect(storeCategoryOf('America'), 'Countries');
    expect(storeCategoryOf('TURKMENISTAN'), 'Countries');
    expect(storeCategoryOf('MANAT'), 'Currencies');
    expect(storeCategoryOf('Turkmenistan Manat'), 'Currencies');
    expect(storeCategoryOf('Washington'), 'Capitals');
    expect(storeCategoryOf('Abu Dhabi'), 'Capitals');
    expect(storeCategoryOf('Ashgabat'), 'Capitals');
    for (final w in ['Ohayo', 'Ananda', 'Shakti', 'Namaskar', 'Arigatō']) {
      expect(storeCategoryOf(w), 'Famous Words', reason: w);
    }
  });

  test('fuzzy search finds closest words for a nonsense query', () {
    final words = ['Ohayo', 'Giorno', 'Gracias', 'Ananda', 'Manat'];
    final s = storeSearchSuggestions('fgg', words, (w) => w, (_) => '');
    expect(s, isNotEmpty);
    final direct = storeSearchSuggestions('ana', words, (w) => w, (_) => '');
    expect(direct.first, 'Ananda');
    expect(storeSearchSuggestions('arigato', ['Arigatō'], (w) => w, (_) => '').first,
        'Arigatō');
  });

  testWidgets('Store shows the four categories and clean Top Picks copy', (t) async {
    await _pump(t, const UltraStore());
    for (final c in ['All', 'Countries', 'Famous Words']) {
      expect(find.text(c), findsWidgets, reason: c);
    }
    await _capture(t, 'store_default_390x844.png');
    for (final c in ['Currencies', 'Capitals']) {
      await t.scrollUntilVisible(find.text(c), 80,
          scrollable: find.descendant(of: find.byType(UChipRow), matching: find.byType(Scrollable)));
      expect(find.text(c), findsWidgets, reason: c);
    }
    await t.drag(find.byType(UChipRow), const Offset(600, 0));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Japanese'), findsNothing);
    expect(find.text('Sanskrit'), findsNothing);
    expect(find.text('Azerbaijani'), findsNothing);
    expect(find.text('Handpicked words to explore'), findsOneWidget);
    expect(find.textContaining('showcase'), findsNothing);
    expect(find.textContaining('3D'), findsNothing);
    expect(find.byKey(const ValueKey('store-search-glass')), findsNothing);
    expect(t.takeException(), isNull);

    final all = wordStoreEntries();
    for (final c in ['Countries', 'Famous Words', 'Currencies', 'Capitals']) {
      await t.scrollUntilVisible(find.text(c).first, 80,
          scrollable: find.descendant(of: find.byType(UChipRow), matching: find.byType(Scrollable)));
      await t.pump(const Duration(milliseconds: 200));
      await t.tap(find.text(c).first);
      await t.pump(const Duration(milliseconds: 300));
      final n = all.where((e) => storeCategoryOf(e.word) == c).length;
      expect(n, greaterThan(0), reason: '$c must not be empty');
      expect(find.text('No words here yet'), findsNothing, reason: c);
    }
  });

  testWidgets('typing shows frosted glass suggestions with word artwork', (t) async {
    await _pump(t, const UltraStore());
    await t.tap(find.byKey(const ValueKey('store-search-field')));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('store-search-glass')), findsOneWidget);
    expect(find.text('Popular words'), findsOneWidget);

    await t.enterText(find.byKey(const ValueKey('store-search-field')), 'fgg');
    await t.pump(const Duration(milliseconds: 350));
    await t.pump(const Duration(milliseconds: 350));
    expect(find.byKey(const ValueKey('store-search-glass')), findsOneWidget);
    expect(find.text('Closest words'), findsWidgets);
    expect(find.text('Nothing here yet'), findsNothing);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('store-search-glass')),
        matching: find.byType(StoreWordArtwork),
      ),
      findsWidgets,
    );
    expect(find.byType(BackdropFilter), findsWidgets);
    expect(t.takeException(), isNull);
    await _capture(t, 'store_search_suggestions_390x844.png');

    await t.enterText(find.byKey(const ValueKey('store-search-field')), 'ana');
    await t.pump(const Duration(milliseconds: 350));
    await t.pump(const Duration(milliseconds: 350));
    expect(find.text('Suggestions'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('store-search-glass')),
        matching: find.text('Ananda'),
      ),
      findsOneWidget,
    );

    await t.tap(find.byKey(const ValueKey('store-search-clear')));
    await t.pump(const Duration(milliseconds: 350));
    await t.pump(const Duration(milliseconds: 350));
    expect(find.byKey(const ValueKey('store-search-glass')), findsNothing);
    expect(find.text('fgg'), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('tapping a suggestion opens the word', (t) async {
    await _pump(t, const UltraStore());
    await t.enterText(find.byKey(const ValueKey('store-search-field')), 'ananda');
    await t.pump(const Duration(milliseconds: 350));
    await t.pump(const Duration(milliseconds: 350));
    await t.tap(find.descendant(
      of: find.byKey(const ValueKey('store-search-glass')),
      matching: find.text('Ananda'),
    ));
    await t.pump(const Duration(milliseconds: 400));
    await t.pump(const Duration(milliseconds: 600));
    expect(find.byKey(const ValueKey('ultra-store')), findsNothing);
    expect(t.takeException(), isNull);
  });
}
