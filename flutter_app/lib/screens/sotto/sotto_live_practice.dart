/// Sotto Live Practice / Listening Screen — rebuilt dot-for-dot to Instagram
/// Dg71f7ECDBV (slide 4 & full phone view): pure-black canvas with bottom
/// royal-blue ambient wash, dark-glass back button, session header, real-time
/// dot-matrix mic telemetry (zero fake numbers), seamless looping amber/blue/
/// aqua atmospheric glass orb with 360-degree radial tick dial and live
/// mic-reactive equalizer bars, two-tone prompt, and rose-glow glass pill.
library;

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:video_player/video_player.dart';

import '../../data/app_haptics.dart';
import '../../data/word_voice.dart';
import '../../features/stage_practice/akshara_karaoke.dart';
import '../../features/stage_practice/stage_mic.dart';
import '../../features/stage_practice/stage_pack.dart';
import 'sotto_kit.dart';

const kSottoListeningOrbVideoAsset =
    'assets/player/sotto_listening_orb_loop.mp4';
const kSottoListeningOrbStillAsset =
    'assets/player/sotto_listening_orb_still.jpg';

class SottoLivePracticeScreen extends StatefulWidget {
  const SottoLivePracticeScreen({
    super.key,
    this.wordTitle,
    this.stageLabel,
    this.deva,
    this.stage,
    this.fallbackDeva = '',
    this.onOpenPlayer,
    this.onBack,
    this.bottomInset = 0,
    this.mic,
  });

  final String? wordTitle;
  final String? stageLabel;
  final String? deva;
  final PackStage? stage;
  final String fallbackDeva;
  final VoidCallback? onOpenPlayer;

  /// Inside the Player's tab suite, Back returns to the Player tab.
  final VoidCallback? onBack;
  final double bottomInset;

  /// Optional microphone override (for deterministic tests). Defaults to the
  /// real shared [RecordStageMic.shared] on iOS and Android.
  final StageMic? mic;

  @override
  State<SottoLivePracticeScreen> createState() =>
      _SottoLivePracticeScreenState();
}

class _SottoLivePracticeScreenState extends State<SottoLivePracticeScreen>
    with SingleTickerProviderStateMixin {
  VideoPlayerController? _orbVideo;
  bool _videoReady = false;

  bool _listening = false;
  bool _openingMic = false;
  bool _holdActive = false;

  /// Real microphone level in dB SPL estimate (null until real mic samples
  /// arrive — never a fabricated placeholder number).
  int? _liveSplDb;

  /// Highest real microphone level measured in this session (null until
  /// measured).
  int? _peakSplDb;

  /// Smoothed normalized mic amplitude (0.0 .. 1.0) driving the orb bars &
  /// subtle breathing scale.
  double _levelNorm = 0.0;

  /// Real elapsed listening duration in seconds.
  int _elapsedSec = 0;
  Timer? _elapsedTimer;
  int _sessionGen = 0;

  late final AnimationController _breath = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );

  StageMic get _mic => widget.mic ?? RecordStageMic.shared;

  @override
  void initState() {
    super.initState();
    unawaited(_initOrbVideo());
  }

  Future<void> _initOrbVideo() async {
    VideoPlayerController? c;
    try {
      c = VideoPlayerController.asset(
        kSottoListeningOrbVideoAsset,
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
        _orbVideo = c;
        _videoReady = true;
      });
    } catch (_) {
      try {
        await c?.dispose();
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    _sessionGen++;
    _elapsedTimer?.cancel();
    if (_listening || _openingMic) {
      unawaited(_mic.cancel().then((_) {}, onError: (_) {}));
    }
    _breath.dispose();
    _orbVideo?.dispose();
    super.dispose();
  }

  Future<void> _startListening({bool fromHold = false}) async {
    if (_listening || _openingMic) return;
    final gen = ++_sessionGen;
    AppHaptics.selection();
    setState(() {
      _openingMic = true;
      _holdActive = fromHold;
      _elapsedSec = 0;
      _liveSplDb = null;
      _levelNorm = 0.0;
    });
    _breath.repeat(reverse: true);

    // Stop any word playback so it never bleeds into the live microphone.
    unawaited(WordVoice.instance.stop().then((_) {}, onError: (_) {}));

    try {
      final permitted = await _mic.hasPermission();
      if (!mounted || gen != _sessionGen) return;
      if (!permitted) {
        _breath.stop();
        setState(() {
          _openingMic = false;
          _holdActive = false;
        });
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          const SnackBar(
            content: Text('Allow the microphone in phone settings to practise.'),
          ),
        );
        return;
      }

      await _mic.start('nwsb-live-practice', (dbfs) {
        if (!mounted || gen != _sessionGen || !_listening) return;
        // Convert real dBFS (-60..0) to an honest real-time dB SPL readout and
        // normalized 0..1 level for the equalizer bars.
        final spl = (dbfs + 96.0).clamp(24.0, 96.0).round();
        final norm = ((dbfs + 56.0) / 44.0).clamp(0.0, 1.0);
        setState(() {
          _liveSplDb = spl;
          if (_peakSplDb == null || spl > _peakSplDb!) {
            _peakSplDb = spl;
          }
          _levelNorm = _levelNorm * 0.55 + norm * 0.45;
        });
      });

      if (!mounted || gen != _sessionGen) {
        await _mic.cancel();
        return;
      }

      _elapsedTimer?.cancel();
      _elapsedTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted || gen != _sessionGen || !_listening) return;
        setState(() => _elapsedSec++);
      });

      setState(() {
        _openingMic = false;
        _listening = true;
      });
    } catch (_) {
      if (!mounted || gen != _sessionGen) return;
      _breath.stop();
      setState(() {
        _openingMic = false;
        _listening = false;
        _holdActive = false;
      });
    }
  }

  Future<void> _stopListening() async {
    if (!_listening && !_openingMic) return;
    _sessionGen++;
    _elapsedTimer?.cancel();
    _elapsedTimer = null;
    _breath.stop();
    AppHaptics.selection();
    final wasActive = _listening || _openingMic;
    if (mounted) {
      setState(() {
        _listening = false;
        _openingMic = false;
        _holdActive = false;
        _levelNorm = 0.0;
      });
    }
    if (wasActive) {
      try {
        await _mic.cancel();
      } catch (_) {}
    }
  }

  void _handleBack() {
    AppHaptics.selection();
    unawaited(_stopListening());
    if (widget.onBack != null) {
      widget.onBack!();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  String _formatElapsed(int totalSeconds) {
    final m = totalSeconds ~/ 60;
    final s = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final nowLabel = DateFormat('h:mm').format(DateTime.now());
    final wordPart = widget.wordTitle != null && widget.wordTitle!.isNotEmpty
        ? widget.wordTitle!
        : 'Practice Session';
    final stage = widget.stageLabel;
    final sessionSub = stage != null && stage.isNotEmpty
        ? '$wordPart // $stage'
        : '$nowLabel // $wordPart';

    final isActive = _listening || _openingMic;
    final headline = _openingMic
        ? 'Opening Mic...'
        : _listening
            ? (_levelNorm > 0.55 ? 'Voice Rising...' : 'Listening Live...')
            : 'Speak Clearly...';

    final primaryMetricText = _liveSplDb != null ? '$_liveSplDb' : '--';
    final secondaryLabel = _listening
        ? 'Elapsed'
        : (_peakSplDb != null ? 'Session peak' : 'Elapsed');
    final secondaryMetricText = _listening
        ? _formatElapsed(_elapsedSec)
        : (_peakSplDb != null ? '$_peakSplDb' : _formatElapsed(_elapsedSec));
    final secondaryUnit = !_listening && _peakSplDb != null ? 'dB' : '';

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) unawaited(_stopListening());
      },
      child: Scaffold(
        key: const ValueKey('sotto-live-practice'),
        backgroundColor: kSottoBg,
        body: Stack(
          children: [
            // Signature bottom royal-blue ambient wash from Dg71f7ECDBV slide 4.
            const Positioned.fill(child: SottoBottomBlueGlow()),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final textScale = MediaQuery.textScalerOf(context).scale(1.0);
                  final compact = constraints.maxHeight < 680 ||
                      constraints.maxWidth < 375 ||
                      textScale > 1.15;
                  final isWide = constraints.maxWidth >= 700;
                  final orbSize = (math.min(
                            constraints.maxWidth - 64,
                            constraints.maxHeight * (compact ? 0.30 : 0.36),
                          ))
                      .clamp(164.0, isWide ? 290.0 : 274.0);

                  final content = Padding(
                    padding: EdgeInsets.fromLTRB(
                      24,
                      compact ? 6 : 10,
                      24,
                      (compact ? 14 : 22) + widget.bottomInset,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Top bar: circular dark-glass back button + centered title.
                        SizedBox(
                          height: 46,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Semantics(
                                  button: true,
                                  label: 'Back',
                                  child: GestureDetector(
                                    key: const ValueKey('sotto-live-back'),
                                    behavior: HitTestBehavior.opaque,
                                    onTap: _handleBack,
                                    child: const LiquidGlassSurface(
                                      radius: 999,
                                      blur: 24,
                                      tint: Color(0x99121318),
                                      topLeftRim: Color(0x66FFFFFF),
                                      bottomRightRim: Color(0x88FFB84D),
                                      padding: EdgeInsets.all(11),
                                      child: Icon(
                                        Icons.west_rounded,
                                        color: kSottoWhite,
                                        size: 18,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const Text(
                                'Live Practice',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: kSottoWhite,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                  letterSpacing: -0.2,
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: compact ? 14 : 22),
                        // Session metadata & bold headline.
                        Text(
                          sessionSub,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF7D8088),
                            fontSize: 13,
                            fontWeight: FontWeight.w400,
                            letterSpacing: 0.15,
                          ),
                        ),
                        const SizedBox(height: 5),
                        if (widget.stage != null &&
                            (widget.stage!.deva.isNotEmpty ||
                                widget.fallbackDeva.isNotEmpty)) ...[
                          Align(
                            alignment: Alignment.centerLeft,
                            child: StageDevaLine(
                              key: const ValueKey('sotto-live-stage-deva'),
                              stage: widget.stage,
                              fallback: widget.fallbackDeva,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w400,
                                height: 1.2,
                                fontFamilyFallback: kDevaFontFallback,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                        Text(
                          headline,
                          key: const ValueKey('sotto-live-headline'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: compact ? 25 : 29,
                            fontWeight: FontWeight.w600,
                            height: 1.12,
                            letterSpacing: -0.6,
                          ),
                        ),
                        if (widget.stage == null &&
                            widget.deva != null &&
                            widget.deva!.trim().isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            widget.deva!.trim(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xCCFFFFFF),
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                        SizedBox(height: compact ? 14 : 20),
                        // Real-time dot-matrix telemetry row (zero fake numbers).
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            SottoDotMatrixText(
                              primaryMetricText,
                              key: const ValueKey('sotto-live-db-readout'),
                              dotSize: compact ? 3.8 : 4.5,
                              dotGap: compact ? 1.8 : 2.1,
                              charGap: compact ? 6 : 7,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 7),
                            const Padding(
                              padding: EdgeInsets.only(bottom: 2),
                              child: Text(
                                'dB',
                                style: TextStyle(
                                  color: Color(0xFF7D8088),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            const Spacer(),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  secondaryLabel,
                                  style: const TextStyle(
                                    color: Color(0xFF7D8088),
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    SottoDotMatrixText(
                                      secondaryMetricText,
                                      key: const ValueKey(
                                        'sotto-live-secondary-readout',
                                      ),
                                      dotSize: 2.3,
                                      dotGap: 1.15,
                                      charGap: 4,
                                      color: const Color(0xD9FFFFFF),
                                      glow: false,
                                    ),
                                    if (secondaryUnit.isNotEmpty) ...[
                                      const SizedBox(width: 4),
                                      Text(
                                        secondaryUnit,
                                        style: const TextStyle(
                                          color: Color(0xFF7D8088),
                                          fontSize: 10.5,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                        const Spacer(),
                        // Centerpiece orb from Dg71f7ECDBV slide 4.
                        Center(
                          child: Semantics(
                            button: true,
                            label: isActive
                                ? 'Listening orb, tap to stop'
                                : 'Hold or tap the orb to start listening',
                            child: GestureDetector(
                              key: const ValueKey('sotto-live-orb'),
                              onTap: () {
                                if (isActive) {
                                  unawaited(_stopListening());
                                } else {
                                  unawaited(_startListening(fromHold: false));
                                }
                              },
                              onLongPressStart: (_) =>
                                  unawaited(_startListening(fromHold: true)),
                              onLongPressEnd: (_) {
                                if (_holdActive) {
                                  unawaited(_stopListening());
                                }
                              },
                              child: AnimatedBuilder(
                                animation: _breath,
                                builder: (context, _) {
                                  final scale = isActive
                                      ? 1.0 +
                                          _breath.value * 0.025 +
                                          _levelNorm * 0.045
                                      : 1.0;
                                  return Transform.scale(
                                    scale: scale,
                                    child: SottoListeningOrb(
                                      size: orbSize,
                                      videoController:
                                          _videoReady ? _orbVideo : null,
                                      active: isActive,
                                      levelNorm: _levelNorm,
                                      breathPhase: _breath.value,
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                        const Spacer(),
                        // Two-tone centered prompt (exact match to slide 4).
                        Text.rich(
                          TextSpan(
                            style: TextStyle(
                              fontSize: compact ? 16 : 17.5,
                              height: 1.25,
                              letterSpacing: -0.3,
                            ),
                            children: isActive
                                ? const [
                                    TextSpan(
                                      text: 'Listening,',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    TextSpan(
                                      text: ' keep going',
                                      style: TextStyle(
                                        color: Color(0xFF9A9CA4),
                                        fontWeight: FontWeight.w400,
                                      ),
                                    ),
                                  ]
                                : const [
                                    TextSpan(
                                      text: 'Hold the orb,',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    TextSpan(
                                      text: ' and speak',
                                      style: TextStyle(
                                        color: Color(0xFF9A9CA4),
                                        fontWeight: FontWeight.w400,
                                      ),
                                    ),
                                  ],
                          ),
                          key: const ValueKey('sotto-live-prompt'),
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          isActive
                              ? 'Tap Stop when you finish your phrase'
                              : 'NowssB listens to your voice live',
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF7D8088),
                            fontSize: 13,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        SizedBox(height: compact ? 16 : 22),
                        // Signature rose-glow dark-glass pill button from slide 4.
                        Center(
                          child: SottoRoseGlassPill(
                            key: const ValueKey('sotto-live-pause-pill'),
                            label: isActive
                                ? 'Stop'
                                : (widget.onOpenPlayer != null
                                    ? 'Open Player'
                                    : 'Start Listening'),
                            onTap: () {
                              AppHaptics.selection();
                              if (isActive) {
                                unawaited(_stopListening());
                              } else if (widget.onOpenPlayer != null) {
                                widget.onOpenPlayer!();
                              } else {
                                unawaited(_startListening(fromHold: false));
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  );

                  if (isWide) {
                    return Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 460),
                        child: content,
                      ),
                    );
                  }
                  return content;
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Atmospheric royal-blue ambient wash along the bottom edge and bottom-right
/// corner, matching Dg71f7ECDBV slide 4 & full phone screen.
class SottoBottomBlueGlow extends StatelessWidget {
  const SottoBottomBlueGlow({super.key});

  @override
  Widget build(BuildContext context) {
    return const IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0.55, 1.08),
                radius: 0.92,
                stops: [0.0, 0.42, 1.0],
                colors: [
                  Color(0xD91A52FF),
                  Color(0x550C2AA6),
                  Color(0x00000000),
                ],
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment(0.0, 0.58),
                stops: [0.0, 0.55, 1.0],
                colors: [
                  Color(0x881342E0),
                  Color(0x280B248A),
                  Color(0x00000000),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Exact Dg71f7ECDBV luminous atmospheric orb: seamless looping H.264 video
/// (with pixel-identical static fallback), 360-degree inner radial tick dial,
/// live mic-reactive 5-bar bottom equalizer, and crisp center touch icon.
class SottoListeningOrb extends StatelessWidget {
  const SottoListeningOrb({
    super.key,
    required this.size,
    this.videoController,
    this.active = false,
    this.levelNorm = 0.0,
    this.breathPhase = 0.0,
    this.centerChild,
  });

  final double size;
  final VideoPlayerController? videoController;
  final bool active;
  final double levelNorm;
  final double breathPhase;
  final Widget? centerChild;

  @override
  Widget build(BuildContext context) {
    final innerSize = size - 6;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Soft subtle ambient halo behind the sphere.
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFFF8C1A)
                      .withValues(alpha: active ? 0.20 + levelNorm * 0.14 : 0.14),
                  blurRadius: 44,
                  spreadRadius: -8,
                ),
                BoxShadow(
                  color: const Color(0xFF4CA8FF)
                      .withValues(alpha: active ? 0.18 : 0.10),
                  blurRadius: 36,
                  spreadRadius: -10,
                  offset: const Offset(0, -10),
                ),
              ],
            ),
          ),
          // Clipped looping orb video with crisp static fallback frame.
          ClipOval(
            child: SizedBox(
              width: innerSize,
              height: innerSize,
              child: ColoredBox(
                color: Colors.black,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      kSottoListeningOrbStillAsset,
                      fit: BoxFit.cover,
                    ),
                    if (videoController != null &&
                        videoController!.value.isInitialized &&
                        videoController!.value.position > Duration.zero)
                      FittedBox(
                        fit: BoxFit.cover,
                        child: SizedBox(
                          width: videoController!.value.size.width > 0
                              ? videoController!.value.size.width
                              : innerSize,
                          height: videoController!.value.size.height > 0
                              ? videoController!.value.size.height
                              : innerSize,
                          child: VideoPlayer(videoController!),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          // Crisp 360-degree inner radial tick dial + live bottom 5-bar EQ.
          IgnorePointer(
            child: CustomPaint(
              size: Size(innerSize + 2, innerSize + 2),
              painter: _SottoListeningOrbDialPainter(
                phase: breathPhase,
                levelNorm: levelNorm,
                active: active,
              ),
            ),
          ),
          // Center touch icon or custom widget.
          IgnorePointer(
            child: centerChild ??
                CustomPaint(
                  size: Size(size * 0.15, size * 0.15),
                  painter: const _TouchHandIconPainter(),
                ),
          ),
        ],
      ),
    );
  }
}

class _SottoListeningOrbDialPainter extends CustomPainter {
  const _SottoListeningOrbDialPainter({
    required this.phase,
    required this.levelNorm,
    required this.active,
  });

  final double phase;
  final double levelNorm;
  final bool active;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 1.5;

    // Luminous thin glass rim picking up icy blue (top), amber (sides), aqua (bottom).
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.45
        ..shader = const SweepGradient(
          colors: [
            Color(0xBB9AD0FF), // 3 o'clock sky blue
            Color(0xDDFFA229), // 4:30 lower-right amber
            Color(0xB89AEFE2), // 6 o'clock bottom aqua
            Color(0xDDFF7A1A), // 7:30 lower-left amber
            Color(0xBB9AD0FF), // 9 o'clock sky blue
            Color(0x557AA8E8), // 12 o'clock dark midnight top
            Color(0xBB9AD0FF), // wrap to 3 o'clock
          ],
          stops: [0.0, 0.11, 0.25, 0.39, 0.50, 0.75, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );

    // Full 360-degree fine radial tick marks (exact match to view_2.png),
    // leaving a clean gap at the bottom-center for the 5 vertical EQ bars.
    const tickCount = 56;
    for (var i = 0; i < tickCount; i++) {
      final angle = (i / tickCount) * math.pi * 2 - math.pi / 2;
      // Gap around bottom-center (angle == pi/2) for the 5 vertical bars.
      final distFromBottom = (angle - math.pi / 2).abs();
      if (distFromBottom < 0.26) continue;

      // Ticks are crisper in the lower hemisphere, softer in the dark top void.
      final lowerWeight = ((math.sin(angle) + 1) * 0.5).clamp(0.0, 1.0);
      final opacity = 0.14 + lowerWeight * 0.44;
      final tickLen = radius * 0.048;
      final outer = radius - 3.5;
      final inner = outer - tickLen;

      final p1 = Offset(
        center.dx + math.cos(angle) * inner,
        center.dy + math.sin(angle) * inner,
      );
      final p2 = Offset(
        center.dx + math.cos(angle) * outer,
        center.dy + math.sin(angle) * outer,
      );
      canvas.drawLine(
        p1,
        p2,
        Paint()
          ..color = Colors.white.withValues(alpha: opacity)
          ..strokeWidth = 1.15
          ..strokeCap = StrokeCap.round,
      );
    }

    // Bottom-center 5 vertical equalizer bars rising inside the orb
    // (exact match to view_2.png & view_3.png, driven live by real mic level).
    final baseFractions = [0.065, 0.125, 0.235, 0.125, 0.065];
    final barOpacities = [0.46, 0.62, 0.96, 0.62, 0.46];
    final spacing = radius * 0.088;
    final bottomY = center.dy + radius - 5.0;

    for (var i = 0; i < baseFractions.length; i++) {
      final dx = (i - 2) * spacing;
      final wave = active
          ? (0.14 * math.sin(phase * math.pi * 2 + i * 1.15) +
              levelNorm * (i == 2 ? 0.55 : 0.42))
          : 0.0;
      final h = (radius * baseFractions[i] * (1.0 + wave))
          .clamp(6.0, radius * 0.40);
      final paint = Paint()
        ..color = Colors.white.withValues(alpha: 
          (barOpacities[i] + (active ? levelNorm * 0.15 : 0)).clamp(0.0, 1.0),
        )
        ..strokeWidth = i == 2 ? 2.1 : 1.45
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(center.dx + dx, bottomY),
        Offset(center.dx + dx, bottomY - h),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SottoListeningOrbDialPainter old) =>
      old.phase != phase ||
      old.levelNorm != levelNorm ||
      old.active != active;
}

/// Crisp minimal white outline hand-tap icon matching Dg71f7ECDBV slide 2/4.
class _TouchHandIconPainter extends CustomPainter {
  const _TouchHandIconPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final stroke = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = (s * 0.058).clamp(1.6, 2.4)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Top tap ripple arc above index fingertip.
    final arcRect = Rect.fromCenter(
      center: Offset(s * 0.47, s * 0.28),
      width: s * 0.34,
      height: s * 0.34,
    );
    canvas.drawArc(arcRect, math.pi * 1.12, math.pi * 0.76, false, stroke);

    // Minimal outline hand with raised index finger.
    final hand = Path()
      ..moveTo(s * 0.41, s * 0.62)
      ..lineTo(s * 0.41, s * 0.30)
      ..arcToPoint(
        Offset(s * 0.53, s * 0.30),
        radius: Radius.circular(s * 0.06),
      )
      ..lineTo(s * 0.53, s * 0.54)
      ..lineTo(s * 0.53, s * 0.47)
      ..arcToPoint(
        Offset(s * 0.64, s * 0.47),
        radius: Radius.circular(s * 0.055),
      )
      ..lineTo(s * 0.64, s * 0.56)
      ..lineTo(s * 0.64, s * 0.51)
      ..arcToPoint(
        Offset(s * 0.74, s * 0.51),
        radius: Radius.circular(s * 0.05),
      )
      ..lineTo(s * 0.74, s * 0.68)
      ..quadraticBezierTo(s * 0.74, s * 0.85, s * 0.56, s * 0.86)
      ..lineTo(s * 0.43, s * 0.86)
      ..quadraticBezierTo(s * 0.34, s * 0.85, s * 0.26, s * 0.70)
      ..quadraticBezierTo(s * 0.22, s * 0.62, s * 0.28, s * 0.57)
      ..quadraticBezierTo(s * 0.34, s * 0.54, s * 0.41, s * 0.63);
    canvas.drawPath(hand, stroke);
  }

  @override
  bool shouldRepaint(covariant _TouchHandIconPainter old) => false;
}

/// Signature dark smoky glass capsule pill with left-side rose-magenta inner
/// glow and subtle warm specular rim, matching Dg71f7ECDBV slide 4.
class SottoRoseGlassPill extends StatelessWidget {
  const SottoRoseGlassPill({
    super.key,
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final br = BorderRadius.circular(999);
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minWidth: 164, minHeight: 50),
          decoration: BoxDecoration(
            borderRadius: br,
            boxShadow: const [
              BoxShadow(
                color: Color(0x99000000),
                blurRadius: 24,
                spreadRadius: -4,
                offset: Offset(0, 12),
              ),

            ],
          ),
          child: ClipRRect(
            borderRadius: br,
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 26, sigmaY: 26),
              child: CustomPaint(
                foregroundPainter: const LiquidGlassRimPainter(
                  radius: 999,
                  strokeWidth: 1.25,
                  topLeftColor: Color(0x88FF6B93),
                  midColor: Color(0x55FFB866),
                  bottomRightColor: Color(0x55FFFFFF),
                ),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: br,
                    color: const Color(0xCC111117),
                    gradient: const RadialGradient(
                      center: Alignment(-0.86, 0.12),
                      radius: 0.72,
                      stops: [0.0, 0.45, 1.0],
                      colors: [
                        Color(0xD9FF3864),
                        Color(0x55B82854),
                        Color(0xCC121218),
                      ],
                    ),
                  ),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: br,
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: [0.0, 0.35, 0.85, 1.0],
                        colors: [
                          Color(0x28FFFFFF),
                          Color(0x08FFFFFF),
                          Color(0x00000000),
                          Color(0x22FF9E44),
                        ],
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 30,
                        vertical: 14,
                      ),
                      child: Center(
                        widthFactor: 1.0,
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            letterSpacing: -0.15,
                          ),
                        ),
                      ),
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
