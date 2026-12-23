/// NowssB Trending v2 (Ribon, Dec 23): the shared pieces of the rebuilt
/// Fashion #2 look — a static editorial backdrop picture (never a film),
/// matte hairline cards, pills and section heads. Each page composes its own
/// layout from these so no two sections or pages look alike.
library;

import 'package:flutter/material.dart';

import '../../theme/fashion_trending.dart';

/// The one background picture behind every Fashion #2 page. A still image —
/// no background video plays in this look.
const kTrendV2Backdrop = 'assets/fashion_v2/editorial_bg.webp';

abstract final class T2 {
  static const card = Color(0xFF111216);
  static const card2 = Color(0xFF121318);
  static const deep = Color(0xFF0A0A0D);
  static const bar = Color(0xFF0B0B0E);
  static const line = Color(0x1AFFFFFF);
  static const lineSoft = Color(0x12FFFFFF);
  static const sub = Color(0x99FFFFFF);
  static const muted = Color(0x66FFFFFF);
  static const ember = Color(0xFFFF4A2E);
  static const gold = Color(0xFFE9C46A);

  static const eyebrow = TextStyle(
    color: Color(0x8CFFFFFF),
    fontSize: 10.5,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.6,
  );
  static const h1 = TextStyle(
    color: Colors.white,
    fontSize: 26,
    height: 1.08,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
  );
  static const h2 = TextStyle(
    color: Colors.white,
    fontSize: 19,
    height: 1.15,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.2,
  );
  static const title = TextStyle(
    color: Colors.white,
    fontSize: 15,
    height: 1.2,
    fontWeight: FontWeight.w600,
  );
  static const body = TextStyle(color: sub, fontSize: 12.5, height: 1.35);
}

/// The static dark editorial backdrop with a soft top/bottom weight so
/// headers and the nav bar sit on something.
class TrendV2Backdrop extends StatelessWidget {
  const TrendV2Backdrop({super.key});

  @override
  Widget build(BuildContext context) => Stack(
        key: const ValueKey('trend-v2-backdrop'),
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: Colors.black),
          Image.asset(
            kTrendV2Backdrop,
            key: const ValueKey('trend-v2-backdrop-image'),
            fit: BoxFit.cover,
            alignment: Alignment.centerRight,
            gaplessPlayback: true,
            errorBuilder: (_, __, ___) => const ColoredBox(color: Colors.black),
          ),
          const IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x73000000), Color(0x1A000000), Color(0x40000000), Color(0xB3000000)],
                  stops: [0, 0.25, 0.7, 1],
                ),
              ),
            ),
          ),
        ],
      );
}

/// A matte hairline card. [glow] adds a faint accent bloom in one corner.
class T2Box extends StatelessWidget {
  const T2Box({
    super.key,
    required this.child,
    this.color = T2.card,
    this.radius = 22,
    this.padding = const EdgeInsets.all(16),
    this.glow,
    this.glowAt = Alignment.topRight,
    this.onTap,
    this.border = T2.line,
  });

  final Widget child;
  final Color color;
  final double radius;
  final EdgeInsets padding;
  final Color? glow;
  final Alignment glowAt;
  final VoidCallback? onTap;
  final Color border;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          color: color,
          borderRadius: r,
          border: Border.all(color: border),
          gradient: glow == null
              ? null
              : RadialGradient(
                  center: glowAt,
                  radius: 1.1,
                  colors: [glow!.withValues(alpha: 0.20), color],
                  stops: const [0, 0.75],
                ),
        ),
        child: InkWell(
          borderRadius: r,
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Section head: small spaced eyebrow over a title, with an optional link.
class T2Head extends StatelessWidget {
  const T2Head(this.title, {super.key, this.eyebrow, this.link, this.onLink, this.padding = const EdgeInsets.fromLTRB(20, 26, 12, 12)});
  final String title;
  final String? eyebrow;
  final String? link;
  final VoidCallback? onLink;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Padding(
        padding: padding,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (eyebrow != null) ...[
                    Text(eyebrow!.toUpperCase(), style: T2.eyebrow, maxLines: 1, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 4),
                  ],
                  Text(title, style: T2.h2, maxLines: 1, overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
            if (link != null)
              TextButton(
                onPressed: onLink,
                style: TextButton.styleFrom(foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 8)),
                child: Text('$link  →', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Colors.white)),
              ),
          ],
        ),
      );
}

/// Pill button: solid white with black ink, or a white hairline outline.
class T2Button extends StatelessWidget {
  const T2Button(this.label, {super.key, this.onTap, this.solid = true, this.icon, this.height = 40, this.dense = false});
  final String label;
  final VoidCallback? onTap;
  final bool solid;
  final IconData? icon;
  final double height;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final ink = solid ? Colors.black : Colors.white;
    return Material(
      color: solid ? Colors.white : Colors.transparent,
      shape: StadiumBorder(side: solid ? BorderSide.none : const BorderSide(color: Color(0x40FFFFFF))),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: height),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: dense ? 12 : 18, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: ink, fontSize: dense ? 12 : 13.5, fontWeight: FontWeight.w700)),
                ),
                if (icon != null) ...[
                  const SizedBox(width: 6),
                  Icon(icon, size: dense ? 14 : 16, color: ink),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Filter chip.
class T2Chip extends StatelessWidget {
  const T2Chip(this.label, {super.key, this.selected = false, this.onTap, this.dot});
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final Color? dot;

  @override
  Widget build(BuildContext context) => Material(
        color: selected ? Colors.white : const Color(0xFF121318),
        shape: StadiumBorder(side: BorderSide(color: selected ? Colors.white : T2.line)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (dot != null) ...[
                T2Dot(dot!),
                const SizedBox(width: 6),
              ],
              Text(label,
                  style: TextStyle(
                      color: selected ? Colors.black : Colors.white,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600)),
            ]),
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
          boxShadow: [BoxShadow(color: color.withValues(alpha: 0.6), blurRadius: 6)],
        ),
      );
}

/// Round icon badge on a dark disc.
class T2Badge extends StatelessWidget {
  const T2Badge(this.icon, {super.key, this.size = 40, this.color = Colors.white, this.fill = const Color(0xFF1A1B21)});
  final IconData icon;
  final double size;
  final Color color;
  final Color fill;
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: fill, shape: BoxShape.circle, border: Border.all(color: T2.line)),
        child: Icon(icon, size: size * 0.46, color: color),
      );
}

/// The Trending wave film used as an accent (a strip, a panel) — never as
/// the page background.
class T2Wave extends StatelessWidget {
  const T2Wave({super.key, required this.hue, this.radius = 0});
  final TrendHue hue;
  final double radius;
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: TrendWaveArt(hue: hue),
      );
}

/// The wave film cropped to a slim strip. The film carries its own title
/// in its left half, so the strip lays the film out in a tall box (the
/// hero panel's shape, where only the wave shows) and crops the middle.
class T2WaveStrip extends StatelessWidget {
  const T2WaveStrip({super.key, required this.hue, required this.height, this.radius = 0});
  final TrendHue hue;
  final double height;
  final double radius;
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: SizedBox(
          height: height,
          child: LayoutBuilder(builder: (context, k) {
            final w = k.maxWidth;
            final tall = w * 1.08 < height ? height : w * 1.08;
            return ClipRect(
              child: OverflowBox(
                minWidth: w,
                maxWidth: w,
                minHeight: tall,
                maxHeight: tall,
                child: TrendWaveArt(hue: hue),
              ),
            );
          }),
        ),
      );
}

/// A hairline divider inset from the left.
class T2Divider extends StatelessWidget {
  const T2Divider({super.key, this.indent = 0});
  final double indent;
  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(left: indent),
        child: const SizedBox(height: 1, width: double.infinity, child: ColoredBox(color: T2.lineSoft)),
      );
}

/// A row in a grouped hairline list.
class T2Row extends StatelessWidget {
  const T2Row({super.key, required this.icon, required this.title, this.sub, this.onTap, this.dot, this.trailing});
  final IconData icon;
  final String title;
  final String? sub;
  final VoidCallback? onTap;
  final Color? dot;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          child: Row(children: [
            Icon(icon, size: 20, color: Colors.white),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: T2.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                if (sub != null && sub!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(sub!, style: T2.body, maxLines: 1, overflow: TextOverflow.ellipsis),
                ],
              ]),
            ),
            if (dot != null) ...[T2Dot(dot!), const SizedBox(width: 10)],
            trailing ?? const Icon(Icons.chevron_right_rounded, color: T2.muted, size: 22),
          ]),
        ),
      );
}
