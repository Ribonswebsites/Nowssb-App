/// Liquid glass 3-image folder card for every NowssB Word Store item.
///
/// Modeled dot-for-dot on Ribon's Instagram reference (Df2T4HzjGWS):
///   - Tall super-rounded liquid glass capsule (stadium arches top & bottom)
///     with real BackdropFilter blur, luminous cool-blue/silver edge refraction,
///     and a crisp specular hairline glass border.
///   - Clean top-left title (Word name) and muted subtitle (stage count + price
///     or Owned / Included / In Cart status).
///   - Lower-half 3-image fanned collage peeking out from behind a translucent
///     frosted liquid-glass folder pocket with a raised top-left folder tab and
///     a circular white north-east arrow button in the bottom-right corner:
///       * Left tilted card  (-12.5 deg): Word's exact Devanagari / Stage 1 card.
///       * Center upright card (0 deg):   Ribon's black-background huge bold
///                                        white stacked-letter WordPosterArt.
///       * Right tilted card (+12.5 deg): Stage 3 soundwave resonance card.
library;

import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../data/app_haptics.dart';
import '../data/content.dart';
import '../data/models.dart';
import '../data/word_origin.dart';
import 'word_poster_art.dart';

/// Atmospheric dark blue-silver backdrop stage behind a grid or row of
/// [LiquidGlassStoreWordBox] capsules so their real [BackdropFilter] blur
/// refracts soft luminous light pools, matching Df2T4HzjGWS.
class LiquidGlassStoreStage extends StatelessWidget {
  const LiquidGlassStoreStage({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(14, 18, 14, 20),
    this.borderRadius = 30,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(painter: _AtmosphericStagePainter()),
          ),
          Padding(padding: padding, child: child),
        ],
      ),
    );
  }
}

class _AtmosphericStagePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF0B101D),
            Color(0xFF121A2C),
            Color(0xFF090D16),
          ],
          stops: [0.0, 0.52, 1.0],
        ).createShader(rect),
    );

    void glow(Offset center, double radius, Color color) {
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [color, color.withValues(alpha: 0)],
          ).createShader(Rect.fromCircle(center: center, radius: radius)),
      );
    }

    final w = size.width;
    final h = size.height;
    glow(Offset(w * 0.14, h * 0.08), w * 0.52, const Color(0x5288A4C8));
    glow(Offset(w * 0.86, h * 0.22), w * 0.55, const Color(0x4D5B8CE8));
    glow(Offset(w * 0.22, h * 0.52), w * 0.48, const Color(0x3D9CB4D4));
    glow(Offset(w * 0.82, h * 0.72), w * 0.52, const Color(0x444D7AE0));
    glow(Offset(w * 0.48, h * 0.94), w * 0.55, const Color(0x3885A2CC));
  }

  @override
  bool shouldRepaint(covariant _AtmosphericStagePainter oldDelegate) => false;
}

/// Exact three-image liquid glass Word Store box for one NowssB word.
class LiquidGlassStoreWordBox extends StatelessWidget {
  const LiquidGlassStoreWordBox({
    super.key,
    required this.word,
    required this.subtitle,
    required this.onTap,
    this.root = '',
    this.deva,
    this.stageCount,
    this.variantIndex = 0,
    this.owned = false,
    this.inCart = false,
    this.onActionTap,
  });

  final String word;
  final String subtitle;
  final VoidCallback onTap;
  final String root;

  /// Optional explicit Devanagari spelling (preserved verbatim — never altered).
  final String? deva;

  /// Optional explicit stage count; defaults to library word stages or 3.
  final int? stageCount;

  /// Alternates subtle left/right rim lighting tones like the two reference cards.
  final int variantIndex;

  final bool owned;
  final bool inCart;

  /// Optional separate tap handler for the bottom-right circular arrow button.
  final VoidCallback? onActionTap;

  Word? _resolveLibraryWord() {
    final target = word.trim().toLowerCase();
    for (final w in ContentStore.instance.library) {
      if (w.word.trim().toLowerCase() == target) return w;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final libWord = _resolveLibraryWord();
    final exactDeva = (deva != null && deva!.trim().isNotEmpty)
        ? deva!.trim()
        : (libWord != null && libWord.deva.trim().isNotEmpty)
            ? libWord.deva.trim()
            : '';
    final stages = stageCount ??
        (libWord != null && libWord.stages.isNotEmpty
            ? libWord.stages.length
            : 3);
    final origin = wordOriginFor(word, root);
    final isCoolRight = variantIndex.isOdd;

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth.isFinite ? constraints.maxWidth : 168.0;
        final h = constraints.maxHeight.isFinite ? constraints.maxHeight : 258.0;
        final outerRadius = (w * 0.44).clamp(42.0, 82.0);
        final topPad = (h * 0.125).clamp(18.0, 34.0);
        final sidePad = (w * 0.13).clamp(14.0, 26.0);
        final titleSize = (w * 0.102).clamp(13.5, 19.0);
        final subSize = (w * 0.072).clamp(10.5, 13.5);

        return Semantics(
          button: true,
          label: '$word, $subtitle',
          child: GestureDetector(
            key: ValueKey('liquid-store-word-box-${word.toLowerCase()}'),
            onTap: () {
              AppHaptics.selection();
              onTap();
            },
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(outerRadius),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF040712).withValues(alpha: 0.48),
                    blurRadius: 24,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(outerRadius),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                      child: const SizedBox.expand(),
                    ),
                    CustomPaint(
                      painter: _LiquidGlassCapsulePainter(
                        radius: outerRadius,
                        isCoolRight: isCoolRight,
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        sidePad,
                        topPad,
                        sidePad,
                        (h * 0.125).clamp(16.0, 30.0),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            word,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.dmSans(
                              color: Colors.white,
                              fontSize: titleSize,
                              fontWeight: FontWeight.w500,
                              letterSpacing: -0.35,
                              height: 1.15,
                            ),
                          ),
                          SizedBox(height: (h * 0.018).clamp(2.5, 6.0)),
                          Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.dmSans(
                              color: Colors.white.withValues(alpha: 0.62),
                              fontSize: subSize,
                              fontWeight: FontWeight.w400,
                              letterSpacing: -0.1,
                              height: 1.2,
                            ),
                          ),
                          const Spacer(),
                          Center(
                            child: _ThreeImageLiquidFolder(
                              word: word,
                              deva: exactDeva,
                              language: origin.language,
                              stages: stages,
                              isCoolRight: isCoolRight,
                              availableWidth: (w - sidePad * 2).clamp(80.0, 260.0),
                              availableHeight: (h * 0.50).clamp(82.0, 190.0),
                              onArrowTap: onActionTap ?? onTap,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IgnorePointer(
                      child: CustomPaint(
                        painter: _LiquidGlassRimBorderPainter(
                          radius: outerRadius,
                          isCoolRight: isCoolRight,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _LiquidGlassCapsulePainter extends CustomPainter {
  const _LiquidGlassCapsulePainter({
    required this.radius,
    required this.isCoolRight,
  });

  final double radius;
  final bool isCoolRight;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isCoolRight
              ? const [
                  Color(0x9E121622),
                  Color(0xBD0D1018),
                  Color(0xD407090E),
                ]
              : const [
                  Color(0x8A1E242F),
                  Color(0xA8161B24),
                  Color(0x991E2634),
                ],
          stops: const [0.0, 0.52, 1.0],
        ).createShader(rect),
    );

    void bloom(Offset center, double r, Color color) {
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [color, color.withValues(alpha: 0)],
          ).createShader(Rect.fromCircle(center: center, radius: r)),
      );
    }

    final w = size.width;
    final h = size.height;
    if (!isCoolRight) {
      bloom(Offset(w * 0.66, h * 0.16), w * 0.70, const Color(0x54B9C8DC));
      bloom(Offset(w * 0.52, h * 0.96), w * 0.76, const Color(0x949CB8DC));
      bloom(Offset(w * 0.50, h * 1.00), w * 0.52, const Color(0x855E93EE));
      bloom(Offset(w * 0.14, h * 0.82), w * 0.52, const Color(0x52829CC4));
      bloom(Offset(w * 0.88, h * 0.78), w * 0.48, const Color(0x5A6B9BF0));
    } else {
      bloom(Offset(w * 0.94, h * 0.22), w * 0.70, const Color(0xA685B6FF));
      bloom(Offset(w * 0.98, h * 0.36), w * 0.52, const Color(0x94E4F0FF));
      bloom(Offset(w * 0.90, h * 0.80), w * 0.54, const Color(0x685284E8));
      bloom(Offset(w * 0.18, h * 0.14), w * 0.48, const Color(0x3098ACC8));
    }

    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.11),
            Colors.white.withValues(alpha: 0.02),
            Colors.transparent,
            Colors.white.withValues(alpha: 0.06),
          ],
          stops: const [0.0, 0.24, 0.68, 1.0],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _LiquidGlassCapsulePainter oldDelegate) =>
      oldDelegate.radius != radius || oldDelegate.isCoolRight != isCoolRight;
}

class _LiquidGlassRimBorderPainter extends CustomPainter {
  const _LiquidGlassRimBorderPainter({
    required this.radius,
    required this.isCoolRight,
  });

  final double radius;
  final bool isCoolRight;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(0.6),
      Radius.circular(radius),
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.deflate(1.8), Radius.circular(radius - 1)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..shader = SweepGradient(
          colors: isCoolRight
              ? const [
                  Color(0x5582B4FF),
                  Color(0x33D4E6FF),
                  Color(0x18FFFFFF),
                  Color(0x266292E8),
                  Color(0x5582B4FF),
                ]
              : const [
                  Color(0x38C6D6EA),
                  Color(0x457CA8F0),
                  Color(0x22FFFFFF),
                  Color(0x38B4C6DF),
                  Color(0x38C6D6EA),
                ],
        ).createShader(rect),
    );

    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.48),
            Colors.white.withValues(alpha: 0.14),
            Colors.white.withValues(alpha: 0.10),
            Colors.white.withValues(alpha: 0.42),
          ],
          stops: const [0.0, 0.34, 0.68, 1.0],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _LiquidGlassRimBorderPainter oldDelegate) =>
      oldDelegate.radius != radius || oldDelegate.isCoolRight != isCoolRight;
}

class _ThreeImageLiquidFolder extends StatelessWidget {
  const _ThreeImageLiquidFolder({
    required this.word,
    required this.deva,
    required this.language,
    required this.stages,
    required this.isCoolRight,
    required this.availableWidth,
    required this.availableHeight,
    required this.onArrowTap,
  });

  final String word;
  final String deva;
  final String language;
  final int stages;
  final bool isCoolRight;
  final double availableWidth;
  final double availableHeight;
  final VoidCallback onArrowTap;

  @override
  Widget build(BuildContext context) {
    final folderW = (availableWidth * 0.90).clamp(76.0, 198.0);
    final totalH = math.min(availableHeight, folderW * 0.90).clamp(76.0, 175.0);
    final pocketH = totalH * 0.60;
    final sideCardW = folderW * 0.42;
    final sideCardH = totalH * 0.62;
    final centerCardW = folderW * 0.49;
    final centerCardH = totalH * 0.72;
    final cardRadius = (folderW * 0.085).clamp(8.0, 13.0);
    final arrowSize = (folderW * 0.175).clamp(18.0, 27.0);

    return SizedBox(
      width: folderW,
      height: totalH,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: [
          Positioned(
            left: folderW * 0.03,
            top: totalH * 0.11,
            child: Transform.rotate(
              angle: -0.22,
              child: _FannedTileFrame(
                width: sideCardW,
                height: sideCardH,
                radius: cardRadius,
                child: _DevanagariStageTile(
                  word: word,
                  deva: deva,
                  isCoolRight: isCoolRight,
                ),
              ),
            ),
          ),
          Positioned(
            right: folderW * 0.03,
            top: totalH * 0.11,
            child: Transform.rotate(
              angle: 0.22,
              child: _FannedTileFrame(
                width: sideCardW,
                height: sideCardH,
                radius: cardRadius,
                child: _ResonanceStageTile(
                  word: word,
                  language: language,
                  stages: stages,
                  isCoolRight: isCoolRight,
                ),
              ),
            ),
          ),
          Positioned(
            top: 0,
            child: _FannedTileFrame(
              width: centerCardW,
              height: centerCardH,
              radius: cardRadius,
              elevated: true,
              child: ColoredBox(
                color: Colors.black,
                child: WordPosterArt(word: word),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: pocketH,
            child: ClipPath(
              clipper: _FolderPocketClipper(),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                    child: const SizedBox.expand(),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Colors.white.withValues(alpha: 0.19),
                          Colors.white.withValues(alpha: 0.09),
                          const Color(0x140A0E18),
                        ],
                        stops: const [0.0, 0.55, 1.0],
                      ),
                    ),
                  ),
                  IgnorePointer(
                    child: CustomPaint(painter: _FolderPocketBorderPainter()),
                  ),
                  Positioned(
                    right: (folderW * 0.075).clamp(7.0, 13.0),
                    bottom: (pocketH * 0.12).clamp(7.0, 12.0),
                    child: GestureDetector(
                      onTap: () {
                        AppHaptics.selection();
                        onArrowTap();
                      },
                      child: Container(
                        width: arrowSize,
                        height: arrowSize,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.28),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Icon(
                          Icons.north_east_rounded,
                          size: arrowSize * 0.58,
                          color: const Color(0xFF10131A),
                        ),
                      ),
                    ),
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

class _FannedTileFrame extends StatelessWidget {
  const _FannedTileFrame({
    required this.width,
    required this.height,
    required this.radius,
    required this.child,
    this.elevated = false,
  });

  final double width;
  final double height;
  final double radius;
  final Widget child;
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: elevated ? 0.45 : 0.28),
            blurRadius: elevated ? 12 : 7,
            offset: Offset(0, elevated ? 5 : 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Stack(
          fit: StackFit.expand,
          children: [
            child,
            IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(radius),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: elevated ? 0.28 : 0.16),
                    width: 0.75,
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

class _DevanagariStageTile extends StatelessWidget {
  const _DevanagariStageTile({
    required this.word,
    required this.deva,
    required this.isCoolRight,
  });

  final String word;
  final String deva;
  final bool isCoolRight;

  @override
  Widget build(BuildContext context) {
    final trimmed = word.trim();
    final fallback = trimmed.isEmpty
        ? '01'
        : trimmed.toUpperCase().substring(0, math.min(3, trimmed.length));
    final displayText = deva.isNotEmpty ? deva : fallback;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isCoolRight
              ? const [Color(0xFF171C28), Color(0xFF0A0D14)]
              : const [Color(0xFF42545A), Color(0xFF1B272E), Color(0xFF0E141B)],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: -10,
            left: -6,
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    (isCoolRight
                            ? const Color(0xFF8AA8D8)
                            : const Color(0xFFDCE6C8))
                        .withValues(alpha: 0.45),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 7, 6, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '01',
                  style: GoogleFonts.dmSans(
                    color: Colors.white.withValues(alpha: 0.55),
                    fontSize: 7.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 2),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      displayText,
                      maxLines: 1,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        height: 1.1,
                      ),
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

class _ResonanceStageTile extends StatelessWidget {
  const _ResonanceStageTile({
    required this.word,
    required this.language,
    required this.stages,
    required this.isCoolRight,
  });

  final String word;
  final String language;
  final int stages;
  final bool isCoolRight;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: isCoolRight
              ? const [
                  Color(0xFFE86EA8),
                  Color(0xFF742A5E),
                  Color(0xFF140D1B),
                ]
              : const [
                  Color(0xFFEAF0F8),
                  Color(0xFF6B7B94),
                  Color(0xFF111620),
                ],
          stops: const [0.0, 0.45, 1.0],
        ),
      ),
      child: CustomPaint(
        painter: _MiniSoundwavePainter(seed: word.hashCode),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 7, 6, 18),
          child: Align(
            alignment: Alignment.topRight,
            child: Text(
              '0$stages',
              style: GoogleFonts.dmSans(
                color: isCoolRight
                    ? Colors.white.withValues(alpha: 0.85)
                    : const Color(0xFF101520).withValues(alpha: 0.78),
                fontSize: 7.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniSoundwavePainter extends CustomPainter {
  const _MiniSoundwavePainter({required this.seed});
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = math.Random(seed & 0x7fffffff);
    const barCount = 7;
    final spacing = size.width / (barCount + 2);
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.65)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    final cy = size.height * 0.44;
    for (var i = 0; i < barCount; i++) {
      final x = spacing * (i + 1.5);
      final h = (0.14 + rnd.nextDouble() * 0.24) * size.height;
      canvas.drawLine(Offset(x, cy - h * 0.5), Offset(x, cy + h * 0.5), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _MiniSoundwavePainter oldDelegate) =>
      oldDelegate.seed != seed;
}

Path _buildFolderPocketPath(Size size) {
  final w = size.width;
  final h = size.height;
  final r = (h * 0.21).clamp(10.0, 16.0);
  final tabH = h * 0.17;
  final tabEndX = w * 0.36;
  final slopeEndX = w * 0.49;

  return Path()
    ..moveTo(0, r)
    ..quadraticBezierTo(0, 0, r, 0)
    ..lineTo(tabEndX, 0)
    ..cubicTo(
      tabEndX + (slopeEndX - tabEndX) * 0.55,
      0,
      tabEndX + (slopeEndX - tabEndX) * 0.45,
      tabH,
      slopeEndX,
      tabH,
    )
    ..lineTo(w - r, tabH)
    ..quadraticBezierTo(w, tabH, w, tabH + r)
    ..lineTo(w, h - r)
    ..quadraticBezierTo(w, h, w - r, h)
    ..lineTo(r, h)
    ..quadraticBezierTo(0, h, 0, h - r)
    ..close();
}

class _FolderPocketClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) => _buildFolderPocketPath(size);

  @override
  bool shouldReclip(covariant _FolderPocketClipper oldClipper) => false;
}

class _FolderPocketBorderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = _buildFolderPocketPath(size);
    final rect = Offset.zero & size;
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.05
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.52),
            Colors.white.withValues(alpha: 0.22),
            Colors.white.withValues(alpha: 0.34),
          ],
          stops: const [0.0, 0.5, 1.0],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _FolderPocketBorderPainter oldDelegate) => false;
}
