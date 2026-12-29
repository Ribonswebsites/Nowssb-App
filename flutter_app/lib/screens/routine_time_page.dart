/// The routine time page. Dark glass over a red photographic backdrop:
/// a thin clock, two minute pills, an hour orb, a tick dial, and the
/// three session controls.
library;

import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/settings.dart';
import '../theme/grove.dart';

const _kTimeBg = 'assets/images/routine_time_bg.jpg';

/// Opens the glass time page. Returns minutes from midnight, or null.
Future<int?> openRoutineTimePage(BuildContext context, int minuteOfDay) {
  return Navigator.of(context).push<int>(
    MaterialPageRoute(
        builder: (_) => RoutineTimePage(minuteOfDay: minuteOfDay)),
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
    final grove = groveOn;
    final ink = grove ? kGroveInk : Colors.white;
    final muted = grove
        ? kGroveDeep.withValues(alpha: 0.72)
        : Colors.white.withValues(alpha: 0.42);
    return Scaffold(
      backgroundColor:
          grove ? const Color(0xFFF7F6F2) : const Color(0xFF6A0C14),
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (grove) ...[
            const ColoredBox(color: Color(0xFFF7F6F2)),
            const SculptTreeBackdrop(),
            const Positioned.fill(child: GroveCornerFoliage()),
          ] else ...[
            Image.asset(
              _kTimeBg,
              fit: BoxFit.cover,
              alignment: Alignment.center,
              filterQuality: FilterQuality.high,
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x73000000),
                    Color(0x4D000000),
                    Color(0xB3120306),
                    Color(0xE60A0204),
                  ],
                  stops: [0, 0.28, 0.62, 1],
                ),
              ),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(-0.95, 0.05),
                  radius: 1.15,
                  colors: [Color(0x66E23A45), Color(0x00000000)],
                ),
              ),
            ),
            const Positioned.fill(child: CustomPaint(painter: _MeshPainter())),
          ],
          SafeArea(
            child: LayoutBuilder(
              builder: (context, box) {
                final compact = box.maxHeight < 700;
                final clockSize = compact ? 56.0 : 72.0;
                final dialH = compact ? 148.0 : 210.0;
                final pillH = compact ? 56.0 : 68.0;
                final orb = compact ? 64.0 : 78.0;
                final btn = compact ? 52.0 : 62.0;
                return Padding(
                  padding: const EdgeInsets.fromLTRB(22, 6, 22, 18),
                  child: Column(
                    children: [
                      SizedBox(
                        height: 44,
                        child: Row(
                          children: [
                            _NavIcon(
                              icon: Icons.arrow_back_ios_new_rounded,
                              color: ink,
                              onTap: () => Navigator.of(context).pop(),
                            ),
                            Expanded(
                              child: Text(
                                'Time',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  color: ink,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w400,
                                  letterSpacing: -0.2,
                                ),
                              ),
                            ),
                            _NavIcon(
                              icon: Icons.close_rounded,
                              color: ink,
                              onTap: () => Navigator.of(context).pop(),
                            ),
                          ],
                        ),
                      ),
                      Spacer(flex: compact ? 1 : 2),
                      Text(
                        _clock,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          color: ink,
                          fontSize: clockSize,
                          fontWeight: FontWeight.w200,
                          letterSpacing: -1.4,
                          height: 1,
                        ),
                      ),
                      SizedBox(height: compact ? 10 : 16),
                      Text(
                        'Set the time your routine starts.\nIt stays on these minutes.\nUse the dial to fine-tune.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          color: muted,
                          fontSize: 13,
                          height: 1.38,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      SizedBox(height: compact ? 16 : 28),
                      Row(
                        children: [
                          Expanded(
                            child: _MinPill(
                              key: const ValueKey('routine-time-minus'),
                              label: '-1 min',
                              height: pillH,
                              onTap: () => _shift(-1),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: _MinPill(
                              key: const ValueKey('routine-time-plus'),
                              label: '+1 min',
                              height: pillH,
                              onTap: () => _shift(1),
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      Text(
                        'Hour',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          color: grove
                              ? kGroveDeep
                              : Colors.white.withValues(alpha: 0.92),
                          fontSize: 16,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 28),
                        child: Row(
                          children: [
                            _SideMark(
                              label: '${(hour + 23) % 24}',
                              color: grove
                                  ? kGroveDeep.withValues(alpha: 0.35)
                                  : Colors.white.withValues(alpha: 0.22),
                            ),
                            const Spacer(),
                            Column(
                              children: [
                                _HourOrb(hour: hour, grove: grove, size: orb),
                                Icon(
                                  Icons.arrow_drop_down_rounded,
                                  size: 18,
                                  color: grove
                                      ? kGroveDeep
                                      : Colors.white.withValues(alpha: 0.9),
                                ),
                              ],
                            ),
                            const Spacer(),
                            _SideMark(
                              label: '${(hour + 1) % 24}',
                              color: grove
                                  ? kGroveDeep.withValues(alpha: 0.35)
                                  : Colors.white.withValues(alpha: 0.22),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(
                        height: dialH,
                        width: double.infinity,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            _MinuteDial(
                              minute: _minute % 60,
                              grove: grove,
                              onMinute: (m) =>
                                  setState(() => _minute = hour * 60 + m),
                            ),
                            Positioned(
                              left: 0,
                              right: 0,
                              top: compact ? 48 : 78,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  _ChevronHit(
                                    key: const ValueKey(
                                        'routine-time-hour-down'),
                                    icon: Icons
                                        .keyboard_double_arrow_left_rounded,
                                    color: ink,
                                    onTap: () => _shift(-60),
                                  ),
                                  const SizedBox(width: 56),
                                  _ChevronHit(
                                    key: const ValueKey('routine-time-hour-up'),
                                    icon: Icons
                                        .keyboard_double_arrow_right_rounded,
                                    color: ink,
                                    onTap: () => _shift(60),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _GlassCircle(
                            key: const ValueKey('routine-time-minus-5'),
                            size: btn,
                            onTap: () => _shift(-5),
                            child: _MusicPlusIcon(color: ink),
                          ),
                          _GlassCircle(
                            key: const ValueKey('routine-time-save'),
                            size: btn,
                            onTap: () => Navigator.of(context).pop(_minute),
                            child: _PlayOutlineIcon(color: ink),
                          ),
                          _GlassCircle(
                            key: const ValueKey('routine-time-plus-5'),
                            size: btn,
                            onTap: () => _shift(5),
                            child: _SessionMarkIcon(color: ink),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _NavIcon extends StatelessWidget {
  const _NavIcon(
      {required this.icon, required this.color, required this.onTap});
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: 44,
        height: 44,
        child: Icon(icon, color: color, size: 22),
      ),
    );
  }
}

class _MinPill extends StatelessWidget {
  const _MinPill(
      {super.key, required this.label, required this.onTap, this.height = 68});
  final String label;
  final VoidCallback onTap;
  final double height;

  @override
  Widget build(BuildContext context) {
    final grove = groveOn;
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
          child: Container(
            height: height,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: grove
                  ? kGroveSage.withValues(alpha: 0.55)
                  : Colors.white.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                color: grove
                    ? const Color(0x66EBE5B9)
                    : Colors.white.withValues(alpha: 0.10),
              ),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontFamily: 'Inter',
                color:
                    grove ? kGroveCream : Colors.white.withValues(alpha: 0.78),
                fontSize: 16,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HourOrb extends StatelessWidget {
  const _HourOrb({required this.hour, required this.grove, this.size = 78});
  final int hour;
  final bool grove;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _OrbPainter(grove: grove),
        child: Center(
          child: Text(
            '$hour',
            style: TextStyle(
              fontFamily: 'Inter',
              color: grove ? kGroveInk : Colors.white,
              fontSize: size * 0.41,
              fontWeight: FontWeight.w300,
              height: 1,
            ),
          ),
        ),
      ),
    );
  }
}

class _OrbPainter extends CustomPainter {
  _OrbPainter({required this.grove});
  final bool grove;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2 - 1.5;
    final fill = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.25, -0.35),
        radius: 0.95,
        colors: grove
            ? [const Color(0x66FFFFFF), kGroveSage.withValues(alpha: 0.55)]
            : [
                const Color(0x33FFFFFF),
                const Color(0x22000000),
                const Color(0x44000000)
              ],
      ).createShader(Rect.fromCircle(center: c, radius: r));
    canvas.drawCircle(c, r, fill);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..color = grove
            ? kGroveDeep.withValues(alpha: 0.45)
            : Colors.white.withValues(alpha: 0.28),
    );
    if (!grove) {
      final glow = Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xCCFF7A2A), Color(0x00FF7A2A)],
        ).createShader(Rect.fromCircle(
            center: Offset(c.dx, c.dy + r * 0.72), radius: r * 0.42));
      canvas.drawCircle(Offset(c.dx, c.dy + r * 0.62), r * 0.28, glow);
    }
  }

  @override
  bool shouldRepaint(_OrbPainter old) => old.grove != grove;
}

class _ChevronHit extends StatelessWidget {
  const _ChevronHit(
      {super.key,
      required this.icon,
      required this.color,
      required this.onTap});
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: 48,
        height: 48,
        child: Icon(icon, color: color.withValues(alpha: 0.92), size: 26),
      ),
    );
  }
}

class _GlassCircle extends StatelessWidget {
  const _GlassCircle(
      {super.key, required this.onTap, required this.child, this.size = 62});
  final VoidCallback onTap;
  final Widget child;
  final double size;

  @override
  Widget build(BuildContext context) {
    final grove = groveOn;
    return GestureDetector(
      onTap: onTap,
      child: ClipOval(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: grove
                  ? kGroveSage.withValues(alpha: 0.7)
                  : Colors.white.withValues(alpha: 0.08),
              border: Border.all(
                color: grove
                    ? const Color(0x66EBE5B9)
                    : Colors.white.withValues(alpha: 0.12),
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _MusicPlusIcon extends StatelessWidget {
  const _MusicPlusIcon({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 26,
      height: 26,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            bottom: 0,
            child: Icon(Icons.music_note_rounded, color: color, size: 22),
          ),
          Positioned(
            right: 0,
            top: 0,
            child: Icon(Icons.add, color: color, size: 12),
          ),
        ],
      ),
    );
  }
}

class _PlayOutlineIcon extends StatelessWidget {
  const _PlayOutlineIcon({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: const Size(18, 20), painter: _PlayPainter(color));
  }
}

class _PlayPainter extends CustomPainter {
  _PlayPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width * 0.18, size.height * 0.08)
      ..lineTo(size.width * 0.92, size.height * 0.50)
      ..lineTo(size.width * 0.18, size.height * 0.92)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_PlayPainter old) => old.color != color;
}

class _SessionMarkIcon extends StatelessWidget {
  const _SessionMarkIcon({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
        size: const Size(22, 16), painter: _SessionMarkPainter(color));
  }
}

class _SessionMarkPainter extends CustomPainter {
  _SessionMarkPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndRadius(
      Rect.fromLTWH(0.8, 1.2, size.width - 5.2, size.height - 2.4),
      const Radius.circular(3.2),
    );
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = color;
    canvas.drawRRect(r, p);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(3.4, 4.0, size.width - 12.4, size.height - 8.0),
        const Radius.circular(1.4),
      ),
      Paint()..color = color,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
            size.width - 3.6, size.height * 0.32, 2.4, size.height * 0.36),
        const Radius.circular(0.8),
      ),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_SessionMarkPainter old) => old.color != color;
}

class _MinuteDial extends StatelessWidget {
  const _MinuteDial({
    required this.minute,
    required this.grove,
    required this.onMinute,
  });
  final int minute;
  final bool grove;
  final ValueChanged<int> onMinute;

  void _hit(Offset local, Size size) {
    final c = Offset(size.width / 2, size.height * 0.94);
    final v = local - c;
    var a = math.atan2(-v.dy, v.dx);
    if (a < 0) a = a < -math.pi / 2 ? math.pi : 0;
    final t = (math.pi - a) / math.pi;
    onMinute((t.clamp(0.0, 1.0) * 59).round().clamp(0, 59));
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
          child: CustomPaint(
              size: size, painter: _DialPainter(minute / 59, grove)),
        );
      },
    );
  }
}

class _SideMark extends StatelessWidget {
  const _SideMark({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            fontFamily: 'Inter',
            color: color,
            fontSize: 22,
            fontWeight: FontWeight.w300,
            height: 1,
          ),
        ),
        const SizedBox(height: 4),
        Container(
          width: 4,
          height: 4,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
      ],
    );
  }
}

class _DialPainter extends CustomPainter {
  _DialPainter(this.t, this.grove);
  final double t;
  final bool grove;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height * 0.94);
    final r = math.min(size.width * 0.48, size.height * 0.88);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    const ticks = 64;
    for (var i = 0; i <= ticks; i++) {
      final a = math.pi - (i / ticks) * math.pi;
      final major = i % 4 == 0;
      final inner = r - (major ? 14 : 9);
      final on = i / ticks <= t + 0.01;
      paint
        ..strokeWidth = major ? 1.7 : 1.15
        ..color = grove
            ? (on ? kGroveDeep : const Color(0x665F8D6A))
            : (on ? const Color(0xE6FFFFFF) : const Color(0x73FFFFFF));
      canvas.drawLine(
        c + Offset(math.cos(a), -math.sin(a)) * inner,
        c + Offset(math.cos(a), -math.sin(a)) * r,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_DialPainter old) => old.t != t || old.grove != grove;
}

class _MeshPainter extends CustomPainter {
  const _MeshPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.6
      ..color = const Color(0x0FFFFFFF);
    const step = 28.0;
    for (var y = -step; y < size.height + step; y += step) {
      for (var x = -step; x < size.width + step; x += step) {
        final ox = ((y / step).floor().isOdd) ? step / 2 : 0.0;
        final p1 = Offset(x + ox, y);
        final p2 = Offset(x + ox + step, y);
        final p3 = Offset(x + ox + step / 2, y + step * 0.86);
        canvas.drawLine(p1, p2, paint);
        canvas.drawLine(p2, p3, paint);
        canvas.drawLine(p3, p1, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
