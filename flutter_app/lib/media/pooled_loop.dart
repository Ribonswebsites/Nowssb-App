/// A muted looping clip that goes through [VideoPool].
///
/// Several screens used to open their own [VideoPlayerController]s. Those
/// players sat outside the pool, so a login page or a player orb could hold
/// extra hardware decoders the ceiling never counted. This widget is the
/// shared replacement: same picture, pool-owned decoder.
library;

import 'package:flutter/material.dart';

import 'nwsb_video.dart';
import 'video_pool.dart';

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
    // Widget tests have no video platform. The old per-screen controllers
    // skipped opening there; keep that so a login or player test does not
    // leave a pool deadline Timer behind.
    final inTest = WidgetsBinding.instance.runtimeType
        .toString()
        .contains('TestWidgetsFlutterBinding');
    if (inTest) return const SizedBox.shrink();
    return NwsbVideo(
      asset: asset,
      poster: poster,
      fit: fit,
      alignment: alignment,
      priority: priority,
      autoplay: autoplay,
      loop: true,
      showPoster: poster != null,
    );
  }
}
