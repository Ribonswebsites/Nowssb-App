/// The routine time page. Dark glass over a soft blurred coral backdrop:
/// a thin clock, two minute pills, a plain hour, a wide tick dial, and the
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
        : Colors.white.withValues(alpha: 0.46);
    return Scaffold(
      backgroundColor:
          grove ? const Color(0xFFF7F6F2) : const Color(0xFF14080A),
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
                    Color(0x99000000),
                    Color(0xA6000000),
                    Color(0xC7120306),
                    Color(0xF00A0204),
                  ],
                  stops: [0, 0.28, 0.62, 1],
                ),
              ),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(-1.15, 0.05),
                  radius: 0.72,
                  colors: [Color(0x73E23A45), Color(0x00E23A45)],
                ),
              ),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(1.18, -0.72),
                  radius: 0.7,
                  colors: [Color(0x80E23A45), Color(0x00E23A45)],
                ),
              ),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(1.2, 0.55),
                  radius: 0.55,
                  colors: [Color(0x66C4323C), Color(0x00C4323C)],
                ),
              ),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0, 0.78),
                  radius: 0.85,
                  colors: [Color(0xF2080405), Color(0x00080405)],
                ),
              ),
            ),
            // Same triangle lattice as the first Time rebuild, drawn over the
            // backdrop and under the glass so the lines stay visible.
            const Positioned.fill(child: CustomPaint(painter: _MeshPainter())),
          ],
          SafeArea(
            bottom: false,
            child: LayoutBuilder(
              builder: (context, box) {
                final compact = box.maxHeight < 700;
                final clockSize = compact ? 58.0 : 74.0;
                final pillH = compact ? 64.0 : 76.0;
                final dialH = compact ? 248.0 : 318.0;
                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(10, 4, 10, 0),
                      child: SizedBox(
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
                    ),
                    SizedBox(height: compact ? 18 : 36),
                    Text(
                      _clock,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        color: ink,
                        fontSize: clockSize,
                        fontWeight: FontWeight.w300,
                        letterSpacing: -1.6,
                        height: 1,
                      ),
                    ),
                    SizedBox(height: compact ? 10 : 14),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 36),
                      child: Text(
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
                    ),
                    SizedBox(height: compact ? 18 : 28),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 22),
                      child: Row(
                        children: [
                          Expanded(
                            child: _MinPill(
                              key: const ValueKey('routine-time-minus'),
                              label: '-1 min',
                              height: pillH,
                              onTap: () => _shift(-1),
                            ),
                          ),
                          const SizedBox(width: 12),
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
                    ),
                    const Spacer(),
                    Text(
                      'Hour',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        color: grove
                            ? kGroveDeep
                            : Colors.white.withValues(alpha: 0.94),
                        fontSize: 16,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '$hour',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        color: ink,
                        fontSize: compact ? 40 : 48,
                        fontWeight: FontWeight.w300,
                        height: 1,
                      ),
                    ),
                    const SizedBox(height: 6),
                    CustomPaint(
                      size: const Size(10, 7),
                      painter: _PointerPainter(
                        grove ? kGroveDeep : Colors.white,
                      ),
                    ),
                    SizedBox(
                      height: dialH,
                      width: double.infinity,
                      child: _DialStage(
                        hour: hour,
                        minute: _minute % 60,
                        grove: grove,
                        ink: ink,
                        compact: compact,
                        onMinute: (m) =>
                            setState(() => _minute = hour * 60 + m),
                        onHourDown: () => _shift(-60),
                        onHourUp: () => _shift(60),
                        onMinus5: () => _shift(-5),
                        onPlus5: () => _shift(5),
                        onSave: () => Navigator.of(context).pop(_minute),
                      ),
                    ),
                  ],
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
      {super.key, required this.label, required this.onTap, this.height = 76});
  final String label;
  final VoidCallback onTap;
  final double height;

  @override
  Widget build(BuildContext context) {
    final grove = groveOn;
    final radius = height / 2;
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
          child: Container(
            height: height,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: grove
                    ? [
                        kGroveSage.withValues(alpha: 0.55),
                        kGroveSage.withValues(alpha: 0.32),
                      ]
                    : [
                        Colors.white.withValues(alpha: 0.08),
                        Colors.white.withValues(alpha: 0.03),
                      ],
              ),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontFamily: 'Inter',
                color:
                    grove ? kGroveCream : Colors.white.withValues(alpha: 0.82),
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

class _PointerPainter extends CustomPainter {
  _PointerPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_PointerPainter old) => old.color != color;
}

/// Bottom stage: a wide tick arc that leaves both screen edges, a curved
/// frosted pane under that arc, the centre line, rotated neighbour hours,
/// and the session controls.
class _DialStage extends StatelessWidget {
  const _DialStage({
    required this.hour,
    required this.minute,
    required this.grove,
    required this.ink,
    required this.compact,
    required this.onMinute,
    required this.onHourDown,
    required this.onHourUp,
    required this.onMinus5,
    required this.onPlus5,
    required this.onSave,
  });

  final int hour;
  final int minute;
  final bool grove;
  final Color ink;
  final bool compact;
  final ValueChanged<int> onMinute;
  final VoidCallback onHourDown;
  final VoidCallback onHourUp;
  final VoidCallback onMinus5;
  final VoidCallback onPlus5;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final size = Size(box.maxWidth, box.maxHeight);
      final geo = _ArcGeo(size);
      final btn = compact ? 52.0 : 58.0;
      final bottomPad = MediaQuery.paddingOf(context).bottom;
      return Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: CustomPaint(painter: _GlassDiscPainter(geo, grove)),
          ),
          Positioned.fill(
            child: ClipPath(
              clipper: _GlassDiscClipper(geo),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 26, sigmaY: 26),
                child: const ColoredBox(color: Color(0x1AFFFFFF)),
              ),
            ),
          ),
          Positioned.fill(
            child: _MinuteDial(
              minute: minute,
              grove: grove,
              geo: geo,
              onMinute: onMinute,
            ),
          ),
          _ArcHour(
            label: '${(hour + 23) % 24}',
            anchor: Offset(58, geo.yOnArc(58) - 28),
            angle: -0.58,
            color: grove
                ? kGroveDeep.withValues(alpha: 0.32)
                : Colors.white.withValues(alpha: 0.28),
          ),
          _ArcHour(
            label: '${(hour + 1) % 24}',
            anchor: Offset(size.width - 58, geo.yOnArc(size.width - 58) - 28),
            angle: 0.58,
            color: grove
                ? kGroveDeep.withValues(alpha: 0.32)
                : Colors.white.withValues(alpha: 0.28),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: geo.apexY + (compact ? 36 : 52),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _ChevronHit(
                  key: const ValueKey('routine-time-hour-down'),
                  mark: '«',
                  color: ink,
                  onTap: onHourDown,
                ),
                SizedBox(width: compact ? 52 : 68),
                _ChevronHit(
                  key: const ValueKey('routine-time-hour-up'),
                  mark: '»',
                  color: ink,
                  onTap: onHourUp,
                ),
              ],
            ),
          ),
          Positioned(
            left: 28,
            right: 28,
            bottom: 16 + bottomPad,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _GlassCircle(
                  key: const ValueKey('routine-time-minus-5'),
                  size: btn,
                  onTap: onMinus5,
                  child: _MusicPlusIcon(color: ink),
                ),
                _GlassCircle(
                  key: const ValueKey('routine-time-save'),
                  size: btn,
                  onTap: onSave,
                  child: _PlayOutlineIcon(color: ink),
                ),
                _GlassCircle(
                  key: const ValueKey('routine-time-plus-5'),
                  size: btn,
                  onTap: onPlus5,
                  child: _SessionMarkIcon(color: ink),
                ),
              ],
            ),
          ),
        ],
      );
    });
  }
}

/// Nearly a semicircle. Ticks sit on [radius]; the glass disc is concentric
/// and inset by a gap of about two tick lengths.
class _ArcGeo {
  _ArcGeo(this.size)
      : radius = size.width * 0.54,
        tickLen = 9,
        gap = 17,
        center = Offset(size.width / 2, size.width * 0.54 + 18);

  final Size size;
  final double radius;
  final double tickLen;
  final double gap;
  final Offset center;

  double get glassRadius => radius - tickLen - gap;
  double get apexY => center.dy - radius;
  double get glassApexY => center.dy - glassRadius;

  double yOnArc(double x) {
    final dx = x - center.dx;
    final inside = radius * radius - dx * dx;
    if (inside <= 0) return center.dy;
    return center.dy - math.sqrt(inside);
  }
}

class _GlassDiscClipper extends CustomClipper<Path> {
  _GlassDiscClipper(this.geo);
  final _ArcGeo geo;

  @override
  Path getClip(Size size) {
    // One circle, continuing off the bottom. No flat shelf past the arc.
    return Path()
      ..addOval(Rect.fromCircle(center: geo.center, radius: geo.glassRadius));
  }

  @override
  bool shouldReclip(_GlassDiscClipper old) =>
      old.geo.glassRadius != geo.glassRadius || old.geo.center != geo.center;
}

/// Soft warm disc with no hard rim, so the edge glow stays visible beside it.
class _GlassDiscPainter extends CustomPainter {
  _GlassDiscPainter(this.geo, this.grove);
  final _ArcGeo geo;
  final bool grove;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCircle(center: geo.center, radius: geo.glassRadius);
    final paint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0, -0.15),
        colors: grove
            ? [const Color(0xE6F7F6F2), const Color(0x99F4F1EA)]
            : [
                const Color(0x24F3E4E2),
                const Color(0x18E8D4D0),
                const Color(0x10FFFFFF),
              ],
        stops: grove ? const [0.7, 1] : const [0.0, 0.72, 1],
      ).createShader(rect);
    canvas.drawCircle(geo.center, geo.glassRadius, paint);
    // Faint highlight along the top rim only.
    final rim = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..shader = SweepGradient(
        startAngle: math.pi,
        endAngle: math.pi * 2,
        colors: grove
            ? [const Color(0x00FFFFFF), const Color(0x66FFFFFF), const Color(0x00FFFFFF)]
            : [const Color(0x00FFFFFF), const Color(0x33FFFFFF), const Color(0x00FFFFFF)],
      ).createShader(rect);
    canvas.drawArc(rect.deflate(0.6), math.pi * 1.08, math.pi * 0.84, false, rim);
  }

  @override
  bool shouldRepaint(_GlassDiscPainter old) =>
      old.grove != grove || old.geo.glassRadius != geo.glassRadius;
}

class _ArcHour extends StatelessWidget {
  const _ArcHour({
    required this.label,
    required this.anchor,
    required this.angle,
    required this.color,
  });

  final String label;
  final Offset anchor;
  final double angle;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: anchor.dx - 22,
      top: anchor.dy - 32,
      child: Transform.rotate(
        angle: angle,
        child: Column(
          children: [
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Inter',
                color: color,
                fontSize: 28,
                fontWeight: FontWeight.w300,
                height: 1,
              ),
            ),
            const SizedBox(height: 5),
            Container(
              width: 4,
              height: 4,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChevronHit extends StatelessWidget {
  const _ChevronHit(
      {super.key,
      required this.mark,
      required this.color,
      required this.onTap});
  final String mark;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: 48,
        height: 44,
        child: Center(
          child: Text(
            mark,
            style: TextStyle(
              fontFamily: 'Inter',
              color: color.withValues(alpha: 0.94),
              fontSize: 22,
              fontWeight: FontWeight.w300,
              height: 1,
              letterSpacing: -1,
            ),
          ),
        ),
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
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: grove
                    ? [
                        kGroveSage.withValues(alpha: 0.62),
                        kGroveDeep.withValues(alpha: 0.40),
                      ]
                    : [
                        Colors.white.withValues(alpha: 0.10),
                        Colors.white.withValues(alpha: 0.035),
                      ],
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
    required this.geo,
    required this.onMinute,
  });
  final int minute;
  final bool grove;
  final _ArcGeo geo;
  final ValueChanged<int> onMinute;

  void _hit(Offset local) {
    final v = local - geo.center;
    var a = math.atan2(-v.dy, v.dx);
    if (a < 0) a = a < -math.pi / 2 ? math.pi : 0;
    final t = (math.pi - a) / math.pi;
    onMinute((t.clamp(0.0, 1.0) * 59).round().clamp(0, 59));
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (d) => _hit(d.localPosition),
      onPanUpdate: (d) => _hit(d.localPosition),
      child: CustomPaint(
        painter: _DialPainter(minute / 59, grove, geo),
      ),
    );
  }
}

class _DialPainter extends CustomPainter {
  _DialPainter(this.t, this.grove, this.geo);
  final double t;
  final bool grove;
  final _ArcGeo geo;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    const ticks = 56;
    // A half turn, slightly past the sides so the arc stays round and still
    // reaches both screen edges.
    const start = math.pi + 0.08;
    const sweep = math.pi + 0.16;
    for (var i = 0; i <= ticks; i++) {
      final a = start - (i / ticks) * sweep;
      final inner = geo.radius - geo.tickLen;
      final on = i / ticks <= t + 0.01;
      paint
        ..strokeWidth = 1.15
        ..color = grove
            ? (on ? kGroveDeep : const Color(0x665F8D6A))
            : (on ? const Color(0xF2FFFFFF) : const Color(0x99FFFFFF));
      canvas.drawLine(
        geo.center + Offset(math.cos(a), -math.sin(a)) * inner,
        geo.center + Offset(math.cos(a), -math.sin(a)) * geo.radius,
        paint,
      );
    }

    // Faint dotted line from the top of the glass disc down the dial.
    final dot = Paint()
      ..color = grove
          ? kGroveDeep.withValues(alpha: 0.28)
          : Colors.white.withValues(alpha: 0.22);
    for (var y = geo.glassApexY + 4; y < size.height - 36; y += 7) {
      canvas.drawCircle(Offset(geo.center.dx, y), 0.9, dot);
    }
  }

  @override
  bool shouldRepaint(_DialPainter old) =>
      old.t != t || old.grove != grove || old.geo.radius != geo.radius;
}

/// Triangle lattice from the first Time rebuild. Same step, stroke, and
/// line colour, so the pattern reads the way it did on that screen.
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
