import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/word_origin.dart';
import 'package:nowssb/data/word_posters.dart';

void main() {
  test('all 56 shipped words in client_words.json have valid stages and audio files kept out of the APK', () {
    final doc = jsonDecode(File('assets/content/client_words.json').readAsStringSync()) as Map<String, dynamic>;
    final items = (doc['items'] as List).cast<Map<String, dynamic>>();
    expect(items.length, 56);

    final pubspec = File('pubspec.yaml').readAsStringSync();
    var totalStages = 0;

    for (final it in items) {
      final key = it['key'] as String;
      final stages = (it['stages'] as List).cast<Map<String, dynamic>>();
      final practice = it['practice'] as Map<String, dynamic>;
      final pStages = (practice['stages'] as List).cast<Map<String, dynamic>>();
      expect(stages, isNotEmpty, reason: '$key has no stages');
      expect(pStages.length, stages.length, reason: '$key stage count mismatch');

      final firstClean = pStages.first['audio'] as String;
      final dir = firstClean.substring(0, firstClean.lastIndexOf('/') + 1);
      expect(pubspec, isNot(contains('- $dir')), reason: '$dir must stay out of the APK; word audio streams from Cloudflare R2');

      for (var i = 0; i < pStages.length; i++) {
        final st = pStages[i];
        final sn = st['stage'];
        final clean = st['audio'] as String;
        final music = st['music'] as String;
        final ref = st['reference'] as String;
        expect((st['deva'] as String).trim(), isNotEmpty, reason: '$key stage $sn empty deva');
        expect((st['akshara'] as List), isNotEmpty, reason: '$key stage $sn empty akshara');

        for (final path in [
          clean,
          ref,
          music,
          music.replaceFirst('_music.m4a', '_music2.m4a'),
          music.replaceFirst('_music.m4a', '_music3.m4a'),
          music.replaceFirst('_music.m4a', '_music4.m4a'),
          music.replaceFirst('_music.m4a', '_music5.m4a'),
          music.replaceFirst('_music.m4a', '_music6.m4a'),
        ]) {
          final f = File(path);
          expect(f.existsSync(), isTrue, reason: 'Missing audio asset: $path');
          expect(f.lengthSync(), greaterThan(4000), reason: 'Audio asset too small: $path');
        }
        totalStages++;
      }
    }
    expect(totalStages, 173);
  });

  test('wordOriginFor resolves newly added countries cleanly', () {
    expect(wordOriginFor('OBRIGADO', 'Portuguese').country, 'Portugal');
    expect(wordOriginFor('NÎ HÂO', 'Chinese').country, 'China');
    expect(wordOriginFor('DANKIE', 'Afrikaans').country, 'South Africa');
    expect(wordOriginFor('TURKMENISTAN', 'Turkmen').country, 'Turkmenistan');
    expect(wordOriginFor('ASHGABAT', 'Turkmen').capital, 'Ashgabat');
    expect(wordOriginFor('TURKMENISTAN MANAT', 'Turkmen').currency, 'Turkmenistan Manat (TMT)');
    expect(wordOriginFor('ADIOS', 'Spanish').country, 'Spain');
    expect(wordOriginFor('BONJOUR', 'French').country, 'France');
    expect(wordOriginFor('AMORE', 'Italian').country, 'Italy');
    expect(wordOriginFor('LIEFDE', 'Dutch').country, 'Netherlands');
  });

  test('newly added international words render live black-and-white stacked WordPosterArt', () {
    expect(wordPosterPath('OBRIGADO'), 'word-poster:OBRIGADO');
    expect(wordPosterPath('TURKMENISTAN'), 'word-poster:TURKMENISTAN');
    expect(wordPosterPath('NÎ HÂO'), 'word-poster:NÎ HÂO');
    expect(posterTextFor('TURKMENISTAN MANAT'), 'MANAT');
  });
}
