// QA watcher follow-ups (Dec 9): home Trending "Play all" queues every
// trending word, Trending uses the Sound Library's Trending order, and the
// panel has an empty state. Shots go to $NWSB_SHOTS/qa9.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/content.dart';
import 'package:nowssb/data/models.dart';
import 'package:nowssb/data/practice_progress.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/data/trending_words.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/home_fashion.dart';
import 'package:nowssb/screens/home_library_sections.dart';
import 'package:nowssb/screens/home_normal.dart';
import 'package:nowssb/screens/practice_player.dart';
import 'package:nowssb/shell/nav_shell.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';
import 'support/shot_dir.dart';

final _out = shotDir('qa9');
final _key = GlobalKey();

Future<void> _settle(WidgetTester t, [int n = 12]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
  await t.runAsync(() => Future.delayed(const Duration(milliseconds: 40)));
  await t.pump(const Duration(milliseconds: 50));
}

void _drain(WidgetTester t) {
  for (var i = 0; i < 40; i++) {
    if (t.takeException() == null) break;
  }
}

Future<void> _shot(WidgetTester t, String name) async {
  try {
    await precacheAll(t);
  } catch (_) {}
  await t.pump(const Duration(milliseconds: 100));
  final ro = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await ro.toImage(pixelRatio: 2);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Widget _host(Widget home, {Color bg = Colors.black}) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: 'DM Sans', brightness: Brightness.dark),
      home: MediaQuery(
        data: const MediaQueryData(size: Size(390, 844)),
        child: RepaintBoundary(key: _key, child: Scaffold(backgroundColor: bg, body: home)),
      ),
    );

void _size(WidgetTester t, {double w = 390, double h = 844}) {
  t.view.physicalSize = Size(w * 2, h * 2);
  t.view.devicePixelRatio = 2;
  addTearDown(t.view.reset);
}

void main() {
  setUpAll(() async {
    await setUpHomeRender();
    await setUpOfflineGoogleFonts();
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
    final prev = FlutterError.onError;
    FlutterError.onError = (d) {
      final s = d.exceptionAsString();
      if (s.contains('HttpException') || s.contains('statusCode')) return;
      prev?.call(d);
    };
  });
  setUp(() {
    SharedPreferences.setMockInitialValues({'nwsb_terms_hub': '1'});
    ContentStore.instance.debugSetClientWords(
        (jsonDecode(File('assets/content/client_words.json').readAsStringSync()) as Map)['items'] as List);
  });

  test('Trending order: practised words first (most practised), else library back to front', () {
    final all = [for (var i = 0; i < 5; i++) Word.from({'key': 'w$i', 'word': 'W$i'})!];
    expect(trendingWords(all, <String, int>{}).map((w) => w.word), ['W4', 'W3', 'W2', 'W1', 'W0']);
    expect(trendingWords(all, {'W1': 1, 'W3': 5}).map((w) => w.word).take(2), ['W4', 'W3'],
        reason: 'fewer than three practised: back to front');
    expect(trendingWords(all, {'W1': 1, 'W3': 5, 'W0': 2}).map((w) => w.word), ['W3', 'W0', 'W1']);
  });

  testWidgets('Home Play all queues every Trending word in the Library Trending order', (t) async {
    _size(t, h: 1600);
    await t.pumpWidget(_host(const SingleChildScrollView(child: HomeLibrarySections())));
    await _settle(t, 8);
    _drain(t);
    final expected = trendingWords(ContentStore.instance.library).take(12).map((w) => w.word).toList();
    expect(expected.length, greaterThan(1));
    await t.tap(find.text('Play all'));
    await _settle(t, 10);
    _drain(t);
    final player = t.widget<PracticePlayerScreen>(find.byType(PracticePlayerScreen));
    expect(player.words.map((w) => w.word).toList(), expected);
  });

  testWidgets('Home panel empty state when there are no words', (t) async {
    ContentStore.instance.debugSetLibrary(const []);
    _size(t, h: 500);
    await t.pumpWidget(_host(const SingleChildScrollView(child: HomeLibrarySections()), bg: const Color(0xFFF0F2F7)));
    await _settle(t, 6);
    _drain(t);
    expect(ContentStore.instance.library, isEmpty);
    expect(find.byKey(const ValueKey('home-library-empty')), findsOneWidget);
    expect(find.text('No words here yet. New words will show up here soon.'), findsOneWidget);
    expect(find.text('Play all'), findsNothing);
    await _shot(t, 'empty-state');
  });

  for (final fashion in [false, true]) {
    testWidgets('${fashion ? 'Fashion' : 'Normal'} home with the Library panel', (t) async {
      await Settings.instance.load();
      await Settings.instance.setFashionPlus(false);
      _size(t, h: 844);
      await t.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(fontFamily: 'DM Sans', brightness: Brightness.dark),
        home: RepaintBoundary(key: _key, child: NavScope(go: (_) {}, child: fashion ? const HomeFashion() : const HomeNormal())),
      ));
      await _settle(t, 8);
      _drain(t);
      final list = find.byType(Scrollable).first;
      final target = find.byKey(const ValueKey('home-library-sections'));
      await t.scrollUntilVisible(target, 600, scrollable: list, maxScrolls: 80);
      await _settle(t, 4);
      _drain(t);
      expect(target, findsOneWidget);
      await _shot(t, fashion ? 'home-fashion' : 'home-normal');
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 11));
      _drain(t);
    });
  }
}
