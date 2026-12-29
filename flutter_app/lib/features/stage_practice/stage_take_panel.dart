// What the Player's practice sheet shows for a teacher-recorded stage after a
// take: the score (counted up in a ring), one word, and on request the
// teacher's waveform with the weak spots marked and a plain line for each.
import 'package:nowssb/widgets/nowssb_icon.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HapticFeedback;

import '../../pronunciation/shabda/shabda_practice.dart';
import '../../pronunciation/shabda/shabda_scorer.dart' show SegmentError;
import 'stage_checklist.dart';
import 'stage_pack.dart';
import 'stage_progress.dart';
import 'stage_scoring.dart';
import '../../screens/sotto/sotto_kit.dart';

const _kMuted = Color(0x99FFFFFF);

/// Stage 1 → 2 → 3: passed, the one in play, open, and not recorded yet.
class StageProgressStrip extends StatelessWidget {
  const StageProgressStrip({super.key, required this.pack, required this.current, this.admin = false});
  final StagePack pack;
  final int current;
  final bool admin;

  @override
  Widget build(BuildContext context) {
    final progress = StageProgressStore.instance;
    final numbers = <int>{for (final s in pack.stages) s.number, ...pack.comingSoon}.toList()..sort();
    final passed = progress.passedCount(pack.wordKey);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      Text(
          '${pack.stages.length} recorded ${pack.stages.length == 1 ? 'stage' : 'stages'}, all open'
          '${passed > 0 ? ' · $passed passed' : ''}',
          key: const ValueKey('stage-progress-label'),
          style: const TextStyle(color: _kMuted, fontSize: 11.5, fontWeight: FontWeight.w600)),
      const SizedBox(height: 6),
      Wrap(spacing: 6, runSpacing: 6, children: [
        for (final n in numbers) _chip(n, progress),
      ]),
    ]);
  }

  Widget _chip(int n, StageProgressStore progress) {
    final recorded = pack.stages.any((s) => s.number == n);
    final rec = progress.record(pack.wordKey, n);
    // Every recorded stage is open; only one not recorded yet is locked.
    final open = recorded;
    final here = n == current;
    final Color fill = here ? Colors.white : const Color(0x14FFFFFF);
    final Color ink = here ? const Color(0xFF0B0B10) : (rec.passed ? Colors.white : (open ? Colors.white : const Color(0x80FFFFFF)));
    return Container(
      key: ValueKey('stage-chip-$n'),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: here ? Colors.white : const Color(0x33FFFFFF)),
      ),
      child: Text.rich(
        TextSpan(children: [
          if (rec.passed && !here)
            WidgetSpan(alignment: PlaceholderAlignment.middle, child: Padding(padding: const EdgeInsets.only(right: 3), child: IconlyIcon(Icons.check_rounded, size: 13, color: ink))),
          if (!open)
            WidgetSpan(alignment: PlaceholderAlignment.middle, child: Padding(padding: const EdgeInsets.only(right: 3), child: IconlyIcon(Icons.lock_rounded, size: 12, color: ink))),
          TextSpan(text: recorded ? 'Stage $n' : 'Stage $n · $kStageComingSoon'),
        ]),
        style: TextStyle(color: ink, fontSize: 11.5, fontWeight: FontWeight.w700),
      ),
    );
  }
}

/// The score for one take: a count-up from 0 inside a thin white ring, one
/// word, and "See what to improve", which opens the checklist page.
class StageResultPanel extends StatefulWidget {
  const StageResultPanel({super.key, required this.take, required this.stage, this.title = 'What to improve'});
  final StageTake take;
  final int stage;

  /// Heading of the checklist page (the word).
  final String title;

  @override
  State<StageResultPanel> createState() => _StageResultPanelState();
}

class _StageResultPanelState extends State<StageResultPanel> with SingleTickerProviderStateMixin {
  // One smooth ease-out: fast at first, settling softly on the score, with
  // a light tap when it lands (a firmer one for a pass).
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));
  late final Animation<double> _ease = CurvedAnimation(parent: _c, curve: Curves.easeOutQuart);

  @override
  void initState() {
    super.initState();
    _run();
  }

  void _run() {
    _c.forward(from: 0).whenCompleteOrCancel(() {
      if (!mounted || _c.value < 1 || !widget.take.result.scored) return;
      widget.take.result.passed ? HapticFeedback.mediumImpact() : HapticFeedback.lightImpact();
    });
  }

  @override
  void didUpdateWidget(StageResultPanel old) {
    super.didUpdateWidget(old);
    if (!identical(old.take, widget.take)) _run();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final take = widget.take;
    final r = take.result;
    if (!r.scored) {
      return Column(key: const ValueKey('stage-unscored'), crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(r.headline, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text(r.message, style: const TextStyle(color: Color(0xCCF4F4F5), fontSize: 13, height: 1.35)),
      ]);
    }
    final word = r.overall >= 85 ? 'Great' : (r.passed ? 'Close' : 'Try again');
    int sub(String key, int fallback) {
      for (final s in r.subs) {
        if (s.key == key) return s.value.clamp(0, 100);
      }
      return fallback.clamp(0, 100);
    }

    final sounds = sub('sounds', r.overall);
    final rhythm = sub('rhythm', r.overall);
    final pitch = sub('pitch', r.overall);
    final completeness = sub('completeness', r.overall);
    final raw = widget.title.trim();
    final title = raw.isEmpty
        ? 'Your word'
        : raw.split(RegExp(r'\s+')).map((p) => p.isEmpty ? p : '${p[0].toUpperCase()}${p.substring(1).toLowerCase()}').join(' ');
    final fade = CurvedAnimation(parent: _c, curve: const Interval(.45, 1));

    // Dg71f7ECDBV Slide 7 Score bento: 1 wide atmospheric amber-to-navy score
    // card with dot-matrix numeral + dark liquid-glass pill button, and 2
    // luminous square metric cards below (cobalt-to-coral & frosted slate)
    // with dot-matrix numbers and glowing lime delta triangles.
    return Column(
      key: const ValueKey('stage-result'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Top wide luminous atmospheric score card (Slide 7: Latest Calm Moment)
        Container(
          key: const ValueKey('stage-score-ring'),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            boxShadow: const [
              BoxShadow(
                color: Color(0x400E1B3A),
                blurRadius: 28,
                spreadRadius: -6,
                offset: Offset(0, 14),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(30),
            child: CustomPaint(
              foregroundPainter: const LiquidGlassRimPainter(
                radius: 30,
                strokeWidth: 1.25,
                topLeftColor: Color(0x66FFFFFF),
                bottomRightColor: Color(0x3884B8FF),
                midColor: Color(0x18FFFFFF),
              ),
              child: Stack(
                children: [
                  // Base midnight-navy to cool slate-blue vertical wash
                  const Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: [0.0, 0.52, 1.0],
                          colors: [
                            Color(0xFF4D5D73),
                            Color(0xFF283A57),
                            Color(0xFF0E1629),
                          ],
                        ),
                      ),
                    ),
                  ),
                  // Warm molten golden-amber atmospheric bloom across top-center
                  const Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: Alignment(-0.08, -0.92),
                          radius: 1.15,
                          stops: [0.0, 0.45, 0.85, 1.0],
                          colors: [
                            Color(0xFFE08E18),
                            Color(0xCCA86314),
                            Color(0x334E5E75),
                            Color(0x00000000),
                          ],
                        ),
                      ),
                    ),
                  ),
                  // Soft icy slate highlight on upper-right edge
                  const Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: Alignment(0.95, 0.05),
                          radius: 0.9,
                          colors: [
                            Color(0x557E97B4),
                            Color(0x00000000),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 18, 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.spa_outlined, color: Color(0xE6FFFFFF), size: 17),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '$title  ·  Stage ${widget.stage}',
                                key: const ValueKey('stage-result-word'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w500,
                                  letterSpacing: -0.2,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        AnimatedBuilder(
                          animation: _ease,
                          builder: (_, __) {
                            final shown = '${(r.overall * _ease.value).round()}';
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Stack(
                                  alignment: Alignment.centerLeft,
                                  children: [
                                    SottoDotMatrixText(shown, dotSize: 4.8, dotGap: 2.2, charGap: 7.0),
                                    // Real Text kept for score assertions.
                                    Opacity(
                                      opacity: 0,
                                      child: Text(shown, key: const ValueKey('stage-score'), style: const TextStyle(fontSize: 40)),
                                    ),
                                  ],
                                ),
                                const SizedBox(width: 8),
                                const Padding(
                                  padding: EdgeInsets.only(bottom: 3),
                                  child: Text(
                                    'SCORE',
                                    style: TextStyle(
                                      color: Color(0x99FFFFFF),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 16),
                        FadeTransition(
                          opacity: fade,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      word,
                                      key: const ValueKey('stage-verdict'),
                                      style: const TextStyle(
                                        color: Color(0xE6FFFFFF),
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: -0.1,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      r.passed ? 'Passed Stage ${widget.stage}' : 'Completeness $completeness of 100',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Color(0x99D8E2F0),
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w400,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (r.score != null) ...[
                                const SizedBox(width: 12),
                                Semantics(
                                  button: true,
                                  label: 'See what to improve',
                                  child: GestureDetector(
                                    key: const ValueKey('stage-improve-btn'),
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () => openStageChecklist(context, take, title: widget.title),
                                    child: Container(
                                      height: 44,
                                      padding: const EdgeInsets.symmetric(horizontal: 22),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(999),
                                        gradient: const LinearGradient(
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                          colors: [
                                            Color(0xCC0A1124),
                                            Color(0xCC132347),
                                          ],
                                        ),
                                        border: Border.all(color: const Color(0x4D9CC0FF), width: 1),
                                        boxShadow: const [
                                          BoxShadow(color: Color(0x44000000), blurRadius: 14, offset: Offset(0, 6)),
                                        ],
                                      ),
                                      alignment: Alignment.center,
                                      child: const Text(
                                        'Details',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w500,
                                          letterSpacing: -0.1,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        // Bottom 2 luminous square bento cards (Slide 7: cobalt-to-coral & frosted slate)
        FadeTransition(
          opacity: fade,
          child: Row(
            children: [
              Expanded(
                child: _SottoScoreSquareCard(
                  icon: Icons.graphic_eq_rounded,
                  label: 'Sounds',
                  value: '$sounds',
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: [0.0, 0.48, 1.0],
                    colors: [
                      Color(0xFF1F2B9E),
                      Color(0xFF6368B8),
                      Color(0xFFD98B83),
                    ],
                  ),
                  rimGlow: const Color(0xFFD98B83),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _SottoScoreSquareCard(
                  icon: Icons.multitrack_audio_rounded,
                  label: 'Rhythm',
                  value: '$rhythm',
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: [0.0, 0.55, 1.0],
                    colors: [
                      Color(0xFF4B525C),
                      Color(0xFF6A727C),
                      Color(0xFF969DA6),
                    ],
                  ),
                  rimGlow: const Color(0xFFB8C0CA),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Square luminous score card matching Slide 7 of Dg71f7ECDBV (Stress Level /
/// Voice Raise): rounded glass square, centered minimal icon + label, dot-matrix
/// LED value, and glowing lime-yellow delta triangle.
class _SottoScoreSquareCard extends StatelessWidget {
  const _SottoScoreSquareCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.gradient,
    required this.rimGlow,
  });

  final IconData icon;
  final String label;
  final String value;
  final Gradient gradient;
  final Color rimGlow;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 150,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: rimGlow.withValues(alpha: 0.22),
            blurRadius: 22,
            spreadRadius: -6,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: CustomPaint(
          foregroundPainter: LiquidGlassRimPainter(
            radius: 32,
            strokeWidth: 1.25,
            topLeftColor: Colors.white.withValues(alpha: 0.55),
            bottomRightColor: rimGlow.withValues(alpha: 0.45),
            midColor: Colors.white.withValues(alpha: 0.16),
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(gradient: gradient),
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0.0, 0.35, 1.0],
                  colors: [
                    Colors.white.withValues(alpha: 0.16),
                    Colors.white.withValues(alpha: 0.02),
                    Colors.transparent,
                  ],
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, color: Colors.white.withValues(alpha: 0.92), size: 20),
                    const SizedBox(height: 8),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                        letterSpacing: -0.1,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        SottoDotMatrixText(value, dotSize: 4.0, dotGap: 1.9, charGap: 5.5),
                        const SizedBox(width: 5),
                        const Padding(
                          padding: EdgeInsets.only(bottom: 2),
                          child: _LimeDelta(),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LimeDelta extends StatelessWidget {
  const _LimeDelta();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(7, 6),
      painter: _LimeDeltaPainter(),
    );
  }
}

class _LimeDeltaPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width / 2, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = const Color(0xFFDDF255));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _Metric extends StatelessWidget {
  const _Metric({required this.value, required this.label, required this.align});
  final int value;
  final String label;
  final CrossAxisAlignment align;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: align,
      children: [
        SottoDotMatrixText('$value', dotSize: 3.6, dotGap: 1.8, charGap: 5.4),
        const SizedBox(height: 9),
        Text(label, style: const TextStyle(color: kSottoMuted, fontSize: 13)),
      ],
    );
  }
}

/// Thin completeness line: a dark-glass start dot, a hairline track and a
/// soft white luminous fill up to the completeness point.
class _CompletenessLine extends StatelessWidget {
  const _CompletenessLine({required this.value, required this.animation});
  final double value;
  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 16,
      child: AnimatedBuilder(
        animation: animation,
        builder: (_, __) => CustomPaint(painter: _CompletenessPainter(value * animation.value)),
      ),
    );
  }
}

class _CompletenessPainter extends CustomPainter {
  _CompletenessPainter(this.v);
  final double v;

  @override
  void paint(Canvas canvas, Size size) {
    final cy = size.height / 2;
    const startX = 8.0;
    final endX = size.width - 8;
    final x = startX + (endX - startX) * v.clamp(0.0, 1.0);
    canvas.drawLine(Offset(startX, cy), Offset(endX, cy), Paint()
      ..color = const Color(0x1FFFFFFF)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round);
    if (x > startX) {
      final rect = Rect.fromLTWH(startX, 0, math.max(1, x - startX), 1);
      canvas.drawLine(Offset(startX, cy), Offset(x, cy), Paint()
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3)
        ..color = const Color(0x40FFFFFF));
      canvas.drawLine(Offset(startX, cy), Offset(x, cy), Paint()
        ..shader = const LinearGradient(colors: [Color(0xB3FFFFFF), Color(0xFFFFFFFF)]).createShader(rect)
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round);
    }
    canvas.drawCircle(Offset(startX, cy), 4.5, Paint()..color = const Color(0xFF1A1A1E));
    canvas.drawCircle(Offset(startX, cy), 4.5, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0x66FFFFFF));
    canvas.drawCircle(Offset(x, cy), 7.5, Paint()..color = const Color(0x33FFFFFF));
    canvas.drawCircle(Offset(x, cy), 4, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_CompletenessPainter old) => old.v != v;
}

/// The dial behind the score, in the Live Practice language: a pure-black
/// face, a thin ring, crisp radial tick marks all around, and a thin
/// luminous cool-white arc that sweeps clockwise from the top to the score.
class _ScoreDial extends CustomPainter {
  _ScoreDial(this.t, this.target) : super(repaint: t);
  final Animation<double> t;
  final double target;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final outer = math.min(size.width, size.height) / 2 - 1;
    final sweep = (t.value * target).clamp(0.0, 1.0);

    // Soft inner glow, very restrained.
    final faceR = outer - 22;
    canvas.drawCircle(c, faceR, Paint()
      ..shader = RadialGradient(
        colors: [const Color(0xFF8FA8FF).withValues(alpha: 0.10), const Color(0x00000000)],
      ).createShader(Rect.fromCircle(center: c, radius: faceR)));

    // Thin ring just inside the ticks.
    canvas.drawCircle(c, faceR, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0x1FFFFFFF));

    // Radial ticks around the whole perimeter.
    const n = 90;
    for (var i = 0; i < n; i++) {
      final a = -math.pi / 2 + i * math.pi * 2 / n;
      final long = i % 5 == 0;
      final len = long ? 11.0 : 6.0;
      final lit = sweep > 0 && i / n <= sweep + 1e-6;
      final p1 = Offset(c.dx + math.cos(a) * outer, c.dy + math.sin(a) * outer);
      final p2 = Offset(c.dx + math.cos(a) * (outer - len), c.dy + math.sin(a) * (outer - len));
      canvas.drawLine(p1, p2, Paint()
        ..color = Colors.white.withValues(alpha: lit ? (long ? 0.85 : 0.55) : (long ? 0.42 : 0.20))
        ..strokeWidth = long ? 1.3 : 0.9
        ..strokeCap = StrokeCap.round);
    }

    // Score arc on the thin ring.
    final arcRect = Rect.fromCircle(center: c, radius: faceR);
    if (sweep > 0) {
      final shader = const SweepGradient(
        startAngle: 0,
        endAngle: math.pi * 2,
        transform: GradientRotation(-math.pi / 2),
        colors: [Color(0xFFFFFFFF), Color(0xFFB9C8FF), Color(0xFFFFFFFF)],
      ).createShader(arcRect);
      canvas.drawArc(arcRect, -math.pi / 2, math.pi * 2 * sweep, false, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6)
        ..color = const Color(0x668FA8FF));
      canvas.drawArc(arcRect, -math.pi / 2, math.pi * 2 * sweep, false, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..shader = shader);
      final ea = -math.pi / 2 + math.pi * 2 * sweep;
      final tip = Offset(c.dx + math.cos(ea) * faceR, c.dy + math.sin(ea) * faceR);
      canvas.drawCircle(tip, 7, Paint()..color = const Color(0x40FFFFFF));
      canvas.drawCircle(tip, 3.2, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(_ScoreDial old) => old.target != target;
}

/// Where in the word the take differed: the teacher's recording drawn as a
/// loudness strip (beginning → ending), each place that differed shaded,
/// and a pointer under the worst one with what went wrong there.
class StageWordPointer extends StatelessWidget {
  const StageWordPointer({super.key, required this.take});
  final StageTake take;

  /// The places to mark, worst first (at most three).
  static List<SegmentError> marks(StageTake take) {
    final s = take.result.score;
    if (s == null) return const [];
    final e = List<SegmentError>.of(s.errors)..sort((a, b) => b.severity.compareTo(a.severity));
    return e.take(3).toList();
  }

  static String _part(double t, double a, double b) {
    final p = (t - a) / math.max(1e-3, b - a);
    return p < 0.34 ? 'beginning' : (p > 0.66 ? 'ending' : 'middle');
  }

  @override
  Widget build(BuildContext context) {
    final s = take.result.score!;
    final a = s.refStart, b = s.refEnd;
    final m = marks(take);
    final lines = improveLines(take);
    return Column(key: const ValueKey('stage-pointer'), crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
          decoration: BoxDecoration(
            color: const Color(0x14FFFFFF),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0x26FFFFFF)),
          ),
          child: SizedBox(
            height: 58,
            child: CustomPaint(
              painter: _PointerPainter(take.refTimes, take.refEnergyDb, a, b, m),
              child: const SizedBox.expand(),
            ),
          ),
        ),
      ),
      const SizedBox(height: 10),
      if (lines.isEmpty)
        const Text('Nothing to fix, well done.',
            key: ValueKey('stage-pointer-note'),
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xE6FFFFFF), fontSize: 13.5, fontWeight: FontWeight.w500, height: 1.35))
      else
        for (var i = 0; i < lines.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(lines[i],
                key: ValueKey(i == 0 ? 'stage-pointer-note' : 'stage-improve-$i'),
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: i == 0 ? const Color(0xF2FFFFFF) : const Color(0xB3FFFFFF),
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                    height: 1.35)),
          ),
    ]);
  }

  static String _how(SegmentError w) {
    final d = w.detail.toLowerCase();
    if (w.kind == 'missing') return 'say every sound';
    if (w.kind == 'timing') {
      return d.contains('fast') || d.contains('short') || d.contains('quick')
          ? 'say it a little slower'
          : (d.contains('slow') || d.contains('long') ? 'say it a little quicker' : 'match the timing');
    }
    if (w.kind == 'pitch') return 'follow the rise and fall';
    return 'copy the sound closely';
  }

  /// One to three short lines, one per weak part of the word, worst first:
  /// "Ending: say it a little quicker." Empty when nothing is weak.
  static List<String> improveLines(StageTake take) {
    final s = take.result.score;
    if (s == null) return const [];
    final seen = <String>{};
    final out = <String>[];
    for (final w in marks(take)) {
      final where = _part((w.start + w.end) / 2, s.refStart, s.refEnd);
      if (!seen.add(where)) continue;
      out.add('${_cap(where)}: ${_how(w)}.');
    }
    return out;
  }

  /// One short, plain sentence: where to focus and what to do there.
  static String plainTip(StageTake take) {
    final s = take.result.score;
    final m = marks(take);
    if (s == null || m.isEmpty) return 'Lovely — it matches the recording. Say it once more to make it stick.';
    final w = m.first;
    final where = _part((w.start + w.end) / 2, s.refStart, s.refEnd);
    final d = w.detail.toLowerCase();
    final String how;
    if (w.kind == 'missing') {
      how = 'say every sound there';
    } else if (w.kind == 'timing') {
      how = d.contains('fast') || d.contains('short') || d.contains('quick')
          ? 'say it a little slower'
          : (d.contains('slow') || d.contains('long') ? 'say it a little quicker' : 'match the timing');
    } else if (w.kind == 'pitch') {
      how = 'follow the rise and fall';
    } else {
      how = 'copy the sound closely';
    }
    return 'Focus on the $where, $how.';
  }

  static String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}

class _PointerPainter extends CustomPainter {
  _PointerPainter(this.times, this.db, this.a, this.b, this.marks);
  final List<double> times;
  final List<double> db;
  final double a;
  final double b;
  final List<SegmentError> marks;

  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height - 14; // room for the pointer under the strip
    final span = math.max(1e-3, b - a);
    double x(double t) => ((t - a) / span).clamp(0.0, 1.0) * size.width;
    // Shaded places that differed (worst darkest).
    for (var i = marks.length - 1; i >= 0; i--) {
      final e = marks[i];
      final p = Paint()..color = const Color(0x1FFFFFFF);
      canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTRB(x(e.start), 0, math.max(x(e.end), x(e.start) + 3), h), const Radius.circular(4)), p);
    }
    // The teacher's recording as bars.
    const bars = 56;
    final bw = size.width / bars;
    final bar = Paint()..color = const Color(0x99FFFFFF);
    for (var k = 0; k < bars; k++) {
      final t0 = a + span * k / bars, t1 = a + span * (k + 1) / bars;
      var v = -80.0;
      for (var j = 0; j < times.length && j < db.length; j++) {
        if (times[j] >= t0 && times[j] < t1) v = math.max(v, db[j]);
      }
      final lvl = ((v + 60) / 60).clamp(0.04, 1.0);
      final bh = h * lvl;
      canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(k * bw + bw * .2, (h - bh) / 2, bw * .6, bh), const Radius.circular(2)), bar);
    }
    // The pointer: a triangle under the worst place.
    for (final e in marks) {
      final cx = (x(e.start) + x(e.end)) / 2;
      final tri = Path()
        ..moveTo(cx, h + 2)
        ..lineTo(cx - 7, size.height)
        ..lineTo(cx + 7, size.height)
        ..close();
      canvas.drawPath(tri, Paint()..color = Colors.white);
      canvas.drawLine(Offset(cx, 0), Offset(cx, h), Paint()
        ..color = Colors.white
        ..strokeWidth = 1.5);
    }
  }

  @override
  bool shouldRepaint(_PointerPainter old) => old.marks != marks || old.db != db;
}
