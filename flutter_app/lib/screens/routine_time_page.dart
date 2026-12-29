/// The routine time page. Same glass layout as the red time screen:
/// a thin clock, two minute pills, an hour, and the dial.
library;

import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/settings.dart';
import '../theme/grove.dart';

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
    return ListenableBuilder(
      listenable: Settings.instance,
      builder: (context, _) => _page(context),
    );
  }

  Widget _page(BuildContext context) {
    final hour = _minute ~/ 60;
    final ink = groveOn ? kGroveInk : Colors.white;
    final muted = groveOn ? kGroveDeep : Colors.white.withValues(alpha: 0.55);
    return Scaffold(
      backgroundColor: groveOn ? const Color(0xFFF7F6F2) : const Color(0xFF8E1224),
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (groveOn) ...[
            const ColoredBox(color: Color(0xFFF7F6F2)),
            const SculptTreeBackdrop(),
            const Positioned.fill(child: GroveCornerFoliage()),
          ] else
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0, -0.15),
                  radius: 1.05,
                  colors: [Color(0xFFE23A45), Color(0xFF9B1524), Color(0xFF4A0610)],
                ),
              ),
            ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 8, 22, 18),
              child: Column(
                children: [
                  Row(
                    children: [
                      _GlassDot(
                        icon: Icons.chevron_left_rounded,
                        onTap: () => Navigator.of(context).pop(),
                      ),
                      Expanded(
                        child: Text(
                          'Time',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: ink,
                            fontSize: 17,
                            fontWeight: FontWeight.w500,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                      _GlassDot(
                        icon: Icons.close_rounded,
                        onTap: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    _clock,
                    style: TextStyle(
                      color: ink,
                      fontSize: 76,
                      fontWeight: FontWeight.w300,
                      letterSpacing: -2,
                      height: 1,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Set the time your routine starts.\nIt stays on these minutes.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: muted,
                      fontSize: 13,
                      height: 1.35,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                  const SizedBox(height: 28),
                  Row(
                    children: [
                      Expanded(child: _MinPill(label: '-1 min', onTap: () => _shift(-1))),
                      const SizedBox(width: 14),
                      Expanded(child: _MinPill(label: '+1 min', onTap: () => _shift(1))),
                    ],
                  ),
                  const SizedBox(height: 28),
                  Text(
                    'Hour',
                    style: TextStyle(
                      color: groveOn ? kGroveDeep : Colors.white.withValues(alpha: 0.72),
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '$hour',
                    style: TextStyle(
                      color: ink,
                      fontSize: 42,
                      fontWeight: FontWeight.w400,
                      height: 1,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(
                      color: groveOn ? kGroveDeep : Colors.white.withValues(alpha: 0.8),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 168,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Positioned.fill(
                          child: _MinuteDial(
                            minute: _minute % 60,
                            onMinute: (m) => setState(() => _minute = hour * 60 + m),
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _GlassDot(
                              icon: Icons.keyboard_double_arrow_left_rounded,
                              onTap: () => _shift(-60),
                              size: 42,
                            ),
                            const SizedBox(width: 36),
                            _GlassDot(
                              icon: Icons.keyboard_double_arrow_right_rounded,
                              onTap: () => _shift(60),
                              size: 42,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _GlassDot(
                        icon: Icons.music_note_rounded,
                        onTap: () => _shift(-5),
                        size: 58,
                      ),
                      _GlassDot(
                        icon: Icons.play_arrow_rounded,
                        onTap: () => Navigator.of(context).pop(_minute),
                        size: 68,
                        filled: true,
                      ),
                      _GlassDot(
                        icon: Icons.radio_button_checked_rounded,
                        onTap: () => _shift(5),
                        size: 58,
                      ),
                    ],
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
        borderRadius: BorderRadius.circular(22),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            height: 64,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: groveOn ? kGroveSage : Colors.black.withValues(alpha: 0.28),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: groveOn ? const Color(0x66EBE5B9) : Colors.white.withValues(alpha: 0.08)),
            ),
            child: Text(
              label,
              style: TextStyle(
                color: groveOn ? kGroveCream : Colors.white.withValues(alpha: 0.72),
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
              color: groveOn
                  ? (filled ? kGroveDeep : kGroveSage)
                  : filled
                      ? Colors.white.withValues(alpha: 0.16)
                      : Colors.black.withValues(alpha: 0.28),
              border: Border.all(color: groveOn ? const Color(0x66EBE5B9) : Colors.white.withValues(alpha: 0.1)),
            ),
            child: Icon(icon, color: groveOn ? kGroveCream : Colors.white, size: size * 0.42),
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
    final c = Offset(size.width / 2, size.height * 0.92);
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
    final c = Offset(size.width / 2, size.height * 0.92);
    final r = size.width * 0.46;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i <= 48; i++) {
      final a = math.pi - (i / 48) * math.pi;
      final inner = r - (i % 4 == 0 ? 16 : 10);
      final on = i / 48 <= t + 0.01;
      paint
        ..strokeWidth = i % 4 == 0 ? 2.2 : 1.2
        ..color = groveOn
            ? (on ? kGroveDeep : const Color(0x665F8D6A))
            : (on ? const Color(0xFFF2F2F2) : const Color(0x66FFFFFF));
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
