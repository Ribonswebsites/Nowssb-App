// Ribon, Dec 21 2026: the Marathi word मनात (MANAAT) with his three edited
// stage recordings: Stage 1 त्मनात, Stage 2 त्मन्नात, Stage 3 म्ळनामा.
//
// flutter test test/word_manaat_test.dart --dart-define=WP_SHOTS=/workspace/team-plan/shots/add_word_manaat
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
import 'package:nowssb/data/word_origin.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/sound_library.dart';
import 'package:nowssb/widgets/faint_film.dart';

import 'fake_video_platform.dart';
import 'support/home_render.dart';
import 'support/test_fonts.dart';

const _out = String.fromEnvironment('WP_SHOTS');
const _stages = ['त्मनात', 'त्मन्नात', 'म्ळनामा'];

Map<String, dynamic> _item() {
  final d = jsonDecode(File('assets/content/client_words.json').readAsStringSync()) as Map<String, dynamic>;
  return (d['items'] as List).cast<Map<String, dynamic>>().firstWhere((i) => i['key'] == 'manat');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({'nwsb_terms_hub': '1'});

  test('MANAAT is bundled with its three stage spellings', () {
    final m = _item();
    expect(m['word'], 'MANAT');
    expect(m['deva'], 'मनात');
    final stages = (m['stages'] as List).cast<Map<String, dynamic>>();
    final practice = ((m['practice'] as Map)['stages'] as List).cast<Map<String, dynamic>>();
    expect(stages.map((s) => s['title']), ['Stage 1', 'Stage 2', 'Stage 3']);
    expect(stages.map((s) => s['deva']), _stages);
    expect(practice.map((s) => s['deva']), _stages);
    for (var i = 0; i < 3; i++) {
      final n = i + 1;
      expect(stages[i]['audio'], 'asset:assets/words/manaat/manaat_stage${n}_music.m4a');
      expect(practice[i]['audio'], 'assets/words/manaat/manaat_stage${n}_clean.m4a');
      expect(practice[i]['reference'], 'assets/words/manaat/manaat_stage${n}_ref_clean.wav');
      expect((practice[i]['akshara'] as List).length, 3);
    }
  });

  test('every MANAAT recording (clean, ref and all six music beds) is a real file', () {
    expect(File('pubspec.yaml').readAsStringSync(), isNot(contains('- assets/words/manaat/')));
    for (var n = 1; n <= 3; n++) {
      for (final s in ['clean.m4a', 'ref.wav', 'ref_clean.wav', 'music.m4a', 'music2.m4a', 'music3.m4a', 'music4.m4a', 'music5.m4a', 'music6.m4a']) {
        final f = File('assets/words/manaat/manaat_stage${n}_$s');
        expect(f.existsSync(), isTrue, reason: f.path);
        expect(f.lengthSync(), greaterThan(8000), reason: f.path);
      }
    }
  });

  test('MANAT comes from Azerbaijan, in Azerbaijani', () {
    final o = wordOriginFor('MANAT', 'Azerbaijani');
    expect(o.country, 'Azerbaijan');
    expect(o.capital, 'Baku');
    expect(o.currency, 'Azerbaijani Manat (AZN)');
    expect(o.language, 'Azerbaijani');
  });

  final key = GlobalKey();
  testWidgets('Library shows MANAAT', (t) async {
    await setUpHomeRender();
    await loadRoboto();
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('flutter_tts'), (c) async => 1);
    addTearDown(VideoPool.instance.debugDropAll);
    t.view.physicalSize = const Size(390 * 2, 1600 * 2);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    final prev = FlutterError.onError;
    FlutterError.onError = (d) => prev?.call(d);
    addTearDown(() => FlutterError.onError = prev);
    await t.runAsync(() async {
      await ContentStore.instance.start().timeout(const Duration(seconds: 5), onTimeout: () {});
    });
    final w = ContentStore.instance.library.where((w) => w.word.toUpperCase() == 'MANAT').toList();
    expect(w, isNotEmpty);
    expect(w.first.stages.length, 3);
    await t.runAsync(() => PlaybackSession.instance.start(words: w, title: 'MANAT', autoplay: false));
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
    expect(find.text('MANAT'), findsWidgets);
    if (_out.isNotEmpty) {
      final ro = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await t.runAsync(() async {
        final img = await ro.toImage(pixelRatio: 2);
        final b = await img.toByteData(format: ui.ImageByteFormat.png);
        File('$_out/library_manaat.png')
          ..createSync(recursive: true)
          ..writeAsBytesSync(b!.buffer.asUint8List());
      });
    }
  });
}
