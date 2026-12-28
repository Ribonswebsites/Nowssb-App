/// Mini player styled dot-to-dot from Instagram DWmR_wUAvmN: a vertical
/// frosted glass frame holding the stacked photo cards, the front card the
/// moss-and-rock loop, with the small glass plus beside the top corner.
/// The NowssB orb sits on the front card as the play/pause control.
library;

import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../data/playback_session.dart';
import '../screens/ultra/ultra_nav.dart' show OrbLoopVideo;
import 'nwsb_icon.dart';

const String kMossMiniVideo = 'assets/mini_player/moss_mini_loop.mp4';
const String kMossMiniPoster = 'assets/mini_player/moss_mini_loop.jpg';
const String kMossMiniStack = 'assets/mini_player/moss_mini_stack.png';

/// Reference proportions: the glass stack is about 98 x 154, the plus 22.
const double kMossMiniWidth = 58;
const double kMossMiniHeight = 78;

class MiniPlayerPill extends StatelessWidget {
  const MiniPlayerPill({
    super.key,
    required this.onOpen,
    this.onPlayPause,
    this.onDismiss,
    this.showLoader = true,
  });

  final VoidCallback onOpen;
  final VoidCallback? onPlayPause;
  final VoidCallback? onDismiss;

  /// Kept for callers. The orb play control is always shown on the stack.
  final bool showLoader;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: PlaybackSession.instance,
      builder: (context, _) {
        final session = PlaybackSession.instance;
        if (!session.showPill) return const SizedBox.shrink();
        final title = session.word?.word ?? session.title;
        final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
        return Semantics(
          label: title,
          button: true,
          child: Material(
            color: Colors.transparent,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  key: const ValueKey('mini-player-stack'),
                  onTap: onOpen,
                  onLongPress: onDismiss ?? () => PlaybackSession.instance.dismiss(),
                  child: SizedBox(
                    width: kMossMiniWidth,
                    height: kMossMiniHeight,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        // Frosted glass frame around the stacked cards.
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                color: const Color(0x66D5D8DE),
                                border: Border.all(
                                  color: const Color(0x99F4F6F8),
                                  width: 1.2,
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x33000000),
                                    blurRadius: 16,
                                    offset: Offset(0, 6),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(2.5),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(13),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                Image.asset(
                                  kMossMiniStack,
                                  fit: BoxFit.cover,
                                  gaplessPlayback: true,
                                  errorBuilder: (_, __, ___) => Image.asset(
                                    kMossMiniPoster,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                if (!still)
                                  const OrbLoopVideo(
                                    key: ValueKey(kMossMiniVideo),
                                    asset: kMossMiniVideo,
                                  ),
                              ],
                            ),
                          ),
                        ),
                        // NowssB orb: play / pause, bottom of the front card.
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 5,
                          child: Center(
                            child: GestureDetector(
                              key: const ValueKey('mini-player-orb-play'),
                              onTap: onPlayPause ??
                                  () => PlaybackSession.instance.togglePlay(),
                              child: SizedBox(
                                width: 20,
                                height: 20,
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    MarkOrb(
                                      mark: NwsbMarks.word,
                                      seed: title,
                                      size: 20,
                                    ),
                                    Icon(
                                      session.playing
                                          ? Icons.pause_rounded
                                          : Icons.play_arrow_rounded,
                                      size: 12,
                                      color: Colors.white,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 3),
                GestureDetector(
                  key: const ValueKey('mini-player-plus'),
                  onTap: onOpen,
                  child: Container(
                    width: 16,
                    height: 16,
                    margin: const EdgeInsets.only(top: 2),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0x55E6E8EC),
                      border: Border.all(color: const Color(0x66FFFFFF)),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.add_rounded,
                      size: 11,
                      color: Color(0xFF5C616A),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
