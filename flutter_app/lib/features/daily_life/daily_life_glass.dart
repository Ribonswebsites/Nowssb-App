/// Liquid glass pieces for Daily Life: blur, translucent fill, white rim.
library;

import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import 'daily_life_assets.dart';
import 'daily_life_theme.dart';

class DailyLifeImage extends StatelessWidget {
  const DailyLifeImage({
    super.key,
    required this.asset,
    required this.fallback,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
  });

  final String asset;
  final Color fallback;
  final BoxFit fit;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      asset,
      fit: fit,
      alignment: alignment,
      gaplessPlayback: true,
      filterQuality: FilterQuality.medium,
      errorBuilder: (_, __, ___) => ColoredBox(color: fallback),
    );
  }
}

class DailyLifeGlass extends StatelessWidget {
  const DailyLifeGlass({
    super.key,
    required this.child,
    this.radius = 28,
    this.padding = EdgeInsets.zero,
    this.blur = 18,
    this.fill = const Color(0x33FFFFFF),
    this.border = const Color(0x66FFFFFF),
    this.onTap,
  });

  final Widget child;
  final double radius;
  final EdgeInsets padding;
  final double blur;
  final Color fill;
  final Color border;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final pane = ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            color: fill,
            border: Border.all(color: border, width: 1),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withValues(alpha: 0.28),
                Colors.white.withValues(alpha: 0.06),
              ],
            ),
          ),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
    if (onTap == null) return pane;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: pane,
    );
  }
}

class DailyLifeSolidPill extends StatelessWidget {
  const DailyLifeSolidPill({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.dark = false,
  });

  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final bg = dark ? DailyLifeColors.ink : DailyLifeColors.white;
    final fg = dark ? DailyLifeColors.white : DailyLifeColors.ink;
    return GestureDetector(
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(26),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, color: fg, size: 22),
                const SizedBox(width: 6),
              ],
              Text(label,
                  style: dailyLifeText(
                      size: 16, weight: FontWeight.w600, color: fg)),
            ],
          ),
        ),
      ),
    );
  }
}

class DailyLifeRoundGlass extends StatelessWidget {
  const DailyLifeRoundGlass({
    super.key,
    required this.child,
    required this.onTap,
    this.size = 46,
    this.selected = false,
    this.tooltip,
  });

  final Widget child;
  final VoidCallback onTap;
  final double size;
  final bool selected;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final button = DailyLifeGlass(
      radius: size / 2,
      blur: 16,
      fill: selected ? const Color(0xF2FFFFFF) : const Color(0x33FFFFFF),
      border: selected ? const Color(0x00FFFFFF) : const Color(0x73FFFFFF),
      onTap: onTap,
      child: SizedBox(
        width: size,
        height: size,
        child: Center(child: child),
      ),
    );
    if (tooltip == null) return button;
    return Tooltip(message: tooltip!, child: button);
  }
}

class DailyLifeSilkBackdrop extends StatelessWidget {
  const DailyLifeSilkBackdrop({super.key, required this.animation});

  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final t = animation.value;
        final scale = 1.04 + (t * 0.05);
        final dx = (t - 0.5) * 18;
        final dy = (0.5 - t) * 12;
        return Transform.translate(
          offset: Offset(dx, dy),
          child: Transform.scale(scale: scale, child: child),
        );
      },
      child: const DailyLifeImage(
        asset: DailyLifeAssets.silk,
        fallback: Color(DailyLifeAssets.silkFallback),
      ),
    );
  }
}

class DailyLifeShine extends StatelessWidget {
  const DailyLifeShine({super.key, required this.animation});

  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, _) {
          final x = -1.2 + animation.value * 2.4;
          return DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment(x - 0.4, -1),
                end: Alignment(x + 0.4, 1),
                colors: [
                  Colors.white.withValues(alpha: 0),
                  Colors.white.withValues(alpha: 0.16),
                  Colors.white.withValues(alpha: 0),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class DailyLifeLotus extends StatelessWidget {
  const DailyLifeLotus({super.key, this.color = DailyLifeColors.white, this.size = 28});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _LotusPainter(color),
    );
  }
}

class _LotusPainter extends CustomPainter {
  const _LotusPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final c = Offset(size.width / 2, size.height / 2 + 1);
    for (final angle in [-0.9, -0.45, 0.0, 0.45, 0.9]) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(angle);
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(0, -6), width: 8, height: 16),
        paint,
      );
      canvas.restore();
    }
    canvas.drawCircle(c, 3.2, paint);
  }

  @override
  bool shouldRepaint(covariant _LotusPainter oldDelegate) =>
      oldDelegate.color != color;
}
