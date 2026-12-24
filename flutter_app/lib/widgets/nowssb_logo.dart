/// Bespoke animated NowssB wordmark (Doozy-inspired rounded geometric monoline
/// with a rock-steady organic charcoal pebble 'o' whose inner negative-space
/// eye calmly rests half-closed, opens, and gently glances left -> right -> centre).
library;

import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Animated vector `NowssB` wordmark for the Simple home header and light/dark
/// surfaces. Uses true negative-space geometry (`PathFillType.evenOdd`) so the
/// inner stillness eye cuts cleanly through to any background.
class NowssBLogo extends StatefulWidget {
  const NowssBLogo({
    super.key,
    this.height = 26,
    this.color = const Color(0xFF17171C),
    this.animate = true,
  });

  /// Logical height of the wordmark (aspect ratio is `184 : 48`).
  final double height;

  /// Ink color for both the monoline letters and the solid organic pebble.
  final Color color;

  /// Whether to run the calm Doozy-style inner eye loop (automatically paused
  /// when `MediaQuery.disableAnimationsOf(context)` is true).
  final bool animate;

  static const double aspectRatio = 184.0 / 48.0;

  @override
  State<NowssBLogo> createState() => _NowssBLogoState();
}

class _NowssBLogoState extends State<NowssBLogo>
    with SingleTickerProviderStateMixin {
  /// Full calm idle cycle (~6.2s):
  /// 1.35s half-closed hold -> 0.25s smooth open -> 0.45s centre hold ->
  /// 0.70s glance left + 0.55s hold -> 0.80s glance right + 0.55s hold ->
  /// 0.65s return centre + 0.35s hold -> 0.25s soft blink to half-closed.
  static const Duration _kLoopDuration = Duration(milliseconds: 5900);

  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: _kLoopDuration);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant NowssBLogo oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animate != widget.animate) {
      _syncAnimation();
    }
  }

  void _syncAnimation() {
    final disabled = MediaQuery.disableAnimationsOf(context);
    final shouldRun = widget.animate && !disabled;
    if (shouldRun && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!shouldRun && _controller.isAnimating) {
      _controller.stop();
      // Rest on the open state when reduced-motion is enabled.
      _controller.value = 0.30;
    } else if (!shouldRun && _controller.value == 0.0) {
      _controller.value = 0.30;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final width = widget.height * NowssBLogo.aspectRatio;
    return Semantics(
      label: 'NowssB',
      header: true,
      child: SizedBox(
        key: const ValueKey('nowssb-header-logo'),
        width: width,
        height: widget.height,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => CustomPaint(
            size: Size(width, widget.height),
            painter: _NowssBLogoPainter(
              color: widget.color,
              t: _controller.value,
            ),
          ),
        ),
      ),
    );
  }
}

class _NowssBLogoPainter extends CustomPainter {
  const _NowssBLogoPainter({required this.color, required this.t});

  final Color color;
  final double t;

  static double _easeInOutCubic(double u) {
    final x = u.clamp(0.0, 1.0);
    return x < 0.5 ? 4.0 * x * x * x : 1.0 - math.pow(-2.0 * x + 2.0, 3) / 2.0;
  }

  static double _seg(double a, double b, double phase) =>
      _easeInOutCubic((phase - a) / (b - a));

  /// Inner eye openness (0.30 = calm half-closed crescent, 1.0 = soft open eye).
  /// Normalized over the 5.90s loop:
  /// - 0.000..0.229 (1.35s): calm half-closed hold
  /// - 0.229..0.271 (0.25s): smooth open
  /// - 0.271..0.958 (4.05s): open while gently glancing left -> right -> centre
  /// - 0.958..1.000 (0.25s): soft blink back to half-closed
  double _eyeOpen(double phase) {
    const halfClosed = 0.30;
    if (phase < 0.229) return halfClosed;
    if (phase < 0.271) {
      return halfClosed + (1.0 - halfClosed) * _seg(0.229, 0.271, phase);
    }
    if (phase < 0.958) return 1.0;
    return 1.0 - (1.0 - halfClosed) * _seg(0.958, 1.0, phase);
  }

  /// Gentle inner eye gaze offset inside the rock-steady charcoal pebble:
  /// - 0.000..0.347: centred
  /// - 0.347..0.466 (0.70s): smooth glance left
  /// - 0.466..0.559 (0.55s): hold left
  /// - 0.559..0.695 (0.80s): smooth glance right
  /// - 0.695..0.788 (0.55s): hold right
  /// - 0.788..0.898 (0.65s): smooth return to centre
  /// - 0.898..1.000: hold centre & close
  Offset _gazeOffset(double phase) {
    const left = Offset(-3.3, -0.35);
    const right = Offset(2.3, -0.35);

    if (phase < 0.347) return Offset.zero;
    if (phase < 0.466) {
      final u = _seg(0.347, 0.466, phase);
      return Offset(left.dx * u, left.dy * u);
    }
    if (phase < 0.559) return left;
    if (phase < 0.695) {
      final u = _seg(0.559, 0.695, phase);
      return Offset(
        left.dx + (right.dx - left.dx) * u,
        left.dy + (right.dy - left.dy) * u,
      );
    }
    if (phase < 0.788) return right;
    if (phase < 0.898) {
      final u = _seg(0.788, 0.898, phase);
      return Offset(right.dx * (1.0 - u), right.dy * (1.0 - u));
    }
    return Offset.zero;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 184.0;
    final sy = size.height / 48.0;
    canvas.save();
    canvas.scale(sx, sy);

    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.05
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;

    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    // 1. N (rock-steady)
    final nPath = Path()
      ..moveTo(6.5, 39.5)
      ..lineTo(6.5, 8.5)
      ..lineTo(26.3, 39.5)
      ..lineTo(26.3, 8.5);
    canvas.drawPath(nPath, stroke);

    // 2. Signature Doozy-style solid organic pebble 'o'
    // Outer silhouette stays 100% still; ONLY the crisp inner negative-space
    // eye transitions smoothly (half-closed -> open -> glance left -> right -> centre).
    final open = _eyeOpen(t);
    final gaze = _gazeOffset(t);

    canvas.save();
    canvas.translate(33.5, 15.8);
    canvas.scale(0.96);
    canvas.translate(12.0, 13.0);
    canvas.rotate(-10.0 * math.pi / 180.0);
    canvas.translate(-12.0, -13.0);

    final pebble = Path()..fillType = PathFillType.evenOdd;
    pebble
      ..moveTo(12.2, 1.3)
      ..cubicTo(18.6, 1.1, 23.0, 6.3, 22.8, 13.6)
      ..cubicTo(22.6, 20.5, 18.1, 25.1, 12.0, 25.1)
      ..cubicTo(5.7, 25.1, 1.3, 20.3, 1.5, 13.2)
      ..cubicTo(1.7, 6.1, 6.1, 1.5, 12.2, 1.3)
      ..close();

    // Inner negative-space eye tucked near the bottom under the dark lid.
    final ecx = 13.4 + gaze.dx;
    final ecy = 19.9 + gaze.dy + (1.0 - open) * 0.55;
    final erx = 3.55 + (1.0 - open) * 0.35;
    final ery = 2.85 * open;
    pebble.addOval(Rect.fromCenter(
      center: Offset(ecx, ecy),
      width: erx * 2.0,
      height: ery * 2.0,
    ));

    canvas.drawPath(pebble, fill);
    canvas.restore();

    // 3. w (rock-steady)
    final wPath = Path()
      ..moveTo(62.5, 17.6)
      ..lineTo(68.7, 38.8)
      ..cubicTo(69.0, 39.6, 69.8, 39.6, 70.1, 38.8)
      ..lineTo(76.3, 21.8)
      ..cubicTo(76.6, 21.0, 77.4, 21.0, 77.7, 21.8)
      ..lineTo(83.9, 38.8)
      ..cubicTo(84.2, 39.6, 85.0, 39.6, 85.3, 38.8)
      ..lineTo(91.5, 17.6);
    canvas.drawPath(wPath, stroke);

    // 4. s s (rock-steady)
    for (final tx in const [98.5, 120.2]) {
      final sPath = Path()
        ..moveTo(tx + 15.0, 20.8)
        ..cubicTo(tx + 14.0, 18.4, tx + 11.4, 17.2, tx + 8.5, 17.2)
        ..cubicTo(tx + 4.7, 17.2, tx + 2.1, 19.2, tx + 2.1, 22.0)
        ..cubicTo(tx + 2.1, 25.0, tx + 4.7, 26.4, tx + 8.7, 27.4)
        ..cubicTo(tx + 12.9, 28.4, tx + 15.8, 29.9, tx + 15.8, 33.4)
        ..cubicTo(tx + 15.8, 37.2, tx + 12.7, 39.6, tx + 8.3, 39.6)
        ..cubicTo(tx + 4.7, 39.6, tx + 2.3, 38.0, tx + 1.3, 35.6);
      canvas.drawPath(sPath, stroke);
    }

    // 5. B (rock-steady)
    final bPath = Path()
      ..moveTo(146.5, 8.5)
      ..lineTo(146.5, 39.5)
      ..moveTo(146.5, 8.5)
      ..lineTo(157.5, 8.5)
      ..cubicTo(163.8, 8.5, 166.8, 11.7, 166.8, 15.7)
      ..cubicTo(166.8, 19.7, 163.6, 23.0, 157.2, 23.0)
      ..lineTo(146.5, 23.0)
      ..lineTo(159.2, 23.0)
      ..cubicTo(166.0, 23.0, 169.2, 26.6, 169.2, 31.3)
      ..cubicTo(169.2, 36.1, 165.6, 39.5, 158.8, 39.5)
      ..lineTo(146.5, 39.5);
    canvas.drawPath(bPath, stroke);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _NowssBLogoPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.t != t;
}
