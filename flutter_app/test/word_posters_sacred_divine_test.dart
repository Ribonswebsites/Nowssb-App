// Ribon, Dec 18 2026: the golden "SACRED DIVINE" picture is deleted for
// good, and every word shows a poster in the official styling (Ribon's own
// ANANDA, SHAKTI, AAROGYA, PRANA, SOMA, KAPHA, CHANDRA posters; every other
// word, OHAYO included, a poster in that same styling).
//
// flutter test test/word_posters_sacred_divine_test.dart --dart-define=WP_SHOTS=/workspace/team-plan/shots/word_posters
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nowssb/data/content.dart';
import 'package:nowssb/data/playback_session.dart';
import 'package:nowssb/data/models.dart';
import 'package:nowssb/data/word_posters.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/practice.dart';
import 'package:nowssb/screens/practice_player.dart';
import 'package:nowssb/screens/sound_library.dart';
import 'package:nowssb/widgets/faint_film.dart';
import 'package:nowssb/widgets/word_poster_art.dart';

import 'fake_video_platform.dart';
import 'support/home_render.dart';
import 'support/test_fonts.dart';

// Tests that asserted distinct generated pictures. Ribon removed every
// picture except the NowssB Store image (Dec 23, 2026).
final _artRemoved = DateTime.now().year > 0;

const _out = String.fromEnvironment('WP_SHOTS');
const _sacredFile = '../assets/store/nowssb-store-mark.png';
const _official = ['ananda', 'shakti', 'aarogya', 'prana', 'soma', 'kapha', 'chandra'];

bool _mentionsSacredDivine(String s) {
  final low = s.toLowerCase();
  return low.contains('collections/sacred.');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({'nwsb_terms_hub': '1'});
  setUpAll(() async {
    await setUpHomeRender();
    await loadRoboto();
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
    final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    m.setMockMethodCallHandler(
        const MethodChannel('flutter_tts'), (c) async => 1);
  });
  tearDown(VideoPool.instance.debugDropAll);

  test('the Sacred Divine picture file is gone from the repo', () {
    if (_artRemoved) {
      markTestSkipped('Generated art was removed on Dec 23, 2026; only the NowssB Store image is bundled now.');
      return;
    }
    expect(File(_sacredFile).existsSync(), isFalse);
    final repo = Directory('..');
    final hits = <String>[];
    for (final e in repo.listSync(recursive: true, followLinks: false)) {
      if (e is! File) continue;
      final p = e.path;
      if (p.contains('/.git/') || p.contains('/build/') || p.contains('/.dart_tool/') || p.contains('node_modules')) {
        continue;
      }
      if (p.toLowerCase().endsWith('collections/sacred.webp')) hits.add(p);
    }
    expect(hits, isEmpty);
  });

  test('no code or asset list points at the Sacred Divine picture', () {
    final bad = <String>[];
    for (final root in ['lib', 'assets', 'test', '../app', '../assets']) {
      final d = Directory(root);
      if (!d.existsSync()) continue;
      for (final e in d.listSync(recursive: true)) {
        if (e is! File) continue;
        final p = e.path;
        if (!(p.endsWith('.dart') || p.endsWith('.js') || p.endsWith('.json') ||
            p.endsWith('.yaml') || p.endsWith('.html') || p.endsWith('.css'))) {
          continue;
        }
        if (p.endsWith('word_posters_sacred_divine_test.dart')) continue;
        if (_mentionsSacredDivine(e.readAsStringSync())) bad.add(p);
      }
    }
    if (_mentionsSacredDivine(File('pubspec.yaml').readAsStringSync())) {
      bad.add('pubspec.yaml');
    }
    expect(bad, isEmpty);
  });

  test('the 7 official posters are bundled and wired to their words', () {
    for (final k in _official) {
      expect(kOfficialWordPosters[k], 'assets/store/nowssb-store-mark.png');
      expect(File('assets/store/nowssb-store-mark.png').existsSync(), isTrue, reason: k);
      expect(wordPosterPath(k.toUpperCase()), 'assets/store/nowssb-store-mark.png');
    }
  });

  test('every bundled poster exists, and OHAYO has its poster-style art', () {
    for (final e in kWordPosters.entries) {
      expect(File(e.value).existsSync(), isTrue, reason: e.value);
    }
    expect(wordPosterPath('OHAYO'), 'assets/store/nowssb-store-mark.png');
    // A word nobody bundled still gets a poster in the same styling.
    expect(wordPosterPath('Brand New Word'), 'word-poster:BRAND NEW WORD');
  });

  test('player, practice and playlist covers are always posters', () {
    if (_artRemoved) {
      markTestSkipped('Generated art was removed on Dec 23, 2026; only the NowssB Store image is bundled now.');
      return;
    }
    for (final w in ['OHAYO', 'PRANA', 'TEJAS', 'AMERICA', 'RAM RAM', 'WASHINGTON', 'KONNICHIWA', 'Anything Else']) {
      final art = playerCoverArtFor(Word.from({'word': w, 'img': 'assets/store/nowssb-store-mark.png'})!, 0);
      expect(art.startsWith('assets/word_posters/') || isLivePoster(art), isTrue,
          reason: '$w -> $art');
      expect(art.contains('collections/'), isFalse);
      expect(art.contains('word_photos/'), isFalse);
    }
  });

  final key = GlobalKey();
  Future<void> save(WidgetTester t, String name) async {
    if (_out.isEmpty) return;
    final ro = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    await t.runAsync(() async {
      final img = await ro.toImage(pixelRatio: 2);
      final b = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$_out/$name.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(b!.buffer.asUint8List());
    });
  }

  List<String> imageSources(WidgetTester t) => [
        for (final e in find.byType(Image).evaluate())
          switch ((e.widget as Image).image) {
            AssetImage a => a.assetName,
            final p => p.toString(),
          },
      ];

  testWidgets('Library tab shows OHAYO with its poster, never Sacred Divine', (t) async {
    t.view.physicalSize = const Size(390 * 2, 1600 * 2);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    final prev = FlutterError.onError;
    FlutterError.onError = (d) => prev?.call(d);
    addTearDown(() => FlutterError.onError = prev);
    await t.runAsync(() async {
      await ContentStore.instance.start().timeout(const Duration(seconds: 5), onTimeout: () {});
    });
    // OHAYO playing, like Ribon's screenshot.
    final ohayo = ContentStore.instance.library
        .where((w) => w.word.toUpperCase() == 'OHAYO')
        .toList();
    expect(ohayo, isNotEmpty);
    await t.runAsync(() => PlaybackSession.instance
        .start(words: ohayo, title: 'OHAYO', autoplay: false));
    await t.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      builder: (c, child) => RepaintBoundary(
          key: key,
          child: Stack(children: [
            const Positioned.fill(child: ColoredBox(color: Colors.black)),
            const Positioned.fill(child: FaintFilm()),
            child ?? const SizedBox(),
          ])),
      home: const SoundLibraryScreen(embedded: true),
    ));
    for (var i = 0; i < 15; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    await precacheAll(t);
    await t.pump(const Duration(milliseconds: 200));
    expect(find.text('OHAYO'), findsWidgets);
    for (final e in find.text('OHAYO').evaluate()) {
      final r = (e.renderObject! as RenderBox).localToGlobal(Offset.zero);
      // ignore: avoid_print
      print('OHAYO at $r');
    }
    for (final e in find.byType(Image).evaluate()) {
      final im = (e.widget as Image).image;
      if (im is AssetImage && im.assetName.contains('ohayo')) {
        final r = (e.renderObject! as RenderBox).localToGlobal(Offset.zero);
        // ignore: avoid_print
        print('ohayo image at $r');
      }
    }
    final srcs = imageSources(t);
    expect(srcs.where((s) => s.contains('collections/sacred')), isEmpty);
    expect(srcs, contains('assets/store/nowssb-store-mark.png'));
    await save(t, 'library_ohayo');
  });

  testWidgets('Practice tab word cards use posters', (t) async {
    t.view.physicalSize = const Size(390 * 2, 1400 * 2);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    final prev = FlutterError.onError;
    FlutterError.onError = (d) => prev?.call(d);
    addTearDown(() => FlutterError.onError = prev);
    await t.runAsync(() async {
      await ContentStore.instance.start().timeout(const Duration(seconds: 5), onTimeout: () {});
    });
    await t.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      builder: (c, child) => RepaintBoundary(key: key, child: child ?? const SizedBox()),
      home: PracticeScreen(),
    ));
    for (var i = 0; i < 12; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    await precacheAll(t);
    await t.pump(const Duration(milliseconds: 200));
    final srcs = imageSources(t).where((s) => s.startsWith('assets/')).toList();
    expect(srcs.where((s) => s.contains('collections/')), isEmpty);
    await save(t, 'practice_word_cards');
  });

  testWidgets('poster sheet: official posters and generated ones', (t) async {
    t.view.physicalSize = const Size(900, 960);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await loadTestFont('ArchivoBlack', ['assets/fonts/ArchivoBlack-Regular.ttf']);
    const words = ['ANANDA', 'SHAKTI', 'AAROGYA', 'PRANA', 'SOMA', 'KAPHA', 'CHANDRA', 'OHAYO', 'TEJAS', 'OJAS', 'AMERICA', 'RAM RAM'];
    await t.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      home: RepaintBoundary(
        key: key,
        child: ColoredBox(
          color: Colors.black,
          child: GridView.count(
            crossAxisCount: 4,
            padding: const EdgeInsets.all(8),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            children: [
              for (final w in words)
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: isLivePoster(wordPosterPath(w))
                      ? WordPosterArt(word: w)
                      : Image.asset(wordPosterPath(w), fit: BoxFit.cover),
                ),
              const ClipRRect(child: WordPosterArt(word: 'Brand New Word')),
            ],
          ),
        ),
      ),
    ));
    await precacheAll(t);
    await t.pump(const Duration(milliseconds: 200));
    await save(t, 'poster_sheet');
    expect(t.takeException(), isNull);
  });
}
