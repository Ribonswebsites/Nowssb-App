/// The routine time page. A thin clock over a blurred coral glow, two tall
/// minute pills, the hour, and a wide tick dial with the session controls.
library;

import 'dart:math' as math;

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
    return Scaffold(
      backgroundColor:
          grove ? const Color(0xFFF7F6F2) : const Color(0xFF070304),
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (grove) ...[
            const ColoredBox(color: Color(0xFFF7F6F2)),
            const SculptTreeBackdrop(),
            const Positioned.fill(child: GroveCornerFoliage()),
          ] else
            const _RedGlowBackdrop(),
          SafeArea(
            bottom: false,
            child: LayoutBuilder(
              builder: (context, box) {
                final w = box.maxWidth;
                final h = box.maxHeight;
                final compact = h < 700;
                // Sizes follow the reference screen width.
                final clockSize = w * (compact ? 0.152 : 0.174);
                final pillH = w * (compact ? 0.196 : 0.252);
                final pillGap = w * 0.046;
                final side = w * 0.054;
                return Column(
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(w * 0.02, 2, w * 0.02, 0),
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
                                  fontSize: 16,
                                  fontWeight: FontWeight.w400,
                                  letterSpacing: -0.1,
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
                    SizedBox(height: compact ? h * 0.02 : h * 0.048),
                    Text(
                      _clock,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        color: ink,
                        fontSize: clockSize,
                        fontWeight: FontWeight.w300,
                        letterSpacing: -1.2,
                        height: 1,
                      ),
                    ),
                    SizedBox(height: compact ? 8 : h * 0.028),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: w * 0.12),
                      child: Text(
                        'Set the time your routine starts.\nIt stays on these minutes.\nUse the dial to fine-tune.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          color: grove
                              ? kGroveDeep.withValues(alpha: 0.62)
                              : Colors.white.withValues(alpha: 0.38),
                          fontSize: compact ? 11.5 : 12.5,
                          height: 1.38,
                          fontWeight: FontWeight.w300,
                        ),
                      ),
                    ),
                    SizedBox(height: compact ? 12 : h * 0.032),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: side),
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
                          SizedBox(width: pillGap),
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
                            : Colors.white.withValues(alpha: 0.92),
                        fontSize: compact ? 15 : 17,
                        fontWeight: FontWeight.w400,
                        height: 1,
                      ),
                    ),
                    SizedBox(height: compact ? 8 : 12),
                    Text(
                      '$hour',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        color: ink,
                        fontSize: compact ? 32 : w * 0.100,
                        fontWeight: FontWeight.w300,
                        height: 1,
                      ),
                    ),
                    const SizedBox(height: 6),
                    CustomPaint(
                      size: Size(w * 0.020, w * 0.014),
                      painter: _PointerPainter(
                        grove ? kGroveDeep : Colors.white.withValues(alpha: 0.92),
                      ),
                    ),
                    SizedBox(height: compact ? 2 : 6),
                    SizedBox(
                      height: math.min(
                        compact ? h * 0.40 : w * 0.74,
                        h * 0.46,
                      ),
                      width: double.infinity,
                      child: _DialStage(
                        hour: hour,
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

/// Smooth coral edge glow with a dark arch behind the dial. The picture is
/// already blurred, so this stays a single image draw.
class _RedGlowBackdrop extends StatelessWidget {
  const _RedGlowBackdrop();

  @override
  Widget build(BuildContext context) {
    return const Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: Color(0xFF070304)),
        Image(
          image: AssetImage(_kTimeBg),
          fit: BoxFit.cover,
          alignment: Alignment.center,
          filterQuality: FilterQuality.medium,
          gaplessPlayback: true,
        ),
        // Soften the middle and deepen the bowl behind the dial.
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0, 0.05),
              radius: 0.62,
              colors: [Color(0x33000000), Color(0x00000000)],
            ),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0, 1.05),
              radius: 0.72,
              colors: [Color(0x66080304), Color(0x00080304)],
            ),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(1.2, -0.35),
              radius: 0.55,
              colors: [Color(0x4DE24A52), Color(0x00E24A52)],
            ),
          ),
        ),
      ],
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
        child: Icon(icon, color: color, size: 20),
      ),
    );
  }
}

class _MinPill extends StatelessWidget {
  const _MinPill(
      {super.key, required this.label, required this.onTap, required this.height});
  final String label;
  final VoidCallback onTap;
  final double height;

  @override
  Widget build(BuildContext context) {
    final grove = groveOn;
    final radius = height * 0.40;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: height,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          color: grove
              ? kGroveSage.withValues(alpha: 0.42)
              : const Color(0x22FFFFFF),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Inter',
            color: grove ? kGroveCream : Colors.white.withValues(alpha: 0.78),
            fontSize: 15,
            fontWeight: FontWeight.w300,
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

/// Wide tick arc, faint neighbour hours, lower chevrons, and the three
/// round session controls. The inside of the arc stays open.
class _DialStage extends StatelessWidget {
  const _DialStage({
    required this.hour,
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
      final bottomPad = MediaQuery.paddingOf(context).bottom;
      final btn = size.width * (compact ? 0.128 : 0.146);
      final btnBottom = (compact ? 10.0 : 18.0) + bottomPad;
      final geo = _ArcGeo(size, btn: btn, btnBottom: btnBottom);
      final numeral = grove
          ? kGroveDeep.withValues(alpha: 0.34)
          : Colors.white.withValues(alpha: 0.30);
      return Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: _MinuteDial(
              grove: grove,
              geo: geo,
              onMinute: onMinute,
            ),
          ),
          _ArcHour(
            label: '${(hour + 23) % 24}',
            anchor: Offset(size.width * 0.10, geo.apexY - size.width * 0.01),
            angle: -0.52,
            color: numeral,
            fontSize: size.width * 0.064,
          ),
          _ArcHour(
            label: '${(hour + 1) % 24}',
            anchor: Offset(size.width * 0.90, geo.apexY - size.width * 0.01),
            angle: 0.52,
            color: numeral,
            fontSize: size.width * 0.064,
          ),
          Positioned(
            left: 0,
            right: 0,
            top: geo.apexY + size.width * 0.275,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _ChevronHit(
                  key: const ValueKey('routine-time-hour-down'),
                  mark: '«',
                  color: ink,
                  onTap: onHourDown,
                ),
                SizedBox(width: size.width * 0.16),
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
            left: size.width * 0.07,
            right: size.width * 0.07,
            bottom: btnBottom,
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

/// Arc radius is a little over half the screen, so the ticks leave both
/// edges. The centre sits near the button row.
class _ArcGeo {
  _ArcGeo(this.size, {required double btn, required double btnBottom})
      : radius = size.width * 0.545,
        tickLen = size.width * 0.018,
        center = Offset(
          size.width / 2,
          size.height - btnBottom - btn * 0.42,
        );

  final Size size;
  final double radius;
  final double tickLen;
  final Offset center;

  double get apexY => center.dy - radius;

  double yOnArc(double x) {
    final dx = x - center.dx;
    final inside = radius * radius - dx * dx;
    if (inside <= 0) return center.dy;
    return center.dy - math.sqrt(inside);
  }
}

class _ArcHour extends StatelessWidget {
  const _ArcHour({
    required this.label,
    required this.anchor,
    required this.angle,
    required this.color,
    required this.fontSize,
  });

  final String label;
  final Offset anchor;
  final double angle;
  final Color color;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: anchor.dx - 22,
      top: anchor.dy - fontSize - 8,
      child: Transform.rotate(
        angle: angle,
        child: Column(
          children: [
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Inter',
                color: color,
                fontSize: fontSize,
                fontWeight: FontWeight.w300,
                height: 1,
              ),
            ),
            const SizedBox(height: 4),
            Container(
              width: 3.5,
              height: 3.5,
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
        height: 40,
        child: Center(
          child: Text(
            mark,
            style: TextStyle(
              fontFamily: 'Inter',
              color: color.withValues(alpha: 0.92),
              fontSize: 20,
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
      {super.key, required this.onTap, required this.child, required this.size});
  final VoidCallback onTap;
  final Widget child;
  final double size;

  @override
  Widget build(BuildContext context) {
    final grove = groveOn;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: grove
              ? kGroveSage.withValues(alpha: 0.46)
              : const Color(0x1AFFFFFF),
        ),
        child: child,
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
      width: 24,
      height: 24,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            bottom: 0,
            child: Icon(Icons.music_note_rounded, color: color, size: 20),
          ),
          Positioned(
            right: 0,
            top: 0,
            child: Icon(Icons.add, color: color, size: 11),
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
    return CustomPaint(size: const Size(16, 18), painter: _PlayPainter(color));
  }
}

class _PlayPainter extends CustomPainter {
  _PlayPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width * 0.22, size.height * 0.10)
      ..lineTo(size.width * 0.90, size.height * 0.50)
      ..lineTo(size.width * 0.22, size.height * 0.90)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round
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
        size: const Size(20, 15), painter: _SessionMarkPainter(color));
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
      ..strokeWidth = 1.4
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
    required this.grove,
    required this.geo,
    required this.onMinute,
  });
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
        painter: _DialPainter(grove, geo),
      ),
    );
  }
}

class _DialPainter extends CustomPainter {
  _DialPainter(this.grove, this.geo);
  final bool grove;
  final _ArcGeo geo;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.05
      ..color = grove ? const Color(0x995F8D6A) : const Color(0xB8FFFFFF);
    const ticks = 64;
    // A little past a half turn so the arc stays round and leaves both edges.
    const start = math.pi + 0.18;
    const sweep = math.pi + 0.36;
    for (var i = 0; i <= ticks; i++) {
      final a = start - (i / ticks) * sweep;
      final inner = geo.radius - geo.tickLen;
      final dir = Offset(math.cos(a), -math.sin(a));
      canvas.drawLine(
        geo.center + dir * inner,
        geo.center + dir * geo.radius,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_DialPainter old) =>
      old.grove != grove || old.geo.radius != geo.radius;
}
