/// Ultra Simple — Quotes section on home, Quotes Hub, Search Mode, and
/// Full-Screen Quote Reading view.
///
/// Crafted to match all 9 slides of Instagram Dfpb3nBjAY5:
/// - Upright Inter (ExtraLight / Light / Regular / Medium), crisp tight
///   tracking, zero faux-slanted italic.
/// - Slide 1: luminous slate-to-lavender-to-coral gradient card with stacked
///   deck peek, ultra-fine micro-dotted waveform, and floating liquid-glass
///   pill casting a soft elliptical shadow onto the glowing coral horizon.
/// - Slides 1 / 3 / 10: obsidian canvas, two side-by-side luminous oval glass
///   cards (magenta-orchid "Saved Quotes" with glowing counter & terracotta
///   "Themes" with 3 glowing icons), dusk silhouette editorial card, and
///   floating liquid-glass bottom dock.
/// - Slides 4 / 5: tactile brushed-silver & glowing-coral Action Capsule over
///   a stippled white micro-dot acoustic field.
/// - Slides 7 / 9: Search Mode with radial micro-dot constellation, large
///   light counter, specular dark-glass search capsule, and dusty-rose result
///   cards.
/// - Slides 6 / 8: Full-screen reading view with luminous translucent
///   dusty-rose frosted-glass card floating over pale-ivory & steel-navy
///   volumetric light beams.
library;

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/nowssb_quotes.dart';
import '../../theme/grove.dart';
import '../../widgets/nwsb_icon.dart';
import '../quotes_live.dart';
import 'ultra_kit.dart';

const String kQuotesSunsetAsset = 'assets/images/quotes_sunset_bg.jpg';
const String kQuotesNightAsset = 'assets/images/quotes_night_bg.jpg';
const String kQuotesDuskAsset = 'assets/images/quotes_dusk_bg.jpg';

const _kObsidian = Color(0xFF050507);
const _kWhite = Colors.white;
const _kFont = 'Inter';

TextStyle _qFont(
  double size, {
  FontWeight weight = FontWeight.w300,
  Color color = _kWhite,
  double? height,
  double? spacing,
  List<Shadow>? shadows,
}) =>
    TextStyle(
      fontFamily: _kFont,
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      letterSpacing: spacing,
      shadows: shadows,
    );

String _longDate(DateTime d) {
  const months = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];
  const days = [
    'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday',
  ];
  return '${days[d.weekday - 1]}, ${d.day} ${months[d.month - 1]}';
}

void _openQuotesPage(BuildContext context, {DateTime? now}) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => UltraQuotesPage(nowOverride: now)),
  );
}

void _openSearchPage(BuildContext context, {String initialFilter = 'All'}) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => UltraQuotesSearchPage(initialFilter: initialFilter),
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────
// Shared visual primitives
// ─────────────────────────────────────────────────────────────────────────

/// Luminous slate-blue → misty lavender → peach → glowing coral-orange
/// backdrop from Slide 1, complete with the warm sunset floor glow and soft
/// elliptical shadow beneath the floating glass pill.
class _SunsetCardBackdrop extends StatelessWidget {
  const _SunsetCardBackdrop({this.showFloorGlow = true, this.moving = false});
  final bool showFloorGlow;
  final bool moving;

  @override
  Widget build(BuildContext context) => Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            kQuotesSunsetAsset,
            fit: BoxFit.cover,
            alignment: Alignment.center,
            errorBuilder: (_, __, ___) => const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0.0, 0.38, 0.72, 1.0],
                  colors: [
                    Color(0xFF1B2436),
                    Color(0xFF5D6682),
                    Color(0xFFD69A82),
                    Color(0xFF1B0C08),
                  ],
                ),
              ),
            ),
          ),
          // Deep moody obsidian-slate top & bottom edge framing (Slide 1)
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0.0, 0.30, 0.64, 0.88, 1.0],
                colors: [
                  const Color(0xFF0E1526).withValues(alpha: 0.56),
                  const Color(0xFF1D2740).withValues(alpha: 0.16),
                  Colors.transparent,
                  const Color(0xFF140906).withValues(alpha: 0.34),
                  const Color(0xFF0B0606).withValues(alpha: 0.76),
                ],
              ),
            ),
          ),
          // Seamless fiery coral-amber horizon bloom behind the glass pill
          if (showFloorGlow)
            Positioned.fill(
              child: IgnorePointer(
                child: moving
                    ? const _MovingFloorGlow()
                    : const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: RadialGradient(
                            center: Alignment(0.0, 0.98),
                            radius: 0.78,
                            stops: [0.0, 0.36, 0.70, 1.0],
                            colors: [
                              Color(0xEBFF7A2E),
                              Color(0x85EB571C),
                              Color(0x298C351B),
                              Color(0x00000000),
                            ],
                          ),
                        ),
                      ),
              ),
            ),
          // Soft dark smoked-glass inner edge vignette
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment.center,
                radius: 1.05,
                stops: const [0.58, 1.0],
                colors: [
                  Colors.transparent,
                  const Color(0xFF090B12).withValues(alpha: 0.46),
                ],
              ),
            ),
          ),
        ],
      );
}

/// Dramatic blurred pale-ivory light beams over deep steel-navy bokeh (Slide 6).
class _ReadingLightBackdrop extends StatelessWidget {
  const _ReadingLightBackdrop();

  @override
  Widget build(BuildContext context) => Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: Color(0xFF0A111A)),
          Image.asset(
            kQuotesNightAsset,
            fit: BoxFit.cover,
            alignment: Alignment.center,
            errorBuilder: (_, __, ___) => const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFDDE5EC), Color(0xFF152536), Color(0xFF090D14)],
                ),
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.14),
                  Colors.black.withValues(alpha: 0.08),
                  Colors.black.withValues(alpha: 0.38),
                ],
              ),
            ),
          ),
        ],
      );
}

/// The coral floor slowly drifts and breathes. Same colours, just alive.
class _MovingFloorGlow extends StatefulWidget {
  const _MovingFloorGlow();

  @override
  State<_MovingFloorGlow> createState() => _MovingFloorGlowState();
}

class _MovingFloorGlowState extends State<_MovingFloorGlow> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 9))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = _c.value * math.pi * 2;
        final x = math.sin(t) * 0.42;
        final y = 0.86 + math.cos(t * 0.7) * 0.08;
        final breathe = 0.5 + 0.5 * math.sin(t);
        return DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(x, y),
              radius: 0.62 + 0.22 * breathe,
              stops: const [0.0, 0.34, 0.68, 1.0],
              colors: [
                Color.lerp(const Color(0xFFFF6A1F), const Color(0xFFFFB067), breathe)!.withValues(alpha: 0.90),
                const Color(0xFFEB571C).withValues(alpha: 0.42 + 0.16 * breathe),
                const Color(0xFF8C351B).withValues(alpha: 0.10 + 0.10 * breathe),
                Colors.transparent,
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Three slow orbs sitting in the lower glow so the card reads as liquid glass.
class _QuoteCardOrbs extends StatefulWidget {
  const _QuoteCardOrbs();

  @override
  State<_QuoteCardOrbs> createState() => _QuoteCardOrbsState();
}

class _QuoteCardOrbsState extends State<_QuoteCardOrbs> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 14))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = _c.value * math.pi * 2;
        Widget orb(String asset, double size, double x, double y, double opacity) {
          return Positioned(
            left: x,
            bottom: y,
            child: Opacity(
              opacity: opacity,
              child: Image.asset(asset, width: size, height: size, fit: BoxFit.cover),
            ),
          );
        }

        return Stack(
          children: [
            orb('assets/images/update_orb_coral.png', 128, -36 + math.sin(t) * 16, -28 + math.cos(t) * 10, 0.78),
            orb('assets/player_entry/orb_evening.png', 96, 118 + math.cos(t * 0.8) * 18, 8 + math.sin(t * 0.8) * 12, 0.55),
            orb('assets/images/update_orb_lavender.png', 110, 230 + math.sin(t * 1.1) * 14, -36 + math.cos(t * 0.6) * 10, 0.62),
          ],
        );
      },
    );
  }
}

/// Ultra-fine multi-row micro-dot acoustic waveform matching Slide 1.
class _MicroDotWave extends StatefulWidget {
  const _MicroDotWave({this.width = 236, this.height = 42, this.seed = 3, this.moving = false});
  final double width;
  final double height;
  final int seed;
  final bool moving;

  @override
  State<_MicroDotWave> createState() => _MicroDotWaveState();
}

class _MicroDotWaveState extends State<_MicroDotWave> with SingleTickerProviderStateMixin {
  AnimationController? _c;

  @override
  void initState() {
    super.initState();
    if (widget.moving) {
      _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2800))..repeat();
    }
  }

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    if (c == null) {
      return CustomPaint(
        size: Size(widget.width, widget.height),
        painter: _MicroDotWavePainter(widget.seed, 0),
      );
    }
    return AnimatedBuilder(
      animation: c,
      builder: (context, _) => CustomPaint(
        size: Size(widget.width, widget.height),
        painter: _MicroDotWavePainter(widget.seed, c.value),
      ),
    );
  }
}

class _MicroDotWavePainter extends CustomPainter {
  _MicroDotWavePainter(this.seed, this.phase);
  final int seed;
  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    const cols = 58;
    const rows = 11;
    final dx = size.width / (cols - 1);
    final dy = size.height / (rows - 1);
    const mid = (rows - 1) / 2;
    final p = Paint();
    final shift = phase * math.pi * 2;

    for (var c = 0; c < cols; c++) {
      final t = c / (cols - 1);
      final edgeFade = math.sin(t * math.pi).clamp(0.18, 1.0);
      final wave = (0.28 +
              0.72 *
                  (0.5 + 0.5 * math.sin(t * math.pi * 4.0 + seed * 0.9 + shift)) *
                  (0.38 + 0.62 * math.sin(t * math.pi * 11.5 + seed * 1.7 + shift * 1.4).abs())) *
          edgeFade;
      final half = (wave * mid).clamp(0.6, mid);
      for (var r = 0; r < rows; r++) {
        final dist = (r - mid).abs();
        if (dist <= half + 0.02) {
          final vFade = (1.0 - (dist / (mid + 0.4)) * 0.68).clamp(0.18, 1.0);
          final alpha = (0.78 * vFade * (0.55 + 0.45 * edgeFade)).clamp(0.14, 0.85);
          p.color = Colors.white.withValues(alpha: alpha);
          canvas.drawCircle(Offset(c * dx, r * dy), 0.78, p);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _MicroDotWavePainter old) => old.seed != seed || old.phase != phase;
}

/// Stippled white micro-dot wave band behind the brushed-silver Action Capsule
/// (Slides 4 & 5).
class _StippledBandPainter extends CustomPainter {
  const _StippledBandPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint();
    const cols = 64;
    const rows = 14;
    final dx = size.width / cols;
    final dy = size.height / rows;
    for (var c = 0; c < cols; c++) {
      for (var r = 0; r < rows; r++) {
        final h = math.sin(c * 12.9898 + r * 78.233) * 43758.5453;
        final frac = h - h.floor();
        if (frac < 0.34) continue;
        final nx = c / cols;
        final ny = r / rows;
        final vCurve = math.sin(ny * math.pi);
        final hCurve = math.sin(nx * math.pi);
        final alpha = (vCurve * (0.35 + 0.65 * hCurve) * (0.28 + 0.72 * frac)).clamp(0.05, 0.82);
        final jitterX = (frac - 0.5) * dx * 0.7;
        final jitterY = ((frac * 7.13) % 1.0 - 0.5) * dy * 0.7;
        p.color = Colors.white.withValues(alpha: alpha);
        canvas.drawCircle(
          Offset(c * dx + jitterX, r * dy + jitterY),
          0.65 + frac * 0.65,
          p,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Radial dot constellation behind the Search Mode emblem (Slide 7).
class _RadialDotFieldPainter extends CustomPainter {
  const _RadialDotFieldPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxR = math.min(size.width, size.height) * 0.49;
    final p = Paint();
    const rings = 9;
    for (var ring = 2; ring <= rings; ring++) {
      final frac = ring / rings;
      final r = maxR * frac;
      final count = (14 + ring * 5);
      for (var i = 0; i < count; i++) {
        final angle = (i / count) * math.pi * 2 + ring * 0.37;
        final n = math.sin(i * 19.3 + ring * 41.7) * 43758.5453;
        final jitter = (n - n.floor() - 0.5) * 6.0;
        final fade = (1.0 - (frac - 0.25).abs() * 0.85).clamp(0.08, 0.55);
        p.color = Colors.white.withValues(alpha: fade * (0.45 + 0.55 * (n - n.floor())));
        canvas.drawCircle(
          Offset(
            center.dx + math.cos(angle) * (r + jitter),
            center.dy + math.sin(angle) * (r + jitter),
          ),
          0.85,
          p,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// The quote mark. Same orb and SVG wherever a quote shows.
class _QuoteMark extends StatelessWidget {
  const _QuoteMark({this.size = 28});
  final double size;

  @override
  Widget build(BuildContext context) =>
      groveOn
          ? GroveOrbReplacement(size: size, slot: 4)
          : MarkOrb(mark: NwsbMarks.quote, seed: 'quote', size: size);
}

/// Frosted liquid-glass circle button.
class _GlassCircle extends StatelessWidget {
  const _GlassCircle({
    super.key,
    required this.icon,
    required this.onTap,
    required this.tooltip,
    this.size = 42,
    this.active = false,
    this.dim = false,
    this.dark = false,
    this.orb = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String tooltip;
  final double size;
  final bool active;
  final bool dim;
  final bool dark;
  final bool orb;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: tooltip,
        child: Tooltip(
          message: tooltip,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: ClipOval(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: orb
                        ? Colors.transparent
                        : active
                            ? Colors.white.withValues(alpha: 0.94)
                            : dark
                                ? Colors.white.withValues(alpha: 0.08)
                                : Colors.white.withValues(alpha: 0.14),
                    image: orb
                        ? DecorationImage(
                            image: AssetImage(groveOn
                                ? kGroveMoss
                                : 'assets/player_entry/orb_evening.png'),
                            fit: BoxFit.cover,
                          )
                        : null,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: active ? 0.94 : 0.28),
                    ),
                  ),
                  child: Icon(
                    icon,
                    size: size * 0.46,
                    color: orb
                        ? Colors.white
                        : active
                            ? const Color(0xFF1A1A1E)
                            : Colors.white.withValues(alpha: dim ? 0.32 : 0.92),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

/// Floating liquid-glass capsule button (Slide 1 & Slide 7/9).
class _GlassPill extends StatelessWidget {
  const _GlassPill({
    super.key,
    required this.label,
    required this.onTap,
    this.leading,
    this.trailing,
    this.castShadow = false,
    this.dark = false,
  });

  final String label;
  final VoidCallback onTap;
  final IconData? leading;
  final IconData? trailing;
  final bool castShadow;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final pill = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: dark
                    ? [
                        Colors.white.withValues(alpha: 0.14),
                        Colors.white.withValues(alpha: 0.04),
                      ]
                    : [
                        Colors.white.withValues(alpha: 0.28),
                        Colors.white.withValues(alpha: 0.09),
                      ],
              ),
              border: Border.all(
                color: Colors.white.withValues(alpha: dark ? 0.28 : 0.48),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (leading != null) ...[
                  Icon(leading, size: 15, color: _kWhite),
                  const SizedBox(width: 7),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _qFont(13.5, weight: FontWeight.w400, spacing: -0.1),
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: 6),
                  Icon(trailing, size: 15, color: _kWhite),
                ],
              ],
            ),
          ),
        ),
      ),
    );

    if (!castShadow) return pill;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        pill,
        const SizedBox(height: 6),
        SizedBox(
          width: 152,
          height: 12,
          child: CustomPaint(
            painter: _OvalFloorShadowPainter(),
          ),
        ),
      ],
    );
  }
}

class _OvalFloorShadowPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(0, 0, size.width, size.height);
    final paint = Paint()
      ..color = const Color(0xFF4A1504).withValues(alpha: 0.48)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7);
    canvas.drawOval(rect.deflate(2), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Refractive liquid-glass specular rim painter: bright highlight along top
/// and opposing corners, fading smoothly into dark smoked glass on the sides.
class _SpecularGlassRimPainter extends CustomPainter {
  const _SpecularGlassRimPainter({
    required this.radius,
    this.topColor = const Color(0x99FFFFFF),
    this.sideColor = const Color(0x14FFFFFF),
    this.bottomColor = const Color(0x52FFFFFF),
    this.strokeWidth = 1.15,
  });

  final double radius;
  final Color topColor;
  final Color sideColor;
  final Color bottomColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(strokeWidth / 2),
      Radius.circular(radius),
    );
    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        stops: const [0.0, 0.24, 0.52, 0.78, 1.0],
        colors: [
          topColor,
          sideColor,
          sideColor.withValues(alpha: sideColor.a * 0.6),
          sideColor,
          bottomColor,
        ],
      ).createShader(rect);
    canvas.drawRRect(rrect, rimPaint);

    final topArc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        stops: const [0.0, 0.28, 1.0],
        colors: [
          topColor.withValues(alpha: (topColor.a * 0.85).clamp(0.0, 1.0)),
          Colors.transparent,
          Colors.transparent,
        ],
      ).createShader(rect);
    canvas.drawRRect(rrect.deflate(0.8), topArc);
  }

  @override
  bool shouldRepaint(covariant _SpecularGlassRimPainter oldDelegate) =>
      oldDelegate.radius != radius ||
      oldDelegate.topColor != topColor ||
      oldDelegate.sideColor != sideColor ||
      oldDelegate.bottomColor != bottomColor ||
      oldDelegate.strokeWidth != strokeWidth;
}

/// True smoky translucent liquid-glass surface from Slides 6–8.
class _RoseFrostedGlass extends StatelessWidget {
  const _RoseFrostedGlass({
    super.key,
    required this.child,
    this.radius = 34,
    this.luminous = false,
  });

  final Widget child;
  final double radius;
  final bool luminous;

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: luminous ? 0.36 : 0.52),
              blurRadius: luminous ? 32 : 24,
              offset: const Offset(0, 12),
            ),
            if (luminous)
              BoxShadow(
                color: const Color(0xFFD9A69A).withValues(alpha: 0.18),
                blurRadius: 26,
                spreadRadius: -2,
              ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: BackdropFilter(
            filter: ImageFilter.blur(
              sigmaX: luminous ? 26 : 24,
              sigmaY: luminous ? 26 : 24,
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(radius),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: const [0.0, 0.45, 1.0],
                        colors: luminous
                            ? [
                                const Color(0xFF0B111B).withValues(alpha: 0.28),
                                const Color(0xFF1A161A).withValues(alpha: 0.12),
                                const Color(0xFF070A10).withValues(alpha: 0.34),
                              ]
                            : [
                                const Color(0xFF191314).withValues(alpha: 0.62),
                                const Color(0xFF100C0D).withValues(alpha: 0.72),
                                const Color(0xFF070709).withValues(alpha: 0.88),
                              ],
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(radius),
                      gradient: RadialGradient(
                        center: luminous
                            ? const Alignment(0.0, 0.26)
                            : const Alignment(0.0, -0.32),
                        radius: luminous ? 0.96 : 1.08,
                        stops: const [0.0, 0.46, 0.82, 1.0],
                        colors: luminous
                            ? [
                                const Color(0xFFF2B4A0).withValues(alpha: 0.54),
                                const Color(0xFFC88B7E).withValues(alpha: 0.30),
                                const Color(0xFF6B5358).withValues(alpha: 0.10),
                                Colors.transparent,
                              ]
                            : [
                                const Color(0xFFDDA18E).withValues(alpha: 0.36),
                                const Color(0xFF9F6A5E).withValues(alpha: 0.18),
                                const Color(0xFF472C28).withValues(alpha: 0.08),
                                Colors.transparent,
                              ],
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _SpecularGlassRimPainter(
                        radius: radius,
                        topColor: luminous
                            ? const Color(0xB8E6F4FF)
                            : const Color(0x94FFE0D0),
                        sideColor: luminous
                            ? const Color(0x1EFFFFFF)
                            : const Color(0x12FFFFFF),
                        bottomColor: luminous
                            ? const Color(0x70D8ECFF)
                            : const Color(0x1CFFE0D0),
                        strokeWidth: luminous ? 1.25 : 1.05,
                      ),
                    ),
                  ),
                ),
                child,
              ],
            ),
          ),
        ),
      );
}

Future<void> copyQuote(BuildContext context, NowssbQuote q) async {
  await Clipboard.setData(ClipboardData(text: q.text));
  if (!context.mounted) return;
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  late final OverlayEntry entry;
  entry = OverlayEntry(builder: (_) => const _CopiedPill());
  overlay.insert(entry);
  Timer(const Duration(milliseconds: 1600), () {
    if (entry.mounted) entry.remove();
  });
}

class _CopiedPill extends StatelessWidget {
  const _CopiedPill();

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Positioned(
      left: 0,
      right: 0,
      bottom: bottom + 36,
      child: IgnorePointer(
        child: Center(
          child: Material(
            color: Colors.transparent,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              builder: (_, v, child) => Opacity(
                opacity: v,
                child: Transform.translate(offset: Offset(0, 8 * (1 - v)), child: child),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                  child: Container(
                    key: const ValueKey('quotes-copied-pill'),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.check_rounded, size: 16, color: Color(0xFF1A1A1E)),
                        const SizedBox(width: 7),
                        Text(
                          'Copied',
                          style: _qFont(13, weight: FontWeight.w500, color: const Color(0xFF1A1A1E)),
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

mixin _SavedListener<T extends StatefulWidget> on State<T> {
  void initSaved() {
    SavedQuotes.instance.addListener(_savedChanged);
    SavedQuotes.instance.ensureLoaded();
  }

  void disposeSaved() => SavedQuotes.instance.removeListener(_savedChanged);

  void _savedChanged() {
    if (mounted) setState(() {});
  }
}

// ─────────────────────────────────────────────────────────────────────────
// 1. Home Quotes Section Card — Slide 1 ("Latest Memory") pixel-for-pixel
// ─────────────────────────────────────────────────────────────────────────

class UltraQuotesCard extends StatefulWidget {
  const UltraQuotesCard({super.key, this.nowOverride});
  final DateTime? nowOverride;

  @override
  State<UltraQuotesCard> createState() => _UltraQuotesCardState();
}

class _UltraQuotesCardState extends State<UltraQuotesCard> with _SavedListener {
  @override
  void initState() {
    super.initState();
    initSaved();
  }

  @override
  void dispose() {
    disposeSaved();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = widget.nowOverride ?? DateTime.now();
    final q = quoteOfDay(widget.nowOverride);
    final saved = SavedQuotes.instance.isSaved(q.id);
    final grove = groveOn;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: GestureDetector(
        key: const ValueKey('ultra-quotes-card'),
        behavior: HitTestBehavior.opaque,
        onTap: () => _openQuotesPage(context, now: widget.nowOverride),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(42),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF3A446B).withValues(alpha: 0.20),
                blurRadius: 28,
                offset: const Offset(0, 14),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(42),
            child: Stack(
              children: [
                if (grove) ...[
                  const Positioned.fill(child: ColoredBox(color: kGroveSage)),
                  const Positioned(
                    right: 6,
                    top: 8,
                    child: GrovePlant(asset: kGroveLotus, size: 96),
                  ),
                ] else
                  const Positioned.fill(child: _SunsetCardBackdrop(moving: true)),
                const Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _SpecularGlassRimPainter(
                        radius: 42,
                        topColor: Color(0x9EFFFFFF),
                        sideColor: Color(0x1CFFFFFF),
                        bottomColor: Color(0x66FFC49E),
                        strokeWidth: 1.2,
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(26, 24, grove ? 108 : 22, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          const _QuoteMark(size: 30),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Quote of the day',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: _qFont(
                                13.5,
                                weight: FontWeight.w300,
                                color: Colors.white.withValues(alpha: 0.72),
                                spacing: -0.1,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        q.text,
                        key: const ValueKey('ultra-quotes-card-text'),
                        style: _qFont(
                          27,
                          weight: FontWeight.w300,
                          height: 1.16,
                          spacing: -0.7,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        '${q.theme.label} · ${_longDate(now)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _qFont(
                          12,
                          weight: FontWeight.w300,
                          color: Colors.white.withValues(alpha: 0.65),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: UPillButton(
                              label: 'Read',
                              icon: Icons.arrow_outward_rounded,
                              onTap: () => _openQuotesPage(context, now: widget.nowOverride),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: UPillButton(
                              key: const ValueKey('ultra-quotes-card-save'),
                              label: saved ? 'Saved' : 'Save',
                              light: false,
                              onTap: () => SavedQuotes.instance.toggle(q.id),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// 2. Quotes Hub Page — Slides 1, 3, 4, 5, 10 combined
// ─────────────────────────────────────────────────────────────────────────

class UltraQuotesPage extends StatefulWidget {
  const UltraQuotesPage({super.key, this.nowOverride});
  final DateTime? nowOverride;

  @override
  State<UltraQuotesPage> createState() => _UltraQuotesPageState();
}

class _UltraQuotesPageState extends State<UltraQuotesPage> with _SavedListener {
  String _filter = 'All';
  int _featuredOffset = 0;

  DateTime get _now => widget.nowOverride ?? DateTime.now();

  @override
  void initState() {
    super.initState();
    initSaved();
  }

  @override
  void dispose() {
    disposeSaved();
    super.dispose();
  }

  NowssbQuote get _featured =>
      kNowssbQuotes[(quoteOfDayIndex(_now) + _featuredOffset) % kNowssbQuotes.length];

  void _openFocus(List<NowssbQuote> list, NowssbQuote q) {
    final i = list.indexWhere((e) => e.id == q.id);
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 320),
        reverseTransitionDuration: const Duration(milliseconds: 240),
        pageBuilder: (_, __, ___) =>
            UltraQuoteFocusPage(quotes: list.isEmpty ? [q] : list, initialIndex: i < 0 ? 0 : i),
        transitionsBuilder: (_, a, __, child) => FadeTransition(
          opacity: CurvedAnimation(parent: a, curve: Curves.easeOut),
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final saved = SavedQuotes.instance.ids;
    final list = quotesForFilter(_filter, saved);
    final featured = _featured;
    final featuredSaved = saved.contains(featured.id);
    final safeBottom = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      key: const ValueKey('ultra-quotes-page'),
      backgroundColor: _kObsidian,
      body: SafeArea(
        bottom: false,
        child: LayoutBuilder(builder: (context, c) {
          final wide = c.maxWidth >= 700;
          final side = wide ? ((c.maxWidth - 620) / 2).clamp(20.0, 400.0) : 0.0;
          return Stack(
            children: [
              Column(
                children: [
                  // Top bar (Slide 1: glass circle left, centered title, glass circle right)
                  Padding(
                    padding: EdgeInsets.fromLTRB(18 + side, 10, 18 + side, 8),
                    child: Row(
                      children: [
                        _GlassCircle(
                          key: const ValueKey('quotes-back-btn'),
                          icon: Icons.chevron_left_rounded,
                          tooltip: 'Back',
                          dark: true,
                          onTap: () => Navigator.of(context).maybePop(),
                        ),
                        Expanded(
                          child: Center(
                            child: Text(
                              'Quotes',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: _qFont(16, weight: FontWeight.w400, spacing: -0.2),
                            ),
                          ),
                        ),
                        _GlassCircle(
                          key: const ValueKey('quotes-open-calendar-btn'),
                          icon: Icons.calendar_month_outlined,
                          tooltip: 'Quote calendar',
                          dark: true,
                          onTap: () => openNowssbQuoteCalendar(context),
                        ),
                        const SizedBox(width: 8),
                        _GlassCircle(
                          key: const ValueKey('quotes-open-search-btn'),
                          icon: Icons.search_rounded,
                          tooltip: 'Search quotes',
                          dark: true,
                          onTap: () => _openSearchPage(context),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      padding: EdgeInsets.fromLTRB(side, 6, side, 104 + safeBottom),
                      children: [
                        // Stacked deck peek + Slide 1 Featured Sunset Card
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Column(
                            children: [
                              // Back deck cards peeking above (Slide 1)
                              Container(
                                height: 10,
                                margin: const EdgeInsets.symmetric(horizontal: 30),
                                decoration: BoxDecoration(
                                  borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                                  color: const Color(0xFF1A1D24),
                                  border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                                ),
                              ),
                              Container(
                                height: 10,
                                margin: const EdgeInsets.symmetric(horizontal: 16),
                                decoration: BoxDecoration(
                                  borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                                  color: const Color(0xFF232833),
                                  border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                                ),
                              ),
                              GestureDetector(
                                key: const ValueKey('quotes-featured'),
                                behavior: HitTestBehavior.opaque,
                                onTap: () => _openFocus(kNowssbQuotes, featured),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(42),
                                  child: Stack(
                                    children: [
                                      const Positioned.fill(child: _SunsetCardBackdrop()),
                                      Positioned.fill(
                                        child: IgnorePointer(
                                          child: DecoratedBox(
                                            decoration: BoxDecoration(
                                              borderRadius: BorderRadius.circular(42),
                                              border: Border.all(
                                                color: Colors.white.withValues(alpha: 0.32),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.fromLTRB(26, 24, 22, 18),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                const _QuoteMark(size: 28),
                                                const SizedBox(width: 10),
                                                Expanded(
                                                  child: Text(
                                                    _featuredOffset == 0
                                                        ? "Today's Reflection"
                                                        : 'Another Reflection',
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                    style: _qFont(
                                                      13,
                                                      weight: FontWeight.w300,
                                                      color: Colors.white.withValues(alpha: 0.72),
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                Text(
                                                  featured.theme.label,
                                                  style: _qFont(
                                                    12.5,
                                                    weight: FontWeight.w300,
                                                    color: Colors.white.withValues(alpha: 0.70),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 14),
                                            AnimatedSwitcher(
                                              duration: const Duration(milliseconds: 240),
                                              child: Align(
                                                alignment: Alignment.centerLeft,
                                                child: Text(
                                                  featured.text,
                                                  key: ValueKey('featured-${featured.id}'),
                                                  style: _qFont(
                                                    28,
                                                    weight: FontWeight.w300,
                                                    height: 1.15,
                                                    spacing: -0.75,
                                                  ),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(height: 12),
                                            Text(
                                              _longDate(_now),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: _qFont(
                                                12,
                                                weight: FontWeight.w300,
                                                color: Colors.white.withValues(alpha: 0.65),
                                              ),
                                            ),
                                            const SizedBox(height: 22),
                                            Center(
                                              child: _MicroDotWave(
                                                width: 230,
                                                height: 40,
                                                seed: featured.id.length,
                                              ),
                                            ),
                                            const SizedBox(height: 16),
                                            Row(
                                              children: [
                                                _GlassCircle(
                                                  key: const ValueKey('quotes-featured-save'),
                                                  icon: featuredSaved
                                                      ? Icons.bookmark_rounded
                                                      : Icons.bookmark_border_rounded,
                                                  tooltip: featuredSaved
                                                      ? 'Remove from saved'
                                                      : 'Save quote',
                                                  active: featuredSaved,
                                                  size: 40,
                                                  orb: true,
                                                  onTap: () =>
                                                      SavedQuotes.instance.toggle(featured.id),
                                                ),
                                                const SizedBox(width: 8),
                                                _GlassCircle(
                                                  key: const ValueKey('quotes-featured-copy'),
                                                  icon: Icons.content_copy_rounded,
                                                  tooltip: 'Copy quote',
                                                  size: 40,
                                                  onTap: () => copyQuote(context, featured),
                                                ),
                                                const Spacer(),
                                                const SizedBox(width: 8),
                                                Flexible(
                                                  child: FittedBox(
                                                    fit: BoxFit.scaleDown,
                                                    alignment: Alignment.centerRight,
                                                    child: _GlassPill(
                                                      key: const ValueKey('quotes-next-reflection'),
                                                      label: 'Next reflection',
                                                      leading: Icons.play_arrow_outlined,
                                                      onTap: () =>
                                                          setState(() => _featuredOffset++),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              // Page indicator dots (Slide 1 & Slide 3)
                              const SizedBox(height: 14),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  _pageDot(false),
                                  const SizedBox(width: 6),
                                  _pageDot(true),
                                  const SizedBox(width: 6),
                                  _pageDot(false),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),

                        // Two side-by-side luminous oval glass cards (Slides 1, 3, 10)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Row(
                            children: [
                              Expanded(
                                child: _SavedTodayOvalCard(
                                  key: const ValueKey('quotes-saved-count'),
                                  count: saved.length,
                                  selected: _filter == 'Saved',
                                  onTap: () => setState(
                                    () => _filter = _filter == 'Saved' ? 'All' : 'Saved',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _ThemesOvalCard(
                                  key: const ValueKey('quotes-themes-card'),
                                  onTap: () => _openSearchPage(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 22),

                        // Slide 4 & 5: Tactile brushed-silver & glowing-coral Action Capsule
                        _ActionCapsuleBand(
                          onShuffle: () => setState(() => _featuredOffset++),
                          onSearch: () => _openSearchPage(context),
                          onRead: () => _openFocus(kNowssbQuotes, featured),
                        ),
                        const SizedBox(height: 22),

                        // Slide 10: Dusk silhouette atmospheric card
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => _openFocus(kNowssbQuotes, featured),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(34),
                              child: SizedBox(
                                height: 158,
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    Image.asset(
                                      kQuotesDuskAsset,
                                      fit: BoxFit.cover,
                                      alignment: const Alignment(0, -0.25),
                                      errorBuilder: (_, __, ___) =>
                                          const ColoredBox(color: Color(0xFF3E4552)),
                                    ),
                                    DecoratedBox(
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          begin: Alignment.centerLeft,
                                          end: Alignment.centerRight,
                                          colors: [
                                            Colors.black.withValues(alpha: 0.48),
                                            Colors.black.withValues(alpha: 0.14),
                                          ],
                                        ),
                                      ),
                                    ),
                                    Positioned.fill(
                                      child: IgnorePointer(
                                        child: DecoratedBox(
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(34),
                                            border: Border.all(
                                              color: Colors.white.withValues(alpha: 0.18),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            'Quiet words for\nevery pause.',
                                            style: _qFont(
                                              21,
                                              weight: FontWeight.w300,
                                              height: 1.18,
                                              spacing: -0.5,
                                            ),
                                          ),
                                          Row(
                                            children: [
                                              Container(
                                                padding: const EdgeInsets.symmetric(
                                                  horizontal: 14,
                                                  vertical: 7,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: Colors.white.withValues(alpha: 0.16),
                                                  borderRadius: BorderRadius.circular(20),
                                                  border: Border.all(
                                                    color: Colors.white.withValues(alpha: 0.34),
                                                  ),
                                                ),
                                                child: Text(
                                                  'Full-screen reading',
                                                  style: _qFont(12, weight: FontWeight.w400),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Category filter pills
                        SizedBox(
                          height: 40,
                          child: ListView.separated(
                            key: const ValueKey('quotes-filter-row'),
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            itemCount: kQuoteFilters.length,
                            separatorBuilder: (_, __) => const SizedBox(width: 8),
                            itemBuilder: (_, i) {
                              final f = kQuoteFilters[i];
                              final on = f == _filter;
                              return GestureDetector(
                                key: ValueKey('quotes-filter-$f'),
                                behavior: HitTestBehavior.opaque,
                                onTap: () => setState(() => _filter = f),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  alignment: Alignment.center,
                                  padding: const EdgeInsets.symmetric(horizontal: 18),
                                  decoration: BoxDecoration(
                                    color: on
                                        ? Colors.white.withValues(alpha: 0.94)
                                        : Colors.white.withValues(alpha: 0.08),
                                    borderRadius: BorderRadius.circular(22),
                                    border: Border.all(
                                      color: Colors.white.withValues(alpha: on ? 0.94 : 0.22),
                                    ),
                                  ),
                                  child: Text(
                                    f,
                                    style: _qFont(
                                      13,
                                      weight: on ? FontWeight.w500 : FontWeight.w300,
                                      color: on ? const Color(0xFF141418) : _kWhite,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(22, 20, 22, 12),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _filter == 'All'
                                      ? 'All Reflections'
                                      : _filter == 'Saved'
                                          ? 'Saved Reflections'
                                          : _filter,
                                  style: _qFont(19, weight: FontWeight.w300, spacing: -0.2),
                                ),
                              ),
                              Text(
                                '${list.length}',
                                style: _qFont(
                                  14,
                                  weight: FontWeight.w300,
                                  color: Colors.white.withValues(alpha: 0.56),
                                ),
                              ),
                            ],
                          ),
                        ),
                  if (list.isEmpty)
                    Padding(
                      key: const ValueKey('quotes-saved-empty'),
                      padding: const EdgeInsets.fromLTRB(20, 10, 20, 40),
                      child: _RoseFrostedGlass(
                        radius: 26,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 34),
                          child: Column(
                            children: [
                              const Icon(
                                Icons.bookmark_border_rounded,
                                color: Colors.white,
                                size: 30,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'No saved reflections yet',
                                style: _qFont(18, weight: FontWeight.w300),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Tap the bookmark on any reflection to keep it close.',
                                textAlign: TextAlign.center,
                                style: _qFont(
                                  13.5,
                                  weight: FontWeight.w300,
                                  color: Colors.white.withValues(alpha: 0.72),
                                  height: 1.45,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  else
                    ...list.map(
                      (q) => Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
                        child: _DustyRoseFeedCard(
                          key: ValueKey('quote-card-${q.id}'),
                          quote: q,
                          saved: saved.contains(q.id),
                          onTap: () => _openFocus(list, q),
                          onToggleSave: () => SavedQuotes.instance.toggle(q.id),
                          onCopy: () => copyQuote(context, q),
                        ),
                      ),
                    ),
                ],
              ),
              ),
              ],
              ),
              // Floating liquid glass bottom dock + white '+' action button (Slides 1 & 9)
              Positioned(
                left: 0,
                right: 0,
                bottom: safeBottom + 16,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 22 + side),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(32),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                          child: Container(
                            height: 58,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(32),
                              color: const Color(0xFF1F222C).withValues(alpha: 0.72),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.24),
                                width: 0.9,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.45),
                                  blurRadius: 24,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _DockIcon(
                                  icon: Icons.home_rounded,
                                  selected: _filter == 'All',
                                  label: 'All',
                                  onTap: () => setState(() => _filter = 'All'),
                                ),
                                _DockIcon(
                                  key: const ValueKey('quotes-dock-search'),
                                  icon: Icons.search_rounded,
                                  selected: false,
                                  label: 'Search',
                                  onTap: () => _openSearchPage(context),
                                ),
                                _DockIcon(
                                  icon: Icons.bookmark_rounded,
                                  selected: _filter == 'Saved',
                                  label: 'Saved',
                                  onTap: () => setState(() => _filter = 'Saved'),
                                ),
                                _DockIcon(
                                  icon: Icons.auto_awesome_rounded,
                                  selected: false,
                                  label: 'Today',
                                  onTap: () => _openFocus(kNowssbQuotes, featured),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      GestureDetector(
                        key: const ValueKey('quotes-dock-next'),
                        onTap: () => setState(() => _featuredOffset++),
                        child: Container(
                          width: 58,
                          height: 58,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: 0.94),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.42),
                                blurRadius: 20,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.add_rounded,
                            color: Color(0xFF141418),
                            size: 26,
                          ),
                        ),
                      ),
                    ],
                  ),
                  ),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}

Widget _pageDot(bool active) => AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: active ? 22 : 6,
      height: 5,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: active ? 0.88 : 0.28),
        borderRadius: BorderRadius.circular(3),
      ),
    );

class _DockIcon extends StatelessWidget {
  final IconData icon;
  final bool selected;
  final String label;
  final VoidCallback onTap;
  const _DockIcon({
    super.key,
    required this.icon,
    required this.selected,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Semantics(
        label: label,
        button: true,
        child: Container(
          width: 48,
          height: 44,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            color: selected ? Colors.white.withValues(alpha: 0.16) : Colors.transparent,
          ),
          alignment: Alignment.center,
          child: Icon(
            icon,
            color: selected ? Colors.white : Colors.white.withValues(alpha: 0.62),
            size: 21,
          ),
        ),
      ),
    );
  }
}

/// Slide 9 & 10 left oval: magenta-orchid vertical luminous gradient ("Saved Quotes").
class _SavedTodayOvalCard extends StatelessWidget {
  final int count;
  final bool selected;
  final VoidCallback onTap;
  const _SavedTodayOvalCard({
    super.key,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 162,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(38),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF9C168E).withValues(alpha: 0.24),
              blurRadius: 28,
              offset: const Offset(0, 12),
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.55),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(38),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
            child: Stack(
              fit: StackFit.expand,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0.0, 0.42, 1.0],
                      colors: [
                        const Color(0xFF0A0A0E).withValues(alpha: 0.84),
                        const Color(0xFF140D16).withValues(alpha: 0.68),
                        const Color(0xFF0E0910).withValues(alpha: 0.78),
                      ],
                    ),
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(0.0, 0.58),
                      radius: 0.96,
                      stops: const [0.0, 0.38, 0.72, 1.0],
                      colors: [
                        const Color(0xFFF3B8EB).withValues(alpha: 0.72),
                        const Color(0xFFC849BA).withValues(alpha: 0.56),
                        const Color(0xFF6B1468).withValues(alpha: 0.24),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0.0, 0.28, 1.0],
                      colors: [
                        Colors.white.withValues(alpha: 0.14),
                        Colors.transparent,
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
                IgnorePointer(
                  child: CustomPaint(
                    painter: _SpecularGlassRimPainter(
                      radius: 38,
                      topColor: Colors.white.withValues(alpha: selected ? 0.88 : 0.56),
                      sideColor: Colors.white.withValues(alpha: selected ? 0.32 : 0.10),
                      bottomColor: const Color(0xFFFFC8F4).withValues(alpha: 0.44),
                      strokeWidth: selected ? 1.45 : 1.15,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(
                        'Saved Quotes',
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: _qFont(
                          14.5,
                          weight: FontWeight.w300,
                          height: 1.18,
                          color: Colors.white.withValues(alpha: 0.86),
                        ),
                      ),
                      const Spacer(),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '$count',
                          style: _qFont(
                            44,
                            weight: FontWeight.w200,
                            height: 0.95,
                            color: Colors.white,
                            shadows: [
                              Shadow(
                                color: Colors.white.withValues(alpha: 0.78),
                                blurRadius: 20,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '$count saved',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _qFont(
                          11.5,
                          weight: FontWeight.w300,
                          color: Colors.white.withValues(alpha: 0.76),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Slide 9 & 10 right oval: terracotta-to-peach-gold vertical luminous gradient ("Themes").
class _ThemesOvalCard extends StatelessWidget {
  final VoidCallback onTap;
  const _ThemesOvalCard({
    super.key,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 162,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(38),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFC25B28).withValues(alpha: 0.24),
              blurRadius: 28,
              offset: const Offset(0, 12),
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.55),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(38),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
            child: Stack(
              fit: StackFit.expand,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0.0, 0.42, 1.0],
                      colors: [
                        const Color(0xFF0A0A0E).withValues(alpha: 0.84),
                        const Color(0xFF17100D).withValues(alpha: 0.68),
                        const Color(0xFF100B09).withValues(alpha: 0.78),
                      ],
                    ),
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(0.0, 0.58),
                      radius: 0.96,
                      stops: const [0.0, 0.38, 0.72, 1.0],
                      colors: [
                        const Color(0xFFFFDAC2).withValues(alpha: 0.72),
                        const Color(0xFFE07D4B).withValues(alpha: 0.56),
                        const Color(0xFF7D3416).withValues(alpha: 0.24),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0.0, 0.28, 1.0],
                      colors: [
                        Colors.white.withValues(alpha: 0.14),
                        Colors.transparent,
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
                const IgnorePointer(
                  child: CustomPaint(
                    painter: _SpecularGlassRimPainter(
                      radius: 38,
                      topColor: Color(0x90FFFFFF),
                      sideColor: Color(0x1AFFFFFF),
                      bottomColor: Color(0x70FFD4B8),
                      strokeWidth: 1.15,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(
                        'Themes',
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _qFont(
                          14.5,
                          weight: FontWeight.w300,
                          height: 1.18,
                          color: Colors.white.withValues(alpha: 0.86),
                        ),
                      ),
                      const Spacer(),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.spa_outlined,
                              color: Colors.white.withValues(alpha: 0.96), size: 22),
                          const SizedBox(width: 8),
                          Icon(Icons.graphic_eq_rounded,
                              color: Colors.white.withValues(alpha: 0.96), size: 22),
                          const SizedBox(width: 8),
                          Icon(Icons.air_rounded,
                              color: Colors.white.withValues(alpha: 0.96), size: 22),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '${kNowssbQuotes.length} reflections',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _qFont(
                          11.5,
                          weight: FontWeight.w300,
                          color: Colors.white.withValues(alpha: 0.82),
                        ),
                      ),
                      const SizedBox(height: 3),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Slides 2–5: brushed-silver & glowing-coral pill floating over a white stippled acoustic field.
class _ActionCapsuleBand extends StatelessWidget {
  final VoidCallback onSearch;
  final VoidCallback onShuffle;
  final VoidCallback onRead;
  const _ActionCapsuleBand({
    required this.onSearch,
    required this.onShuffle,
    required this.onRead,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        height: 102,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(0xFF14151B).withValues(alpha: 0.92),
              const Color(0xFF1E1E28).withValues(alpha: 0.72),
              const Color(0xFF121318).withValues(alpha: 0.94),
            ],
          ),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.14),
            width: 0.85,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const CustomPaint(painter: _StippledBandPainter()),
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Expanded(
                      child: GestureDetector(
                        key: const ValueKey('quotes-capsule-search'),
                        onTap: onSearch,
                        child: Container(
                          height: 48,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(26),
                            gradient: const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Color(0xFFF6F5F3),
                                Color(0xFFE3DFE0),
                                Color(0xFFD5CED0),
                              ],
                            ),
                            border: Border.all(color: Colors.white, width: 1.0),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.35),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.search_rounded, color: Color(0xFF1B1A1F), size: 17),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  'Search reflections',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: _qFont(
                                    13.5,
                                    weight: FontWeight.w400,
                                    color: const Color(0xFF1B1A1F),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    GestureDetector(
                      key: const ValueKey('quotes-capsule-shuffle'),
                      onTap: onShuffle,
                      onLongPress: onRead,
                      child: Container(
                        height: 48,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(26),
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Color(0xFFFF7A30),
                              Color(0xFFF04A14),
                            ],
                          ),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.42),
                            width: 0.9,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFF04A14).withValues(alpha: 0.48),
                              blurRadius: 20,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.shuffle_rounded, color: Colors.white, size: 16),
                            const SizedBox(width: 6),
                            Text(
                              'Next',
                              style: _qFont(13.5, weight: FontWeight.w400, color: Colors.white),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Slides 6 & 8: luminous translucent dusty-rose frosted glass card in the reflections list.
class _DustyRoseFeedCard extends StatelessWidget {
  final NowssbQuote quote;
  final bool saved;
  final VoidCallback onTap;
  final VoidCallback onToggleSave;
  final VoidCallback onCopy;
  const _DustyRoseFeedCard({
    super.key,
    required this.quote,
    required this.saved,
    required this.onTap,
    required this.onToggleSave,
    required this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: _RoseFrostedGlass(
        radius: 26,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const _QuoteMark(size: 26),
                  const SizedBox(width: 8),
                  Text(
                    quote.theme.label,
                    style: _qFont(
                      12.5,
                      weight: FontWeight.w300,
                      color: Colors.white.withValues(alpha: 0.62),
                    ),
                  ),
                  const Spacer(),
                  GestureDetector(
                    key: ValueKey('quote-save-${quote.id}'),
                    onTap: onToggleSave,
                    behavior: HitTestBehavior.opaque,
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: Icon(
                        saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                        color: saved ? Colors.white : Colors.white.withValues(alpha: 0.78),
                        size: 19,
                      ),
                    ),
                  ),
                  const SizedBox(width: 2),
                  GestureDetector(
                    onTap: onCopy,
                    behavior: HitTestBehavior.opaque,
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: Icon(
                        Icons.copy_rounded,
                        color: Colors.white.withValues(alpha: 0.74),
                        size: 17,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                quote.text,
                style: _qFont(17.5, weight: FontWeight.w300, height: 1.46, spacing: -0.15),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 3. Dedicated Search Mode screen (Slide 7 & Slide 9)
// ---------------------------------------------------------------------------
class UltraQuotesSearchPage extends StatefulWidget {
  final String initialFilter;
  const UltraQuotesSearchPage({super.key, this.initialFilter = 'All'});

  @override
  State<UltraQuotesSearchPage> createState() => _UltraQuotesSearchPageState();
}

class _UltraQuotesSearchPageState extends State<UltraQuotesSearchPage> with _SavedListener {
  final TextEditingController _ctrl = TextEditingController();
  String _query = '';
  late String _filter;

  @override
  void initState() {
    super.initState();
    _filter = widget.initialFilter;
    initSaved();
  }

  @override
  void dispose() {
    disposeSaved();
    _ctrl.dispose();
    super.dispose();
  }

  List<NowssbQuote> _matches(Set<String> saved) {
    final q = _query.trim().toLowerCase();
    return kNowssbQuotes.where((item) {
      if (_filter == 'Saved' && !saved.contains(item.id)) return false;
      if (_filter != 'All' && _filter != 'Saved' && item.theme.label != _filter) return false;
      if (q.isEmpty) return true;
      return item.text.toLowerCase().contains(q) ||
          item.theme.label.toLowerCase().contains(q);
    }).toList();
  }

  void _openFocus(List<NowssbQuote> items, int index) {
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 300),
        reverseTransitionDuration: const Duration(milliseconds: 220),
        pageBuilder: (_, __, ___) => UltraQuoteFocusPage(quotes: items, initialIndex: index),
        transitionsBuilder: (_, a, __, child) => FadeTransition(
          opacity: CurvedAnimation(parent: a, curve: Curves.easeOut),
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final saved = SavedQuotes.instance.ids;
    final results = _matches(saved);
    return Scaffold(
      key: const ValueKey('ultra-quotes-search-page'),
      backgroundColor: _kObsidian,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF0A0B0F),
                  Color(0xFF14151B),
                  Color(0xFF0C0D11),
                ],
              ),
            ),
          ),
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 360,
            child: IgnorePointer(
              child: CustomPaint(painter: _RadialDotFieldPainter()),
            ),
          ),
          SafeArea(
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            _GlassCircle(
                              key: const ValueKey('quotes-search-back'),
                              icon: Icons.chevron_left_rounded,
                              tooltip: 'Back',
                              dark: true,
                              onTap: () => Navigator.of(context).maybePop(),
                            ),
                            const Spacer(),
                            Text(
                              'Search Mode',
                              style: _qFont(
                                16,
                                weight: FontWeight.w300,
                                color: Colors.white.withValues(alpha: 0.78),
                              ),
                            ),
                            const Spacer(),
                            const SizedBox(width: 42),
                          ],
                        ),
                        const SizedBox(height: 18),
                        Container(
                          width: 78,
                          height: 78,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                const Color(0xFFFF8844).withValues(alpha: 0.28),
                                Colors.transparent,
                              ],
                            ),
                          ),
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.north_east_rounded,
                            color: Colors.white,
                            size: 42,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${results.length} ${results.length == 1 ? 'quote' : 'quotes'}',
                          style: _qFont(28, weight: FontWeight.w200, spacing: -0.4),
                        ),
                        const SizedBox(height: 20),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(28),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                            child: Container(
                              height: 54,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(28),
                                color: Colors.white.withValues(alpha: 0.09),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.26),
                                  width: 0.9,
                                ),
                              ),
                              padding: const EdgeInsets.symmetric(horizontal: 18),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.search_rounded,
                                    color: Colors.white.withValues(alpha: 0.72),
                                    size: 20,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: TextField(
                                      key: const ValueKey('quotes-search-input'),
                                      controller: _ctrl,
                                      onChanged: (v) => setState(() => _query = v),
                                      style: _qFont(15, weight: FontWeight.w300),
                                      cursorColor: Colors.white,
                                      decoration: InputDecoration(
                                        border: InputBorder.none,
                                        hintText: 'Search stillness, breath, sound...',
                                        hintStyle: _qFont(
                                          15,
                                          weight: FontWeight.w300,
                                          color: Colors.white.withValues(alpha: 0.56),
                                        ),
                                        isDense: true,
                                      ),
                                    ),
                                  ),
                                  if (_query.isNotEmpty)
                                    GestureDetector(
                                      onTap: () {
                                        _ctrl.clear();
                                        setState(() => _query = '');
                                      },
                                      child: Icon(
                                        Icons.close_rounded,
                                        color: Colors.white.withValues(alpha: 0.7),
                                        size: 18,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          height: 36,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: kQuoteFilters.length,
                            separatorBuilder: (_, __) => const SizedBox(width: 8),
                            itemBuilder: (_, i) {
                              final f = kQuoteFilters[i];
                              final on = _filter == f;
                              return GestureDetector(
                                key: ValueKey('quotes-search-filter-$f'),
                                onTap: () => setState(() => _filter = f),
                                child: Container(
                                  alignment: Alignment.center,
                                  padding: const EdgeInsets.symmetric(horizontal: 16),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(20),
                                    color: on
                                        ? Colors.white.withValues(alpha: 0.94)
                                        : Colors.white.withValues(alpha: 0.08),
                                    border: Border.all(
                                      color: Colors.white.withValues(alpha: on ? 0.94 : 0.22),
                                    ),
                                  ),
                                  child: Text(
                                    f,
                                    style: _qFont(
                                      12.5,
                                      weight: on ? FontWeight.w500 : FontWeight.w300,
                                      color: on ? const Color(0xFF141418) : _kWhite,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 18),
                      ],
                    ),
                  ),
                ),
                if (results.isEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(22, 16, 22, 40),
                      child: _RoseFrostedGlass(
                        radius: 26,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 34),
                          child: Column(
                            children: [
                              const Icon(
                                Icons.search_off_rounded,
                                color: Colors.white,
                                size: 28,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'No matching reflections',
                                style: _qFont(17, weight: FontWeight.w300),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                    sliver: SliverList.separated(
                      itemCount: results.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 14),
                      itemBuilder: (_, i) {
                        final q = results[i];
                        return _DustyRoseFeedCard(
                          key: ValueKey('quote-card-${q.id}'),
                          quote: q,
                          saved: saved.contains(q.id),
                          onTap: () => _openFocus(results, i),
                          onToggleSave: () => SavedQuotes.instance.toggle(q.id),
                          onCopy: () => copyQuote(context, q),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 4. Full-screen Reading View (Slides 6 & 8: Dusty-Rose frosted glass over light beams)
// ---------------------------------------------------------------------------
class UltraQuoteFocusPage extends StatefulWidget {
  final List<NowssbQuote> quotes;
  final int initialIndex;
  const UltraQuoteFocusPage({
    super.key,
    required this.quotes,
    this.initialIndex = 0,
  });

  @override
  State<UltraQuoteFocusPage> createState() => _UltraQuoteFocusPageState();
}

class _UltraQuoteFocusPageState extends State<UltraQuoteFocusPage> with _SavedListener {
  late final PageController _ctrl;
  late int _index;

  @override
  void initState() {
    super.initState();
    initSaved();
    _index = widget.initialIndex.clamp(0, widget.quotes.length - 1);
    _ctrl = PageController(initialPage: _index);
  }

  @override
  void dispose() {
    disposeSaved();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final current = widget.quotes[_index];
    final isSaved = SavedQuotes.instance.isSaved(current.id);
    return Scaffold(
      key: const ValueKey('ultra-quote-focus-page'),
      backgroundColor: _kObsidian,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const _ReadingLightBackdrop(),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
                  child: Row(
                    children: [
                      _GlassCircle(
                        key: const ValueKey('quote-focus-close'),
                        icon: Icons.close_rounded,
                        tooltip: 'Close',
                        dark: true,
                        onTap: () => Navigator.of(context).maybePop(),
                      ),
                      const Spacer(),
                      Text(
                        '${_index + 1} of ${widget.quotes.length}',
                        style: _qFont(
                          14,
                          weight: FontWeight.w300,
                          color: Colors.white.withValues(alpha: 0.78),
                        ),
                      ),
                      const Spacer(),
                      const SizedBox(width: 42),
                    ],
                  ),
                ),
                Expanded(
                  child: PageView.builder(
                    key: const ValueKey('quote-focus-pager'),
                    controller: _ctrl,
                    itemCount: widget.quotes.length,
                    onPageChanged: (i) => setState(() => _index = i),
                    itemBuilder: (_, i) {
                      final q = widget.quotes[i];
                      return Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 18),
                          child: _RoseFrostedGlass(
                            radius: 34,
                            luminous: true,
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(26, 26, 26, 28),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const _QuoteMark(size: 28),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          q.theme.label,
                                          style: _qFont(
                                            15.5,
                                            weight: FontWeight.w300,
                                            color: Colors.white.withValues(alpha: 0.72),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    q.text,
                                    style: _qFont(
                                      23,
                                      weight: FontWeight.w300,
                                      height: 1.44,
                                      spacing: -0.25,
                                      color: Colors.white.withValues(alpha: 0.96),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _GlassCircle(
                          key: const ValueKey('quote-focus-prev'),
                          icon: Icons.chevron_left_rounded,
                          tooltip: 'Previous reflection',
                          dark: true,
                          dim: _index == 0,
                          onTap: () {
                            if (_index > 0) {
                              _ctrl.previousPage(
                                duration: const Duration(milliseconds: 240),
                                curve: Curves.easeOut,
                              );
                            }
                          },
                        ),
                        const SizedBox(width: 10),
                        _GlassPill(
                          key: const ValueKey('quote-focus-save'),
                          label: isSaved ? 'Saved' : 'Save',
                          leading:
                              isSaved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                          dark: true,
                          onTap: () => SavedQuotes.instance.toggle(current.id),
                        ),
                        const SizedBox(width: 10),
                        _GlassPill(
                          key: const ValueKey('quote-focus-copy'),
                          label: 'Copy',
                          leading: Icons.copy_rounded,
                          dark: true,
                          onTap: () => copyQuote(context, current),
                        ),
                        const SizedBox(width: 10),
                        _GlassCircle(
                          key: const ValueKey('quote-focus-next'),
                          icon: Icons.chevron_right_rounded,
                          tooltip: 'Next reflection',
                          dark: true,
                          dim: _index >= widget.quotes.length - 1,
                          onTap: () {
                            if (_index < widget.quotes.length - 1) {
                              _ctrl.nextPage(
                                duration: const Duration(milliseconds: 240),
                                curve: Curves.easeOut,
                              );
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
