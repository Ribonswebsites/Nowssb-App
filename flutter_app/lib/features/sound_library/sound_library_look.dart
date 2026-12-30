/// Dark glass look for the rebuilt Sound library.
library;

import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

abstract final class SoundLook {
  static const bg = Color(0xFF120E0C);
  static const brown = Color(0xFF1C1410);
  static const card = Color(0xFF241A16);
  static const orange = Color(0xFFE4572E);
  static const glow = Color(0xFFFD8D40);
  static const white = Color(0xFFFFFFFF);
  static const mute = Color(0xFFB7A89C);
}

const kSoundArts = <String>[
  'assets/daily_life/silk.jpg',
  'assets/daily_life/breath.jpg',
  'assets/daily_life/calm.jpg',
  'assets/daily_life/orb.jpg',
  'assets/images/player_home_aura.jpg',
  'assets/images/breath_portrait.jpg',
];

String soundArtFor(String key) {
  if (key.isEmpty) return kSoundArts.first;
  var h = 0;
  for (final c in key.codeUnits) {
    h = (h * 31 + c) & 0x7fffffff;
  }
  return kSoundArts[h % kSoundArts.length];
}

TextStyle soundText({
  double size = 15,
  FontWeight weight = FontWeight.w500,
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
    this.fill = const Color(0x33FFFFFF),
  });

  final Widget child;
  final double radius;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final Color fill;

  @override
  Widget build(BuildContext context) {
    final pane = ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: const Color(0x55FFFFFF)),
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
  const SoundArt({super.key, required this.asset, this.fit = BoxFit.cover});

  final String asset;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      asset,
      fit: fit,
      gaplessPlayback: true,
      filterQuality: FilterQuality.medium,
      errorBuilder: (_, __, ___) => const ColoredBox(color: SoundLook.brown),
    );
  }
}
