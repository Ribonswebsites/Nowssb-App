/// Dark liquid-glass look for the Sound library.
library;

import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

abstract final class SoundLook {
  static const bg = Color(0xFF120C09);
  static const brown = Color(0xFF1C120E);
  static const card = Color(0xFF241812);
  static const orange = Color(0xFFE4572E);
  static const glow = Color(0xFFFD8D40);
  static const white = Color(0xFFFFFFFF);
  static const mute = Color(0xFFB7A89C);
}

abstract final class SoundLibraryAssets {
  static const silhouette = 'assets/sound_library/silhouette.jpg';
  static const mic = 'assets/sound_library/mic.jpg';
  static const rain = 'assets/sound_library/rain.jpg';
  static const vinyl = 'assets/sound_library/vinyl.jpg';

  static const all = <String>[silhouette, mic, rain, vinyl];
}

TextStyle soundText({
  double size = 15,
  FontWeight weight = FontWeight.w400,
  Color color = SoundLook.white,
  double height = 1.15,
}) {
  return TextStyle(
    fontFamily: 'Inter',
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
  );
}

class SoundGlass extends StatelessWidget {
  const SoundGlass({
    super.key,
    required this.child,
    this.radius = 22,
    this.padding = EdgeInsets.zero,
    this.onTap,
    this.blur = 24,
    this.fill = const Color(0x14FFFFFF),
    this.border = const Color(0x2EFFFFFF),
  });

  final Widget child;
  final double radius;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final double blur;
  final Color fill;
  final Color border;

  @override
  Widget build(BuildContext context) {
    final pane = ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: border, width: 1),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color.alphaBlend(const Color(0x33FFFFFF), fill),
                fill,
              ],
              stops: const [0, 0.42],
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

class SoundArt extends StatelessWidget {
  const SoundArt({
    super.key,
    required this.asset,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
  });

  final String asset;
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
      errorBuilder: (_, __, ___) => const ColoredBox(color: SoundLook.brown),
    );
  }
}

class SoundDotGrid extends StatelessWidget {
  const SoundDotGrid({super.key, this.color = const Color(0x22FFFFFF)});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _DotGridPainter(color), child: const SizedBox.expand());
  }
}

class _DotGridPainter extends CustomPainter {
  const _DotGridPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    const step = 12.0;
    for (var x = 6.0; x < size.width; x += step) {
      for (var y = 6.0; y < size.height; y += step) {
        canvas.drawCircle(Offset(x, y), 1.05, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DotGridPainter oldDelegate) =>
      oldDelegate.color != color;
}
