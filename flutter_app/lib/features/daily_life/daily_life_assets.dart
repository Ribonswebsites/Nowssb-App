/// Bundled Daily Life artwork. Original paintings, not the Instagram
/// reference shots. Each file is a JPEG under 300 KB.
library;

abstract final class DailyLifeAssets {
  static const silk = 'assets/daily_life/silk.jpg';
  static const breath = 'assets/daily_life/breath.jpg';
  static const calm = 'assets/daily_life/calm.jpg';
  static const orb = 'assets/daily_life/orb.jpg';

  static const all = <String>[silk, breath, calm, orb];

  static const silkFallback = 0xFFC44A28;
  static const breathFallback = 0xFFE07A3A;
  static const calmFallback = 0xFFE8D8C8;
  static const orbFallback = 0xFFD8D4CE;
}
