/// The number the app shows for a take: how closely it matches the
/// teacher's recording, where the teacher saying his own word again —
/// live, on a phone, in a room — lands at 85–100 and a different word lands
/// under 40.
///
/// Why it changed (Dec 1): the client said his own word on his phone and
/// got 44. The old number came from one distance pushed through a very
/// steep curve (a 0.06-wide logistic), then multiplied down by timing.
/// It was tuned on his ONE take replayed through a degraded channel, so a
/// genuinely new take — same word, new breath, a little faster or slower,
/// through a real mic and room — slid down the steep part: in the phone
/// simulation (tool/audio/scorer_eval.md) his other take of America scored
/// 4–51 a quarter of the time, and a normal change of pace alone capped a
/// take at 60.
///
/// What it measures now (word_match.dart), on the spoken part only:
///  * e: DTW distance of the take's MFCCs (c1–c12, each recording
///    normalised on its own speech — CMVN — so voice, phone and room cancel)
///    against the recording;
///  * the same distance against the recording played BACKWARDS, twice —
///    on the static cepstrum and on cepstrum + its change over time.
///    Backwards has the same voice, spectrum and loudness, but the sounds
///    in the wrong order, so "forward / backward" says "the same sounds in
///    the same order" whatever the voice or phone.
/// Those three combine into one match value; pace, pitch and vowel length
/// are measured for the tips, and only a word said far too fast or slow,
/// or with a part left out, loses points for them.
///
/// Calibrated on the shipped recordings under simulated phone capture
/// (tool/audio/scorer_eval.md); the unit test is
/// test/practice_scoring_accuracy_test.dart.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'shabda_features.dart';
import 'shabda_scorer.dart';
import 'word_match.dart';

/// Match value z = kZBias - kZDist·e - kZOrder·(e / e backwards)
/// - kZOrderDelta·(e' / e' backwards). Fitted on the phone simulation
/// (logistic, same word vs other words; held out by word it still
/// separates them).
const double kZBias = 63.4;
const double kZDist = 20.7;
const double kZOrder = 20.1;
const double kZOrderDelta = 30.4;

/// The other words in the library. One speaker's words can sit as close to
/// each other as two of his takes of one word, so on its own the match
/// cannot always tell "Arigatou said a bit differently" from "Abu Dhabi".
/// When the take is also matched against every other word's recordings
/// (all stages), a take that matches another word better than this one is
/// that other word: its match drops by [kLibraryPenalty] times the margin,
/// plus [kLibraryDrop]. With that check in place the plain match can give
/// a real take of this word through a poor phone [kLibraryLeeway] more.
/// Checked on all ten words (Dec 9, 2026): the teacher's own phone takes
/// stay at 75+, another word's takes stay under 30.
const double kLibraryLeeway = 3.5;
const double kLibraryPenalty = 3.0;
const double kLibraryDrop = 2.0;

/// z → shown score. In the phone simulation a different word sits at
/// z ≤ -1.4 (≤ 32) bar one case in 800, the teacher's own word through a
/// phone at z ≥ 0.3 (≥ 75) bar his other take of a word in a bad room, and
/// mostly at z 2–20 (90–100).
const List<(double, double)> kZToScore = [
  (-6, 0),
  (-3, 10),
  (-1.5, 30),
  (-0.6, 55),
  (0.3, 75),
  (1.5, 85),
  (4, 95),
  (8, 100),
];

double zToScore(double z) {
  if (z.isNaN) return 0;
  if (z <= kZToScore.first.$1) return kZToScore.first.$2;
  for (var i = 1; i < kZToScore.length; i++) {
    final (x1, y1) = kZToScore[i];
    if (z <= x1) {
      final (x0, y0) = kZToScore[i - 1];
      return y0 + (y1 - y0) * (z - x0) / (x1 - x0);
    }
  }
  return kZToScore.last.$2;
}

/// Points taken off for a word said far faster or slower than the
/// recording ([ratio] = take's spoken length / recording's). Nothing in
/// 0.7–1.45× (a normal change of pace); up to 15 at half or double length.
double pacePenalty(double ratio) {
  if (!ratio.isFinite || ratio <= 0) return 0;
  if (ratio < 0.7) return math.min(15, (0.7 - ratio) / 0.2 * 15);
  if (ratio > 1.45) return math.min(15, (ratio - 1.45) / 0.55 * 15);
  return 0;
}

class MatchScore {
  const MatchScore({
    required this.overall,
    required this.sounds,
    required this.pitch,
    required this.soundsDist,
    required this.orderRatio,
    this.z = 0,
  });

  /// 0–100, what the app shows.
  final double overall;

  /// 0–100, the sounds-in-order match alone (shown as "Sounds").
  final double sounds;

  /// 0–100, intonation shape (shown as "Pitch"; not part of [overall]).
  final double pitch;

  /// DTW distance to the recording (static cepstrum).
  final double soundsDist;

  /// Distance to the recording / distance to it played backwards (< 1:
  /// the sounds come in the recording's order).
  final double orderRatio;

  /// The combined match value.
  final double z;
}

/// The three distances behind [MatchScore.z], for the take's MFCCs [um].
({double e, double order, double orderDelta}) _distances(ShabdaFeatures ref, ShabdaFeatures usr, List<Float64List>? um) {
  final u0 = wordFrames(usr, deltaWeight: 0, mfcc: um);
  final u1 = wordFrames(usr, deltaWeight: 1, mfcc: um);
  final e = wordDtw(wordFrames(ref, deltaWeight: 0), u0);
  final eb = wordDtw(wordFrames(ref, deltaWeight: 0, reversed: true), u0);
  final e1 = wordDtw(wordFrames(ref, deltaWeight: 1), u1);
  final e1b = wordDtw(wordFrames(ref, deltaWeight: 1, reversed: true), u1);
  double r(double a, double b) => b.isFinite && b > 1e-9 ? a / b : 1.0;
  return (e: e, order: r(e, eb), orderDelta: r(e1, e1b));
}

double _z(({double e, double order, double orderDelta}) m) =>
    m.e.isFinite ? kZBias - kZDist * m.e - kZOrder * m.order - kZOrderDelta * m.orderDelta : -99.0;

/// Mel-bank warps tried for the take: as recorded, and — when the voice
/// sits clearly higher or lower than the teacher's (a woman or a child
/// saying a man's word) — moved part of the way towards his, the way the
/// vocal tract scales with the voice. The best match counts.
List<double> voiceWarps(ShabdaFeatures ref, ShabdaFeatures usr) {
  final rMed = ref.f0Median, uMed = usr.f0Median;
  if (rMed < 70 || uMed < 70) return const [1.0];
  final full = (1.0 + 0.5 * (uMed / rMed - 1.0)).clamp(0.84, 1.2).toDouble();
  if ((full - 1.0).abs() < 0.06) return const [1.0];
  return [1.0, 1.0 + (full - 1.0) / 2, full];
}

/// Above this order ratio (forwards / backwards distance) for both the
/// plain and the delta cepstrum, the take as recorded shows no sign of the
/// recording's sounds in order, and no voice warp is tried.
const double kWarpNeedsOrder = 0.95;

/// The match value and its distances, at the best voice warp.
({double z, double e, double order, double orderDelta}) matchDistances(ShabdaFeatures ref, ShabdaFeatures usr) {
  ({double z, double e, double order, double orderDelta})? best;
  final warps = voiceWarps(ref, usr);
  for (final a in warps) {
    // A warp only helps a take whose sounds already come in the
    // recording's order. When the take as recorded matches the recording
    // no better than it matches it backwards, it is another word, and a
    // warp must not make it look like this one.
    if (a != 1.0 && best != null && best.order >= kWarpNeedsOrder && best.orderDelta >= kWarpNeedsOrder) break;
    final m = _distances(ref, usr, a == 1.0 ? null : mfccOnly(usr.x, freqWarp: a));
    final z = _z(m);
    if (best == null || z > best.z) best = (z: z, e: m.e, order: m.order, orderDelta: m.orderDelta);
  }
  return best!;
}

MatchScore matchScore(ShabdaFeatures ref, ShabdaFeatures usr, ShabdaScore s,
    {List<ShabdaFeatures> otherWords = const []}) {
  final m = matchDistances(ref, usr);
  final z = libraryZ(m.z, usr, otherWords);
  final sounds = zToScore(z);
  final overall = (sounds - pacePenalty(s.durRatio)).clamp(0.0, 100.0).toDouble();
  final shapeCents = s.shapeCents;
  final pitch = shapeCents >= 999 ? s.pitch : 100 * math.exp(-math.max(0.0, shapeCents - 40) / 90);
  return MatchScore(
    overall: overall,
    sounds: sounds,
    pitch: math.max(s.pitch, pitch).clamp(0.0, 100.0).toDouble(),
    soundsDist: m.e,
    orderRatio: m.order,
    z: z,
  );
}

/// [z] for this word, checked against the library's [otherWords] (see
/// [kLibraryLeeway]). Without other words it is [z] unchanged.
double libraryZ(double z, ShabdaFeatures usr, List<ShabdaFeatures> otherWords) {
  if (otherWords.isEmpty || !z.isFinite) return z;
  var best = -99.0;
  for (final o in otherWords) {
    best = math.max(best, matchDistances(o, usr).z);
  }
  return best > z ? z + kLibraryLeeway - kLibraryPenalty * (best - z) - kLibraryDrop : z + kLibraryLeeway;
}
