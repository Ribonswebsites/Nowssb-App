import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../data/word_posters.dart';
import 'liquid_glass_store_word_box.dart'
    show kStoreBoxBackgrounds, kStoreBoxStoreImage;

/// Stable colour-mood index (0..11) for [word], so a word always shows the
/// same atmospheric Store photograph everywhere.
int storeMoodIndexFor(String word) {
  var h = 7;
  for (final c in word.trim().toLowerCase().codeUnits) {
    h = (h * 31 + c) & 0x7fffffff;
  }
  return h % kStoreBoxBackgrounds.length;
}

/// A word's picture in the Store word-card style (Ribon, Dec 25): the word's
/// own full-bleed atmospheric blurred photograph with the fanned mini-cards
/// (mood photo, the real NowssB Store image, second mood) rising out of a
/// frosted liquid-glass pocket. Replaces the old black stacked-letter poster.
class WordPosterArt extends StatelessWidget {
  const WordPosterArt({
    super.key,
    required this.word,
    this.transparentBackground = false,
  });

  final String word;

  /// Kept for callers; the Store artwork is always drawn full-bleed.
  final bool transparentBackground;

  @override
  Widget build(BuildContext context) {
    return StoreWordCardArt(word: word);
  }
}

/// Atmospheric Store word-card artwork thumbnail for [word].
class StoreWordCardArt extends StatelessWidget {
  const StoreWordCardArt({super.key, required this.word, this.moodIndex});

  final String word;
  final int? moodIndex;

  @override
  Widget build(BuildContext context) {
    final i = moodIndex ?? storeMoodIndexFor(word);
    final bg = kStoreBoxBackgrounds[i % kStoreBoxBackgrounds.length];
    final accent =
        kStoreBoxBackgrounds[(i + 5) % kStoreBoxBackgrounds.length];
    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth.isFinite ? c.maxWidth : 78.0;
        final h = c.maxHeight.isFinite ? c.maxHeight : 78.0;
        final s = w < h ? w : h;
        return ClipRect(
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                bg,
                fit: BoxFit.cover,
                filterQuality: FilterQuality.medium,
                errorBuilder: (_, __, ___) =>
                    const ColoredBox(color: Color(0xFF1A1F2B)),
              ),
              BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 3, sigmaY: 3),
                child: const SizedBox.expand(),
              ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x1A060A12), Color(0x00060A12), Color(0x4D05080F)],
                    stops: [0, 0.45, 1],
                  ),
                ),
              ),
              // Fanned mini-cards peeking out of the frosted pocket.
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: h * 0.62,
                child: _FannedPocket(
                  left: bg,
                  right: accent,
                  width: w,
                  height: h * 0.62,
                  unit: s,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _FannedPocket extends StatelessWidget {
  const _FannedPocket({
    required this.left,
    required this.right,
    required this.width,
    required this.height,
    required this.unit,
  });

  final String left;
  final String right;
  final double width;
  final double height;
  final double unit;

  Widget _card(String asset, double w, double h, double angle, {BoxFit fit = BoxFit.cover}) {
    return Transform.rotate(
      angle: angle,
      alignment: Alignment.bottomCenter,
      child: Container(
        width: w,
        height: h,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(unit * 0.07),
          border: Border.all(color: const Color(0x99FFFFFF), width: 0.8),
          boxShadow: const [
            BoxShadow(color: Color(0x40000000), blurRadius: 4, offset: Offset(0, 1)),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(unit * 0.06),
          child: Image.asset(
            asset,
            fit: fit,
            filterQuality: FilterQuality.medium,
            errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFF22283A)),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cardW = width * 0.30;
    final cardH = height * 0.78;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: width * 0.13,
          bottom: height * 0.18,
          child: _card(left, cardW, cardH, -0.22),
        ),
        Positioned(
          right: width * 0.13,
          bottom: height * 0.18,
          child: _card(right, cardW, cardH, 0.22),
        ),
        Positioned(
          left: (width - cardW * 1.05) / 2,
          bottom: height * 0.26,
          child: _card(kStoreBoxStoreImage, cardW * 1.05, cardH * 1.02, 0),
        ),
        // Frosted liquid-glass pocket across the bottom.
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: height * 0.52,
          child: ClipPath(
            clipper: _PocketClipper(),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.white.withValues(alpha: 0.34),
                      Colors.white.withValues(alpha: 0.14),
                    ],
                  ),
                  border: const Border(
                    top: BorderSide(color: Color(0xB3FFFFFF), width: 0.8),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Pocket with a small raised tab at the top-left, like the Store folder.
class _PocketClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final tab = size.height * 0.22;
    return Path()
      ..moveTo(0, tab)
      ..lineTo(size.width * 0.30, tab)
      ..quadraticBezierTo(size.width * 0.38, tab, size.width * 0.44, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

/// A word cover from [src]: Store word-card artwork for `word-poster:` paths,
/// otherwise the asset or http picture. Drop-in for Image.asset on covers.
class WordCoverImage extends StatelessWidget {
  const WordCoverImage(
    this.src, {
    super.key,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.errorBuilder,
  });

  final String src;
  final BoxFit fit;
  final AlignmentGeometry alignment;
  final ImageErrorWidgetBuilder? errorBuilder;

  @override
  Widget build(BuildContext context) {
    if (isLivePoster(src)) return WordPosterArt(word: livePosterWord(src));
    if (src.startsWith('http')) {
      return Image.network(src, fit: fit, alignment: alignment, errorBuilder: errorBuilder);
    }
    return Image.asset(src, fit: fit, alignment: alignment, errorBuilder: errorBuilder);
  }
}
