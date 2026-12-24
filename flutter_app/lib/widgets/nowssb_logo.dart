/// Bold animated NowssB wordmark for the Simple home header.
///
/// v3 (Ribon shared the Instagram wordmark-craft carousel DhU3qiFHzQd and asked
/// for a moving thing): the bold rounded letters stay. The `o` stays a solid
/// sound-meditation orb, and a bold comma-shaped sound swirl is cut cleanly out
/// of it; the swirl turns slowly and continuously around the centre of the orb,
/// like a tone circling inside a singing bowl. Under the wordmark a bold sound
/// wave flows steadily from left to right, so the motion is obvious at a glance
/// even at header size. Both motions share one seamless loop.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

class NowssBLogo extends StatefulWidget {
  const NowssBLogo({
    super.key,
    this.height = 26,
    this.color = const Color(0xFF17171C),
    this.animate = true,
  });

  /// Logical height of the wordmark (aspect ratio is [aspectRatio]).
  final double height;

  /// Ink colour for the bold letters and the solid sound orb.
  final Color color;

  /// Whether the orb swirl turns and the sound wave flows (paused when the system asks for
  /// reduced motion via `MediaQuery.disableAnimationsOf`).
  final bool animate;

  static const double designWidth = 182.308;
  static const double designHeight = 48.0;
  static const double aspectRatio = designWidth / designHeight;

  @override
  State<NowssBLogo> createState() => _NowssBLogoState();
}

class _NowssBLogoState extends State<NowssBLogo>
    with SingleTickerProviderStateMixin {
  /// One full turn of the orb swirl (the sound wave flows twice per loop).
  static const Duration _kLoop = Duration(milliseconds: 3600);

  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: _kLoop);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(covariant NowssBLogo oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animate != widget.animate) _sync();
  }

  void _sync() {
    final run = widget.animate && !MediaQuery.disableAnimationsOf(context);
    if (run && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!run) {
      if (_controller.isAnimating) _controller.stop();
      _controller.value = 0.0; // resting pose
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
            painter: NowssBLogoPainter(color: widget.color, t: _controller.value),
          ),
        ),
      ),
    );
  }
}

/// Draws the bold NowssB wordmark at animation phase [t] (0..1).
class NowssBLogoPainter extends CustomPainter {
  const NowssBLogoPainter({required this.color, required this.t});

  final Color color;
  final double t;

  // Sound-meditation orb (the `o`).
  static const double _orbCx = 47.252;
  static const double _orbCy = 18.516;
  static const double _orbR = 12.944;

  // Comma-shaped sound swirl cut out of the orb.
  static const double _swirlIn = 3.0;
  static const double _swirlOut = 10.4;
  static const double _swirlSweep = 250 * math.pi / 180;
  static const double _swirlHole = 2.6;

  // Flowing sound wave under the wordmark.
  static const double _waveY = 39.0;
  static const double _waveAmp = 3.4;
  static const double _waveThick = 4.6;
  static const double _waveLen = 44.0;
  static const double _waveX0 = 4.0;
  static const double _waveX1 = 178.0;
  static const double _waveCycles = 2.0;

  // N
  static final Path _letterN = Path()
    ..moveTo(5.375, 30.422)
    ..quadraticBezierTo(3.734, 30.422, 2.867, 29.508)
    ..quadraticBezierTo(2, 28.594, 2, 26.906)
    ..lineTo(2, 0.188)
    ..quadraticBezierTo(2, -1.594, 2.867, -2.531)
    ..quadraticBezierTo(3.734, -3.469, 5.188, -3.469)
    ..quadraticBezierTo(6.453, -3.469, 7.133, -2.977)
    ..quadraticBezierTo(7.812, -2.484, 8.703, -1.359)
    ..lineTo(25.156, 19.594)
    ..lineTo(23.891, 19.594)
    ..lineTo(23.891, 0)
    ..quadraticBezierTo(23.891, -1.641, 24.758, -2.555)
    ..quadraticBezierTo(25.625, -3.469, 27.266, -3.469)
    ..quadraticBezierTo(28.906, -3.469, 29.773, -2.555)
    ..quadraticBezierTo(30.641, -1.641, 30.641, 0)
    ..lineTo(30.641, 27.047)
    ..quadraticBezierTo(30.641, 28.594, 29.844, 29.508)
    ..quadraticBezierTo(29.047, 30.422, 27.688, 30.422)
    ..quadraticBezierTo(26.375, 30.422, 25.602, 29.906)
    ..quadraticBezierTo(24.828, 29.391, 23.938, 28.266)
    ..lineTo(7.531, 7.312)
    ..lineTo(8.75, 7.312)
    ..lineTo(8.75, 26.906)
    ..quadraticBezierTo(8.75, 28.594, 7.906, 29.508)
    ..quadraticBezierTo(7.062, 30.422, 5.375, 30.422)
    ..close();

  // w
  static final Path _w = Path()
    ..moveTo(74.834, 30.422)
    ..quadraticBezierTo(73.428, 30.422, 72.444, 29.742)
    ..quadraticBezierTo(71.459, 29.062, 70.85, 27.562)
    ..lineTo(64.241, 11.203)
    ..quadraticBezierTo(63.725, 9.891, 63.912, 8.883)
    ..quadraticBezierTo(64.1, 7.875, 64.92, 7.242)
    ..quadraticBezierTo(65.741, 6.609, 67.194, 6.609)
    ..quadraticBezierTo(68.412, 6.609, 69.209, 7.195)
    ..quadraticBezierTo(70.006, 7.781, 70.569, 9.422)
    ..lineTo(75.725, 23.156)
    ..lineTo(74.647, 23.156)
    ..lineTo(79.991, 8.812)
    ..quadraticBezierTo(80.366, 7.688, 81.092, 7.148)
    ..quadraticBezierTo(81.819, 6.609, 82.991, 6.609)
    ..quadraticBezierTo(84.162, 6.609, 84.889, 7.172)
    ..quadraticBezierTo(85.616, 7.734, 86.037, 8.812)
    ..lineTo(91.287, 23.156)
    ..lineTo(90.397, 23.156)
    ..lineTo(95.506, 9.234)
    ..quadraticBezierTo(96.069, 7.734, 96.959, 7.172)
    ..quadraticBezierTo(97.85, 6.609, 98.881, 6.609)
    ..quadraticBezierTo(100.194, 6.609, 100.92, 7.266)
    ..quadraticBezierTo(101.647, 7.922, 101.764, 8.953)
    ..quadraticBezierTo(101.881, 9.984, 101.366, 11.203)
    ..lineTo(94.803, 27.562)
    ..quadraticBezierTo(94.241, 29.016, 93.233, 29.719)
    ..quadraticBezierTo(92.225, 30.422, 90.819, 30.422)
    ..quadraticBezierTo(89.459, 30.422, 88.452, 29.719)
    ..quadraticBezierTo(87.444, 29.016, 86.834, 27.562)
    ..lineTo(81.209, 12.938)
    ..lineTo(84.256, 12.938)
    ..lineTo(78.772, 27.516)
    ..quadraticBezierTo(78.209, 28.969, 77.225, 29.695)
    ..quadraticBezierTo(76.241, 30.422, 74.834, 30.422)
    ..close();

  // s1
  static final Path _s1 = Path()
    ..moveTo(115.281, 30.516)
    ..quadraticBezierTo(113.219, 30.516, 111.039, 30.141)
    ..quadraticBezierTo(108.859, 29.766, 107.078, 28.875)
    ..quadraticBezierTo(106.141, 28.406, 105.742, 27.68)
    ..quadraticBezierTo(105.344, 26.953, 105.391, 26.203)
    ..quadraticBezierTo(105.438, 25.453, 105.883, 24.844)
    ..quadraticBezierTo(106.328, 24.234, 107.055, 24.023)
    ..quadraticBezierTo(107.781, 23.812, 108.672, 24.188)
    ..quadraticBezierTo(110.594, 24.984, 112.188, 25.312)
    ..quadraticBezierTo(113.781, 25.641, 115.328, 25.641)
    ..quadraticBezierTo(117.344, 25.641, 118.258, 25.008)
    ..quadraticBezierTo(119.172, 24.375, 119.172, 23.344)
    ..quadraticBezierTo(119.172, 22.406, 118.563, 21.938)
    ..quadraticBezierTo(117.953, 21.469, 116.781, 21.281)
    ..lineTo(111.859, 20.391)
    ..quadraticBezierTo(108.953, 19.875, 107.383, 18.258)
    ..quadraticBezierTo(105.813, 16.641, 105.813, 14.109)
    ..quadraticBezierTo(105.813, 11.766, 107.125, 10.055)
    ..quadraticBezierTo(108.438, 8.344, 110.758, 7.43)
    ..quadraticBezierTo(113.078, 6.516, 116.031, 6.516)
    ..quadraticBezierTo(118.141, 6.516, 119.922, 6.891)
    ..quadraticBezierTo(121.703, 7.266, 123.344, 8.109)
    ..quadraticBezierTo(124.188, 8.531, 124.539, 9.234)
    ..quadraticBezierTo(124.891, 9.938, 124.774, 10.688)
    ..quadraticBezierTo(124.656, 11.438, 124.188, 12.047)
    ..quadraticBezierTo(123.719, 12.656, 122.992, 12.844)
    ..quadraticBezierTo(122.266, 13.031, 121.328, 12.656)
    ..quadraticBezierTo(119.828, 11.953, 118.563, 11.648)
    ..quadraticBezierTo(117.297, 11.344, 116.125, 11.344)
    ..quadraticBezierTo(114.016, 11.344, 113.078, 12.023)
    ..quadraticBezierTo(112.141, 12.703, 112.141, 13.734)
    ..quadraticBezierTo(112.141, 14.531, 112.68, 15.07)
    ..quadraticBezierTo(113.219, 15.609, 114.344, 15.797)
    ..lineTo(119.266, 16.688)
    ..quadraticBezierTo(122.313, 17.203, 123.906, 18.727)
    ..quadraticBezierTo(125.5, 20.25, 125.5, 22.875)
    ..quadraticBezierTo(125.5, 26.438, 122.711, 28.477)
    ..quadraticBezierTo(119.922, 30.516, 115.281, 30.516)
    ..close();

  // s2
  static final Path _s2 = Path()
    ..moveTo(138.796, 30.516)
    ..quadraticBezierTo(136.733, 30.516, 134.553, 30.141)
    ..quadraticBezierTo(132.374, 29.766, 130.593, 28.875)
    ..quadraticBezierTo(129.655, 28.406, 129.257, 27.68)
    ..quadraticBezierTo(128.858, 26.953, 128.905, 26.203)
    ..quadraticBezierTo(128.952, 25.453, 129.397, 24.844)
    ..quadraticBezierTo(129.843, 24.234, 130.569, 24.023)
    ..quadraticBezierTo(131.296, 23.812, 132.186, 24.188)
    ..quadraticBezierTo(134.108, 24.984, 135.702, 25.312)
    ..quadraticBezierTo(137.296, 25.641, 138.843, 25.641)
    ..quadraticBezierTo(140.858, 25.641, 141.772, 25.008)
    ..quadraticBezierTo(142.686, 24.375, 142.686, 23.344)
    ..quadraticBezierTo(142.686, 22.406, 142.077, 21.938)
    ..quadraticBezierTo(141.468, 21.469, 140.296, 21.281)
    ..lineTo(135.374, 20.391)
    ..quadraticBezierTo(132.468, 19.875, 130.897, 18.258)
    ..quadraticBezierTo(129.327, 16.641, 129.327, 14.109)
    ..quadraticBezierTo(129.327, 11.766, 130.639, 10.055)
    ..quadraticBezierTo(131.952, 8.344, 134.272, 7.43)
    ..quadraticBezierTo(136.593, 6.516, 139.546, 6.516)
    ..quadraticBezierTo(141.655, 6.516, 143.436, 6.891)
    ..quadraticBezierTo(145.218, 7.266, 146.858, 8.109)
    ..quadraticBezierTo(147.702, 8.531, 148.053, 9.234)
    ..quadraticBezierTo(148.405, 9.938, 148.288, 10.688)
    ..quadraticBezierTo(148.171, 11.438, 147.702, 12.047)
    ..quadraticBezierTo(147.233, 12.656, 146.507, 12.844)
    ..quadraticBezierTo(145.78, 13.031, 144.843, 12.656)
    ..quadraticBezierTo(143.343, 11.953, 142.077, 11.648)
    ..quadraticBezierTo(140.811, 11.344, 139.639, 11.344)
    ..quadraticBezierTo(137.53, 11.344, 136.593, 12.023)
    ..quadraticBezierTo(135.655, 12.703, 135.655, 13.734)
    ..quadraticBezierTo(135.655, 14.531, 136.194, 15.07)
    ..quadraticBezierTo(136.733, 15.609, 137.858, 15.797)
    ..lineTo(142.78, 16.688)
    ..quadraticBezierTo(145.827, 17.203, 147.421, 18.727)
    ..quadraticBezierTo(149.014, 20.25, 149.014, 22.875)
    ..quadraticBezierTo(149.014, 26.438, 146.225, 28.477)
    ..quadraticBezierTo(143.436, 30.516, 138.796, 30.516)
    ..close();

  // B
  static final Path _letterB = Path()
    ..moveTo(157.011, 30)
    ..quadraticBezierTo(155.183, 30, 154.199, 29.016)
    ..quadraticBezierTo(153.214, 28.031, 153.214, 26.203)
    ..lineTo(153.214, 0.75)
    ..quadraticBezierTo(153.214, -1.078, 154.199, -2.062)
    ..quadraticBezierTo(155.183, -3.047, 157.011, -3.047)
    ..lineTo(168.355, -3.047)
    ..quadraticBezierTo(171.871, -3.047, 174.355, -2.016)
    ..quadraticBezierTo(176.839, -0.984, 178.128, 0.938)
    ..quadraticBezierTo(179.418, 2.859, 179.418, 5.531)
    ..quadraticBezierTo(179.418, 8.484, 177.73, 10.547)
    ..quadraticBezierTo(176.043, 12.609, 173.089, 13.312)
    ..lineTo(173.089, 12.562)
    ..quadraticBezierTo(176.511, 13.172, 178.41, 15.258)
    ..quadraticBezierTo(180.308, 17.344, 180.308, 20.672)
    ..quadraticBezierTo(180.308, 25.078, 177.261, 27.539)
    ..quadraticBezierTo(174.214, 30, 168.871, 30)
    ..close()
    ..moveTo(160.152, 24.609)
    ..lineTo(167.886, 24.609)
    ..quadraticBezierTo(170.699, 24.609, 172.011, 23.508)
    ..quadraticBezierTo(173.324, 22.406, 173.324, 20.25)
    ..quadraticBezierTo(173.324, 18.094, 172.011, 17.016)
    ..quadraticBezierTo(170.699, 15.938, 167.886, 15.938)
    ..lineTo(160.152, 15.938)
    ..close()
    ..moveTo(160.152, 10.547)
    ..lineTo(167.089, 10.547)
    ..quadraticBezierTo(169.808, 10.547, 171.121, 9.516)
    ..quadraticBezierTo(172.433, 8.484, 172.433, 6.422)
    ..quadraticBezierTo(172.433, 4.406, 171.121, 3.375)
    ..quadraticBezierTo(169.808, 2.344, 167.089, 2.344)
    ..lineTo(160.152, 2.344)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / NowssBLogo.designWidth;
    final sy = size.height / NowssBLogo.designHeight;
    canvas.save();
    canvas.scale(sx, sy);

    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    canvas.drawPath(_letterN, fill);
    canvas.drawPath(_w, fill);
    canvas.drawPath(_s1, fill);
    canvas.drawPath(_s2, fill);
    canvas.drawPath(_letterB, fill);

    // Solid sound orb with a rotating negative-space sound swirl.
    final swirlAngle = 2 * math.pi * t - math.pi / 2;
    const orbC = Offset(_orbCx, _orbCy);
    final orbRect = Rect.fromCircle(center: orbC, radius: _orbR + 1);
    canvas.saveLayer(orbRect, Paint());
    canvas.drawCircle(orbC, _orbR, fill);
    final cut = Paint()
      ..blendMode = BlendMode.clear
      ..isAntiAlias = true
      ..style = PaintingStyle.stroke
      ..strokeWidth = _swirlOut - _swirlIn
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: orbC, radius: (_swirlIn + _swirlOut) / 2),
      swirlAngle,
      _swirlSweep,
      false,
      cut,
    );
    canvas.drawCircle(
        orbC, _swirlHole, Paint()..blendMode = BlendMode.clear..isAntiAlias = true);
    canvas.restore();

    // Bold sound wave flowing under the wordmark.
    canvas.drawPath(_wavePath(t), fill);

    canvas.restore();
  }

  /// Thick sine ribbon with softly tapered ends; travels to the right.
  static Path _wavePath(double t) {
    const n = 160;
    final top = <Offset>[];
    final bot = <Offset>[];
    for (var i = 0; i <= n; i++) {
      final u = i / n;
      final x = _waveX0 + (_waveX1 - _waveX0) * u;
      final env = math.pow(math.sin(math.pi * u), 0.6).toDouble();
      final y = _waveY +
          _waveAmp *
              env *
              math.sin(2 * math.pi * ((x - _waveX0) / _waveLen - _waveCycles * t));
      // Taper thickness at the very ends for rounded, finished tips.
      final tip = math.min(1.0, math.min(u, 1 - u) / 0.035);
      final half = _waveThick / 2 * (0.35 + 0.65 * tip);
      top.add(Offset(x, y - half));
      bot.add(Offset(x, y + half));
    }
    final p = Path()..moveTo(top.first.dx, top.first.dy);
    for (final o in top.skip(1)) {
      p.lineTo(o.dx, o.dy);
    }
    for (final o in bot.reversed) {
      p.lineTo(o.dx, o.dy);
    }
    p.close();
    return p;
  }

  @override
  bool shouldRepaint(covariant NowssBLogoPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.t != t;
}
