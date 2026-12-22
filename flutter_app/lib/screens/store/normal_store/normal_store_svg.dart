/// Custom inline SVG icons, tactile micro-interactions, ambient floating
/// accents, circular radial reveal transition, and checkout celebration
/// animations for the Normal-home Store UI.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

// ── Inline SVG builders (crisp 24×24 viewBox vectors) ───────────────────────

String _hex(Color c) {
  final rgb = c.toARGB32() & 0x00FFFFFF;
  return '#${rgb.toRadixString(16).padLeft(6, '0')}';
}

/// Crisp heart SVG (outline or filled).
String svgWishlistHeart(Color color, {required bool filled}) {
  final h = _hex(color);
  if (filled) {
    return '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M12 21.1C11.7 21.1 11.4 21 11.2 20.8C6.1 16.5 2.5 13.1 2.5 8.8C2.5 5.6 5 3.2 8.1 3.2C9.9 3.2 11.3 4.1 12 5.3C12.7 4.1 14.1 3.2 15.9 3.2C19 3.2 21.5 5.6 21.5 8.8C21.5 13.1 17.9 16.5 12.8 20.8C12.6 21 12.3 21.1 12 21.1Z" fill="$h"/>
</svg>''';
  }
  return '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M12 20.4C11.8 20.4 11.5 20.3 11.3 20.1C6.5 16.1 3.2 12.9 3.2 8.9C3.2 6.1 5.4 3.9 8.1 3.9C9.8 3.9 11.2 4.8 12 6.1C12.8 4.8 14.2 3.9 15.9 3.9C18.6 3.9 20.8 6.1 20.8 8.9C20.8 12.9 17.5 16.1 12.7 20.1C12.5 20.3 12.2 20.4 12 20.4Z" stroke="$h" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>
</svg>''';
}

/// Crisp Buy Bag with lightning/instant-buy emblem SVG.
String svgBuyBag(Color color) {
  final h = _hex(color);
  return '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M6.2 7.5H17.8L19.1 19.3C19.2 20.2 18.5 21 17.6 21H6.4C5.5 21 4.8 20.2 4.9 19.3L6.2 7.5Z" stroke="$h" stroke-width="1.9" stroke-linejoin="round"/>
  <path d="M9 7.5V6.2C9 4.5 10.3 3.2 12 3.2C13.7 3.2 15 4.5 15 6.2V7.5" stroke="$h" stroke-width="1.9" stroke-linecap="round"/>
  <path d="M12.7 10.6L10.3 14.3H12.2L11.4 17.6L14 13.7H12.1L12.7 10.6Z" fill="$h"/>
</svg>''';
}

/// Crisp Add-to-Cart bag SVG (with + or checkmark badge).
String svgCartBag(Color color, {bool checked = false}) {
  final h = _hex(color);
  if (checked) {
    return '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M6 7.5H18L19.2 19.2C19.3 20.1 18.6 21 17.7 21H6.3C5.4 21 4.7 20.1 4.8 19.2L6 7.5Z" stroke="$h" stroke-width="1.9" stroke-linejoin="round"/>
  <path d="M9 7.5V6.2C9 4.5 10.3 3.2 12 3.2C13.7 3.2 15 4.5 15 6.2V7.5" stroke="$h" stroke-width="1.9" stroke-linecap="round"/>
  <path d="M9.3 14.3L11.2 16.2L15 12.1" stroke="$h" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>
</svg>''';
  }
  return '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M6 7.5H18L19.2 19.2C19.3 20.1 18.6 21 17.7 21H6.3C5.4 21 4.7 20.1 4.8 19.2L6 7.5Z" stroke="$h" stroke-width="1.9" stroke-linejoin="round"/>
  <path d="M9 7.5V6.2C9 4.5 10.3 3.2 12 3.2C13.7 3.2 15 4.5 15 6.2V7.5" stroke="$h" stroke-width="1.9" stroke-linecap="round"/>
  <path d="M12 11.4V16.8M9.3 14.1H14.7" stroke="$h" stroke-width="2" stroke-linecap="round"/>
</svg>''';
}

/// Crisp 4-point editorial sparkle SVG.
String svgSparkle(Color color) {
  final h = _hex(color);
  return '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M12 2L14.2 9.8L22 12L14.2 14.2L12 22L9.8 14.2L2 12L9.8 9.8L12 2Z" fill="$h"/>
</svg>''';
}

/// Crisp 5-point golden star SVG (matching scene_02 floating stars).
String svgStar(Color color) {
  final h = _hex(color);
  return '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M12 2.4L14.8 8.4L21.4 9.2L16.5 13.7L17.8 20.2L12 17L6.2 20.2L7.5 13.7L2.6 9.2L9.2 8.4L12 2.4Z" fill="$h"/>
</svg>''';
}

/// Crisp Store Home icon SVG.
String svgNavStore(Color color) {
  final h = _hex(color);
  return '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M3.5 10.6L12 3.8L20.5 10.6V19.2C20.5 20 19.9 20.6 19.1 20.6H14.8V14.7H9.2V20.6H4.9C4.1 20.6 3.5 20 3.5 19.2V10.6Z" stroke="$h" stroke-width="2" stroke-linejoin="round"/>
</svg>''';
}

/// Crisp Words catalog cube/archive icon SVG.
String svgNavWords(Color color) {
  final h = _hex(color);
  return '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M12 3.2L20 7.6V16.4L12 20.8L4 16.4V7.6L12 3.2Z" stroke="$h" stroke-width="1.9" stroke-linejoin="round"/>
  <path d="M4 7.6L12 12L20 7.6M12 12V20.8" stroke="$h" stroke-width="1.9" stroke-linejoin="round"/>
</svg>''';
}

/// Crisp Meanings open-book icon SVG.
String svgNavMeanings(Color color) {
  final h = _hex(color);
  return '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M12 6.2C10.3 4.8 7.8 4.4 4.2 5.2V18.2C7.8 17.4 10.3 17.8 12 19.2C13.7 17.8 16.2 17.4 19.8 18.2V5.2C16.2 4.4 13.7 4.8 12 6.2Z" stroke="$h" stroke-width="1.9" stroke-linejoin="round"/>
  <path d="M12 6.2V19.2" stroke="$h" stroke-width="1.9"/>
</svg>''';
}

/// Crisp Cart bag icon SVG (clean outline for nav).
String svgNavCart(Color color) {
  final h = _hex(color);
  return '''
<svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M6 8H18L19.1 19.2C19.2 20.1 18.5 20.8 17.6 20.8H6.4C5.5 20.8 4.8 20.1 4.9 19.2L6 8Z" stroke="$h" stroke-width="1.9" stroke-linejoin="round"/>
  <path d="M9.2 8V6.3C9.2 4.7 10.4 3.4 12 3.4C13.6 3.4 14.8 4.7 14.8 6.3V8" stroke="$h" stroke-width="1.9" stroke-linecap="round"/>
</svg>''';
}

/// Convenience widget rendering an inline SVG string at [size].
class NormalSvgIcon extends StatelessWidget {
  const NormalSvgIcon({
    super.key,
    required this.svg,
    this.size = 20,
  });

  final String svg;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.string(
      svg,
      width: size,
      height: size,
    );
  }
}

// ── Animated Wishlist Heart SVG (scale pop + radial burst ring + sparkles) ──

class AnimatedWishlistHeartSvg extends StatefulWidget {
  const AnimatedWishlistHeartSvg({
    super.key,
    required this.wished,
    required this.onTap,
    this.size = 20,
    this.activeColor = const Color(0xFFFF5A5F),
    this.inactiveColor = Colors.white,
    this.burstColor = const Color(0xFFFFD166),
    this.semanticLabel,
  });

  final bool wished;
  final VoidCallback onTap;
  final double size;
  final Color activeColor;
  final Color inactiveColor;
  final Color burstColor;
  final String? semanticLabel;

  @override
  State<AnimatedWishlistHeartSvg> createState() =>
      _AnimatedWishlistHeartSvgState();
}

class _AnimatedWishlistHeartSvgState extends State<AnimatedWishlistHeartSvg>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
  }

  @override
  void didUpdateWidget(covariant AnimatedWishlistHeartSvg oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.wished && !oldWidget.wished) {
      _ctrl.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _handleTap() {
    if (!widget.wished) {
      _ctrl.forward(from: 0);
    }
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.wished ? widget.activeColor : widget.inactiveColor;
    return Semantics(
      button: true,
      label: widget.semanticLabel ??
          (widget.wished ? 'Remove from wishlist' : 'Save to wishlist'),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _handleTap,
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (context, child) {
            final t = _ctrl.value;
            double scale = 1.0;
            if (t > 0 && t < 1) {
              if (t < 0.35) {
                scale = 1.0 + (t / 0.35) * 0.32;
              } else if (t < 0.65) {
                scale = 1.32 - ((t - 0.35) / 0.30) * 0.40;
              } else {
                scale = 0.92 + ((t - 0.65) / 0.35) * 0.08;
              }
            }
            return SizedBox(
              width: widget.size + 12,
              height: widget.size + 12,
              child: Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  if (t > 0 && t < 1)
                    CustomPaint(
                      size: Size(widget.size * 2.1, widget.size * 2.1),
                      painter: _HeartBurstPainter(
                        progress: t,
                        ringColor: widget.activeColor,
                        sparkleColor: widget.burstColor,
                      ),
                    ),
                  Transform.scale(
                    scale: scale,
                    child: NormalSvgIcon(
                      svg: svgWishlistHeart(color, filled: widget.wished),
                      size: widget.size,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _HeartBurstPainter extends CustomPainter {
  const _HeartBurstPainter({
    required this.progress,
    required this.ringColor,
    required this.sparkleColor,
  });

  final double progress;
  final Color ringColor;
  final Color sparkleColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxR = size.width * 0.48;
    final fade = (1.0 - progress).clamp(0.0, 1.0);

    // Expanding burst ring
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0 * fade
      ..color = ringColor.withValues(alpha: 0.65 * fade);
    canvas.drawCircle(center, maxR * (0.35 + progress * 0.65), ringPaint);

    // 6 radiating sparkle dots
    final dotPaint = Paint()..color = sparkleColor.withValues(alpha: 0.9 * fade);
    for (int i = 0; i < 6; i++) {
      final a = (i * math.pi / 3) - math.pi / 6;
      final dist = maxR * (0.45 + progress * 0.65);
      final p = center + Offset(math.cos(a) * dist, math.sin(a) * dist);
      canvas.drawCircle(p, 2.3 * fade + 0.6, dotPaint);
    }
  }

  @override
  bool shouldRepaint(_HeartBurstPainter old) => old.progress != progress;
}

// ── Animated Tap-Bounce Wrapper for Buy / Cart SVG buttons ──────────────────

class AnimatedTapBounce extends StatefulWidget {
  const AnimatedTapBounce({
    super.key,
    required this.onTap,
    required this.child,
  });

  final VoidCallback? onTap;
  final Widget child;

  @override
  State<AnimatedTapBounce> createState() => _AnimatedTapBounceState();
}

class _AnimatedTapBounceState extends State<AnimatedTapBounce>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _trigger() {
    if (widget.onTap == null) return;
    _ctrl.forward(from: 0);
    widget.onTap!();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _trigger,
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, child) {
          final t = _ctrl.value;
          final s = t == 0
              ? 1.0
              : 1.0 - math.sin(t * math.pi) * 0.06;
          return Transform.scale(scale: s, child: child);
        },
        child: widget.child,
      ),
    );
  }
}

// ── Continuous Gentle Floating / Bobbing Wrapper ────────────────────────────

class GentleFloatWidget extends StatefulWidget {
  const GentleFloatWidget({
    super.key,
    required this.child,
    this.amplitude = 5.0,
    this.tilt = 0.012,
    this.duration = const Duration(milliseconds: 3200),
  });

  final Widget child;
  final double amplitude;
  final double tilt;
  final Duration duration;

  @override
  State<GentleFloatWidget> createState() => _GentleFloatWidgetState();
}

class _GentleFloatWidgetState extends State<GentleFloatWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: widget.duration)
      ..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, child) {
        final phase = _ctrl.value * 2 * math.pi;
        final dy = math.sin(phase) * widget.amplitude;
        final rot = math.cos(phase) * widget.tilt;
        return Transform.translate(
          offset: Offset(0, dy),
          child: Transform.rotate(angle: rot, child: child),
        );
      },
      child: widget.child,
    );
  }
}

// ── Floating Golden Star Arc (matching reel scene_02_008.92s.jpg) ───────────

class FloatingSparkleArc extends StatefulWidget {
  const FloatingSparkleArc({
    super.key,
    this.color = const Color(0xFFE7A93B),
  });

  final Color color;

  @override
  State<FloatingSparkleArc> createState() => _FloatingSparkleArcState();
}

class _FloatingSparkleArcState extends State<FloatingSparkleArc>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const spots = [
      (Offset(-10, 12), 10.0, 0.0),
      (Offset(4, -6), 12.0, 0.2),
      (Offset(23, -12), 13.0, 0.4),
      (Offset(42, -5), 11.0, 0.6),
      (Offset(53, 12), 9.5, 0.8),
    ];
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, _) {
          return SizedBox(
            width: 60,
            height: 28,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                for (final (offset, size, delay) in spots)
                  Positioned(
                    left: offset.dx,
                    top: offset.dy +
                        math.sin((_ctrl.value + delay) * 2 * math.pi) * 2.5,
                    child: Opacity(
                      opacity: 0.65 +
                          0.35 *
                              (0.5 +
                                  0.5 *
                                      math.sin(
                                          (_ctrl.value + delay) * 2 * math.pi)),
                      child: Transform.scale(
                        scale: 0.85 +
                            0.2 *
                                (0.5 +
                                    0.5 *
                                        math.cos((_ctrl.value + delay) *
                                            2 *
                                            math.pi)),
                        child: NormalSvgIcon(
                          svg: svgStar(widget.color),
                          size: size,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ── Ambient Floating Hero Sparkles (Store Home & Word Detail) ───────────────

class FloatingHeroSparkles extends StatefulWidget {
  const FloatingHeroSparkles({
    super.key,
    this.color = const Color(0xFFDCEFD8),
  });

  final Color color;

  @override
  State<FloatingHeroSparkles> createState() => _FloatingHeroSparklesState();
}

class _FloatingHeroSparklesState extends State<FloatingHeroSparkles>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, _) {
          final p = _ctrl.value * 2 * math.pi;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: 22,
                top: 24 + math.sin(p) * 5,
                child: Opacity(
                  opacity: 0.45 + 0.35 * (0.5 + 0.5 * math.sin(p)),
                  child: NormalSvgIcon(
                    svg: svgSparkle(widget.color),
                    size: 16,
                  ),
                ),
              ),
              Positioned(
                right: 26,
                top: 14 + math.cos(p + 1.1) * 5,
                child: Opacity(
                  opacity: 0.5 + 0.35 * (0.5 + 0.5 * math.cos(p + 1.1)),
                  child: NormalSvgIcon(
                    svg: svgSparkle(const Color(0xFFFFD166)),
                    size: 13,
                  ),
                ),
              ),
              Positioned(
                right: 18,
                bottom: 22 + math.sin(p + 2.2) * 4,
                child: Opacity(
                  opacity: 0.4 + 0.35 * (0.5 + 0.5 * math.sin(p + 2.2)),
                  child: NormalSvgIcon(
                    svg: svgSparkle(widget.color),
                    size: 18,
                  ),
                ),
              ),
              Positioned(
                left: 34,
                bottom: 18 + math.cos(p + 0.6) * 4,
                child: Opacity(
                  opacity: 0.35 + 0.35 * (0.5 + 0.5 * math.cos(p + 0.6)),
                  child: NormalSvgIcon(
                    svg: svgStar(const Color(0xFFFFD166)),
                    size: 11,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ── Circular Radial Reveal Page Route (matching reel scene_03_010.00s.jpg) ──

class NormalStoreRevealRoute<T> extends PageRouteBuilder<T> {
  NormalStoreRevealRoute({
    required WidgetBuilder builder,
    Alignment centerAlignment = const Alignment(0.0, -0.15),
  }) : super(
          transitionDuration: const Duration(milliseconds: 460),
          reverseTransitionDuration: const Duration(milliseconds: 340),
          pageBuilder: (context, animation, secondaryAnimation) =>
              builder(context),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            final curved = CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
              reverseCurve: Curves.easeInCubic,
            );
            return AnimatedBuilder(
              animation: curved,
              builder: (context, c) {
                return ClipPath(
                  clipper: _CircularRevealClipper(
                    fraction: curved.value,
                    alignment: centerAlignment,
                  ),
                  child: c,
                );
              },
              child: child,
            );
          },
        );
}

class _CircularRevealClipper extends CustomClipper<Path> {
  const _CircularRevealClipper({
    required this.fraction,
    required this.alignment,
  });

  final double fraction;
  final Alignment alignment;

  @override
  Path getClip(Size size) {
    final center = alignment.alongSize(size);
    final maxRadius = math.sqrt(
      size.width * size.width + size.height * size.height,
    );
    return Path()
      ..addOval(Rect.fromCircle(
        center: center,
        radius: maxRadius * fraction.clamp(0.0, 1.0),
      ));
  }

  @override
  bool shouldReclip(_CircularRevealClipper old) =>
      old.fraction != fraction || old.alignment != alignment;
}

// ── Animated Stroke-Drawn Checkmark + Sparkle Burst for Checkout Ticket ─────

class AnimatedCheckStroke extends StatelessWidget {
  const AnimatedCheckStroke({
    super.key,
    required this.progress,
    this.color = const Color(0xFF17402D),
    this.size = 24,
  });

  final double progress;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _CheckStrokePainter(progress: progress, color: color),
    );
  }
}

class _CheckStrokePainter extends CustomPainter {
  const _CheckStrokePainter({required this.progress, required this.color});
  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = progress.clamp(0.0, 1.0);
    if (p <= 0) return;

    final p1 = Offset(size.width * 0.18, size.height * 0.52);
    final p2 = Offset(size.width * 0.42, size.height * 0.76);
    final p3 = Offset(size.width * 0.84, size.height * 0.28);

    final path = Path()..moveTo(p1.dx, p1.dy);
    if (p <= 0.42) {
      final t = p / 0.42;
      path.lineTo(
        p1.dx + (p2.dx - p1.dx) * t,
        p1.dy + (p2.dy - p1.dy) * t,
      );
    } else {
      path.lineTo(p2.dx, p2.dy);
      final t = (p - 0.42) / 0.58;
      path.lineTo(
        p2.dx + (p3.dx - p2.dx) * t,
        p2.dy + (p3.dy - p2.dy) * t,
      );
    }

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_CheckStrokePainter old) =>
      old.progress != progress || old.color != color;
}

class CheckoutSparkleBurstPainter extends CustomPainter {
  const CheckoutSparkleBurstPainter({required this.progress});
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.clamp(0.0, 1.0);
    if (t <= 0 || t >= 1) return;
    final fade = (1.0 - t).clamp(0.0, 1.0);
    final cx = size.width / 2;
    final cy = size.height / 2;

    const colors = [
      Color(0xFFFFD166),
      Color(0xFFA84C21),
      Color(0xFF4ADE80),
      Color(0xFFFFFFFF),
      Color(0xFFF3C3A3),
    ];

    for (int i = 0; i < 12; i++) {
      final angle = (i / 12.0) * 2 * math.pi + 0.2;
      final dist = 24 + t * (48 + (i % 3) * 14);
      final pos = Offset(cx + math.cos(angle) * dist, cy + math.sin(angle) * dist);
      final paint = Paint()..color = colors[i % colors.length].withValues(alpha: fade);
      if (i.isEven) {
        canvas.drawCircle(pos, 3.8 * fade + 1.0, paint);
      } else {
        final r = 4.5 * fade + 1.2;
        final star = Path()
          ..moveTo(pos.dx, pos.dy - r)
          ..lineTo(pos.dx + r * 0.35, pos.dy - r * 0.35)
          ..lineTo(pos.dx + r, pos.dy)
          ..lineTo(pos.dx + r * 0.35, pos.dy + r * 0.35)
          ..lineTo(pos.dx, pos.dy + r)
          ..lineTo(pos.dx - r * 0.35, pos.dy + r * 0.35)
          ..lineTo(pos.dx - r, pos.dy)
          ..lineTo(pos.dx - r * 0.35, pos.dy - r * 0.35)
          ..close();
        canvas.drawPath(star, paint);
      }
    }
  }

  @override
  bool shouldRepaint(CheckoutSparkleBurstPainter old) => old.progress != progress;
}


// ── Country Flag SVGs (all countries in word_origin.dart) ────────────────────

/// Crisp 24x16 rounded-rect vector flag SVG for [country].
String svgCountryFlag(String country) {
  final c = country.trim().toLowerCase();
  String inner;
  switch (c) {
    case 'azerbaijan':
      inner = '<rect width="24" height="5.34" y="0" fill="#00B5E2"/>'
          '<rect width="24" height="5.34" y="5.33" fill="#EF3340"/>'
          '<rect width="24" height="5.34" y="10.66" fill="#509E2F"/>'
          '<circle cx="11.4" cy="8" r="2.15" fill="#FFFFFF"/>'
          '<circle cx="12.15" cy="8" r="1.75" fill="#EF3340"/>'
          '<circle cx="14.1" cy="8" r="0.85" fill="#FFFFFF"/>';
    case 'japan':
      inner = '<rect width="24" height="16" fill="#FFFFFF"/>'
          '<circle cx="12" cy="8" r="4.5" fill="#BC002D"/>';
    case 'india':
      inner = '<rect width="24" height="5.34" y="0" fill="#FF9933"/>'
          '<rect width="24" height="5.34" y="5.33" fill="#FFFFFF"/>'
          '<rect width="24" height="5.34" y="10.66" fill="#138808"/>'
          '<circle cx="12" cy="8" r="2.1" fill="none" stroke="#000080" stroke-width="0.65"/>'
          '<circle cx="12" cy="8" r="0.45" fill="#000080"/>';
    case 'united states':
      inner = '<rect width="24" height="16" fill="#FFFFFF"/>'
          '<rect width="24" height="1.3" y="0" fill="#B22234"/>'
          '<rect width="24" height="1.3" y="2.5" fill="#B22234"/>'
          '<rect width="24" height="1.3" y="5.0" fill="#B22234"/>'
          '<rect width="24" height="1.3" y="7.5" fill="#B22234"/>'
          '<rect width="24" height="1.3" y="10.0" fill="#B22234"/>'
          '<rect width="24" height="1.3" y="12.5" fill="#B22234"/>'
          '<rect width="24" height="1.3" y="14.7" fill="#B22234"/>'
          '<rect width="10.5" height="8.8" fill="#3C3B6E"/>'
          '<circle cx="2.5" cy="2.2" r="0.65" fill="#FFFFFF"/>'
          '<circle cx="5.2" cy="2.2" r="0.65" fill="#FFFFFF"/>'
          '<circle cx="7.9" cy="2.2" r="0.65" fill="#FFFFFF"/>'
          '<circle cx="3.8" cy="4.4" r="0.65" fill="#FFFFFF"/>'
          '<circle cx="6.6" cy="4.4" r="0.65" fill="#FFFFFF"/>'
          '<circle cx="2.5" cy="6.6" r="0.65" fill="#FFFFFF"/>'
          '<circle cx="5.2" cy="6.6" r="0.65" fill="#FFFFFF"/>'
          '<circle cx="7.9" cy="6.6" r="0.65" fill="#FFFFFF"/>';
    case 'italy':
      inner = '<rect width="8" height="16" x="0" fill="#009246"/>'
          '<rect width="8" height="16" x="8" fill="#FFFFFF"/>'
          '<rect width="8" height="16" x="16" fill="#CE2B37"/>';
    case 'united arab emirates':
      inner = '<rect width="24" height="5.34" y="0" fill="#00732F"/>'
          '<rect width="24" height="5.34" y="5.33" fill="#FFFFFF"/>'
          '<rect width="24" height="5.34" y="10.66" fill="#000000"/>'
          '<rect width="6.2" height="16" x="0" fill="#FF0000"/>';
    case 'greece':
      inner = '<rect width="24" height="16" fill="#0D5EAF"/>'
          '<rect width="24" height="1.8" y="1.8" fill="#FFFFFF"/>'
          '<rect width="24" height="1.8" y="5.3" fill="#FFFFFF"/>'
          '<rect width="24" height="1.8" y="8.9" fill="#FFFFFF"/>'
          '<rect width="24" height="1.8" y="12.4" fill="#FFFFFF"/>'
          '<rect width="9" height="9" fill="#0D5EAF"/>'
          '<rect width="9" height="1.8" y="3.6" fill="#FFFFFF"/>'
          '<rect width="1.8" height="9" x="3.6" fill="#FFFFFF"/>';
    case 'france':
      inner = '<rect width="8" height="16" x="0" fill="#002395"/>'
          '<rect width="8" height="16" x="8" fill="#FFFFFF"/>'
          '<rect width="8" height="16" x="16" fill="#ED2939"/>';
    case 'united kingdom':
      inner = '<rect width="24" height="16" fill="#012169"/>'
          '<path d="M0 0L24 16M24 0L0 16" stroke="#FFFFFF" stroke-width="3.2"/>'
          '<path d="M0 0L24 16M24 0L0 16" stroke="#C8102E" stroke-width="1.5"/>'
          '<path d="M12 0V16M0 8H24" stroke="#FFFFFF" stroke-width="4.5"/>'
          '<path d="M12 0V16M0 8H24" stroke="#C8102E" stroke-width="2.5"/>';
    case 'germany':
      inner = '<rect width="24" height="5.34" y="0" fill="#000000"/>'
          '<rect width="24" height="5.34" y="5.33" fill="#DD0000"/>'
          '<rect width="24" height="5.34" y="10.66" fill="#FFCE00"/>';
    case 'norway':
      inner = '<rect width="24" height="16" fill="#BA0C2F"/>'
          '<path d="M8.5 0V16M0 8H24" stroke="#FFFFFF" stroke-width="4"/>'
          '<path d="M8.5 0V16M0 8H24" stroke="#00205B" stroke-width="2"/>';
    case 'netherlands':
      inner = '<rect width="24" height="5.34" y="0" fill="#AE1C28"/>'
          '<rect width="24" height="5.34" y="5.33" fill="#FFFFFF"/>'
          '<rect width="24" height="5.34" y="10.66" fill="#21468B"/>';
    case 'spain':
      inner = '<rect width="24" height="4" y="0" fill="#AA151B"/>'
          '<rect width="24" height="8" y="4" fill="#F1BF00"/>'
          '<rect width="24" height="4" y="12" fill="#AA151B"/>'
          '<rect width="2.8" height="3.6" x="5.6" y="6.2" rx="0.6" fill="#AA151B"/>';
    case 'saudi arabia':
      inner = '<rect width="24" height="16" fill="#006C35"/>'
          '<rect x="5" y="5.6" width="14" height="2.2" rx="1.1" fill="#FFFFFF"/>'
          '<rect x="6.5" y="10" width="11" height="1.2" rx="0.6" fill="#FFFFFF"/>';
    case 'scotland':
      inner = '<rect width="24" height="16" fill="#005EB8"/>'
          '<path d="M0 0L24 16M24 0L0 16" stroke="#FFFFFF" stroke-width="3"/>';
    case 'canada':
      inner = '<rect width="6" height="16" x="0" fill="#D80621"/>'
          '<rect width="12" height="16" x="6" fill="#FFFFFF"/>'
          '<rect width="6" height="16" x="18" fill="#D80621"/>'
          '<path d="M12 3.8L13.1 6.7L15.4 6.2L14.2 8.4L15.6 9.3L12.6 9.8L12.5 12.2H11.5L11.4 9.8L8.4 9.3L9.8 8.4L8.6 6.2L10.9 6.7Z" fill="#D80621"/>';
    case 'russia':
      inner = '<rect width="24" height="5.34" y="0" fill="#FFFFFF"/>'
          '<rect width="24" height="5.34" y="5.33" fill="#0039A6"/>'
          '<rect width="24" height="5.34" y="10.66" fill="#D52B1E"/>';
    default:
      inner = '<rect width="24" height="16" fill="#17402D"/>'
          '<circle cx="12" cy="8" r="5" fill="none" stroke="#F4DFC8" stroke-width="1.2"/>'
          '<ellipse cx="12" cy="8" rx="2.4" ry="5" fill="none" stroke="#F4DFC8" stroke-width="1"/>'
          '<line x1="7" y1="8" x2="17" y2="8" stroke="#F4DFC8" stroke-width="1"/>';
  }
  return '<svg viewBox="0 0 24 16" xmlns="http://www.w3.org/2000/svg">'
      '<defs><clipPath id="fc"><rect width="24" height="16" rx="2.6"/></clipPath></defs>'
      '<g clip-path="url(#fc)">$inner</g>'
      '<rect x="0.35" y="0.35" width="23.3" height="15.3" rx="2.4" fill="none" stroke="rgba(0,0,0,0.16)" stroke-width="0.7"/>'
      '</svg>';
}

class CountryFlagSvg extends StatelessWidget {
  const CountryFlagSvg({
    super.key,
    required this.country,
    this.width = 22,
    this.height = 15,
  });

  final String country;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: SvgPicture.string(
        svgCountryFlag(country),
        width: width,
        height: height,
        fit: BoxFit.contain,
      ),
    );
  }
}

// ── Country Map Silhouette SVGs (recognizable vector outlines) ───────────────

/// Crisp 120x120 vector country map silhouette SVG for [country], complete
/// with a subtle capital pin beacon.
String svgCountryMap(
  String country, {
  required Color fill,
  required Color stroke,
  Color pinColor = const Color(0xFFFFFFFF),
}) {
  final f = _hex(fill);
  final s = _hex(stroke);
  final p = _hex(pinColor);
  final c = country.trim().toLowerCase();

  String paths;
  double px = 60, py = 60;
  switch (c) {
    case 'azerbaijan':
      // Azerbaijan silhouette along the Caspian coast with Absheron peninsula (Baku)
      paths = '<path d="M18 44L34 26L52 24L72 34L86 46L102 52L96 60L84 62L88 78L76 92L64 88L58 76L44 74L32 66L20 56Z" fill="$f" stroke="$s" stroke-width="2" stroke-linejoin="round"/>'
          '<path d="M22 76L36 74L42 84L30 88Z" fill="$f" stroke="$s" stroke-width="1.6" stroke-linejoin="round"/>';
      px = 93;
      py = 55;
    case 'japan':
      // Hokkaido, Honshu, Shikoku, Kyushu
      paths = '<path d="M77 14L88 18L95 25L91 34L81 36L74 31L75 21Z" fill="$f" stroke="$s" stroke-width="2" stroke-linejoin="round"/>'
          '<path d="M75 39L81 44L83 56L79 67L72 74L60 79L47 82L38 80L40 73L52 69L64 62L69 51L70 42Z" fill="$f" stroke="$s" stroke-width="2" stroke-linejoin="round"/>'
          '<path d="M47 84L57 83L60 89L51 92L45 89Z" fill="$f" stroke="$s" stroke-width="2" stroke-linejoin="round"/>'
          '<path d="M31 85L40 84L42 94L37 104L29 101L27 92Z" fill="$f" stroke="$s" stroke-width="2" stroke-linejoin="round"/>';
      px = 75;
      py = 66;
    case 'india':
      // Iconic Indian peninsula from Kashmir to Kanyakumari + Gujarat + Northeast
      paths = '<path d="M46 12L57 16L62 24L60 32L70 39L83 41L94 37L102 42L97 51L87 52L82 47L76 53L72 64L64 77L57 94L52 108L46 98L41 82L36 67L24 62L20 53L28 49L26 42L35 35L42 25Z" fill="$f" stroke="$s" stroke-width="2" stroke-linejoin="round"/>'
          '<ellipse cx="60" cy="108" rx="3" ry="4.5" fill="$f" opacity="0.45"/>';
      px = 52;
      py = 38;
    case 'italy':
      // Iconic boot + Sicily + Sardinia
      paths = '<path d="M30 16L54 14L62 24L54 31L66 47L79 65L92 75L87 82L78 76L76 88L68 92L66 80L56 64L42 46L32 34L26 24Z" fill="$f" stroke="$s" stroke-width="2" stroke-linejoin="round"/>'
          '<path d="M51 96L68 94L64 106L52 102Z" fill="$f" stroke="$s" stroke-width="1.8" stroke-linejoin="round"/>'
          '<path d="M27 62L36 61L37 80L28 82Z" fill="$f" stroke="$s" stroke-width="1.8" stroke-linejoin="round"/>';
      px = 56;
      py = 56;
    case 'united states':
      paths = '<path d="M14 34L44 31L74 33L94 28L106 36L101 50L95 62L91 74L95 86L88 87L82 74L68 74L62 85L52 84L44 74L26 71L16 58L12 46Z" fill="$f" stroke="$s" stroke-width="2" stroke-linejoin="round"/>';
      px = 92;
      py = 52;
    case 'united kingdom':
      paths = '<path d="M56 14L68 18L72 32L68 46L78 62L82 78L76 92L54 96L42 94L48 84L54 74L48 58L52 44L46 30Z" fill="$f" stroke="$s" stroke-width="2" stroke-linejoin="round"/>'
          '<path d="M32 48L44 46L44 62L32 64Z" fill="$f" stroke="$s" stroke-width="1.8" stroke-linejoin="round"/>';
      px = 70;
      py = 82;
    case 'scotland':
      paths = '<path d="M44 16L74 18L84 36L78 56L84 74L72 94L52 96L40 84L46 66L36 52L40 34Z" fill="$f" stroke="$s" stroke-width="2" stroke-linejoin="round"/>';
      px = 68;
      py = 76;
    case 'france':
      paths = '<path d="M46 18L68 22L88 38L84 62L90 80L72 94L48 94L32 82L34 62L22 46L34 32Z" fill="$f" stroke="$s" stroke-width="2" stroke-linejoin="round"/>';
      px = 56;
      py = 42;
    case 'germany':
      paths = '<path d="M44 14L72 16L82 32L86 58L78 86L64 98L42 94L34 74L32 46L38 26Z" fill="$f" stroke="$s" stroke-width="2" stroke-linejoin="round"/>';
      px = 72;
      py = 38;
    case 'greece':
      paths = '<path d="M26 24L68 22L80 34L66 48L72 64L56 80L46 92L38 78L42 64L30 50Z" fill="$f" stroke="$s" stroke-width="2" stroke-linejoin="round"/>'
          '<path d="M52 98L84 96L82 104L54 105Z" fill="$f" stroke="$s" stroke-width="1.8" stroke-linejoin="round"/>';
      px = 60;
      py = 66;
    case 'spain':
      paths = '<path d="M20 26L56 22L94 30L98 48L82 74L64 92L38 92L24 76L22 48Z" fill="$f" stroke="$s" stroke-width="2" stroke-linejoin="round"/>';
      px = 54;
      py = 54;
    case 'norway':
      paths = '<path d="M74 12L94 16L86 30L70 42L60 58L58 80L46 98L30 96L26 80L38 64L48 44L60 26Z" fill="$f" stroke="$s" stroke-width="2" stroke-linejoin="round"/>';
      px = 46;
      py = 84;
    case 'netherlands':
      paths = '<path d="M46 18L76 20L84 44L78 76L64 98L48 92L36 74L32 48Z" fill="$f" stroke="$s" stroke-width="2" stroke-linejoin="round"/>';
      px = 50;
      py = 50;
    case 'united arab emirates':
      paths = '<path d="M20 74L48 66L76 48L94 26L102 36L96 60L76 82L44 86L24 84Z" fill="$f" stroke="$s" stroke-width="2" stroke-linejoin="round"/>';
      px = 64;
      py = 62;
    case 'saudi arabia':
      paths = '<path d="M24 26L54 22L82 44L98 66L92 84L62 94L42 84L26 56Z" fill="$f" stroke="$s" stroke-width="2" stroke-linejoin="round"/>';
      px = 62;
      py = 54;
    case 'canada':
      paths = '<path d="M14 42L36 22L64 18L92 28L106 54L92 78L64 88L32 82L16 66Z" fill="$f" stroke="$s" stroke-width="2" stroke-linejoin="round"/>';
      px = 78;
      py = 72;
    case 'russia':
      paths = '<path d="M14 54L32 34L66 28L104 38L108 58L90 76L56 80L24 74Z" fill="$f" stroke="$s" stroke-width="2" stroke-linejoin="round"/>';
      px = 30;
      py = 56;
    default:
      paths = '<circle cx="60" cy="60" r="38" fill="$f" opacity="0.22" stroke="$s" stroke-width="2"/>'
          '<ellipse cx="60" cy="60" rx="18" ry="38" fill="none" stroke="$s" stroke-width="1.8"/>'
          '<line x1="22" y1="60" x2="98" y2="60" stroke="$s" stroke-width="1.8"/>';
  }

  return '<svg viewBox="0 0 120 120" xmlns="http://www.w3.org/2000/svg">'
      '$paths'
      '<circle cx="$px" cy="$py" r="7" fill="$f" opacity="0.32"/>'
      '<circle cx="$px" cy="$py" r="3.4" fill="$p" stroke="$s" stroke-width="1.6"/>'
      '</svg>';
}

class CountryMapSvg extends StatelessWidget {
  const CountryMapSvg({
    super.key,
    required this.country,
    required this.fill,
    required this.stroke,
    this.size = 64,
  });

  final String country;
  final Color fill;
  final Color stroke;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: SvgPicture.string(
        svgCountryMap(country, fill: fill, stroke: stroke),
        width: size,
        height: size,
        fit: BoxFit.contain,
      ),
    );
  }
}

// ── Country Flag Colors & Vertical Edge Stripe ──────────────────────────────

/// Representative flag color bands for every country in [word_origin.dart]
/// (plus China and South Korea) used on the right-side vertical accent stripe.
List<Color> countryFlagColors(String country) {
  switch (country.trim().toLowerCase()) {
    case 'azerbaijan':
      return const [Color(0xFF00B5E2), Color(0xFFEF3340), Color(0xFF509E2F)];
    case 'japan':
      return const [Color(0xFFFFFFFF), Color(0xFFBC002D), Color(0xFFFFFFFF)];
    case 'india':
      return const [Color(0xFFFF9933), Color(0xFFFFFFFF), Color(0xFF138808)];
    case 'united states':
      return const [Color(0xFF3C3B6E), Color(0xFFFFFFFF), Color(0xFFB22234)];
    case 'italy':
      return const [Color(0xFF009246), Color(0xFFFFFFFF), Color(0xFFCE2B37)];
    case 'united arab emirates':
      return const [
        Color(0xFFFF0000),
        Color(0xFF00732F),
        Color(0xFFFFFFFF),
        Color(0xFF26262B),
      ];
    case 'greece':
      return const [Color(0xFF0D5EAF), Color(0xFFFFFFFF), Color(0xFF0D5EAF)];
    case 'france':
      return const [Color(0xFF0055A4), Color(0xFFFFFFFF), Color(0xFFEF4135)];
    case 'united kingdom':
      return const [Color(0xFF012169), Color(0xFFFFFFFF), Color(0xFFC8102E)];
    case 'germany':
      return const [Color(0xFF232328), Color(0xFFDD0000), Color(0xFFFFCE00)];
    case 'norway':
      return const [Color(0xFFBA0C2F), Color(0xFFFFFFFF), Color(0xFF00205B)];
    case 'netherlands':
      return const [Color(0xFFAE1C28), Color(0xFFFFFFFF), Color(0xFF21468B)];
    case 'spain':
      return const [Color(0xFFAA151B), Color(0xFFF1BF00), Color(0xFFAA151B)];
    case 'saudi arabia':
      return const [Color(0xFF006C35), Color(0xFFFFFFFF), Color(0xFF006C35)];
    case 'scotland':
      return const [Color(0xFF005EB8), Color(0xFFFFFFFF), Color(0xFF005EB8)];
    case 'canada':
      return const [Color(0xFFD80621), Color(0xFFFFFFFF), Color(0xFFD80621)];
    case 'russia':
      return const [Color(0xFFFFFFFF), Color(0xFF0039A6), Color(0xFFD52B1E)];
    case 'china':
      return const [Color(0xFFDE2910), Color(0xFFFFDE00), Color(0xFFDE2910)];
    case 'south korea':
      return const [Color(0xFFFFFFFF), Color(0xFFCD2E3A), Color(0xFF0047A0)];
    case 'eurasia':
    default:
      return const [Color(0xFFD4AF37), Color(0xFFFFFFFF), Color(0xFF17402D)];
  }
}

/// Full-height vertical country-flag color stripe pinned flush along the LEFT
/// edge of black Store screens, heroes, and cards.
class CountryFlagVerticalStripe extends StatelessWidget {
  const CountryFlagVerticalStripe({
    super.key,
    required this.country,
    this.width = 12.0,
    this.borderRadius = BorderRadius.zero,
    this.height,
  });

  final String country;
  final double width;
  final BorderRadiusGeometry borderRadius;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final bands = countryFlagColors(country);
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: const [
          BoxShadow(
            color: Color(0x55000000),
            blurRadius: 10,
            offset: Offset(2, 0),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final color in bands)
                  Expanded(child: ColoredBox(color: color)),
              ],
            ),
            // Subtle right-edge specular seam so the flag ribbon feels inlaid
            Positioned(
              right: 0,
              top: 0,
              bottom: 0,
              width: 1.0,
              child: const ColoredBox(color: Color(0x38FFFFFF)),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Animated Category SVG Emblem (pinned on the RIGHT side of headers/cards) ─

enum WordCategoryKind {
  dawn,
  sacred,
  calm,
  nature,
  cosmos,
  strength,
  mind,
}

class WordCategoryInfo {
  const WordCategoryInfo({
    required this.kind,
    required this.label,
    required this.shortLabel,
    required this.accent,
  });

  final WordCategoryKind kind;
  final String label;
  final String shortLabel;
  final Color accent;
}

WordCategoryInfo wordCategoryFor(String word, [String root = '']) {
  final w = word.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9\s]'), '');
  final r = root.trim().toLowerCase();

  const dawnWords = {
    'ohayo', 'konnichiwa', 'namaskar', 'alba', 'dawn', 'sun', 'arigatou',
    'kudasai', 'light', 'bloom',
  };
  const sacredWords = {
    'ram ram', 'ramram', 'god', 'prayer', 'blessing', 'mantra', 'holy',
    'divine', 'sacred', 'shaman', 'soul', 'spirit', 'grace', 'karma', 'faith',
    'aarogya', 'prana', 'shakti', 'ananda', 'soma', 'heaven',
  };
  const calmWords = {
    'calm', 'peace', 'serenity', 'silence', 'still', 'breath', 'breathe',
    'harmony', 'gentle', 'solace', 'refuge', 'pure', 'clean', 'forgive',
    'release', 'kapha', 'pristine', 'ivory', 'pearl',
  };
  const natureWords = {
    'earth', 'water', 'ocean', 'sea', 'river', 'rain', 'forest', 'mountain',
    'sky', 'wind', 'stone', 'snow', 'ice', 'frost', 'glacier', 'desert',
    'savanna', 'jungle', 'reef', 'cliff', 'storm', 'thunder', 'lava', 'ash',
    'tide', 'dust', 'smoke', 'raven', 'tree',
  };
  const cosmosWords = {
    'cosmos', 'star', 'moon', 'chandra', 'eclipse', 'nebula', 'orbit',
    'infinity', 'eternal', 'time', 'epoch', 'space', 'night', 'midnight',
    'dusk', 'shadow', 'abyss', 'dark', 'crystal', 'obsidian', 'onyx', 'noir',
    'rift', 'nexus',
  };
  const strengthWords = {
    'america', 'washington', 'abu dhabi', 'abudhabi', 'king', 'queen',
    'crown', 'sovereign', 'shield', 'blade', 'archer', 'warrior', 'honor',
    'glory', 'legacy', 'apex', 'prime', 'energy', 'power', 'cardinal', 'clan',
    'elder', 'tejas', 'ojas',
  };

  if (dawnWords.contains(w)) {
    return const WordCategoryInfo(
      kind: WordCategoryKind.dawn,
      label: 'Greeting & Dawn',
      shortLabel: 'DAWN',
      accent: Color(0xFFFFB74D),
    );
  }
  if (sacredWords.contains(w) || r.contains('sanskrit') || r.contains('sacred')) {
    return const WordCategoryInfo(
      kind: WordCategoryKind.sacred,
      label: 'Sacred & Ritual',
      shortLabel: 'SACRED',
      accent: Color(0xFFF3D58D),
    );
  }
  if (calmWords.contains(w) || r.contains('peace') || r.contains('calm')) {
    return const WordCategoryInfo(
      kind: WordCategoryKind.calm,
      label: 'Calm & Breath',
      shortLabel: 'CALM',
      accent: Color(0xFF64DFDF),
    );
  }
  if (natureWords.contains(w) || r.contains('nature') || r.contains('earth')) {
    return const WordCategoryInfo(
      kind: WordCategoryKind.nature,
      label: 'Nature & Earth',
      shortLabel: 'NATURE',
      accent: Color(0xFF7AE582),
    );
  }
  if (cosmosWords.contains(w) || r.contains('cosmos')) {
    return const WordCategoryInfo(
      kind: WordCategoryKind.cosmos,
      label: 'Cosmos & Time',
      shortLabel: 'COSMOS',
      accent: Color(0xFF80BFFF),
    );
  }
  if (strengthWords.contains(w) || r.contains('warrior') || r.contains('elite')) {
    return const WordCategoryInfo(
      kind: WordCategoryKind.strength,
      label: 'Heritage & Power',
      shortLabel: 'POWER',
      accent: Color(0xFFFF7B54),
    );
  }
  return const WordCategoryInfo(
    kind: WordCategoryKind.mind,
    label: 'Mind & Heart',
    shortLabel: 'MIND',
    accent: Color(0xFFFF8FA3),
  );
}

String svgCategoryEmblem(WordCategoryKind kind, Color accent) {
  final h = _hex(accent);
  switch (kind) {
    case WordCategoryKind.dawn:
      return '''
<svg viewBox="0 0 32 32" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M5 22H27" stroke="$h" stroke-width="1.8" stroke-linecap="round"/>
  <path d="M9 22A7 7 0 0 1 23 22" fill="$h" fill-opacity="0.24" stroke="$h" stroke-width="1.8"/>
  <path d="M16 5V9M8.5 9.5L11.2 12.2M23.5 9.5L20.8 12.2M5 17H8M24 17H27" stroke="$h" stroke-width="1.7" stroke-linecap="round"/>
  <circle cx="16" cy="19" r="2.2" fill="#FFFFFF"/>
</svg>''';
    case WordCategoryKind.sacred:
      return '''
<svg viewBox="0 0 32 32" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M16 4L19.6 12.4L28 16L19.6 19.6L16 28L12.4 19.6L4 16L12.4 12.4L16 4Z" fill="$h" fill-opacity="0.2" stroke="$h" stroke-width="1.6" stroke-linejoin="round"/>
  <circle cx="16" cy="16" r="4.5" stroke="$h" stroke-width="1.5"/>
  <circle cx="16" cy="16" r="1.8" fill="#FFFFFF"/>
</svg>''';
    case WordCategoryKind.calm:
      return '''
<svg viewBox="0 0 32 32" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M5 13C8 10 11 10 14 13C17 16 20 16 23 13C24.5 11.5 25.8 11 27 11.2" stroke="$h" stroke-width="1.8" stroke-linecap="round"/>
  <path d="M5 19C8 16 11 16 14 19C17 22 20 22 23 19C24.5 17.5 25.8 17 27 17.2" stroke="$h" stroke-width="1.8" stroke-linecap="round" stroke-opacity="0.78"/>
  <path d="M9 24.5C12 22.5 15 22.5 18 24.5C20 25.8 22 25.8 24 24.5" stroke="$h" stroke-width="1.5" stroke-linecap="round" stroke-opacity="0.5"/>
  <circle cx="22.5" cy="8.5" r="2.1" fill="#FFFFFF"/>
</svg>''';
    case WordCategoryKind.nature:
      return '''
<svg viewBox="0 0 32 32" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M4 23L12.5 10L19 19L23 13.5L28 23H4Z" fill="$h" fill-opacity="0.2" stroke="$h" stroke-width="1.7" stroke-linejoin="round"/>
  <path d="M12.5 10L15 14L12.5 15.2L10 14L12.5 10Z" fill="#FFFFFF"/>
  <path d="M5 26.5H27" stroke="$h" stroke-width="1.4" stroke-linecap="round" stroke-opacity="0.6"/>
</svg>''';
    case WordCategoryKind.cosmos:
      return '''
<svg viewBox="0 0 32 32" fill="none" xmlns="http://www.w3.org/2000/svg">
  <circle cx="16" cy="16" r="5.5" fill="$h" fill-opacity="0.22" stroke="$h" stroke-width="1.7"/>
  <ellipse cx="16" cy="16" rx="12" ry="4.4" transform="rotate(-24 16 16)" stroke="$h" stroke-width="1.5"/>
  <circle cx="24.5" cy="8.5" r="1.6" fill="#FFFFFF"/>
  <circle cx="8" cy="23" r="1.2" fill="$h"/>
</svg>''';
    case WordCategoryKind.strength:
      return '''
<svg viewBox="0 0 32 32" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M16 4L25.5 8.5V16.2C25.5 21.8 21.4 26.2 16 28C10.6 26.2 6.5 21.8 6.5 16.2V8.5L16 4Z" fill="$h" fill-opacity="0.2" stroke="$h" stroke-width="1.7" stroke-linejoin="round"/>
  <path d="M16 9.5L20 15.5L16 21.5L12 15.5L16 9.5Z" stroke="#FFFFFF" stroke-width="1.4" stroke-linejoin="round"/>
</svg>''';
    case WordCategoryKind.mind:
      return '''
<svg viewBox="0 0 32 32" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M4 16C7.5 10.5 11.8 8 16 8C20.2 8 24.5 10.5 28 16C24.5 21.5 20.2 24 16 24C11.8 24 7.5 21.5 4 16Z" fill="$h" fill-opacity="0.18" stroke="$h" stroke-width="1.7" stroke-linejoin="round"/>
  <circle cx="16" cy="16" r="4.2" stroke="$h" stroke-width="1.6"/>
  <circle cx="16" cy="16" r="1.8" fill="#FFFFFF"/>
</svg>''';
  }
}

/// Animated Category SVG medallion with rotating orbital ring and gentle
/// breathing pulse, placed on the RIGHT side of headers, heroes, and cards.
class AnimatedCategorySvg extends StatefulWidget {
  const AnimatedCategorySvg({
    super.key,
    required this.word,
    this.root = '',
    this.size = 54,
    this.compact = false,
    this.showLabel = false,
  });

  final String word;
  final String root;
  final double size;
  final bool compact;
  final bool showLabel;

  @override
  State<AnimatedCategorySvg> createState() => _AnimatedCategorySvgState();
}

class _AnimatedCategorySvgState extends State<AnimatedCategorySvg>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 5200),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final info = wordCategoryFor(widget.word, widget.root);
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    final svg = svgCategoryEmblem(info.kind, info.accent);

    Widget buildOrb(double t) {
      final pulse = disableAnim ? 0.5 : (0.5 + 0.5 * math.sin(t * math.pi * 2));
      final angle = disableAnim ? 0.0 : t * math.pi * 2;
      final iconScale = 0.94 + pulse * 0.1;

      if (widget.compact) {
        return Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            color: info.accent.withValues(alpha: 0.12 + pulse * 0.06),
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              color: info.accent.withValues(alpha: 0.36 + pulse * 0.18),
              width: 0.9,
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Transform.rotate(
                angle: angle,
                child: CustomPaint(
                  size: Size.square(widget.size - 4),
                  painter: _OrbitalRingPainter(
                    color: info.accent.withValues(alpha: 0.45),
                    strokeWidth: 1.0,
                  ),
                ),
              ),
              Transform.scale(
                scale: iconScale,
                child: SvgPicture.string(
                  svg,
                  width: widget.size * 0.62,
                  height: widget.size * 0.62,
                ),
              ),
            ],
          ),
        );
      }

      return Container(
        padding: EdgeInsets.fromLTRB(
          8,
          8,
          8,
          widget.showLabel ? 6 : 8,
        ),
        decoration: BoxDecoration(
          color: const Color(0xFF15161B),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: info.accent.withValues(alpha: 0.34 + pulse * 0.16),
            width: 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: info.accent.withValues(alpha: 0.14 + pulse * 0.1),
              blurRadius: 16,
              spreadRadius: 0.5,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: widget.size,
              height: widget.size,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Soft radial glow behind vector
                  Container(
                    width: widget.size * 0.82,
                    height: widget.size * 0.82,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          info.accent.withValues(alpha: 0.22 + pulse * 0.12),
                          info.accent.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                  // Rotating precision orbital arc
                  Transform.rotate(
                    angle: angle,
                    child: CustomPaint(
                      size: Size.square(widget.size),
                      painter: _OrbitalRingPainter(
                        color: info.accent.withValues(alpha: 0.62),
                        strokeWidth: 1.25,
                      ),
                    ),
                  ),
                  // Gently pulsing bespoke category SVG
                  Transform.scale(
                    scale: iconScale,
                    child: SvgPicture.string(
                      svg,
                      width: widget.size * 0.56,
                      height: widget.size * 0.56,
                    ),
                  ),
                ],
              ),
            ),
            if (widget.showLabel) ...[
              const SizedBox(height: 4),
              Text(
                info.shortLabel,
                maxLines: 1,
                style: TextStyle(
                  color: info.accent,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.1,
                ),
              ),
            ],
          ],
        ),
      );
    }

    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) => buildOrb(_ctrl.value),
    );
  }
}

class _OrbitalRingPainter extends CustomPainter {
  const _OrbitalRingPainter({
    required this.color,
    required this.strokeWidth,
  });

  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final r = (math.min(size.width, size.height) - strokeWidth) / 2;
    final c = Offset(size.width / 2, size.height / 2);
    final rect = Rect.fromCircle(center: c, radius: r);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, -math.pi * 0.35, math.pi * 0.75, false, paint);
    canvas.drawArc(
      rect,
      math.pi * 0.75,
      math.pi * 0.45,
      false,
      paint..color = color.withValues(alpha: color.a * 0.5),
    );

    final dotPaint = Paint()..color = const Color(0xE6FFFFFF);
    final dotAngle = -math.pi * 0.35;
    canvas.drawCircle(
      Offset(c.dx + r * math.cos(dotAngle), c.dy + r * math.sin(dotAngle)),
      strokeWidth * 1.1,
      dotPaint,
    );
  }

  @override
  bool shouldRepaint(_OrbitalRingPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.strokeWidth != strokeWidth;
}
