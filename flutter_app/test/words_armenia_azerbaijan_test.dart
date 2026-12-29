import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nowssb/data/content.dart';
import 'package:nowssb/data/playback_session.dart';
import 'package:nowssb/data/store_catalog.dart';
import 'package:nowssb/data/store_categories.dart';
import 'package:nowssb/data/word_origin.dart';
import 'package:nowssb/data/word_voice.dart';
import 'package:nowssb/features/stage_practice/akshara_karaoke.dart';
import 'package:nowssb/features/stage_practice/stage_pack.dart';
import 'package:nowssb/features/stage_practice/other_words.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/pronunciation/shabda/audio_io.dart';
import 'package:nowssb/pronunciation/shabda/shabda_practice.dart';
import 'package:nowssb/pronunciation/shabda/shabda_features.dart';
import 'package:nowssb/screens/sound_library.dart';
import 'package:nowssb/widgets/word_poster_art.dart';
import 'package:flutter/services.dart';

import 'fake_video_platform.dart';
import 'support/home_render.dart';
import 'support/test_fonts.dart';

const _expected = <String, List<String>>{
  'armenia': ['ळार्मेनीया', 'ळ्ळार्मेनिया'],
  'azerbaijan': ['ळझरबैजान', 'ळ्ळझरबैजान', 'ळझ्झरबैजान'],
  'bahrain': ['ब्ळहरिन', 'ब्ळ्ळहरिन', 'ब्ळहळिन'],
  'manama': ['त्मनामा', 'त्म्ळनामा', 'म्ळन्ळामा'],
  'baku': ['ब्ळाकु', 'ब्ळ्ळाकु', 'ब्ळाक्ळु'],
};

List<Map<String, dynamic>> _items() {
  final d =
      jsonDecode(File('assets/content/client_words.json').readAsStringSync())
          as Map;
  return (d['items'] as List).cast<Map<String, dynamic>>();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await setUpHomeRender();
    await loadRoboto();
    SharedPreferences.setMockInitialValues({
      'nwsb_terms_hub': '1',
      'nwsb_terms_word': '1',
      'nwsb_terms_meaning': '1'
    });
    ContentStore.recordedWordsOnly = true;
    await ContentStore.instance
        .start()
        .timeout(const Duration(seconds: 5), onTimeout: () {});
  });
  tearDownAll(() {
    ContentStore.recordedWordsOnly = false;
  });

  test('Armenia and Azerbaijan are Countries words in the library and Store',
      () {
    final lib = ContentStore.instance.library;
    final store = wordStoreEntries();
    for (final key in _expected.keys) {
      final matches = lib.where((w) => w.key == key).toList();
      expect(matches, hasLength(1), reason: key);
      final w = matches.single;
      expect(w.word, key.toUpperCase());
      expect(
          w.deva,
          {
            'armenia': 'आर्मेनिया',
            'azerbaijan': 'अझरबैजान',
            'baku': 'बाकु',
            'bahrain': 'बहरिन',
            'manama': 'मनामा'
          }[key]);
      expect(w.price, 99);
      expect(WordVoice.hasVoice(w), isTrue);
      expect(WordVoice.isBundled(w), isTrue);
      expect(storeCategoryOf(w.word), key == 'baku' || key == 'manama' ? 'Capitals' : 'Countries');
      expect(store.where((e) => e.word.toLowerCase() == key), hasLength(1));
      expect(wordOriginFor(w.word, w.origin).capital,
          {'armenia': 'Yerevan', 'bahrain': 'Manama', 'manama': 'Manama'}[key] ?? 'Baku');
    }
    final manat = lib.singleWhere((w) => w.key == 'manat');
    expect(storeCategoryOf(manat.word), 'Currencies');
    expect(manat.audio, 'asset:assets/words/manaat/manaat_stage1_music.m4a');
  });

  test(
      'every new stage has its exact spelling, client audio, reference and karaoke',
      () {
    for (final entry in _expected.entries) {
      final key = entry.key;
      final pack = StagePack.forKey(key)!;
      expect(pack.stages.map((s) => s.number),
          [for (var i = 1; i <= entry.value.length; i++) i]);
      expect(
          pack.comingSoon,
          key == 'armenia'
              ? [3]
              : key == 'manama'
                  ? isEmpty
                  : isEmpty);
      if (key == 'manama') {
        final w = _items().singleWhere((w) => w['key'] == 'manama');
        expect(w['meaning'], 'The capital of Bahrain.');
      }
      for (var i = 0; i < pack.stages.length; i++) {
        final s = pack.stages[i];
        final base = 'assets/words/$key/${key}_stage${i + 1}';
        expect(s.title, 'Stage ${i + 1}');
        expect(s.deva, entry.value[i]);
        expect(s.audio, '${base}_clean.m4a');
        expect(s.music, '${base}_music.m4a');
        expect(s.reference, '${base}_ref_clean.wav');
        expect(hasKaraoke(s, pack.deva), isTrue);
        expect(s.akshara.length, devaAksharas(s.deva).length);
        expect(s.akshara.first.first, greaterThanOrEqualTo(0));
        expect(s.akshara.last.last, lessThanOrEqualTo(s.seconds + .05));
        for (final suffix in [
          'clean.m4a',
          'ref_clean.wav',
          'music.m4a',
          'music2.m4a',
          'music3.m4a',
          'music4.m4a',
          'music5.m4a',
          'music6.m4a'
        ]) {
          final path = '${base}_$suffix';
          final f = File(path);
          expect(f.existsSync(), isTrue, reason: path);
          expect(f.lengthSync(), greaterThan(4000), reason: path);
        }
      }
    }
  });

  test('new stages score the client voice high and different words low',
      () async {
    final refBytes = <String, dynamic>{};
    for (final it in _items()) {
      final key = it['key'] as String;

      for (final st in (it['practice']['stages'] as List)) {
        refBytes['$key${st['stage']}'] = referenceFeatures(
            File(st['reference'] as String).readAsBytesSync());
      }
    }
    for (final entry in _expected.entries) {
      for (var n = 1; n <= entry.value.length; n++) {
        final id = '${entry.key}$n';
        final ref = refBytes[id];
        final path =
            'assets/words/${entry.key}/${entry.key}_stage${n}_ref_clean.wav';
        final others = await OtherWordRecordings.instance.forWord(entry.key);
        int score(List<int> bytes) {
          final r = assessTakeBytes(ref, Uint8List.fromList(bytes),
              stage: n, otherWords: others);
          return r.scored ? r.overall : 0;
        }

        final self = score(File(path).readAsBytesSync());
        final different = <String, int>{
          for (final a in ['america', 'washington', 'ohayo'])
            a: score(File('assets/words/$a/${a}_stage1_ref_clean.wav')
                .readAsBytesSync()),
          if (entry.key == 'armenia')
            'azerbaijan': score(
                File('assets/words/azerbaijan/azerbaijan_stage1_ref_clean.wav')
                    .readAsBytesSync())
          else
            'armenia': score(
                File('assets/words/armenia/armenia_stage1_ref_clean.wav')
                    .readAsBytesSync()),
        };
        // ignore: avoid_print
        print('SCORE $id self=$self different=$different');
        expect(self, greaterThanOrEqualTo(98), reason: id);
        for (final d in different.entries) {
          expect(d.value, lessThan(45), reason: '$id vs ${d.key}');
        }
      }
    }
    expect(
        wavTo16k(File('assets/words/armenia/armenia_stage1_ref_clean.wav')
            .readAsBytesSync()),
        isNotEmpty);
  });

  for (final key in _expected.keys) {
    testWidgets('Sound Library shows $key with Store photo artwork', (t) async {
      FakeVideoPlatform();
      VideoPool.debugDeadlines = false;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
              const MethodChannel('flutter_tts'), (c) async => 1);
      addTearDown(VideoPool.instance.debugDropAll);
      t.view.physicalSize = const Size(390, 1600);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final w = ContentStore.instance.library.singleWhere((w) => w.key == key);
      await t.runAsync(() => PlaybackSession.instance
          .start(words: [w], title: w.word, autoplay: false));
      await t.pumpWidget(
          const MaterialApp(home: SoundLibraryScreen(embedded: true)));
      for (var i = 0; i < 15; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
      await t.enterText(find.byKey(const ValueKey('library-search')), w.deva);
      for (var i = 0; i < 5; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
      final texts = t
          .widgetList<RichText>(find.byType(RichText))
          .map((r) => r.text.toPlainText().toLowerCase())
          .toList();
      expect(texts.any((s) => s.contains(key) || s.contains(w.deva)), isTrue,
          reason: texts.join(' | '));
      await t.pumpWidget(MaterialApp(
          home: Center(
              child: SizedBox(
                  width: 180,
                  height: 220,
                  child: WordPosterArt(word: w.word)))));
      await t.pump();
      expect(find.byType(StoreWordCardArt), findsOneWidget);
      final images =
          t.widgetList<Image>(find.byType(Image)).map((i) => i.image).toList();
      expect(
          images.any((i) =>
              i is AssetImage &&
              i.assetName.startsWith('assets/store_bg/store-mood-')),
          isTrue);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });
  }

  test('existing MANAT keeps male recordings and adds female stages 1 and 2',
      () async {
    final items = _items();
    final raw = items.singleWhere((w) => w['key'] == 'manat');
    final turk = items.singleWhere((w) => w['key'] == 'turkmenistan_manat');
    expect(turk['audioFemale'], '');
    expect(jsonEncode(turk), isNot(contains('female_')));

    final w =
        ContentStore.instance.library.singleWhere((w) => w.key == 'manat');
    expect(w.gender, 'both');
    expect(w.audio, 'asset:assets/words/manaat/manaat_stage1_music.m4a');
    expect(w.voice, w.audio);
    expect(w.audioMale, w.audio);
    expect(w.audioFemale,
        'asset:assets/words/manaat/manaat_stage1_female_music.m4a');

    final pack = StagePack.forKey('manat')!;
    expect(pack.stages, hasLength(3));
    final practice = (raw['practice']['stages'] as List).cast<Map>();
    expect(practice[2].containsKey('voices'), isFalse);
    final others = await OtherWordRecordings.instance.forWord('manat');

    for (var i = 0; i < 2; i++) {
      final n = i + 1;
      final base = 'assets/words/manaat/manaat_stage$n';
      final voices = practice[i]['voices'] as Map;
      final male = voices['M'] as Map;
      final female = voices['F'] as Map;
      expect(practice[i]['deva'], ['त्मनात', 'त्मन्नात'][i]);
      expect(pack.stages[i].audio, '${base}_clean.m4a');
      expect(pack.stages[i].reference, male['reference']);
      expect(female['audio'], '${base}_female_clean.m4a');
      for (final suffix in [
        'clean.m4a',
        'ref_clean.wav',
        'music.m4a',
        'music2.m4a',
        'music3.m4a',
        'music4.m4a',
        'music5.m4a',
        'music6.m4a'
      ]) {
        final f = File('${base}_female_$suffix');
        expect(f.existsSync(), isTrue, reason: f.path);
        expect(f.lengthSync(), greaterThan(4000), reason: f.path);
      }
      final times = female['akshara'] as List;
      expect(times,
          hasLength(devaAksharas(practice[i]['deva'] as String).length));
      var last = 0.0;
      for (final t in times.cast<List>()) {
        expect((t[0] as num).toDouble(), greaterThanOrEqualTo(last));
        expect((t[1] as num) > (t[0] as num), isTrue);
        last = (t[1] as num).toDouble();
      }
      expect(last, lessThanOrEqualTo((female['seconds'] as num).toDouble()));

      for (final gender in ['M', 'F']) {
        final voice = voices[gender] as Map;
        final bytes = File(voice['reference'] as String).readAsBytesSync();
        final ref = referenceFeatures(bytes);
        int score(List<int> take) {
          final r = assessTakeBytes(ref, Uint8List.fromList(take),
              stage: n, otherWords: others);
          return r.scored ? r.overall : 0;
        }

        final self = score(bytes);
        final different = score(
            File('assets/words/america/america_stage1_ref_clean.wav')
                .readAsBytesSync());
        // ignore: avoid_print
        print('MANAT SCORE stage$n $gender self=$self different=$different');
        expect(self, greaterThanOrEqualTo(98));
        expect(different, lessThan(45));
      }
    }
  });
}
