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

const kGroveMonstera = 'assets/top_picks_3d/monstera.png';
const kGroveMaidenhair = 'assets/top_picks_3d/maidenhair.png';
const kGroveJade = 'assets/top_picks_3d/jade.png';
const kGroveEucalyptus = 'assets/top_picks_3d/eucalyptus.png';
const kGroveBonsai = 'assets/top_picks_3d/bonsai_pine.png';
const kGroveAloe = 'assets/top_picks_3d/aloe.png';
const kGroveRosemary = 'assets/top_picks_3d/rosemary.png';
const kGroveOlive = 'assets/top_picks_3d/olive.png';
const kGrovePearls = 'assets/top_picks_3d/pearls.png';
const kGroveCalathea = 'assets/top_picks_3d/calathea.png';
const kGroveRubber = 'assets/top_picks_3d/rubber.png';

/// Soft 3D tree used as the Sculpt Library backdrop.
const kGroveTreeBackdrop = 'assets/top_picks_3d/tree_bg.png';

/// The sixteen studio plants, ordered so look-alikes never sit next to each
/// other (round bushes, rosettes and leafy clusters alternate).
const kGrovePlants = <String>[
  kGroveBush,
  kGroveMonstera,
  kGroveSilver,
  kGroveAloe,
  kGroveMaidenhair,
  kGroveLotus,
  kGroveCalathea,
  kGroveMoss,
  kGroveEucalyptus,
  kGroveRosette,
  kGroveBonsai,
  kGroveRubber,
  kGrovePearls,
  kGroveJade,
  kGroveOlive,
  kGroveRosemary,
];

/// Plant for a list slot. Consecutive slots always get different plants and
/// any sixteen consecutive slots are all different. [offset] lets two lists on
/// the same screen start at different plants.
String sculptPlantAt(int slot, {int offset = 0}) =>
    kGrovePlants[(slot + offset) % kGrovePlants.length];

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

final Map<String, int> _sculptSeedSlots = <String, int>{};

/// Picks a studio plant for a titled row. Titles are numbered in the order
/// they first appear (rows build top to bottom), so neighbouring rows and rows
/// on the same screen never repeat a plant, and a title keeps its plant.
String sculptPlantFor(String seed, {List<String> pool = kGrovePlants}) {
  // Titled rows start at plant 8 so Profile / Settings do not open with the
  // same plants as Home, Library or Store.
  final slot = _sculptSeedSlots.putIfAbsent(seed, () => _sculptSeedSlots.length + 8);
  return pool[slot % pool.length];
}

/// Home's fixed plants: the hello bush, Store / Request / Earn, the morning
/// card, the streak card and the quotes card each own one plant.
const kSculptHomeStore = kGroveMonstera;
const kSculptHomeRequest = kGroveEucalyptus;
const kSculptHomeEarn = kGroveAloe;
const kSculptHomeMorning = kGroveMaidenhair;
const kSculptHomeStreak = kGroveSilver;

/// Plants for Home's word cards: none of Home's fixed plants, so a card never
/// repeats the hello, morning, streak or quotes plant.
const kSculptHomeCardPlants = <String>[
  kGroveCalathea,
  kGroveRosette,
  kGroveBonsai,
  kGroveRubber,
  kGrovePearls,
  kGroveJade,
  kGroveOlive,
  kGroveRosemary,
  kGroveMoss,
];

/// White surface for Sculpt search bars, filter chips and top pills: never a
/// solid green fill.
BoxDecoration sculptWhiteDecoration({double radius = 24, bool active = false}) => BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: active ? kSculptInk : const Color(0xFFE3E8E3),
        width: active ? 1.6 : 1,
      ),
      boxShadow: const [
        BoxShadow(color: Color(0x12173024), blurRadius: 14, offset: Offset(0, 5)),
      ],
    );

/// Dark ink used on Sculpt's white controls.
const kSculptInk = Color(0xFF18221B);

/// Atmospheric 3D tree foliage behind a Sculpt page: two soft, faded trees
/// blended into the white so rows on top stay crisp.
class SculptTreeBackdrop extends StatelessWidget {
  const SculptTreeBackdrop({super.key});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      key: const ValueKey('sculpt-tree-backdrop'),
      child: LayoutBuilder(builder: (context, c) {
        final w = c.maxWidth.isFinite ? c.maxWidth : 390.0;
        return Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned(
              right: -w * 0.22,
              top: -10,
              child: Opacity(
                opacity: 0.20,
                child: Image.asset(kGroveTreeBackdrop, width: w * 0.78, fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink()),
              ),
            ),
            Positioned(
              left: -w * 0.3,
              top: 360,
              child: Opacity(
                opacity: 0.14,
                child: Transform.flip(
                  flipX: true,
                  child: Image.asset(kGroveTreeBackdrop, width: w * 0.9, fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const SizedBox.shrink()),
                ),
              ),
            ),
            // Wash so the foliage reads as atmosphere, not a picture.
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.white.withValues(alpha: 0.0),
                      Colors.white.withValues(alpha: 0.25),
                      Colors.white.withValues(alpha: 0.55),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      }),
    );
  }
}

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

/// Corner clusters of the same studio plants used on Grove Login, the Sound
/// Library rows and the Word page. IgnorePointer, and kept to the edges so
/// titles and controls stay clear.
class GroveCornerFoliage extends StatelessWidget {
  const GroveCornerFoliage({super.key, this.dense = true});

  final bool dense;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: LayoutBuilder(builder: (context, c) {
        final w = c.maxWidth.isFinite ? c.maxWidth : 390.0;
        final h = c.maxHeight.isFinite ? c.maxHeight : 844.0;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              right: -w * 0.28,
              top: -36,
              child: Opacity(
                opacity: 0.88,
                child: Image.asset(kGroveTreeBackdrop, width: w * 0.52, fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink()),
              ),
            ),
            Positioned(
              left: -w * 0.42,
              bottom: -h * 0.02,
              child: Opacity(
                opacity: 0.55,
                child: Transform.flip(
                  flipX: true,
                  child: Image.asset(kGroveTreeBackdrop, width: w * 0.7, fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const SizedBox.shrink()),
                ),
              ),
            ),
            const Positioned(left: -62, top: -28, child: GrovePlant(asset: kGroveMonstera, size: 118)),
            const Positioned(right: -48, top: 150, child: GrovePlant(asset: kGroveEucalyptus, size: 92)),
            const Positioned(left: -22, bottom: 24, child: GrovePlant(asset: kGroveAloe, size: 124)),
            const Positioned(right: -16, bottom: 72, child: GrovePlant(asset: kGroveSilver, size: 96)),
            if (dense) ...[
              const Positioned(left: -18, top: 250, child: GrovePlant(asset: kGroveMaidenhair, size: 64)),
              const Positioned(right: 64, bottom: -10, child: GrovePlant(asset: kGroveJade, size: 78)),
              const Positioned(left: -42, top: 280, child: GrovePlant(asset: kGroveCalathea, size: 58)),
            ],
          ],
        );
      }),
    );
  }
}

/// Grove stand-in for a Classic orb. Grove never shows an orb: this draws a
/// studio plant of the same size, with [overlay] (the orb's own icon) on top
/// when the orb carried one. Fills its parent when [size] is null.
class GroveOrbReplacement extends StatelessWidget {
  const GroveOrbReplacement({
    super.key,
    this.size,
    this.slot = 0,
    this.seedSlot,
    this.plant,
    this.overlay,
  });

  final double? size;
  final int slot;

  /// Picks the plant from a name, so the same word keeps the same plant.
  final String? seedSlot;
  final String? plant;
  final Widget? overlay;

  @override
  Widget build(BuildContext context) {
    final art = plant ?? (seedSlot != null ? sculptPlantFor(seedSlot!) : sculptPlantAt(slot));
    return LayoutBuilder(builder: (context, c) {
      final s = size ??
          (c.hasBoundedWidth && c.hasBoundedHeight
              ? (c.maxWidth < c.maxHeight ? c.maxWidth : c.maxHeight)
              : 64.0);
      return SizedBox(
        width: size ?? (c.hasBoundedWidth ? c.maxWidth : s),
        height: size ?? (c.hasBoundedHeight ? c.maxHeight : s),
        child: Stack(
          alignment: Alignment.center,
          fit: StackFit.expand,
          children: [
            Center(child: GrovePlant(asset: art, size: s * 0.96)),
            if (overlay != null) Center(child: overlay),
          ],
        ),
      );
    });
  }
}

/// Grove stand-in for a small orb button that carries an icon: a sage
/// liquid-glass disc with a cream rim, same size as the orb it replaces.
class GroveGlassDisc extends StatelessWidget {
  const GroveGlassDisc({super.key, required this.size, this.child});

  final double size;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF6E9A78), Color(0xFF3E684C)],
        ),
        border: Border.all(color: const Color(0xB3EBE5B9), width: 1.1),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF102416).withValues(alpha: 0.22),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child == null ? null : Center(child: child),
    );
  }
}
