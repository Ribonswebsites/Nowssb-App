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
          final orb = math.min(w, c.maxHeight) * .27;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (r) => const RadialGradient(
                    center: Alignment(-.1, -.1),
                    radius: .78,
                    colors: [Colors.white, Colors.white, Color(0x00FFFFFF)],
                    stops: [0, .62, 1],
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
                top: c.maxHeight * .5 - orb / 2,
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
                  child: Text(
                    'Stage $stage',
                    key: const ValueKey('player-artwork-stage'),
                    style: const TextStyle(color: kSottoGrey, fontSize: 13, fontWeight: FontWeight.w500, height: 1.2),
                  ),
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

/// Halftone dots: an ear-like C swoosh, a diagonal "finger" band from the
/// lower left and faint wave rows to the right — the reference's dotted mesh,
/// drawn as crisp vector dots.
class SottoDotFieldPainter extends CustomPainter {
  const SottoDotFieldPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    const step = 4.6;
    final p = Paint()..isAntiAlias = true;
    final cx = w * .44, cy = h * .45, rx = w * .27, ry = h * .34;
    for (double y = step / 2; y < h; y += step) {
      for (double x = step / 2; x < w; x += step) {
        // Ear: a thick C (ellipse ring), open on the lower right.
        final dx = (x - cx) / rx, dy = (y - cy) / ry;
        final r = math.sqrt(dx * dx + dy * dy);
        final ang = math.atan2(dy, dx);
        final open = (ang > 0.15 && ang < 1.35) ? 0.0 : 1.0;
        final ring = math.exp(-math.pow((r - 1) / .2, 2)) * open;
        final inner = math.exp(-math.pow((r - .55) / .16, 2)) * open * .55;
        // Finger: a diagonal band from the lower left towards the orb.
        final fx = x / w, fy = y / h;
        final along = (fx + (1 - fy)) / 2;
        final dist = ((fy - (1.02 - fx * .78)).abs());
        final finger = math.exp(-math.pow(dist / .07, 2)) * (fx < .52 ? 1.0 : 0.0) * (along > .2 ? 1.0 : 0.0);
        // Wave rows to the right, fading out.
        final wave = (0.5 + 0.5 * math.sin(fy * 26 + math.sin(fx * 7) * 2)) *
            math.max(0.0, (fx - .45) / .55) * math.max(0.0, 1 - (fy - .5).abs() * 2) * .5;
        final v = math.min(1.0, math.max(ring, math.max(inner, math.max(finger * .85, wave))));
        if (v < .06) continue;
        final rad = .3 + v * .85;
        p.color = Color.fromRGBO(255, 255, 255, .08 + v * .6);
        canvas.drawCircle(Offset(x, y), rad, p);
      }
    }
  }

  @override
  bool shouldRepaint(covariant SottoDotFieldPainter oldDelegate) => false;
}

/// The metallic earbud: a brushed silver ring around an iridescent face with
/// three soft white dots.
class SottoEarbud extends StatelessWidget {
  const SottoEarbud({super.key, required this.size});
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: SweepGradient(colors: [
                  Color(0xFF3A3A3F), Color(0xFFE9E9EE), Color(0xFF55555B), Color(0xFF1A1A1D),
                  Color(0xFFBDBDC4), Color(0xFF3A3A3F),
                ]),
                boxShadow: [BoxShadow(color: Color(0xB3000000), blurRadius: 18, offset: Offset(0, 8))],
              ),
            ),
            Padding(
              padding: EdgeInsets.all(size * .09),
              child: SottoIridescent(size: size * .82, glyph: false),
            ),
            for (final o in const [Offset(-.12, .06), Offset(.0, -.1), Offset(.11, .08)])
              Transform.translate(
                offset: Offset(o.dx * size, o.dy * size),
                child: Container(
                  width: size * .16,
                  height: size * .16,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0xE6FFFFFF),
                    boxShadow: [BoxShadow(color: Color(0x99FFFFFF), blurRadius: 6)],
                  ),
                ),
              ),
          ],
        ),
      );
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
            if (rest.isNotEmpty) TextSpan(text: ', $rest', style: const TextStyle(color: kSottoGrey)),
            const TextSpan(text: '\u201D', style: TextStyle(color: kSottoInk)),
          ]),
          key: const ValueKey('player-quote-text'),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textHeightBehavior: const TextHeightBehavior(leadingDistribution: TextLeadingDistribution.even),
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w400,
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
        borderRadius: BorderRadius.circular(24),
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
                      colors: [Color(0xFF3A2A30), Color(0xFF26242A), Color(0xFF222126), Color(0xFF2A2B31)],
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
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: const Color(0x1FFFFFFF)),
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x14FFFFFF), Color(0x00FFFFFF)],
                    ),
                  ),
                ),
              ),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 84),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 22, 20, 22),
                child: Align(alignment: Alignment.centerLeft, widthFactor: 1, child: body),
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
    p.color = const Color(0x40C8D6FF);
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
      height: 96,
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
                  child: SottoIridescent(size: 88, live: playing),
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
