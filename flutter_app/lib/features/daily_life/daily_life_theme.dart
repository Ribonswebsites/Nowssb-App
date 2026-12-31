/// Daily Life look, lifted from the rondesignlab meditation concept:
/// Helvetica-like Inter, warm orange, grey, white and black.
library;

import 'package:flutter/material.dart';

abstract final class DailyLifeColors {
  static const orange = Color(0xFFE4572E);
  static const orangeSoft = Color(0xFFFD8D40);
  static const grey = Color(0xFFAAAAAA);
  static const white = Color(0xFFFFFFFF);
  static const black = Color(0xFF000000);
  static const mist = Color(0xFFE8E6E3);
  static const mistLight = Color(0xFFECECEC);
  static const paper = Color(0xFFF4F2EF);
  static const ink = Color(0xFF1A1A1A);
  static const inkSoft = Color(0xFF2A2A2A);
  static const mute = Color(0xFFB5B5B5);
}

TextStyle dailyLifeText({
  double size = 16,
  FontWeight weight = FontWeight.w400,
  Color color = DailyLifeColors.white,
  double height = 1.15,
  double spacing = 0,
}) {
  return TextStyle(
    fontFamily: 'Inter',
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
    letterSpacing: spacing,
  );
}
