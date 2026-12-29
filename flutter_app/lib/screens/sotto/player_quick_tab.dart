import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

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
    required this.iconAsset,
    required this.onTap,
    this.active = false,
  });

  final String id;
  final String label;
  final String iconAsset;
  final VoidCallback onTap;

  /// Loop / Shuffle light their petal up, like the bright petal in the reel.
  final bool active;
}

/// Player quick tab, laid out like the frosted petal flower in
/// Instagram DZfncEBDKKn (slides 1–3): six glass petals around a soft
/// white centre glow, over a pale blue silk photograph.
///
/// Geometry is traced from slide 1 (2160 x 2880) and scaled to the screen
/// width, so the petals keep the reel's proportions on every phone.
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
          // Scale by width; on short / wide screens fit the flower height too.
          var s = w / _refW * 1.18;
          final flowerH = 1900 * s;
          if (flowerH > h * 0.92) s = h * 0.92 / 1900;
          final dx = (w - _refW * s) / 2;
          // Centre the flower vertically on tall screens.
          final flowerTop = 560 * s;
          final flowerBottom = 2380 * s;
          final dy = (h - (flowerBottom - flowerTop)) / 2 - flowerTop;

          Offset map(Offset p) => Offset(dx + p.dx * s, dy + p.dy * s);

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onClose,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ImageFiltered(
                  imageFilter: ui.ImageFilter.blur(sigmaX: 3.5, sigmaY: 3.5),
                  child: Image.asset(
                    'assets/images/player_quick_tab_silk.jpg',
                    fit: BoxFit.cover,
                    alignment: const Alignment(0.05, -0.1),
                  ),
                ),
                // Soft cool wash so the glass reads like the reel.
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x1AFFFFFF), Color(0x335E8FB5)],
                    ),
                  ),
                ),
                for (var i = 0; i < petals.length && i < _shapes.length; i++)
                  _PetalView(
                    petal: petals[i],
                    shape: _shapes[i],
                    scale: s,
                    map: map,
                    animation: curved,
                    index: i,
                  ),
                // Centre glow.
                Builder(builder: (_) {
                  final g = map(const Offset(1080, 1450));
                  final r = 150 * s;
                  return Positioned(
                    left: g.dx - r * 2.2,
                    top: g.dy - r * 2.2,
                    width: r * 4.4,
                    height: r * 4.4,
                    child: IgnorePointer(
                      child: CustomPaint(painter: _GlowPainter()),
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

  /// Outline in slide-1 pixels, clockwise, smoothed.
  final List<Offset> points;
  final Offset icon;
  final Offset label;

  /// The reel's bright frosted petal (upper right).
  final bool bright;

  /// The reel's top petal sits over the darker neck shadow.
  final bool dark;
}

// Traced from slide 1 (2160 x 2880).
const _shapes = <_PetalShape>[
  // Top petal (rounded triangle, point down toward the glow).
  _PetalShape(
    bright: false,
    dark: true,
    icon: Offset(1322, 905),
    label: Offset(1322, 1010),
    points: [
      Offset(1090, 760),
      Offset(1130, 640),
      Offset(1240, 600),
      Offset(1400, 640),
      Offset(1540, 760),
      Offset(1600, 920),
      Offset(1560, 1080),
      Offset(1450, 1210),
      Offset(1330, 1280),
      Offset(1230, 1230),
      Offset(1140, 1100),
      Offset(1080, 930),
    ],
  ),
  // Upper-right bright petal.
  _PetalShape(
    bright: true,
    icon: Offset(1655, 1215),
    label: Offset(1655, 1315),
    points: [
      Offset(1560, 960),
      Offset(1700, 940),
      Offset(1810, 1010),
      Offset(1890, 1140),
      Offset(1900, 1290),
      Offset(1840, 1400),
      Offset(1700, 1460),
      Offset(1540, 1450),
      Offset(1450, 1370),
      Offset(1430, 1230),
      Offset(1470, 1070),
    ],
  ),
  // Right petal.
  _PetalShape(
    bright: false,
    icon: Offset(1680, 1640),
    label: Offset(1680, 1750),
    points: [
      Offset(1450, 1490),
      Offset(1560, 1455),
      Offset(1760, 1470),
      Offset(1900, 1540),
      Offset(1980, 1660),
      Offset(1980, 1810),
      Offset(1900, 1940),
      Offset(1770, 2010),
      Offset(1640, 1990),
      Offset(1530, 1890),
      Offset(1460, 1740),
      Offset(1430, 1600),
    ],
  ),
  // Lower-right petal.
  _PetalShape(
    bright: false,
    icon: Offset(1300, 1985),
    label: Offset(1300, 2090),
    points: [
      Offset(1100, 1790),
      Offset(1240, 1770),
      Offset(1420, 1800),
      Offset(1550, 1880),
      Offset(1610, 1990),
      Offset(1580, 2120),
      Offset(1460, 2230),
      Offset(1300, 2300),
      Offset(1160, 2280),
      Offset(1070, 2180),
      Offset(1045, 2020),
      Offset(1060, 1880),
    ],
  ),
  // Lower-left petal.
  _PetalShape(
    bright: false,
    icon: Offset(850, 1985),
    label: Offset(850, 2090),
    points: [
      Offset(1050, 1790),
      Offset(910, 1770),
      Offset(730, 1790),
      Offset(590, 1850),
      Offset(510, 1950),
      Offset(520, 2080),
      Offset(630, 2200),
      Offset(800, 2290),
      Offset(950, 2290),
      Offset(1040, 2190),
      Offset(1080, 2030),
      Offset(1080, 1880),
    ],
  ),
  // Left petal.
  _PetalShape(
    bright: false,
    icon: Offset(520, 1620),
    label: Offset(520, 1730),
    points: [
      Offset(720, 1420),
      Offset(560, 1390),
      Offset(400, 1420),
      Offset(290, 1500),
      Offset(240, 1620),
      Offset(260, 1760),
      Offset(360, 1880),
      Offset(500, 1950),
      Offset(640, 1930),
      Offset(750, 1830),
      Offset(810, 1680),
      Offset(800, 1530),
    ],
  ),
];

Path _smoothClosed(List<Offset> pts) {
  final path = Path();
  final n = pts.length;
  Offset mid(Offset a, Offset b) => Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2);
  final start = mid(pts[n - 1], pts[0]);
  path.moveTo(start.dx, start.dy);
  for (var i = 0; i < n; i++) {
    final p = pts[i];
    final next = pts[(i + 1) % n];
    final m = mid(p, next);
    path.quadraticBezierTo(p.dx, p.dy, m.dx, m.dy);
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
    final iconSize = 118 * scale;
    final fontSize = 92 * scale;
    final ink = bright ? Colors.white : const Color(0xD9FFFFFF);

    return Positioned.fromRect(
      rect: bounds,
      child: ScaleTransition(
        scale: Tween<double>(begin: 0.86, end: 1).animate(animation),
        child: GestureDetector(
          behavior: HitTestBehavior.deferToChild,
          onTap: petal.onTap,
          child: ClipPath(
            clipper: _PathClipper(local),
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: CustomPaint(
                painter: _PetalPainter(local, bright: bright, dark: shape.dark),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      left: iconC.dx - bounds.left - iconSize / 2,
                      top: iconC.dy - bounds.top - iconSize / 2,
                      width: iconSize,
                      height: iconSize,
                      child: SvgPicture.asset(
                        petal.iconAsset,
                        colorFilter: ColorFilter.mode(ink, BlendMode.srcIn),
                      ),
                    ),
                    Positioned(
                      left: labelC.dx - bounds.left - bounds.width / 2,
                      top: labelC.dy - bounds.top - fontSize * 0.62,
                      width: bounds.width,
                      child: Text(
                        petal.label,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontWeight: FontWeight.w300,
                          fontSize: fontSize,
                          height: 1.2,
                          color: ink,
                          letterSpacing: -0.5 * scale * 3,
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
            colors: [Color(0xF2FFF4EC), Color(0xD9F3E6E2), Color(0xBFD9E2EA)],
          ).createShader(rect),
      );
    } else if (dark) {
      canvas.drawPath(
        path,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x8C6B4A44), Color(0x8060403C), Color(0x66705050)],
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
              Colors.white.withValues(alpha: 0.30),
              const Color(0xFFBFD6E6).withValues(alpha: 0.22),
              const Color(0xFF8FB4CE).withValues(alpha: 0.26),
            ],
          ).createShader(rect),
      );
    }
    // Luminous rim.
    canvas.save();
    canvas.clipPath(path);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = bright ? 4 : 2.2
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2)
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: bright ? 0.85 : 0.42),
            Colors.white.withValues(alpha: 0.25),
            Colors.white.withValues(alpha: bright ? 0.7 : 0.38),
          ],
        ).createShader(rect),
    );
    // Inner soft sheen along the top edge.
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 22
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14)
        ..color = Colors.white.withValues(alpha: bright ? 0.45 : 0.18),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PetalPainter old) =>
      old.bright != bright || old.path != path;
}

class _GlowPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = ui.Gradient.radial(c, r, const [
          Color(0xFFFFFFFF),
          Color(0xCCFFFFFF),
          Color(0x66EAF4FF),
          Color(0x00FFFFFF),
        ], const [
          0.0,
          0.18,
          0.42,
          1.0,
        ]),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
