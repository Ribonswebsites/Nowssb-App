/// NowssB Trending v2 (Ribon, Dec 23): the shared pieces of the rebuilt
/// Fashion #2 look — a static editorial backdrop picture (never a film),
/// real Store photography for word cards (never a text poster),
/// matte hairline cards, pills and section heads. Each page composes its own
/// layout from these so no two sections or pages look alike.
library;

import 'package:nowssb/widgets/nowssb_icon.dart';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../media/nwsb_video.dart';
import '../../theme/fashion_trending.dart' show TrendWaveArt;

import '../../data/word_art.dart';
import '../../data/word_photos.dart';
import '../store/store_word_page.dart' show kBannedWordPhotos;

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
            alignment: Alignment.center,
            gaplessPlayback: true,
            filterQuality: FilterQuality.medium,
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
    // NowssB glass: the backdrop blurred through a dark frosted pane with a
    // crisp 1px hairline and a soft top-left sheen.
    final pane = Color.alphaBlend(const Color(0x10FFFFFF), color.withValues(alpha: color.a * 0.58));
    return ClipRRect(
      borderRadius: r,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Material(
          color: Colors.transparent,
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: r,
              border: Border.all(color: border == T2.line ? const Color(0x24FFFFFF) : border),
              gradient: glow == null
                  ? LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color.alphaBlend(const Color(0x0DFFFFFF), pane), pane],
                    )
                  : RadialGradient(
                      center: glowAt,
                      radius: 1.1,
                      colors: [Color.alphaBlend(glow!.withValues(alpha: 0.20), pane), pane],
                      stops: const [0, 0.75],
                    ),
            ),
            child: InkWell(
              borderRadius: r,
              onTap: onTap,
              child: Padding(padding: padding, child: child),
            ),
          ),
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
                  IconlyIcon(icon, size: dense ? 14 : 16, color: ink),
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
        color: selected ? Colors.white : const Color(0xB3121318),
        shape: StadiumBorder(side: BorderSide(color: selected ? Colors.white : const Color(0x24FFFFFF))),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
              if (dot != null) ...[
                T2Dot(dot!),
                const SizedBox(width: 6),
              ],
              // Shrinks to fit a tight slot instead of clipping.
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(label,
                      maxLines: 1,
                      style: TextStyle(
                          color: selected ? Colors.black : Colors.white,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600)),
                ),
              ),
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
        child: IconlyIcon(icon, size: size * 0.46, color: color),
      );
}

/// The Store's real photography (assets/word_photos) for every Fashion #2
/// word card — never a text poster, never a film. A word with its own Store
/// photo shows it; a word without one borrows an unused photo from the Store
/// set so no two cards on a page repeat.
final List<String> _kT2PhotoPool = () {
  final s = <String>{
    for (final e in kWordPhotos.entries)
      if (!kBannedWordPhotos.contains(e.key)) e.value,
  };
  return s.toList()..sort();
}();

String? _t2OwnPhoto(String word) {
  final k = WordArt.keyOf(word);
  if (k.isEmpty || kBannedWordPhotos.contains(k)) return null;
  return wordPhotoFor(word);
}

int _t2Hash(String s) {
  var h = 7;
  for (final c in s.codeUnits) {
    h = (h * 31 + c) & 0x7fffffff;
  }
  return h;
}

/// One distinct Store photo for each word in [words] (keys are the words as
/// given). Own photos first, then unused Store photos for the rest.
Map<String, String> t2PhotoMap(Iterable<String> words) {
  final list = words.toList();
  final out = <String, String>{};
  final used = <String>{};
  for (final w in list) {
    if (out.containsKey(w)) continue;
    final own = _t2OwnPhoto(w);
    if (own != null && !used.contains(own)) {
      out[w] = own;
      used.add(own);
    }
  }
  final pool = _kT2PhotoPool;
  var overflow = 0;
  for (final w in list) {
    if (out.containsKey(w) || pool.isEmpty) continue;
    var i = _t2Hash(WordArt.keyOf(w)) % pool.length;
    var n = 0;
    while (n < pool.length && used.contains(pool[i])) {
      i = (i + 1) % pool.length;
      n++;
    }
    // Every Store photo is already on the page: cycle from the start so a
    // repeat lands a whole catalogue away, never next to its twin.
    final pic = n < pool.length ? pool[i] : pool[overflow++ % pool.length];
    out[w] = pic;
    used.add(pic);
  }
  return out;
}

/// A single word's Store photo (own photo, else a stable Store photo).
String t2WordPhoto(String word) =>
    _t2OwnPhoto(word) ??
    (_kT2PhotoPool.isEmpty ? kTrendV2Backdrop : _kT2PhotoPool[_t2Hash(WordArt.keyOf(word)) % _kT2PhotoPool.length]);

/// A Store photo filling its box (BoxFit.cover), cleanly clipped.
class T2Photo extends StatelessWidget {
  const T2Photo(this.asset, {super.key, this.radius = 0, this.alignment = Alignment.center});
  final String asset;
  final double radius;
  final Alignment alignment;
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Image.asset(
          asset,
          key: ValueKey('t2-photo:$asset'),
          fit: BoxFit.cover,
          alignment: alignment,
          width: double.infinity,
          height: double.infinity,
          gaplessPlayback: true,
          filterQuality: FilterQuality.medium,
          errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFF1A1B21)),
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
            IconlyIcon(icon, size: 20, color: Colors.white),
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
            trailing ?? const IconlyIcon(Icons.chevron_right_rounded, color: T2.muted, size: 22),
          ]),
        ),
      );
}


/// A round glass icon button (header actions, prev/next).
class T2Round extends StatelessWidget {
  const T2Round(this.icon, {super.key, required this.onTap, this.size = 44, this.tooltip, this.badge = 0});
  final IconData icon;
  final VoidCallback? onTap;
  final double size;
  final String? tooltip;
  final int badge;
  @override
  Widget build(BuildContext context) {
    final b = SizedBox(
      width: size,
      height: size,
      child: T2Box(
        radius: size / 2,
        padding: EdgeInsets.zero,
        color: const Color(0xCC14151A),
        onTap: onTap,
        child: Center(child: IconlyIcon(icon, size: size * 0.45, color: onTap == null ? T2.muted : Colors.white)),
      ),
    );
    final w = badge <= 0
        ? b
        : Stack(clipBehavior: Clip.none, children: [
            b,
            Positioned(
              right: -2,
              top: -2,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
                child: Text('$badge', style: const TextStyle(color: Colors.black, fontSize: 10, fontWeight: FontWeight.w800)),
              ),
            ),
          ]);
    return tooltip == null ? w : Tooltip(message: tooltip!, child: w);
  }
}

/// A circular progress ring (the reference's readiness / reps ring).
class T2Ring extends StatelessWidget {
  const T2Ring({super.key, required this.value, required this.size, this.stroke = 6, this.child, this.colors = const [Color(0xFFFF8A3D), Color(0xFF9C7BFF)]});
  final double value;
  final double size;
  final double stroke;
  final Widget? child;
  final List<Color> colors;
  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _RingPainter(value.clamp(0.0, 1.0), stroke, colors),
          child: child == null ? null : Center(child: child),
        ),
      );
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.v, this.stroke, this.colors);
  final double v;
  final double stroke;
  final List<Color> colors;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final r = rect.deflate(stroke / 2);
    canvas.drawArc(r, 0, math.pi * 2, false, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = const Color(0x2EFFFFFF));
    if (v <= 0) return;
    canvas.drawArc(r, -math.pi / 2, math.pi * 2 * v, false, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(colors: colors, startAngle: -math.pi / 2, endAngle: math.pi * 1.5, transform: const GradientRotation(-math.pi / 2)).createShader(rect));
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.v != v || old.stroke != stroke;
}

/// NowssB's wave film, framed at its natural 16:9 size inside a circle:
/// only the film's own wave (its right half) shows — never its baked-in
/// title, and the film is never stretched or squished (BoxFit.cover inside
/// an exact 16:9 box).
class T2WaveCircle extends StatelessWidget {
  const T2WaveCircle({super.key, required this.size});
  final double size;
  @override
  Widget build(BuildContext context) {
    // The film is laid out 2.16x the circle wide (so its right half is a
    // touch wider than the circle and its centre divider stays out) at an
    // exact 16:9 height, then pinned to its right edge.
    final w = size * 2.16;
    final h = w * 9 / 16;
    return ClipOval(
      child: SizedBox(
        width: size,
        height: size,
        child: OverflowBox(
          minWidth: w,
          maxWidth: w,
          minHeight: h,
          maxHeight: h,
          alignment: Alignment.centerRight,
          child: SizedBox(
            width: w,
            height: h,
            child: const NwsbVideo(
              key: ValueKey('t2-wave-film'),
              asset: TrendWaveArt.wave,
              poster: TrendWaveArt.wavePoster,
              fit: BoxFit.cover,
              autoplay: true,
              loop: true,
              obeyMotion: true,
            ),
          ),
        ),
      ),
    );
  }
}

/// A glass search field with an optional trailing pill action.
class T2Search extends StatelessWidget {
  const T2Search({super.key, required this.controller, required this.hint, required this.onChanged, this.action, this.onAction, this.actionIcon = Icons.add_circle_outline_rounded});
  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;
  final String? action;
  final VoidCallback? onAction;
  final IconData actionIcon;
  @override
  Widget build(BuildContext context) => T2Box(
        radius: 28,
        padding: const EdgeInsets.fromLTRB(16, 5, 5, 5),
        color: const Color(0xCC111216),
        child: Row(children: [
          const IconlyIcon(Icons.search_rounded, color: T2.sub, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              style: const TextStyle(color: Colors.white, fontSize: 14),
              cursorColor: Colors.white,
              decoration: InputDecoration(
                isCollapsed: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                border: InputBorder.none,
                hintText: hint,
                hintStyle: const TextStyle(color: T2.muted, fontSize: 14),
              ),
            ),
          ),
          if (controller.text.isNotEmpty)
            IconButton(
              onPressed: () {
                controller.clear();
                onChanged('');
              },
              icon: const IconlyIcon(Icons.close_rounded, color: T2.sub, size: 18),
            ),
          if (action != null)
            Material(
              color: Colors.white,
              shape: const StadiumBorder(),
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: onAction,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    IconlyIcon(actionIcon, size: 16, color: Colors.black),
                    const SizedBox(width: 6),
                    Text(action!, style: const TextStyle(color: Colors.black, fontSize: 12.5, fontWeight: FontWeight.w700)),
                  ]),
                ),
              ),
            ),
        ]),
      );
}

/// A small frosted label pill laid over a photo.
class T2Tag extends StatelessWidget {
  const T2Tag(this.text, {super.key, this.icon, this.light = false});
  final String text;
  final IconData? icon;
  final bool light;
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: light ? const Color(0xF2FFFFFF) : const Color(0x59000000),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0x33FFFFFF)),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (icon != null) ...[IconlyIcon(icon, size: 12, color: light ? Colors.black : Colors.white), const SizedBox(width: 4)],
              Flexible(child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: light ? Colors.black : Colors.white, fontSize: 10.5, fontWeight: FontWeight.w700))),
            ]),
          ),
        ),
      );
}
