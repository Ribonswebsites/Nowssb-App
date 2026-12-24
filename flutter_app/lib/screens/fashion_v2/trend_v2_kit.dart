/// NowssB Trending v2 (Fashion #2) — shared frosted-glass kit matched
/// dot-to-dot to Ribon's two Instagram references (DgsBKCwqR5I & DgnJNzVGDZZ).
///
/// * Static dark editorial backdrop (never a background video).
/// * ONLY the approved NowssB Store mark (`assets/store/nowssb-store-mark.png`)
///   for word/Store visuals, and `assets/icons/logo-disc.webp` for the brand.
/// * Frosted glassmorphism surfaces, warm-orange signature pills, segmented
///   progress rings, and zero health/medical/benefit claims.
library;

import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:nowssb/widgets/nowssb_icon.dart';

import '../../media/nwsb_video.dart';
import '../../theme/fashion_trending.dart' show TrendWaveArt;

/// Static dark editorial backdrop behind every Fashion #2 page.
const kTrendV2Backdrop = 'assets/store/nowssb-store-mark.png';

/// Approved NowssB Store mark (dark luxury white-framed bag with headphones
/// and NOWSSB STORE NowssB text). The ONLY word/Store image in Fashion #2.
const kTrendV2StoreMark = 'assets/store/nowssb-store-mark.png';

/// Real NowssB disc logo.
const kTrendV2Logo = 'assets/icons/logo-disc.webp';

/// The new minimal NowssB icon (white background, charcoal N + sound orb).
const kNowssBMarkV2 = 'assets/icons/nowssb-mark-v2.png';

/// Fashion #2 full-bleed visuals matched dot-to-dot to DgnJNzVGDZZ.
const kTrendV2HomeHero = 'assets/fashion2/fashion2_home_hero.jpg';
const kTrendV2LibraryMap = 'assets/fashion2/fashion2_library_map.jpg';
const kTrendV2Rec1 = 'assets/fashion2/fashion2_rec_1.jpg';
const kTrendV2Rec2 = 'assets/fashion2/fashion2_rec_2.jpg';
const kTrendV2Story1 = 'assets/fashion2/fashion2_story_1.jpg';

abstract final class T2 {
  static const card = Color(0xFFFFFFFF);
  static const card2 = Color(0xFFFFFFFF);
  static const deep = Color(0xFFFFFFFF);
  static const bar = Color(0xFFFFFFFF);
  static const line = Color(0x24000000);
  static const lineSoft = Color(0x14000000);
  static const sub = Color(0x9E000000);
  static const muted = Color(0x6B000000);
  static const ember = Color(0xFFFF7A3D);
  static const orange = Color(0xFFFF8F24);
  static const orangeDeep = Color(0xFFED6E0A);
  static const violet = Color(0xFF8B7CF6);
  static const gold = Color(0xFFE9C46A);
  static const mint = Color(0xFF4ADE80);

  static const orangeGrad = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFA83E), Color(0xFFF0730D)],
  );

  static const eyebrow = TextStyle(
    color: Color(0x8C000000),
    fontSize: 10.5,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.5,
  );
  static const h1 = TextStyle(
    color: Color(0xFF18181B),
    fontSize: 25,
    height: 1.1,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.45,
  );
  static const h2 = TextStyle(
    color: Color(0xFF18181B),
    fontSize: 18,
    height: 1.18,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.25,
  );
  static const title = TextStyle(
    color: Color(0xFF18181B),
    fontSize: 15,
    height: 1.2,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.1,
  );
  static const body = TextStyle(color: sub, fontSize: 12.5, height: 1.35);
}

/// Static dark editorial backdrop with soft top/bottom vignette.
class TrendV2Backdrop extends StatelessWidget {
  const TrendV2Backdrop({super.key});

  @override
  Widget build(BuildContext context) => const DecoratedBox(
        key: ValueKey('trend-v2-backdrop'),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFFFFF), Color(0xFFF7F7F9)],
          ),
        ),
        child: SizedBox.expand(),
      );
}

class T2Box extends StatelessWidget {
  const T2Box({
    super.key,
    required this.child,
    this.radius = 24,
    this.padding,
    this.color,
    this.border,
    this.onTap,
    this.blur = 20,
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry? padding;
  final Color? color;
  final Color? border;
  final VoidCallback? onTap;
  final double blur;

  @override
  Widget build(BuildContext context) {
    final base = color ?? Colors.white;
    Widget inner = Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            base,
            base,
          ],
        ),
        border: Border.all(color: border ?? T2.lineSoft, width: 1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 20,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );
    if (blur > 0) {
      inner = ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: inner,
        ),
      );
    }
    if (onTap == null) return inner;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(radius),
        splashColor: const Color(0x18000000),
        highlightColor: const Color(0x0D000000),
        child: inner,
      ),
    );
  }
}

/// Real NowssB circular disc logo.
class T2BrandAvatar extends StatelessWidget {
  const T2BrandAvatar({super.key, this.size = 38});
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white,
          border: Border.all(color: const Color(0x33000000)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Image.asset(
          kNowssBMarkV2,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => const Center(
            child: Text('N', style: TextStyle(color: Color(0xFF18181B), fontWeight: FontWeight.w700)),
          ),
        ),
      );
}

/// Warm orange gradient pill CTA matching DgnJNzVGDZZ (Upgrade, Follow, Plan New).
class T2OrangePill extends StatelessWidget {
  const T2OrangePill({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.height = 38,
    this.horizontal = 16,
    this.fontSize = 13,
    this.expand = false,
  });

  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final double height;
  final double horizontal;
  final double fontSize;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final pill = Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Ink(
          height: height,
          padding: EdgeInsets.symmetric(horizontal: horizontal),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            gradient: T2.orangeGrad,
            boxShadow: const [
              BoxShadow(
                color: Color(0x59FF7A1A),
                blurRadius: 16,
                offset: Offset(0, 5),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                IconlyIcon(icon!, size: 15, color: Colors.white),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: fontSize,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.1,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return expand ? SizedBox(width: double.infinity, child: pill) : pill;
  }
}

/// Section header with optional circular arrow action button.
class T2Head extends StatelessWidget {
  const T2Head({
    super.key,
    required this.title,
    this.eyebrow,
    this.action,
    this.onAction,
  });

  final String title;
  final String? eyebrow;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (eyebrow != null) ...[
                  Text(eyebrow!.toUpperCase(), style: T2.eyebrow, maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 3),
                ],
                Text(title, style: T2.h2, maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          if (onAction != null) ...[
            const SizedBox(width: 10),
            if (action != null && action!.isNotEmpty)
              GestureDetector(
                onTap: onAction,
                behavior: HitTestBehavior.opaque,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    color: const Color(0x14000000),
                    border: Border.all(color: T2.lineSoft),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(action!, style: const TextStyle(color: T2.sub, fontSize: 12, fontWeight: FontWeight.w600)),
                      const SizedBox(width: 4),
                      const IconlyIcon(Icons.arrow_forward_rounded, size: 13, color: Color(0xFF18181B)),
                    ],
                  ),
                ),
              )
            else
              T2Round(icon: Icons.arrow_forward_rounded, size: 32, onTap: onAction!),
          ],
        ],
      );
}

/// Primary (solid white) or secondary (frosted glass) pill button.
class T2Button extends StatelessWidget {
  const T2Button({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.primary = true,
    this.compact = false,
  });

  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final bool primary;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final fg = primary ? Colors.white : Color(0xFF18181B);
    return Material(
      color: primary ? Color(0xFF18181B) : const Color(0x16000000),
      shape: StadiumBorder(
        side: primary ? BorderSide.none : const BorderSide(color: T2.line),
      ),
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 14 : 18,
            vertical: compact ? 9 : 12,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                IconlyIcon(icon!, size: compact ? 14 : 16, color: fg),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: fg,
                    fontSize: compact ? 12.5 : 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Filter pill chip matching DgnJNzVGDZZ slide 1 (solid active pill + frosted inactive).
class T2Chip extends StatelessWidget {
  const T2Chip({
    super.key,
    required this.label,
    required this.active,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Material(
        color: active ? Color(0xFF18181B) : Colors.white,
        shape: StadiumBorder(
          side: BorderSide(color: active ? Color(0xFF18181B) : const Color(0x1A000000)),
        ),
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  IconlyIcon(icon!, size: 14, color: active ? Colors.white : T2.sub),
                  const SizedBox(width: 5),
                ],
                Text(
                  label,
                  style: TextStyle(
                    color: active ? Colors.white : const Color(0xD9000000),
                    fontSize: 12.5,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}

class T2Dot extends StatelessWidget {
  const T2Dot(this.color, {super.key, this.size = 7});
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: color.withValues(alpha: .65), blurRadius: 8)],
        ),
      );
}

class T2Badge extends StatelessWidget {
  const T2Badge({super.key, required this.icon, this.tint, this.size = 40});
  final IconData icon;
  final Color? tint;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = tint ?? Color(0xFF18181B);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: tint == null ? const Color(0x14000000) : c.withValues(alpha: .16),
        border: Border.all(color: tint == null ? T2.line : c.withValues(alpha: .32)),
      ),
      child: Center(child: IconlyIcon(icon, color: c, size: size * .46)),
    );
  }
}

/// The approved NowssB Store mark (`assets/store/nowssb-store-mark.png`)
/// framed on pure black so the luxury bag, headphones and NOWSSB STORE text
/// stay sharp and uncropped across every word and Store card.
/// Bright airy editorial surface with the approved Store mark framed in the
/// middle (light-mode hero / card art for Fashion #2).
class T2LightArt extends StatelessWidget {
  const T2LightArt({super.key, this.size = 112, this.align = const Alignment(0, -0.3), this.tone = 0});
  final double size;
  final Alignment align;
  final int tone;
  static const _tones = <List<Color>>[
    [Color(0xFFCFE6F7), Color(0xFFE9F2F8), Color(0xFFF4E7D6)],
    [Color(0xFFEFF2F5), Color(0xFFE7EEE9), Color(0xFFF5EFE6)],
    [Color(0xFFF7E3D3), Color(0xFFF6EEE6), Color(0xFFE9E6F8)],
  ];
  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: _tones[tone % _tones.length],
            stops: const [0, 0.55, 1],
          ),
        ),
        child: Align(
          alignment: align,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(size * .2),
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: const [BoxShadow(color: Color(0x2E1A3550), blurRadius: 22, offset: Offset(0, 10))],
            ),
            clipBehavior: Clip.antiAlias,
            child: const T2StoreMark(padding: EdgeInsets.zero, fit: BoxFit.cover),
          ),
        ),
      );
}

class T2StoreMark extends StatelessWidget {
  const T2StoreMark({
    super.key,
    this.padding = const EdgeInsets.all(6),
    this.fit = BoxFit.contain,
    this.radius = 0,
  });

  final EdgeInsetsGeometry padding;
  final BoxFit fit;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final child = ColoredBox(
      color: Colors.white,
      child: Padding(
        padding: padding,
        child: Image.asset(
          kTrendV2StoreMark,
          fit: fit,
          alignment: Alignment.center,
          gaplessPlayback: true,
          filterQuality: FilterQuality.medium,
          errorBuilder: (_, __, ___) => const ColoredBox(color: Colors.white),
        ),
      ),
    );
    if (radius <= 0) return child;
    return ClipRRect(borderRadius: BorderRadius.circular(radius), child: child);
  }
}

class T2Divider extends StatelessWidget {
  const T2Divider({super.key, this.indent = 0});
  final double indent;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(left: indent),
        child: const SizedBox(height: 1, child: ColoredBox(color: T2.lineSoft)),
      );
}

class T2Row extends StatelessWidget {
  const T2Row({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.tint,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Color? tint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              T2Badge(icon: icon, tint: tint, size: 36),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(title, style: T2.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                    if (subtitle != null && subtitle!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(subtitle!, style: T2.body, maxLines: 1, overflow: TextOverflow.ellipsis),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              trailing ?? const IconlyIcon(Icons.chevron_right_rounded, color: T2.muted, size: 20),
            ],
          ),
        ),
      );
}

/// Circular frosted or solid icon button.
class T2Round extends StatelessWidget {
  const T2Round({
    super.key,
    required this.icon,
    required this.onTap,
    this.size = 40,
    this.light = false,
    this.orange = false,
    this.badge,
  });

  final IconData icon;
  final VoidCallback onTap;
  final double size;
  final bool light;
  final bool orange;
  final int? badge;

  @override
  Widget build(BuildContext context) => Material(
        color: orange ? T2.orange : (light ? Color(0xFF18181B) : const Color(0xCCFFFFFF)),
        shape: CircleBorder(
          side: (light || orange) ? BorderSide.none : const BorderSide(color: T2.line),
        ),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: size,
            height: size,
            child: Stack(
              alignment: Alignment.center,
              children: [
                IconlyIcon(
                  icon,
                  size: size * .46,
                  color: light ? Colors.white : Color(0xFF18181B),
                ),
                if (badge != null && badge! > 0)
                  Positioned(
                    right: 4,
                    top: 4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                      decoration: const ShapeDecoration(color: T2.orange, shape: StadiumBorder()),
                      child: Text(
                        badge! > 99 ? '99+' : '$badge',
                        style: const TextStyle(color: Color(0xFF18181B), fontSize: 9.5, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
}

/// Glowing circular readiness ring matching DgsBKCwqR5I left screen (76 / READINESS).
class T2Ring extends StatelessWidget {
  const T2Ring({
    super.key,
    required this.progress,
    required this.value,
    required this.label,
    this.size = 86,
  });

  final double progress;
  final String value;
  final String label;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: size - 14,
              height: size - 14,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0x40FFFFFF),
                border: Border.all(color: const Color(0x18000000)),
              ),
            ),
            CustomPaint(
              size: Size.square(size),
              painter: _RingPainter(progress.clamp(0.0, 1.0)),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    color: Color(0xFF18181B),
                    fontSize: 22,
                    height: 1.05,
                    fontWeight: FontWeight.w400,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label.toUpperCase(),
                  style: const TextStyle(
                    color: Color(0xB3000000),
                    fontSize: 8.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.1,
                  ),
                ),
              ],
            ),
          ],
        ),
      );
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.p);
  final double p;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 5;
    final rect = Rect.fromCircle(center: c, radius: r);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = const Color(0x22000000)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.5,
    );
    final sweep = (p <= 0 ? 0.68 : p) * math.pi * 2;
    final grad = const SweepGradient(
      startAngle: -math.pi / 2,
      endAngle: math.pi * 1.5,
      colors: [Color(0xFFFFA53B), Color(0xFFFF6D59), Color(0xFF9B86FF), Color(0xFFFFA53B)],
      stops: [0.0, 0.35, 0.72, 1.0],
    ).createShader(rect);
    canvas.drawArc(
      rect,
      -math.pi / 2,
      sweep,
      false,
      Paint()
        ..shader = grad
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.5
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.p != p;
}

/// Large segmented circular progress ring matching DgsBKCwqR5I right screen
/// (Upper body strength / REPS 8/12 / 4 to go) with clean frosted empty center.
class T2SegmentedRing extends StatelessWidget {
  const T2SegmentedRing({
    super.key,
    required this.current,
    required this.total,
    this.topLabel = 'WORDS',
    this.size = 224,
  });

  final int current;
  final int total;
  final String topLabel;
  final double size;

  @override
  Widget build(BuildContext context) {
    final safeTotal = total <= 0 ? 1 : total;
    final safeCur = current.clamp(0, safeTotal);
    final left = (safeTotal - safeCur).clamp(0, safeTotal);

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Soft dreamy lavender ambient glow behind ring (exact DgsBKCwqR5I right)
          Container(
            width: size + 24,
            height: size + 24,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [Color(0x2E9B8CFA), Color(0x16B4A7FF), Color(0x00FFFFFF)],
                stops: [0.45, 0.78, 1.0],
              ),
            ),
          ),
          // Frosted empty center disc
          ClipOval(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
              child: Container(
                width: size - 44,
                height: size - 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFFFFFFFF), Color(0xFFFAF9FC)],
                  ),
                  border: Border.all(color: const Color(0x22000000)),
                ),
              ),
            ),
          ),
          CustomPaint(
            size: Size.square(size),
            painter: _SegmentedRingPainter(current: safeCur, total: safeTotal),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                topLabel.toUpperCase(),
                style: const TextStyle(
                  color: T2.muted,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.4,
                ),
              ),
              const SizedBox(height: 2),
              Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    '$safeCur',
                    style: const TextStyle(
                      color: Color(0xFF18181B),
                      fontSize: 54,
                      height: 1.0,
                      fontWeight: FontWeight.w300,
                      letterSpacing: -1.5,
                    ),
                  ),
                  const SizedBox(width: 2),
                  Text(
                    '/$safeTotal',
                    style: const TextStyle(
                      color: T2.muted,
                      fontSize: 20,
                      height: 1.0,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                left == 0 ? 'Session ready' : '$left to go',
                style: const TextStyle(
                  color: Color(0xFFA799FF),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SegmentedRingPainter extends CustomPainter {
  _SegmentedRingPainter({required this.current, required this.total});
  final int current;
  final int total;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final outerR = size.width / 2 - 2;
    final r = size.width / 2 - 14;
    final rect = Rect.fromCircle(center: c, radius: r);

    // Subtle outer hairline halo
    canvas.drawCircle(
      c,
      outerR,
      Paint()
        ..color = const Color(0x18000000)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    const segCount = 6;
    const gap = 0.14;
    final segSweep = (math.pi * 2 - segCount * gap) / segCount;
    final filledSegs = ((current / (total <= 0 ? 1 : total)) * segCount).ceil().clamp(1, segCount);

    for (var k = 0; k < segCount; k++) {
      final start = -math.pi / 2 + k * (segSweep + gap) + gap / 2;
      final active = k < filledSegs;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9.5
        ..strokeCap = StrokeCap.round;

      if (active) {
        final isWarm = k == 0 || k == segCount - 1;
        paint.color = isWarm ? const Color(0xFFFF7A3D) : const Color(0xFF8B7CF6);
      } else {
        paint.color = const Color(0x1F000000);
      }
      canvas.drawArc(rect, start, segSweep, false, paint);
    }

    // Crisp dot marker on the ring matching DgsBKCwqR5I right
    final dotAngle = -math.pi / 2 + filledSegs * (segSweep + gap);
    final dotPos = Offset(c.dx + r * math.cos(dotAngle), c.dy + r * math.sin(dotAngle));
    canvas.drawCircle(dotPos, 6.5, Paint()..color = const Color(0xFFFFFFFF));
    canvas.drawCircle(dotPos, 4.5, Paint()..color = const Color(0xFF18181B));
  }

  @override
  bool shouldRepaint(_SegmentedRingPainter old) => old.current != current || old.total != total;
}

/// Kept for compatibility with tests; Practice now uses T2SegmentedRing.
class T2WaveCircle extends StatelessWidget {
  const T2WaveCircle({super.key, required this.progress, this.size = 224});
  final double progress;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(size: Size.square(size), painter: _RingPainter(progress.clamp(0.0, 1.0))),
            Padding(
              padding: const EdgeInsets.all(14),
              child: ClipOval(
                child: ColoredBox(
                  color: Colors.white,
                  child: AspectRatio(
                    aspectRatio: 16 / 9,
                    child: NwsbVideo(
                      asset: TrendWaveArt.wave,
                      poster: TrendWaveArt.wavePoster,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
}

/// Frosted search pill with inline warm orange CTA pill (exact DgnJNzVGDZZ slide 1).
class T2Search extends StatelessWidget {
  const T2Search({
    super.key,
    required this.controller,
    required this.hint,
    required this.onChanged,
    this.actionLabel,
    this.actionIcon,
    this.onAction,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;
  final String? actionLabel;
  final IconData? actionIcon;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Container(
        height: 48,
        padding: const EdgeInsets.only(left: 14, right: 5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: const Color(0xCCFFFFFF),
          border: Border.all(color: T2.line),
        ),
        child: Row(
          children: [
            const IconlyIcon(Icons.search_rounded, size: 18, color: T2.muted),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: controller,
                onChanged: onChanged,
                style: const TextStyle(color: Color(0xFF18181B), fontSize: 13.5),
                cursorColor: Color(0xFF18181B),
                decoration: InputDecoration(
                  isDense: true,
                  border: InputBorder.none,
                  hintText: hint,
                  hintStyle: const TextStyle(color: T2.muted, fontSize: 13.5),
                ),
              ),
            ),
            if (controller.text.isNotEmpty)
              IconButton(
                onPressed: () {
                  controller.clear();
                  onChanged('');
                },
                icon: const IconlyIcon(Icons.close_rounded, size: 16, color: T2.muted),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(width: 28, height: 28),
              ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(width: 6),
              T2OrangePill(
                label: actionLabel!,
                icon: actionIcon,
                onTap: onAction!,
                height: 38,
                horizontal: 14,
                fontSize: 12.5,
              ),
            ],
          ],
        ),
      );
}

/// Frosted or solid pill tag overlaid on media cards.
class T2Tag extends StatelessWidget {
  const T2Tag(this.label, {super.key, this.icon, this.light = false});
  final String label;
  final IconData? icon;
  final bool light;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: light ? Color(0xFF18181B) : const Color(0xB8FFFFFF),
          border: light ? null : Border.all(color: const Color(0x2E000000)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              IconlyIcon(icon!, size: 12, color: icon == Icons.star_rounded ? T2.orange : (light ? Colors.white : T2.orange)),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: light ? Colors.white : Color(0xFF18181B),
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.2,
              ),
            ),
          ],
        ),
      );
}


/// Real BackdropFilter frosted-glass pill overlay for full-bleed photo cards.
class T2GlassPill extends StatelessWidget {
  const T2GlassPill(
    this.label, {
    super.key,
    this.icon,
    this.overPhoto = false,
    this.light = false,
    this.frosted = false,
    this.trailing,
  });

  final String label;
  final IconData? icon;
  final bool overPhoto;
  final bool light;
  final bool frosted;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final sigma = frosted ? 16.0 : (overPhoto ? 14.0 : 12.0);
    final bg = light
        ? const Color(0xEBFFFFFF)
        : frosted
            ? const Color(0x52FFFFFF)
            : overPhoto
                ? const Color(0x47FFFFFF)
                : const Color(0xB8FFFFFF);
    final border = light
        ? const Color(0x40FFFFFF)
        : frosted
            ? const Color(0x73FFFFFF)
            : overPhoto
                ? const Color(0x66FFFFFF)
                : const Color(0xD9FFFFFF);
    final fg = overPhoto && !light && !frosted ? Colors.white : const Color(0xFF18181B);
    final iconColor = icon == Icons.star_rounded
        ? const Color(0xFFFF981A)
        : (frosted
            ? const Color(0xFF18181B)
            : (overPhoto && !light ? Colors.white : T2.orange));

    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5.5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: bg,
            border: Border.all(color: border, width: 1.0),
            boxShadow: const [
              BoxShadow(color: Color(0x14000000), blurRadius: 8, offset: Offset(0, 2)),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                IconlyIcon(icon!, size: 12.5, color: iconColor),
                const SizedBox(width: 4.5),
              ],
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: fg,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.1,
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 6),
                trailing!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Real BackdropFilter circular frosted-glass button for map & Practice overlays.
class T2GlassCircle extends StatelessWidget {
  const T2GlassCircle({
    super.key,
    required this.icon,
    required this.onTap,
    this.size = 38,
    this.dark = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final double size;
  final bool dark;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: ClipOval(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: dark ? const Color(0xF018181B) : const Color(0xD9FFFFFF),
                border: Border.all(
                  color: dark ? const Color(0x26FFFFFF) : const Color(0xF2FFFFFF),
                  width: 1,
                ),
                boxShadow: const [
                  BoxShadow(color: Color(0x1A000000), blurRadius: 10, offset: Offset(0, 3)),
                ],
              ),
              child: Center(
                child: IconlyIcon(
                  icon,
                  size: size * 0.48,
                  color: dark ? Colors.white : const Color(0xFF18181B),
                ),
              ),
            ),
          ),
        ),
      );
}

/// Dark frosted glassmorphism capsule bottom dock with glowing orange center
/// button — dot-to-dot match to DgnJNzVGDZZ slide 0 & slide 1.
class TrendV2BottomDock extends StatelessWidget {
  const TrendV2BottomDock({
    super.key,
    required this.activeTab,
    required this.onSelectTab,
  });

  /// Shell tab index: 0=Home, 1=Practice(center), 2=Library, 3=Store, 4=Profile.
  final int activeTab;
  final ValueChanged<int> onSelectTab;

  @override
  Widget build(BuildContext context) {
    Widget slot(int tab, IconData icon, IconData activeIcon) {
      final active = activeTab == tab;
      return Expanded(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onSelectTab(tab),
          child: SizedBox(
            height: 54,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  active ? activeIcon : icon,
                  size: 23,
                  color: active ? Colors.white : const Color(0x8CFFFFFF),
                ),
                const SizedBox(height: 4),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  width: active ? 4.5 : 0,
                  height: active ? 4.5 : 0,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0xFFFF7A1A),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return DecoratedBox(
      decoration: const BoxDecoration(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
        boxShadow: [
          BoxShadow(color: Color(0x33000000), blurRadius: 24, offset: Offset(0, -6)),
        ],
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            padding: EdgeInsets.fromLTRB(12, 10, 12, math.max(14.0, bottomInset + 10)),
            decoration: const BoxDecoration(
              borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
              color: Color(0xF017181B),
              border: Border(top: BorderSide(color: Color(0x24FFFFFF), width: 1)),
            ),
            child: Row(
              children: [
                slot(0, Icons.home_outlined, Icons.home_rounded),
                slot(2, Icons.route_outlined, Icons.route_rounded),
                // Center glowing warm orange pill button (Practice)
                GestureDetector(
                  key: const ValueKey('f2-dock-center'),
                  onTap: () => onSelectTab(1),
                  child: Container(
                    width: 68,
                    height: 46,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(23),
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFFFFB44C), Color(0xFFFF7A1A), Color(0xFFE65C00)],
                      ),
                      boxShadow: const [
                        BoxShadow(color: Color(0x80FF7A1A), blurRadius: 18, offset: Offset(0, 4)),
                      ],
                    ),
                        child: Center(
                          child: Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 1.8),
                            ),
                            child: Center(
                              child: Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white, width: 1.6),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                slot(3, Icons.auto_awesome_outlined, Icons.auto_awesome_rounded),
                slot(4, Icons.people_outline_rounded, Icons.people_rounded),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
