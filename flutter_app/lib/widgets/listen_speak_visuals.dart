/// Listening & Speaking visuals from Ribon's reference (Instagram DhDj3aHDZyu):
/// the particle-stippled ear with the chrome earbud for Listening, and the
/// monochrome particle mouth with flowing sound waves for Speaking.
///
/// The other brand's three-blob mark on the earbud is replaced by our own
/// NowssB "No" mark (Logo v3, bc914496) in [kListenSpeakEarAsset].
///
/// These are additive: the existing practice orb and the Player's own
/// listening / practising hero stay exactly as they are.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

const kListenSpeakEarAsset = 'assets/player/player_hero_earbud_nowssb.jpg';
const kListenSpeakMouthAsset = 'assets/player/player_hero_mouth_mono.jpg';

enum ListenSpeakMode { listening, speaking }

/// A dark, rounded card showing the Listening (ear + NowssB earbud) or the
/// Speaking (mouth + sound waves) visual, with a gentle continuous motion:
/// soft sound rings travel out of the earbud while listening, and the sound
/// waves drift out of the mouth while speaking. Crossfades when [mode] flips.
class ListenSpeakVisualCard extends StatefulWidget {
  const ListenSpeakVisualCard({
    super.key,
    required this.mode,
    this.height = 132,
    this.active = true,
    this.animate = true,
  });

  final ListenSpeakMode mode;
  final double height;

  /// When false the motion settles to a calm idle.
  final bool active;
  final bool animate;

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
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0x1FFFFFFF)),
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
      final side = h * 1.16;
      final left = c.maxWidth * 0.58 - side * _bud.dx;
      final top = (h - side) / 2 - side * 0.03;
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
          Positioned(
            left: left,
            top: top,
            width: side,
            height: side,
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: loop,
                builder: (_, __) => CustomPaint(
                  painter: _EarRingsPainter(t: loop.value, centre: _bud, active: active),
                ),
              ),
            ),
          ),
        ],
      );
    });
  }
}

class _EarRingsPainter extends CustomPainter {
  _EarRingsPainter({required this.t, required this.centre, required this.active});
  final double t;
  final Offset centre;
  final bool active;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(centre.dx * size.width, centre.dy * size.height);
    final base = size.width * 0.105;
    final strength = active ? 1.0 : 0.45;
    for (var i = 0; i < 3; i++) {
      final p = (t + i / 3) % 1.0;
      final radius = base * (1.08 + p * 1.1);
      final alpha = (1 - p) * 0.40 * strength;
      canvas.drawCircle(
        c,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = Colors.white.withValues(alpha: alpha),
      );
    }
    final breath = 0.5 + 0.5 * math.sin(t * math.pi * 2);
    canvas.drawCircle(
      c,
      base * (1.0 + breath * 0.08),
      Paint()
        ..color = const Color(0xFFBFD8FF).withValues(alpha: (0.05 + 0.05 * breath) * strength)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
  }

  @override
  bool shouldRepaint(covariant _EarRingsPainter old) =>
      old.t != t || old.active != active || old.centre != centre;
}

class _SpeakingArt extends StatelessWidget {
  const _SpeakingArt({super.key, required this.loop, required this.active});
  final Animation<double> loop;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final h = c.maxHeight;
      final side = h * 1.02;
      final left = c.maxWidth - side * 0.93;
      final top = (h - side) / 2 + side * 0.0;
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
                kListenSpeakMouthAsset,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.high,
                gaplessPlayback: true,
              ),
            ),
          ),
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: math.max(0.0, left + side * 0.47),
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: loop,
                builder: (_, __) => CustomPaint(
                  painter: _VoiceFlowPainter(t: loop.value, active: active),
                ),
              ),
            ),
          ),
        ],
      );
    });
  }
}

class _VoiceFlowPainter extends CustomPainter {
  _VoiceFlowPainter({required this.t, required this.active});
  final double t;
  final bool active;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final strength = active ? 1.0 : 0.5;
    final midY = size.height * 0.50;
    for (var k = 0; k < 5; k++) {
      final path = Path();
      final amp = size.height * (0.05 + 0.025 * k);
      final phase = t * math.pi * 4 + k * 0.7;
      for (var x = 0.0; x <= size.width; x += 3) {
        final u = x / size.width;
        final env = math.sin(u * math.pi) * (0.35 + 0.65 * u);
        final y = midY +
            math.sin(u * math.pi * 3.2 - phase) * amp * env +
            (k - 2) * size.height * 0.018;
        if (x == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      final a = (0.62 - k * 0.08) * strength;
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = k == 2 ? 1.8 : 1.1
          ..strokeCap = StrokeCap.round
          ..shader = LinearGradient(
            colors: [
              Colors.white.withValues(alpha: 0),
              Colors.white.withValues(alpha: a),
              Colors.white.withValues(alpha: a * 0.9),
            ],
            stops: const [0.0, 0.45, 1.0],
          ).createShader(Offset.zero & size),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _VoiceFlowPainter old) => old.t != t || old.active != active;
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
