import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Smoked liquid-glass squircle with the thick frosted rim from the
/// "Fast Contacts" widget (Instagram DfSQ3SEjNUg, slides 1, 2 and 6).
class FastContactGlass extends StatelessWidget {
  const FastContactGlass({
    super.key,
    required this.child,
    this.radius = 34,
    this.rim = 7,
    this.padding = EdgeInsets.zero,
  });

  final Widget child;
  final double radius;
  final double rim;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final inner = radius - rim;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: const [
          BoxShadow(
            color: Color(0x40000000),
            blurRadius: 26,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: CustomPaint(
            foregroundPainter: _RimEdgePainter(radius: radius),
            child: Container(
              padding: EdgeInsets.all(rim),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xB8D9DCE1),
                    Color(0x8AA9ADB5),
                    Color(0xA6C9CCD2),
                  ],
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(inner),
                child: CustomPaint(
                  painter: _SmokedFacePainter(radius: inner),
                  foregroundPainter: _InnerRimPainter(radius: inner),
                  child: Padding(padding: padding, child: child),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SmokedFacePainter extends CustomPainter {
  const _SmokedFacePainter({required this.radius});
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rr = RRect.fromRectAndRadius(rect, Radius.circular(radius));
    canvas.drawRRect(
      rr,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xF22A2B2F), Color(0xF7141517), Color(0xFA0B0B0D)],
        ).createShader(rect),
    );
    // Soft light falling from the top edge, like the reference glass.
    canvas.drawRRect(
      rr,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.2, -1.15),
          radius: 1.1,
          colors: const [Color(0x40FFFFFF), Color(0x00FFFFFF)],
        ).createShader(rect),
    );
    // Faint dot-matrix field.
    final dot = Paint()..color = const Color(0x14FFFFFF);
    const step = 7.0;
    for (double y = step / 2; y < size.height; y += step) {
      for (double x = step / 2; x < size.width; x += step) {
        canvas.drawCircle(Offset(x, y), 0.55, dot);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SmokedFacePainter old) => old.radius != radius;
}

class _InnerRimPainter extends CustomPainter {
  const _InnerRimPainter({required this.radius});
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(0.5, 0.5, size.width - 1, size.height - 1);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(radius)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x66FFFFFF), Color(0x14FFFFFF), Color(0x26FFFFFF)],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _InnerRimPainter old) => old.radius != radius;
}

class _RimEdgePainter extends CustomPainter {
  const _RimEdgePainter({required this.radius});
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(0.6, 0.6, size.width - 1.2, size.height - 1.2);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(radius)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xF2FFFFFF), Color(0x80FFFFFF), Color(0xCCFFFFFF)],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _RimEdgePainter old) => old.radius != radius;
}

/// Small frosted capsule with a short dash, like the "Synced" pill.
class FastContactPill extends StatelessWidget {
  const FastContactPill({super.key, required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: Container(
          padding: const EdgeInsets.fromLTRB(11, 5, 11, 5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x38FFFFFF), Color(0x14FFFFFF)],
            ),
            border: Border.all(color: const Color(0x40FFFFFF), width: 0.8),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                maxLines: 1,
                style: const TextStyle(
                  color: Color(0xE6FFFFFF),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w400,
                  letterSpacing: -0.1,
                  height: 1.1,
                ),
              ),
              const SizedBox(height: 3),
              Container(
                width: 12,
                height: 2,
                decoration: BoxDecoration(
                  color: const Color(0xF2FFFFFF),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Round glass bubble with a soft rim, used for the overlapping circles.
class FastContactBubble extends StatelessWidget {
  const FastContactBubble({
    super.key,
    required this.size,
    required this.child,
    this.tint = const Color(0xFF3A3D45),
    this.glow,
  });

  final double size;
  final Widget child;
  final Color tint;
  final Color? glow;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: const Alignment(-0.35, -0.45),
          radius: 1.0,
          colors: [
            Color.lerp(tint, Colors.white, 0.28)!,
            tint,
            Color.lerp(tint, Colors.black, 0.45)!,
          ],
        ),
        border: Border.all(color: const Color(0x8CFFFFFF), width: 1.1),
        boxShadow: [
          const BoxShadow(
            color: Color(0x66000000),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
          if (glow != null)
            BoxShadow(color: glow!.withValues(alpha: 0.45), blurRadius: 14),
        ],
      ),
      alignment: Alignment.center,
      child: child,
    );
  }
}
