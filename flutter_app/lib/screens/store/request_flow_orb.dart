/// Live Request-flow orb.
///
/// Drawn in Flutter, so the rim stays anti-aliased at any phone size.
/// Light inside the glass and the iridescent ring keep moving, and the
/// orb reacts when it is tapped, when a word is typed, and when the
/// request moves to the next step.
library;

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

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
  ui.FragmentShader? _shader;
  Duration _elapsed = Duration.zero;
  double _tapAge = 99;
  double _typeAge = 99;
  double _surgeAge = 99;
  int _typed = 0;

  bool get _quiet =>
      !RequestFlowOrb.debugAnimateInTests &&
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  @override
  void initState() {
    super.initState();
    _typed = _textLength;
    widget.word.addListener(_onText);
    widget.notes.addListener(_onText);
    _ticker = createTicker(_onTick);
    if (!_quiet) _ticker.start();
    unawaited(_loadShader());
  }

  Future<void> _loadShader() async {
    try {
      final program = await ui.FragmentProgram.fromAsset(
        'shaders/request_orb.frag',
      );
      if (!mounted) return;
      setState(() => _shader = program.fragmentShader());
    } catch (_) {
      // The painted fallback stays up if the shader cannot load.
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
    _shader?.dispose();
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
    setState(() {});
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
    final diameter = math.min(size.width * 0.62, size.height * 0.34).clamp(
      196.0,
      268.0,
    );
    final energy = (_textLength / 10).clamp(0.0, 1.0);
    final time = _quiet ? 1.35 : _elapsed.inMicroseconds / 1e6;

    return Align(
      alignment: const Alignment(0.02, -0.18),
      child: GestureDetector(
        key: const ValueKey('request-flow-orb'),
        behavior: HitTestBehavior.opaque,
        onTap: _onTap,
        child: SizedBox(
          width: diameter,
          height: diameter,
          child: CustomPaint(
            painter: _RequestOrbPainter(
              shader: _shader,
              time: time,
              energy: energy,
              kind: widget.kind,
              step: widget.step,
              hasError: widget.hasError,
              tap: _quiet ? 0 : (1 - (_tapAge / 0.7)).clamp(0.0, 1.0),
              typed: _quiet ? 0 : (1 - (_typeAge / 0.55)).clamp(0.0, 1.0),
              surge: _quiet ? 0 : (1 - (_surgeAge / 0.85)).clamp(0.0, 1.0),
            ),
          ),
        ),
      ),
    );
  }
}

class _RequestOrbPainter extends CustomPainter {
  _RequestOrbPainter({
    required this.shader,
    required this.time,
    required this.energy,
    required this.kind,
    required this.step,
    required this.hasError,
    required this.tap,
    required this.typed,
    required this.surge,
  });

  final ui.FragmentShader? shader;
  final double time;
  final double energy;
  final String kind;
  final int step;
  final bool hasError;
  final double tap;
  final double typed;
  final double surge;

  @override
  void paint(Canvas canvas, Size size) {
    final loaded = shader;
    if (loaded != null) {
      loaded
        ..setFloat(0, size.width)
        ..setFloat(1, size.height)
        ..setFloat(2, time)
        ..setFloat(3, energy)
        ..setFloat(4, tap)
        ..setFloat(5, typed)
        ..setFloat(6, surge)
        ..setFloat(7, kind == 'meaning' ? 1 : 0)
        ..setFloat(8, step.toDouble())
        ..setFloat(9, hasError ? 1 : 0);
      canvas.drawRect(Offset.zero & size, Paint()..shader = loaded);
      return;
    }

    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide * 0.46;
    final meaning = kind == 'meaning';
    final review = step >= 2;
    final sent = step >= 3;

    final warm = hasError
        ? const Color(0xFFFF6B8A)
        : review
        ? const Color(0xFF4BC4B2)
        : meaning
        ? const Color(0xFF7C8CFF)
        : const Color(0xFFFF6A86);
    final cool = review
        ? const Color(0xFF78D3A8)
        : meaning
        ? const Color(0xFF5AD0FF)
        : const Color(0xFF6EA8FF);

    final speed = 1.0 + energy * 0.85 + typed * 0.6 + surge * 1.1;
    final spin = time * speed;

    // Soft bloom behind the glass.
    final bloomR = radius * (1.28 + tap * 0.08 + surge * 0.06);
    canvas.drawCircle(
      center,
      bloomR,
      Paint()
        ..shader = ui.Gradient.radial(
          center,
          bloomR,
          [
            warm.withValues(alpha: 0.34 + energy * 0.16 + tap * 0.18),
            cool.withValues(alpha: 0.10),
            const Color(0x00000000),
          ],
          const [0.42, 0.72, 1],
        ),
    );

    // Polished rim. The circle edge is anti-aliased by the canvas.
    final rim = Rect.fromCircle(center: center, radius: radius);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = ui.Gradient.linear(
          rim.topLeft,
          rim.bottomRight,
          const [
            Color(0xFFF7F4EE),
            Color(0xFFB7B3AE),
            Color(0xFF6E7278),
            Color(0xFFE7E2DA),
          ],
          const [0, 0.38, 0.72, 1],
        ),
    );

    // Moving iridescent ring, inset from the rim so both edges stay clean.
    final ringR = radius * 0.86;
    canvas.drawCircle(
      center,
      ringR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = radius * 0.145
        ..isAntiAlias = true
        ..shader = ui.Gradient.sweep(
          center,
          const [
            Color(0xFF7AF0FF),
            Color(0xFF7C6CFF),
            Color(0xFFFF6AD5),
            Color(0xFFFFC46A),
            Color(0xFF7CFFB2),
            Color(0xFF7AF0FF),
          ],
          const [0, 0.2, 0.42, 0.62, 0.82, 1],
          TileMode.clamp,
          spin * 1.15,
          spin * 1.15 + math.pi * 2,
        ),
    );

    // Inner glass.
    final glassR = radius * 0.74;
    final glass = Rect.fromCircle(center: center, radius: glassR);
    canvas.drawCircle(
      center,
      glassR,
      Paint()
        ..shader = ui.Gradient.radial(
          center.translate(-glassR * 0.22, -glassR * 0.28),
          glassR * 1.25,
          const [Color(0xFF1A2438), Color(0xFF070B14), Color(0xFF02040A)],
          const [0, 0.55, 1],
        ),
    );

    canvas.save();
    canvas.clipPath(Path()..addOval(glass));

    // Flowing light inside the orb.
    final blobs = <(double, double, double, Color)>[
      (0.00, 0.55, 0.42, warm),
      (1.70, 0.72, 0.36, cool),
      (3.10, 0.48, 0.34, const Color(0xFFFFD27A)),
      (4.60, 0.64, 0.30, const Color(0xFFE7F7FF)),
    ];
    for (final blob in blobs) {
      final phase = blob.$1;
      final orbit = glassR * blob.$2;
      final blobR = glassR * blob.$3 * (1 + energy * 0.12 + surge * 0.08);
      final p = center +
          Offset(
            math.cos(spin * 0.9 + phase) * orbit * 0.55,
            math.sin(spin * 1.15 + phase * 1.3) * orbit * 0.42,
          );
      canvas.drawCircle(
        p,
        blobR,
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = ui.Gradient.radial(
            p,
            blobR,
            [
              blob.$4.withValues(alpha: 0.55 + energy * 0.2 + typed * 0.15),
              blob.$4.withValues(alpha: 0),
            ],
          ),
      );
    }

    // A bright ribbon that travels across the glass.
    final ribbon = Paint()
      ..blendMode = BlendMode.plus
      ..shader = ui.Gradient.linear(
        center.translate(-glassR, math.sin(spin) * glassR * 0.4),
        center.translate(glassR, math.cos(spin * 0.8) * glassR * 0.4),
        [
          const Color(0x00FFFFFF),
          Colors.white.withValues(alpha: 0.22 + energy * 0.12),
          const Color(0x00FFFFFF),
        ],
        const [0.28, 0.5, 0.72],
      );
    canvas.drawRect(glass, ribbon);
    canvas.restore();

    // Specular highlight, drifting slowly.
    final spec = center.translate(
      -glassR * 0.28 + math.sin(spin * 0.35) * glassR * 0.06,
      -glassR * 0.34,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: spec,
        width: glassR * 0.62,
        height: glassR * 0.28,
      ),
      Paint()
        ..shader = ui.Gradient.radial(
          spec,
          glassR * 0.34,
          [
            Colors.white.withValues(alpha: 0.55),
            Colors.white.withValues(alpha: 0),
          ],
        ),
    );

    _paintMark(canvas, center, glassR, sent ? 0.95 : 0.88);

    // Tap ripple and continue surge.
    if (tap > 0) {
      canvas.drawCircle(
        center,
        radius * (0.72 + (1 - tap) * 0.42),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..color = Colors.white.withValues(alpha: 0.55 * tap),
      );
    }
    if (surge > 0) {
      canvas.drawCircle(
        center,
        radius * (0.9 + (1 - surge) * 0.28),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = warm.withValues(alpha: 0.7 * surge),
      );
    }
  }

  void _paintMark(Canvas canvas, Offset center, double glassR, double alpha) {
    final barW = glassR * 0.075;
    final barH = glassR * 0.42;
    final gap = glassR * 0.13;
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: alpha)
      ..isAntiAlias = true;
    for (var i = -1; i <= 1; i++) {
      final rect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: center.translate(i * gap, glassR * 0.02),
          width: barW,
          height: barH,
        ),
        Radius.circular(barW),
      );
      canvas.drawRRect(rect, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _RequestOrbPainter oldDelegate) {
    return oldDelegate.shader != shader ||
        oldDelegate.time != time ||
        oldDelegate.energy != energy ||
        oldDelegate.kind != kind ||
        oldDelegate.step != step ||
        oldDelegate.hasError != hasError ||
        oldDelegate.tap != tap ||
        oldDelegate.typed != typed ||
        oldDelegate.surge != surge;
  }
}
