/// The background behind the dark home and the pages that share its film.
///
/// The chosen home background (Settings → Zen Plus → Home background) is
/// shown here: the original purple waves by default, or the same waves in
/// red or white, or a still picture of the waves. A chosen film plays while
/// motion is Moving and holds its own first frame in Still.
library;

import 'package:flutter/material.dart';

import '../data/settings.dart';
import '../media/nwsb_video.dart';
import '../media/video_pool.dart';
import '../theme/tokens.dart';
import '../screens/fashion_v2/trend_v2_kit.dart';

class AppBackdrop extends StatelessWidget {
  const AppBackdrop({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Settings.instance,
      builder: (_, __) {
        final s = Settings.instance;
        // NowssB Trending: a static editorial picture, never a film.
        if (s.sottoDarkActive) return const ColoredBox(color: Color(0xFF000000));
        if (s.zenTrendingActive) return const TrendV2Backdrop();
        final still = s.homeBgImageAsset;
        return Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: NwsbColors.deep),
            if (still != null)
              Image.asset(
                still,
                fit: BoxFit.cover,
                alignment: Alignment.center,
                gaplessPlayback: true,
                errorBuilder: (_, __, ___) =>
                    const ColoredBox(color: NwsbColors.deep),
              )
            else
              NwsbVideo(
                asset: s.homeBgVideoAsset,
                priority: ClipPriority.feature,
                autoplay: true,
                loop: true,
                obeyMotion: true,
                slot: 'app_backdrop.AppBackdrop',
              ),
          ],
        );
      },
    );
  }
}
