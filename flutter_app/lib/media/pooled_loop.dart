/// A muted looping clip that goes through [VideoPool].
///
/// Several screens used to open their own [VideoPlayerController]s. Those
/// players sat outside the pool, so a login page or a player orb could hold
/// extra hardware decoders the ceiling never counted. This widget is the
/// shared replacement: same picture, pool-owned decoder.
///
/// The matching still stays painted underneath. While the clip is waiting
/// for a decoder, or after the pool takes that decoder back, the still is
/// what you see — never a blank hole.
library;

import 'package:flutter/material.dart';

import 'nwsb_video.dart';
import 'video_pool.dart';

/// First-frame still for a pooled loop. Explicit where the file names differ;
/// otherwise the sibling `.jpg` / `.png` next to the clip.
String? stillForLoop(String asset) {
  const known = <String, String>{
    'assets/player_entry/orb_calm_loop.mp4': 'assets/player_entry/orb_calm.png',
    'assets/player_entry/orb_clarity_loop.mp4':
        'assets/player_entry/orb_clarity.png',
    'assets/player_entry/orb_evening_loop.mp4':
        'assets/player_entry/orb_evening.png',
    'assets/player_entry/orb_amber_core_loop.mp4':
        'assets/player_entry/orb_amber_core_still.jpg',
    'assets/player_entry/glass_violet_loop.mp4':
        'assets/player_entry/glass_violet.png',
    'assets/player_entry/glass_teal_loop.mp4':
        'assets/player_entry/glass_teal.png',
    'assets/player_entry/glass_rose_loop.mp4':
        'assets/player_entry/glass_rose.png',
    'assets/player_entry/glass_silver_loop.mp4':
        'assets/player_entry/glass_silver.png',
    'assets/player_entry/glass_amber_loop.mp4':
        'assets/player_entry/glass_amber.png',
    'assets/orbs/liquid_silver_loop.mp4': 'assets/orbs/liquid_silver_still.jpg',
    'assets/orbs/liquid_rose_loop.mp4': 'assets/orbs/liquid_rose_still.jpg',
    'assets/orbs/liquid_indigo_loop.mp4': 'assets/orbs/liquid_indigo_still.jpg',
    'assets/orbs/liquid_amber_loop.mp4': 'assets/orbs/liquid_amber_still.jpg',
    'assets/player/player_orb_loop.mp4': 'assets/player/player_orb_still.jpg',
    'assets/player/player_hero_mouth_prism_loop.mp4':
        'assets/player/player_hero_mouth_prism.jpg',
    'assets/player/player_hero_ear_prism_loop.mp4':
        'assets/player/player_hero_ear_prism.jpg',
    'assets/player/sotto_listening_orb_loop.mp4':
        'assets/player/sotto_listening_orb_still.jpg',
    'assets/mini_player/moss_mini_loop.mp4':
        'assets/mini_player/moss_mini_loop.jpg',
    'assets/flutter_video/player_home_aura.mp4':
        'assets/images/player_home_aura.jpg',
    'assets/flutter_video/player_quick_tab_haze.mp4':
        'assets/images/player_quick_tab_haze.jpg',
  };
  final mapped = known[asset];
  if (mapped != null) return mapped;
  if (asset.endsWith('.mp4')) {
    return '${asset.substring(0, asset.length - 4)}.jpg';
  }
  return null;
}

class PooledMutedLoop extends StatelessWidget {
  const PooledMutedLoop({
    super.key,
    required this.asset,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.priority = ClipPriority.feature,
    this.autoplay = true,
    this.poster,
  });

  final String asset;
  final BoxFit fit;
  final Alignment alignment;
  final ClipPriority priority;
  final bool autoplay;
  final String? poster;

  @override
  Widget build(BuildContext context) {
    final still = poster ?? stillForLoop(asset);
    final fallback = still == null
        ? const SizedBox.shrink()
        : Image.asset(
            still,
            fit: fit,
            alignment: alignment,
            gaplessPlayback: true,
            errorBuilder: (_, __, ___) => const SizedBox.shrink(),
          );

    // Widget tests have no video platform. The old per-screen controllers
    // skipped opening there; keep that so a login or player test does not
    // leave a pool deadline Timer behind. The still is the fallback.
    final inTest = WidgetsBinding.instance.runtimeType
        .toString()
        .contains('TestWidgetsFlutterBinding');
    if (inTest) return fallback;

    return Stack(
      fit: StackFit.expand,
      children: [
        fallback,
        NwsbVideo(
          asset: asset,
          poster: still,
          fit: fit,
          alignment: alignment,
          priority: priority,
          autoplay: autoplay,
          loop: true,
          showPoster: still != null,
        ),
      ],
    );
  }
}
