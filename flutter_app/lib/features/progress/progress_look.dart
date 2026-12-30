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

String progressItemAsset(int index) =>
    'assets/progress/item_${index % 8}.jpg';
