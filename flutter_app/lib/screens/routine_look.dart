/// Shared look for My routine and every page it opens: midnight navy,
/// electric violet, Inter, and a full-bleed photo with a navy fade.
/// Each destination passes its own [heroAsset] so the photo can be swapped
/// without touching layout.
library;

import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/settings.dart';
import '../theme/grove.dart';

const kRoutineInk = Color(0xFF111114);
const kRoutineMuted = Color(0xFF8A8A93);
const kRoutineAuroraBg = Color(0xFF0A0D1C);
const kRoutineViolet = Color(0xFF7D4CFF);
const kRoutineInter = 'Inter';

/// Home hero. Destination pages use their own constants below.
const kRoutineHomeHero = 'assets/home/routine_hero_bg.jpg';
const kRoutineListHero = 'assets/routine/list_hero.jpg';
const kRoutineSessionHero = 'assets/routine/session_hero.jpg';
const kRoutineWordsHero = 'assets/routine/words_hero.jpg';
const kRoutineControlsHero = 'assets/routine/controls_hero.jpg';
const kRoutineInsightsHero = 'assets/routine/insights_hero.jpg';
const kRoutineCreateHero = 'assets/routine/create_hero.jpg';
const kRoutineEditHero = 'assets/routine/edit_hero.jpg';
const kRoutineDayHero = 'assets/routine/day_hero.jpg';
const kRoutineMorningHero = 'assets/routine/morning_hero.jpg';
const kRoutineEveningHero = 'assets/routine/evening_hero.jpg';

class RoutineHeroBackdrop extends StatelessWidget {
  const RoutineHeroBackdrop({super.key, required this.asset});

  final String asset;

  @override
  Widget build(BuildContext context) {
    if (groveOn) {
      return const Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(color: Color(0xFFF7F6F2)),
          SculptTreeBackdrop(),
          GroveCornerFoliage(),
        ],
      );
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          asset,
          fit: BoxFit.cover,
          alignment: const Alignment(0.0, -0.18),
          errorBuilder: (_, __, ___) =>
              const ColoredBox(color: Color(0xFF8A9195)),
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: [0.0, 0.28, 0.62, 0.88, 1.0],
              colors: [
                Color(0x441B2226),
                Color(0x001B2226),
                Color(0x990A0D1C),
                Color(0xEE0A0D1C),
                Color(0xFF0A0D1C),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class RoutinePageScaffold extends StatelessWidget {
  const RoutinePageScaffold({
    super.key,
    required this.heroAsset,
    required this.title,
    required this.body,
    this.subtitle,
    this.trailing,
    this.pageKey,
  });

  final String heroAsset;
  final String title;
  final String? subtitle;
  final Widget body;
  final Widget? trailing;
  final Key? pageKey;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Settings.instance,
      builder: (context, _) {
        final pad = MediaQuery.paddingOf(context);
        final ink = groveOn ? kGroveInk : Colors.white;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: groveOn ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light,
          child: Scaffold(
            key: pageKey,
            backgroundColor:
                groveOn ? const Color(0xFFF7F6F2) : kRoutineAuroraBg,
            body: Stack(
              fit: StackFit.expand,
              children: [
                RoutineHeroBackdrop(asset: heroAsset),
                SafeArea(
                  bottom: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 8, 16, 8),
                        child: Row(
                          children: [
                            RoutineGlassCircle(
                              key: const ValueKey('routine-page-back'),
                              icon: Icons.arrow_back_rounded,
                              onTap: () => Navigator.of(context).maybePop(),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontFamily: kRoutineInter,
                                      color: ink,
                                      fontSize: 24,
                                      fontWeight: FontWeight.w300,
                                      letterSpacing: -0.5,
                                    ),
                                  ),
                                  if (subtitle != null)
                                    Text(
                                      subtitle!,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontFamily: kRoutineInter,
                                        color: ink.withValues(alpha: 0.78),
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w300,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            if (trailing != null) trailing!,
                          ],
                        ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(
                              12, 4, 12, pad.bottom + 12),
                          child: body,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class RoutineGlassCircle extends StatelessWidget {
  const RoutineGlassCircle({
    super.key,
    required this.icon,
    required this.onTap,
    this.fill,
  });

  final IconData icon;
  final VoidCallback onTap;
  final Color? fill;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: fill ??
              (groveOn
                  ? kGroveSage
                  : Colors.white.withValues(alpha: 0.16)),
        ),
        child: Icon(icon,
            size: 20, color: groveOn ? kGroveCream : Colors.white),
      ),
    );
  }
}

class RoutineGlassCard extends StatelessWidget {
  const RoutineGlassCard({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          width: double.infinity,
          padding: padding ?? const EdgeInsets.fromLTRB(16, 16, 16, 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: groveOn
                  ? const [Color(0xCC5F8D6A), Color(0xB34B7556)]
                  : const [Color(0x668C9196), Color(0x4C646970)],
            ),
            border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
          ),
          child: child,
        ),
      ),
    );
  }
}

class RoutinePrimaryButton extends StatelessWidget {
  const RoutinePrimaryButton({
    super.key,
    required this.label,
    required this.onTap,
  });


  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 52,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: kRoutineViolet,
          borderRadius: BorderRadius.circular(26),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontFamily: kRoutineInter,
            color: Colors.white,
            fontSize: 15.5,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class RoutineGhostButton extends StatelessWidget {
  const RoutineGhostButton({
    super.key,
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 52,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          color: groveOn ? const Color(0x335F8D6A) : null,
          border: Border.all(
              color: groveOn
                  ? kGroveCream.withValues(alpha: 0.7)
                  : Colors.white.withValues(alpha: 0.28)),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: kRoutineInter,
            color: groveOn ? kGroveCream : Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.w400,
          ),
        ),
      ),
    );
  }
}
