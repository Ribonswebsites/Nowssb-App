/// Sotto Dark Liquid Glass Design System — matched dot-to-dot to Instagram
/// DhDj3aHDZyu (slides 1–8) with authentic Apple iOS 26 Liquid Glass optics.
library;

import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../data/app_haptics.dart';

const kSottoBg = Color(0xFF000000);
const kSottoWhite = Color(0xFFF6F6F8);
const kSottoMuted = Color(0xFF8A8A93);
const kSottoAmber = Color(0xFFFFB84D);
const kSottoRose = Color(0xFFFF4F8B);
const kSottoIndigo = Color(0xFF2834A6);
const kSottoPeach = Color(0xFFD68D84);

/// Multi-stop specular rim painter for authentic iOS 26 Liquid Glass edges.
class LiquidGlassRimPainter extends CustomPainter {
  const LiquidGlassRimPainter({
    required this.radius,
    this.strokeWidth = 1.2,
    this.topLeftColor = const Color(0x66FFFFFF),
    this.bottomRightColor = const Color(0x40FFFFFF),
    this.midColor = const Color(0x14FFFFFF),
  });

  final double radius;
  final double strokeWidth;
  final Color topLeftColor;
  final Color bottomRightColor;
  final Color midColor;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(
      strokeWidth / 2,
      strokeWidth / 2,
      math.max(0, size.width - strokeWidth),
      math.max(0, size.height - strokeWidth),
    );
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        stops: const [0.0, 0.34, 0.66, 1.0],
        colors: [
          topLeftColor,
          midColor,
          const Color(0x0DFFFFFF),
          bottomRightColor,
        ],
      ).createShader(rect);
    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(covariant LiquidGlassRimPainter old) =>
      old.radius != radius ||
      old.strokeWidth != strokeWidth ||
      old.topLeftColor != topLeftColor ||
      old.bottomRightColor != bottomRightColor;
}

/// Authentic iOS 26 Liquid Glass surface.
class LiquidGlassSurface extends StatelessWidget {
  const LiquidGlassSurface({
    super.key,
    required this.child,
    this.radius = 999,
    this.blur = 28,
    this.padding,
    this.tint = const Color(0x66121418),
    this.sheenOpacity = 0.14,
    this.rimWidth = 1.2,
    this.elevated = true,
    this.gradient,
    this.topLeftRim = const Color(0x66FFFFFF),
    this.bottomRightRim = const Color(0x40FFFFFF),
  });

  final Widget child;
  final double radius;
  final double blur;
  final EdgeInsetsGeometry? padding;
  final Color tint;
  final double sheenOpacity;
  final double rimWidth;
  final bool elevated;
  final Gradient? gradient;
  final Color topLeftRim;
  final Color bottomRightRim;

  @override
  Widget build(BuildContext context) {
    final br = BorderRadius.circular(radius);
    return Container(
      decoration: BoxDecoration(
        borderRadius: br,
        boxShadow: elevated
            ? const [
                BoxShadow(
                  color: Color(0x99000000),
                  blurRadius: 28,
                  spreadRadius: -4,
                  offset: Offset(0, 14),
                ),
                BoxShadow(
                  color: Color(0x18FFFFFF),
                  blurRadius: 1,
                  offset: Offset(0, 0.5),
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: br,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: CustomPaint(
            foregroundPainter: LiquidGlassRimPainter(
              radius: radius,
              strokeWidth: rimWidth,
              topLeftColor: topLeftRim,
              bottomRightColor: bottomRightRim,
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: br,
                color: gradient == null ? tint : null,
                gradient: gradient,
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: br,
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0.0, 0.38, 1.0],
                    colors: [
                      Colors.white.withOpacity(sheenOpacity),
                      Colors.white.withOpacity(sheenOpacity * 0.22),
                      Colors.transparent,
                    ],
                  ),
                ),
                child: padding != null
                    ? Padding(padding: padding!, child: child)
                    : child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Retro 5x7 dot-matrix numeral widget matching DhDj3aHDZyu slides 4, 5 & 7.
class SottoDotMatrixText extends StatelessWidget {
  const SottoDotMatrixText(
    this.text, {
    super.key,
    this.dotSize = 3.2,
    this.dotGap = 1.6,
    this.charGap = 5.0,
    this.color = Colors.white,
    this.glow = true,
  });

  final String text;
  final double dotSize;
  final double dotGap;
  final double charGap;
  final Color color;
  final bool glow;

  static const Map<String, List<String>> _glyphs = {
    '0': ['01110', '10001', '10011', '10101', '11001', '10001', '01110'],
    '1': ['00100', '01100', '00100', '00100', '00100', '00100', '01110'],
    '2': ['01110', '10001', '00001', '00110', '01000', '10000', '11111'],
    '3': ['11110', '00001', '00001', '01110', '00001', '00001', '11110'],
    '4': ['00010', '00110', '01010', '10010', '11111', '00010', '00010'],
    '5': ['11111', '10000', '11110', '00001', '00001', '10001', '01110'],
    '6': ['01110', '10000', '11110', '10001', '10001', '10001', '01110'],
    '7': ['11111', '00001', '00010', '00100', '01000', '01000', '01000'],
    '8': ['01110', '10001', '10001', '01110', '10001', '10001', '01110'],
    '9': ['01110', '10001', '10001', '01111', '00001', '00010', '01100'],
    ':': ['00', '00', '11', '00', '11', '00', '00'],
    '.': ['00', '00', '00', '00', '00', '11', '11'],
    '%': ['11001', '11010', '00100', '01000', '10011', '00011', '00000'],
    '-': ['00000', '00000', '00000', '11111', '00000', '00000', '00000'],
    ' ': ['000', '000', '000', '000', '000', '000', '000'],
  };

  @override
  Widget build(BuildContext context) {
    final step = dotSize + dotGap;
    var totalW = 0.0;
    for (var i = 0; i < text.length; i++) {
      final g = _glyphs[text[i]] ?? _glyphs[' ']!;
      totalW += g.first.length * step - dotGap;
      if (i < text.length - 1) totalW += charGap;
    }
    final totalH = 7 * step - dotGap;
    return Semantics(
      label: text,
      child: CustomPaint(
        size: Size(math.max(1, totalW), totalH),
        painter: _DotMatrixPainter(
          text: text,
          dotSize: dotSize,
          dotGap: dotGap,
          charGap: charGap,
          color: color,
          glow: glow,
        ),
      ),
    );
  }
}

class _DotMatrixPainter extends CustomPainter {
  const _DotMatrixPainter({
    required this.text,
    required this.dotSize,
    required this.dotGap,
    required this.charGap,
    required this.color,
    required this.glow,
  });

  final String text;
  final double dotSize;
  final double dotGap;
  final double charGap;
  final Color color;
  final bool glow;

  @override
  void paint(Canvas canvas, Size size) {
    final step = dotSize + dotGap;
    final r = dotSize / 2;
    final fill = Paint()..color = color;
    final halo = glow
        ? (Paint()
          ..color = color.withOpacity(0.32)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3))
        : null;
    var x = 0.0;
    for (var i = 0; i < text.length; i++) {
      final g = SottoDotMatrixText._glyphs[text[i]] ??
          SottoDotMatrixText._glyphs[' ']!;
      for (var row = 0; row < g.length; row++) {
        final line = g[row];
        for (var col = 0; col < line.length; col++) {
          if (line[col] == '1') {
            final c = Offset(x + col * step + r, row * step + r);
            if (halo != null) canvas.drawCircle(c, r * 1.4, halo);
            canvas.drawCircle(c, r, fill);
          }
        }
      }
      x += g.first.length * step - dotGap + charGap;
    }
  }

  @override
  bool shouldRepaint(covariant _DotMatrixPainter old) =>
      old.text != text || old.color != color || old.dotSize != dotSize;
}

class SottoAmberDelta extends StatelessWidget {
  const SottoAmberDelta({super.key, this.size = 7});
  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: Size(size, size), painter: _DeltaPainter());
  }
}

class _DeltaPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width / 2, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = const Color(0xFFFFD84D));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class SottoWaveformTimeline extends StatefulWidget {
  const SottoWaveformTimeline({
    super.key,
    required this.bars,
    this.labels = const ['10AM', '12PM', '2PM', '4PM'],
    this.initialFocus = 0.64,
    this.onFocusChanged,
  });

  final List<double> bars;
  final List<String> labels;
  final double initialFocus;
  final ValueChanged<double>? onFocusChanged;

  @override
  State<SottoWaveformTimeline> createState() => _SottoWaveformTimelineState();
}

class _SottoWaveformTimelineState extends State<SottoWaveformTimeline> {
  late double _focus = widget.initialFocus.clamp(0.08, 0.92);

  void _update(double dx, double width) {
    if (width <= 0) return;
    final next = (dx / width).clamp(0.08, 0.92);
    if ((next - _focus).abs() > 0.004) {
      setState(() => _focus = next);
      widget.onFocusChanged?.call(next);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            const h = 112.0;
            return GestureDetector(
              key: const ValueKey('sotto-waveform-timeline'),
              behavior: HitTestBehavior.opaque,
              onTapDown: (d) {
                AppHaptics.selection();
                _update(d.localPosition.dx, w);
              },
              onHorizontalDragUpdate: (d) => _update(d.localPosition.dx, w),
              child: SizedBox(
                width: w,
                height: h,
                child: CustomPaint(
                  painter: _WaveformTimelinePainter(
                    bars: widget.bars,
                    focus: _focus,
                  ),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (var i = 0; i < widget.labels.length; i++)
              Flexible(
                child: Text(
                  widget.labels[i],
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: i == 2 ? kSottoWhite : kSottoMuted,
                    fontSize: 11.5,
                    fontWeight: i == 2 ? FontWeight.w600 : FontWeight.w400,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _WaveformTimelinePainter extends CustomPainter {
  const _WaveformTimelinePainter({required this.bars, required this.focus});

  final List<double> bars;
  final double focus;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final midY = h * 0.62;

    final dashPaint = Paint()
      ..color = const Color(0x2EFFFFFF)
      ..strokeWidth = 1.0;
    for (double x = 0; x < w; x += 6) {
      canvas.drawLine(Offset(x, midY), Offset(math.min(w, x + 2.5), midY), dashPaint);
    }

    final count = bars.length;
    if (count > 1) {
      final step = w / (count - 1);
      for (var i = 0; i < count; i++) {
        final x = i * step;
        final amp = bars[i].clamp(0.08, 1.0);
        final isPeak = amp > 0.58;
        final topH = isPeak ? amp * (midY - 8) : amp * 16;
        final botH = (amp * 28).clamp(4.0, h - midY - 6);
        final barPaint = Paint()
          ..color = isPeak ? const Color(0xF2FFFFFF) : const Color(0x99FFFFFF)
          ..strokeWidth = isPeak ? 1.55 : 1.15
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(Offset(x, midY - topH), Offset(x, midY - 2), barPaint);
        canvas.drawLine(Offset(x, midY + 3), Offset(x, midY + botH), barPaint);
      }
    }

    final cx = focus * w;
    final center = Offset(cx, midY - 6);
    const r = 21.0;

    canvas.drawCircle(
      center,
      r + 4,
      Paint()
        ..color = const Color(0x33FFB84D)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
    canvas.drawCircle(center, r, Paint()..color = const Color(0x88101116));
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..shader = const SweepGradient(
          colors: [
            Color(0xDDFFB84D),
            Color(0x55FFFFFF),
            Color(0x22FFFFFF),
            Color(0xBBFFB84D),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: r)),
    );
    canvas.drawCircle(center + const Offset(5, -6), 2.0, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _WaveformTimelinePainter old) =>
      old.focus != focus || old.bars != bars;
}

class SottoLuminousMetricCard extends StatelessWidget {
  const SottoLuminousMetricCard({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.gradient,
    required this.rimGlow,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final Gradient gradient;
  final Color rimGlow;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        if (onTap != null) {
          AppHaptics.selection();
          onTap!();
        }
      },
      child: AspectRatio(
        aspectRatio: 0.96,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: rimGlow.withOpacity(0.24),
                blurRadius: 24,
                spreadRadius: -6,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: CustomPaint(
              foregroundPainter: LiquidGlassRimPainter(
                radius: 28,
                strokeWidth: 1.35,
                topLeftColor: Colors.white.withOpacity(0.55),
                bottomRightColor: rimGlow.withOpacity(0.5),
                midColor: Colors.white.withOpacity(0.16),
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  gradient: gradient,
                ),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0.0, 0.35, 1.0],
                      colors: [
                        Colors.white.withOpacity(0.18),
                        Colors.white.withOpacity(0.03),
                        Colors.transparent,
                      ],
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(icon, color: Colors.white.withOpacity(0.9), size: 18),
                        const SizedBox(height: 8),
                        Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xE6FFFFFF),
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                            letterSpacing: -0.1,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            SottoDotMatrixText(
                              value,
                              dotSize: 3.4,
                              dotGap: 1.6,
                              charGap: 5,
                            ),
                            const SizedBox(width: 5),
                            const Padding(
                              padding: EdgeInsets.only(bottom: 1),
                              child: SottoAmberDelta(size: 6.5),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class SottoBottomDock extends StatelessWidget {
  const SottoBottomDock({
    super.key,
    required this.activeTab,
    required this.onSelectTab,
    required this.onQuickAction,
  });

  final int activeTab;
  final ValueChanged<int> onSelectTab;
  final VoidCallback onQuickAction;

  static const _items = <(int, IconData, String)>[
    (0, Icons.home_rounded, 'Home'),
    (1, Icons.graphic_eq_rounded, 'Practice'),
    (2, Icons.library_music_rounded, 'Library'),
    (3, Icons.shopping_bag_outlined, 'Store'),
  ];

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.paddingOf(context).bottom;
    return SafeArea(
      top: false,
      minimum: EdgeInsets.fromLTRB(20, 0, 20, bottomPad > 0 ? 8 : 14),
      child: Row(
        children: [
          Expanded(
            child: LiquidGlassSurface(
              key: const ValueKey('sotto-bottom-dock'),
              radius: 999,
              blur: 28,
              tint: const Color(0x66121418),
              sheenOpacity: 0.16,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (final (tab, icon, label) in _items)
                    _DockIconButton(
                      icon: icon,
                      label: label,
                      active: activeTab == tab,
                      onTap: () {
                        AppHaptics.selection();
                        onSelectTab(tab);
                      },
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 14),
          Semantics(
            button: true,
            label: 'Quick actions',
            child: GestureDetector(
              key: const ValueKey('sotto-quick-plus'),
              onTap: () {
                AppHaptics.selection();
                onQuickAction();
              },
              child: Container(
                width: 60,
                height: 60,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x66FFFFFF),
                      blurRadius: 16,
                      spreadRadius: -4,
                    ),
                    BoxShadow(
                      color: Color(0x99000000),
                      blurRadius: 20,
                      offset: Offset(0, 8),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.add_rounded,
                  color: Color(0xFF0A0A0D),
                  size: 28,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DockIconButton extends StatelessWidget {
  const _DockIconButton({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        button: true,
        selected: active,
        label: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            height: 48,
            decoration: active
                ? BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    color: const Color(0x2EFFFFFF),
                    border: Border.all(
                      color: const Color(0x55FFFFFF),
                      width: 1.0,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x28FFFFFF),
                        blurRadius: 12,
                        spreadRadius: -2,
                      ),
                    ],
                  )
                : null,
            child: Icon(
              icon,
              size: 22,
              color: active ? Colors.white : const Color(0xA6FFFFFF),
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> showSottoQuickActions(
  BuildContext context, {
  required VoidCallback onStartPlayer,
  required VoidCallback onLivePractice,
  required VoidCallback onOpenLibrary,
  required VoidCallback onOpenSettings,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0xA6000000),
    isDismissible: true,
    enableDrag: true,
    builder: (ctx) {
      return SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: LiquidGlassSurface(
          radius: 30,
          blur: 30,
          tint: const Color(0xAA101217),
          sheenOpacity: 0.16,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0x4DFFFFFF),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              const SizedBox(height: 16),
              const Row(
                children: [
                  Text(
                    'Quick Actions',
                    style: TextStyle(
                      color: kSottoWhite,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.3,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _QuickActionTile(
                icon: Icons.play_circle_outline_rounded,
                accent: kSottoAmber,
                title: 'Start Player Session',
                subtitle: 'Listen & speak with the glowing orb',
                onTap: () {
                  Navigator.of(ctx).pop();
                  onStartPlayer();
                },
              ),
              const SizedBox(height: 10),
              _QuickActionTile(
                icon: Icons.record_voice_over_rounded,
                accent: kSottoRose,
                title: 'Live Practice Orb',
                subtitle: 'Hold the iridescent orb to practice pace',
                onTap: () {
                  Navigator.of(ctx).pop();
                  onLivePractice();
                },
              ),
              const SizedBox(height: 10),
              _QuickActionTile(
                icon: Icons.library_music_rounded,
                accent: const Color(0xFF7B9CFF),
                title: 'Sound Library',
                subtitle: 'Browse all words and pronunciation stages',
                onTap: () {
                  Navigator.of(ctx).pop();
                  onOpenLibrary();
                },
              ),
              const SizedBox(height: 10),
              _QuickActionTile(
                icon: Icons.tune_rounded,
                accent: const Color(0xFFA8B0C2),
                title: 'Settings & Themes',
                subtitle: 'Audio controls, themes & preferences',
                onTap: () {
                  Navigator.of(ctx).pop();
                  onOpenSettings();
                },
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.accent,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color accent;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        AppHaptics.selection();
        onTap();
      },
      child: LiquidGlassSurface(
        radius: 20,
        blur: 18,
        elevated: false,
        tint: const Color(0x331E222B),
        sheenOpacity: 0.1,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: accent.withOpacity(0.18),
                border: Border.all(color: accent.withOpacity(0.45)),
              ),
              child: Icon(icon, color: accent, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: kSottoWhite,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: kSottoMuted,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: kSottoMuted, size: 20),
          ],
        ),
      ),
    );
  }
}
