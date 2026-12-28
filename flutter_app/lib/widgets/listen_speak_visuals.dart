/// Listening & Speaking visuals from Ribon's reference (Instagram DhDj3aHDZyu):
/// the particle-stippled ear with the chrome earbud for Listening, and the
/// monochrome particle mouth with flowing sound waves for Speaking.
///
/// The other brand's three-blob mark on the earbud is replaced by our own
/// NowssB headphones mark (Logo v4) in [kListenSpeakEarAsset].
///
/// These are additive: the existing practice orb and the Player's own
/// listening / practising hero stay exactly as they are.
library;

import 'dart:math' as math;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

const kListenSpeakEarAsset = 'assets/player/player_hero_ear_prism.jpg';
const kListenSpeakMouthAsset = 'assets/player/player_hero_mouth_prism.jpg';

/// The reference's own flowing sound-wave loop of the mouth visual (the same
/// clip the Player's Practising hero plays), so Speaking moves exactly as shown.
const kListenSpeakMouthVideoAsset = 'assets/player/player_hero_mouth_prism_loop.mp4';

enum ListenSpeakMode { listening, speaking }

/// A dark, rounded card showing the Listening (ear + NowssB earbud) or the
/// Speaking (mouth + sound waves) visual, with a gentle continuous motion:
/// the sound waves flow out of the mouth exactly as in the reference loop
/// while speaking. Crossfades when [mode] flips.
class ListenSpeakVisualCard extends StatefulWidget {
  const ListenSpeakVisualCard({
    super.key,
    required this.mode,
    this.height = 132,
    this.active = true,
    this.animate = true,
    this.framed = true,
  });

  final ListenSpeakMode mode;
  final double height;

  /// When false the motion settles to a calm idle.
  final bool active;
  final bool animate;

  /// False shows the visual edge to edge on the page (no rounded card
  /// border), for use as the full-screen Practice hero.
  final bool framed;

  @override
  State<ListenSpeakVisualCard> createState() => _ListenSpeakVisualCardState();
}

class _ListenSpeakVisualCardState extends State<ListenSpeakVisualCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _loop =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 3200));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(covariant ListenSpeakVisualCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    final run = widget.animate && !MediaQuery.disableAnimationsOf(context);
    if (run && !_loop.isAnimating) {
      _loop.repeat();
    } else if (!run && _loop.isAnimating) {
      _loop.stop();
    }
  }

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final listening = widget.mode == ListenSpeakMode.listening;
    final label = listening ? 'Listening' : 'Speaking';
    return Semantics(
      label: label,
      image: true,
      child: Container(
        key: ValueKey('listen-speak-card-${listening ? 'listening' : 'speaking'}'),
        height: widget.height,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: const Color(0xFF000000),
          borderRadius: BorderRadius.circular(widget.framed ? 24 : 0),
          border: widget.framed ? Border.all(color: const Color(0x1FFFFFFF)) : null,
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 420),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              child: listening
                  ? _ListeningArt(
                      key: const ValueKey('listen-speak-ear'),
                      loop: _loop,
                      active: widget.active,
                    )
                  : _SpeakingArt(
                      key: const ValueKey('listen-speak-mouth'),
                      loop: _loop,
                      active: widget.active,
                    ),
            ),
            Positioned(
              left: 16,
              bottom: 12,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _PulseDot(loop: _loop, active: widget.active),
                  const SizedBox(width: 7),
                  Text(
                    label,
                    key: const ValueKey('listen-speak-label'),
                    style: const TextStyle(
                      color: Color(0xFFF4F4F5),
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 0.1,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Fades the art into the black card on every edge.
class _EdgeFade extends StatelessWidget {
  const _EdgeFade({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (r) => const LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [Color(0x00FFFFFF), Colors.white, Colors.white, Color(0x00FFFFFF)],
        stops: [0.0, 0.14, 0.86, 1.0],
      ).createShader(r),
      child: ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (r) => const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x00FFFFFF), Colors.white, Colors.white, Color(0x00FFFFFF)],
          stops: [0.0, 0.10, 0.80, 1.0],
        ).createShader(r),
        child: child,
      ),
    );
  }
}

class _ListeningArt extends StatelessWidget {
  const _ListeningArt({super.key, required this.loop, required this.active});
  final Animation<double> loop;
  final bool active;

  /// Earbud centre in the square source image (fractions).
  static const Offset _bud = Offset(0.593, 0.491);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final h = c.maxHeight;
      // Show the whole ear with a little black above it, as in the reference.
      final side = h * 1.0;
      final left = c.maxWidth * 0.58 - side * _bud.dx;
      final top = h * 0.035;
      return Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned(
            left: left,
            top: top,
            width: side,
            height: side,
            child: _EdgeFade(
              child: Image.asset(
                kListenSpeakEarAsset,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.high,
                gaplessPlayback: true,
              ),
            ),
          ),
        ],
      );
    });
  }
}

class _SpeakingArt extends StatefulWidget {
  const _SpeakingArt({super.key, required this.loop, required this.active});
  final Animation<double> loop;
  final bool active;

  @override
  State<_SpeakingArt> createState() => _SpeakingArtState();
}

class _SpeakingArtState extends State<_SpeakingArt> {
  VideoPlayerController? _video;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    unawaited(_init());
  }

  Future<void> _init() async {
    VideoPlayerController? c;
    try {
      c = VideoPlayerController.asset(
        kListenSpeakMouthVideoAsset,
        videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
      );
      await c.initialize();
      await c.setVolume(0);
      await c.setLooping(true);
      if (widget.active) await c.play();
      if (!mounted) {
        await c.dispose();
        return;
      }
      setState(() {
        _video = c;
        _ready = true;
      });
    } catch (_) {
      try {
        await c?.dispose();
      } catch (_) {}
    }
  }

  @override
  void didUpdateWidget(covariant _SpeakingArt oldWidget) {
    super.didUpdateWidget(oldWidget);
    final c = _video;
    if (c == null || !_ready) return;
    if (widget.active && !c.value.isPlaying) {
      unawaited(c.play());
    } else if (!widget.active && c.value.isPlaying) {
      unawaited(c.pause());
    }
  }

  @override
  void dispose() {
    _video?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _video;
    final showVideo = _ready && c != null && c.value.isInitialized;
    return LayoutBuilder(builder: (context, box) {
      final h = box.maxHeight;
      final side = h * 1.02;
      final left = box.maxWidth - side * 0.93;
      final top = (h - side) / 2;
      return Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned(
            left: left,
            top: top,
            width: side,
            height: side,
            child: _EdgeFade(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    kListenSpeakMouthAsset,
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.high,
                    gaplessPlayback: true,
                  ),
                  if (showVideo) VideoPlayer(c),
                ],
              ),
            ),
          ),
        ],
      );
    });
  }
}

class _PulseDot extends StatelessWidget {
  const _PulseDot({required this.loop, required this.active});
  final Animation<double> loop;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: loop,
      builder: (_, __) {
        final b = active ? 0.5 + 0.5 * math.sin(loop.value * math.pi * 4) : 0.4;
        return Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: 0.55 + 0.45 * b),
            boxShadow: [
              BoxShadow(
                color: Colors.white.withValues(alpha: 0.35 * b),
                blurRadius: 6,
              ),
            ],
          ),
        );
      },
    );
  }
}
