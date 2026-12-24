import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/cart_bag.dart';
import 'package:nowssb/data/content.dart';
import 'package:nowssb/data/nowssb_quotes.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/store/normal_store/normal_store_theme.dart';
import 'package:nowssb/screens/ultra/ultra_home.dart';
import 'package:nowssb/screens/ultra/ultra_quotes.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/fonts_settle.dart';
import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';
import 'support/test_fonts.dart';

const _shotsDir = String.fromEnvironment('SHOTS');
final _capKey = GlobalKey();

Future<void> _capture(WidgetTester t, String filename) async {
  if (_shotsDir.isEmpty) return;
  for (var k = 0; k < 2; k++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 600)));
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
    File('$_shotsDir/$filename')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Future<void> _settle(WidgetTester t, [int n = 8]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _pumpPage(
  WidgetTester t,
  Widget page, {
  double width = 390,
  double height = 844,
  double textScale = 1.0,
}) async {
  t.view.physicalSize = Size(width, height);
  t.view.devicePixelRatio = 1.0;
  addTearDown(t.view.reset);

  await t.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      builder: (c, child) => MediaQuery(
        data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(textScale)),
        child: NormalStoreHost(
          child: RepaintBoundary(key: _capKey, child: child!),
        ),
      ),
      home: page,
    ),
  );
  await _settle(t);
}

Future<void> _loadSerif() async {
  final f = File('assets/fonts/InstrumentSerif-Regular.ttf');
  if (!f.existsSync()) return;
  await (FontLoader(_serifFamily)..addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())))).load();
}

const _serifFamily = 'InstrumentSerif';


Future<void> _tapFilter(WidgetTester t, String f) async {
  final chip = find.byKey(ValueKey('quotes-filter-$f'));
  final row = find.byKey(const ValueKey('quotes-filter-row'));
  await t.scrollUntilVisible(row, 150, scrollable: find.byType(Scrollable).first);
  await _settle(t, 2);
  for (var i = 0; i < 4 && (chip.evaluate().isEmpty || t.getCenter(chip).dx > t.view.physicalSize.width - 30 || t.getCenter(chip).dx < 30); i++) {
    final toRight = chip.evaluate().isEmpty ? f == 'All' || f == 'Stillness' : t.getCenter(chip).dx < 30;
    await t.drag(row, Offset(toRight ? 250 : -250, 0));
    await _settle(t, 3);
  }
  await t.tap(chip);
  await _settle(t, 4);
}

void main() {
  final day = DateTime(2026, 12, 25);
  final copied = <String>[];

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await setUpHomeRender();
    await loadRoboto();
    await loadDmSans();
    final dmFile = File('test/fonts/DMSans.ttf');
    if (dmFile.existsSync()) {
      final bytes = dmFile.readAsBytesSync();
      for (final fam in const ['DMSans_regular', 'DMSans_300', 'DMSans_400', 'DMSans_500', 'DMSans_600', 'DMSans_700']) {
        await (FontLoader(fam)..addFont(Future.value(ByteData.sublistView(bytes)))).load();
      }
    }
    await _loadSerif();
    await setUpOfflineGoogleFonts();
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
    SharedPreferences.setMockInitialValues({});
    await ContentStore.instance.start();
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    SavedQuotes.instance.resetForTest();
    copied.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied.add((call.arguments as Map)['text'] as String);
      }
      return null;
    });
    await Settings.instance.load();
    await Settings.instance.setHomeLook(1);
    await CartBag.instance.load();
  });

  test('catalog has 24-32 quotes across the four themes, no duplicates', () {
    expect(kNowssbQuotes.length, inInclusiveRange(24, 32));
    expect(kNowssbQuotes.map((q) => q.id).toSet().length, kNowssbQuotes.length);
    expect(kNowssbQuotes.map((q) => q.text).toSet().length, kNowssbQuotes.length);
    for (final th in QuoteTheme.values) {
      expect(kNowssbQuotes.where((q) => q.theme == th).length, greaterThanOrEqualTo(5));
    }
    expect(kQuoteFilters, ['All', 'Stillness', 'Sound', 'Breath', 'Presence', 'Saved']);
  });

  test('quote of the day is fixed per date and changes the next day', () {
    final a = quoteOfDay(DateTime(2026, 12, 25, 8));
    final b = quoteOfDay(DateTime(2026, 12, 25, 23, 59));
    expect(a.id, b.id);
    final seen = <String>{};
    for (var i = 0; i < kNowssbQuotes.length; i++) {
      seen.add(quoteOfDay(DateTime(2026, 12, 25 + i)).id);
    }
    expect(seen.length, kNowssbQuotes.length, reason: 'walks the whole list');
  });

  testWidgets('home shows the Quotes section under the streak and opens the Quotes page', (t) async {
    await _pumpPage(t, const UltraHome());
    final card = find.byKey(const ValueKey('ultra-quotes-card'));
    expect(find.text('Quotes'), findsOneWidget);
    await t.scrollUntilVisible(card, 200, scrollable: find.byType(Scrollable).first);
    await _settle(t, 3);
    expect(card, findsOneWidget);
    final quotesY = t.getTopLeft(card).dy;
    // The Quotes section sits directly below the Streak section.
    await t.drag(find.byType(Scrollable).first, const Offset(0, 260));
    await _settle(t, 3);
    expect(find.byKey(const ValueKey('ultra-streak-card')), findsOneWidget);
    expect(t.getTopLeft(card).dy,
        greaterThan(t.getTopLeft(find.byKey(const ValueKey('ultra-streak-card'))).dy));
    await _capture(t, 'built-home-quotes-section.png');

    await t.ensureVisible(card);
    await t.pump();
    await t.tap(card);
    await _settle(t);
    expect(find.byType(UltraQuotesPage), findsOneWidget);

    await t.tap(find.byKey(const ValueKey('quotes-back-btn')));
    await _settle(t);
    expect(find.byType(UltraQuotesPage), findsNothing);
    expect(find.byType(UltraHome), findsOneWidget);
    await letFontsLand(t);
  });

  testWidgets('home bookmark saves today\'s quote without opening the page', (t) async {
    await _pumpPage(t, const UltraHome());
    final card = find.byKey(const ValueKey('ultra-quotes-card'));
    await t.scrollUntilVisible(card, 200, scrollable: find.byType(Scrollable).first);
    await t.ensureVisible(card);
    await _settle(t, 3);
    await t.tap(find.byKey(const ValueKey('ultra-quotes-card-save')));
    await _settle(t, 3);
    expect(find.byType(UltraQuotesPage), findsNothing);
    expect(SavedQuotes.instance.count, 1);
    expect(SavedQuotes.instance.isSaved(quoteOfDay().id), isTrue);
    await letFontsLand(t);
  });

  testWidgets('Quotes page filters by category and Saved', (t) async {
    await _pumpPage(t, UltraQuotesPage(nowOverride: day));
    expect(find.text("Today's Reflection"), findsOneWidget);
    expect(find.text('Friday, 25 December'), findsOneWidget);
    expect(find.text(quoteOfDay(day).text), findsWidgets);
    expect(find.text('${kNowssbQuotes.length}'), findsOneWidget);
    await _capture(t, 'built-quotes-page.png');

    for (final th in QuoteTheme.values) {
      await _tapFilter(t, th.label);
      final n = kNowssbQuotes.where((q) => q.theme == th).length;
      expect(find.text('$n'), findsOneWidget, reason: th.label);
      for (final q in kNowssbQuotes) {
        final card = find.byKey(ValueKey('quote-card-${q.id}'));
        if (q.theme == th) {
          // Cards may be off-screen in the lazy list; check via data only
          // when built.
          if (card.evaluate().isNotEmpty) expect(card, findsOneWidget);
        } else {
          expect(card, findsNothing, reason: '${q.id} under ${th.label}');
        }
      }
    }

    await _tapFilter(t, 'Saved');
    expect(find.byKey(const ValueKey('quotes-saved-empty')), findsOneWidget);

    await _tapFilter(t, 'All');
    final first = kNowssbQuotes.first;
    final saveBtn = find.byKey(ValueKey('quote-save-${first.id}'));
    await t.scrollUntilVisible(saveBtn, 200, scrollable: find.byType(Scrollable).first);
    await _settle(t, 3);
    await t.tap(saveBtn);
    await _settle(t, 3);
    expect(SavedQuotes.instance.isSaved(first.id), isTrue);
    expect(find.text('1 saved'), findsOneWidget);

    await t.tap(find.byKey(const ValueKey('quotes-saved-count')));
    await _settle(t, 4);
    expect(find.byKey(ValueKey('quote-card-${first.id}')), findsOneWidget);
    for (final q in kNowssbQuotes.skip(1)) {
      expect(find.byKey(ValueKey('quote-card-${q.id}')), findsNothing);
    }
    await letFontsLand(t);
  });

  testWidgets('every category card in the list belongs to the filter', (t) async {
    await _pumpPage(t, UltraQuotesPage(nowOverride: day), height: 6000);
    for (final th in QuoteTheme.values) {
      await _tapFilter(t, th.label);
      for (final q in kNowssbQuotes) {
        final card = find.byKey(ValueKey('quote-card-${q.id}'));
        expect(card, q.theme == th ? findsOneWidget : findsNothing, reason: '${q.id} / ${th.label}');
      }
    }
    await letFontsLand(t);
  });

  testWidgets('saved quotes persist across a restart', (t) async {
    await SavedQuotes.instance.ensureLoaded();
    await SavedQuotes.instance.toggle('sound-02');
    await SavedQuotes.instance.toggle('breath-03');
    final p = await SharedPreferences.getInstance();
    expect(p.getStringList(SavedQuotes.prefsKey), ['breath-03', 'sound-02']);

    // Simulate an app restart: drop memory, keep what is on disk.
    SavedQuotes.instance.resetForTest();
    expect(SavedQuotes.instance.count, 0);
    await SavedQuotes.instance.ensureLoaded();
    expect(SavedQuotes.instance.ids, {'sound-02', 'breath-03'});

    await _pumpPage(t, UltraQuotesPage(nowOverride: day));
    expect(find.text('2 saved'), findsOneWidget);
    await SavedQuotes.instance.toggle('sound-02');
    expect((await SharedPreferences.getInstance()).getStringList(SavedQuotes.prefsKey), ['breath-03']);
    await letFontsLand(t);
  });

  testWidgets('featured copy, save and next reflection work', (t) async {
    await _pumpPage(t, UltraQuotesPage(nowOverride: day));
    final today = quoteOfDay(day);
    await t.tap(find.byKey(const ValueKey('quotes-featured-copy')));
    await _settle(t, 3);
    expect(copied, [today.text]);
    expect(find.byKey(const ValueKey('quotes-copied-pill')), findsOneWidget);
    await t.pump(const Duration(milliseconds: 1800));
    expect(find.byKey(const ValueKey('quotes-copied-pill')), findsNothing);

    await t.tap(find.byKey(const ValueKey('quotes-featured-save')));
    await _settle(t, 3);
    expect(SavedQuotes.instance.isSaved(today.id), isTrue);

    await t.tap(find.byKey(const ValueKey('quotes-next-reflection')));
    await _settle(t, 5);
    expect(find.text("Today's Reflection"), findsNothing);
    expect(find.text('Another Reflection'), findsOneWidget);
    final next = kNowssbQuotes[(quoteOfDayIndex(day) + 1) % kNowssbQuotes.length];
    expect(find.byKey(ValueKey('featured-${next.id}')), findsOneWidget);
    await letFontsLand(t);
  });

  testWidgets('tapping a quote opens the reading view, swipe moves, close returns', (t) async {
    await _pumpPage(t, UltraQuotesPage(nowOverride: day));
    final q0 = kNowssbQuotes[0];
    final card = find.byKey(ValueKey('quote-card-${q0.id}'));
    await t.scrollUntilVisible(card, 200, scrollable: find.byType(Scrollable).first);
    await _settle(t, 3);
    await t.tap(card);
    await _settle(t, 6);
    expect(find.byType(UltraQuoteFocusPage), findsOneWidget);
    expect(find.text('1 of ${kNowssbQuotes.length}'), findsOneWidget);
    await _capture(t, 'built-quotes-focus.png');

    await t.drag(find.byKey(const ValueKey('quote-focus-pager')), const Offset(-360, 0));
    await _settle(t, 6);
    expect(find.text('2 of ${kNowssbQuotes.length}'), findsOneWidget);

    await t.tap(find.byKey(const ValueKey('quote-focus-prev')));
    await _settle(t, 6);
    expect(find.text('1 of ${kNowssbQuotes.length}'), findsOneWidget);

    await t.tap(find.byKey(const ValueKey('quote-focus-next')));
    await _settle(t, 6);
    expect(find.text('2 of ${kNowssbQuotes.length}'), findsOneWidget);

    await t.tap(find.byKey(const ValueKey('quote-focus-save')));
    await _settle(t, 3);
    expect(SavedQuotes.instance.isSaved(kNowssbQuotes[1].id), isTrue);

    await t.tap(find.byKey(const ValueKey('quote-focus-copy')));
    await _settle(t, 3);
    expect(copied, [kNowssbQuotes[1].text]);

    await t.tap(find.byKey(const ValueKey('quote-focus-close')));
    await _settle(t, 6);
    expect(find.byType(UltraQuoteFocusPage), findsNothing);
    expect(find.byType(UltraQuotesPage), findsOneWidget);
    await t.pump(const Duration(milliseconds: 1800));
    await letFontsLand(t);
  });

  testWidgets('system back closes the reading view, then the Quotes page', (t) async {
    await _pumpPage(t, const UltraHome());
    final card = find.byKey(const ValueKey('ultra-quotes-card'));
    await t.scrollUntilVisible(card, 200, scrollable: find.byType(Scrollable).first);
    await t.ensureVisible(card);
    await _settle(t, 3);
    await t.tap(card);
    await _settle(t);
    await t.tap(find.byKey(const ValueKey('quotes-featured')));
    await _settle(t, 6);
    expect(find.byType(UltraQuoteFocusPage), findsOneWidget);
    await t.binding.handlePopRoute();
    await _settle(t, 6);
    expect(find.byType(UltraQuoteFocusPage), findsNothing);
    expect(find.byType(UltraQuotesPage), findsOneWidget);
    await t.binding.handlePopRoute();
    await _settle(t, 6);
    expect(find.byType(UltraQuotesPage), findsNothing);
    expect(find.byType(UltraHome), findsOneWidget);
    await letFontsLand(t);
  });

  for (final (w, h, s) in const [(360.0, 780.0, 1.0), (360.0, 780.0, 1.3), (390.0, 844.0, 1.0), (1024.0, 768.0, 1.0)]) {
    testWidgets('no overflow at ${w.toInt()}x${h.toInt()} @${s}x', (t) async {
      await _pumpPage(t, const UltraHome(), width: w, height: h, textScale: s);
      final card = find.byKey(const ValueKey('ultra-quotes-card'));
      await t.scrollUntilVisible(card, 200, scrollable: find.byType(Scrollable).first);
      await _settle(t, 3);
      expect(t.takeException(), isNull);

      await _pumpPage(t, UltraQuotesPage(nowOverride: day), width: w, height: h, textScale: s);
      expect(t.takeException(), isNull);
      await t.drag(find.byType(ListView).first, const Offset(0, -900));
      await _settle(t, 3);
      expect(t.takeException(), isNull);

      await _pumpPage(
        t,
        UltraQuoteFocusPage(quotes: [...kNowssbQuotes]..sort((a, b) => b.text.length.compareTo(a.text.length))),
        width: w,
        height: h,
        textScale: s,
      );
      expect(t.takeException(), isNull);
      await letFontsLand(t);
    });
  }
}
