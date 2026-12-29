/// Request-flow hero orb.
///
/// The pearl-and-gold loop plays on its own, with the studio black keyed
/// out so the petals sit on the navy canvas. The still is shown until the
/// loop is ready, and it stays up if the decoder cannot start. Tapping,
/// typing, and Continue each play a short reaction around the orb.
library;

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:video_player/video_player.dart';

import '../../data/app_haptics.dart';

class RequestFlowOrb extends StatefulWidget {
  const RequestFlowOrb({
    super.key,
    required this.word,
    required this.notes,
    required this.kind,
    required this.step,
    required this.hasError,
  });

  final TextEditingController word;
  final TextEditingController notes;
  final String kind;
  final int step;
  final bool hasError;

  static const loopAsset = 'assets/request/request_orb_loop.mp4';
  static const stillAsset = 'assets/request/request_orb_still.webp';

  /// Widget tests freeze the loop so [WidgetTester.pumpAndSettle] can finish.
  /// A capture test can turn motion back on.
  @visibleForTesting
  static bool debugAnimateInTests = false;

  /// Last reaction the orb played: idle, tap, type, continue, step, error.
  @visibleForTesting
  static String debugLastReaction = 'idle';

  @override
  State<RequestFlowOrb> createState() => _RequestFlowOrbState();
}

class _RequestFlowOrbState extends State<RequestFlowOrb>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  VideoPlayerController? _video;
  ui.FragmentShader? _keyShader;
  Duration _elapsed = Duration.zero;
  double _tapAge = 99;
  double _typeAge = 99;
  double _surgeAge = 99;
  int _typed = 0;
  bool _videoReady = false;

  bool get _inTest =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  bool get _quiet => !RequestFlowOrb.debugAnimateInTests && _inTest;

  @override
  void initState() {
    super.initState();
    _typed = _textLength;
    widget.word.addListener(_onText);
    widget.notes.addListener(_onText);
    _ticker = createTicker(_onTick);
    if (!_quiet) _ticker.start();
    if (!_inTest) {
      unawaited(_startLoop());
    }
  }

  Future<void> _startLoop() async {
    VideoPlayerController? controller;
    try {
      final program = await ui.FragmentProgram.fromAsset(
        'shaders/request_orb_key.frag',
      );
      if (!mounted) return;
      _keyShader = program.fragmentShader();

      controller = VideoPlayerController.asset(
        RequestFlowOrb.loopAsset,
        videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
      );
      await controller.initialize();
      await controller.setLooping(true);
      await controller.setVolume(0);
      await controller.play();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      controller.addListener(_onVideo);
      setState(() {
        _video = controller;
        _videoReady = controller!.value.isInitialized;
      });
    } catch (_) {
      await controller?.dispose();
      // The keyed still stays up when the loop or the key cannot start.
    }
  }

  @override
  void didUpdateWidget(covariant RequestFlowOrb oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.word != widget.word) {
      oldWidget.word.removeListener(_onText);
      widget.word.addListener(_onText);
    }
    if (oldWidget.notes != widget.notes) {
      oldWidget.notes.removeListener(_onText);
      widget.notes.addListener(_onText);
    }
    if (oldWidget.step != widget.step) {
      _surgeAge = 0;
      RequestFlowOrb.debugLastReaction = widget.step > oldWidget.step
          ? 'continue'
          : 'step';
    }
    if (!oldWidget.hasError && widget.hasError) {
      _surgeAge = 0;
      RequestFlowOrb.debugLastReaction = 'error';
    }
    if (oldWidget.kind != widget.kind) {
      _typeAge = 0;
      RequestFlowOrb.debugLastReaction = 'type';
    }
  }

  @override
  void dispose() {
    widget.word.removeListener(_onText);
    widget.notes.removeListener(_onText);
    _ticker.dispose();
    _keyShader?.dispose();
    final video = _video;
    _video = null;
    video?.removeListener(_onVideo);
    unawaited(video?.dispose() ?? Future<void>.value());
    super.dispose();
  }

  int get _textLength =>
      widget.word.text.trim().length + widget.notes.text.trim().length;

  void _onText() {
    final next = _textLength;
    if (next == _typed) return;
    _typed = next;
    _typeAge = 0;
    RequestFlowOrb.debugLastReaction = 'type';
    if (mounted) setState(() {});
  }

  void _onTick(Duration elapsed) {
    final dt = (elapsed - _elapsed).inMicroseconds / 1e6;
    _elapsed = elapsed;
    _tapAge += dt;
    _typeAge += dt;
    _surgeAge += dt;
    if (_tapAge < 1.2 || _typeAge < 1.2 || _surgeAge < 1.2) {
      setState(() {});
    }
  }

  void _onVideo() {
    final video = _video;
    if (video == null || !mounted) return;
    final ready = video.value.isInitialized && !video.value.size.isEmpty;
    if (ready != _videoReady) {
      setState(() => _videoReady = ready);
    }
  }

  void _onTap() {
    AppHaptics.selection();
    _tapAge = 0;
    RequestFlowOrb.debugLastReaction = 'tap';
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final diameter = math.min(size.width * 0.78, size.height * 0.40).clamp(
      248.0,
      328.0,
    );
    final tap = _quiet ? 0.0 : (1 - (_tapAge / 0.7)).clamp(0.0, 1.0);
    final typed = _quiet ? 0.0 : (1 - (_typeAge / 0.55)).clamp(0.0, 1.0);
    final surge = _quiet ? 0.0 : (1 - (_surgeAge / 0.9)).clamp(0.0, 1.0);
    final energy = (_textLength / 12).clamp(0.0, 1.0);
    final scale = 1 + tap * 0.035 + surge * 0.028 + typed * 0.012;

    return Align(
      alignment: const Alignment(0, -0.06),
      child: GestureDetector(
        key: const ValueKey('request-flow-orb'),
        behavior: HitTestBehavior.opaque,
        onTap: _onTap,
        child: SizedBox(
          width: diameter,
          height: diameter,
          child: Transform.scale(
            scale: scale,
            child: Stack(
              fit: StackFit.expand,
              clipBehavior: Clip.none,
              children: [
                CustomPaint(
                  painter: _OrbReactionPainter(
                    tap: tap,
                    typed: typed,
                    surge: surge,
                    energy: energy,
                    step: widget.step,
                    hasError: widget.hasError,
                    behind: true,
                  ),
                ),
                _orbPicture(),
                CustomPaint(
                  painter: _OrbReactionPainter(
                    tap: tap,
                    typed: typed,
                    surge: surge,
                    energy: energy,
                    step: widget.step,
                    hasError: widget.hasError,
                    behind: false,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _orbPicture() {
    final still = Image.asset(
      RequestFlowOrb.stillAsset,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      gaplessPlayback: true,
    );
    final video = _video;
    final shader = _keyShader;
    if (!_videoReady || video == null || shader == null) return still;

    return LayoutBuilder(
      builder: (context, constraints) {
        shader.setFloat(0, constraints.maxWidth);
        shader.setFloat(1, constraints.maxHeight);
        final picture = video.value.size.isEmpty
            ? VideoPlayer(video)
            : FittedBox(
                fit: BoxFit.contain,
                child: SizedBox(
                  width: video.value.size.width,
                  height: video.value.size.height,
                  child: VideoPlayer(video),
                ),
              );
        if (!ui.ImageFilter.isShaderFilterSupported) return still;
        try {
          return ImageFiltered(
            imageFilter: ui.ImageFilter.shader(shader),
            child: picture,
          );
        } catch (_) {
          return still;
        }
      },
    );
  }
}

class _OrbReactionPainter extends CustomPainter {
  _OrbReactionPainter({
    required this.tap,
    required this.typed,
    required this.surge,
    required this.energy,
    required this.step,
    required this.hasError,
    required this.behind,
  });

  final double tap;
  final double typed;
  final double surge;
  final double energy;
  final int step;
  final bool hasError;
  final bool behind;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    // The petals reach about 45% of the frame, so rings sit outside them.
    final radius = size.shortestSide * 0.50;
    final review = step >= 2;
    final glow = hasError
        ? const Color(0xFFFF8AA0)
        : review
        ? const Color(0xFF8FE0C8)
        : const Color(0xFFFFE2B0);

    if (behind) {
      final bloom = radius * (1.18 + energy * 0.06 + tap * 0.05 + surge * 0.08);
      canvas.drawCircle(
        center,
        bloom,
        Paint()
          ..shader = ui.Gradient.radial(
            center,
            bloom,
            [
              glow.withValues(
                alpha: 0.16 + energy * 0.10 + tap * 0.28 + surge * 0.24,
              ),
              glow.withValues(alpha: 0.05),
              const Color(0x00000000),
            ],
            const [0.42, 0.72, 1],
          ),
      );
      return;
    }

    if (tap > 0) {
      canvas.drawCircle(
        center,
        radius * (1.0 + (1 - tap) * 0.16),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..color = const Color(0xFFFFF4DC).withValues(alpha: 0.82 * tap),
      );
    }
    if (typed > 0) {
      canvas.drawCircle(
        center,
        radius * (1.04 + (1 - typed) * 0.06),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = glow.withValues(alpha: 0.42 * typed),
      );
    }
    if (surge > 0) {
      canvas.drawCircle(
        center,
        radius * (1.06 + (1 - surge) * 0.12),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0
          ..color = glow.withValues(alpha: 0.7 * surge),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _OrbReactionPainter oldDelegate) {
    return oldDelegate.tap != tap ||
        oldDelegate.typed != typed ||
        oldDelegate.surge != surge ||
        oldDelegate.energy != energy ||
        oldDelegate.step != step ||
        oldDelegate.hasError != hasError ||
        oldDelegate.behind != behind;
  }
}
