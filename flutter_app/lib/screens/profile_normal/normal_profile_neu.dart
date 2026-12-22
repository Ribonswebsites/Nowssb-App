/// Soft tactile sage-gray neumorphic primitives, exact reel palette,
/// carved recessed wells, glowing coral-orange accents, and crisp inline SVGs
/// for Normal-home Profile (Instagram reel Dg_zn6wgHAV). Zero background video.
library;

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../data/app_haptics.dart';

// ── Exact reel palette (sampled from Dg_zn6wgHAV) ───────────────────────────
const kNeuBg = Color(0xFFDFE4E0);
const kNeuSurface = Color(0xFFE1E6E2);
const kNeuSurfaceLight = Color(0xFFE7ECE8);
const kNeuHighlight = Color(0xF2F7FAF8);
const kNeuShadow = Color(0xFFB4BEB7);
const kNeuShadowSoft = Color(0x99B4BEB7);
const kNeuRecessBase = Color(0xFFD5DCD7);
const kNeuRecessDark = Color(0xFFBAC3BC);
const kNeuRecessLight = Color(0xFFF3F6F4);
const kNeuRingOutline = Color(0xFF9EA7A1);

const kNeuCoral = Color(0xFFFF6D3F);
const kNeuCoralMid = Color(0xFFFF7F52);
const kNeuCoralSoft = Color(0xFFFFA584);
const kNeuCoralDeep = Color(0xFFE9582C);
const kNeuCoralGlow = Color(0x66FF6D3F);

const kNeuInk = Color(0xFF1A1E1B);
const kNeuMuted = Color(0xFF666E68);
const kNeuFaint = Color(0xFF838B85);

const kNeuDarkTop = Color(0xFF3E4742);
const kNeuDarkBottom = Color(0xFF161A18);

// ── Crisp inline SVGs ───────────────────────────────────────────────────────

String _hex(Color c) {
  final rgb = c.toARGB32() & 0x00FFFFFF;
  return '#${rgb.toRadixString(16).padLeft(6, '0')}';
}

Widget neuSvg(String svg, {double size = 18}) =>
    SvgPicture.string(svg, width: size, height: size, fit: BoxFit.contain);

String svgBellMuted(Color color) {
  final h = _hex(color);
  return '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M18 8A6 6 0 0 0 6 8c0 7-3 9-3 9h18s-3-2-3-9" stroke="$h" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"/>
  <path d="M13.73 21a2 2 0 0 1-3.46 0" stroke="$h" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"/>
</svg>''';
}

String svgMenuSliders(Color color) {
  final h = _hex(color);
  return '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M4 7h16M4 12h12M4 17h9" stroke="$h" stroke-width="1.9" stroke-linecap="round"/>
  <path d="M17 15l3 2.5-3 2.5" stroke="$h" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
</svg>''';
}

String svgSparkle(Color color) {
  final h = _hex(color);
  return '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M12 3L14.1 9.9L21 12L14.1 14.1L12 21L9.9 14.1L3 12L9.9 9.9L12 3Z" stroke="$h" stroke-width="1.7" stroke-linejoin="round"/>
</svg>''';
}

String svgVolumeWave(Color color) {
  final h = _hex(color);
  return '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M11 5L6 9H3v6h3l5 4V5Z" stroke="$h" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"/>
  <path d="M15.5 8.5a5 5 0 0 1 0 7" stroke="$h" stroke-width="1.8" stroke-linecap="round"/>
  <path d="M18.5 5.8a8.5 8.5 0 0 1 0 12.4" stroke="$h" stroke-width="1.7" stroke-linecap="round"/>
</svg>''';
}

String svgCloudDrop(Color color) {
  final h = _hex(color);
  return '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M7.5 16.5H17a3.5 3.5 0 0 0 .6-6.95A5 5 0 0 0 7.8 8.2a3.8 3.8 0 0 0-.3 8.3Z" stroke="$h" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
  <path d="M10 19.5v1.5M14 19v2" stroke="$h" stroke-width="1.7" stroke-linecap="round"/>
</svg>''';
}

String svgFlameDrop(Color color) {
  final h = _hex(color);
  return '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M12 2.8C12 2.8 18 9.1 18 14.2a6 6 0 1 1-12 0C6 9.1 12 2.8 12 2.8Z" fill="$h"/>
</svg>''';
}

String svgPlaySmall(Color color) {
  final h = _hex(color);
  return '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M15.5 6.5L7.5 12l8 5.5V6.5Z" fill="$h"/>
</svg>''';
}

String svgPauseSmall(Color color) {
  final h = _hex(color);
  return '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <rect x="6.5" y="5.5" width="3.8" height="13" rx="1.4" fill="$h"/>
  <rect x="13.7" y="5.5" width="3.8" height="13" rx="1.4" fill="$h"/>
</svg>''';
}

String svgPlayForwardSmall(Color color) {
  final h = _hex(color);
  return '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M8 6.2L17.2 12L8 17.8V6.2Z" fill="$h"/>
</svg>''';
}

// ── Raised neumorphic surface ───────────────────────────────────────────────

class NeuRaisedBox extends StatelessWidget {
  const NeuRaisedBox({
    super.key,
    required this.child,
    this.radius = 30,
    this.padding,
    this.color = kNeuSurface,
    this.depth = 1.0,
    this.circle = false,
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry? padding;
  final Color color;
  final double depth;
  final bool circle;

  @override
  Widget build(BuildContext context) {
    final d = depth.clamp(0.3, 1.5);
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        shape: circle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: circle ? null : BorderRadius.circular(radius),
        border: Border.all(
          color: const Color(0x70FFFFFF),
          width: 1,
        ),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(color, Colors.white, 0.16)!,
            color,
            Color.lerp(color, kNeuShadow, 0.08)!,
          ],
          stops: const [0.0, 0.55, 1.0],
        ),
        boxShadow: [
          BoxShadow(
            color: kNeuHighlight,
            offset: Offset(-8 * d, -8 * d),
            blurRadius: 20 * d,
            spreadRadius: 0.5,
          ),
          BoxShadow(
            color: kNeuShadow.withValues(alpha: 0.68),
            offset: Offset(9 * d, 11 * d),
            blurRadius: 24 * d,
            spreadRadius: 0.0,
          ),
        ],
      ),
      child: child,
    );
  }
}

// ── Carved-in recessed neumorphic well ──────────────────────────────────────

class NeuRecessedWell extends StatelessWidget {
  const NeuRecessedWell({
    super.key,
    required this.child,
    this.radius = 24,
    this.padding,
    this.circle = false,
    this.depth = 1.0,
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry? padding;
  final bool circle;
  final double depth;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _RecessedWellPainter(
        radius: radius,
        circle: circle,
        depth: depth,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(circle ? 999 : radius),
        child: Padding(
          padding: padding ?? EdgeInsets.zero,
          child: child,
        ),
      ),
    );
  }
}

class _RecessedWellPainter extends CustomPainter {
  _RecessedWellPainter({
    required this.radius,
    required this.circle,
    required this.depth,
  });

  final double radius;
  final bool circle;
  final double depth;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final r = circle ? math.min(size.width, size.height) / 2 : radius;
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(r));

    // Base recessed gradient (slightly darker top-left, lighter bottom-right)
    final basePaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFFCED6D0),
          Color(0xFFDBE1DD),
          Color(0xFFE7ECE9),
        ],
        stops: [0.0, 0.5, 1.0],
      ).createShader(rect);
    canvas.drawRRect(rrect, basePaint);

    // Clip to interior for genuine inner shadows
    canvas.save();
    canvas.clipRRect(rrect);

    // Top-left dark inner shadow
    final darkPath = Path()
      ..addRect(rect.inflate(24))
      ..addRRect(rrect.shift(Offset(4.5 * depth, 5.0 * depth)))
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(
      darkPath,
      Paint()
        ..color = kNeuRecessDark.withValues(alpha: 0.78)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 7 * depth),
    );

    // Bottom-right bright inner highlight
    final lightPath = Path()
      ..addRect(rect.inflate(24))
      ..addRRect(rrect.shift(Offset(-4.0 * depth, -4.5 * depth)))
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(
      lightPath,
      Paint()
        ..color = kNeuRecessLight.withValues(alpha: 0.92)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 6 * depth),
    );

    canvas.restore();

    // Subtle crisp outer rim
    canvas.drawRRect(
      rrect.deflate(0.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..color = const Color(0x66FFFFFF),
    );
  }

  @override
  bool shouldRepaint(covariant _RecessedWellPainter old) =>
      old.radius != radius || old.circle != circle || old.depth != depth;
}

// ── Tactile raised circular button ──────────────────────────────────────────

class NeuCircleButton extends StatefulWidget {
  const NeuCircleButton({
    super.key,
    required this.child,
    required this.onTap,
    this.size = 42,
    this.tooltip,
  });

  final Widget child;
  final VoidCallback onTap;
  final double size;
  final String? tooltip;

  @override
  State<NeuCircleButton> createState() => _NeuCircleButtonState();
}

class _NeuCircleButtonState extends State<NeuCircleButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final btn = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) {
        setState(() => _down = false);
        AppHaptics.selection();
        widget.onTap();
      },
      onTapCancel: () => setState(() => _down = false),
      child: AnimatedScale(
        scale: _down ? 0.93 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOutCubic,
        child: SizedBox(
          width: widget.size,
          height: widget.size,
          child: NeuRaisedBox(
            circle: true,
            depth: _down ? 0.45 : 0.8,
            color: kNeuSurfaceLight,
            child: Center(child: widget.child),
          ),
        ),
      ),
    );
    if (widget.tooltip != null) {
      return Tooltip(message: widget.tooltip!, child: btn);
    }
    return btn;
  }
}

// ── Sculpted peanut / metaball twin-button pill ─────────────────────────────

class NeuPeanutControl extends StatelessWidget {
  const NeuPeanutControl({
    super.key,
    required this.playing,
    required this.onLeftTap,
    required this.onRightTap,
    this.leftKey,
    this.rightKey,
  });

  final bool playing;
  final VoidCallback onLeftTap;
  final VoidCallback onRightTap;
  final Key? leftKey;
  final Key? rightKey;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: CustomPaint(
        painter: _PeanutPainter(),
        child: Row(
          children: [
            Expanded(
              child: GestureDetector(
                key: leftKey,
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  AppHaptics.selection();
                  onLeftTap();
                },
                child: Center(
                  child: neuSvg(svgPlaySmall(kNeuInk), size: 15),
                ),
              ),
            ),
            Expanded(
              child: GestureDetector(
                key: rightKey,
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  AppHaptics.selection();
                  onRightTap();
                },
                child: Center(
                  child: neuSvg(
                    playing
                        ? svgPauseSmall(kNeuInk)
                        : svgPlayForwardSmall(kNeuInk),
                    size: 15,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PeanutPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height;
    final w = size.width;
    final r = h * 0.48;
    final cy = h / 2;
    final leftX = r + 2;
    final rightX = w - r - 2;
    final midX = w / 2;
    final waist = h * 0.28;

    final path = Path()
      ..moveTo(leftX, cy - r)
      ..cubicTo(
        leftX + r * 0.75,
        cy - r,
        midX - 8,
        cy - waist,
        midX,
        cy - waist,
      )
      ..cubicTo(
        midX + 8,
        cy - waist,
        rightX - r * 0.75,
        cy - r,
        rightX,
        cy - r,
      )
      ..arcToPoint(
        Offset(rightX, cy + r),
        radius: Radius.circular(r),
        clockwise: true,
      )
      ..cubicTo(
        rightX - r * 0.75,
        cy + r,
        midX + 8,
        cy + waist,
        midX,
        cy + waist,
      )
      ..cubicTo(
        midX - 8,
        cy + waist,
        leftX + r * 0.75,
        cy + r,
        leftX,
        cy + r,
      )
      ..arcToPoint(
        Offset(leftX, cy - r),
        radius: Radius.circular(r),
        clockwise: true,
      )
      ..close();

    // Soft top-left highlight shadow
    canvas.drawPath(
      path.shift(const Offset(-4, -4)),
      Paint()
        ..color = kNeuHighlight
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    // Soft bottom-right sage shadow
    canvas.drawPath(
      path.shift(const Offset(5, 6)),
      Paint()
        ..color = kNeuShadow.withValues(alpha: 0.85)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
    // Surface fill
    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFECF0ED), kNeuSurface],
        ).createShader(Offset.zero & size),
    );
    // Subtle top edge highlight
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..color = const Color(0x88FFFFFF),
    );
  }

  @override
  bool shouldRepaint(covariant _PeanutPainter old) => false;
}

// ── Glowing coral neumorphic toggle switch ──────────────────────────────────

class NeuCoralSwitch extends StatelessWidget {
  const NeuCoralSwitch({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        AppHaptics.selection();
        onChanged(!value);
      },
      child: SizedBox(
        width: 78,
        height: 40,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Recessed track
            Positioned.fill(
              child: NeuRecessedWell(
                radius: 20,
                depth: 0.85,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: value
                        ? const LinearGradient(
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                            colors: [
                              kNeuCoral,
                              kNeuCoralMid,
                              Color(0xFFFFB296),
                            ],
                          )
                        : null,
                    boxShadow: value
                        ? const [
                            BoxShadow(
                              color: kNeuCoralGlow,
                              blurRadius: 12,
                              spreadRadius: 1,
                            ),
                          ]
                        : null,
                  ),
                ),
              ),
            ),
            // Raised circular thumb
            AnimatedAlign(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutBack,
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFFF3F6F4), Color(0xFFDCE2DE)],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Color(0x66000000),
                        offset: Offset(1, 2),
                        blurRadius: 5,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Circular practice dial painter (exact reel dial) ────────────────────────

class NeuDialPainter extends CustomPainter {
  NeuDialPainter({
    required this.progress,
    required this.active,
  });

  final double progress;
  final bool active;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerR = math.min(size.width, size.height) / 2;
    final trackR = outerR - 14;

    // Subtle track ring
    canvas.drawCircle(
      center,
      trackR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = kNeuRecessDark.withValues(alpha: 0.55),
    );

    // 4 cardinal ticks (12, 3, 6, 9 o'clock)
    final tickPaint = Paint()
      ..color = kNeuInk.withValues(alpha: 0.65)
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 4; i++) {
      final a = -math.pi / 2 + i * (math.pi / 2);
      final p1 = center + Offset(math.cos(a) * (outerR - 8), math.sin(a) * (outerR - 8));
      final p2 = center + Offset(math.cos(a) * (outerR - 19), math.sin(a) * (outerR - 19));
      canvas.drawLine(p1, p2, tickPaint);
    }

    // Glowing coral progress sweep arc
    final clamped = progress.clamp(0.0, 1.0);
    final sweep = clamped * math.pi * 2;
    if (sweep > 0.005) {
      final arcRect = Rect.fromCircle(center: center, radius: trackR);
      canvas.drawArc(
        arcRect,
        -math.pi / 2,
        sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6.5
          ..strokeCap = StrokeCap.round
          ..color = kNeuCoralGlow
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
      canvas.drawArc(
        arcRect,
        -math.pi / 2,
        sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.2
          ..strokeCap = StrokeCap.round
          ..color = kNeuCoral,
      );
    }

    // Thin dark clock hand + glowing coral tip dot
    final handAngle = -math.pi / 2 + sweep;
    final tipOffset = center +
        Offset(
          math.cos(handAngle) * (trackR - 10),
          math.sin(handAngle) * (trackR - 10),
        );
    canvas.drawLine(
      center,
      tipOffset,
      Paint()
        ..color = kNeuInk.withValues(alpha: 0.85)
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round,
    );

    final dotPos = center +
        Offset(math.cos(handAngle) * trackR, math.sin(handAngle) * trackR);
    canvas.drawCircle(
      dotPos,
      active ? 6.5 : 5.2,
      Paint()
        ..color = kNeuCoralGlow
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawCircle(dotPos, 3.8, Paint()..color = kNeuCoral);

    // Raised center pivot cap
    canvas.drawCircle(
      center + const Offset(1.5, 2),
      6.5,
      Paint()
        ..color = kNeuShadow.withValues(alpha: 0.8)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
    canvas.drawCircle(
      center,
      6.0,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF6F9F7), Color(0xFFD6DDD8)],
        ).createShader(Rect.fromCircle(center: center, radius: 6)),
    );
  }

  @override
  bool shouldRepaint(covariant NeuDialPainter old) =>
      old.progress != progress || old.active != active;
}

// ── Dark organic coral-blob media card painter (zero video) ─────────────────

class OrganicBlobPainter extends CustomPainter {
  OrganicBlobPainter({required this.phase});

  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    // Deep matte charcoal-olive gradient
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [kNeuDarkTop, Color(0xFF232926), kNeuDarkBottom],
        ).createShader(rect),
    );

    final t = phase * math.pi * 2;
    final w = size.width;
    final h = size.height;

    // Soft ambient coral halo behind blobs
    final haloCenter = Offset(
      w * (0.52 + 0.06 * math.cos(t)),
      h * (0.50 + 0.05 * math.sin(t)),
    );
    canvas.drawCircle(
      haloCenter,
      w * 0.42,
      Paint()
        ..shader = ui.Gradient.radial(
          haloCenter,
          w * 0.45,
          [const Color(0x66FF6D3F), const Color(0x00FF6D3F)],
        ),
    );

    // Primary organic coral blob
    final c1 = Offset(
      w * (0.56 + 0.09 * math.sin(t)),
      h * (0.46 + 0.07 * math.cos(t * 0.8)),
    );
    final r1 = w * (0.29 + 0.025 * math.sin(t * 1.4));
    _drawBlob(
      canvas,
      c1,
      r1,
      const [Color(0xFFFFB79B), Color(0xFFFF7B4E), Color(0xFFE95328)],
    );

    // Secondary soft peach-coral lobe
    final c2 = Offset(
      w * (0.35 + 0.08 * math.cos(t * 1.1)),
      h * (0.58 + 0.08 * math.sin(t * 0.9)),
    );
    final r2 = w * (0.19 + 0.02 * math.cos(t * 1.6));
    _drawBlob(
      canvas,
      c2,
      r2,
      const [Color(0xFFFFDFC8), Color(0xFFFFA583), Color(0xFFFF6D3F)],
    );

    // Third drifting coral highlight lobe
    final c3 = Offset(
      w * (0.44 + 0.07 * math.sin(t * 1.3 + 1.2)),
      h * (0.34 + 0.06 * math.cos(t * 1.2)),
    );
    final r3 = w * 0.16;
    _drawBlob(
      canvas,
      c3,
      r3,
      const [Color(0xFFFF9B76), Color(0xFFFF6D3F), Color(0xFFD94A22)],
    );
  }

  void _drawBlob(Canvas canvas, Offset c, double r, List<Color> colors) {
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = ui.Gradient.radial(
          c - Offset(r * 0.25, r * 0.25),
          r * 1.35,
          colors,
          const [0.0, 0.58, 1.0],
        ),
    );
  }

  @override
  bool shouldRepaint(covariant OrganicBlobPainter old) => old.phase != phase;
}

// ── Liquid coral wave tube painter (Ambience / Goal slider) ─────────────────

class LiquidWavePainter extends CustomPainter {
  LiquidWavePainter({
    required this.level,
    required this.phase,
  });

  final double level;
  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    final clamped = level.clamp(0.08, 1.0);
    final fillTop = size.height * (1.0 - clamped);
    final waveAmp = 3.2;
    final t = phase * math.pi * 2;

    final path = Path()..moveTo(0, size.height);
    for (double x = 0; x <= size.width; x += 2) {
      final y = fillTop +
          math.sin((x / size.width) * math.pi * 2 + t) * waveAmp +
          math.cos((x / size.width) * math.pi * 3 - t * 0.7) * (waveAmp * 0.45);
      path.lineTo(x, y);
    }
    path
      ..lineTo(size.width, size.height)
      ..close();

    // Soft outer glow
    canvas.drawPath(
      path,
      Paint()
        ..color = kNeuCoralGlow
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );

    // Rich vertical coral-orange liquid gradient
    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFFF9A76),
            kNeuCoralMid,
            kNeuCoral,
            kNeuCoralDeep,
          ],
          stops: [0.0, 0.28, 0.72, 1.0],
        ).createShader(Rect.fromLTWH(0, fillTop, size.width, size.height - fillTop)),
    );

    // Subtle glass specular highlight strip on the left
    final glossRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        size.width * 0.16,
        fillTop + 10,
        size.width * 0.14,
        math.max(0, size.height - fillTop - 22),
      ),
      const Radius.circular(8),
    );
    canvas.drawRRect(
      glossRect,
      Paint()..color = const Color(0x30FFFFFF),
    );
  }

  @override
  bool shouldRepaint(covariant LiquidWavePainter old) =>
      old.level != level || old.phase != phase;
}

// ── Streak coral ring painter ───────────────────────────────────────────────

class StreakRingPainter extends CustomPainter {
  StreakRingPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = math.min(size.width, size.height) / 2 - 5;
    final rect = Rect.fromCircle(center: center, radius: r);

    // Soft recessed ring track
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.5
        ..color = kNeuRecessDark.withValues(alpha: 0.45),
    );

    final sweep = progress.clamp(0.12, 1.0) * math.pi * 2;
    canvas.drawArc(
      rect,
      -math.pi / 2,
      sweep,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7.5
        ..strokeCap = StrokeCap.round
        ..color = kNeuCoralGlow
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawArc(
      rect,
      -math.pi / 2,
      sweep,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.6
        ..strokeCap = StrokeCap.round
        ..shader = const SweepGradient(
          startAngle: -math.pi / 2,
          endAngle: math.pi * 1.5,
          colors: [kNeuCoralSoft, kNeuCoral, kNeuCoralDeep, kNeuCoral],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant StreakRingPainter old) => old.progress != progress;
}
