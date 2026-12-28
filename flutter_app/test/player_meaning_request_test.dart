
// Player Meaning: NOTES sheet removed, Meaning / Request Meaning tabs,
// owned meaning, locked preview, prepaid Request Meaning checkout.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/models.dart';
import 'package:nowssb/screens/player_dycp_sheets.dart';
import 'package:nowssb/screens/player_meaning_tabs.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/offline_google_fonts.dart';

const _outDir = '/workspace/team-plan/shots/meaning_req';
final _shotKey = GlobalKey();

Word _word(String name, String deva, String meaning) => Word(
      key: name.toLowerCase(),
      word: name,
      deva: deva,
      translit: name,
      phonetic: 'aa-nan-da',
      meaning: meaning,
      origin: 'Sanskrit',
      benefit: '',
      tip: 'Say it slowly and let the last syllable fade.',
      mistake: '',
      mouthPos: '',
      organ: '',
      resonance: '',
      parts: const [],
      categories: const ['Daily'],
      time: 'morning',
      gender: 'all',
      img: '',
      audioMale: '',
      audioFemale: '',
      price: 0,
    );

Future<void> _loadFonts() async {
  Future<void> family(String name, List<String> files) async {
    final l = FontLoader(name);
    var any = false;
    for (final f in files) {
      final file = File(f);
      if (file.existsSync()) {
        l.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
        any = true;
      }
    }
    if (any) await l.load();
  }

  await family('Outfit', [
    for (final w in ['Light', 'Regular', 'Medium', 'SemiBold', 'Bold']) 'assets/google_fonts/Outfit-$w.ttf',
  ]);
  await family('DM Sans', [
    for (final w in ['Regular', 'Medium', 'Bold']) 'assets/google_fonts/DMSans-$w.ttf',
  ]);
  await family('Roboto', [
    for (final w in ['Regular', 'Medium', 'Bold'])
      '/home/box/flutter/bin/cache/artifacts/material_fonts/Roboto-$w.ttf',
  ]);
  await family('MaterialIcons', ['/home/box/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf']);
}

Widget _wrap(Widget child) {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData.dark(useMaterial3: true).copyWith(
      textTheme: ThemeData.dark().textTheme.apply(fontFamily: 'DM Sans'),
    ),
    builder: (context, w) => RepaintBoundary(key: _shotKey, child: w!),
    home: Scaffold(backgroundColor: Colors.black, body: child),
  );
}

Future<void> _shot(WidgetTester t, String name) async {
  await t.runAsync(() async {
    final b = _shotKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final img = await b.toImage(pixelRatio: 2.0);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    Directory(_outDir).createSync(recursive: true);
    File('$_outDir/$name').writeAsBytesSync(data!.buffer.asUint8List());
  });
}

Future<void> _frames(WidgetTester t, int n) async {
  for (var i = 0; i < n; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 80));
  }
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await setUpOfflineGoogleFonts();
    await _loadFonts();
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    PlayerMeaningTabs.debugOwned = null;
    PlayerMeaningTabs.debugPay = null;
    PlayerMeaningTabs.debugRecent = null;
  });

  tearDown(() {
    PlayerMeaningTabs.debugOwned = null;
    PlayerMeaningTabs.debugPay = null;
    PlayerMeaningTabs.debugRecent = null;
  });

  Widget sheet({bool owned = false}) => PlayerDycpMeaningSheet(
        word: owned ? _word('Earth', 'पृथ्वी', 'Joy in Sanskrit.') : _word('ANANDA', 'आनंद', 'Joy in Sanskrit.'),
        title: owned ? 'Earth' : 'ANANDA',
        onPracticeLive: () {},
        onOpenNotes: () {},
      );

  for (final size in [const Size(390, 844), const Size(360, 800)]) {
    final tag = size.width.toInt().toString();
    testWidgets('NOTES removed, owned meaning, request checkout at $tag', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      PlayerMeaningTabs.debugOwned = true;
      PlayerMeaningTabs.debugRecent = const [];
      await tester.pumpWidget(_wrap(sheet(owned: true)));
      await _frames(tester, 6);

      expect(find.byKey(const ValueKey('player-meaning-notes')), findsNothing);
      expect(find.byKey(const ValueKey('player-meaning-notes-btn')), findsNothing);
      expect(find.text('NOTES'), findsNothing);
      expect(find.textContaining('Unlock every'), findsNothing);
      expect(find.byKey(const ValueKey('player-meaning-listen')), findsOneWidget);
      expect(find.byKey(const ValueKey('player-meaning-practice')), findsOneWidget);
      expect(tester.takeException(), isNull);

      expect(find.byKey(const ValueKey('player-meaning-tab-meaning')), findsOneWidget);
      expect(find.byKey(const ValueKey('player-meaning-tab-request')), findsOneWidget);
      await tester.ensureVisible(find.byKey(const ValueKey('player-meaning-owned')));
      await tester.pump();
      expect(find.byKey(const ValueKey('player-meaning-owned')), findsOneWidget);
      expect(find.byKey(const ValueKey('player-meaning-text')), findsOneWidget);
      expect(find.text('Joy in Sanskrit.'), findsNothing);
      expect(find.textContaining('solid ground'), findsWidgets);
      expect(find.text('ORIGIN'), findsOneWidget);
      expect(find.byKey(const ValueKey('player-meaning-locked')), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.drag(find.byType(SingleChildScrollView).first, const Offset(0, -260));
      await _frames(tester, 4);
      if (tag == '390') await _shot(tester, 'meaning_tab_owned_390.png');

      await tester.ensureVisible(find.byKey(const ValueKey('player-meaning-tab-request')));
      await tester.tap(find.byKey(const ValueKey('player-meaning-tab-request')));
      await _frames(tester, 4);
      expect(find.byKey(const ValueKey('player-meaning-request-word')), findsOneWidget);
      expect(find.text('PREPAID ORDER ONLY'), findsOneWidget);
      expect(find.text('Pay now'), findsOneWidget);
      expect(find.textContaining('Google Play'), findsNothing);
      expect(find.textContaining('Buy on'), findsNothing);
      expect(find.text('Delivered'), findsNothing);
      expect(find.text('No meaning requests yet.'), findsOneWidget);
      final field = tester.widget<TextField>(find.byKey(const ValueKey('player-meaning-request-word')));
      expect(field.controller!.text, 'Earth');
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.byKey(const ValueKey('player-meaning-request-pay')));
      await _frames(tester, 3);
      await _shot(tester, 'request_meaning_tab_$tag.png');

      Map<String, dynamic>? sent;
      PlayerMeaningTabs.debugPay = (c) async {
        sent = c;
        return {'ok': true, 'orderId': 'GPA.1', 'checkout': {'checkoutId': 'ck_1', 'payINR': 99}};
      };
      await tester.enterText(find.byKey(const ValueKey('player-meaning-request-notes')), 'Hindi please');
      await tester.ensureVisible(find.byKey(const ValueKey('player-meaning-request-pay')));
      await tester.tap(find.byKey(const ValueKey('player-meaning-request-pay')));
      await _frames(tester, 4);
      expect(sent, {'kind': 'meaningRequest', 'word': 'Earth', 'notes': 'Hindi please'});
      expect(find.byKey(const ValueKey('player-meaning-request-confirmed')), findsOneWidget);
      expect(find.text('Paid · Sent to admin'), findsOneWidget);
      expect(tester.takeException(), isNull);
      if (tag == '390') await _shot(tester, 'request_meaning_paid_390.png');
    });

    testWidgets('unowned meaning shows locked preview that jumps to request at $tag', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      PlayerMeaningTabs.debugOwned = false;
      await tester.pumpWidget(_wrap(sheet()));
      await _frames(tester, 6);
      await tester.ensureVisible(find.byKey(const ValueKey('player-meaning-locked')));
      await tester.pump();
      expect(find.byKey(const ValueKey('player-meaning-locked')), findsOneWidget);
      expect(find.byKey(const ValueKey('player-meaning-owned')), findsNothing);
      expect(find.text('Joy in Sanskrit.'), findsNothing);
      expect(find.text('A word to listen to and say.'), findsNothing);
      expect(find.byKey(const ValueKey('player-meaning-text')), findsNothing);
      expect(find.text("You don't have the meaning for ANANDA yet."), findsOneWidget);
      expect(find.text('No meaning requests yet.'), findsNothing);
      expect(tester.takeException(), isNull);
      if (tag == '390') {
        await tester.drag(find.byType(SingleChildScrollView).first, const Offset(0, -300));
        await _frames(tester, 4);
        await _shot(tester, 'meaning_tab_locked_390.png');
      }
      await tester.ensureVisible(find.byKey(const ValueKey('player-meaning-goto-request')));
      await tester.tap(find.byKey(const ValueKey('player-meaning-goto-request')));
      await _frames(tester, 4);
      expect(find.byKey(const ValueKey('player-meaning-request-pay')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  test('player no longer builds the NOTES sheet', () {
    final src = File('lib/screens/practice_player.dart').readAsStringSync();
    expect(src.contains('builder: (sheetContext) => _PracticeNotesSheet('), isFalse);
  });
}
