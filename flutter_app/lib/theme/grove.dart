/// Grove — the sage studio with the 3D plants, not a green wash.
library;

import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../data/settings.dart';
import '../widgets/top_picks_3d_pages.dart' show TopPicks3dPalette;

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

/// User-facing name of the second theme (the sage Top Picks 3D look).
const kSculptThemeName = 'Sculpt';

/// The exact card surface of the Top Picks section: matte sage, radius 26,
/// and the soft sage-dark drop shadow (0.18, blur 16, down 8).
BoxDecoration sculptCardDecoration({double radius = 26, Color? color}) => BoxDecoration(
      color: color ?? TopPicks3dPalette.sage,
      borderRadius: BorderRadius.circular(radius),
      boxShadow: [
        BoxShadow(
          color: TopPicks3dPalette.sageDark.withValues(alpha: 0.18),
          blurRadius: 16,
          offset: const Offset(0, 8),
        ),
      ],
    );

/// The white rounded-square action tile from the Top Picks cards.
class SculptActionTile extends StatelessWidget {
  const SculptActionTile({super.key, required this.child, this.size = 46, this.onTap});
  final Widget child;
  final double size;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tile = Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(size * 0.3),
      elevation: 3,
      shadowColor: TopPicks3dPalette.shadowInk.withValues(alpha: 0.22),
      child: SizedBox(width: size, height: size, child: Center(child: child)),
    );
    if (onTap == null) return tile;
    return GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTap, child: tile);
  }
}

/// A list row drawn as a Top Picks card: the sage card is inset on the left
/// and the 3D studio plant overhangs its left edge with the same two-pass
/// silhouette shadow.
class SculptRowCard extends StatelessWidget {
  const SculptRowCard({
    super.key,
    required this.child,
    this.plant,
    this.onTap,
    this.minHeight = 84,
  });

  final Widget child;
  final String? plant;
  final VoidCallback? onTap;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    final card = ConstrainedBox(
      constraints: BoxConstraints(minHeight: minHeight),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.centerLeft,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 30),
            child: Container(
              constraints: BoxConstraints(minHeight: minHeight),
              decoration: sculptCardDecoration(),
              padding: const EdgeInsets.fromLTRB(46, 12, 12, 12),
              alignment: Alignment.centerLeft,
              child: child,
            ),
          ),
          Positioned(
            left: -6,
            child: IgnorePointer(
              child: GrovePlant(asset: plant ?? kGroveLotus, size: 80),
            ),
          ),
        ],
      ),
    );
    final padded = Padding(padding: const EdgeInsets.symmetric(vertical: 7), child: card);
    if (onTap == null) return padded;
    return GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTap, child: padded);
  }
}

/// Picks a studio plant from a stable seed so neighbouring rows differ.
String sculptPlantFor(String seed) => kGrovePlants[seed.hashCode.abs() % kGrovePlants.length];

/// A store word drawn as a Top Picks card: sage card inset on the left, the
/// 3D plant overhanging the left edge, cream title, white action tile.
class SculptStoreCard extends StatelessWidget {
  const SculptStoreCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.plant,
    required this.onTap,
    this.icon = Icons.arrow_forward_rounded,
    this.height = 112,
  });

  final String title;
  final String subtitle;
  final String plant;
  final VoidCallback onTap;
  final IconData icon;
  final double height;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        height: height * scale,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.centerLeft,
          children: [
            Positioned.fill(
              left: 34,
              child: Container(
                decoration: sculptCardDecoration(),
                padding: const EdgeInsets.fromLTRB(58, 12, 14, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: TopPicks3dPalette.creamSoft,
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              height: 1.18,
                              letterSpacing: -0.2,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.78),
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    SculptActionTile(
                      size: 48,
                      child: Icon(icon, color: TopPicks3dPalette.ink, size: 24),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: -4,
              child: IgnorePointer(child: GrovePlant(asset: plant, size: 92)),
            ),
          ],
        ),
      ),
    );
  }
}
