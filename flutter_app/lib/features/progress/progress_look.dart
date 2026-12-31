/// Look tokens for the rebuilt My Progress surfaces.
///
/// Lufga is a commercial face and is not licensed for this app, so these
/// screens use Figtree (SIL OFL), the closest free geometric match: large
/// x-height, clean grotesk, and a double-storey g.
library;

import 'package:flutter/material.dart';

abstract final class ProgressLook {
  static const ink = Color(0xFF222222);
  static const yellow = Color(0xFFF9F900);
  static const red = Color(0xFFF23838);
  static const white = Color(0xFFFFFFFF);
  static const page = Color(0xFFDADADA);
  static const card = Color(0xFFF4F4F4);
  static const mute = Color(0xFF8A8A8A);
  static const line = Color(0xFFD0D0D0);
  static const map = Color(0xFF1A1A1A);

  static const family = 'Figtree';
  static const script = 'GreatVibes';
  static const practicePage = Color(0xFFEDEDEF);
  static const lime = Color(0xFFC8F542);
  static const badge = Color(0xFFE85A8C);

  static TextStyle text({
    double size = 15,
    FontWeight weight = FontWeight.w500,
    Color color = ink,
    double height = 1.15,
    double? spacing,
  }) =>
      TextStyle(
        fontFamily: family,
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
        letterSpacing: spacing,
        decoration: TextDecoration.none,
      );
}

const kProgressOrbArt = <String>[
  'assets/images/earn_orb_amber.jpg',
  'assets/images/update_orb_coral.png',
  'assets/images/update_orb_lavender.png',
  'assets/images/update_orb_teal.png',
  'assets/images/earn_orb_blue.jpg',
  'assets/images/earn_orb_green.jpg',
  'assets/images/earn_orb_pearl.jpg',
  'assets/daily_life/orb.jpg',
];

String progressItemAsset(int index) =>
    kProgressOrbArt[index % kProgressOrbArt.length];

TextStyle progressScript({double size = 34, Color color = ProgressLook.ink}) => TextStyle(
      fontFamily: ProgressLook.script,
      fontSize: size,
      color: color,
      height: 1,
      decoration: TextDecoration.none,
    );
