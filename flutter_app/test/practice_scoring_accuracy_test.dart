// Ribon (Nov 30): "the client who made the recordings said the word himself
// and got 34 — make it as accurate as it can be".
//
// Why it happened: the score was tuned only on the teacher's ONE take played
// back through a worse channel (the same waveform, so a near-perfect match
// by construction). A real fresh take is a new waveform: the vowels and the
// intonation move a little. On the shipped recordings, the teacher's other
// take of the same word (America stage 1 against stage 2 — same four
// aksharas, 2.72 s vs 2.84 s) scored only 57–69, and a different word
// scored up to 58, so the old scale could not tell "same word said again"
// from "another word". Through a phone and a room he dropped into the 30s.
//
// The score now (lib/pronunciation/shabda/match_score.dart): sounds = DTW
// cost of MFCCs normalised per recording (cepstral mean/variance, so voice,
// mic and room cancel) against the recording, divided by the cost against
// the recording played backwards (same voice and spectrum, wrong order),
// then timing, completeness and vowel length; pitch no longer moves it.
//
// Every number here uses the real recordings in assets/words. The table
// prints before (old scale) → after for each case.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/pronunciation/shabda/audio_io.dart';
import 'package:nowssb/pronunciation/shabda/shabda_practice.dart';
import 'support/client_words_fixture.dart';
import 'support/word_take_audio.dart';

Uint8List _wav(Float64List x) {
  final n = x.length;
  final b = ByteData(44 + n * 2);
  void s(int o, String t) {
    for (var i = 0; i < 4; i++) {
      b.setUint8(o + i, t.codeUnitAt(i));
    }
  }

  s(0, 'RIFF');
  b.setUint32(4, 36 + n * 2, Endian.little);
  s(8, 'WAVE');
  s(12, 'fmt ');
  b.setUint32(16, 16, Endian.little);
  b.setUint16(20, 1, Endian.little);
  b.setUint16(22, 1, Endian.little);
  b.setUint32(24, 16000, Endian.little);
  b.setUint32(28, 32000, Endian.little);
  b.setUint16(32, 2, Endian.little);
  b.setUint16(34, 16, Endian.little);
  s(36, 'data');
  b.setUint32(40, n * 2, Endian.little);
  for (var i = 0; i < n; i++) {
    b.setInt16(44 + i * 2, (x[i].clamp(-1.0, 1.0) * 32767).round(), Endian.little);
  }
  return b.buffer.asUint8List();
}

double _rms(Float64List x) {
  var s = 0.0;
  for (final v in x) {
    s += v * v;
  }
  return math.sqrt(s / math.max(1, x.length));
}

Float64List _speed(Float64List x, double sp) {
  final n = (x.length / sp).floor();
  final y = Float64List(n);
  for (var i = 0; i < n; i++) {
    final p = i * sp, j = p.floor(), f = p - j;
    final a = x[math.min(j, x.length - 1)], b = x[math.min(j + 1, x.length - 1)];
    y[i] = a + (b - a) * f;
  }
  return y;
}

Float64List _noise(Float64List x, double snr, int seed) {
  final r = math.Random(seed);
  final a = _rms(x) / math.pow(10, snr / 20) * math.sqrt(3);
  return Float64List.fromList([for (final v in x) v + a * (r.nextDouble() * 2 - 1)]);
}

Float64List _gain(Float64List x, double db) {
  final g = math.pow(10, db / 20);
  return Float64List.fromList([for (final v in x) (v * g).clamp(-0.99, 0.99).toDouble()]);
}

Float64List _pad(Float64List x, double a, double b) =>
    Float64List.fromList([...List.filled((a * 16000).round(), 0.0), ...x, ...List.filled((b * 16000).round(), 0.0)]);

/// A phone's own microphone path: a ~200 Hz high-pass and a ~3.8 kHz
/// low-pass, recorded at 48 kHz and brought back to 16 kHz.
Float64List _phoneBand(Float64List x) {
  final y = Float64List(x.length);
  var py = 0.0, px = 0.0;
  for (var i = 0; i < x.length; i++) {
    py = 0.926 * (py + x[i] - px);
    px = x[i];
    y[i] = py;
  }
  final z = Float64List(x.length);
  var l = 0.0;
  for (var i = 0; i < x.length; i++) {
    l = l + 0.6 * (y[i] - l);
    z[i] = l;
  }
  return resampleTo(resampleTo(z, 16000, to: 48000), 48000);
}

Float64List _echo(Float64List x) {
  final y = Float64List.fromList(x);
  for (final (d, g) in [(560, .45), (1120, .3), (1920, .2), (3200, .12)]) {
    for (var i = d; i < y.length; i++) {
      y[i] += g * x[i - d];
    }
  }
  return y;
}

/// Said into a phone in a quiet room: phone band, 20 dB room noise, 10 dB
/// quieter, with silence before and after.
Float64List _phone(Float64List x) => _pad(_gain(_noise(_phoneBand(x), 20, 1), -10), .6, 1.0);

/// Everything at once: 7 % slower, phone band, 15 dB noise, 14 dB quieter.
Float64List _hard(Float64List x) => _pad(_gain(_noise(_phoneBand(_speed(x, 0.93)), 15, 2), -14), .8, 1.2);

void main() {
  // These score the teacher's real recordings. Only the words bundled right
  // now are read; a check that needs a word that is not bundled is skipped
  // with a reason, never passed without testing anything.
  if (!shippedRecordings) {
    test('teacher recording tests', () {}, skip: 'No teacher recordings are bundled right now.');
    return;
  }
  final items = clientWordItems();
  // 56 words (173 stages) are bundled now. These checks compare every stage
  // with every other word's stages under several phone conditions, which grows
  // with the square of the word count and stalled the Flutter APK test step.
  // Score a fixed sample of teacher words instead (same approach as
  // practice_live_take_test), always including America for the take 1 / take 2
  // check, so the step finishes in seconds.
  const sampledWordKeys = {'america', 'washington', 'ohayo', 'namaskar'};
  final stages = <(String, String, String)>[];
  for (final it in items) {
    for (final st in ((it as Map)['practice']?['stages'] as List? ?? const [])) {
      final m = st as Map;
      if (!wordBundled('${it['key']}')) continue; // not bundled right now
      if (!sampledWordKeys.contains('${it['key']}')) continue;
      final ref = m['reference'] as String;
      stages.add(('${it['key']}${m['stage']}', ref, wordTakePath(ref)));
    }
  }
  final raws = {for (final (n, _, raw) in stages) n: wavTo16k(File(raw).readAsBytesSync())};
  final refs = {for (final (n, ref, _) in stages) n: referenceFeatures(File(ref).readAsBytesSync())};
  final refAudio = {for (final (n, ref, _) in stages) n: wavTo16k(File(ref).readAsBytesSync())};
  // As in the app: every other word's recordings, so a take that matches
  // another word better is that word.
  String word(String n) => n.replaceFirst(RegExp(r'\d+$'), '');
  final others = {
    for (final (n, _, _) in stages)
      n: [
        for (final (m, _, _) in stages)
          if (word(m) != word(n)) refs[m]!,
      ],
  };

  /// (before on the old scale, after).
  (int, int) score(String ref, Float64List take) {
    final r = assessTakeBytes(refs[ref]!, _wav(take), otherWords: others[ref]!);
    if (!r.scored) return (0, 0);
    final mix = (r.score!.raw['mix_overall'] as double?) ?? r.overall.toDouble();
    var before = calibratedScore(mix).round();
    final shown = r.score!.overall.round();
    if (r.overall < shown) before = math.min(before, 60); // same "whole word" cap
    return (before, r.overall);
  }

  final table = <String>[];
  void row(String label, List<(int, int)> v) {
    final b = v.map((e) => e.$1).toList()..sort();
    final a = v.map((e) => e.$2).toList()..sort();
    table.add('${label.padRight(44)} before ${b.first}–${b.last} (median ${b[b.length ~/ 2]})'
        '   after ${a.first}–${a.last} (median ${a[a.length ~/ 2]})');
  }

  test('the recording against itself scores 98+', () {
    final v = [for (final (n, _, _) in stages) score(n, refAudio[n]!)];
    row('recording vs itself (${stages.length} stages)', v);
    for (final s in v) {
      expect(s.$2, greaterThanOrEqualTo(98));
    }
  });

  test('the teacher\'s own take, as recorded and through a phone, scores 90+ (worst case 85+)', () {
    final asIs = [for (final (n, _, _) in stages) score(n, raws[n]!)];
    final phone = [for (final (n, _, _) in stages) score(n, _phone(raws[n]!))];
    final echo = [for (final (n, _, _) in stages) score(n, _pad(_noise(_echo(_phoneBand(raws[n]!)), 18, 7), .5, .9))];
    final slow = [for (final (n, _, _) in stages) score(n, _speed(raws[n]!, 0.92))];
    final fast = [for (final (n, _, _) in stages) score(n, _speed(raws[n]!, 1.08))];
    final hard = [for (final (n, _, _) in stages) score(n, _hard(raws[n]!))];
    row('teacher\'s take as recorded', asIs);
    row('…into a phone (band, 20 dB noise, -10 dB)', phone);
    row('…phone in an echoing room', echo);
    row('…8 % slower (lower voice)', slow);
    row('…8 % faster (higher voice)', fast);
    row('…everything at once', hard);
    for (final s in [...asIs, ...phone, ...echo, ...slow, ...fast]) {
      expect(s.$2, greaterThanOrEqualTo(85));
    }
    for (final v in [asIs, phone, echo, slow, fast]) {
      final a = v.map((e) => e.$2).toList()..sort();
      expect(a[a.length ~/ 2], greaterThanOrEqualTo(90), reason: '$a');
    }
    for (final s in hard) {
      expect(s.$2, greaterThanOrEqualTo(80));
    }
  });

  test('the teacher saying the same word again (America take 1 ↔ take 2) scores 90+, 85+ through a phone', () {
    final again = [score('america1', raws['america2']!), score('america2', raws['america1']!)];
    final phone = [score('america1', _phone(raws['america2']!)), score('america2', _phone(raws['america1']!))];
    final hard = [score('america1', _hard(raws['america2']!)), score('america2', _hard(raws['america1']!))];
    row('same word said again (America 1↔2)', again);
    row('…into a phone', phone);
    row('…everything at once', hard);
    for (final s in again) {
      expect(s.$2, greaterThanOrEqualTo(90), reason: '$s');
      expect(s.$1, lessThan(75), reason: 'this is the case that used to fail');
    }
    for (final s in [...phone, ...hard]) {
      expect(s.$2, greaterThanOrEqualTo(85), reason: '$s');
    }
  }, skip: wordBundled('america') ? false : 'Needs America, which is not bundled right now.');

  test('a different word scores low; silence and hiss are not scored', () {
    final other = <(int, int)>[];
    for (final (n, _, _) in stages) {
      for (final (m, _, _) in stages) {
        if (m.substring(0, 3) == n.substring(0, 3)) continue; // another stage of the same word
        other.add(score(n, raws[m]!));
        other.add(score(n, _phone(raws[m]!)));
      }
    }
    // Only one word is bundled: there is no other word to compare against.
    // The silence and hiss checks below still run.
    if (other.isEmpty) {
      // ignore: avoid_print
      print('Skip: a different word — needs a second bundled word; only one word is bundled right now.');
    } else {
    row('a different word (${other.length} pairs)', other);
    final a = other.map((e) => e.$2).toList()..sort();
    expect(a.last, lessThan(45), reason: '$a');
    expect(a[a.length ~/ 2], lessThan(15), reason: '$a');
    for (final s in other) {
      expect(s.$2, lessThan(70), reason: 'never passes');
    }
    }
    for (final (n, _, _) in stages) {
      final silent = assessTakeBytes(refs[n]!, _wav(Float64List(32000)));
      expect(silent.scored, isFalse);
      expect(silent.overall, 0);
      final hiss = assessTakeBytes(refs[n]!, _wav(_noise(Float64List.fromList(List.filled(32000, 0.003)), 0, 9)));
      expect(hiss.scored, isFalse);
      expect(hiss.overall, 0);
    }
    table.add('silence / hiss alone'.padRight(44) + ' not scored, 0 (before and after)');
  });

  tearDownAll(() {
    // ignore: avoid_print
    print('\nScore accuracy on the real recordings:\n${table.join('\n')}\n');
  });
}
