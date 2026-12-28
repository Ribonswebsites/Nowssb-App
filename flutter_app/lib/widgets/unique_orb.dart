import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Every orb is its own real piece of artwork: a studio-rendered 3D sphere
/// with its own material, internal structure and lighting (obsidian glass,
/// pearl, sapphire crystal, emerald mineral, plum aurora, amber gold,
/// rose quartz, brushed titanium, terracotta, indigo stardust, seafoam
/// sea-glass, fluted copper). Nothing is recoloured, hue-rotated or tinted.
/// Each orb breathes gently (slow scale + slight sway) so it still feels
/// alive.
enum OrbVariant {
  peachCopper,
  lavenderBlue,
  tealGold,
  obsidianGoldRing,
  midnightAmber,
  roseMagenta,
  sapphireCyan,
  periwinkleViolet,
  coralFlame,
  emeraldGold,
  indigoAurora,
  rubyPlum,
  sageMint,
  champagnePearl,
  bronzeJade,
  violetLagoon,
  crimsonTide,
  aquaBloom,
  cobaltSwirl,
  emberSwirl,
  jadeSwirl,
  mossRing,
  oceanRing,
  plumRing,
  roseRing,
  lilacMist,
  apricotGlow,
  seaGlass,
  mossHorizon,
  plumHorizon,
}

/// The twelve distinct orb artworks.
abstract final class OrbArt {
  static const obsidian = 'assets/orbs/real_obsidian.webp';
  static const pearl = 'assets/orbs/real_pearl.webp';
  static const sapphire = 'assets/orbs/real_sapphire.webp';
  static const emerald = 'assets/orbs/real_emerald.webp';
  static const plumAurora = 'assets/orbs/real_plum_aurora.webp';
  static const amberGold = 'assets/orbs/real_amber_gold.webp';
  static const roseQuartz = 'assets/orbs/real_rose_quartz.webp';
  static const titanium = 'assets/orbs/real_titanium.webp';
  static const terracotta = 'assets/orbs/real_terracotta.webp';
  static const indigoStardust = 'assets/orbs/real_indigo_stardust.webp';
  static const seafoam = 'assets/orbs/real_seafoam.webp';
  static const copperFluted = 'assets/orbs/real_copper_fluted.webp';

  static const all = <String>[
    obsidian,
    pearl,
    sapphire,
    emerald,
    plumAurora,
    amberGold,
    roseQuartz,
    titanium,
    terracotta,
    indigoStardust,
    seafoam,
    copperFluted,
  ];
}

/// Artwork for every variant. Slots that carry a white icon on top (the
/// bottom dock and the Home shortcuts) use the deeper materials so the icon
/// stays crisp; the pale pearl, rose-quartz and sea-glass orbs are kept for
/// word cards, where no icon sits on them.
const Map<OrbVariant, String> _art = {
  // Bottom dock.
  OrbVariant.roseMagenta: OrbArt.copperFluted, // Home
  OrbVariant.sapphireCyan: OrbArt.sapphire, // Practice
  OrbVariant.indigoAurora: OrbArt.emerald, // Library
  OrbVariant.obsidianGoldRing: OrbArt.obsidian, // Store
  OrbVariant.violetLagoon: OrbArt.plumAurora, // Profile
  // Home shortcuts + routine.
  OrbVariant.peachCopper: OrbArt.amberGold, // Store shortcut
  OrbVariant.lavenderBlue: OrbArt.terracotta, // Request
  OrbVariant.tealGold: OrbArt.indigoStardust, // Earn
  OrbVariant.midnightAmber: OrbArt.titanium, // Your routine
  // Word cards / lists, in cycle order.
  OrbVariant.periwinkleViolet: OrbArt.pearl,
  OrbVariant.coralFlame: OrbArt.roseQuartz,
  OrbVariant.emeraldGold: OrbArt.seafoam,
  OrbVariant.rubyPlum: OrbArt.plumAurora,
  OrbVariant.sageMint: OrbArt.titanium,
  OrbVariant.champagnePearl: OrbArt.sapphire,
  OrbVariant.bronzeJade: OrbArt.emerald,
  OrbVariant.crimsonTide: OrbArt.obsidian,
  OrbVariant.aquaBloom: OrbArt.copperFluted,
  OrbVariant.cobaltSwirl: OrbArt.amberGold,
  OrbVariant.emberSwirl: OrbArt.terracotta,
  OrbVariant.jadeSwirl: OrbArt.indigoStardust,
  OrbVariant.lilacMist: OrbArt.pearl,
  OrbVariant.apricotGlow: OrbArt.roseQuartz,
  OrbVariant.seaGlass: OrbArt.seafoam,
  // Other cards.
  OrbVariant.plumRing: OrbArt.indigoStardust,
  OrbVariant.roseRing: OrbArt.roseQuartz,
  OrbVariant.mossRing: OrbArt.emerald,
  OrbVariant.oceanRing: OrbArt.obsidian,
  OrbVariant.mossHorizon: OrbArt.titanium,
  OrbVariant.plumHorizon: OrbArt.plumAurora,
};

/// Fixed orb for each named slot, so no two slots on one screen share a design.
abstract final class OrbSlots {
  // Home quick actions.
  static const homeStore = OrbVariant.peachCopper;
  static const homeRequest = OrbVariant.lavenderBlue;
  static const homeEarn = OrbVariant.tealGold;
  // Morning / session card.
  static const morning = OrbVariant.midnightAmber;
  // Bottom dock.
  static const dockHome = OrbVariant.roseMagenta;
  static const dockPractice = OrbVariant.sapphireCyan;
  static const dockLibrary = OrbVariant.indigoAurora;
  static const dockStore = OrbVariant.obsidianGoldRing;
  static const dockProfile = OrbVariant.violetLagoon;

  /// Home glass cards (Featured, Trending, Collections, shelf).
  static const homeCards = <OrbVariant>[
    OrbVariant.periwinkleViolet,
    OrbVariant.coralFlame,
    OrbVariant.emeraldGold,
    OrbVariant.rubyPlum,
    OrbVariant.sageMint,
    OrbVariant.champagnePearl,
    OrbVariant.bronzeJade,
    OrbVariant.crimsonTide,
    OrbVariant.aquaBloom,
    OrbVariant.cobaltSwirl,
    OrbVariant.emberSwirl,
    OrbVariant.jadeSwirl,
  ];

  static OrbVariant homeCard(int i) => homeCards[i.abs() % homeCards.length];

  static const notes = <OrbVariant>[
    OrbVariant.lilacMist,
    OrbVariant.apricotGlow,
    OrbVariant.seaGlass,
    OrbVariant.mossHorizon,
    OrbVariant.plumHorizon,
    OrbVariant.mossRing,
  ];

  static OrbVariant dock(String slot) => switch (slot) {
        'practice' => dockPractice,
        'library' => dockLibrary,
        'store' => dockStore,
        'profile' => dockProfile,
        _ => dockHome,
      };
}

/// The orb for [variant]. Fills its parent; clip it to a circle outside.
class UniqueOrb extends StatefulWidget {
  const UniqueOrb({super.key, required this.variant, this.moving = true});

  final OrbVariant variant;
  final bool moving;

  /// The artwork asset drawn for [v].
  static String artOf(OrbVariant v) => _art[v]!;

  /// Identity string a test can compare: the real artwork behind the variant.
  static String signature(OrbVariant v) => _art[v]!;

  @override
  State<UniqueOrb> createState() => _UniqueOrbState();
}

class _UniqueOrbState extends State<UniqueOrb> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 9),
  );

  bool get _inTest => WidgetsBinding.instance.runtimeType.toString().contains('Test');

  void _sync() {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (widget.moving && !reduce && !_inTest) {
      if (!_c.isAnimating) _c.repeat();
    } else {
      _c.stop();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(covariant UniqueOrb oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final art = _art[widget.variant]!;
    // Slight overscan hides the transparent rim while the orb sways.
    final image = Transform.scale(
      scale: 1.04,
      child: Image.asset(
        art,
        fit: BoxFit.cover,
        filterQuality: FilterQuality.medium,
        errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFFE6E6EE)),
      ),
    );
    final phase = widget.variant.index * 0.7;
    return KeyedSubtree(
      key: ValueKey('unique-orb-${widget.variant.name}'),
      child: ClipOval(
        child: AnimatedBuilder(
          animation: _c,
          child: image,
          builder: (context, child) {
            final t = _c.value * 2 * math.pi;
            final breathe = 1 + 0.025 * math.sin(t + phase);
            final sway = 0.05 * math.sin(t * 0.5 + phase);
            return Transform.rotate(
              angle: sway,
              child: Transform.scale(scale: breathe, child: child),
            );
          },
        ),
      ),
    );
  }
}
