/// The home's meditation card and the Hello orbs. Popups use this, not a
/// badge stuck on the top of a sheet.
library;

import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:nowssb/widgets/nwsb_icon.dart';

import '../screens/ultra/ultra_nav.dart' show OrbLoopVideo;
import '../theme/grove.dart';

/// Same glass as "Start your meditation": blur 22, white 0.82 to 0.58,
/// radius 28, a white hairline.
class HomeMilkyCard extends StatelessWidget {
  const HomeMilkyCard({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final grove = groveOn;
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 22, sigmaY: 22),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            color: grove ? kGroveSage : null,
            gradient: grove
                ? null
                : LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.white.withValues(alpha: 0.82),
                      Colors.white.withValues(alpha: 0.58),
                    ],
                  ),
            border: Border.all(
              color: grove ? const Color(0x66EBE5B9) : Colors.white.withValues(alpha: 0.95),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

/// The 3D sphere from the meditation card, with one of the Hello SVGs in it.
class HomeHelloOrb extends StatelessWidget {
  const HomeHelloOrb({
    super.key,
    required this.mark,
    this.asset = 'assets/player/sotto_listening_orb_still.jpg',
    this.loop = 'assets/player/sotto_listening_orb_loop.mp4',
    this.plant = kGrovePlants[0],
    this.size = 72,
  });

  final String mark;
  final String asset;
  final String loop;
  final String plant;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (groveOn) return GrovePlant(asset: plant, size: size);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF7AA0FF).withValues(alpha: 0.35),
            blurRadius: 18,
          ),
        ],
      ),
      child: ClipOval(
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              asset,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Image.asset(
                'assets/player_entry/orb_evening.png',
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFF2A2A32)),
              ),
            ),
            OrbLoopVideo(asset: loop),
            Center(
              child: NwsbIcon(mark, size: size * 0.36, color: Colors.white, strokeWidth: 1.7),
            ),
          ],
        ),
      ),
    );
  }
}
