/// The one background film for the whole app, mounted once under the
/// navigator so it does not restart when a page opens.
library;

import 'package:flutter/material.dart';

import '../media/nwsb_video.dart';
import '../media/video_pool.dart';
import '../theme/tokens.dart';
import '../data/settings.dart';
import '../widgets/app_backdrop.dart';
import '../screens/fashion_v2/trend_v2_kit.dart';

/// While a store word page is open, the app's one background film is
/// hidden and does not play. Released when the page is popped. This does
/// not change Still / Moving ([Settings.fashionPlus]).
class FaintFilmPause {
  FaintFilmPause._();
  static final ValueNotifier<int> _holds = ValueNotifier(0);
  static Listenable get listenable => _holds;
  static bool get paused => _holds.value > 0;
  static void hold() => _holds.value++;
  static void release() {
    if (_holds.value > 0) _holds.value--;
  }

  @visibleForTesting
  static void debugReset() => _holds.value = 0;
}

class FaintFilm extends StatelessWidget {
  const FaintFilm({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: FaintFilmPause.listenable,
      builder: (context, _) {
        if (FaintFilmPause.paused) {
          return const ColoredBox(color: NwsbColors.deep);
        }
        return AnimatedBuilder(
          animation: Settings.instance,
          builder: (context, _) {
            final settings = Settings.instance;
            // NowssB Trending: static editorial picture, no film.
            if (settings.sottoDarkActive) return const ColoredBox(color: Color(0xFF000000));
            if (settings.zenTrendingActive) return const TrendV2Backdrop();
            final still = settings.homeBgImageAsset;
            final reduce =
                MediaQuery.maybeOf(context)?.disableAnimations ?? false;
            final Widget film;
            if (still != null) {
              film =
                  Image.asset(still, fit: BoxFit.cover, gaplessPlayback: true);
            } else if (reduce) {
              film = const AppBackdrop();
            } else {
              film = NwsbVideo(
                asset: settings.homeBgVideoAsset,
                priority: ClipPriority.feature,
                autoplay: true,
                loop: true,
                obeyMotion: true,
                slot: 'faint_film.FaintFilm',
              );
            }
            return Stack(
              fit: StackFit.expand,
              children: [
                const ColoredBox(color: NwsbColors.deep),
                Opacity(
                  opacity: kBgVideoOpacity.clamp(0.08, 0.20),
                  child: film,
                ),
              ],
            );
          },
        );
      },
    );
  }
}
