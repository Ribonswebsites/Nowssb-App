/// Bundled Daily Life artwork. Each file is a JPEG under 300 KB.
library;

abstract final class DailyLifeAssets {
  static const silk = 'assets/daily_life/silk.jpg';
  static const blinds = 'assets/daily_life/blinds.jpg';
  static const breath = 'assets/daily_life/breath.jpg';
  static const calm = 'assets/daily_life/calm.jpg';
  static const orb = 'assets/daily_life/orb.jpg';

  static const all = <String>[silk, blinds, breath, calm, orb];

  static const silkFallback = 0xFFC44A28;
  static const blindsFallback = 0xFF9B3C1C;
  static const breathFallback = 0xFFE07A3A;
  static const calmFallback = 0xFFE8D8C8;
  static const orbFallback = 0xFFD8D4CE;
}
