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

const String kQuotesSunsetAsset = 'assets/images/quotes_sunset_bg.jpg';
const String kQuotesNightAsset = 'assets/images/quotes_night_bg.jpg';
const String kQuotesDuskAsset = 'assets/images/quotes_dusk_bg.jpg';

const _kObsidian = Color(0xFF050507);
const _kWhite = Colors.white;
const _kFont = 'Inter';

// Atmospheric liquid-glass palette for the Quotes pages (My Notes language):
// luminous white type over the sage-blue dusk wash, frosted glass surfaces.
const _lqInk = Colors.white;
const _lqMuted = Color(0xC7FFFFFF);
const _lqSoft = Color(0x24FFFFFF);
const _lqOnWhite = Color(0xFF16302A);

List<BoxShadow> _lqShadow([double alpha = 0.16]) => [
      BoxShadow(color: Colors.black.withValues(alpha: alpha), blurRadius: 26, offset: const Offset(0, 10)),
    ];

/// Full-bleed My Notes atmosphere: sage-blue dusk at the top easing into deep
/// sage and forest, with soft dreamy light blobs.
class _QuotesAtmosphere extends StatelessWidget {
  const _QuotesAtmosphere();

  @override
  Widget build(BuildContext context) => const Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0.0, 0.12, 0.24, 0.34, 0.46, 0.60, 0.72, 0.80, 0.88, 0.95, 1.0],
                colors: [
                  Color(0xFF5F808F),
                  Color(0xFF5C7D8A),
                  Color(0xFF597E80),
                  Color(0xFF557A6A),
                  Color(0xFF567A50),
                  Color(0xFF527646),
                  Color(0xFF4A6C3E),
                  Color(0xFF34532C),
                  Color(0xFF1C331A),
                  Color(0xFF0E1C0E),
                  Color(0xFF0A110C),
                ],
              ),
            ),
          ),
          CustomPaint(painter: _QuotesBokehPainter()),
        ],
      );
}

class _QuotesBokehPainter extends CustomPainter {
  const _QuotesBokehPainter();

  static const _blobs = <(double, double, double, Color)>[
    (0.22, 0.06, 0.42, Color(0x26DDF1F5)),
    (0.88, 0.26, 0.36, Color(0x1FE9F4CF)),
    (0.08, 0.55, 0.34, Color(0x1FE4F2B4)),
    (0.86, 0.76, 0.36, Color(0x26D2EE9C)),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    for (final (x, y, r, c) in _blobs) {
      final center = Offset(x * size.width, y * size.height);
      final radius = r * size.width * 1.5;
      final paint = Paint()
        ..shader = RadialGradient(colors: [c, c.withValues(alpha: 0)]).createShader(
          Rect.fromCircle(center: center, radius: radius),
        );
      canvas.drawCircle(center, radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _QuotesBokehPainter oldDelegate) => false;
}

/// Luminous 1px specular rim: bright at the top, softer at the bottom.
class _QuotesRimPainter extends CustomPainter {
  const _QuotesRimPainter({required this.radius, this.top = 0.40, this.bottom = 0.14, this.circle = false});
  final double radius;
  final double top;
  final double bottom;
  final bool circle;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Colors.white.withValues(alpha: top), Colors.white.withValues(alpha: bottom)],
      ).createShader(rect);
    if (circle) {
      canvas.drawCircle(rect.center, size.shortestSide / 2 - 0.5, paint);
    } else {
      canvas.drawRRect(RRect.fromRectAndRadius(rect.deflate(0.5), Radius.circular(radius)), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _QuotesRimPainter old) =>
      old.radius != radius || old.top != top || old.bottom != bottom || old.circle != circle;
}

/// Real translucent BackdropFilter frosted liquid-glass card.
class _LightCard extends StatelessWidget {
  const _LightCard({required this.child, this.radius = 28, this.padding = EdgeInsets.zero});
  final Widget child;
  final double radius;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(radius), boxShadow: _lqShadow()),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
            child: CustomPaint(
              foregroundPainter: _QuotesRimPainter(radius: radius),
              child: Container(
                padding: padding,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(radius),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0x3DFFFFFF), Color(0x24FFFFFF)],
                  ),
                ),
                child: child,
              ),
            ),
          ),
        ),
      );
}

/// Frosted circular glass button with a luminous rim. Active = luminous white.
class _LightCircleButton extends StatelessWidget {
  const _LightCircleButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.size = 44,
    this.active = false,
    this.dim = false,
  });
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final double size;
  final bool active;
  final bool dim;
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: tooltip,
        child: Tooltip(
          message: tooltip,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: active
                ? AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: size,
                    height: size,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      boxShadow: _lqShadow(0.18),
                    ),
                    child: Icon(icon, size: size * 0.46, color: _lqOnWhite),
                  )
                : ClipOval(
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                      child: CustomPaint(
                        foregroundPainter:
                            const _QuotesRimPainter(radius: 22, circle: true, top: 0.46, bottom: 0.18),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          width: size,
                          height: size,
                          color: const Color(0x29FFFFFF),
                          child: Icon(
                            icon,
                            size: size * 0.46,
                            color: Colors.white.withValues(alpha: dim ? 0.38 : 0.95),
                          ),
                        ),
                      ),
                    ),
                  ),
          ),
        ),
      );
}

/// Frosted glass surface that can switch to a luminous solid-white state.
class _QuotesGlassSurface extends StatelessWidget {
  const _QuotesGlassSurface({
    required this.child,
    this.radius = 28,
    this.solid = false,
    this.height,
    this.padding = EdgeInsets.zero,
  });
  final Widget child;
  final double radius;
  final bool solid;
  final double? height;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final br = BorderRadius.circular(radius);
    if (solid) {
      return AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: height,
        padding: padding,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: br,
          boxShadow: [
            BoxShadow(color: Colors.white.withValues(alpha: 0.18), blurRadius: 22),
            BoxShadow(color: Colors.black.withValues(alpha: 0.16), blurRadius: 24, offset: const Offset(0, 10)),
          ],
        ),
        child: child,
      );
    }
    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: br, boxShadow: _lqShadow()),
      child: ClipRRect(
        borderRadius: br,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: CustomPaint(
            foregroundPainter: _QuotesRimPainter(radius: radius),
            child: Container(
              height: height,
              padding: padding,
              decoration: BoxDecoration(
                borderRadius: br,
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0x3DFFFFFF), Color(0x24FFFFFF)],
                ),
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Frosted glass pill used for filters and secondary actions.
class _QuotesGlassPill extends StatelessWidget {
  const _QuotesGlassPill({required this.child, this.solid = false, this.padding = EdgeInsets.zero});
  final Widget child;
  final bool solid;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext context) => AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        alignment: Alignment.center,
        padding: padding,
        decoration: BoxDecoration(
          color: solid ? Colors.white : const Color(0x26FFFFFF),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: solid ? Colors.white : const Color(0x52FFFFFF)),
          boxShadow: solid ? [BoxShadow(color: Colors.white.withValues(alpha: 0.22), blurRadius: 14)] : null,
        ),
        child: child,
      );
}

/// Small frosted glass category pill (e.g. Sound).
class _CategoryPill extends StatelessWidget {
  const _CategoryPill(this.label);
  final String label;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
        decoration: BoxDecoration(
          color: const Color(0x2EFFFFFF),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: const Color(0x52FFFFFF)),
        ),
        child: Text(label, style: _qFont(12, weight: FontWeight.w600, color: Colors.white)),
      );
}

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
  const _SunsetCardBackdrop({this.showFloorGlow = true});
  final bool showFloorGlow;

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
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(0.0, 0.98),
                      radius: 0.78,
                      stops: const [0.0, 0.36, 0.70, 1.0],
                      colors: [
                        const Color(0xFFFF7A2E).withValues(alpha: 0.92),
                        const Color(0xFFEB571C).withValues(alpha: 0.52),
                        const Color(0xFF8C351B).withValues(alpha: 0.16),
                        Colors.transparent,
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

/// Ultra-fine multi-row micro-dot acoustic waveform matching Slide 1.
class _MicroDotWave extends StatelessWidget {
  const _MicroDotWave({this.width = 236, this.height = 42, this.seed = 3, this.color = Colors.white});
  final double width;
  final double height;
  final int seed;
  final Color color;

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size(width, height),
        painter: _MicroDotWavePainter(seed, color),
      );
}

class _MicroDotWavePainter extends CustomPainter {
  _MicroDotWavePainter(this.seed, [this.color = Colors.white]);
  final Color color;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    const cols = 58;
    const rows = 11;
    final dx = size.width / (cols - 1);
    final dy = size.height / (rows - 1);
    const mid = (rows - 1) / 2;
    final p = Paint();

    for (var c = 0; c < cols; c++) {
      final t = c / (cols - 1);
      final edgeFade = math.sin(t * math.pi).clamp(0.18, 1.0);
      final wave = (0.28 +
              0.72 *
                  (0.5 + 0.5 * math.sin(t * math.pi * 4.0 + seed * 0.9)) *
                  (0.38 + 0.62 * math.sin(t * math.pi * 11.5 + seed * 1.7).abs())) *
          edgeFade;
      final half = (wave * mid).clamp(0.6, mid);
      for (var r = 0; r < rows; r++) {
        final dist = (r - mid).abs();
        if (dist <= half + 0.02) {
          final vFade = (1.0 - (dist / (mid + 0.4)) * 0.68).clamp(0.18, 1.0);
          final alpha = (0.78 * vFade * (0.55 + 0.45 * edgeFade)).clamp(0.14, 0.85);
          p.color = color.withValues(alpha: alpha);
          canvas.drawCircle(Offset(c * dx, r * dy), 0.78, p);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _MicroDotWavePainter old) => old.seed != seed;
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
  });

  final IconData icon;
  final VoidCallback onTap;
  final String tooltip;
  final double size;
  final bool active;
  final bool dim;
  final bool dark;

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
                    color: active
                        ? Colors.white.withValues(alpha: 0.94)
                        : dark
                            ? Colors.white.withValues(alpha: 0.08)
                            : Colors.white.withValues(alpha: 0.14),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: active ? 0.94 : 0.28),
                    ),
                  ),
                  child: Icon(
                    icon,
                    size: size * 0.46,
                    color: active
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
                const Positioned.fill(child: _SunsetCardBackdrop()),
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
                  padding: const EdgeInsets.fromLTRB(26, 24, 22, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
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
                          const SizedBox(width: 8),
                          _GlassCircle(
                            key: const ValueKey('ultra-quotes-card-save'),
                            icon: saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                            tooltip: saved ? 'Remove from saved' : 'Save quote',
                            active: saved,
                            size: 36,
                            onTap: () => SavedQuotes.instance.toggle(q.id),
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
                      const SizedBox(height: 22),
                      Center(
                        child: _MicroDotWave(width: 230, height: 40, seed: q.id.length),
                      ),
                      const SizedBox(height: 18),
                      Center(
                        child: _GlassPill(
                          label: 'Read all quotes',
                          leading: Icons.play_arrow_outlined,
                          castShadow: true,
                          onTap: () => _openQuotesPage(context, now: widget.nowOverride),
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
      backgroundColor: const Color(0xFF0A110C),
      body: Stack(
        fit: StackFit.expand,
        children: [
          const _QuotesAtmosphere(),
          SafeArea(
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
                        _LightCircleButton(
                          key: const ValueKey('quotes-back-btn'),
                          icon: Icons.chevron_left_rounded,
                          tooltip: 'Back',
                          onTap: () => Navigator.of(context).maybePop(),
                        ),
                        Expanded(
                          child: Center(
                            child: Text(
                              'Quotes',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: _qFont(19, weight: FontWeight.w700, spacing: -0.3, color: _lqInk),
                            ),
                          ),
                        ),
                        _LightCircleButton(
                          key: const ValueKey('quotes-open-search-btn'),
                          icon: Icons.search_rounded,
                          tooltip: 'Search quotes',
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
                              GestureDetector(
                                key: const ValueKey('quotes-featured'),
                                behavior: HitTestBehavior.opaque,
                                onTap: () => _openFocus(kNowssbQuotes, featured),
                                child: _LightCard(
                                  child: Stack(
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.fromLTRB(24, 22, 22, 20),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    _featuredOffset == 0
                                                        ? "Today's Reflection"
                                                        : 'Another Reflection',
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                    style: _qFont(
                                                      13,
                                                      weight: FontWeight.w600,
                                                      color: _lqMuted,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                _CategoryPill(featured.theme.label),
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
                                                    weight: FontWeight.w500,
                                                    height: 1.18,
                                                    spacing: -0.6,
                                                    color: _lqInk,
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
                                                weight: FontWeight.w400,
                                                color: _lqMuted,
                                              ),
                                            ),
                                            const SizedBox(height: 22),
                                            Center(
                                              child: _MicroDotWave(
                                                width: 230,
                                                height: 40,
                                                seed: featured.id.length,
                                                color: _lqInk,
                                              ),
                                            ),
                                            const SizedBox(height: 16),
                                            Row(
                                              children: [
                                                _LightCircleButton(
                                                  key: const ValueKey('quotes-featured-save'),
                                                  icon: featuredSaved
                                                      ? Icons.bookmark_rounded
                                                      : Icons.bookmark_border_rounded,
                                                  tooltip: featuredSaved
                                                      ? 'Remove from saved'
                                                      : 'Save quote',
                                                  active: featuredSaved,
                                                  size: 40,
                                                  onTap: () =>
                                                      SavedQuotes.instance.toggle(featured.id),
                                                ),
                                                const SizedBox(width: 8),
                                                _LightCircleButton(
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
                                                    child: GestureDetector(
                                                      key: const ValueKey('quotes-next-reflection'),
                                                      behavior: HitTestBehavior.opaque,
                                                      onTap: () => setState(() => _featuredOffset++),
                                                      child: Container(
                                                        padding: const EdgeInsets.symmetric(
                                                            horizontal: 18, vertical: 12),
                                                        decoration: BoxDecoration(
                                                          color: Colors.white,
                                                          borderRadius: BorderRadius.circular(30),
                                                          boxShadow: [
                                                            BoxShadow(
                                                              color: Colors.white.withValues(alpha: 0.22),
                                                              blurRadius: 16,
                                                            ),
                                                          ],
                                                        ),
                                                        child: Row(
                                                          mainAxisSize: MainAxisSize.min,
                                                          children: [
                                                            const Icon(Icons.play_arrow_outlined,
                                                                size: 15, color: _lqOnWhite),
                                                            const SizedBox(width: 7),
                                                            Text(
                                                              'Next reflection',
                                                              maxLines: 1,
                                                              overflow: TextOverflow.ellipsis,
                                                              style: _qFont(13.5,
                                                                  weight: FontWeight.w600,
                                                                  spacing: -0.1,
                                                                  color: _lqOnWhite),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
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
                                    color: on ? Colors.white : const Color(0x24FFFFFF),
                                    borderRadius: BorderRadius.circular(22),
                                    border: Border.all(color: on ? Colors.white : const Color(0x4DFFFFFF)),
                                    boxShadow: on
                                        ? [
                                            BoxShadow(
                                              color: Colors.white.withValues(alpha: 0.26),
                                              blurRadius: 14,
                                            ),
                                          ]
                                        : null,
                                  ),
                                  child: Text(
                                    f,
                                    style: _qFont(
                                      13,
                                      weight: FontWeight.w600,
                                      color: on ? _lqOnWhite : Colors.white,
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
                                  style: _qFont(19, weight: FontWeight.w700, spacing: -0.3, color: _lqInk),
                                ),
                              ),
                              Text(
                                '${list.length}',
                                style: _qFont(
                                  14,
                                  weight: FontWeight.w500,
                                  color: _lqMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                  if (list.isEmpty)
                    Padding(
                      key: const ValueKey('quotes-saved-empty'),
                      padding: const EdgeInsets.fromLTRB(20, 10, 20, 40),
                      child: _LightCard(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 34),
                          child: Column(
                            children: [
                              Container(
                                width: 56,
                                height: 56,
                                decoration: BoxDecoration(
                                  color: const Color(0x2EFFFFFF),
                                  shape: BoxShape.circle,
                                  border: Border.all(color: const Color(0x52FFFFFF)),
                                ),
                                child: const Icon(
                                  Icons.bookmark_border_rounded,
                                  color: Colors.white,
                                  size: 26,
                                ),
                              ),
                              const SizedBox(height: 14),
                              Text(
                                'No saved reflections yet',
                                style: _qFont(18, weight: FontWeight.w700, color: _lqInk),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Tap the bookmark on any reflection to keep it close.',
                                textAlign: TextAlign.center,
                                style: _qFont(
                                  13.5,
                                  weight: FontWeight.w400,
                                  color: _lqMuted,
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
                              gradient: const LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Color(0x40FFFFFF), Color(0x26FFFFFF)],
                              ),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.36),
                                width: 1,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.22),
                                  blurRadius: 24,
                                  offset: const Offset(0, 8),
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
                            color: Colors.white,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.22),
                                blurRadius: 20,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.add_rounded,
                            color: Color(0xFF1D3A3A),
                            size: 28,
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
        ],
      ),
    );
  }
}

Widget _pageDot(bool active) => AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: active ? 22 : 6,
      height: 5,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: active ? 0.95 : 0.32),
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
        selected: selected,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: selected ? Colors.white : Colors.transparent,
            ),
            alignment: Alignment.center,
            child: Icon(
              icon,
              color: selected ? _lqOnWhite : Colors.white.withValues(alpha: 0.86),
              size: 22,
            ),
          ),
        ),
      ),
    );
  }
}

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
    final ink = selected ? _lqOnWhite : Colors.white;
    final muted = selected ? _lqOnWhite.withValues(alpha: 0.7) : _lqMuted;
    return GestureDetector(
      onTap: onTap,
      child: _QuotesGlassSurface(
        radius: 28,
        solid: selected,
        height: 150,
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(selected ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                    size: 16, color: ink),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'Saved Quotes',
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _qFont(14, weight: FontWeight.w600, height: 1.18, color: ink),
                  ),
                ),
              ],
            ),
            const Spacer(),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '$count',
                style: _qFont(44, weight: FontWeight.w600, height: 0.95, spacing: -1, color: ink),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '$count saved',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _qFont(12, weight: FontWeight.w400, color: muted),
            ),
          ],
        ),
      ),
    );
  }
}

/// Right card: themes, opens search.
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
      child: _QuotesGlassSurface(
        radius: 28,
        height: 150,
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              'Themes',
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _qFont(14, weight: FontWeight.w600, height: 1.18, color: _lqInk),
            ),
            const Spacer(),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (final ic in const [Icons.spa_outlined, Icons.graphic_eq_rounded, Icons.air_rounded]) ...[
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: const Color(0x2EFFFFFF),
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0x52FFFFFF)),
                    ),
                    child: Icon(ic, color: Colors.white, size: 18),
                  ),
                  if (ic != Icons.air_rounded) const SizedBox(width: 6),
                ],
              ],
            ),
            const Spacer(),
            Text(
              '${kNowssbQuotes.length} reflections',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _qFont(12, weight: FontWeight.w400, color: _lqMuted),
            ),
            const SizedBox(height: 3),
          ],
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
      child: _LightCard(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: GestureDetector(
                key: const ValueKey('quotes-capsule-search'),
                behavior: HitTestBehavior.opaque,
                onTap: onSearch,
                child: Container(
                  height: 48,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(26),
                    color: const Color(0x24FFFFFF),
                    border: Border.all(color: const Color(0x47FFFFFF)),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.search_rounded, color: _lqInk, size: 18),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'Search reflections',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _qFont(13.5, weight: FontWeight.w500, color: _lqInk),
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
              behavior: HitTestBehavior.opaque,
              onTap: onShuffle,
              onLongPress: onRead,
              child: Container(
                height: 48,
                padding: const EdgeInsets.symmetric(horizontal: 18),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(26),
                  color: Colors.white,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.shuffle_rounded, color: _lqOnWhite, size: 16),
                    const SizedBox(width: 6),
                    Text(
                      'Next',
                      style: _qFont(13.5, weight: FontWeight.w600, color: _lqOnWhite),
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
      child: _LightCard(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 12, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _CategoryPill(quote.theme.label),
                  const Spacer(),
                  Semantics(
                    button: true,
                    label: saved ? 'Remove from saved' : 'Save quote',
                    child: GestureDetector(
                      key: ValueKey('quote-save-${quote.id}'),
                      onTap: onToggleSave,
                      behavior: HitTestBehavior.opaque,
                      child: Container(
                        width: 36,
                        height: 36,
                        margin: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: saved ? Colors.white : const Color(0x24FFFFFF),
                          border: Border.all(color: saved ? Colors.white : const Color(0x52FFFFFF)),
                        ),
                        child: Icon(
                          saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                          color: saved ? _lqOnWhite : Colors.white,
                          size: 18,
                        ),
                      ),
                    ),
                  ),
                  Semantics(
                    button: true,
                    label: 'Copy quote',
                    child: GestureDetector(
                      onTap: onCopy,
                      behavior: HitTestBehavior.opaque,
                      child: Container(
                        width: 36,
                        height: 36,
                        margin: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0x24FFFFFF),
                          border: Border.all(color: const Color(0x52FFFFFF)),
                        ),
                        child: const Icon(
                          Icons.copy_rounded,
                          color: Colors.white,
                          size: 17,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Text(
                  quote.text,
                  style: _qFont(17.5, weight: FontWeight.w500, height: 1.46, spacing: -0.15, color: _lqInk),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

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
      backgroundColor: const Color(0xFF0A110C),
      body: Stack(
        fit: StackFit.expand,
        children: [
          const _QuotesAtmosphere(),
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
                            _LightCircleButton(
                              key: const ValueKey('quotes-search-back'),
                              icon: Icons.chevron_left_rounded,
                              tooltip: 'Back',
                              onTap: () => Navigator.of(context).maybePop(),
                            ),
                            const Spacer(),
                            Text(
                              'Search Mode',
                              style: _qFont(
                                19,
                                weight: FontWeight.w700,
                                spacing: -0.3,
                                color: _lqInk,
                              ),
                            ),
                            const Spacer(),
                            const SizedBox(width: 42),
                          ],
                        ),
                        const SizedBox(height: 18),
                        Text(
                          '${results.length} ${results.length == 1 ? 'quote' : 'quotes'}',
                          style: _qFont(30, weight: FontWeight.w700, spacing: -0.6, color: _lqInk),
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
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [Color(0x3DFFFFFF), Color(0x24FFFFFF)],
                                ),
                                border: Border.all(color: const Color(0x59FFFFFF)),
                                boxShadow: _lqShadow(),
                              ),
                              padding: const EdgeInsets.symmetric(horizontal: 18),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.search_rounded,
                                    color: _lqMuted,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: TextField(
                                      key: const ValueKey('quotes-search-input'),
                                      controller: _ctrl,
                                      onChanged: (v) => setState(() => _query = v),
                                      style: _qFont(15, weight: FontWeight.w500, color: _lqInk),
                                      cursorColor: _lqInk,
                                      decoration: InputDecoration(
                                        border: InputBorder.none,
                                        hintText: 'Search stillness, breath, sound...',
                                        hintStyle: _qFont(
                                          15,
                                          weight: FontWeight.w300,
                                          color: const Color(0xB3FFFFFF),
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
                                      child: const Icon(
                                        Icons.close_rounded,
                                        color: _lqMuted,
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
                                    color: on ? Colors.white : const Color(0x24FFFFFF),
                                    border: Border.all(color: on ? Colors.white : const Color(0x4DFFFFFF)),
                                  ),
                                  child: Text(
                                    f,
                                    style: _qFont(
                                      12.5,
                                      weight: FontWeight.w600,
                                      color: on ? _lqOnWhite : Colors.white,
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
                      child: _LightCard(
                        radius: 26,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 34),
                          child: Column(
                            children: [
                              const Icon(
                                Icons.search_off_rounded,
                                color: _lqInk,
                                size: 28,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'No matching reflections',
                                style: _qFont(17, weight: FontWeight.w600, color: _lqInk),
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
      backgroundColor: const Color(0xFF0A110C),
      body: Stack(
        fit: StackFit.expand,
        children: [
          const _QuotesAtmosphere(),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
                  child: Row(
                    children: [
                      _LightCircleButton(
                        key: const ValueKey('quote-focus-close'),
                        icon: Icons.close_rounded,
                        tooltip: 'Close',
                        onTap: () => Navigator.of(context).maybePop(),
                      ),
                      const Spacer(),
                      Text(
                        '${_index + 1} of ${widget.quotes.length}',
                        style: _qFont(
                          14,
                          weight: FontWeight.w600,
                          color: _lqMuted,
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
                          child: _LightCard(
                            radius: 28,
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(26, 26, 26, 28),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _CategoryPill(q.theme.label),
                                  const SizedBox(height: 16),
                                  Text(
                                    q.text,
                                    style: _qFont(
                                      23,
                                      weight: FontWeight.w500,
                                      height: 1.44,
                                      spacing: -0.25,
                                      color: _lqInk,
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
                        _LightCircleButton(
                          key: const ValueKey('quote-focus-prev'),
                          icon: Icons.chevron_left_rounded,
                          tooltip: 'Previous reflection',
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
                        GestureDetector(
                          key: const ValueKey('quote-focus-save'),
                          behavior: HitTestBehavior.opaque,
                          onTap: () => SavedQuotes.instance.toggle(current.id),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
                            decoration: BoxDecoration(
                              color: isSaved ? Colors.white : const Color(0x26FFFFFF),
                              borderRadius: BorderRadius.circular(30),
                              border: Border.all(color: isSaved ? Colors.white : const Color(0x52FFFFFF)),
                              boxShadow: _lqShadow(0.12),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  isSaved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                                  size: 16,
                                  color: isSaved ? _lqOnWhite : Colors.white,
                                ),
                                const SizedBox(width: 7),
                                Text(
                                  isSaved ? 'Saved' : 'Save',
                                  style: _qFont(13.5,
                                      weight: FontWeight.w600,
                                      color: isSaved ? _lqOnWhite : Colors.white),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        GestureDetector(
                          key: const ValueKey('quote-focus-copy'),
                          behavior: HitTestBehavior.opaque,
                          onTap: () => copyQuote(context, current),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
                            decoration: BoxDecoration(
                              color: const Color(0x26FFFFFF),
                              borderRadius: BorderRadius.circular(30),
                              border: Border.all(color: const Color(0x52FFFFFF)),
                              boxShadow: _lqShadow(0.12),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.copy_rounded, size: 16, color: _lqInk),
                                const SizedBox(width: 7),
                                Text('Copy', style: _qFont(13.5, weight: FontWeight.w600, color: _lqInk)),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        _LightCircleButton(
                          key: const ValueKey('quote-focus-next'),
                          icon: Icons.chevron_right_rounded,
                          tooltip: 'Next reflection',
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
