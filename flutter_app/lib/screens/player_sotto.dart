import 'dart:ui' as ui;
import 'dart:typed_data';
// Player UI rebuilt dot-to-dot from Ribon's reference (Instagram DhDj3aHDZyu,
// slide 2 — the "Find Your Normal Voice" screen): a black canvas, a halftone
// dotted-mesh field with a metallic earbud orb in it, a large white two-line
// title, a frosted dark glass quote pill with a pink glow on its left edge and
// a soft blue glow on its right, and a bottom row of "Listening… / value",
// an iridescent orb (navy → blue band → orange/red core → mint) with a white
// waveform glyph, and "Learned / %". Top bar: white round back button, centre
// page dashes (• ▬ •) and "Skip". Everything is vector — no photos, no posters.
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../data/word_voice.dart';
import '../features/stage_practice/akshara_karaoke.dart';

const kSottoInk = Color(0xFFF4F4F5);
const kSottoGrey = Color(0xFF8E8E93);

/// Top bar: white round back button (left), the stage dashes (centre), "Skip".
class SottoTopBar extends StatelessWidget {
  const SottoTopBar({
    super.key,
    required this.onBack,
    required this.onSkip,
    required this.onStages,
    required this.stages,
    required this.current,
    this.comingSoon = const [],
    this.queueLength = 1,
    this.queueIndex = 0,
  });
  final VoidCallback onBack;
  final VoidCallback onSkip;
  final VoidCallback onStages;
  final List<int> stages;
  final List<int> comingSoon;
  final int? current;
  final int queueLength;
  final int queueIndex;

  @override
  Widget build(BuildContext context) {
    final all = {...stages, ...comingSoon}.toList()..sort();
    Widget dash(Key key, bool on, {bool dim = false}) => AnimatedContainer(
          key: key,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          width: on ? 24 : 4,
          height: on ? 3.5 : 4,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            color: on ? kSottoInk : (dim ? const Color(0x26FFFFFF) : const Color(0x73FFFFFF)),
            borderRadius: BorderRadius.circular(99),
          ),
        );
    final Widget dashes;
    if (all.isNotEmpty) {
      dashes = Semantics(
        button: true,
        label: 'Stage ${current ?? all.first} of ${all.length}',
        child: GestureDetector(
          key: const ValueKey('player-stages-chip'),
          behavior: HitTestBehavior.opaque,
          onTap: onStages,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final n in all)
                  dash(ValueKey('player-stage-badge-$n'), n == current,
                      dim: comingSoon.contains(n) && !stages.contains(n)),
              ],
            ),
          ),
        ),
      );
    } else {
      final n = queueLength.clamp(1, 5);
      final at = queueLength <= 5 ? queueIndex : (queueIndex * 5 ~/ queueLength);
      dashes = Padding(
        key: const ValueKey('player-queue-dashes'),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [for (var i = 0; i < math.max(3, n); i++) dash(ValueKey('player-queue-dash-$i'), i == at.clamp(0, math.max(3, n) - 1))],
        ),
      );
    }
    return SizedBox(
      height: 56,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Semantics(
              button: true,
              label: 'Back',
              child: GestureDetector(
                key: const ValueKey('player-back'),
                onTap: onBack,
                child: Container(
                  width: 46,
                  height: 46,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [BoxShadow(color: Color(0x33000000), blurRadius: 10, offset: Offset(0, 4))],
                  ),
                  child: const Icon(Icons.west_rounded, size: 13, color: Color(0xFF0A0A0C)),
                ),
              ),
            ),
          ),
          dashes,
          Align(
            alignment: Alignment.centerRight,
            child: Semantics(
              button: true,
              label: 'Skip',
              child: GestureDetector(
                key: const ValueKey('player-skip'),
                behavior: HitTestBehavior.opaque,
                onTap: onSkip,
                child: const Padding(
                  padding: EdgeInsets.fromLTRB(14, 12, 4, 12),
                  child: Text('Skip',
                      style: TextStyle(color: kSottoInk, fontSize: 13, fontWeight: FontWeight.w400, letterSpacing: .1)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The dotted-mesh field with the metallic earbud orb at its heart. A plain
/// "Stage n" sits inside it (top left) for teacher-recorded words.
class SottoVisual extends StatelessWidget {
  const SottoVisual({
    super.key,
    required this.playing,
    required this.onOrb,
    this.stage,
    this.caption,
    this.fill = false,
  });
  /// Fill the box it is given (the first screen's free height) instead of
  /// keeping its own aspect ratio.
  final bool fill;
  final bool playing;
  final VoidCallback onOrb;
  final int? stage;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final body = LayoutBuilder(builder: (context, c) {
          final w = c.maxWidth;
          final orb = math.min(w, c.maxHeight) * .24;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (r) => const RadialGradient(
                    center: Alignment(-.1, .1),
                    radius: .72,
                    colors: [Colors.white, Colors.white, Color(0x00FFFFFF)],
                    stops: [0, .6, 1],
                  ).createShader(r),
                  child: RepaintBoundary(
                    child: CustomPaint(
                      key: const ValueKey('player-dot-field'),
                      painter: const SottoDotFieldPainter(),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: w * .5 - orb / 2,
                top: c.maxHeight * .56 - orb / 2,
                child: Semantics(
                  button: true,
                  label: 'Replay',
                  child: GestureDetector(
                    key: const ValueKey('player-earbud-orb'),
                    onTap: onOrb,
                    child: AnimatedScale(
                      scale: playing ? 1.04 : 1,
                      duration: const Duration(milliseconds: 600),
                      curve: Curves.easeInOut,
                      child: SottoEarbud(size: orb),
                    ),
                  ),
                ),
              ),
              if (stage != null)
                Positioned(
                  left: 2,
                  top: 4,
                  child: Opacity(opacity: 0, child: Text(
                    'Stage $stage',
                    key: const ValueKey('player-artwork-stage'),
                    style: const TextStyle(color: kSottoGrey, fontSize: 13, fontWeight: FontWeight.w500, height: 1.2),
                  )),
                ),
              if (caption != null)
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: 6,
                  child: Text(
                    caption!,
                    key: const ValueKey('player-ritual-caption'),
                    textAlign: TextAlign.center,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: kSottoInk, fontSize: 17, height: 1.3, fontWeight: FontWeight.w500),
                  ),
                ),
            ],
          );
        });
    return KeyedSubtree(
      key: const ValueKey('player-artwork'),
      child: fill ? SizedBox.expand(child: body) : AspectRatio(aspectRatio: .96, child: body),
    );
  }
}

/// Organic white stipple: an anatomical ear (helix, antihelix, concha), a
/// pointing finger from the lower left and a soft halftone field behind —
/// thousands of particles of varying size/opacity, drawn once and cached.
class SottoDotFieldPainter extends CustomPainter {
  const SottoDotFieldPainter();
  static final Map<Size, List<(Float32List, double, double)>> _cache = {};

  static List<(Float32List, double, double)> _build(Size size) {
    final w = size.width, h = size.height;
    final cx = w * .5, cy = h * .56, k = math.min(w, h * .95) * .5;
    final rnd = math.Random(11);
    // buckets: [radius][alpha] -> points
    final buckets = <int, List<double>>{};
    void dot(double x, double y, double v) {
      if (x < 0 || y < 0 || x > w || y > h) return;
      final v2 = v.clamp(0.0, 1.0);
      final int key = (math.min(3, (v2 * 3.99).floor())) * 10 + math.min(5, (rnd.nextDouble() * 6).floor());
      (buckets[key] ??= <double>[])..add(x)..add(y);
    }
    Offset P(double u, double v) => Offset(cx + u * k, cy + v * k);
    Offset cat(List<Offset> pts, double t) {
      final n = pts.length - 1;
      final double f = (t * n).clamp(0.0, n - 1e-6).toDouble();
      final i = f.floor();
      final s = f - i;
      final p0 = pts[math.max(0, i - 1)], p1 = pts[i], p2 = pts[i + 1], p3 = pts[math.min(n, i + 2)];
      final s2 = s * s, s3 = s2 * s;
      return (p1 * 2 + (p2 - p0) * s + (p0 * 2 - p1 * 5 + p2 * 4 - p3) * s2 + (p3 - p0 + (p1 - p2) * 3) * s3) * .5;
    }
    // A shaded tube: rim-lit edges, lit from the upper right.
    void tube(List<Offset> pts, double r0, double r1, int n, double bright) {
      for (var i = 0; i < n; i++) {
        final t = rnd.nextDouble();
        final c = cat(pts, t);
        final c2 = cat(pts, math.min(1, t + .004));
        var d = c2 - c;
        if (d.distance < 1e-6) d = const Offset(1, 0);
        d = d / d.distance;
        final nrm = Offset(-d.dy, d.dx);
        final r = (r0 + (r1 - r0) * t) * k;
        final u = rnd.nextDouble() * 2 - 1;
        final edge = math.pow(u.abs(), 2.2).toDouble();
        final lit = .5 + .5 * (nrm.dx * u * .7 - nrm.dy * u * .7);
        final keep = .14 + .5 * edge + .2 * lit;
        if (rnd.nextDouble() > keep) continue;
        final depth = math.sqrt(math.max(0, 1 - u * u));
        final p = c + nrm * (u * r) + Offset(rnd.nextDouble() - .5, rnd.nextDouble() - .5) * 1.2;
        dot(p.dx, p.dy, bright * .72 * (.2 + .45 * edge + .35 * lit) * (.7 + .3 * depth));
      }
    }
    // Halftone grid field behind (upper right / around the ear).
    const step = 7.0;
    for (double y = step; y < h; y += step) {
      for (double x = step; x < w; x += step) {
        final u = (x - cx) / k, v = (y - cy) / k;
        final f = math.exp(-((u - .35) * (u - .35) / .55 + (v + .05) * (v + .05) / .5));
        final g = math.exp(-((u + .05) * (u + .05) / .9 + (v - .55) * (v - .55) / .08)) * .6;
        final a = math.max(f, g) * .5;
        if (a < .06) continue;
        (buckets[90 + (a * 9).floor().clamp(0, 5)] ??= <double>[])..add(x)..add(y);
      }
    }
    // Helix: outer rim from the lobe, up the back, over the top, curling in.
    tube([P(-.42, .42), P(-.60, .10), P(-.62, -.28), P(-.44, -.62), P(-.12, -.78), P(.18, -.68), P(.30, -.42), P(.20, -.18)],
        .09, .12, 24000, 1);
    // Antihelix + inner fold.
    tube([P(-.36, .20), P(-.42, -.12), P(-.28, -.42), P(-.04, -.50), P(.08, -.36)], .05, .04, 6000, .55);
    // Concha bowl shading around the earbud.
    for (var i = 0; i < 2500; i++) {
      final a = rnd.nextDouble() * math.pi * 2, rr = math.sqrt(rnd.nextDouble()) * .42;
      final p = P(-.05 + math.cos(a) * rr * 1.1, .02 + math.sin(a) * rr);
      dot(p.dx, p.dy, .05 + .2 * rr);
    }
    // Lobe.
    
    // Pointing finger from the lower left to the earbud.
    tube([P(-1.15, 1.10), P(-.80, .80), P(-.50, .52), P(-.26, .36), P(-.13, .26)], .15, .11, 20000, .85);
    // Fingertip cap + nail.
    for (var i = 0; i < 1500; i++) {
      final a = rnd.nextDouble() * math.pi * 2, rr = math.pow(rnd.nextDouble(), .3).toDouble();
      final p = P(-.13 + math.cos(a) * rr * .11, .26 + math.sin(a) * rr * .11);
      dot(p.dx, p.dy, .1 + .6 * rr * rr);
    }
    
    // Knuckle creases.
    for (final c in <Offset>[]) {
      for (var i = 0; i < 1400; i++) {
        final t = rnd.nextDouble() * 2 - 1;
        final p = c + Offset(t * .16 * k, -t * .14 * k) + Offset(0, rnd.nextDouble() * 4);
        dot(p.dx, p.dy, .5);
      }
    }
    // Second finger behind, lower left.
    tube([P(-1.2, .70), P(-.98, .78), P(-.80, .95)], .11, .10, 6000, .4);
    final out = <(Float32List, double, double)>[];
    buckets.forEach((key, pts) {
      if (key >= 90) {
        final a = (key - 90) / 9 + .06;
        out.add((Float32List.fromList(pts), 1.0 + a * 1.1, .04 + a * .32));
      } else {
        final lvl = key ~/ 10, jit = key % 10;
        out.add((Float32List.fromList(pts), .42 + lvl * .16 + jit * .04, .10 + lvl * .17 + jit * .025));
      }
    });
    return out;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final layers = _cache.putIfAbsent(size, () => _build(size));
    if (_cache.length > 6) _cache.remove(_cache.keys.first);
    final p = Paint()
      ..isAntiAlias = true
      ..strokeCap = StrokeCap.round;
    for (final (pts, r, a) in layers) {
      p
        ..strokeWidth = r * 2
        ..color = Color.fromRGBO(255, 255, 255, a.clamp(0.0, 1.0));
      canvas.drawRawPoints(ui.PointMode.points, pts, p);
    }
  }

  @override
  bool shouldRepaint(covariant SottoDotFieldPainter oldDelegate) => false;
}

/// The metallic earbud: a beveled chrome bezel around a glass face with a
/// warm amber glow top right, a sapphire sheen bottom left and a soft white
/// three-lobe mark.
class SottoEarbud extends StatelessWidget {
  const SottoEarbud({super.key, required this.size});
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _EarbudPainter()),
      );
}

class _EarbudPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final c = s.center(Offset.zero);
    final r = s.width / 2;
    canvas.drawCircle(c + Offset(0, r * .12), r * 1.02,
        Paint()..color = const Color(0xCC000000)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10));
    final ring = Rect.fromCircle(center: c, radius: r);
    canvas.drawCircle(c, r, Paint()..shader = const SweepGradient(colors: [
      Color(0xFF2A2A2E), Color(0xFFF2F2F6), Color(0xFF6A6A72), Color(0xFF151518),
      Color(0xFF8E8E96), Color(0xFFE6E6EC), Color(0xFF2A2A2E),
    ], stops: [0, .12, .3, .5, .7, .85, 1]).createShader(ring));
    canvas.drawCircle(c, r * .93, Paint()..shader = const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
        colors: [Color(0xFFDADAE0), Color(0xFF3C3C42), Color(0xFF0E0E10)]).createShader(ring));
    final fr = r * .84;
    final face = Rect.fromCircle(center: c, radius: fr);
    canvas.save();
    canvas.clipPath(Path()..addOval(face));
    canvas.drawRect(face, Paint()..color = const Color(0xFF0D1220));
    canvas.drawCircle(c + Offset(fr * .45, -fr * .35), fr * 1.0, Paint()..shader = RadialGradient(colors: const [
      Color(0xFFFFC27A), Color(0xCCF08A2C), Color(0x00F08A2C)], stops: const [0, .35, 1])
        .createShader(Rect.fromCircle(center: c + Offset(fr * .45, -fr * .35), radius: fr)));
    canvas.drawCircle(c + Offset(-fr * .5, fr * .45), fr * .95, Paint()..shader = RadialGradient(colors: const [
      Color(0xFF4F8CFF), Color(0xAA1F4DB8), Color(0x001F4DB8)], stops: const [0, .4, 1])
        .createShader(Rect.fromCircle(center: c + Offset(-fr * .5, fr * .45), radius: fr * .95)));
    canvas.drawCircle(c + Offset(-fr * .2, -fr * .55), fr * .5, Paint()..shader = RadialGradient(colors: const [
      Color(0x55FFFFFF), Color(0x00FFFFFF)]).createShader(Rect.fromCircle(center: c + Offset(-fr * .2, -fr * .55), radius: fr * .5)));
    final glow = Paint()..color = const Color(0xCCFFFFFF)..maskFilter = MaskFilter.blur(BlurStyle.normal, fr * .1);
    final core = Paint()..color = const Color(0xF2FFFFFF)..maskFilter = MaskFilter.blur(BlurStyle.normal, fr * .03);
    final lobes = [Offset(0, -fr * .2), Offset(-fr * .2, fr * .14), Offset(fr * .2, fr * .14)];
    for (final o in lobes) { canvas.drawCircle(c + o, fr * .2, glow); }
    final mark = Path();
    for (final o in lobes) { mark.addOval(Rect.fromCircle(center: c + o, radius: fr * .15)); }
    mark.addPolygon([for (final o in lobes) c + o * .9], true);
    canvas.drawPath(mark, core);
    canvas.restore();
    canvas.drawCircle(c, fr, Paint()..style = PaintingStyle.stroke..strokeWidth = 1..color = const Color(0x66FFFFFF));
  }
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// The iridescent orb: navy rim, a blue band across the top, an orange/red
/// core and a mint glow below, with a thin rainbow rim.
class SottoIridescent extends StatelessWidget {
  const SottoIridescent({super.key, required this.size, this.glyph = true, this.live = false});
  final double size;
  final bool glyph;
  final bool live;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            ClipOval(
              child: Stack(
                children: [
                  const Positioned.fill(child: ColoredBox(color: Color(0xFF14142E))),
                  Positioned.fill(
                    child: ImageFiltered(
                      imageFilter: ImageFilter.blur(sigmaX: size * .07, sigmaY: size * .07),
                      child: CustomPaint(painter: _IridescentPainter()),
                    ),
                  ),
                ],
              ),
            ),
            IgnorePointer(
              child: CustomPaint(size: Size(size, size), painter: _RimPainter()),
            ),
            if (glyph)
              AnimatedOpacity(
                opacity: live ? 1 : .9,
                duration: const Duration(milliseconds: 250),
                child: CustomPaint(size: Size(size * .36, size * .36), painter: SottoWaveGlyphPainter(live: live)),
              ),
          ],
        ),
      );
}

class _IridescentPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final p = Paint();
    p.color = const Color(0xFF5AA7EC);
    canvas.drawOval(Rect.fromCenter(center: Offset(w * .5, h * .40), width: w * 1.3, height: h * .26), p);
    p.color = const Color(0xFFF08C2A);
    canvas.drawOval(Rect.fromCenter(center: Offset(w * .55, h * .54), width: w * .62, height: h * .26), p);
    p.color = const Color(0xFFE2412D);
    canvas.drawOval(Rect.fromCenter(center: Offset(w * .36, h * .56), width: w * .3, height: h * .2), p);
    p.color = const Color(0xFF8FE3C9);
    canvas.drawOval(Rect.fromCenter(center: Offset(w * .55, h * .68), width: w * .42, height: h * .13), p);
    p.color = const Color(0xFF0E0E26);
    canvas.drawOval(Rect.fromCenter(center: Offset(w * .5, h * .12), width: w * .9, height: h * .26), p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _RimPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final r = Rect.fromLTWH(1, 1, s.width - 2, s.height - 2);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..shader = const SweepGradient(colors: [
        Color(0xFF7FC8FF), Color(0xFFFFB25A), Color(0xFFFF6A4A), Color(0xFF8FE3C9), Color(0xFF7FC8FF),
      ]).createShader(r);
    canvas.drawOval(r, p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// White voice-spike glyph: a flat line with sharp peaks in the middle.
class SottoWaveGlyphPainter extends CustomPainter {
  const SottoWaveGlyphPainter({this.live = false});
  final bool live;

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height, mid = h / 2;
    final p = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.6, w * .075)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    // Flat line, then mirrored spikes peaking in the middle (the reference's
    // white voice glyph).
    const bars = [.18, .5, 1.0, .62, .28];
    final gap = w * .62 / (bars.length - 1);
    final x0 = w * .19;
    final glow = Paint()
      ..color = const Color(0x8CFFFFFF)
      ..strokeWidth = p.strokeWidth * 2.2
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
    for (final paint in [glow, p]) {
      canvas.drawLine(Offset(0, mid), Offset(x0, mid), paint);
      canvas.drawLine(Offset(x0 + gap * (bars.length - 1), mid), Offset(w, mid), paint);
      for (var i = 0; i < bars.length; i++) {
        final x = x0 + gap * i;
        final half = h * .5 * bars[i];
        canvas.drawLine(Offset(x, mid - half), Offset(x, mid + half), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant SottoWaveGlyphPainter oldDelegate) => oldDelegate.live != live;
}

/// The frosted dark glass quote pill: pink glow on the left edge, soft blue
/// on the right. Shows the stage's Devanagari lighting up while it plays,
/// else a quote: the Devanagari in white, its meaning in grey.
class SottoQuotePill extends StatelessWidget {
  const SottoQuotePill({
    super.key,
    required this.lead,
    this.rest = '',
    this.karaokeDeva,
    this.karaokeTimes,
    this.onTap,
  });
  final String lead;
  final String rest;
  final String? karaokeDeva;
  final List<List<double>>? karaokeTimes;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    Widget quote() => Text.rich(
          TextSpan(children: [
            TextSpan(text: '\u201C$lead', style: const TextStyle(color: kSottoInk)),
            if (rest.isNotEmpty) TextSpan(text: ' — $rest', style: const TextStyle(color: Color(0xFFA9A9B2))),
            const TextSpan(text: '\u201D', style: TextStyle(color: kSottoInk)),
          ]),
          key: const ValueKey('player-quote-text'),
          maxLines: 2,
          textAlign: TextAlign.center,
          overflow: TextOverflow.ellipsis,
          textHeightBehavior: const TextHeightBehavior(leadingDistribution: TextLeadingDistribution.even),
          style: const TextStyle(
            fontSize: 17.5,
            fontWeight: FontWeight.w500,
            height: 1.3,
            letterSpacing: -.1,
            fontFamilyFallback: ['Noto Sans Devanagari'],
          ),
        );
    final k = karaokeDeva;
    final body = k == null
        ? quote()
        : ValueListenableBuilder<Duration?>(
            valueListenable: WordVoice.instance.position,
            builder: (_, pos, __) => pos == null
                ? quote()
                : Container(
                    key: const ValueKey('player-karaoke-pill'),
                    width: double.infinity,
                    alignment: Alignment.center,
                    // Devanagari sits high in its line box: more room above
                    // than below puts the ink dead-centre (Ribon, Dec 18).
                    padding: const EdgeInsets.fromLTRB(18, 8, 18, 3),
                    child: DefaultTextHeightBehavior(
                      textHeightBehavior: const TextHeightBehavior(leadingDistribution: TextLeadingDistribution.even),
                      child: AksharaKaraoke(deva: k, times: karaokeTimes ?? const [], size: 22),
                    ),
                  ),
          );
    return GestureDetector(
      key: const ValueKey('player-quote-pill'),
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Stack(
          children: [
            Positioned.fill(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [Color(0xD10B0B0D), Color(0xD10B0B0D), Color(0xD10B0B0D), Color(0xD10B0B0D)],
                      stops: [0, .22, .75, 1],
                    ),
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: ImageFiltered(
                  imageFilter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                  child: CustomPaint(painter: _PillGlowPainter()),
                ),
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(color: const Color(0x33FFFFFF), width: .8),
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x1AFFFFFF), Color(0x00FFFFFF), Color(0x0FFFFFFF)],
                    ),
                  ),
                ),
              ),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 80),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 14, 22, 14),
                child: SizedBox(height: 52, child: Center(child: body)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PillGlowPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final h = s.height;
    final p = Paint();
    p.color = const Color(0xFFFF4A5C);
    canvas.drawOval(Rect.fromCenter(center: Offset(h * .05, h * .55), width: h * .45, height: h * .75), p);
    p.color = const Color(0x66B04A8C);
    canvas.drawOval(Rect.fromCenter(center: Offset(h * .45, h * .78), width: h * .7, height: h * .35), p);
    p.color = const Color(0x8C9FB4FF);
    canvas.drawOval(Rect.fromCenter(center: Offset(s.width - h * .1, h * .45), width: h * .55, height: h * .55), p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// The bottom row: "Listening… / elapsed" (left), the iridescent play orb
/// (centre) and "Learned / %" (right).
class SottoBottomRow extends StatelessWidget {
  const SottoBottomRow({
    super.key,
    required this.playing,
    required this.onPlay,
    required this.learnedPercent,
  });
  final bool playing;
  final VoidCallback onPlay;
  final int learnedPercent;

  static String _clock(Duration? d) {
    final s = (d ?? Duration.zero).inSeconds;
    return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    const label = TextStyle(color: kSottoGrey, fontSize: 12.5, fontWeight: FontWeight.w400, height: 1.25);
    const value = TextStyle(color: kSottoInk, fontSize: 14.5, fontWeight: FontWeight.w400, height: 1.3);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: SizedBox(
      height: 84,
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(playing ? 'Listening\u2026' : 'Paused', key: const ValueKey('player-listening-label'), style: label),
                ValueListenableBuilder<Duration?>(
                  valueListenable: WordVoice.instance.position,
                  builder: (_, pos, __) => Text(_clock(pos), key: const ValueKey('player-elapsed'), style: value),
                ),
              ],
            ),
          ),
          Semantics(
            button: true,
            label: playing ? 'Pause' : 'Play',
            child: GestureDetector(
              key: const ValueKey('player-orb-play'),
              onTap: onPlay,
              child: AnimatedScale(
                scale: playing ? 1.0 : .94,
                duration: const Duration(milliseconds: 260),
                child: Container(
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [BoxShadow(color: Color(0x405AA7EC), blurRadius: 24, spreadRadius: 1)],
                  ),
                  child: SottoIridescent(size: 70, live: playing),
                ),
              ),
            ),
          ),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Text('Learned', style: label),
                Text('$learnedPercent%', key: const ValueKey('player-learned'), style: value),
              ],
            ),
          ),
        ],
      ),
    ),
    );
  }
}
