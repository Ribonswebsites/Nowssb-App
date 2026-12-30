/// First-open guide for My Progress.
///
/// Layout follows the Projector Control setup screen: warm orange film,
/// a curved scale on the left, a two-tone headline, a short caption, step
/// dashes, and a check control at the bottom. The scale sets the daily
/// practice goal.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../data/app_haptics.dart';
import '../../media/nwsb_video.dart';
import '../../media/video_pool.dart';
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
      backgroundColor: const Color(0xFF1A0C04),
      body: Stack(
        fit: StackFit.expand,
        children: [
          const NwsbVideo(
            asset: 'assets/progress/intro_loop.mp4',
            poster: 'assets/progress/intro_loop-poster.webp',
            fit: BoxFit.cover,
            priority: ClipPriority.feature,
            loop: true,
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x33000000), Color(0x00000000), Color(0x99000000)],
                stops: [0, 0.45, 1],
              ),
            ),
          ),
          Positioned(
            left: 0,
            top: pad.top + 28,
            bottom: 230,
            width: 168,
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
            right: 22,
            bottom: 148 + pad.bottom,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(step.lead, style: ProgressLook.text(size: 44, weight: FontWeight.w500, color: Colors.white, height: 0.95)),
                Text(step.rest, style: ProgressLook.text(size: 44, weight: FontWeight.w400, color: const Color(0x88FFFFFF), height: 0.95)),
                const SizedBox(height: 10),
                Text(step.caption, style: ProgressLook.text(size: 14, weight: FontWeight.w400, color: const Color(0xBBFFFFFF), height: 1.35)),
                const SizedBox(height: 16),
                Row(
                  children: [
                    for (var i = 0; i < _steps.length; i++)
                      Container(
                        width: i == _step ? 18 : 10,
                        height: 3,
                        margin: const EdgeInsets.only(right: 5),
                        decoration: BoxDecoration(
                          color: i == _step ? Colors.white : const Color(0x66FFFFFF),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          Positioned(
            left: 18,
            right: 18,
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
                  child: const Icon(Icons.close_rounded, color: Color(0xCCFFFFFF), size: 22),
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
        width: 74,
        height: 74,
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
          border: Border.all(color: const Color(0x55FFFFFF)),
        ),
        child: Center(child: child),
      ),
    );
  }
}

/// Curved vertical scale. Dragging up or down changes the daily goal.
class _GoalScale extends StatelessWidget {
  const _GoalScale({required this.value, required this.onChanged});
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onVerticalDragUpdate: (d) {
        final next = (value - d.delta.dy / 28).round().clamp(ProgressGoal.minGoal, ProgressGoal.maxGoal);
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

  @override
  void paint(Canvas canvas, Size size) {
    const cx = 8.0;
    final cy = size.height * 0.40;
    const radius = 118.0;
    final tick = Paint()
      ..color = const Color(0xCCFFFFFF)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    final faint = Paint()
      ..color = const Color(0x66FFFFFF)
      ..strokeWidth = 1;

    for (var step = 0; step <= 28; step++) {
      final t = step / 28;
      final angle = -0.95 + t * 1.9;
      final major = step % 4 == 0;
      final g = ProgressGoal.minGoal + step ~/ 4;
      final selectedTick = major && g == value;
      final inner = radius - (selectedTick ? 18 : major ? 12 : 6);
      final outer = radius;
      final a = Offset(cx + math.cos(angle) * inner, cy + math.sin(angle) * inner);
      final b = Offset(cx + math.cos(angle) * outer, cy + math.sin(angle) * outer);
      canvas.drawLine(a, b, selectedTick || major ? tick : faint);
      if (!major || g > ProgressGoal.maxGoal) continue;
      final label = TextPainter(
        text: TextSpan(
          text: '$g',
          style: ProgressLook.text(
            size: selectedTick ? 13 : 11,
            weight: selectedTick ? FontWeight.w700 : FontWeight.w500,
            color: selectedTick ? Colors.white : const Color(0x99FFFFFF),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final lp = Offset(cx + math.cos(angle) * (outer + 10), cy + math.sin(angle) * (outer + 10) - label.height / 2);
      label.paint(canvas, lp);
    }

    final selectedAngle = -0.95 + ((value - ProgressGoal.minGoal) / (ProgressGoal.maxGoal - ProgressGoal.minGoal)) * 1.9;
    final selected = TextPainter(
      text: TextSpan(
        text: '$value',
        style: ProgressLook.text(size: 46, weight: FontWeight.w500, color: Colors.white),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final sx = cx + math.cos(selectedAngle) * (radius + 28);
    final sy = cy + math.sin(selectedAngle) * (radius + 28);
    selected.paint(canvas, Offset(sx, sy - selected.height * 0.62));
    final unit = TextPainter(
      text: TextSpan(text: 'words', style: ProgressLook.text(size: 12, color: const Color(0xCCFFFFFF))),
      textDirection: TextDirection.ltr,
    )..layout();
    unit.paint(canvas, Offset(sx + 2, sy + 8));
  }

  @override
  bool shouldRepaint(covariant _ScalePainter old) => old.value != value;
}
