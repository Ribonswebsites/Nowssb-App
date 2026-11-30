/// The number the app shows for a take: how closely it matches the
/// teacher's recording, on a scale where the teacher saying the word again
/// lands at 90+ and a different word lands low.
///
/// Why this exists (Nov 30): the five-part mix in [scorePair] was tuned on
/// the teacher's ONE take played back through a degraded channel. A real
/// fresh take is never the same waveform — the vowels sit a little
/// differently, the intonation moves — and that pulled "sounds" to ~45 and
/// "pitch" to ~15 even when the teacher said his own word, so he scored
/// 34–67. Measured on the shipped recordings, a fresh take of the same word
/// (America stage 1 against stage 2, the same word said again) scored 57–69,
/// while a different word scored up to 58: the old scale could not tell the
/// two apart.
///
/// What it does instead:
///  * sounds: the DTW cost of the take against the recording
///    (MFCC c1–c12 + energy, each recording normalised on its own speech —
///    cepstral mean/variance normalisation, so voice, phone and room
///    cancel), and the same cost against the recording played BACKWARDS.
///    Backwards has the same voice, spectrum and loudness but the sounds in
///    the wrong order, so the ratio forward/backward says "same sounds, same
///    order" independently of how different the voice or phone is.
///  * then a smooth match curve, scaled by timing (rhythm), whether the
///    whole word was said (completeness) and vowel length.
///  * pitch is still measured and shown, but no longer moves the score:
///    a different take, or a different person, has its own intonation.
///
/// Calibrated in test/practice_scoring_accuracy_test.dart on all seven
/// shipped recordings (the teacher's own takes through phone-like channels,
/// his other take of the same word, every other word, silence).
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'shabda_features.dart';
import 'shabda_scorer.dart';

/// Centre and width of the match curve over `d + 0.5 * d / dBackwards`.
const double kMatchCentre = 0.88;
const double kMatchWidth = 0.06;

/// How much timing / completeness / vowel length can take off the match.
const double kShapeFloor = 0.4;
const double kShapeRhythm = 0.65;
const double kShapeComplete = 0.20;
const double kShapeVowel = 0.15;

final Expando<ShabdaFeatures> _backwards = Expando<ShabdaFeatures>('backwards');

/// The reference played backwards (computed once per reference).
ShabdaFeatures backwardsOf(ShabdaFeatures ref) =>
    _backwards[ref] ??= extractFeatures(Float64List.fromList(ref.x.reversed.toList()));

class MatchScore {
  const MatchScore({required this.overall, required this.sounds, required this.pitch, required this.soundsDist, required this.orderRatio});

  /// 0–100, what the app shows.
  final double overall;

  /// 0–100, the sounds part alone (shown as "Sounds").
  final double sounds;

  /// 0–100, intonation shape (shown as "Pitch"; not part of [overall]).
  final double pitch;
  final double soundsDist;
  final double orderRatio;
}

/// Maps the raw match to the shown scale: low scores are kept low, the band
/// where fresh takes of the same word land (40–60 raw) opens up, and the top
/// is compressed so a near-copy reads 97–100.
double shownScale(double raw) {
  final x = raw.clamp(0.0, 100.0).toDouble();
  if (x <= 40) return x * 0.75;
  if (x <= 60) return 30 + (x - 40) * 3;
  if (x <= 80) return 90 + (x - 60) * 7 / 20;
  return 97 + (x - 80) * 3 / 20;
}

MatchScore matchScore(ShabdaFeatures ref, ShabdaFeatures usr, ShabdaScore s) {
  final d = (s.raw['sounds_dist'] as double?) ?? 1.0;
  double ratio;
  if (d <= 1e-9) {
    ratio = 0;
  } else {
    final back = scorePair(backwardsOf(ref), usr, adaptRegister: true);
    final db = (back.raw['sounds_dist'] as double?) ?? d;
    ratio = d / math.max(db, 1e-6);
  }
  final z = d + 0.5 * ratio;
  final match = 100 / (1 + math.exp((z - kMatchCentre) / kMatchWidth));
  final shape = kShapeFloor +
      (1 - kShapeFloor) * (kShapeRhythm * s.rhythm + kShapeComplete * s.completeness + kShapeVowel * s.vowel) / 100;
  final shape0 = shape.clamp(0.0, 1.0).toDouble();
  final shapeCents = s.shapeCents;
  final pitch = shapeCents >= 999 ? s.pitch : 100 * math.exp(-math.max(0.0, shapeCents - 40) / 90);
  return MatchScore(
    overall: shownScale(match * shape0),
    sounds: shownScale(match),
    pitch: math.max(s.pitch, pitch).clamp(0.0, 100.0).toDouble(),
    soundsDist: d,
    orderRatio: ratio,
  );
}
