/// The routine time page. Same glass layout as the red time screen:
/// a thin clock, two minute pills, an hour, and the dial.
library;

import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Opens the glass time page. Returns minutes from midnight, or null.
Future<int?> openRoutineTimePage(BuildContext context, int minuteOfDay) {
  return Navigator.of(context).push<int>(
    MaterialPageRoute(builder: (_) => RoutineTimePage(minuteOfDay: minuteOfDay)),
  );
}

class RoutineTimePage extends StatefulWidget {
  const RoutineTimePage({super.key, required this.minuteOfDay});
  final int minuteOfDay;

  @override
  State<RoutineTimePage> createState() => _RoutineTimePageState();
}

class _RoutineTimePageState extends State<RoutineTimePage> {
  late int _minute;

  @override
  void initState() {
    super.initState();
    _minute = widget.minuteOfDay.clamp(0, 1439);
  }

  void _shift(int d) {
    HapticFeedback.selectionClick();
    setState(() => _minute = (_minute + d + 1440) % 1440);
  }

  String get _clock {
    final h = (_minute ~/ 60).toString().padLeft(2, '0');
    final m = (_minute % 60).toString().padLeft(2, '0');
    return '$h:$m';
  }

  @override
  Widget build(BuildContext context) {
    final hour = _minute ~/ 60;
    return Scaffold(
      backgroundColor: const Color(0xFF3A0610),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/routine_time_bg.jpg',
            fit: BoxFit.cover,
            alignment: Alignment.center,
          ),
          const BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: ColoredBox(color: Color(0x00000000)),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0.05, 0.05),
                radius: 1.05,
                colors: [
                  Color(0xB3120608),
                  Color(0x6618060A),
                  Color(0x33100608),
                ],
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 6, 22, 16),
              child: Column(
                children: [
                  Row(
                    children: [
                      _GlassDot(
                        icon: Icons.chevron_left_rounded,
                        onTap: () => Navigator.of(context).pop(),
                        size: 36,
                      ),
                      const Expanded(
                        child: Text(
                          'Time',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                      _GlassDot(
                        icon: Icons.close_rounded,
                        onTap: () => Navigator.of(context).pop(),
                        size: 36,
                      ),
                    ],
                  ),
                  const SizedBox(height: 36),
                  Text(
                    _clock,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 72,
                      fontWeight: FontWeight.w300,
                      letterSpacing: -2.4,
                      height: 1,
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: 230,
                    child: Text(
                      'Set the time your routine starts.\nIt stays on these minutes.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.62),
                        fontSize: 13,
                        height: 1.35,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                  const SizedBox(height: 26),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Row(
                      children: [
                        Expanded(child: _MinPill(label: '-1 min', onTap: () => _shift(-1))),
                        const SizedBox(width: 14),
                        Expanded(child: _MinPill(label: '+1 min', onTap: () => _shift(1))),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, box) {
                        return Stack(
                          alignment: Alignment.center,
                          children: [
                            Positioned.fill(
                              child: _MinuteDial(
                                minute: _minute % 60,
                                onMinute: (m) => setState(() => _minute = hour * 60 + m),
                              ),
                            ),
                            Positioned(
                              top: 8,
                              left: 0,
                              right: 0,
                              child: Column(
                                children: [
                                  Text(
                                    'Hour',
                                    style: TextStyle(
                                      color: Colors.white.withValues(alpha: 0.78),
                                      fontSize: 15,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    '$hour',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 40,
                                      fontWeight: FontWeight.w400,
                                      height: 1,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Container(
                                    width: 4,
                                    height: 4,
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.9),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Positioned(
                              top: box.maxHeight * 0.46,
                              left: 0,
                              right: 0,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  _GlassDot(
                                    icon: Icons.keyboard_double_arrow_left_rounded,
                                    onTap: () => _shift(-60),
                                    size: 44,
                                  ),
                                  const SizedBox(width: 28),
                                  _GlassDot(
                                    icon: Icons.keyboard_double_arrow_right_rounded,
                                    onTap: () => _shift(60),
                                    size: 44,
                                  ),
                                ],
                              ),
                            ),
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: 0,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                children: [
                                  _GlassDot(
                                    icon: Icons.music_note_rounded,
                                    onTap: () => _shift(-5),
                                    size: 54,
                                  ),
                                  _GlassDot(
                                    icon: Icons.play_arrow_rounded,
                                    onTap: () => Navigator.of(context).pop(_minute),
                                    size: 64,
                                    filled: true,
                                  ),
                                  _GlassDot(
                                    icon: Icons.photo_camera_outlined,
                                    onTap: () => _shift(5),
                                    size: 54,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MinPill extends StatelessWidget {
  const _MinPill({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
          child: Container(
            height: 72,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.38),
              borderRadius: BorderRadius.circular(32),
              border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
            ),
            child: Text(
              label,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.72),
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassDot extends StatelessWidget {
  const _GlassDot({
    required this.icon,
    required this.onTap,
    this.size = 40,
    this.filled = false,
  });
  final IconData icon;
  final VoidCallback onTap;
  final double size;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: ClipOval(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: filled
                  ? Colors.white.withValues(alpha: 0.22)
                  : Colors.black.withValues(alpha: 0.32),
              border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
            ),
            child: Icon(icon, color: Colors.white, size: size * 0.42),
          ),
        ),
      ),
    );
  }
}

class _MinuteDial extends StatelessWidget {
  const _MinuteDial({required this.minute, required this.onMinute});
  final int minute;
  final ValueChanged<int> onMinute;

  void _hit(Offset local, Size size) {
    final c = Offset(size.width / 2, size.height * 0.86);
    final v = local - c;
    var a = math.atan2(v.dy, v.dx);
    // Arc runs from pi (left) to 0 (right), across the top.
    if (a > 0) a = a > math.pi / 2 ? math.pi : 0;
    final t = (math.pi - a) / math.pi;
    onMinute((t.clamp(0, 1) * 59).round().clamp(0, 59));
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final size = Size(box.maxWidth, box.maxHeight);
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => _hit(d.localPosition, size),
          onPanUpdate: (d) => _hit(d.localPosition, size),
          child: CustomPaint(size: size, painter: _DialPainter(minute / 59)),
        );
      },
    );
  }
}

class _DialPainter extends CustomPainter {
  _DialPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height * 0.86);
    final r = math.min(size.width * 0.46, size.height * 0.42);
    final line = Paint()
      ..color = Colors.white.withValues(alpha: 0.55)
      ..strokeWidth = 1;
    canvas.drawLine(Offset(c.dx, size.height * 0.28), Offset(c.dx, c.dy - 6), line);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i <= 56; i++) {
      final a = math.pi - (i / 56) * math.pi;
      final inner = r - (i % 4 == 0 ? 14 : 8);
      final on = i / 56 <= t + 0.01;
      paint
        ..strokeWidth = i % 4 == 0 ? 1.8 : 1.1
        ..color = on ? const Color(0xFFF4F4F4) : const Color(0x55FFFFFF);
      canvas.drawLine(
        c + Offset(math.cos(a), -math.sin(a)) * inner,
        c + Offset(math.cos(a), -math.sin(a)) * r,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_DialPainter old) => old.t != t;
}
