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
