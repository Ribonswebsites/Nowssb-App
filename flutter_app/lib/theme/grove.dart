/// Grove — the sage studio with the 3D plants, not a green wash.
library;

import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../data/settings.dart';

bool get groveOn => Settings.instance.topPicksSkin;

const kGroveSage = Color(0xFF5F8D6A);
const kGroveDeep = Color(0xFF3E684C);
const kGroveCream = Color(0xFFEBE5B9);
const kGroveMist = Color(0xFFE4F0E4);
const kGroveInk = Color(0xFF173024);

const kGroveBush = 'assets/top_picks_3d/boxwood.png';
const kGroveLotus = 'assets/top_picks_3d/jade_lotus.png';
const kGroveMoss = 'assets/top_picks_3d/moss_olive.png';
const kGroveRosette = 'assets/top_picks_3d/rosette_olive.png';
const kGroveSilver = 'assets/top_picks_3d/rosette_silver.png';

/// The five studio plants. Hello uses the bush. Sections take the others.
const kGrovePlants = <String>[
  kGroveBush,
  kGroveLotus,
  kGroveMoss,
  kGroveRosette,
  kGroveSilver,
];

/// Overhead 3D plant with the same dropped shadow as the Top Picks hero.
class GrovePlant extends StatelessWidget {
  const GrovePlant({super.key, required this.asset, this.size = 78});

  final String asset;
  final double size;

  Widget _shade(double sigma, double alpha, Offset shift) {
    return Transform.translate(
      offset: shift,
      child: ImageFiltered(
        imageFilter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma, tileMode: TileMode.decal),
        child: ColorFiltered(
          colorFilter: ColorFilter.mode(const Color(0xFF102416).withValues(alpha: alpha), BlendMode.srcIn),
          child: Image.asset(asset, width: size, height: size, fit: BoxFit.contain),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          _shade(size * 0.16, 0.42, Offset(size * 0.12, size * 0.18)),
          _shade(size * 0.06, 0.34, Offset(size * 0.06, size * 0.1)),
          Image.asset(
            asset,
            width: size,
            height: size,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.high,
            errorBuilder: (_, __, ___) => const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}
