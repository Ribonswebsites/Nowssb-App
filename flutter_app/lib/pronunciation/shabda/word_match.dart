/// How closely a take's sounds follow the teacher's recording, in order.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'shabda_features.dart';

/// Speech frames of [f] as CMVN-normalised MFCC c1–c12 plus deltas.
///
/// [mfcc] replaces the recording's own MFCCs (the same frames on a warped
/// mel bank, for a voice higher or lower than the teacher's).
List<Float64List> wordFrames(ShabdaFeatures f,
    {double deltaWeight = 1.0, int step = 1, bool reversed = false, List<Float64List>? mfcc}) {
  final cep = mfcc ?? f.mfcc;
  final (i0, i1) = speechSlice(f);
  final n = math.min(i1, cep.length) - i0;
  if (n < 3) return const [];
  const d = 12;
  var base = [
    for (var i = i0; i < math.min(i1, cep.length); i++) Float64List.fromList([for (var c = 1; c <= d; c++) cep[i][c]])
  ];
  // The recording played backwards: a frame's magnitude spectrum is the
  // same either way round, so only the order of the frames changes.
  if (reversed) base = base.reversed.toList();
  // deltas (±2 frame regression)
  final rows = <Float64List>[];
  for (var i = 0; i < n; i++) {
    final r = Float64List(deltaWeight > 0 ? 2 * d : d);
    for (var c = 0; c < d; c++) {
      r[c] = base[i][c];
    }
    if (deltaWeight > 0) {
      for (var c = 0; c < d; c++) {
        var num = 0.0;
        for (var k = 1; k <= 2; k++) {
          final a = base[math.min(n - 1, i + k)][c], b = base[math.max(0, i - k)][c];
          num += k * (a - b);
        }
        r[d + c] = num / 10;
      }
    }
    rows.add(r);
  }
  // CMVN over the speech frames.
  var speech = f.vad.speech.sublist(i0, i0 + n);
  if (reversed) speech = speech.reversed.toList();
  final sel = speech.where((s) => s).length >= 5 ? speech : List<bool>.filled(n, true);
  final dim = rows.first.length;
  final mu = Float64List(dim), sd = Float64List(dim);
  var cnt = 0;
  for (var i = 0; i < n; i++) {
    if (!sel[i]) continue;
    cnt++;
    for (var c = 0; c < dim; c++) {
      mu[c] += rows[i][c];
    }
  }
  for (var c = 0; c < dim; c++) {
    mu[c] /= cnt;
  }
  for (var i = 0; i < n; i++) {
    if (!sel[i]) continue;
    for (var c = 0; c < dim; c++) {
      final v = rows[i][c] - mu[c];
      sd[c] += v * v;
    }
  }
  for (var c = 0; c < dim; c++) {
    sd[c] = math.max(math.sqrt(sd[c] / cnt), 1e-3);
  }
  final out = <Float64List>[];
  for (var i = 0; i < n; i += step) {
    final r = Float64List(dim);
    for (var c = 0; c < dim; c++) {
      r[c] = (rows[i][c] - mu[c]) / sd[c] * (c >= d ? deltaWeight : 1.0);
    }
    out.add(r);
  }
  return out;
}

/// Path-normalised DTW cost (symmetric steps: diagonal 2, sideways 1,
/// divided by the path's weight), local distance = RMS difference per
/// dimension, inside a band of [band] × the longer length.
///
/// Up to [edge] frames at either end of either side may be left out at no
/// cost: a mic that opens a moment late, a take stopped a moment early, or
/// a breath or click just before or after the word.
double wordDtw(List<Float64List> a, List<Float64List> b, {double band = 0.5, int edge = 12}) {
  final n = a.length, m = b.length;
  if (n == 0 || m == 0) return double.infinity;
  final dim = a.first.length;
  final w = math.max((band * math.max(n, m)).ceil(), (n - m).abs() + 4);
  final eA = math.min(edge, n ~/ 4), eB = math.min(edge, m ~/ 4);
  const inf = 1e30;
  var prev = Float64List(m + 1)..fillRange(0, m + 1, inf);
  var prevL = Float64List(m + 1);
  var cur = Float64List(m + 1);
  var curL = Float64List(m + 1);
  for (var j = 0; j <= eB; j++) {
    prev[j] = 0;
  }
  var best = inf;
  for (var i = 1; i <= n; i++) {
    cur.fillRange(0, m + 1, inf);
    if (i <= eA) {
      cur[0] = 0;
      curL[0] = 0;
    }
    final c = i * m / n;
    final j0 = math.max(1, (c - w).floor()), j1 = math.min(m, (c + w).ceil());
    final ai = a[i - 1];
    for (var j = j0; j <= j1; j++) {
      final bj = b[j - 1];
      var s = 0.0;
      for (var k = 0; k < dim; k++) {
        final d = ai[k] - bj[k];
        s += d * d;
      }
      final loc = math.sqrt(s / dim);
      var v = prev[j - 1] + 2 * loc, l = prevL[j - 1] + 2;
      final up = prev[j] + loc;
      if (up < v) {
        v = up;
        l = prevL[j] + 1;
      }
      final left = cur[j - 1] + loc;
      if (left < v) {
        v = left;
        l = curL[j - 1] + 1;
      }
      cur[j] = v;
      curL[j] = l;
    }
    // The path may end in the last [eB] take frames once the reference is
    // done, or in the last [eA] reference frames once the take is.
    if (i == n) {
      for (var j = math.max(1, m - eB); j <= m; j++) {
        if (cur[j] < inf && curL[j] > 0) best = math.min(best, cur[j] / curL[j]);
      }
    } else if (i >= n - eA && cur[m] < inf && curL[m] > 0) {
      best = math.min(best, cur[m] / curL[m]);
    }
    var t = prev;
    prev = cur;
    cur = t;
    t = prevL;
    prevL = curL;
    curL = t;
  }
  return best;
}
