/// First-open guide for My Progress.
///
/// Layout follows the Projector Control "Configure Your Resolution" screen:
/// warm peach light fading to deep brown, a soft meditating silhouette, fine
/// lines, a ruler whose selected value stays fixed while the scale scrolls,
/// a two-tone headline, and a bottom control with a separate back circle and
/// a track that holds the white knob, chevrons, and end button. The scale
/// sets the daily goal.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../data/app_haptics.dart';
import 'progress_goal.dart';
import 'progress_look.dart';

class ProgressIntroScreen extends StatefulWidget {
  const ProgressIntroScreen({super.key, this.onFinished});

  final VoidCallback? onFinished;

  @override
  State<ProgressIntroScreen> createState() => _ProgressIntroScreenState();
}

class _IntroStep {
  const _IntroStep(this.lead, this.rest, this.caption);
  final String lead;
  final String rest;
  final String caption;
}

const _steps = <_IntroStep>[
  _IntroStep(
    'Set Your',
    'Daily Goal',
    'Drag the scale to choose how many words finish today.',
  ),
  _IntroStep(
    'Open Your',
    'Schedule',
    'Today’s routine sits on the map. Slide to start a word.',
  ),
  _IntroStep(
    'Mark It',
    'Done',
    'A tick here is the same tick in My Routine, and it stays.',
  ),
  _IntroStep(
    'Read Your',
    'Numbers',
    'Streak, minutes and words stay on this page, from real practice.',
  ),
];

class _ProgressIntroScreenState extends State<ProgressIntroScreen> {
  int _step = 0;
  late int _goal;

  @override
  void initState() {
    super.initState();
    _goal = ProgressGoal.instance.goal;
  }

  Future<void> _finish() async {
    await ProgressGoal.instance.setGoal(_goal);
    await ProgressGoal.instance.markIntroSeen();
    widget.onFinished?.call();
  }

  void _next() {
    AppHaptics.selection();
    if (_step >= _steps.length - 1) {
      _finish();
      return;
    }
    setState(() => _step++);
  }

  void _back() {
    AppHaptics.selection();
    if (_step == 0) {
      _finish();
      return;
    }
    setState(() => _step--);
  }

  @override
  Widget build(BuildContext context) {
    final step = _steps[_step];
    final pad = MediaQuery.paddingOf(context);
    final size = MediaQuery.sizeOf(context);
    final upper = size.height * 0.62;
    return Scaffold(
      backgroundColor: const Color(0xFF1A0A06),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset('assets/progress/intro_sound.jpg', fit: BoxFit.cover),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x55FFC48A),
                  Color(0x18FFB06A),
                  Color(0x00000000),
                  Color(0x88321408),
                  Color(0xF2140804),
                ],
                stops: [0, 0.22, 0.46, 0.70, 1],
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: upper,
            child: const CustomPaint(painter: _FineLines()),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: upper - 46,
            height: 52,
            child: const CustomPaint(painter: _DashedEdge()),
          ),
          Positioned(
            left: 0,
            top: pad.top + 4,
            height: upper - pad.top - 8,
            width: 268,
            child: _GoalScale(
              value: _goal,
              onChanged: (v) {
                if (v == _goal) return;
                AppHaptics.selection();
                setState(() => _goal = v);
                ProgressGoal.instance.setGoal(v);
              },
            ),
          ),
          Positioned(
            left: 28,
            right: 24,
            bottom: 118 + pad.bottom,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(step.lead, style: ProgressLook.text(size: 44, weight: FontWeight.w500, color: Colors.white, height: 0.95)),
                          Text(step.rest, style: ProgressLook.text(size: 44, weight: FontWeight.w400, color: const Color(0x99E8D2C4), height: 0.95)),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _StepMarks(step: _step, count: _steps.length),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(step.caption, style: ProgressLook.text(size: 14, weight: FontWeight.w400, color: const Color(0xB3E8D2C4), height: 1.35)),
              ],
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 18 + pad.bottom,
            height: 64,
            child: _IntroBar(
              onBack: _back,
              onNext: _next,
              onSkip: _finish,
            ),
          ),
        ],
      ),
    );
  }
}

class _StepMarks extends StatelessWidget {
  const _StepMarks({required this.step, required this.count});
  final int step;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < count; i++)
          Container(
            width: i == step ? 16 : 10,
            height: 2,
            margin: const EdgeInsets.only(left: 5),
            color: i == step ? Colors.white : const Color(0x66FFFFFF),
          ),
      ],
    );
  }
}

/// Separate back circle, then a track with the white knob fully inside it.
class _IntroBar extends StatelessWidget {
  const _IntroBar({required this.onBack, required this.onNext, required this.onSkip});
  final VoidCallback onBack;
  final VoidCallback onNext;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: _GhostCircle(
            key: const ValueKey('progress-intro-back'),
            onTap: onBack,
            child: const Icon(Icons.chevron_left_rounded, color: Color(0xEEFFFFFF), size: 26),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0x66C4A090),
              borderRadius: BorderRadius.circular(32),
            ),
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Row(
                children: [
                  GestureDetector(
                    key: const ValueKey('progress-intro-next'),
                    onTap: onNext,
                    child: Container(
                      width: 52,
                      height: 52,
                      decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                      child: const Icon(Icons.check_rounded, color: Color(0xFF3A3A3A), size: 26),
                    ),
                  ),
                  const Spacer(),
                  const Row(
                    children: [
                      Icon(Icons.chevron_right_rounded, color: Color(0x55FFFFFF), size: 22),
                      Icon(Icons.chevron_right_rounded, color: Color(0x88FFFFFF), size: 22),
                      Icon(Icons.chevron_right_rounded, color: Color(0xCCFFFFFF), size: 22),
                    ],
                  ),
                  const Spacer(),
                  GestureDetector(
                    key: const ValueKey('progress-intro-skip'),
                    onTap: onSkip,
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: const BoxDecoration(color: Color(0x55FFFFFF), shape: BoxShape.circle),
                      child: const Icon(Icons.check_rounded, color: Color(0xCCFFFFFF), size: 20),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _GhostCircle extends StatelessWidget {
  const _GhostCircle({super.key, required this.onTap, required this.child});
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: const BoxDecoration(color: Color(0x44FFFFFF), shape: BoxShape.circle),
        child: Center(child: child),
      ),
    );
  }
}

/// Fine slanted lines on the upper image only.
class _FineLines extends CustomPainter {
  const _FineLines();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0x18FFFFFF)
      ..strokeWidth = 0.8;
    for (var x = -20.0; x < size.width + 20; x += 9) {
      canvas.drawLine(Offset(x, 0), Offset(x + 18, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Dashed horizon that slopes down toward the right, as on the reference.
class _DashedEdge extends CustomPainter {
  const _DashedEdge();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0x88FFFFFF)
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round;
    const dash = 8.0;
    const gap = 7.0;
    const y0 = 10.0;
    final y1 = size.height - 8;
    var x = 8.0;
    while (x < size.width - 10) {
      final t0 = x / size.width;
      final end = math.min(x + dash, size.width - 10);
      final t1 = end / size.width;
      canvas.drawLine(
        Offset(x, y0 + (y1 - y0) * t0),
        Offset(end, y0 + (y1 - y0) * t1),
        paint,
      );
      x += dash + gap;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Selected value stays at one height. Ticks and numbers scroll past it.
class _GoalScale extends StatefulWidget {
  const _GoalScale({required this.value, required this.onChanged});
  final int value;
  final ValueChanged<int> onChanged;

  @override
  State<_GoalScale> createState() => _GoalScaleState();
}

class _GoalScaleState extends State<_GoalScale> with SingleTickerProviderStateMixin {
  late final AnimationController _slide;
  late Animation<double> _shown;
  double _drag = 0;

  @override
  void initState() {
    super.initState();
    _slide = AnimationController(vsync: this, duration: const Duration(milliseconds: 220));
    _shown = AlwaysStoppedAnimation(widget.value.toDouble());
  }

  @override
  void didUpdateWidget(covariant _GoalScale oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value == widget.value) return;
    final from = _shown.value;
    _shown = Tween<double>(begin: from, end: widget.value.toDouble()).animate(
      CurvedAnimation(parent: _slide, curve: Curves.easeOutCubic),
    );
    _slide.forward(from: 0);
  }

  @override
  void dispose() {
    _slide.dispose();
    super.dispose();
  }

  void _onDrag(DragUpdateDetails d) {
    _drag -= d.delta.dy;
    const step = 34.0;

    var next = widget.value;
    while (_drag >= step && next < ProgressGoal.maxGoal) {
      next++;
      _drag -= step;
    }
    while (_drag <= -step && next > ProgressGoal.minGoal) {
      next--;
      _drag += step;
    }
    if (next != widget.value) widget.onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onVerticalDragUpdate: _onDrag,
      onVerticalDragEnd: (_) => _drag = 0,
      child: AnimatedBuilder(
        animation: _slide,
        builder: (context, _) {
          return CustomPaint(
            painter: _ScalePainter(_shown.value),
            child: const SizedBox.expand(),
          );
        },
      ),
    );
  }
}

class _ScalePainter extends CustomPainter {
  _ScalePainter(this.shown);
  final double shown;

  static const _spacing = 40.0;

  double _focusY(Size size) => size.height * 0.48;

  /// Curve stays put. It bulges to the right at the fixed selected height.
  Offset _line(Size size, double y) {
    final focus = _focusY(size);
    final dy = (y - focus) / 78;
    final bulge = math.exp(-dy * dy) * 34;
    final wave = math.sin(((y - focus) / 120).clamp(-1.4, 1.4)) * 5;
    return Offset(42 + bulge + wave, y);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final focus = _focusY(size);
    final curve = Paint()
      ..color = const Color(0xE6FFFFFF)
      ..strokeWidth = 1.25
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path();
    const steps = 72;
    for (var i = 0; i <= steps; i++) {
      final y = size.height * i / steps;
      final p = _line(size, y);
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    canvas.drawPath(path, curve);

    canvas.save();
    canvas.clipRect(Offset.zero & size);

    for (var g = ProgressGoal.minGoal; g <= ProgressGoal.maxGoal; g++) {
      final y = focus + (shown - g) * _spacing;
      if (y < -20 || y > size.height + 20) continue;
      final p = _line(size, y);
      final dist = (g - shown).abs();
      final near = dist < 0.45;

      final tick = Paint()
        ..color = Color.fromRGBO(255, 255, 255, near ? 0.95 : (0.78 - dist * 0.08).clamp(0.28, 0.72))
        ..strokeWidth = near ? 1.4 : 1;
      canvas.drawLine(Offset(p.dx + 7, y), Offset(p.dx + (near ? 20 : 14), y), tick);

      for (var m = 1; m <= 3; m++) {
        final my = y + m * (_spacing / 4);
        if (my > size.height + 8) break;
        final mp = _line(size, my);
        final minorFade = (0.42 - dist * 0.04).clamp(0.16, 0.40);
        canvas.drawLine(
          Offset(mp.dx + 7, my),
          Offset(mp.dx + 12, my),
          Paint()
            ..color = Color.fromRGBO(255, 255, 255, minorFade)
            ..strokeWidth = 1,
        );
      }

      if (near) continue;
      final fade = (0.92 - dist * 0.16).clamp(0.28, 0.88);
      final label = TextPainter(
        text: TextSpan(
          text: '$g',
          style: ProgressLook.text(size: 15, weight: FontWeight.w400, color: Color.fromRGBO(255, 255, 255, fade)),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      label.paint(canvas, Offset(p.dx + 26, y - label.height / 2));
    }
    canvas.restore();

    final sp = _line(size, focus);
    final dots = TextPainter(
      text: TextSpan(
        text: '···',
        style: ProgressLook.text(size: 18, weight: FontWeight.w600, color: const Color(0xF2FFFFFF), height: 1),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    dots.paint(canvas, Offset(sp.dx - 34 - dots.width / 2, focus - dots.height / 2));

    final selected = shown.round().clamp(ProgressGoal.minGoal, ProgressGoal.maxGoal);
    final value = TextPainter(
      text: TextSpan(
        text: '$selected',
        style: ProgressLook.text(size: 56, weight: FontWeight.w400, color: Colors.white, height: 1),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    value.paint(canvas, Offset(sp.dx + 28, focus - value.height * 0.52));
    final unit = TextPainter(
      text: TextSpan(text: 'words', style: ProgressLook.text(size: 13, color: const Color(0xDDFFFFFF))),
      textDirection: TextDirection.ltr,
    )..layout();
    unit.paint(canvas, Offset(sp.dx + 32, focus + 16));
  }

  @override
  bool shouldRepaint(covariant _ScalePainter old) => old.shown != shown;
}
