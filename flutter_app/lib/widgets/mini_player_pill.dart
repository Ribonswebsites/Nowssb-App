/// Mini player styled dot-to-dot from Instagram DWmR_wUAvmN: a vertical
/// frosted glass frame holding the stacked photo cards, the front card the
/// moss-and-rock loop, with the small glass plus beside the top corner.
/// The NowssB orb sits on the front card as the play/pause control.
library;

import 'dart:math' as math;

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
    this.moss = false,
  });

  final VoidCallback onOpen;
  final VoidCallback? onPlayPause;
  final VoidCallback? onDismiss;

  /// Kept for callers. The orb play control is always shown on the stack.
  final bool showLoader;

  /// Tablets keep the compact moss stack in the corner. Phones show the
  /// horizontal warm orange playback bar (Ribon, Dec 28).
  final bool moss;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: PlaybackSession.instance,
      builder: (context, _) {
        final session = PlaybackSession.instance;
        if (!session.showPill) return const SizedBox.shrink();
        final title = session.word?.word ?? session.title;
        final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
        if (!moss) {
          return MiniPlayerBar(
            title: title.trim().isEmpty ? 'NowssB' : title.trim(),
            playing: session.playing,
            onOpen: onOpen,
            onPlayPause:
                onPlayPause ?? () => PlaybackSession.instance.togglePlay(),
            onDismiss: onDismiss ?? () => PlaybackSession.instance.dismiss(),
          );
        }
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

/// Height of the collapsed phone playback bar; matches the expanded tile's
/// bottom bar so the tile grows in place from the exact same rect.
const double kMiniPlayerBarHeight = 64;

/// Collapsed phone mini player: the warm orange-coral glass bar from the
/// bottom of the expanded ANANDA card. White play/pause circle, word title
/// with a live mini equalizer while playing, Expand and Close.
class MiniPlayerBar extends StatelessWidget {
  const MiniPlayerBar({
    super.key,
    required this.title,
    required this.playing,
    required this.onOpen,
    required this.onPlayPause,
    required this.onDismiss,
  });

  final String title;
  final bool playing;
  final VoidCallback onOpen;
  final VoidCallback onPlayPause;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    const radius = 22.0;
    return Semantics(
      label: title,
      button: true,
      child: GestureDetector(
        // Kept as 'mini-player-stack' so existing callers/tests that tap the
        // mini player body still open the expanded card.
        key: const ValueKey('mini-player-stack'),
        behavior: HitTestBehavior.opaque,
        onTap: onOpen,
        child: SizedBox(
          key: const ValueKey('mini-player-bar'),
          height: kMiniPlayerBarHeight,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x40C2410C),
                  blurRadius: 22,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(radius),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(radius),
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xF2E2562A),
                        Color(0xF2D9471E),
                        Color(0xF2C93D17),
                      ],
                    ),
                    border: Border.all(color: const Color(0x59FFFFFF)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                    child: Row(
                      children: [
                        _BarCircle(
                          key: const ValueKey('mini-player-bar-play'),
                          size: 44,
                          white: true,
                          icon: playing
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          iconSize: 24,
                          semantic: playing ? 'Pause' : 'Play',
                          onTap: onPlayPause,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                key: const ValueKey('mini-player-bar-title'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.2,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Row(
                                children: [
                                  MiniEqualizer(
                                    key: const ValueKey('mini-player-bar-eq'),
                                    playing: playing,
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      playing
                                          ? 'Playing · NowssB'
                                          : 'Paused · NowssB',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Color(0xCCFFFFFF),
                                        fontSize: 10,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        _BarCircle(
                          key: const ValueKey('mini-player-bar-expand'),
                          size: 38,
                          icon: Icons.open_in_full_rounded,
                          iconSize: 16,
                          semantic: 'Expand',
                          onTap: onOpen,
                        ),
                        const SizedBox(width: 6),
                        _BarCircle(
                          key: const ValueKey('mini-player-bar-close'),
                          size: 38,
                          icon: Icons.close_rounded,
                          iconSize: 18,
                          semantic: 'Close player',
                          onTap: onDismiss,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BarCircle extends StatelessWidget {
  const _BarCircle({
    super.key,
    required this.size,
    required this.icon,
    required this.onTap,
    required this.semantic,
    this.iconSize = 22,
    this.white = false,
  });

  final double size;
  final IconData icon;
  final VoidCallback onTap;
  final String semantic;
  final double iconSize;
  final bool white;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semantic,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: white ? Colors.white : null,
            border: Border.all(
              color: white ? Colors.white : const Color(0x66FFFFFF),
            ),
            gradient: white
                ? null
                : const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0x4DFFFFFF), Color(0x14FFFFFF)],
                  ),
          ),
          child: Icon(
            icon,
            size: iconSize,
            color: white ? const Color(0xFF111111) : Colors.white,
          ),
        ),
      ),
    );
  }
}

/// Small live equalizer: bars dance while [playing], settle to a calm low
/// row when paused. Motion stays on while audio plays even in Still mode
/// (Still only stops background videos).
class MiniEqualizer extends StatefulWidget {
  const MiniEqualizer({
    super.key,
    required this.playing,
    this.bars = 4,
    this.height = 16,
    this.color = Colors.white,
  });

  final bool playing;
  final int bars;
  final double height;
  final Color color;

  @override
  State<MiniEqualizer> createState() => _MiniEqualizerState();
}

class _MiniEqualizerState extends State<MiniEqualizer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat();
  double _amp = 0;

  @override
  void initState() {
    super.initState();
    _amp = widget.playing ? 1 : 0;
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final target = widget.playing ? 1.0 : 0.0;
    return SizedBox(
      width: widget.bars * 5.5 - 2,
      height: widget.height,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          // Ease the amplitude toward the target each frame so pausing
          // settles gently instead of freezing mid-bounce.
          _amp += (target - _amp) * 0.12;
          if ((_amp - target).abs() < 0.01) _amp = target;
          final phase = _c.value * math.pi * 2;
          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              for (var i = 0; i < widget.bars; i++) ...[
                if (i > 0) const SizedBox(width: 2),
                Builder(builder: (_) {
                  // Full 0..1 swing so the bars clearly rise and fall.
                  final wave = 0.5 +
                      0.45 *
                          math.sin(phase * (1 + (i % 3) * 0.5) + i * 1.7) +
                      0.05 * math.cos(phase * 2 + i);
                  // While playing every bar stays clearly tall (never dots).
                  final lively = 0.45 + 0.55 * wave.clamp(0.0, 1.0);
                  final h = widget.height *
                      (0.16 + (0.84 * lively - 0.0) * _amp);
                  return Container(
                    width: 3.5,
                    height: h.clamp(2.5, widget.height),
                    decoration: BoxDecoration(
                      color: widget.color.withValues(alpha: 0.75 + 0.25 * _amp),
                      borderRadius: BorderRadius.circular(1.5),
                    ),
                  );
                }),
              ],
            ],
          );
        },
      ),
    );
  }
}
