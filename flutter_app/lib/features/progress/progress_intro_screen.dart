/// First-open guide for My Progress.
///
/// Layout follows the Projector Control "Configure Your Resolution" screen:
/// bright orange light, a soft meditating silhouette, fine vertical lines,
/// a curved scale, a two-tone headline, and the bottom back, check, and close
/// controls. The scale sets the daily practice goal.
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
    return Scaffold(
      backgroundColor: const Color(0xFFE07018),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset('assets/progress/intro_sound.jpg', fit: BoxFit.cover),
          const CustomPaint(painter: _FineLines()),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x14FFFFFF), Color(0x00000000), Color(0x33000000)],
                stops: [0, 0.55, 1],
              ),
            ),
          ),
          Positioned(
            left: 0,
            top: pad.top + 18,
            bottom: 268,
            width: 220,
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
            bottom: 132 + pad.bottom,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(step.lead, style: ProgressLook.text(size: 46, weight: FontWeight.w500, color: Colors.white, height: 0.95)),
                Text(step.rest, style: ProgressLook.text(size: 46, weight: FontWeight.w400, color: const Color(0x99FFFFFF), height: 0.95)),
                const SizedBox(height: 10),
                Text(step.caption, style: ProgressLook.text(size: 14, weight: FontWeight.w400, color: const Color(0xCCFFFFFF), height: 1.35)),
              ],
            ),
          ),
          Positioned(
            left: 22,
            right: 22,
            bottom: 22 + pad.bottom,
            child: Row(
              children: [
                _RoundGhost(
                  key: const ValueKey('progress-intro-back'),
                  onTap: _back,
                  child: const Icon(Icons.chevron_left_rounded, color: Colors.white, size: 28),
                ),
                const Spacer(),
                _CheckButton(key: const ValueKey('progress-intro-next'), onTap: _next),
                const Spacer(),
                _RoundGhost(
                  key: const ValueKey('progress-intro-skip'),
                  onTap: _finish,
                  child: const Icon(Icons.close_rounded, color: Color(0xEEFFFFFF), size: 22),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CheckButton extends StatelessWidget {
  const _CheckButton({super.key, required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 76,
        height: 76,
        decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
        child: const Icon(Icons.check_rounded, color: Color(0xFF222222), size: 34),
      ),
    );
  }
}

class _RoundGhost extends StatelessWidget {
  const _RoundGhost({super.key, required this.onTap, required this.child});
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color: const Color(0x33FFFFFF),
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0x66FFFFFF)),
        ),
        child: Center(child: child),
      ),
    );
  }
}

/// Fine vertical lines, lighter than the old stripe overlay.
class _FineLines extends CustomPainter {
  const _FineLines();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0x22FFFFFF)
      ..strokeWidth = 1;
    for (var x = 6.0; x < size.width; x += 7) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Curved scale. Dragging up or down changes the daily goal.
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

  Offset _point(Size size, double t) {
    // Continuous curve that bows toward the left, like the projector scale.
    final y = size.height * (0.08 + t * 0.84);
    final bow = math.sin(t * math.pi) * 34;
    return Offset(86 - bow, y);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final curve = Paint()
      ..color = const Color(0xF2FFFFFF)
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path();
    const steps = 48;
    for (var i = 0; i <= steps; i++) {
      final p = _point(size, i / steps);
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    canvas.drawPath(path, curve);

    const span = ProgressGoal.maxGoal - ProgressGoal.minGoal;
    for (var g = ProgressGoal.maxGoal; g >= ProgressGoal.minGoal; g--) {
      final t = (ProgressGoal.maxGoal - g) / span;
      final p = _point(size, t);
      final selected = g == value;
      final tick = Paint()
        ..color = selected ? Colors.white : const Color(0x88FFFFFF)
        ..strokeWidth = selected ? 1.6 : 1;
      canvas.drawLine(Offset(p.dx - (selected ? 16 : 10), p.dy), Offset(p.dx, p.dy), tick);

      if (!selected) {
        final label = TextPainter(
          text: TextSpan(
            text: '$g',
            style: ProgressLook.text(size: 15, weight: FontWeight.w400, color: const Color(0x99FFFFFF)),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        label.paint(canvas, Offset(p.dx - 22 - label.width, p.dy - label.height / 2));
      }
    }

    final selectedT = (ProgressGoal.maxGoal - value) / span;
    final sp = _point(size, selectedT);
    final selected = TextPainter(
      text: TextSpan(
        text: '$value',
        style: ProgressLook.text(size: 64, weight: FontWeight.w500, color: Colors.white, height: 1),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    selected.paint(canvas, Offset(sp.dx + 16, sp.dy - selected.height * 0.55));
    final unit = TextPainter(
      text: TextSpan(text: 'words', style: ProgressLook.text(size: 13, color: const Color(0xDDFFFFFF))),
      textDirection: TextDirection.ltr,
    )..layout();
    unit.paint(canvas, Offset(sp.dx + 20, sp.dy + 18));
  }

  @override
  bool shouldRepaint(covariant _ScalePainter old) => old.value != value;
}
