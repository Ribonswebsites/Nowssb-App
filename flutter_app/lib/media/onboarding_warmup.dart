/// Decodes the Player Intro pictures before that screen is on screen, so it
/// opens with its photograph already painted instead of a blank navy plate.
///
/// Everything here is a bundled asset (assets/player/intro/), sized at build
/// time to what the screen draws, so warming it costs a decode, never a
/// download.
library;

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../screens/player_intro.dart';

class OnboardingWarmup {
  OnboardingWarmup._();

  static bool _started = false;

  /// Called once while the splash plays. Warms the Player Intro painting
  /// that screen will pick next.
  static Future<void> atLaunch(BuildContext context) async {
    if (_started) return;
    _started = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!context.mounted) return;
      final introSeen = prefs.getBool(kPlayerIntroSeenKey) ?? false;
      if (!introSeen) {
        unawaited(_warm(context, [playerIntroNextArt(prefs)]));
      }
      // Player Home paints this still on the first frame. Decoding it while
      // the splash is up means the page never opens on an empty black plate.
      unawaited(_warm(context, const [
        'assets/images/player_home_aura.jpg',
        'assets/player_entry/orb_calm.png',
        'assets/player_entry/orb_clarity.png',
        'assets/player_entry/orb_evening.png',
        'assets/images/earn_orb_amber.jpg',
        'assets/images/update_orb_lavender.png',
      ]));
    } catch (_) {
      // Warming is an optimisation; a failure here only means the screen
      // decodes its own picture, as it always did.
    }
  }

  /// The Player Intro painting the next open will show.
  static Future<void> playerIntro(BuildContext context) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!context.mounted) return;
      await _warm(context, [playerIntroNextArt(prefs)]);
    } catch (_) {}
  }

  static Future<void> _warm(BuildContext context, List<String> assets) {
    return Future.wait([
      for (final a in assets)
        if (context.mounted)
          precacheImage(AssetImage(a), context, onError: (_, __) {}),
    ]);
  }
}