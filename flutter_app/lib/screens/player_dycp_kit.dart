/// The Player's DYCp style kit (Ribon, Dec 28 — Instagram DYCp1ScDMvB).
///
/// Every Player view except the Player Home tab is drawn with these pieces:
/// a near-black canvas with a faint dot grid and a soft coloured glow
/// along its edges, Outfit light + bold two-line titles, a "← Title ○"
/// header, soft dark rounded tiles, white-knob toggles, round dark glass
/// buttons, a glowing blue pill button, a blue-rimmed card, a chromatic
/// glass lens and a ticked dial over a dark dome.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

const kDycpFont = 'Outfit';
const kDycpBg = Color(0xFF0E0E0F);
const kDycpCard = Color(0xFF151516);
const kDycpTile = Color(0xFF1F1F21);
const kDycpInk = Color(0xFFF4F4F4);
const kDycpMuted = Color(0x8FFFFFFF);
const kDycpFaint = Color(0x47FFFFFF);
const kDycpBlue = Color(0xFF2A6BB3);
const kDycpBlueDeep = Color(0xFF173F6E);
const kDycpRed = Color(0xFFD8564E);

TextStyle dycpText(
  double size, {
  FontWeight weight = FontWeight.w400,
  Color color = kDycpInk,
  double? height,
  double letterSpacing = 0,
}) =>
    TextStyle(
      fontFamily: kDycpFont,
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
    );

/// Near-black canvas, faint dot grid, soft coloured glow along the edges.
class DycpBackdrop extends StatelessWidget {
  const DycpBackdrop({super.key, this.glow = kDycpBlue, required this.child, this.radius});

  final Color glow;
  final Widget child;
  final BorderRadius? radius;

  @override
  Widget build(BuildContext context) {
    final body = Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: kDycpBg),
        Positioned.fill(
          child: IgnorePointer(child: CustomPaint(painter: DycpGlowPainter(glow))),
        ),
        const Positioned.fill(
          child: IgnorePointer(child: CustomPaint(painter: DycpDotGridPainter())),
        ),
        child,
      ],
    );
    if (radius == null) return body;
    return ClipRRect(borderRadius: radius!, child: body);
  }
}

class DycpGlowPainter extends CustomPainter {
  const DycpGlowPainter(this.glow);
  final Color glow;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          colors: [
            glow.withOpacity(.50),
            glow.withOpacity(.16),
            glow.withOpacity(0),
            glow.withOpacity(0),
            glow.withOpacity(.16),
            glow.withOpacity(.42),
          ],
          stops: const [0, .09, .26, .74, .91, 1],
        ).createShader(rect),
    );
    // Darken the top so the glow rises from the lower half, as in the reel.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [kDycpBg.withOpacity(.92), kDycpBg.withOpacity(.25), kDycpBg.withOpacity(0)],
          stops: const [0, .45, 1],
        ).createShader(rect),
    );
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0, .15),
          radius: .75,
          colors: [kDycpBg.withOpacity(.75), kDycpBg.withOpacity(0)],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant DycpGlowPainter old) => old.glow != glow;
}

class DycpDotGridPainter extends CustomPainter {
  const DycpDotGridPainter({this.spacing = 13, this.color = const Color(0x12FFFFFF)});
  final double spacing;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = color;
    for (var y = spacing / 2; y < size.height; y += spacing) {
      for (var x = spacing / 2; x < size.width; x += spacing) {
        canvas.drawCircle(Offset(x, y), .65, p);
      }
    }
  }

  @override
  bool shouldRepaint(covariant DycpDotGridPainter old) => false;
}

/// "←   Title   ○" — the reel's header.
class DycpHeader extends StatelessWidget {
  const DycpHeader({
    super.key,
    required this.title,
    this.onBack,
    this.backKey,
    this.backIcon = Icons.west_rounded,
    this.trailing,
  });

  final String title;
  final VoidCallback? onBack;
  final Key? backKey;
  final IconData backIcon;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: Row(
        children: [
          SizedBox(
            width: 44,
            child: onBack == null
                ? null
                : Semantics(
                    button: true,
                    label: 'Back',
                    child: GestureDetector(
                      key: backKey,
                      behavior: HitTestBehavior.opaque,
                      onTap: onBack,
                      child: SizedBox(
                        width: 44,
                        height: 44,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Icon(backIcon, size: 21, color: kDycpInk),
                        ),
                      ),
                    ),
                  ),
          ),
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: dycpText(16, color: const Color(0xE6FFFFFF)),
            ),
          ),
          SizedBox(width: 44, child: Align(alignment: Alignment.centerRight, child: trailing)),
        ],
      ),
    );
  }
}

/// The reel's thin outline circle at the header's right.
class DycpRingButton extends StatelessWidget {
  const DycpRingButton({super.key, required this.onTap, this.label = 'More'});
  final VoidCallback onTap;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Align(
            alignment: Alignment.centerRight,
            child: Container(
              width: 19,
              height: 19,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: kDycpInk, width: 1.6),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Connect your / Pulsetto device": a light line over a bold line.
class DycpHeroTitle extends StatelessWidget {
  const DycpHeroTitle({super.key, required this.light, required this.bold, this.size = 33});
  final String light;
  final String bold;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(light,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: dycpText(size, weight: FontWeight.w300, height: 1.14, letterSpacing: -.3)),
        Text(bold,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: dycpText(size, weight: FontWeight.w700, height: 1.14, letterSpacing: -.4)),
      ],
    );
  }
}

/// Soft dark rounded tile ("-1 min", "Scan", "Off ⬤").
class DycpTile extends StatelessWidget {
  const DycpTile({
    super.key,
    required this.child,
    this.onTap,
    this.height,
    this.radius = 30,
    this.padding = const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
    this.selected = false,
    this.semanticLabel,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double? height;
  final double radius;
  final EdgeInsetsGeometry padding;
  final bool selected;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final tile = Container(
      height: height,
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: selected
              ? const [Color(0xFF2A2A2D), Color(0xFF1F1F22)]
              : const [Color(0xE6232325), Color(0xE61A1A1C)],
        ),
        border: Border.all(color: selected ? const Color(0x2EFFFFFF) : const Color(0x0FFFFFFF)),
        boxShadow: const [
          BoxShadow(color: Color(0x59000000), blurRadius: 18, offset: Offset(0, 8)),
        ],
      ),
      child: child,
    );
    if (onTap == null) return tile;
    return Semantics(
      button: true,
      label: semanticLabel,
      child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTap, child: tile),
    );
  }
}

/// The reel's toggle: white knob on a dark track; blue track when on.
class DycpToggle extends StatelessWidget {
  const DycpToggle({super.key, required this.value, this.onChanged});
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      toggled: value,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onChanged == null ? null : () => onChanged!(!value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          width: 50,
          height: 30,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(99),
            color: value ? kDycpBlue : const Color(0x33FFFFFF),
            boxShadow: value ? [BoxShadow(color: kDycpBlue.withOpacity(.55), blurRadius: 14)] : null,
          ),
          child: AnimatedAlign(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            alignment: value ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              width: 24,
              height: 24,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: Color(0x40000000), blurRadius: 6, offset: Offset(0, 2))],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Round dark glass button (the reel's ♫+ / ▷ / battery circles).
class DycpCircleButton extends StatelessWidget {
  const DycpCircleButton({
    super.key,
    required this.icon,
    this.onTap,
    this.size = 54,
    this.iconSize = 20,
    this.label,
  });
  final IconData icon;
  final VoidCallback? onTap;
  final double size;
  final double iconSize;
  final String? label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF2A2A2C), Color(0xFF1B1B1D)],
            ),
            border: Border.all(color: const Color(0x14FFFFFF)),
            boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 16, offset: Offset(0, 6))],
          ),
          child: Icon(icon, size: iconSize, color: kDycpInk),
        ),
      ),
    );
  }
}

/// The reel's glowing blue "Set Reminder" pill.
class DycpGlowButton extends StatelessWidget {
  const DycpGlowButton({super.key, required this.label, required this.onTap, this.height = 66});
  final String label;
  final VoidCallback onTap;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(height / 2),
            gradient: const RadialGradient(
              center: Alignment(0, -.2),
              radius: 1.6,
              colors: [Color(0xFF1C3F68), Color(0xFF2A69B0)],
            ),
            border: Border.all(color: const Color(0x3D8DBBFF)),
            boxShadow: [
              BoxShadow(color: kDycpBlue.withOpacity(.55), blurRadius: 26, spreadRadius: 1),
              const BoxShadow(color: Color(0x80000000), blurRadius: 10, offset: Offset(0, 6)),
            ],
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(label, maxLines: 1, style: dycpText(15, weight: FontWeight.w500)),
          ),
        ),
      ),
    );
  }
}

/// The reel's "Daily Goal" card: a dark rounded card with a blue rim glow.
class DycpGlowCard extends StatelessWidget {
  const DycpGlowCard({
    super.key,
    required this.child,
    this.glow = kDycpBlue,
    this.radius = 40,
    this.padding = const EdgeInsets.fromLTRB(16, 22, 16, 16),
  });
  final Widget child;
  final Color glow;
  final double radius;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final br = BorderRadius.circular(radius);
    return Container(
      decoration: BoxDecoration(
        borderRadius: br,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [const Color(0x33FFFFFF), glow.withOpacity(.55), glow],
          stops: const [0, .55, 1],
        ),
        boxShadow: [
          BoxShadow(color: glow.withOpacity(.30), blurRadius: 30, offset: const Offset(0, 12)),
        ],
      ),
      padding: const EdgeInsets.all(1.4),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius - 1.4),
        child: Stack(
          children: [
            const Positioned.fill(child: ColoredBox(color: kDycpCard)),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [glow.withOpacity(.22), glow.withOpacity(0), glow.withOpacity(0), glow.withOpacity(.22)],
                    stops: const [0, .14, .86, 1],
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [glow.withOpacity(0), glow.withOpacity(0), glow.withOpacity(.26)],
                    stops: const [0, .78, 1],
                  ),
                ),
              ),
            ),
            Padding(padding: padding, child: child),
          ],
        ),
      ),
    );
  }
}

/// Dark glass lens with the reel's orange / red / blue chromatic ring.
class DycpLens extends StatelessWidget {
  const DycpLens({super.key, required this.size, this.child, this.underGlow});
  final double size;
  final Widget? child;

  /// The red glow under the dial's lens ("5").
  final Color? underGlow;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _LensPainter(underGlow),
        child: Center(child: child),
      ),
    );
  }
}

class _LensPainter extends CustomPainter {
  const _LensPainter(this.underGlow);
  final Color? underGlow;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-.3, -.4),
          colors: [Color(0xFF34343A), Color(0xFF141416), Color(0xFF0B0B0C)],
          stops: [0, .6, 1],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    if (underGlow != null) {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r * .9),
        math.pi * .32,
        math.pi * .36,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * .16
          ..strokeCap = StrokeCap.round
          ..color = underGlow!
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );
    } else {
      final ring = Rect.fromCircle(center: c, radius: r * .86);
      canvas.drawCircle(
        c,
        r * .86,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * .13
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * .07)
          ..shader = const SweepGradient(
            colors: [
              Color(0x00FF7A2E),
              Color(0xFFFF7A2E),
              Color(0x00FF7A2E),
              Color(0xCCE2452B),
              Color(0x00E2452B),
              Color(0x00E2452B),
              Color(0xFFFF8A3C),
              Color(0x002E7CE2),
              Color(0xCC2E7CE2),
              Color(0x00FF7A2E),
            ],
            stops: [0, .07, .16, .3, .4, .55, .62, .72, .8, 1],
          ).createShader(ring),
      );
    }
    canvas.drawCircle(
      c,
      r - .6,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0x80FFFFFF), Color(0x14FFFFFF), Color(0x59FFFFFF)],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
  }

  @override
  bool shouldRepaint(covariant _LensPainter old) => old.underGlow != underGlow;
}

/// The reel's grain disc + dotted orbit + lens ("Daily Goal 1/2").
class DycpGoalVisual extends StatelessWidget {
  const DycpGoalVisual({super.key, required this.lens, this.disc, this.height = 150});
  final Widget lens;

  /// Optional picture for the big disc (falls back to the white grain fan).
  final Widget? disc;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: LayoutBuilder(builder: (context, c) {
        final d = height * .82;
        final w = c.maxWidth;
        final discLeft = (w / 2 - d * .92).clamp(0.0, w);
        final lensD = d * .62;
        final orbitD = d * 1.0;
        final orbitCx = discLeft + d + orbitD * .42;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _OrbitPainter(
                  discCenter: Offset(discLeft + d / 2, height / 2),
                  discR: d / 2,
                  orbitCenter: Offset(orbitCx, height / 2),
                  orbitR: orbitD / 2,
                ),
              ),
            ),
            Positioned(
              left: discLeft,
              top: (height - d) / 2,
              width: d,
              height: d,
              child: ClipOval(
                child: disc ?? const CustomPaint(painter: _GrainFanPainter()),
              ),
            ),
            Positioned(
              left: orbitCx - lensD / 2,
              top: (height - lensD) / 2,
              width: lensD,
              height: lensD,
              child: lens,
            ),
          ],
        );
      }),
    );
  }
}

class _OrbitPainter extends CustomPainter {
  const _OrbitPainter({required this.discCenter, required this.discR, required this.orbitCenter, required this.orbitR});
  final Offset discCenter;
  final double discR;
  final Offset orbitCenter;
  final double orbitR;

  void _dotted(Canvas canvas, Offset c, double r, Color color, int n) {
    final p = Paint()..color = color;
    for (var i = 0; i < n; i++) {
      final a = i * 2 * math.pi / n;
      canvas.drawCircle(c + Offset(math.cos(a) * r, math.sin(a) * r), .9, p);
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    // The faint "tube" joining disc and orbit.
    final tube = Rect.fromLTRB(discCenter.dx, discCenter.dy - discR, orbitCenter.dx, discCenter.dy + discR);
    canvas.drawRect(
      tube,
      Paint()
        ..shader = const LinearGradient(colors: [Color(0x26FFFFFF), Color(0x05FFFFFF)]).createShader(tube),
    );
    _dotted(canvas, discCenter - Offset(discR * .5, 0), discR * 1.0, const Color(0x2EFFFFFF), 90);
    _dotted(canvas, orbitCenter, orbitR, const Color(0xB3FFFFFF), 72);
    _dotted(canvas, orbitCenter + Offset(orbitR * .7, 0), orbitR * .95, const Color(0x24FFFFFF), 80);
    final sq = Paint()..color = Colors.white;
    for (final o in [
      Offset(discCenter.dx - discR, discCenter.dy),
      Offset(discCenter.dx + discR, discCenter.dy),
      Offset(orbitCenter.dx + orbitR, orbitCenter.dy),
    ]) {
      canvas.drawRect(Rect.fromCenter(center: o, width: 6, height: 6), sq);
    }
  }

  @override
  bool shouldRepaint(covariant _OrbitPainter old) =>
      old.discCenter != discCenter || old.orbitCenter != orbitCenter || old.discR != discR || old.orbitR != orbitR;
}

class _GrainFanPainter extends CustomPainter {
  const _GrainFanPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final c = rect.center;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = SweepGradient(
          center: Alignment.center,
          colors: const [Color(0xFFF2F2F2), Color(0xFF8E8E8E), Color(0xFF2A2A2A), Color(0xFF606060), Color(0xFFF2F2F2)],
          stops: const [0, .25, .5, .7, 1],
          transform: const GradientRotation(math.pi * .02),
        ).createShader(rect),
    );
    // Lower half: the bright flat face, as in the reel.
    canvas.drawArc(rect, 0, math.pi, true, Paint()..color = const Color(0xFFE9E9E9));
    final rnd = math.Random(7);
    final grain = Paint();
    for (var i = 0; i < 900; i++) {
      final dx = rnd.nextDouble() * size.width;
      final dy = rnd.nextDouble() * size.height;
      grain.color = (rnd.nextBool() ? Colors.white : Colors.black).withOpacity(.10);
      canvas.drawCircle(Offset(dx, dy), .55, grain);
    }
    canvas.drawLine(c, Offset(size.width, c.dy), Paint()..color = Colors.white..strokeWidth = 2.2);
  }

  @override
  bool shouldRepaint(covariant _GrainFanPainter old) => false;
}

/// The reel's "Intensity" dial: a large value in a lens, the neighbouring
/// values at the arc ends, a ticked arc over a dark dome, « » inside.
class DycpDial extends StatelessWidget {
  const DycpDial({
    super.key,
    required this.value,
    required this.leftLabel,
    required this.rightLabel,
    required this.onLeft,
    required this.onRight,
    required this.onPrev,
    required this.onNext,
    this.onValueTap,
    this.valueKey,
    this.leftKey,
    this.rightKey,
    this.prevKey,
    this.nextKey,
    this.unit,
    this.glow = kDycpRed,
    this.height = 230,
  });

  final String value;
  final String leftLabel;
  final String rightLabel;
  final VoidCallback onLeft;
  final VoidCallback onRight;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final VoidCallback? onValueTap;
  final Key? valueKey;
  final Key? leftKey;
  final Key? rightKey;
  final Key? prevKey;
  final Key? nextKey;
  final String? unit;
  final Color glow;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: LayoutBuilder(builder: (context, c) {
        final w = c.maxWidth;
        final arcR = math.min(w * .50, height * .9);
        final arcCenter = Offset(w / 2, height * .36 + arcR);
        const lens = 78.0;
        Widget sideLabel(String t, Key? k, VoidCallback onTap, bool left) => Positioned(
              left: left ? 0 : null,
              right: left ? null : 0,
              top: height * .17,
              child: Semantics(
                button: true,
                label: t,
                child: GestureDetector(
                  key: k,
                  behavior: HitTestBehavior.opaque,
                  onTap: onTap,
                  child: SizedBox(
                    width: 56,
                    height: 64,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FittedBox(
                          child: Text(t, style: dycpText(28, weight: FontWeight.w300, color: kDycpFaint)),
                        ),
                        const SizedBox(height: 6),
                        Container(width: 3, height: 3, decoration: const BoxDecoration(color: kDycpFaint, shape: BoxShape.circle)),
                      ],
                    ),
                  ),
                ),
              ),
            );
        Widget chevron(IconData i, Key? k, VoidCallback onTap, double dx, String label) => Positioned(
              left: w / 2 + dx - 26,
              top: height * .70,
              child: Semantics(
                button: true,
                label: label,
                child: GestureDetector(
                  key: k,
                  behavior: HitTestBehavior.opaque,
                  onTap: onTap,
                  child: SizedBox(width: 52, height: 44, child: Icon(i, size: 22, color: kDycpInk)),
                ),
              ),
            );
        return Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned.fill(
              child: ClipRect(
                child: CustomPaint(painter: _DialPainter(arcCenter: arcCenter, arcR: arcR)),
              ),
            ),
            sideLabel(leftLabel, leftKey, onLeft, true),
            sideLabel(rightLabel, rightKey, onRight, false),
            Positioned(
              left: w / 2 - lens / 2,
              top: 0,
              child: GestureDetector(
                key: valueKey,
                behavior: HitTestBehavior.opaque,
                onTap: onValueTap,
                child: Semantics(
                  button: onValueTap != null,
                  label: unit == null ? value : '$value $unit',
                  child: DycpLens(
                    size: lens,
                    underGlow: glow,
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: FittedBox(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(value, style: dycpText(32, weight: FontWeight.w400, height: 1)),
                            if (unit != null) Text(unit!, style: dycpText(10, color: kDycpMuted)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: w / 2 - 4,
              top: lens + 3,
              child: CustomPaint(size: const Size(8, 6), painter: _TrianglePainter()),
            ),
            chevron(Icons.keyboard_double_arrow_left_rounded, prevKey, onPrev, -64, 'Lower'),
            chevron(Icons.keyboard_double_arrow_right_rounded, nextKey, onNext, 64, 'Higher'),
          ],
        );
      }),
    );
  }
}

class _TrianglePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(p, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _DialPainter extends CustomPainter {
  const _DialPainter({required this.arcCenter, required this.arcR});
  final Offset arcCenter;
  final double arcR;

  @override
  void paint(Canvas canvas, Size size) {
    // Dark dome.
    final dome = Rect.fromCircle(center: arcCenter, radius: arcR * .86);
    canvas.drawCircle(
      arcCenter,
      arcR * .86,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF242426), Color(0xFF151517)],
          stops: [0, .4],
        ).createShader(dome),
    );
    canvas.drawCircle(
      arcCenter,
      arcR * .86,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0x1AFFFFFF),
    );
    // Centre seam.
    canvas.drawLine(
      Offset(arcCenter.dx, arcCenter.dy - arcR * .86),
      Offset(arcCenter.dx, size.height),
      Paint()
        ..color = const Color(0x1FFFFFFF)
        ..strokeWidth = 1,
    );
    // Ticks.
    final tick = Paint()
      ..color = const Color(0xCCFFFFFF)
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;
    const n = 64;
    for (var i = 0; i <= n; i++) {
      final a = math.pi + math.pi * i / n;
      final major = i % 8 == 0;
      final r1 = arcR * .92;
      final r2 = r1 + (major ? 9 : 6);
      final dir = Offset(math.cos(a), math.sin(a));
      final p1 = arcCenter + dir * r1;
      final p2 = arcCenter + dir * r2;
      if (p1.dy > size.height || p2.dy > size.height) continue;
      canvas.drawLine(p1, p2, tick);
    }
  }

  @override
  bool shouldRepaint(covariant _DialPainter old) => old.arcCenter != arcCenter || old.arcR != arcR;
}


/// A muted, always-looping clip over its own still (the Player's prism
/// heroes). Owns its decoder so it never freezes waiting for the shared
/// pool; keeps moving in Still mode and holds the still only when the OS
/// asks for reduced motion.
class PrismLoopVideo extends StatefulWidget {
  const PrismLoopVideo({
    super.key,
    required this.asset,
    required this.still,
    this.fit = BoxFit.contain,
    this.alignment = Alignment.center,
  });

  final String asset;
  final String still;
  final BoxFit fit;
  final Alignment alignment;

  @override
  State<PrismLoopVideo> createState() => _PrismLoopVideoState();
}

class _PrismLoopVideoState extends State<PrismLoopVideo> with WidgetsBindingObserver {
  VideoPlayerController? _c;
  bool _reduce = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _init();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce != _reduce) {
      _reduce = reduce;
      final c = _c;
      if (c != null && c.value.isInitialized) {
        reduce ? c.pause() : c.play();
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final c = _c;
    if (c == null || !c.value.isInitialized) return;
    if (state == AppLifecycleState.resumed && !_reduce) c.play();
  }

  Future<void> _init() async {
    // Android can refuse a decoder for a moment while other clips release
    // theirs, so a failed open is retried once before the still stays.
    for (var attempt = 0; attempt < 2; attempt++) {
      VideoPlayerController? c;
      try {
        c = VideoPlayerController.asset(
          widget.asset,
          videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
        );
        await c.initialize();
        // Muted and mixed, so Android audio focus never blocks autoplay.
        await c.setVolume(0);
        await c.setLooping(true);
        if (!_reduce) await c.play();
        if (!mounted) {
          await c.dispose();
          return;
        }
        final ready = c;
        ready.addListener(_onTick);
        setState(() => _c = ready);
        return;
      } catch (_) {
        try {
          await c?.dispose();
        } catch (_) {}
        if (attempt == 0) {
          await Future<void>.delayed(const Duration(milliseconds: 350));
          if (!mounted) return;
        }
      }
    }
  }

  bool _shown = false;

  void _onTick() {
    final c = _c;
    if (!mounted || c == null) return;
    // Swap the video in over the poster as soon as it is initialized, and
    // restart it if the platform paused it (not in reduced motion).
    if (!_shown && c.value.isInitialized) {
      _shown = true;
      setState(() {});
    }
    if (!_reduce &&
        c.value.isInitialized &&
        !c.value.isPlaying &&
        !c.value.isBuffering) {
      c.play();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _c?.removeListener(_onTick);
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(widget.still, fit: widget.fit, alignment: widget.alignment, filterQuality: FilterQuality.high),
        if (c != null && c.value.isInitialized)
          FittedBox(
            fit: widget.fit,
            alignment: widget.alignment,
            clipBehavior: Clip.hardEdge,
            child: SizedBox(
              width: c.value.size.width,
              height: c.value.size.height,
              child: VideoPlayer(c),
            ),
          ),
      ],
    );
  }
}
