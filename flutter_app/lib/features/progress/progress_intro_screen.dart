/// First-open guide for My Progress.
///
/// Layout follows the Projector Control "Configure Your Resolution" screen:
/// bright orange light, a soft meditating silhouette, fine vertical lines,
/// a ruler that bulges at the selected value, a two-tone headline, and the
/// bottom pill with back, confirm, and skip. The scale sets the daily goal.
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
      backgroundColor: const Color(0xFF2A1008),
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
                  Color(0x18FFFFFF),
                  Color(0x00000000),
                  Color(0x662A1008),
                  Color(0xF21A0A04),
                ],
                stops: [0, 0.42, 0.64, 1],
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
            top: upper - 28,
            height: 36,
            child: const CustomPaint(painter: _DashedEdge()),
          ),
          Positioned(
            left: 0,
            top: pad.top + 8,
            height: upper - pad.top - 36,
            width: 250,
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
            right: 18,
            bottom: 18 + pad.bottom,
            height: 78,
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

/// Bottom pill from the projector screen: back chevron, white check, and skip.
class _IntroBar extends StatelessWidget {
  const _IntroBar({required this.onBack, required this.onNext, required this.onSkip});
  final VoidCallback onBack;
  final VoidCallback onNext;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Positioned(
          left: 28,
          right: 0,
          top: 8,
          bottom: 8,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0x66C4A090),
              borderRadius: BorderRadius.circular(36),
            ),
          ),
        ),
        Positioned(
          left: 0,
          child: _GhostCircle(
            key: const ValueKey('progress-intro-back'),
            onTap: onBack,
            child: const Icon(Icons.chevron_left_rounded, color: Color(0xEEFFFFFF), size: 26),
          ),
        ),
        Positioned(
          left: 36,
          child: GestureDetector(
            key: const ValueKey('progress-intro-next'),
            onTap: onNext,
            child: Container(
              width: 68,
              height: 68,
              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
              child: const Icon(Icons.check_rounded, color: Color(0xFF3A3A3A), size: 30),
            ),
          ),
        ),
        const Positioned(
          left: 124,
          child: Row(
            children: [
              Icon(Icons.chevron_right_rounded, color: Color(0x55FFFFFF), size: 22),
              Icon(Icons.chevron_right_rounded, color: Color(0x88FFFFFF), size: 22),
              Icon(Icons.chevron_right_rounded, color: Color(0xCCFFFFFF), size: 22),
            ],
          ),
        ),
        Positioned(
          right: 8,
          child: GestureDetector(
            key: const ValueKey('progress-intro-skip'),
            onTap: onSkip,
            child: Container(
              width: 48,
              height: 48,
              decoration: const BoxDecoration(color: Color(0x55FFFFFF), shape: BoxShape.circle),
              child: const Icon(Icons.check_rounded, color: Color(0xCCFFFFFF), size: 22),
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

class _DashedEdge extends CustomPainter {
  const _DashedEdge();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0x66FFFFFF)
      ..strokeWidth = 1;
    const dash = 7.0;
    const gap = 6.0;
    const y0 = 8.0;
    final y1 = size.height - 6;
    var x = 18.0;
    while (x < size.width - 18) {
      final t0 = x / size.width;
      final t1 = math.min(x + dash, size.width - 18) / size.width;
      canvas.drawLine(Offset(x, y0 + (y1 - y0) * t0), Offset(x + dash, y0 + (y1 - y0) * t1), paint);
      x += dash + gap;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Ruler that stays vertical and bulges at the selected daily goal.
class _GoalScale extends StatelessWidget {
  const _GoalScale({required this.value, required this.onChanged});
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onVerticalDragUpdate: (d) {
        final next = (value - d.delta.dy / 36).round().clamp(ProgressGoal.minGoal, ProgressGoal.maxGoal);
        onChanged(next);
      },
      child: CustomPaint(
        painter: _ScalePainter(value),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _ScalePainter extends CustomPainter {
  _ScalePainter(this.value);
  final int value;

  static const _span = ProgressGoal.maxGoal - ProgressGoal.minGoal;

  Offset _point(Size size, double t) {
    final y = size.height * (0.04 + t * 0.92);
    final selectedT = (ProgressGoal.maxGoal - value) / _span;
    final bulge = math.exp(-math.pow((t - selectedT) / 0.11, 2)) * 26;
    return Offset(46 + bulge, y);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final curve = Paint()
      ..color = const Color(0xE6FFFFFF)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path();
    const steps = 56;
    for (var i = 0; i <= steps; i++) {
      final p = _point(size, i / steps);
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    canvas.drawPath(path, curve);

    for (var g = ProgressGoal.maxGoal; g >= ProgressGoal.minGoal; g--) {
      final t = (ProgressGoal.maxGoal - g) / _span;
      final p = _point(size, t);
      final selected = g == value;
      final tick = Paint()
        ..color = selected ? Colors.white : const Color(0x77FFFFFF)
        ..strokeWidth = selected ? 1.4 : 1;
      canvas.drawLine(Offset(p.dx + 6, p.dy), Offset(p.dx + (selected ? 22 : 14), p.dy), tick);

      if (!selected) {
        final fade = (1 - ((g - value).abs() / _span) * 0.35).clamp(0.62, 0.92);
        final label = TextPainter(
          text: TextSpan(
            text: '$g',
            style: ProgressLook.text(size: 14, weight: FontWeight.w400, color: Color.fromRGBO(255, 255, 255, fade)),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        label.paint(canvas, Offset(p.dx + 28, p.dy - label.height / 2));
      }
    }

    final selectedT = (ProgressGoal.maxGoal - value) / _span;
    final sp = _point(size, selectedT);
    final handle = Paint()..color = const Color(0x55FFFFFF);
    canvas.drawCircle(Offset(sp.dx - 28, sp.dy), 16, handle);
    final dots = TextPainter(
      text: TextSpan(text: '···', style: ProgressLook.text(size: 16, weight: FontWeight.w600, color: Colors.white, height: 1)),
      textDirection: TextDirection.ltr,
    )..layout();
    dots.paint(canvas, Offset(sp.dx - 28 - dots.width / 2, sp.dy - dots.height / 2 - 1));

    final selected = TextPainter(
      text: TextSpan(
        text: '$value',
        style: ProgressLook.text(size: 58, weight: FontWeight.w400, color: Colors.white, height: 1),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    selected.paint(canvas, Offset(sp.dx + 30, sp.dy - selected.height * 0.52));
    final unit = TextPainter(
      text: TextSpan(text: 'words', style: ProgressLook.text(size: 13, color: const Color(0xDDFFFFFF))),
      textDirection: TextDirection.ltr,
    )..layout();
    unit.paint(canvas, Offset(sp.dx + 34, sp.dy + 16));
  }

  @override
  bool shouldRepaint(covariant _ScalePainter old) => old.value != value;
}
