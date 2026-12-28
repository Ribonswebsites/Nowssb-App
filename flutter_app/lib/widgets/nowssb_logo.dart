/// The NowssB wordmark: N, the headphones globe, the seated figure, ssB.
library;

import 'dart:math' as math;

import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class NowssBLogo extends StatefulWidget {
  const NowssBLogo({
    super.key,
    this.height = 26,
    this.color = const Color(0xFF17171C),
    this.animate = true,
    this.progress,
  });

  /// Full wordmark, not the square app icon.
  static const asset = 'assets/icons/nowssb-logo-mark.png';

  /// Same wordmark with the two Earth eye holes filled by the globe colours,
  /// so the eyes can glance without leaving the original holes behind.
  static const filledAsset = 'assets/icons/nowssb-logo-mark-eyes.png';

  /// Logical height of the mark (aspect ratio is [aspectRatio]).
  final double height;

  /// Kept so existing call sites still compile. The artwork is full colour.
  final Color color;

  /// When false, the Earth eyes stay still.
  final bool animate;

  /// Optional fixed point in the eye loop, from 0 to 1. Used by tests.
  final double? progress;

  /// Painter coordinate space. The on-screen mark uses [aspectRatio].
  static const double designWidth = 208.0;
  static const double designHeight = 50.0;
  static const double aspectRatio = 1199 / 274;

  static const Duration loopDuration = Duration(milliseconds: 4800);

  @override
  State<NowssBLogo> createState() => _NowssBLogoState();
}

/// Eye motion on the Earth, in source-image pixels.
class EarthEyeMotion {
  const EarthEyeMotion({
    required this.gazeX,
    required this.jumpY,
    required this.tilt,
  });

  /// Horizontal glance. Negative looks left, positive looks right.
  final double gazeX;

  /// Vertical offset. Negative lifts the eyes.
  final double jumpY;

  /// Tilt of the eye pair, in radians.
  final double tilt;

  bool get isRest =>
      gazeX.abs() < 0.05 && jumpY.abs() < 0.05 && tilt.abs() < 0.001;

  static double _smooth(double a, double b, double t) {
    if (t <= a) return 0;
    if (t >= b) return 1;
    final u = (t - a) / (b - a);
    return u * u * (3 - 2 * u);
  }

  /// Calm centre, glance left, glance right, centre, jump and wiggle, rest.
  static EarthEyeMotion poseAt(double rawT) {
    final t = rawT - rawT.floorToDouble();
    const glance = 10.5;
    var gaze = 0.0;
    if (t < 0.10) {
      gaze = 0;
    } else if (t < 0.20) {
      gaze = -glance * _smooth(0.10, 0.20, t);
    } else if (t < 0.32) {
      gaze = -glance;
    } else if (t < 0.44) {
      gaze = -glance + 2 * glance * _smooth(0.32, 0.44, t);
    } else if (t < 0.56) {
      gaze = glance;
    } else if (t < 0.64) {
      gaze = glance * (1 - _smooth(0.56, 0.64, t));
    }

    var jump = 0.0;
    var tilt = 0.0;
    if (t >= 0.68 && t < 0.88) {
      final u = (t - 0.68) / 0.20;
      jump = -7.2 * math.sin(u * math.pi);
      tilt = 0.20 * math.sin(u * math.pi * 4) * math.sin(u * math.pi);
      gaze = 2.2 * math.sin(u * math.pi * 4) * math.sin(u * math.pi);
    }
    return EarthEyeMotion(gazeX: gaze, jumpY: jump, tilt: tilt);
  }
}

class _NowssBLogoState extends State<NowssBLogo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  ui.Image? _filled;
  bool _reduceMotion = false;

  bool get _isFlutterTest =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: NowssBLogo.loopDuration,
    );
    _loadImages();
  }

  Future<void> _loadImages() async {
    final filled = await _decode(NowssBLogo.filledAsset);
    if (!mounted) return;
    setState(() {
      _filled = filled;
    });
  }

  static Future<ui.Image> _decode(String asset) async {
    final data = await rootBundle.load(asset);
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    final frame = await codec.getNextFrame();
    return frame.image;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    _syncTicker();
  }

  @override
  void didUpdateWidget(covariant NowssBLogo oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncTicker();
  }

  void _syncTicker() {
    final driven = widget.progress != null;
    final allow =
        widget.animate && !_reduceMotion && !driven && !_isFlutterTest;
    if (allow) {
      if (!_controller.isAnimating) _controller.repeat();
    } else if (_controller.isAnimating) {
      _controller.stop();
      _controller.value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double get _phase {
    if (widget.progress != null) return widget.progress!;
    if (!widget.animate || _reduceMotion) return 0;
    return _controller.value;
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
          builder: (context, _) {
            final motion = EarthEyeMotion.poseAt(_phase);
            final filled = _filled;
            if (filled == null || motion.isRest) {
              return Image.asset(
                NowssBLogo.asset,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.high,
                excludeFromSemantics: true,
              );
            }
            return CustomPaint(
              painter: _EarthEyePainter(filled: filled, motion: motion),
            );
          },
        ),
      ),
    );
  }
}

class _EarthEyePainter extends CustomPainter {
  const _EarthEyePainter({required this.filled, required this.motion});

  final ui.Image filled;
  final EarthEyeMotion motion;

  static const double _imgW = 1199;
  static const double _imgH = 274;
  static const double _leftX = 290;
  static const double _rightX = 364;
  static const double _eyeY = 148.5;
  static const double _eyeR = 15.6;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width / _imgW, size.height / _imgH);
    final dx = (size.width - _imgW * scale) / 2;
    final dy = (size.height - _imgH * scale) / 2;
    canvas.save();
    canvas.translate(dx, dy);
    canvas.scale(scale);

    const bounds = Rect.fromLTWH(0, 0, _imgW, _imgH);
    canvas.saveLayer(bounds, Paint());
    paintImage(
      canvas: canvas,
      rect: bounds,
      image: filled,
      fit: BoxFit.fill,
      filterQuality: FilterQuality.high,
    );

    final punch = Paint()
      ..blendMode = BlendMode.dstOut
      ..isAntiAlias = true;
    const midX = (_leftX + _rightX) / 2;
    const midY = _eyeY;
    final ct = math.cos(motion.tilt);
    final st = math.sin(motion.tilt);
    for (final cx in const [_leftX, _rightX]) {
      final rx = cx - midX;
      final nx = midX + rx * ct + motion.gazeX;
      final ny = midY + rx * st + motion.jumpY;
      canvas.drawCircle(Offset(nx, ny), _eyeR, punch);
    }
    canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _EarthEyePainter oldDelegate) =>
      oldDelegate.motion.gazeX != motion.gazeX ||
      oldDelegate.motion.jumpY != motion.jumpY ||
      oldDelegate.motion.tilt != motion.tilt ||
      oldDelegate.filled != filled;
}

/// Evaluated character pose at phase [t] in `[0, 1)`.
class NowssBLogoPose {
  const NowssBLogoPose({
    required this.gazeX,
    required this.eyeOpen,
    required this.eyeScale,
    required this.jumpY,
    required this.headScaleX,
    required this.headScaleY,
    required this.headphoneLagY,
    required this.breath,
  });

  /// Horizontal eye gaze offset in design units (`-3.2` left .. `+3.2` right).
  final double gazeX;

  /// `1.0` = fully open eyes, `0.0` = peacefully closed meditating arcs `◡ ◡`.
  final double eyeOpen;

  /// Eye size multiplier (`> 1.0` on wake-up pop).
  final double eyeScale;

  /// Vertical character offset in design units (negative = jumping upward).
  final double jumpY;

  /// Subtle squash-and-stretch horizontal scale on jump/breath.
  final double headScaleX;

  /// Subtle squash-and-stretch vertical scale on jump/breath.
  final double headScaleY;

  /// Secondary vertical offset of the headphones relative to the head during jump.
  final double headphoneLagY;

  /// `0..1` calm breathing pulse during closed-eye meditation.
  final double breath;
}

/// Draws the bold NowssB wordmark with the headphone-`o` character at phase [t].
class NowssBLogoPainter extends CustomPainter {
  const NowssBLogoPainter({required this.color, required this.t});

  final Color color;
  final double t;

  // Vertical offset so cap height (N) and x-height sit cleanly with generous
  // top headroom for headphones + wake-up jump.
  static const double _letterDy = 16.0;

  // Horizontal shift applied to `w`, `s`, `s`, `B` so the larger headphone
  // face sits between `N` and `w` without touching either letter.
  static const double _rightDx = 22.5;

  // Resting geometry of the headphone-`o`. The face is drawn 1.48× the
  // original letter-sized `o`; the letters themselves stay the same size.
  static const double _faceScale = 1.48;
  static const double _headCx = 58.2;
  static const double _headCy = 32.6;
  static const double _headR = 11.4;

  static double _smoothstep(double a, double b, double x) {
    final u = ((x - a) / (b - a)).clamp(0.0, 1.0);
    return u * u * (3.0 - 2.0 * u);
  }

  static double _easeOutCubic(double u) {
    final c = 1.0 - u.clamp(0.0, 1.0);
    return 1.0 - c * c * c;
  }

  static double _easeInCubic(double u) {
    final c = u.clamp(0.0, 1.0);
    return c * c * c;
  }

  /// Evaluates the full 12-second choreography at normalized phase [t] in `[0, 1)`.
  static NowssBLogoPose poseAt(double rawT) {
    final t = rawT % 1.0;

    // 1. Horizontal gaze:
    //    0.05..0.10 glide left (-3.2), hold 0.10..0.18
    //    0.18..0.24 glide right (+3.2), hold 0.24..0.32
    //    0.32..0.36 return to center (0.0)
    double gazeX = 0.0;
    if (t >= 0.05 && t < 0.18) {
      gazeX = -3.2 * _smoothstep(0.05, 0.10, t);
    } else if (t >= 0.18 && t < 0.24) {
      final u = _smoothstep(0.18, 0.24, t);
      gazeX = -3.2 + 6.4 * u;
    } else if (t >= 0.24 && t < 0.32) {
      gazeX = 3.2;
    } else if (t >= 0.32 && t < 0.36) {
      gazeX = 3.2 * (1.0 - _smoothstep(0.32, 0.36, t));
    }

    // 2. Eyelids:
    //    0.37..0.42 smoothly close into peaceful meditating arcs
    //    0.42..0.78 stay peacefully closed (~4.32s)
    //    0.78..0.805 pop wide open on wake-up
    double eyeOpen = 1.0;
    if (t >= 0.37 && t < 0.42) {
      eyeOpen = 1.0 - _smoothstep(0.37, 0.42, t);
    } else if (t >= 0.42 && t < 0.78) {
      eyeOpen = 0.0;
    } else if (t >= 0.78 && t < 0.805) {
      eyeOpen = _smoothstep(0.78, 0.805, t);
    }

    // 3. Calm breathing during closed-eye meditation (2 gentle breath cycles).
    double breath = 0.0;
    double breathY = 0.0;
    double breathScale = 1.0;
    if (t >= 0.42 && t < 0.78) {
      final u = (t - 0.42) / 0.36; // 0..1 across meditation rest
      final env = math.sin(math.pi * u).clamp(0.0, 1.0);
      final wave = 0.5 - 0.5 * math.cos(2.0 * math.pi * 2.0 * u); // 2 breaths
      breath = env * wave;
      breathY = -1.1 * breath;
      breathScale = 1.0 + 0.025 * breath;
    }

    // 4. Wake-up & jump (0.78..0.94):
    //    0.78..0.81  anticipation squash + wide-eyed pop
    //    0.81..0.855 energetic leap upward to peak (-11.6 units)
    //    0.855..0.895 fall back down to baseline
    //    0.895..0.92  soft landing squash
    //    0.92..0.945  tiny happy settle bounce back to 0
    double jumpY = breathY;
    double scaleX = breathScale;
    double scaleY = breathScale;
    double headphoneLagY = 0.0;
    double eyeScale = 1.0;

    if (t >= 0.78 && t < 0.81) {
      // Anticipation squash
      final u = _smoothstep(0.78, 0.81, t);
      jumpY = 1.5 * u;
      scaleX = 1.0 + 0.09 * u;
      scaleY = 1.0 - 0.11 * u;
      headphoneLagY = 0.4 * u;
      eyeScale = 1.0 + 0.16 * u;
    } else if (t >= 0.81 && t < 0.855) {
      // Takeoff -> apex
      final u = (t - 0.81) / 0.045;
      final lift = _easeOutCubic(u);
      jumpY = 1.5 * (1.0 - lift) - 11.6 * lift;
      final stretch = math.sin(math.pi * u);
      scaleX = 1.0 - 0.06 * stretch;
      scaleY = 1.0 + 0.08 * stretch;
      // Headphones lag slightly on takeoff, then float lightly at the apex
      headphoneLagY = (0.8 * (1.0 - u)) - 1.6 * math.pow(u, 1.5);
      eyeScale = 1.16 - 0.04 * u;
    } else if (t >= 0.855 && t < 0.895) {
      // Apex -> landing
      final u = (t - 0.855) / 0.040;
      final drop = _easeInCubic(u);
      jumpY = -11.6 * (1.0 - drop);
      final stretch = math.sin(math.pi * u) * 0.7;
      scaleX = 1.0 - 0.04 * stretch;
      scaleY = 1.0 + 0.05 * stretch;
      // Headphones trail upward slightly while falling
      headphoneLagY = -1.6 * (1.0 - u) - 0.6 * math.sin(math.pi * u);
      eyeScale = 1.12 - 0.10 * u;
    } else if (t >= 0.895 && t < 0.925) {
      // Landing squash -> rebound
      final u = (t - 0.895) / 0.030;
      final squash = math.sin(math.pi * u);
      jumpY = 1.4 * squash;
      scaleX = 1.0 + 0.08 * squash;
      scaleY = 1.0 - 0.09 * squash;
      headphoneLagY = 0.7 * squash;
      eyeScale = 1.02 - 0.02 * u;
    } else if (t >= 0.925 && t < 0.955) {
      // Soft little happy settle hop
      final u = (t - 0.925) / 0.030;
      final hop = math.sin(math.pi * u);
      jumpY = -1.8 * hop;
      headphoneLagY = -0.5 * hop;
    }

    return NowssBLogoPose(
      gazeX: gazeX,
      eyeOpen: eyeOpen,
      eyeScale: eyeScale,
      jumpY: jumpY,
      headScaleX: scaleX,
      headScaleY: scaleY,
      headphoneLagY: headphoneLagY,
      breath: breath,
    );
  }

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

    // 1. Bold rounded letters `N`, `w`, `s`, `s`, `B` (NO underline).
    canvas.save();
    canvas.translate(0, _letterDy);
    canvas.drawPath(_letterN, fill);
    canvas.translate(_rightDx, 0);
    canvas.drawPath(_w, fill);
    canvas.drawPath(_s1, fill);
    canvas.drawPath(_s2, fill);
    canvas.drawPath(_letterB, fill);
    canvas.restore();

    // 2. Sound-meditation `o` character wearing headphones with expressive eyes.
    final pose = poseAt(t);
    _drawHeadphoneCharacter(canvas, fill, pose);

    canvas.restore();
  }

  void _drawHeadphoneCharacter(
    Canvas canvas,
    Paint fill,
    NowssBLogoPose pose,
  ) {
    const cx = _headCx;
    // Shorter hop so the larger face stays inside the wordmark while jumping.
    final cy = _headCy + pose.jumpY * 0.48;

    // Head circle + negative-space expressive eyes (squash/stretch around head center).
    canvas.save();
    canvas.translate(cx, cy);
    canvas.scale(pose.headScaleX * _faceScale, pose.headScaleY * _faceScale);

    final layerBounds = Rect.fromCircle(
      center: Offset.zero,
      radius: _headR + 2.0,
    );
    canvas.saveLayer(layerBounds, Paint());
    canvas.drawCircle(Offset.zero, _headR, fill);

    // Cut crisp expressive eyes out of the solid `o` orb.
    _drawEyes(canvas, pose);

    canvas.restore(); // end saveLayer
    canvas.restore(); // end head transform

    // Headphones (headband + left & right ear-cups) with subtle secondary bounce.
    final hpCy = cy + pose.headphoneLagY * 0.48 + 0.5;
    final hpScaleX = (1.0 + (pose.headScaleX - 1.0) * 0.55) * _faceScale;
    final hpScaleY = (1.0 + (pose.headScaleY - 1.0) * 0.45) * _faceScale;

    canvas.save();
    canvas.translate(cx, hpCy);
    canvas.scale(hpScaleX, hpScaleY);

    // Smooth bold headband arcing snugly over the top of the `o`.
    const double bandR = 14.35;
    final bandPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.85
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;
    canvas.drawArc(
      Rect.fromCircle(center: Offset.zero, radius: bandR),
      math.pi * 1.04,
      math.pi * 0.92,
      false,
      bandPaint,
    );

    // Left & right rounded ear-cups hugging the sides of the `o`.
    const double cupW = 4.1;
    const double cupH = 10.6;
    const double cupOuterX = 16.3;
    final leftCup = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-cupOuterX, -cupH / 2 + 0.4, cupW, cupH),
      const Radius.circular(2.05),
    );
    final rightCup = RRect.fromRectAndRadius(
      const Rect.fromLTWH(cupOuterX - cupW, -cupH / 2 + 0.4, cupW, cupH),
      const Radius.circular(2.05),
    );
    canvas.drawRRect(leftCup, fill);
    canvas.drawRRect(rightCup, fill);

    canvas.restore();
  }

  static void _drawEyes(Canvas canvas, NowssBLogoPose pose) {
    final clearFill = Paint()
      ..blendMode = BlendMode.clear
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    const double baseHalfSpan = 3.85;
    const double baseEyeY = -0.3;
    final double gx = pose.gazeX;
    final double open = pose.eyeOpen.clamp(0.0, 1.0);
    final double es = pose.eyeScale;

    // Both eyes stay round. A narrowed eye on the glance read as a mean face.
    if (open > 0.22) {
      // Open / blinking round eyes — the headphone face, not a squint.
      final hFactor = ((open - 0.22) / 0.78).clamp(0.0, 1.0);
      final eyeH = (2.6 + 1.6 * hFactor) * es;
      final baseW = 3.7 * es;

      for (final side in const [-1, 1]) {
        final ex = side * baseHalfSpan + gx;
        final ew = baseW;
        final rrect = RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(ex, baseEyeY),
            width: ew,
            height: eyeH,
          ),
          Radius.circular(math.min(ew, eyeH) / 2),
        );
        canvas.drawRRect(rrect, clearFill);
      }
    } else {
      // Peacefully closed meditating eyes `◡ ◡`.
      final calm = 1.0 - (open / 0.22).clamp(0.0, 1.0);
      final arcDepth = 0.6 + 1.85 * calm;
      final clearStroke = Paint()
        ..blendMode = BlendMode.clear
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.75
        ..strokeCap = StrokeCap.round
        ..isAntiAlias = true;

      for (final side in const [-1, 1]) {
        final ex = side * baseHalfSpan + gx * 0.5;
        const halfW = 2.15;
        const y0 = baseEyeY - 0.35;
        final p = Path()
          ..moveTo(ex - halfW, y0)
          ..quadraticBezierTo(ex, y0 + arcDepth * 1.45, ex + halfW, y0);
        canvas.drawPath(p, clearStroke);
      }
    }
  }

  @override
  bool shouldRepaint(covariant NowssBLogoPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.t != t;
}
