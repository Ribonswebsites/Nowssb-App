// Player UI rebuilt dot-to-dot from Ribon's reference (Instagram DhDj3aHDZyu,
// slide 2 — the "Find Your Normal Voice" screen): a black canvas, the generated
// particle-stippled ear & chrome earbud hero image, a large white two-line
// title, a frosted dark glass quote pill with a pink glow on its left edge and
// a soft blue glow on its right, and a bottom row of "Listening… / value",
// a looping iridescent video orb (with matching still fallback) and "Learned / %".
// Top bar: white round back button, centre page dashes (• ▬ •) and "Skip".
import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../data/word_voice.dart';
import '../features/stage_practice/akshara_karaoke.dart';
import 'player_dycp_kit.dart' show PrismLoopVideo;
import 'sotto/sotto_kit.dart' show LiquidGlassSurface;

// Dec 28: luminous dark rainbow-prism 3D heroes (generated loops + stills).
const kPlayerHeroAsset = 'assets/player/player_hero_ear_prism.jpg';
const kPlayerHeroVideoAsset = 'assets/player/player_hero_ear_prism_loop.mp4';
const kPlayerHeroMouthAsset = 'assets/player/player_hero_mouth_prism.jpg';
const kPlayerHeroMouthVideoAsset = 'assets/player/player_hero_mouth_prism_loop.mp4';
const kPlayerOrbStillAsset = 'assets/player/player_orb_still.jpg';
const kPlayerOrbVideoAsset = 'assets/player/player_orb_loop.mp4';

const kSottoInk = Color(0xFFF4F4F5);
const kSottoGrey = Color(0xFF8E8E93);

/// Top bar: white round back button (left), the stage dashes (centre), "Skip".
class SottoTopBar extends StatelessWidget {
  const SottoTopBar({
    super.key,
    required this.onBack,
    required this.onSkip,
    required this.onStages,
    required this.stages,
    required this.current,
    this.comingSoon = const [],
    this.queueLength = 1,
    this.queueIndex = 0,
  });
  final VoidCallback onBack;
  final VoidCallback onSkip;
  final VoidCallback onStages;
  final List<int> stages;
  final List<int> comingSoon;
  final int? current;
  final int queueLength;
  final int queueIndex;

  @override
  Widget build(BuildContext context) {
    final all = {...stages, ...comingSoon}.toList()..sort();
    Widget dash(Key key, bool on, {bool dim = false}) => AnimatedContainer(
          key: key,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          width: on ? 24 : 4,
          height: on ? 3.5 : 4,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            color: on ? kSottoInk : (dim ? const Color(0x26FFFFFF) : const Color(0x73FFFFFF)),
            borderRadius: BorderRadius.circular(99),
          ),
        );
    final Widget dashes;
    if (all.isNotEmpty) {
      dashes = Semantics(
        button: true,
        label: 'Stage ${current ?? all.first} of ${all.length}',
        child: GestureDetector(
          key: const ValueKey('player-stages-chip'),
          behavior: HitTestBehavior.opaque,
          onTap: onStages,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final n in all)
                  dash(ValueKey('player-stage-badge-$n'), n == current,
                      dim: comingSoon.contains(n) && !stages.contains(n)),
              ],
            ),
          ),
        ),
      );
    } else {
      final n = queueLength.clamp(1, 5);
      final at = queueLength <= 5 ? queueIndex : (queueIndex * 5 ~/ queueLength);
      dashes = Padding(
        key: const ValueKey('player-queue-dashes'),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [for (var i = 0; i < math.max(3, n); i++) dash(ValueKey('player-queue-dash-$i'), i == at.clamp(0, math.max(3, n) - 1))],
        ),
      );
    }
    return SizedBox(
      height: 56,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Semantics(
              button: true,
              label: 'Back',
              child: GestureDetector(
                key: const ValueKey('player-back'),
                onTap: onBack,
                child: Container(
                  width: 46,
                  height: 46,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [BoxShadow(color: Color(0x33000000), blurRadius: 10, offset: Offset(0, 4))],
                  ),
                  child: const Icon(Icons.west_rounded, size: 13, color: Color(0xFF0A0A0C)),
                ),
              ),
            ),
          ),
          dashes,
          Align(
            alignment: Alignment.centerRight,
            child: Semantics(
              button: true,
              label: 'Skip',
              child: GestureDetector(
                key: const ValueKey('player-skip'),
                behavior: HitTestBehavior.opaque,
                onTap: onSkip,
                child: const Padding(
                  padding: EdgeInsets.fromLTRB(14, 12, 4, 12),
                  child: Text('Skip',
                      style: TextStyle(color: kSottoInk, fontSize: 13, fontWeight: FontWeight.w400, letterSpacing: .1)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The dotted-mesh field with the metallic earbud orb at its heart. A plain
/// "Stage n" sits inside it (top left) for teacher-recorded words.

/// Centrepiece visual: generated particle-stippled ear + pointing finger +
/// chrome metallic earbud on pure #000000 black, with a soft edge vignette so
/// it melts seamlessly into the black canvas and a replay tap target over the
/// earbud.
class SottoVisual extends StatelessWidget {
  const SottoVisual({
    super.key,
    required this.playing,
    required this.onOrb,
    this.isSpeakingStage = false,
    this.stage,
    this.caption,
    this.fill = false,
  });

  /// Fill the box it is given (the first screen's free height) instead of
  /// keeping its own aspect ratio.
  final bool fill;
  final bool playing;
  final VoidCallback onOrb;
  /// True when practising / speaking / recording (Stage 2+ or Practice Lab);
  /// false when listening (Stage 1). Smoothly crossfades ear <-> mouth hero.
  final bool isSpeakingStage;
  final int? stage;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final body = LayoutBuilder(builder: (context, c) {
      final w = c.maxWidth;
      final h = c.maxHeight;
      final side = math.min(w, h);
      final imgLeft = (w - side) / 2;
      final imgTop = (h - side) / 2;
      final orb = side * .26;
      return Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (r) => const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x00FFFFFF),
                  Colors.white,
                  Colors.white,
                  Color(0x00FFFFFF),
                ],
                stops: [0.0, 0.06, 0.84, 1.0],
              ).createShader(r),
              child: ShaderMask(
                blendMode: BlendMode.dstIn,
                shaderCallback: (r) => const RadialGradient(
                  center: Alignment.center,
                  radius: .74,
                  colors: [Colors.white, Colors.white, Color(0x00FFFFFF)],
                  stops: [0.0, 0.80, 1.0],
                ).createShader(r),
                child: AnimatedSwitcher(
                  key: const ValueKey('player-dot-field'),
                  duration: const Duration(milliseconds: 420),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  child: isSpeakingStage
                      ? const PrismLoopVideo(
                          key: ValueKey('hero-mouth'),
                          asset: kPlayerHeroMouthVideoAsset,
                          still: kPlayerHeroMouthAsset,
                        )
                      : const PrismLoopVideo(
                          key: ValueKey('hero-ear'),
                          asset: kPlayerHeroVideoAsset,
                          still: kPlayerHeroAsset,
                        ),
                ),
              ),
            ),
          ),
          // Transparent hit target aligned over the chrome orb in the hero
          // image so tapping the orb still replays the word.
          Positioned(
            left: imgLeft + side * (isSpeakingStage ? .30 : .55) - orb / 2,
            top: imgTop + side * (isSpeakingStage ? .48 : .50) - orb / 2,
            child: Semantics(
              button: true,
              label: 'Replay',
              child: GestureDetector(
                key: const ValueKey('player-earbud-orb'),
                behavior: HitTestBehavior.opaque,
                onTap: onOrb,
                child: SizedBox(width: orb, height: orb),
              ),
            ),
          ),
          if (stage != null)
            Positioned(
              left: 2,
              top: 4,
              child: Opacity(
                opacity: 0,
                child: Text(
                  'Stage $stage',
                  key: const ValueKey('player-artwork-stage'),
                  style: const TextStyle(
                    color: kSottoGrey,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    height: 1.2,
                  ),
                ),
              ),
            ),
          if (caption != null)
            Positioned(
              left: 12,
              right: 12,
              bottom: 6,
              child: Text(
                caption!,
                key: const ValueKey('player-ritual-caption'),
                textAlign: TextAlign.center,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: kSottoInk,
                  fontSize: 17,
                  height: 1.3,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
        ],
      );
    });
    return KeyedSubtree(
      key: const ValueKey('player-artwork'),
      child: fill
          ? SizedBox.expand(child: body)
          : AspectRatio(aspectRatio: .96, child: body),
    );
  }
}

/// Circular 70x70 iridescent play orb: plays the seamlessly looping muted MP4
/// video at runtime (mixing with audio so it never interrupts voice playback),
/// with the matching high-res still poster underneath while loading or in
/// headless widget tests.
class SottoIridescent extends StatefulWidget {
  const SottoIridescent({
    super.key,
    required this.size,
    this.glyph = true,
    this.live = false,
  });

  final double size;
  final bool glyph;
  final bool live;

  @override
  State<SottoIridescent> createState() => _SottoIridescentState();
}

class _SottoIridescentState extends State<SottoIridescent> {
  VideoPlayerController? _controller;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    unawaited(_initVideo());
  }

  Future<void> _initVideo() async {
    VideoPlayerController? c;
    try {
      c = VideoPlayerController.asset(
        kPlayerOrbVideoAsset,
        videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
      );
      _controller = c;
      await c.initialize();
      if (!mounted) {
        await c.dispose();
        if (identical(_controller, c)) _controller = null;
        return;
      }
      await c.setLooping(true);
      await c.setVolume(0);
      await c.play();
      if (mounted) {
        setState(() => _ready = true);
      }
    } catch (_) {
      if (c != null) {
        try {
          await c.dispose();
        } catch (_) {}
        if (identical(_controller, c)) _controller = null;
      }
      if (mounted && _ready) {
        setState(() => _ready = false);
      }
    }
  }

  @override
  void dispose() {
    final c = _controller;
    _controller = null;
    if (c != null) {
      unawaited(c.dispose());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    final ctrl = _controller;
    final showVideo = _ready && ctrl != null && ctrl.value.isInitialized;
    final videoW =
        showVideo && ctrl.value.size.width > 0 ? ctrl.value.size.width : size;
    final videoH =
        showVideo && ctrl.value.size.height > 0 ? ctrl.value.size.height : size;

    // Both the still poster and looping MP4 frame the glowing glass orb at
    // ~61% of the square canvas (centred slightly above mid-y), so scaling by
    // 1.62 fills the circular ClipOval cleanly edge-to-edge.
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          ClipOval(
            child: ColoredBox(
              color: Colors.black,
              child: Transform.translate(
                offset: Offset(0, size * 0.032),
                child: Transform.scale(
                  scale: 1.62,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(
                        kPlayerOrbStillAsset,
                        key: const ValueKey('player-orb-still'),
                        fit: BoxFit.cover,
                        filterQuality: FilterQuality.high,
                      ),
                      if (showVideo)
                        FittedBox(
                          fit: BoxFit.cover,
                          child: SizedBox(
                            width: videoW,
                            height: videoH,
                            child: VideoPlayer(ctrl),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: const Color(0x3DFFFFFF),
                  width: 1.0,
                ),
              ),
              child: SizedBox(width: size, height: size),
            ),
          ),
          if (widget.glyph)
            AnimatedOpacity(
              opacity: widget.live ? 1 : .9,
              duration: const Duration(milliseconds: 250),
              child: CustomPaint(
                size: Size(size * .36, size * .36),
                painter: SottoWaveGlyphPainter(live: widget.live),
              ),
            ),
        ],
      ),
    );
  }
}

/// White voice-spike glyph: a flat line with sharp peaks in the middle.
class SottoWaveGlyphPainter extends CustomPainter {
  const SottoWaveGlyphPainter({this.live = false});
  final bool live;

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height, mid = h / 2;
    final p = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.6, w * .075)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    // Flat line, then mirrored spikes peaking in the middle (the reference's
    // white voice glyph).
    const bars = [.18, .5, 1.0, .62, .28];
    final gap = w * .62 / (bars.length - 1);
    final x0 = w * .19;
    final glow = Paint()
      ..color = const Color(0x8CFFFFFF)
      ..strokeWidth = p.strokeWidth * 2.2
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
    for (final paint in [glow, p]) {
      canvas.drawLine(Offset(0, mid), Offset(x0, mid), paint);
      canvas.drawLine(Offset(x0 + gap * (bars.length - 1), mid), Offset(w, mid), paint);
      for (var i = 0; i < bars.length; i++) {
        final x = x0 + gap * i;
        final half = h * .5 * bars[i];
        canvas.drawLine(Offset(x, mid - half), Offset(x, mid + half), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant SottoWaveGlyphPainter oldDelegate) => oldDelegate.live != live;
}

/// The frosted dark glass quote pill: pink glow on the left edge, soft blue
/// on the right. Shows the stage's Devanagari lighting up while it plays,
/// else a quote: the Devanagari in white, its meaning in grey.
class SottoQuotePill extends StatelessWidget {
  const SottoQuotePill({
    super.key,
    required this.lead,
    this.rest = '',
    this.karaokeDeva,
    this.karaokeTimes,
    this.onTap,
  });
  final String lead;
  final String rest;
  final String? karaokeDeva;
  final List<List<double>>? karaokeTimes;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    Widget quote() => Text.rich(
          TextSpan(children: [
            TextSpan(text: '\u201C$lead', style: const TextStyle(color: kSottoInk)),
            if (rest.isNotEmpty) TextSpan(text: ' — $rest', style: const TextStyle(color: Color(0xFFA9A9B2))),
            const TextSpan(text: '\u201D', style: TextStyle(color: kSottoInk)),
          ]),
          key: const ValueKey('player-quote-text'),
          maxLines: 2,
          textAlign: TextAlign.center,
          overflow: TextOverflow.ellipsis,
          textHeightBehavior: const TextHeightBehavior(leadingDistribution: TextLeadingDistribution.even),
          style: const TextStyle(
            fontSize: 17.5,
            fontWeight: FontWeight.w500,
            height: 1.3,
            letterSpacing: -.1,
            fontFamilyFallback: ['Noto Sans Devanagari'],
          ),
        );
    final k = karaokeDeva;
    final body = k == null
        ? quote()
        : ValueListenableBuilder<Duration?>(
            valueListenable: WordVoice.instance.position,
            builder: (_, pos, __) => pos == null
                ? quote()
                : Container(
                    key: const ValueKey('player-karaoke-pill'),
                    width: double.infinity,
                    alignment: Alignment.center,
                    // Devanagari sits high in its line box: more room above
                    // than below puts the ink dead-centre (Ribon, Dec 18).
                    padding: const EdgeInsets.fromLTRB(18, 8, 18, 3),
                    child: DefaultTextHeightBehavior(
                      textHeightBehavior: const TextHeightBehavior(leadingDistribution: TextLeadingDistribution.even),
                      child: AksharaKaraoke(deva: k, times: karaokeTimes ?? const [], size: 22),
                    ),
                  ),
          );
    return GestureDetector(
      key: const ValueKey('player-quote-pill'),
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Stack(
          children: [
            Positioned.fill(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [Color(0xD10B0B0D), Color(0xD10B0B0D), Color(0xD10B0B0D), Color(0xD10B0B0D)],
                      stops: [0, .22, .75, 1],
                    ),
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: ImageFiltered(
                  imageFilter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                  child: CustomPaint(painter: _PillGlowPainter()),
                ),
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(color: const Color(0x33FFFFFF), width: .8),
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x1AFFFFFF), Color(0x00FFFFFF), Color(0x0FFFFFFF)],
                    ),
                  ),
                ),
              ),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 80),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 14, 22, 14),
                child: SizedBox(height: 52, child: Center(child: body)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PillGlowPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final h = s.height;
    final p = Paint();
    p.color = const Color(0xFFFF4A5C);
    canvas.drawOval(Rect.fromCenter(center: Offset(h * .05, h * .55), width: h * .45, height: h * .75), p);
    p.color = const Color(0x66B04A8C);
    canvas.drawOval(Rect.fromCenter(center: Offset(h * .45, h * .78), width: h * .7, height: h * .35), p);
    p.color = const Color(0x8C9FB4FF);
    canvas.drawOval(Rect.fromCenter(center: Offset(s.width - h * .1, h * .45), width: h * .55, height: h * .55), p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// The bottom row: "Listening… / elapsed" (left), the iridescent play orb
/// (centre) and "Learned / %" (right).
class SottoBottomRow extends StatelessWidget {
  const SottoBottomRow({
    super.key,
    required this.playing,
    required this.onPlay,
    required this.learnedPercent,
  });
  final bool playing;
  final VoidCallback onPlay;
  final int learnedPercent;

  static String _clock(Duration? d) {
    final s = (d ?? Duration.zero).inSeconds;
    return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    const label = TextStyle(color: kSottoGrey, fontSize: 12.5, fontWeight: FontWeight.w400, height: 1.25);
    const value = TextStyle(color: kSottoInk, fontSize: 14.5, fontWeight: FontWeight.w400, height: 1.3);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: SizedBox(
      height: 84,
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(playing ? 'Listening\u2026' : 'Paused', key: const ValueKey('player-listening-label'), style: label),
                ValueListenableBuilder<Duration?>(
                  valueListenable: WordVoice.instance.position,
                  builder: (_, pos, __) => Text(_clock(pos), key: const ValueKey('player-elapsed'), style: value),
                ),
              ],
            ),
          ),
          Semantics(
            button: true,
            label: playing ? 'Pause' : 'Play',
            child: GestureDetector(
              key: const ValueKey('player-orb-play'),
              onTap: onPlay,
              child: AnimatedScale(
                scale: playing ? 1.0 : .94,
                duration: const Duration(milliseconds: 260),
                child: Container(
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [BoxShadow(color: Color(0x405AA7EC), blurRadius: 24, spreadRadius: 1)],
                  ),
                  child: SottoIridescent(size: 70, live: playing),
                ),
              ),
            ),
          ),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Text('Learned', style: label),
                Text('$learnedPercent%', key: const ValueKey('player-learned'), style: value),
              ],
            ),
          ),
        ],
      ),
    ),
    );
  }
}



class _MouthHeroVideo extends StatefulWidget {
  const _MouthHeroVideo({super.key});

  @override
  State<_MouthHeroVideo> createState() => _MouthHeroVideoState();
}

class _MouthHeroVideoState extends State<_MouthHeroVideo> {
  VideoPlayerController? _controller;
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
        kPlayerHeroMouthVideoAsset,
        videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
      );
      await c.initialize();
      await c.setVolume(0);
      await c.setLooping(true);
      await c.play();
      if (!mounted) {
        await c.dispose();
        return;
      }
      setState(() {
        _controller = c;
        _ready = true;
      });
    } catch (_) {
      try {
        await c?.dispose();
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    return Stack(
      fit: StackFit.expand,
      alignment: Alignment.center,
      children: [
        Image.asset(
          kPlayerHeroMouthAsset,
          fit: BoxFit.contain,
          alignment: Alignment.center,
          filterQuality: FilterQuality.high,
        ),
        if (_ready && c != null && c.value.isInitialized)
          Center(
            child: AspectRatio(
              aspectRatio: c.value.aspectRatio > 0 ? c.value.aspectRatio : 1.0,
              child: VideoPlayer(c),
            ),
          ),
      ],
    );
  }
}

class SottoModePill extends StatelessWidget {
  const SottoModePill({
    super.key,
    required this.isPractising,
    required this.onSelectPractising,
  });

  final bool isPractising;
  final ValueChanged<bool> onSelectPractising;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: LiquidGlassSurface(
        key: const ValueKey('player-mode-pill'),
        radius: 999,
        blur: 28,
        tint: const Color(0x66121418),
        sheenOpacity: 0.16,
        padding: const EdgeInsets.all(4),
        child: IntrinsicWidth(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _ModeSegment(
                key: const ValueKey('player-mode-listening'),
                icon: Icons.hearing_rounded,
                label: 'Listening',
                active: !isPractising,
                onTap: () => onSelectPractising(false),
              ),
              const SizedBox(width: 4),
              _ModeSegment(
                key: const ValueKey('player-mode-practising'),
                icon: Icons.record_voice_over_rounded,
                label: 'Practising',
                active: isPractising,
                onTap: () => onSelectPractising(true),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModeSegment extends StatelessWidget {
  const _ModeSegment({
    super.key,
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: active,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: active ? const Color(0x2EFFFFFF) : Colors.transparent,
            border: active
                ? Border.all(color: const Color(0x5EFFFFFF), width: 1.0)
                : null,
            boxShadow: active
                ? const [
                    BoxShadow(
                      color: Color(0x28FFFFFF),
                      blurRadius: 10,
                      spreadRadius: -2,
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 14,
                color: active ? Colors.white : const Color(0x99FFFFFF),
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: active ? Colors.white : const Color(0x99FFFFFF),
                  fontSize: 12.5,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                  letterSpacing: -0.1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
