import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../media/nwsb_video.dart';
import '../../media/video_pool.dart' show ClipPriority;

/// Lets the Player's own back handling close an open quick tab first.
class PlayerQuickTabBack {
  PlayerQuickTabBack._();

  /// Set by the Player Home while it is mounted.
  static bool Function()? closeIfOpen;
}

/// One quick action shown on a frosted glass petal.
class PlayerQuickPetal {
  const PlayerQuickPetal({
    required this.id,
    required this.label,
    required this.icon,
    required this.onTap,
    this.active = false,
  });

  final String id;
  final String label;
  final PlayerQuickIcon icon;
  final VoidCallback onTap;

  /// Loop / Shuffle light their petal up, like the bright petal in the reel.
  final bool active;
}

enum PlayerQuickIcon { loop, shuffle, sounds, stage, meaning, routine }

/// Player quick tab matching Instagram DZfncEBDKKn slides 1–3:
/// six frosted glass petals around a soft white centre glow, over a
/// pale blue silk film. Labels from the stress-app mock are adapted
/// to this player (Loop, Shuffle, Sounds, Stage, Meaning, Routine).
class PlayerQuickTab extends StatelessWidget {
  const PlayerQuickTab({
    super.key,
    required this.animation,
    required this.petals,
    required this.onClose,
  });

  final Animation<double> animation;
  final List<PlayerQuickPetal> petals;
  final VoidCallback onClose;

  static const double _refW = 2160;

  @override
  Widget build(BuildContext context) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    return FadeTransition(
      opacity: curved,
      child: LayoutBuilder(
        builder: (context, c) {
          final w = c.maxWidth;
          final h = c.maxHeight;
          var s = w / _refW * 1.12;
          final flowerH = 1880 * s;
          if (flowerH > h * 0.90) s = h * 0.90 / 1880;
          final dx = (w - _refW * s) / 2;
          final flowerTop = 560 * s;
          final flowerBottom = 2360 * s;
          final dy = (h - (flowerBottom - flowerTop)) / 2 - flowerTop;

          Offset map(Offset p) => Offset(dx + p.dx * s, dy + p.dy * s);

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onClose,
            child: Stack(
              fit: StackFit.expand,
              children: [
                const NwsbVideo(
                  key: ValueKey('player-quick-tab-video'),
                  asset: 'assets/flutter_video/player_quick_tab_loop.mp4',
                  poster: 'assets/images/player_quick_tab_bg.jpg',
                  fit: BoxFit.cover,
                  alignment: Alignment(0.04, -0.08),
                  priority: ClipPriority.feature,
                ),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x14FFFFFF), Color(0x2E6E97B8)],
                    ),
                  ),
                ),
                for (var i = 0; i < petals.length && i < _shapes.length; i++)
                  _PetalView(
                    petal: petals[i],
                    shape: _shapes[i],
                    scale: s,
                    map: map,
                    animation: animation,
                    index: i,
                  ),
                Builder(builder: (_) {
                  final g = map(const Offset(1036, 1464));
                  final r = 168 * s;
                  return Positioned(
                    left: g.dx - r * 2.4,
                    top: g.dy - r * 2.4,
                    width: r * 4.8,
                    height: r * 4.8,
                    child: IgnorePointer(
                      child: AnimatedBuilder(
                        animation: animation,
                        builder: (context, _) => CustomPaint(
                          painter: _GlowPainter(pulse: animation.value),
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _PetalShape {
  const _PetalShape({
    required this.points,
    required this.icon,
    required this.label,
    required this.bright,
    this.dark = false,
  });

  final List<Offset> points;
  final Offset icon;
  final Offset label;
  final bool bright;
  final bool dark;
}

// Traced from slide 1 (2160 x 2880) of Instagram DZfncEBDKKn.
const _shapes = <_PetalShape>[
  _PetalShape(
    bright: false,
    dark: true,
    icon: Offset(1322, 905),
    label: Offset(1322, 1018),
    points: [
      Offset(1120, 790),
      Offset(1165, 655),
      Offset(1288, 598),
      Offset(1455, 628),
      Offset(1588, 742),
      Offset(1648, 905),
      Offset(1595, 1075),
      Offset(1472, 1228),
      Offset(1338, 1318),
      Offset(1210, 1248),
      Offset(1118, 1095),
      Offset(1072, 930),
    ],
  ),
  _PetalShape(
    bright: true,
    icon: Offset(1655, 1215),
    label: Offset(1655, 1322),
    points: [
      Offset(1548, 978),
      Offset(1692, 928),
      Offset(1838, 992),
      Offset(1928, 1135),
      Offset(1938, 1305),
      Offset(1855, 1438),
      Offset(1698, 1498),
      Offset(1535, 1462),
      Offset(1438, 1355),
      Offset(1418, 1205),
      Offset(1462, 1062),
    ],
  ),
  _PetalShape(
    bright: false,
    icon: Offset(1680, 1640),
    label: Offset(1680, 1758),
    points: [
      Offset(1468, 1488),
      Offset(1605, 1442),
      Offset(1795, 1468),
      Offset(1948, 1555),
      Offset(2018, 1695),
      Offset(1995, 1855),
      Offset(1888, 1978),
      Offset(1735, 2038),
      Offset(1590, 1995),
      Offset(1488, 1868),
      Offset(1438, 1710),
      Offset(1422, 1572),
    ],
  ),
  _PetalShape(
    bright: false,
    icon: Offset(1300, 1985),
    label: Offset(1300, 2098),
    points: [
      Offset(1118, 1788),
      Offset(1275, 1755),
      Offset(1455, 1798),
      Offset(1588, 1905),
      Offset(1635, 2035),
      Offset(1572, 2168),
      Offset(1435, 2275),
      Offset(1275, 2328),
      Offset(1135, 2288),
      Offset(1048, 2165),
      Offset(1028, 2005),
      Offset(1055, 1868),
    ],
  ),
  _PetalShape(
    bright: false,
    icon: Offset(850, 1985),
    label: Offset(850, 2098),
    points: [
      Offset(1042, 1788),
      Offset(885, 1755),
      Offset(705, 1795),
      Offset(555, 1888),
      Offset(488, 2015),
      Offset(512, 2155),
      Offset(645, 2268),
      Offset(815, 2325),
      Offset(975, 2295),
      Offset(1072, 2175),
      Offset(1105, 2015),
      Offset(1092, 1868),
    ],
  ),
  _PetalShape(
    bright: false,
    icon: Offset(520, 1620),
    label: Offset(520, 1738),
    points: [
      Offset(745, 1410),
      Offset(575, 1368),
      Offset(395, 1410),
      Offset(268, 1515),
      Offset(218, 1655),
      Offset(248, 1805),
      Offset(365, 1925),
      Offset(525, 1988),
      Offset(675, 1955),
      Offset(785, 1835),
      Offset(838, 1675),
      Offset(818, 1510),
    ],
  ),
];

Path _smoothClosed(List<Offset> pts) {
  // Keep the traced petal outline. Midpoint smoothing was rounding every
  // petal into a circle; a short corner radius keeps the glass edges soft.
  final path = Path();
  final n = pts.length;
  const corner = 0.28;
  Offset lerp(Offset a, Offset b, double t) =>
      Offset(a.dx + (b.dx - a.dx) * t, a.dy + (b.dy - a.dy) * t);
  final first = lerp(pts[n - 1], pts[0], 1 - corner);
  path.moveTo(first.dx, first.dy);
  for (var i = 0; i < n; i++) {
    final prev = pts[(i - 1 + n) % n];
    final p = pts[i];
    final next = pts[(i + 1) % n];
    final enter = lerp(p, prev, corner);
    final leave = lerp(p, next, corner);
    path.lineTo(enter.dx, enter.dy);
    path.quadraticBezierTo(p.dx, p.dy, leave.dx, leave.dy);
  }
  path.close();
  return path;
}

class _PetalView extends StatelessWidget {
  const _PetalView({
    required this.petal,
    required this.shape,
    required this.scale,
    required this.map,
    required this.animation,
    required this.index,
  });

  final PlayerQuickPetal petal;
  final _PetalShape shape;
  final double scale;
  final Offset Function(Offset) map;
  final Animation<double> animation;
  final int index;

  @override
  Widget build(BuildContext context) {
    final path = _smoothClosed([for (final p in shape.points) map(p)]);
    final bounds = path.getBounds();
    final local = path.shift(-bounds.topLeft);
    final bright = petal.active || shape.bright;
    final iconC = map(shape.icon);
    final labelC = map(shape.label);
    final iconSize = 108 * scale;
    final fontSize = math.max(11.0, 78 * scale);
    final ink = bright ? const Color(0xF2FFFFFF) : const Color(0xD9FFFFFF);
    final start = (index * 0.07).clamp(0.0, 0.42);
    final bloom = CurvedAnimation(
      parent: animation,
      curve: Interval(start, 1, curve: Curves.easeOutCubic),
      reverseCurve: Interval(0, 1 - start, curve: Curves.easeInCubic),
    );

    return Positioned.fromRect(
      rect: bounds,
      child: FadeTransition(
        opacity: bloom,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.78, end: 1).animate(bloom),
          child: GestureDetector(
            behavior: HitTestBehavior.deferToChild,
            onTap: petal.onTap,
            child: ClipPath(
              clipper: _PathClipper(local),
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                child: CustomPaint(
                  painter:
                      _PetalPainter(local, bright: bright, dark: shape.dark),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned(
                        left: iconC.dx - bounds.left - iconSize / 2,
                        top: iconC.dy - bounds.top - iconSize / 2,
                        width: iconSize,
                        height: iconSize,
                        child: CustomPaint(
                          painter: _QuickIconPainter(petal.icon, ink),
                        ),
                      ),
                      Positioned(
                        left: labelC.dx - bounds.left - bounds.width / 2,
                        top: labelC.dy - bounds.top - fontSize * 0.55,
                        width: bounds.width,
                        child: Text(
                          petal.label,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontWeight: FontWeight.w300,
                            fontSize: fontSize,
                            height: 1.15,
                            color: ink,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PathClipper extends CustomClipper<Path> {
  _PathClipper(this.path);
  final Path path;
  @override
  Path getClip(Size size) => path;
  @override
  bool shouldReclip(covariant _PathClipper old) => old.path != path;
}

class _PetalPainter extends CustomPainter {
  _PetalPainter(this.path, {required this.bright, required this.dark});
  final Path path;
  final bool bright;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    if (bright) {
      canvas.drawPath(
        path,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xF5FFF7F1), Color(0xE0F4E8E2), Color(0xC9D7E3EC)],
          ).createShader(rect),
      );
    } else if (dark) {
      canvas.drawPath(
        path,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x996B4A44), Color(0x8A60403C), Color(0x73705050)],
          ).createShader(rect),
      );
    } else {
      canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.white.withValues(alpha: 0.34),
              const Color(0xFFBFD6E6).withValues(alpha: 0.24),
              const Color(0xFF8FB4CE).withValues(alpha: 0.28),
            ],
          ).createShader(rect),
      );
    }
    canvas.save();
    canvas.clipPath(path);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = bright ? 3.4 : 2.0
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.1)
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: bright ? 0.92 : 0.48),
            Colors.white.withValues(alpha: 0.22),
            Colors.white.withValues(alpha: bright ? 0.74 : 0.40),
          ],
        ).createShader(rect),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 26
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16)
        ..color = Colors.white.withValues(alpha: bright ? 0.42 : 0.16),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PetalPainter old) =>
      old.bright != bright || old.path != path;
}

class _GlowPainter extends CustomPainter {
  _GlowPainter({required this.pulse});
  final double pulse;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 * (0.92 + 0.08 * pulse);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = ui.Gradient.radial(c, r, const [
          Color(0xFFFFFFFF),
          Color(0xE6FFFFFF),
          Color(0x73EAF4FF),
          Color(0x00FFFFFF),
        ], const [
          0.0,
          0.16,
          0.40,
          1.0,
        ]),
    );
  }

  @override
  bool shouldRepaint(covariant _GlowPainter oldDelegate) =>
      oldDelegate.pulse != pulse;
}

/// Thin white line icons in the same weight as the reference petals.
class _QuickIconPainter extends CustomPainter {
  _QuickIconPainter(this.icon, this.color);
  final PlayerQuickIcon icon;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.4, size.width * 0.055)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final c = size.center(Offset.zero);
    final r = size.width * 0.32;
    switch (icon) {
      case PlayerQuickIcon.loop:
        canvas.drawArc(
          Rect.fromCircle(center: c, radius: r),
          -0.4,
          4.4,
          false,
          p,
        );
        final tip = Offset(c.dx + r * 0.78, c.dy - r * 0.62);
        canvas.drawLine(tip, tip + Offset(-r * 0.38, -r * 0.08), p);
        canvas.drawLine(tip, tip + Offset(-r * 0.08, r * 0.38), p);
      case PlayerQuickIcon.shuffle:
        final a = Path()
          ..moveTo(c.dx - r, c.dy - r * 0.45)
          ..cubicTo(c.dx - r * 0.2, c.dy - r * 0.45, c.dx + r * 0.1,
              c.dy + r * 0.45, c.dx + r, c.dy + r * 0.45);
        final b = Path()
          ..moveTo(c.dx - r, c.dy + r * 0.45)
          ..cubicTo(c.dx - r * 0.2, c.dy + r * 0.45, c.dx + r * 0.1,
              c.dy - r * 0.45, c.dx + r, c.dy - r * 0.45);
        canvas.drawPath(a, p);
        canvas.drawPath(b, p);
        canvas.drawLine(Offset(c.dx + r * 0.62, c.dy - r * 0.72),
            Offset(c.dx + r, c.dy - r * 0.45), p);
        canvas.drawLine(Offset(c.dx + r * 0.62, c.dy - r * 0.18),
            Offset(c.dx + r, c.dy - r * 0.45), p);
        canvas.drawLine(Offset(c.dx + r * 0.62, c.dy + r * 0.18),
            Offset(c.dx + r, c.dy + r * 0.45), p);
        canvas.drawLine(Offset(c.dx + r * 0.62, c.dy + r * 0.72),
            Offset(c.dx + r, c.dy + r * 0.45), p);
      case PlayerQuickIcon.sounds:
        canvas.drawLine(Offset(c.dx - r * 0.15, c.dy + r * 0.7),
            Offset(c.dx - r * 0.15, c.dy - r * 0.55), p);
        canvas.drawCircle(Offset(c.dx - r * 0.42, c.dy + r * 0.7), r * 0.28, p);
        canvas.drawLine(Offset(c.dx - r * 0.15, c.dy - r * 0.55),
            Offset(c.dx + r * 0.7, c.dy - r * 0.85), p);
        canvas.drawLine(Offset(c.dx + r * 0.7, c.dy - r * 0.85),
            Offset(c.dx + r * 0.7, c.dy + r * 0.35), p);
        canvas.drawCircle(
            Offset(c.dx + r * 0.42, c.dy + r * 0.35), r * 0.28, p);
      case PlayerQuickIcon.stage:
        for (final dx in [-0.55, 0.0, 0.55]) {
          final h = dx == 0 ? r * 1.15 : r * 0.72;
          canvas.drawLine(
            Offset(c.dx + dx * r, c.dy + h),
            Offset(c.dx + dx * r, c.dy - h),
            p,
          );
        }
      case PlayerQuickIcon.meaning:
        final book = RRect.fromRectAndRadius(
          Rect.fromCenter(center: c, width: r * 1.7, height: r * 1.9),
          Radius.circular(r * 0.18),
        );
        canvas.drawRRect(book, p);
        canvas.drawLine(
            Offset(c.dx, c.dy - r * 0.95), Offset(c.dx, c.dy + r * 0.95), p);
      case PlayerQuickIcon.routine:
        final rect = RRect.fromRectAndRadius(
          Rect.fromCenter(
              center: c.translate(0, r * 0.08),
              width: r * 1.8,
              height: r * 1.7),
          Radius.circular(r * 0.22),
        );
        canvas.drawRRect(rect, p);
        canvas.drawLine(Offset(c.dx - r * 0.9, c.dy - r * 0.28),
            Offset(c.dx + r * 0.9, c.dy - r * 0.28), p);
        canvas.drawLine(Offset(c.dx - r * 0.4, c.dy - r * 0.95),
            Offset(c.dx - r * 0.4, c.dy - r * 0.55), p);
        canvas.drawLine(Offset(c.dx + r * 0.4, c.dy - r * 0.95),
            Offset(c.dx + r * 0.4, c.dy - r * 0.55), p);
    }
  }

  @override
  bool shouldRepaint(covariant _QuickIconPainter oldDelegate) =>
      oldDelegate.icon != icon || oldDelegate.color != color;
}
