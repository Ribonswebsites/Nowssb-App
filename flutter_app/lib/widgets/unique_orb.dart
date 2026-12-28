import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../screens/ultra/ultra_nav.dart' show OrbLoopVideo;

/// One glossy moving orb design. Each variant reuses one of the loved
/// luminous orb loops, then turns its hue, mirrors it or spins it so the
/// colour harmony, swirl direction and highlight placement are its own.
/// No new media is bundled, so the APK stays the same size.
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

class _OrbLook {
  const _OrbLook(this.still, this.loop, {this.hue = 0, this.flip = false, this.turn = 0});
  final String still;
  final String loop;
  final double hue;
  final bool flip;

  /// Quarter turns (0..3) so the highlight sits somewhere new.
  final int turn;
}

const _calm = 'assets/player_entry/orb_calm.png';
const _calmLoop = 'assets/player_entry/orb_calm_loop.mp4';
const _clar = 'assets/player_entry/orb_clarity.png';
const _clarLoop = 'assets/player_entry/orb_clarity_loop.mp4';
const _eve = 'assets/player_entry/orb_evening.png';
const _eveLoop = 'assets/player_entry/orb_evening_loop.mp4';
const _amb = 'assets/player_entry/orb_amber_core_still.jpg';
const _ambLoop = 'assets/player_entry/orb_amber_core_loop.mp4';
const _sot = 'assets/player/sotto_listening_orb_still.jpg';
const _sotLoop = 'assets/player/sotto_listening_orb_loop.mp4';
const _pl = 'assets/player/player_orb_still.jpg';
const _plLoop = 'assets/player/player_orb_loop.mp4';

const Map<OrbVariant, _OrbLook> _looks = {
  OrbVariant.peachCopper: _OrbLook(_calm, _calmLoop),
  OrbVariant.lavenderBlue: _OrbLook(_clar, _clarLoop),
  OrbVariant.tealGold: _OrbLook(_eve, _eveLoop),
  OrbVariant.obsidianGoldRing: _OrbLook(_amb, _ambLoop),
  OrbVariant.midnightAmber: _OrbLook(_sot, _sotLoop),
  OrbVariant.roseMagenta: _OrbLook(_calm, _calmLoop, hue: 305, flip: true),
  OrbVariant.sapphireCyan: _OrbLook(_calm, _calmLoop, hue: 195, turn: 1),
  OrbVariant.periwinkleViolet: _OrbLook(_calm, _calmLoop, hue: 245, flip: true, turn: 2),
  OrbVariant.coralFlame: _OrbLook(_calm, _calmLoop, hue: 335, turn: 3),
  OrbVariant.emeraldGold: _OrbLook(_calm, _calmLoop, hue: 110, flip: true, turn: 1),
  OrbVariant.indigoAurora: _OrbLook(_eve, _eveLoop, hue: 65, flip: true),
  OrbVariant.rubyPlum: _OrbLook(_eve, _eveLoop, hue: 175, turn: 2),
  OrbVariant.sageMint: _OrbLook(_clar, _clarLoop, hue: 215, flip: true),
  OrbVariant.champagnePearl: _OrbLook(_clar, _clarLoop, hue: 165, turn: 1),
  OrbVariant.bronzeJade: _OrbLook(_clar, _clarLoop, hue: 80, flip: true, turn: 3),
  OrbVariant.violetLagoon: _OrbLook(_sot, _sotLoop, hue: 65, flip: true),
  OrbVariant.crimsonTide: _OrbLook(_sot, _sotLoop, hue: 300),
  OrbVariant.aquaBloom: _OrbLook(_eve, _eveLoop, hue: 300, flip: true, turn: 1),
  OrbVariant.cobaltSwirl: _OrbLook(_pl, _plLoop),
  OrbVariant.emberSwirl: _OrbLook(_pl, _plLoop, hue: 120, flip: true),
  OrbVariant.jadeSwirl: _OrbLook(_pl, _plLoop, hue: 215, turn: 1),
  OrbVariant.mossRing: _OrbLook(_amb, _ambLoop, hue: 80, flip: true),
  OrbVariant.oceanRing: _OrbLook(_amb, _ambLoop, hue: 180, turn: 1),
  OrbVariant.plumRing: _OrbLook(_amb, _ambLoop, hue: 255, flip: true, turn: 2),
  OrbVariant.roseRing: _OrbLook(_amb, _ambLoop, hue: 315),
  OrbVariant.lilacMist: _OrbLook(_clar, _clarLoop, hue: 40, turn: 2),
  OrbVariant.apricotGlow: _OrbLook(_eve, _eveLoop, hue: 215, turn: 3),
  OrbVariant.seaGlass: _OrbLook(_eve, _eveLoop, hue: 330, flip: true, turn: 2),
  OrbVariant.mossHorizon: _OrbLook(_sot, _sotLoop, hue: 120, turn: 2),
  OrbVariant.plumHorizon: _OrbLook(_sot, _sotLoop, hue: 240, flip: true),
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

List<double> _hueMatrix(double degrees) {
  final a = degrees * math.pi / 180;
  final c = math.cos(a);
  final s = math.sin(a);
  const lr = 0.213, lg = 0.715, lb = 0.072;
  return <double>[
    lr + c * (1 - lr) + s * (-lr), lg + c * (-lg) + s * (-lg), lb + c * (-lb) + s * (1 - lb), 0, 0,
    lr + c * (-lr) + s * (0.143), lg + c * (1 - lg) + s * (0.140), lb + c * (-lb) + s * (-0.283), 0, 0,
    lr + c * (-lr) + s * (-(1 - lr)), lg + c * (-lg) + s * (lg), lb + c * (1 - lb) + s * (lb), 0, 0,
    0, 0, 0, 1, 0,
  ];
}

/// The moving orb for [variant]. Fills its parent; clip it to a circle outside.
/// The still stays underneath until the loop draws, and in widget tests.
class UniqueOrb extends StatelessWidget {
  const UniqueOrb({super.key, required this.variant, this.moving = true});

  final OrbVariant variant;
  final bool moving;

  /// Identity string a test can compare to prove two slots differ.
  static String signature(OrbVariant v) {
    final l = _looks[v]!;
    return '${l.loop}|${l.hue}|${l.flip}|${l.turn}';
  }

  @override
  Widget build(BuildContext context) {
    final look = _looks[variant]!;
    Widget art = Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          look.still,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFFE6E6EE)),
        ),
        if (moving) OrbLoopVideo(asset: look.loop),
      ],
    );
    if (look.flip) art = Transform.flip(flipX: true, child: art);
    if (look.turn != 0) {
      art = RotatedBox(quarterTurns: look.turn, child: art);
    }
    if (look.hue != 0) {
      art = ColorFiltered(
        colorFilter: ColorFilter.matrix(_hueMatrix(look.hue)),
        child: art,
      );
    }
    return KeyedSubtree(key: ValueKey('unique-orb-${variant.name}'), child: art);
  }
}
