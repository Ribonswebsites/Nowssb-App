/// Sotto Live Practice Screen — matched dot-to-dot to Instagram DhDj3aHDZyu
/// slides 7 & 8 ("Live Practice" hold-to-speak iridescent orb screen).
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:video_player/video_player.dart';

import '../../data/app_haptics.dart';
import '../player_sotto.dart' show kPlayerOrbStillAsset, kPlayerOrbVideoAsset;
import 'sotto_kit.dart';

class SottoLivePracticeScreen extends StatefulWidget {
  const SottoLivePracticeScreen({
    super.key,
    this.wordTitle,
    this.onOpenPlayer,
    this.onBack,
    this.bottomInset = 0,
  });

  final String? wordTitle;
  final VoidCallback? onOpenPlayer;

  /// Inside the Player's tab suite, Back returns to the Player tab.
  final VoidCallback? onBack;
  final double bottomInset;

  @override
  State<SottoLivePracticeScreen> createState() =>
      _SottoLivePracticeScreenState();
}

class _SottoLivePracticeScreenState extends State<SottoLivePracticeScreen>
    with SingleTickerProviderStateMixin {
  VideoPlayerController? _orbVideo;
  bool _videoReady = false;
  bool _holding = false;
  int _liveDb = 78;
  final int _targetDb = 62;
  bool _paused = false;

  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void initState() {
    super.initState();
    unawaited(_initOrb());
  }

  Future<void> _initOrb() async {
    VideoPlayerController? c;
    try {
      c = VideoPlayerController.asset(
        kPlayerOrbVideoAsset,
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
    _pulse.dispose();
    _orbVideo?.dispose();
    super.dispose();
  }

  void _setHolding(bool on) {
    if (_holding == on) return;
    AppHaptics.selection();
    setState(() {
      _holding = on;
      _liveDb = on ? 64 : 78;
    });
    if (on) {
      _pulse.repeat(reverse: true);
    } else {
      _pulse.stop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final nowLabel = DateFormat('h:mm').format(DateTime.now());
    final sessionSub = widget.wordTitle != null && widget.wordTitle!.isNotEmpty
        ? '$nowLabel // ${widget.wordTitle}'
        : '$nowLabel // Practice Session';

    return Scaffold(
      key: const ValueKey('sotto-live-practice'),
      backgroundColor: kSottoBg,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(22, 10, 22, 18 + widget.bottomInset),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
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
                          onTap: () {
                            AppHaptics.selection();
                            if (widget.onBack != null) {
                              widget.onBack!();
                            } else {
                              Navigator.of(context).maybePop();
                            }
                          },
                          child: LiquidGlassSurface(
                            radius: 999,
                            blur: 24,
                            tint: const Color(0x8814151A),
                            topLeftRim: const Color(0x88FFB84D),
                            bottomRightRim: const Color(0x44FFFFFF),
                            child: const SizedBox(
                              width: 44,
                              height: 44,
                              child: Icon(
                                Icons.west_rounded,
                                color: kSottoWhite,
                                size: 18,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const Text(
                      'Live Practice',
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
              const SizedBox(height: 24),
              Text(
                sessionSub,
                style: const TextStyle(
                  color: kSottoMuted,
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                  letterSpacing: 0.2,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _holding ? 'Steady Voice Pace...' : 'Speak Clearly...',
                key: const ValueKey('sotto-live-headline'),
                style: const TextStyle(
                  color: kSottoWhite,
                  fontSize: 29,
                  fontWeight: FontWeight.w600,
                  height: 1.12,
                  letterSpacing: -0.6,
                ),
              ),
              const SizedBox(height: 22),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  SottoDotMatrixText(
                    '$_liveDb',
                    dotSize: 4.5,
                    dotGap: 2.1,
                    charGap: 7,
                  ),
                  const SizedBox(width: 6),
                  const Padding(
                    padding: EdgeInsets.only(bottom: 2),
                    child: Text(
                      'dB',
                      style: TextStyle(
                        color: kSottoMuted,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text(
                        'Target pace',
                        style: TextStyle(
                          color: kSottoMuted,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          SottoDotMatrixText(
                            '$_targetDb',
                            dotSize: 2.4,
                            dotGap: 1.2,
                            charGap: 4,
                            color: const Color(0xCCFFFFFF),
                            glow: false,
                          ),
                          const SizedBox(width: 4),
                          const Text(
                            'dB',
                            style: TextStyle(color: kSottoMuted, fontSize: 10.5),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
              const Spacer(),
              Center(
                child: GestureDetector(
                  key: const ValueKey('sotto-live-orb'),
                  onTapDown: (_) => _setHolding(true),
                  onTapUp: (_) => _setHolding(false),
                  onTapCancel: () => _setHolding(false),
                  onLongPressStart: (_) => _setHolding(true),
                  onLongPressEnd: (_) => _setHolding(false),
                  child: AnimatedBuilder(
                    animation: _pulse,
                    builder: (context, _) {
                      final scale = _holding ? 1.04 + _pulse.value * 0.04 : 1.0;
                      return Transform.scale(
                        scale: scale,
                        child: SizedBox(
                          width: 220,
                          height: 220,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Container(
                                width: 220,
                                height: 220,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: (_holding
                                              ? const Color(0xFF4CA8FF)
                                              : const Color(0xFFFF8A3D))
                                          .withOpacity(0.32),
                                      blurRadius: 42,
                                      spreadRadius: -4,
                                    ),
                                  ],
                                ),
                              ),
                              ClipOval(
                                child: SizedBox(
                                  width: 212,
                                  height: 212,
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      Image.asset(
                                        kPlayerOrbStillAsset,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) =>
                                            const DecoratedBox(
                                          decoration: BoxDecoration(
                                            gradient: RadialGradient(
                                              colors: [
                                                Color(0xFFFFA84C),
                                                Color(0xFF3E7BFF),
                                                Color(0xFF0A0D18),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                      if (_videoReady && _orbVideo != null)
                                        FittedBox(
                                          fit: BoxFit.cover,
                                          child: SizedBox(
                                            width: _orbVideo!.value.size.width > 0
                                                ? _orbVideo!.value.size.width
                                                : 212,
                                            height:
                                                _orbVideo!.value.size.height > 0
                                                    ? _orbVideo!
                                                        .value.size.height
                                                    : 212,
                                            child: VideoPlayer(_orbVideo!),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                              CustomPaint(
                                size: const Size(216, 216),
                                painter: _LiveOrbTicksPainter(
                                  phase: _pulse.value,
                                  active: _holding,
                                ),
                              ),
                              Icon(
                                _holding
                                    ? Icons.graphic_eq_rounded
                                    : Icons.touch_app_outlined,
                                color: Colors.white,
                                size: 30,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              const Spacer(),
              const Text(
                'Hold the orb to speak',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: kSottoWhite,
                  fontSize: 16.5,
                  fontWeight: FontWeight.w500,
                  letterSpacing: -0.2,
                ),
              ),
              const SizedBox(height: 5),
              const Text(
                'NowssB tracks your pronunciation pace',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: kSottoMuted,
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                ),
              ),
              const SizedBox(height: 22),
              Center(
                child: GestureDetector(
                  key: const ValueKey('sotto-live-pause-pill'),
                  onTap: () {
                    AppHaptics.selection();
                    if (widget.onOpenPlayer != null) {
                      widget.onOpenPlayer!();
                    } else {
                      setState(() => _paused = !_paused);
                    }
                  },
                  child: LiquidGlassSurface(
                    radius: 999,
                    blur: 28,
                    tint: const Color(0x8814161D),
                    topLeftRim: const Color(0x99FF5B93),
                    bottomRightRim: const Color(0x44FFFFFF),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 26,
                      vertical: 13,
                    ),
                    child: Text(
                      widget.onOpenPlayer != null
                          ? 'Open Player'
                          : (_paused ? 'Resume' : 'Pause for 1h'),
                      style: const TextStyle(
                        color: kSottoWhite,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LiveOrbTicksPainter extends CustomPainter {
  const _LiveOrbTicksPainter({required this.phase, required this.active});

  final double phase;
  final bool active;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 2;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0x88FFFFFF),
            Color(0x22FFFFFF),
            Color(0xAAFFB84D),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );

    const tickCount = 36;
    for (var i = 0; i < tickCount; i++) {
      final t = i / (tickCount - 1);
      final angle = math.pi * 0.14 + t * math.pi * 0.72;
      final isMajor = i % 6 == 0;
      final inner = radius - (isMajor ? 10.0 : 5.5);
      final p1 = Offset(
        center.dx + math.cos(angle) * inner,
        center.dy + math.sin(angle) * inner,
      );
      final p2 = Offset(
        center.dx + math.cos(angle) * (radius - 1.5),
        center.dy + math.sin(angle) * (radius - 1.5),
      );
      canvas.drawLine(
        p1,
        p2,
        Paint()
          ..color = isMajor ? const Color(0xCCFFFFFF) : const Color(0x55FFFFFF)
          ..strokeWidth = isMajor ? 1.4 : 1.0
          ..strokeCap = StrokeCap.round,
      );
    }

    const baseHeights = [8.0, 14.0, 26.0, 18.0, 10.0];
    final barPaint = Paint()
      ..color = Colors.white.withOpacity(0.88)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    final bottomY = center.dy + radius - 6;
    for (var i = 0; i < baseHeights.length; i++) {
      final dx = (i - 2) * 7.0;
      final boost = active ? (1.0 + 0.45 * math.sin(phase * math.pi + i)) : 1.0;
      final h = baseHeights[i] * boost;
      canvas.drawLine(
        Offset(center.dx + dx, bottomY),
        Offset(center.dx + dx, bottomY - h),
        barPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _LiveOrbTicksPainter old) =>
      old.phase != phase || old.active != active;
}
