/// Normal #2 — Ultra Simple detail pages.
///
/// The opened Word page (owned words from Home / Library and Store words)
/// follows slide 3 of the DINEOS reference: a white page with a minimal back
/// button + NowssB wordmark, a black round and an outlined round button top-right, a
/// soft yellow tag pill, a large light two-line title with a small chip, a
/// full-bleed photo with a frosted glass chip and ringed hotspots, and a
/// black rounded card with two dark dial tiles and a white arrow button.
/// [UltraDetailFrame] (the dark sheet) stays for other detail pages.
library;

import 'package:nowssb/widgets/nowssb_icon.dart';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../data/cart_bag.dart';
import '../../data/entitlements.dart';
import '../../data/content.dart';
import '../../data/models.dart';
import '../../data/practice_progress.dart';
import '../../data/word_art.dart';
import '../../data/word_backgrounds.dart';
import '../../data/word_photos.dart';
import '../../data/word_voice.dart';
import '../../data/word_posters.dart';
import '../../widgets/content_lock.dart' show ensureWordOpen;
import '../practice_player.dart';
import '../poster/poster_kit.dart' show inr;
import '../store/cart_pages.dart';
import '../store/store_word_page.dart'
    show kBannedWordPhotos, kNowssbWordFallback;
import 'ultra_kit.dart';

void _push(BuildContext context, Widget page) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

/// The dark sheet frame.
class UltraDetailFrame extends StatelessWidget {
  const UltraDetailFrame({
    super.key,
    required this.title,
    required this.children,
    this.trailing,
    this.bottom,
  });

  final String title;
  final List<Widget> children;
  final Widget? trailing;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return Scaffold(
      backgroundColor: const Color(0xFFF1F1F4),
      body: Column(
        children: [
          SizedBox(height: top + 10),
          Expanded(
            child: Container(
              decoration: const BoxDecoration(
                color: U.dark,
                borderRadius: BorderRadius.vertical(top: Radius.circular(34)),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0x55FFFFFF),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 8, 16, 6),
                    child: Row(
                      children: [
                        URoundIcon(
                          icon: Icons.arrow_back_rounded,
                          dark: true,
                          tooltip: 'Back',
                          onTap: () => Navigator.of(context).maybePop(),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: uText(
                              19,
                              FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        if (trailing != null) trailing!,
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                      children: children,
                    ),
                  ),
                  if (bottom != null)
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        16,
                        8,
                        16,
                        14 + MediaQuery.paddingOf(context).bottom,
                      ),
                      child: bottom!,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ───────────────────────────── Shared pieces ─────────────────────────────

/// Slide 3 colours.
class _W {
  static const page = Colors.white;
  static const tag = Color(0xFFF8E9A6); // "Dish of the day" pill
  static const tagInk = Color(0xFF2B2716);
  static const outline = Color(0xFFE3E3E8);
  static const tile = Color(
    0xFF000000,
  ); // pure-black boxes inside the glass card
  static const tileLine = Color(0x1FFFFFFF); // white hairline, alpha 0.12
  static const dial = Color(0xFF2B2B30);
  static const yellow = Color(0xFFF3D77A);
  static const blue = Color(0xFFA9C4E6);
  static const soft = Color(0xFFF4F5F8);
}

/// The word's own Store photograph (assets/word_photos), else its concept
/// still, else admin art, else [fallback] — never a live-drawn text poster.
String ultraWordPhoto(String word, {String fallback = ''}) {
  final key = WordArt.keyOf(word);
  if (!kBannedWordPhotos.contains(key)) {
    final photo = wordPhotoFor(word);
    if (photo != null && photo.isNotEmpty) return photo;
  }
  final bg = wordBackgroundFor(word);
  if (bg != null && bg.isNotEmpty) return bg;
  if (!kBannedWordPhotos.contains(key)) {
    final admin = WordArt.instance.imageOf(word);
    if (admin != null && admin.isNotEmpty) return admin;
  }
  if (fallback.isNotEmpty &&
      !isLivePoster(fallback) &&
      !fallback.contains('word_posters/')) {
    return fallback;
  }
  return kNowssbWordFallback;
}

Word? _libraryWord(String title) {
  final k = title.trim().toLowerCase();
  if (k.isEmpty) return null;
  for (final w in ContentStore.instance.library) {
    if (w.word.trim().toLowerCase() == k) return w;
  }
  return null;
}

class _Circle extends StatelessWidget {
  const _Circle({
    required this.icon,
    required this.onTap,
    required this.tooltip,
    this.fill = Colors.white,
    this.ink = U.ink,
    this.border,
    this.size = 48,
    this.badge = 0,
    this.widgetKey,
  });
  final IconData icon;
  final VoidCallback onTap;
  final String tooltip;
  final Color fill;
  final Color ink;
  final Color? border;
  final double size;
  final int badge;
  final Key? widgetKey;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: GestureDetector(
          key: widgetKey,
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: SizedBox(
            width: size,
            height: size,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      color: fill,
                      shape: BoxShape.circle,
                      border: border == null
                          ? null
                          : Border.all(color: border!, width: 1.2),
                    ),
                    alignment: Alignment.center,
                    child: IconlyIcon(icon, size: size * 0.44, color: ink),
                  ),
                ),
                if (badge > 0)
                  Positioned(
                    right: -2,
                    top: -2,
                    child: Container(
                      constraints: const BoxConstraints(
                        minWidth: 18,
                        minHeight: 18,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: U.badge,
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                      child: Text(
                        badge > 9 ? '9+' : '$badge',
                        style: uText(9.5, FontWeight.w700, color: Colors.white),
                      ),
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

/// Minimal back button + NowssB wordmark on the left, two round buttons on the right.
class _Header extends StatelessWidget {
  const _Header({required this.dark, required this.outlined});
  final Widget dark;
  final Widget outlined;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 8, 16, 0),
      child: Row(
        children: [
          Tooltip(
            message: 'Back',
            child: Semantics(
              button: true,
              label: 'Back',
              child: GestureDetector(
                key: const ValueKey('ultra-word-back'),
                behavior: HitTestBehavior.opaque,
                onTap: () => Navigator.of(context).maybePop(),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: _W.outline, width: 1.2),
                  ),
                  alignment: Alignment.center,
                  child: const IconlyIcon(
                    Icons.arrow_back_rounded,
                    size: 20,
                    color: U.ink,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                'NowssB',
                maxLines: 1,
                style: uText(20, FontWeight.w600, spacing: -0.2, color: U.ink),
              ),
            ),
          ),
          const Spacer(),
          dark,
          const SizedBox(width: 8),
          outlined,
        ],
      ),
    );
  }
}

/// The photo with the title block over its faded top, a frosted glass chip
/// and ringed hotspots — the top two thirds of slide 3.
class _Hero extends StatelessWidget {
  const _Hero({
    required this.photo,
    required this.word,
    required this.tag,
    required this.title,
    required this.chips,
    required this.glassTitle,
    required this.glassSub,
    required this.card,
  });
  final Widget card;
  final String photo;
  final String word;
  final String tag;
  final String title;
  final List<(IconData, String)> chips;
  final String glassTitle;
  final String glassSub;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        final h = (w * 1.16).clamp(380.0, 560.0);
        return Stack(
          children: [
            // Full-bleed photo, running behind the black card to its bottom.
            Positioned(
              left: 0,
              right: 0,
              top: h * 0.30,
              bottom: 0,
              child: ShaderMask(
                blendMode: BlendMode.dstIn,
                shaderCallback: (r) => const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x00000000),
                    Color(0xFF000000),
                    Color(0xFF000000),
                  ],
                  stops: [0, 0.22, 1],
                ).createShader(r),
                child: ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (r) => const LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [Color(0x33000000), Color(0xFF000000)],
                    stops: [0, 0.34],
                  ).createShader(r),
                  child: UImage(photo, word: word),
                ),
              ),
            ),
            Column(
              children: [
                SizedBox(
                  height: h,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // Ringed hotspots on the photo.
                      for (final p in const [
                        (0.70, 0.52),
                        (0.46, 0.80),
                        (0.80, 0.92),
                      ])
                        Positioned(
                          left: w * p.$1 - 15,
                          top: h * p.$2 - 15,
                          child: const IgnorePointer(child: _Hotspot()),
                        ),
                      // Title block.
                      Positioned(
                        left: 20,
                        right: 20,
                        top: 18,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              key: const ValueKey('ultra-word-tag'),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: _W.tag,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                tag,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: uText(
                                  13.5,
                                  FontWeight.w500,
                                  color: _W.tagInk,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              title,
                              key: const ValueKey('ultra-word-title'),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: uText(
                                36,
                                FontWeight.w400,
                                height: 1.04,
                                spacing: -0.6,
                              ),
                            ),
                            const SizedBox(height: 10),
                            ClipRRect(
                              key: const ValueKey('ultra-word-tab-glass'),
                              borderRadius: BorderRadius.circular(20),
                              child: BackdropFilter(
                                filter: ui.ImageFilter.blur(
                                  sigmaX: 16,
                                  sigmaY: 16,
                                ),
                                child: Container(
                                  padding: const EdgeInsets.all(5),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.62),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: const Color(0xFF17171C)
                                          .withValues(alpha: 0.08),
                                      width: 1,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                          alpha: 0.05,
                                        ),
                                        blurRadius: 12,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: [
                                      for (final ch in chips)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.white.withValues(
                                              alpha: 0.78,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              15,
                                            ),
                                            border: Border.all(
                                              color: Colors.white.withValues(
                                                alpha: 0.85,
                                              ),
                                              width: 1,
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              IconlyIcon(
                                                ch.$1,
                                                size: 14,
                                                color: const Color(0xFFE2B33C),
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                ch.$2,
                                                maxLines: 1,
                                                style: uText(
                                                  12.5,
                                                  FontWeight.w500,
                                                  color: U.ink2,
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
                          ],
                        ),
                      ),
                      // Frosted glass chip.
                      Positioned(
                        left: 14,
                        top: h * 0.60,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(maxWidth: w * 0.62),
                          child: _GlassChip(title: glassTitle, sub: glassSub),
                        ),
                      ),
                    ],
                  ),
                ),
                card,
              ],
            ),
          ],
        );
      },
    );
  }
}

class _Hotspot extends StatelessWidget {
  const _Hotspot();
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: 0.18),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.9),
          width: 1.4,
        ),
      ),
      alignment: Alignment.center,
      child: Container(
        width: 7,
        height: 7,
        decoration: const BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}

class _GlassChip extends StatelessWidget {
  const _GlassChip({required this.title, required this.sub});
  final String title;
  final String sub;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          key: const ValueKey('ultra-word-glass'),
          padding: const EdgeInsets.fromLTRB(6, 6, 18, 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            gradient: LinearGradient(
              colors: [
                const Color(0xFF3A3A40).withValues(alpha: 0.56),
                const Color(0xFF8A8A92).withValues(alpha: 0.26),
              ],
            ),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.36),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const IconlyIcon(
                  Icons.graphic_eq_rounded,
                  size: 20,
                  color: U.ink,
                ),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: uText(14, FontWeight.w600, color: Colors.white),
                    ),
                    Text(
                      sub,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: uText(
                        12,
                        FontWeight.w400,
                        color: Colors.white.withValues(alpha: 0.72),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One dial tile: big value, a round dial with a filled sector and a white
/// hand, the label under it.
class _DialTile extends StatelessWidget {
  const _DialTile({
    required this.value,
    required this.suffix,
    required this.fraction,
    required this.color,
    required this.label,
    this.segments = 0,
  });
  final String value;
  final String suffix;
  final double fraction;
  final Color color;
  final String label;
  final int segments;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        key: const ValueKey('ultra-word-tile'),
        padding: const EdgeInsets.fromLTRB(10, 16, 10, 14),
        decoration: BoxDecoration(
          color: _W.tile,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: _W.tileLine),
        ),
        child: Column(
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: value,
                      style: uText(26, FontWeight.w400, color: Colors.white),
                    ),
                    if (suffix.isNotEmpty)
                      TextSpan(
                        text: suffix,
                        style: uText(15, FontWeight.w400, color: Colors.white),
                      ),
                  ],
                ),
                maxLines: 1,
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: 92,
              height: 92,
              child: CustomPaint(
                painter: _DialPainter(
                  fraction: fraction.clamp(0.0, 1.0),
                  color: color,
                  segments: segments,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: uText(
                13.5,
                FontWeight.w400,
                color: Colors.white.withValues(alpha: 0.82),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DialPainter extends CustomPainter {
  _DialPainter({
    required this.fraction,
    required this.color,
    this.segments = 0,
  });
  final double fraction;
  final Color color;
  final int segments;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    final tick = Paint()
      ..color = const Color(0xFF6A6A72)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 12; i++) {
      final a = -math.pi / 2 + i * math.pi / 6;
      final d = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(c + d * (r - 1), c + d * (r - 6), tick);
    }
    final inner = r - 11;
    canvas.drawCircle(c, inner, Paint()..color = _W.dial);
    // Fine dot texture like the reference dial.
    final dot = Paint()..color = const Color(0xFF3B3B42);
    for (double y = -inner; y <= inner; y += 4) {
      for (double x = -inner; x <= inner; x += 4) {
        if (x * x + y * y < (inner - 2) * (inner - 2)) {
          canvas.drawCircle(c + Offset(x, y), 0.7, dot);
        }
      }
    }
    if (fraction > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: inner),
        -math.pi / 2,
        math.pi * 2 * fraction,
        true,
        Paint()..color = color,
      );
    }
    if (segments > 1) {
      final sep = Paint()
        ..color = _W.tile
        ..strokeWidth = 2;
      for (var i = 1; i < segments; i++) {
        final a = -math.pi / 2 + i * 2 * math.pi / segments;
        canvas.drawLine(c, c + Offset(math.cos(a), math.sin(a)) * inner, sep);
      }
    }
    final hand = Paint()
      ..color = Colors.white
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(c, c + Offset(0, -(inner + 9)), hand);
    canvas.drawCircle(c, 3, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_DialPainter old) =>
      old.fraction != fraction ||
      old.color != color ||
      old.segments != segments;
}

/// The black bottom card: icon + title + white arrow, two dial tiles, then
/// the page's two pill buttons.
class _BlackCard extends StatelessWidget {
  const _BlackCard({
    required this.title,
    required this.icon,
    required this.onArrow,
    required this.arrowTooltip,
    required this.tiles,
    required this.primary,
    required this.secondary,
  });
  final String title;
  final IconData icon;
  final VoidCallback onArrow;
  final String arrowTooltip;
  final List<Widget> tiles;
  final Widget primary;
  final Widget secondary;

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.all(Radius.circular(34));
    return Container(
      key: const ValueKey('ultra-word-card'),
      margin: const EdgeInsets.symmetric(horizontal: 12),
      decoration: const BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: Color(0x2E000000),
            blurRadius: 30,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          key: const ValueKey('ultra-word-card-glass'),
          filter: ui.ImageFilter.blur(sigmaX: 22, sigmaY: 22),
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
            decoration: BoxDecoration(
              borderRadius: radius,
              // Frosted smoke glass: the photo blurs through it.
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withValues(alpha: 0.30),
                  const Color(0xFF8E8E96).withValues(alpha: 0.26),
                  const Color(0xFF2A2A30).withValues(alpha: 0.34),
                ],
                stops: const [0.0, 0.45, 1.0],
              ),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.45),
                width: 1,
              ),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.55),
                          width: 1.2,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: IconlyIcon(icon, size: 20, color: Colors.white),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: uText(17, FontWeight.w500, color: Colors.white),
                      ),
                    ),
                    _Circle(
                      widgetKey: const ValueKey('ultra-word-arrow'),
                      icon: Icons.arrow_outward_rounded,
                      tooltip: arrowTooltip,
                      onTap: onArrow,
                      size: 46,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: tiles,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(flex: 11, child: primary),
                    const SizedBox(width: 10),
                    Expanded(flex: 9, child: secondary),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.title, required this.body});
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(
        color: _W.soft,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title.toUpperCase(),
            style: uText(11.5, FontWeight.w600, color: U.muted, spacing: 0.8),
          ),
          const SizedBox(height: 6),
          Text(
            body,
            style: uText(15, FontWeight.w400, color: U.ink, height: 1.45),
          ),
        ],
      ),
    );
  }
}

/// The whole slide-3 page: header, hero, black card overlapping the photo,
/// then the word's information cards.
class _WordPage extends StatelessWidget {
  const _WordPage({
    super.key,
    required this.header,
    required this.hero,
    required this.info,
  });
  final Widget header;
  final Widget hero;
  final List<Widget> info;

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    return Scaffold(
      backgroundColor: _W.page,
      body: ListView(
        padding: EdgeInsets.only(top: pad.top + 6, bottom: pad.bottom + 28),
        children: [header, hero, ...info],
      ),
    );
  }
}

/// The header's black round button: plays the word's recording (Listen /
/// Stop). A locked word asks to unlock first.
class _ListenCircle extends StatefulWidget {
  const _ListenCircle({required this.word, required this.open});
  final Word word;
  final bool open;
  @override
  State<_ListenCircle> createState() => _ListenCircleState();
}

class _ListenCircleState extends State<_ListenCircle> {
  bool _playing = false;

  @override
  void dispose() {
    if (_playing) WordVoice.instance.stop();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_playing) {
      await WordVoice.instance.stop();
      if (mounted) setState(() => _playing = false);
      return;
    }
    if (!widget.open) {
      final ok = await ensureWordOpen(context, widget.word);
      if (!ok || !mounted) return;
    }
    if (!WordVoice.hasVoice(widget.word)) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(content: Text('No recording for this word yet')),
      );
      return;
    }
    setState(() => _playing = true);
    try {
      await WordVoice.instance.play(widget.word);
    } catch (_) {}
    if (mounted) setState(() => _playing = false);
  }

  @override
  Widget build(BuildContext context) => _Circle(
    widgetKey: const ValueKey('ultra-word-listen'),
    icon: _playing ? Icons.stop_rounded : Icons.headphones_rounded,
    tooltip: _playing ? 'Stop' : 'Listen',
    fill: U.ink,
    ink: Colors.white,
    onTap: _toggle,
  );
}

// ───────────────────────────── Word detail ─────────────────────────────

class UltraWordDetail extends StatelessWidget {
  const UltraWordDetail({super.key, required this.word, required this.open});
  final Word word;
  final bool open;

  @override
  Widget build(BuildContext context) {
    final w = word;
    final photo = ultraWordPhoto(w.word, fallback: w.img);
    final saveId = 'word:${w.word.trim().toLowerCase()}';
    void practise() async {
      if (!open) {
        final ok = await ensureWordOpen(context, w);
        if (!ok || !context.mounted) return;
      }
      _push(context, PracticePlayerScreen(words: [w], title: w.word));
    }

    final facts = <(String, String)>[
      if (open && w.meaning.isNotEmpty) ('Meaning', w.meaning),
      if (w.benefit.isNotEmpty) ('What it does', w.benefit),
      if (w.organ.isNotEmpty) ('Where it works', w.organ),
      if (w.mouthPos.isNotEmpty) ('Your mouth', w.mouthPos),
      if (w.resonance.isNotEmpty) ('Where you feel it', w.resonance),
      if (w.mistake.isNotEmpty) ('The common mistake', w.mistake),
      if (w.tip.isNotEmpty) ('A tip', w.tip),
      if (w.notes.isNotEmpty) ('Notes', w.notes),
    ];
    final stages = w.stages.isNotEmpty ? w.stages.length : 3;

    return ListenableBuilder(
      listenable: Listenable.merge([
        CartBag.instance,
        PracticeProgress.instance,
      ]),
      builder: (context, _) {
        final saved = CartBag.instance.inWish(saveId);
        // Real practice numbers for the dial tiles.
        final pp = PracticeProgress.instance;
        final week = pp.thisWeekDays.map((d) => d.date).toSet();
        final wordDays = <String>{
          for (final s in pp.sessionsSnapshot)
            if ('${s['word'] ?? ''}'.toLowerCase() == w.word.toLowerCase() &&
                week.contains('${s['date'] ?? ''}'))
              '${s['date']}',
        }.length;
        final weekPct = ((wordDays / 7) * 100).round();
        final today = pp.todaySessions;
        const goal = PracticeProgress.dailyPracticeGoal;
        final todayPct = ((today / goal).clamp(0.0, 1.0) * 100).round();

        return _WordPage(
          key: const ValueKey('ultra-word-detail'),
          header: _Header(
            dark: _ListenCircle(word: w, open: open),
            outlined: _Circle(
              widgetKey: const ValueKey('ultra-word-save'),
              icon: saved
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              tooltip: saved ? 'Saved' : 'Save',
              border: _W.outline,
              ink: saved ? U.badge : U.ink,
              onTap: () {
                if (saved) {
                  CartBag.instance.removeWishlist(saveId);
                } else {
                  CartBag.instance.addWishlist(
                    BagItem(
                      id: saveId,
                      title: w.word,
                      subtitle: w.origin,
                      image: photo,
                      price: w.price,
                      kind: 'Word',
                    ),
                  );
                }
              },
            ),
          ),
          hero: _Hero(
            photo: photo,
            word: w.word,
            tag: open ? 'Your word' : 'Locked word',
            title: w.word,
            chips: [(Icons.graphic_eq_rounded, '$stages stages')],
            glassTitle: w.origin.isNotEmpty ? w.origin : 'Natural origin',
            glassSub: w.phonetic.isNotEmpty
                ? w.phonetic
                : 'Listen and practise',
            card: _BlackCard(
              title: 'Practice status',
              icon: Icons.insights_rounded,
              arrowTooltip: open ? 'Practise' : 'Unlock this word',
              onArrow: practise,
              tiles: [
                _DialTile(
                  value: '$weekPct',
                  suffix: '%',
                  fraction: weekPct / 100,
                  color: _W.yellow,
                  label: 'This week ($wordDays)',
                ),
                const SizedBox(width: 10),
                _DialTile(
                  value: '$todayPct',
                  suffix: '%',
                  fraction: todayPct / 100,
                  color: _W.blue,
                  label: 'Today ($today/$goal)',
                ),
              ],
              primary: UWhitePillButton(
                key: const ValueKey('ultra-word-practise'),
                label: open ? 'Practise' : 'Unlock',
                icon: open ? Icons.play_arrow_rounded : Icons.lock_open_rounded,
                onTap: practise,
              ),
              secondary: UDarkPillButton(
                label: 'All words',
                onTap: () => Navigator.of(context).maybePop(),
              ),
            ),
          ),
          info: [
            const SizedBox(height: 8),
            if (!open)
              const _InfoCard(
                title: 'Locked',
                body: 'Recordings, video and meaning open when you own the word or have a plan.',
              ),
            if (w.deva.isNotEmpty) _InfoCard(title: 'Written as', body: w.deva),
            if (w.description.isNotEmpty)
              _InfoCard(title: 'About this word', body: w.description),
            for (final f in facts) _InfoCard(title: f.$1, body: f.$2),
          ],
        );
      },
    );
  }
}

// ───────────────────── Store product detail (word / meaning / ebook) ─────────

class UltraProductDetail extends StatelessWidget {
  const UltraProductDetail({
    super.key,
    required this.kind,
    required this.title,
    required this.root,
    required this.picture,
    required this.about,
    required this.highlights,
    required this.open,
    required this.price,
    required this.itemId,
    required this.item,
    required this.onAddToCart,
    required this.onBuy,
    required this.onOpenOwned,
  });

  final String kind;
  final String title;
  final String root;
  final String picture;
  final String about;
  final List<String> highlights;
  final bool open;
  final num price;
  final String itemId;
  final BagItem Function() item;
  final VoidCallback onAddToCart;
  final VoidCallback onBuy;
  final VoidCallback onOpenOwned;

  @override
  Widget build(BuildContext context) {
    final photo = ultraWordPhoto(title, fallback: picture);
    final libWord = _libraryWord(title);
    return ListenableBuilder(
      listenable: Listenable.merge([CartBag.instance, Entitlements.instance]),
      builder: (context, _) {
        final inCart = CartBag.instance.inCart(itemId);
        final wished = CartBag.instance.inWish(itemId);
        final priceText = price <= 0 ? 'Free' : (open ? 'Owned' : inr(price));
        final listenWord =
            (libWord != null && open && WordVoice.hasVoice(libWord))
            ? libWord
            : null;
        void toggleSave() {
          if (wished) {
            CartBag.instance.removeWishlist(itemId);
          } else {
            CartBag.instance.addWishlist(item());
          }
        }

        final mainTap = open ? onOpenOwned : onBuy;
        return _WordPage(
          key: const ValueKey('ultra-product-detail'),
          header: listenWord != null
              ? _Header(
                  dark: _ListenCircle(word: listenWord, open: true),
                  outlined: _Circle(
                    widgetKey: const ValueKey('ultra-word-save'),
                    icon: wished
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    tooltip: wished ? 'Saved' : 'Save',
                    border: _W.outline,
                    ink: wished ? U.badge : U.ink,
                    onTap: toggleSave,
                  ),
                )
              : _Header(
                  dark: _Circle(
                    widgetKey: const ValueKey('ultra-word-save'),
                    icon: wished
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    tooltip: wished ? 'Saved' : 'Save',
                    fill: U.ink,
                    ink: wished ? const Color(0xFFFF6B95) : Colors.white,
                    onTap: toggleSave,
                  ),
                  outlined: _Circle(
                    widgetKey: const ValueKey('ultra-word-cart'),
                    icon: Icons.shopping_bag_outlined,
                    tooltip: 'Cart',
                    border: _W.outline,
                    badge: CartBag.instance.cartCount,
                    onTap: () => _push(context, const CartPage()),
                  ),
                ),
          hero: _Hero(
            photo: photo,
            word: title,
            tag: open ? 'Your word' : kind,
            title: title,
            chips: [
              (Icons.graphic_eq_rounded, '3 stages'),
              (Icons.sell_outlined, priceText),
            ],
            glassTitle: root.isNotEmpty ? root : kind,
            glassSub: open ? 'In your library' : 'Yours to keep',
            card: _BlackCard(
              title: open ? 'In your library' : 'What you get',
              icon: Icons.receipt_long_rounded,
              arrowTooltip: open ? 'Open' : 'Buy now',
              onArrow: mainTap,
              tiles: [
                const _DialTile(
                  value: '3',
                  suffix: '',
                  fraction: 1,
                  segments: 3,
                  color: _W.yellow,
                  label: 'Stages (3)',
                ),
                const SizedBox(width: 10),
                _DialTile(
                  value: priceText,
                  suffix: '',
                  fraction: open ? 1 : 0.5,
                  color: _W.blue,
                  label: open ? 'Owned' : 'One time',
                ),
              ],
              primary: UWhitePillButton(
                key: const ValueKey('ultra-word-buy'),
                label: open ? 'Open' : 'Buy now',
                onTap: mainTap,
              ),
              secondary: UDarkPillButton(
                key: const ValueKey('ultra-word-addcart'),
                label: open ? 'See all' : (inCart ? 'In Cart' : 'Add to Cart'),
                onTap: open
                    ? () => Navigator.of(context).maybePop()
                    : inCart
                    ? () => _push(context, const CartPage())
                    : onAddToCart,
              ),
            ),
          ),
          info: [
            const SizedBox(height: 8),
            if (about.trim().isNotEmpty)
              _InfoCard(title: 'About', body: about.trim()),
            for (final h in highlights)
              if (h.trim().isNotEmpty) _InfoCard(title: kind, body: h.trim()),
          ],
        );
      },
    );
  }
}
