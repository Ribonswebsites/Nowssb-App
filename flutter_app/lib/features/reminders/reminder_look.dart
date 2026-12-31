/// Reminder look from the rondesignlab setup card: near-black page, a large
/// rounded card with a pink radial glow, a glass On/Off pill, and dot-matrix
/// digits. No photo background.
library;

import 'dart:ui';

import 'package:flutter/material.dart';

abstract final class ReminderLook {
  static const page = Color(0xFF070709);
  static const ink = Color(0xFFFFFFFF);
  static const mute = Color(0xB3FFFFFF);
  static const glass = Color(0x33FFFFFF);
  static const pink = Color(0xFFE2188C);
  static const magenta = Color(0xFFC2186A);
  static const lilac = Color(0xFFD7B4F0);

  static TextStyle text({
    double size = 16,
    FontWeight weight = FontWeight.w500,
    Color color = ink,
    double height = 1.15,
  }) =>
      TextStyle(
        fontFamily: 'Figtree',
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
        decoration: TextDecoration.none,
      );
}

/// Full reminder page: near-black, round glass back, title.
class ReminderScaffold extends StatelessWidget {
  const ReminderScaffold({
    super.key,
    required this.title,
    required this.child,
    this.onBack,
  });

  final String title;
  final Widget child;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    return Scaffold(
      backgroundColor: ReminderLook.page,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: pad.top + 8),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Row(
              children: [
                ReminderGlassBack(
                  key: const ValueKey('reminder-back'),
                  onTap: onBack ?? () => Navigator.of(context).maybePop(),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: ReminderLook.text(size: 28, weight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
          Expanded(child: child),
        ],
      ),
    );
  }
}

class ReminderGlassBack extends StatelessWidget {
  const ReminderGlassBack({super.key, required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: ClipOval(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0x332C2C30),
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0x33FFFFFF)),
            ),
            child: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 20),
          ),
        ),
      ),
    );
  }
}

/// Large rounded reminder card with the pink glow, label, toggle and digits.
class ReminderGlowCard extends StatelessWidget {
  const ReminderGlowCard({
    super.key,
    required this.label,
    required this.on,
    required this.onChanged,
    required this.minute,
    this.onMinute,
    this.toggleKey,
    this.timeKey,
    this.height = 280,
    this.glow = ReminderLook.pink,
  });

  final String label;
  final bool on;
  final ValueChanged<bool> onChanged;
  final int minute;
  final ValueChanged<int>? onMinute;
  final Key? toggleKey;
  final Key? timeKey;
  final double height;
  final Color glow;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(36),
        gradient: RadialGradient(
          center: const Alignment(0, 0.15),
          radius: 0.95,
          colors: [
            glow,
            Color.lerp(glow, ReminderLook.magenta, 0.35)!,
            ReminderLook.lilac,
          ],
          stops: const [0.0, 0.42, 1.0],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 20, 16, 18),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: ReminderLook.text(size: 22, weight: FontWeight.w500),
                  ),
                ),
                ReminderGlassToggle(
                  key: toggleKey,
                  on: on,
                  onChanged: onChanged,
                ),
              ],
            ),
            Expanded(
              child: Center(
                child: Opacity(
                  opacity: on ? 1 : 0.38,
                  child: DotMatrixTime(
                    key: timeKey,
                    minute: minute,
                    onChanged: on && onMinute != null ? onMinute : null,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ReminderGlassToggle extends StatelessWidget {
  const ReminderGlassToggle({
    super.key,
    required this.on,
    required this.onChanged,
  });

  final bool on;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onChanged(!on),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: 36,
            padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
            decoration: BoxDecoration(
              color: const Color(0x55FFFFFF),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0x66FFFFFF)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (on) ...[
                  Text('On', style: ReminderLook.text(size: 14, weight: FontWeight.w600)),
                  const SizedBox(width: 8),
                ],
                Container(
                  width: 28,
                  height: 28,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                ),
                if (!on) ...[
                  const SizedBox(width: 8),
                  Text('Off', style: ReminderLook.text(size: 14, weight: FontWeight.w600)),
                  const SizedBox(width: 6),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// LED-style HH:MM. Drag up or down on the hours or minutes to change them.
class DotMatrixTime extends StatefulWidget {
  const DotMatrixTime({
    super.key,
    required this.minute,
    this.onChanged,
  });

  final int minute;
  final ValueChanged<int>? onChanged;

  @override
  State<DotMatrixTime> createState() => _DotMatrixTimeState();
}

class _DotMatrixTimeState extends State<DotMatrixTime> {
  double _accum = 0;
  bool _hours = true;

  int get _hour => (widget.minute ~/ 60).clamp(0, 23);
  int get _min => (widget.minute % 60).clamp(0, 59);

  void _nudge(int dir) {
    final change = widget.onChanged;
    if (change == null) return;
    if (_hours) {
      final next = (_hour + dir) % 24;
      change((next < 0 ? next + 24 : next) * 60 + _min);
    } else {
      final next = (_min + dir) % 60;
      change(_hour * 60 + (next < 0 ? next + 60 : next));
    }
  }

  @override
  Widget build(BuildContext context) {
    final label =
        '${_hour.toString().padLeft(2, '0')}:${_min.toString().padLeft(2, '0')}';
    return Semantics(
      label: label,
      button: widget.onChanged != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (d) {
          final box = context.findRenderObject() as RenderBox?;
          if (box == null) return;
          _hours = d.localPosition.dx < box.size.width / 2;
        },
        onHorizontalDragStart: (d) {
          _accum = 0;
          final box = context.findRenderObject() as RenderBox?;
          if (box == null) return;
          _hours = d.localPosition.dx < box.size.width / 2;
        },
        onHorizontalDragUpdate: (d) {
          if (widget.onChanged == null) return;
          _accum += d.delta.dx;
          while (_accum >= 16) {
            _accum -= 16;
            _nudge(1);
          }
          while (_accum <= -16) {
            _accum += 16;
            _nudge(-1);
          }
        },
        child: CustomPaint(
          size: const Size(220, 92),
          painter: _DotMatrixPainter(hour: _hour, minute: _min),
        ),
      ),
    );
  }
}

class _DotMatrixPainter extends CustomPainter {
  _DotMatrixPainter({required this.hour, required this.minute});
  final int hour;
  final int minute;

  static const _glyphs = <String, List<int>>{
    '0': [0x0E, 0x11, 0x11, 0x11, 0x11, 0x11, 0x0E],
    '1': [0x04, 0x0C, 0x04, 0x04, 0x04, 0x04, 0x0E],
    '2': [0x0E, 0x11, 0x01, 0x06, 0x08, 0x10, 0x1F],
    '3': [0x0E, 0x11, 0x01, 0x06, 0x01, 0x11, 0x0E],
    '4': [0x02, 0x06, 0x0A, 0x12, 0x1F, 0x02, 0x02],
    '5': [0x1F, 0x10, 0x1E, 0x01, 0x01, 0x11, 0x0E],
    '6': [0x06, 0x08, 0x10, 0x1E, 0x11, 0x11, 0x0E],
    '7': [0x1F, 0x01, 0x02, 0x04, 0x08, 0x08, 0x08],
    '8': [0x0E, 0x11, 0x11, 0x0E, 0x11, 0x11, 0x0E],
    '9': [0x0E, 0x11, 0x11, 0x0F, 0x01, 0x02, 0x0C],
  };

  @override
  void paint(Canvas canvas, Size size) {
    final text =
        '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
    const cols = 5;
    const rows = 7;
    const gap = 1.6;
    final cell = (size.height - gap * (rows - 1)) / rows;
    final glyphW = cols * cell + (cols - 1) * gap;
    final colonW = cell;
    final total = glyphW * 4 + colonW + 18 * 3 + 10;
    var x = (size.width - total) / 2;
    final paint = Paint()..color = const Color(0xF2FFFFFF);
    for (var i = 0; i < text.length; i++) {
      final ch = text[i];
      if (ch == ':') {
        _dot(canvas, paint, x + colonW / 2, size.height * 0.32, cell * 0.38);
        _dot(canvas, paint, x + colonW / 2, size.height * 0.68, cell * 0.38);
        x += colonW + 10;
        continue;
      }
      final rowsBits = _glyphs[ch]!;
      for (var r = 0; r < rows; r++) {
        for (var c = 0; c < cols; c++) {
          final lit = (rowsBits[r] & (1 << (cols - 1 - c))) != 0;
          if (!lit) continue;
          final cx = x + c * (cell + gap) + cell / 2;
          final cy = r * (cell + gap) + cell / 2;
          _dot(canvas, paint, cx, cy, cell * 0.38);
        }
      }
      x += glyphW + 18;
    }
  }

  void _dot(Canvas canvas, Paint paint, double x, double y, double r) {
    canvas.drawCircle(Offset(x, y), r, paint);
  }

  @override
  bool shouldRepaint(covariant _DotMatrixPainter old) =>
      old.hour != hour || old.minute != minute;
}
