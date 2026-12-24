/// Three-image liquid glass word box for the NowssB Word Store, matched to
/// Ribon's Instagram reference Df2T4HzjGWS (rondesignlabs, Plaud folder cards).
///
/// Ribon (Dec 24): "each one have the background image so if the liquid glass
/// go Above it it will create that liquid glass exactly and make Them a Box as
/// they where not this oval ... and remove the Blue black background".
///
/// So every word is a clean rounded rectangular box (radius 24) that carries
/// its OWN full-bleed moody atmospheric photograph. The translucent liquid
/// glass (real BackdropFilter blur, soft glass tint, crisp specular rim) sits
/// above that photograph, so the photo's light and dark areas refract through
/// the glass exactly like the reference. The box sits straight on the Store's
/// own page background — there is no extra stage behind the grid.
///
/// Inside: white word title + muted one-line subtitle at the top, and in the
/// lower half three fanned photographic mini-cards peeking out above and
/// behind a frosted liquid-glass folder pocket with a raised top-left tab and
/// a white circular north-east arrow button.
library;

import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../data/app_haptics.dart';
import '../data/cart_bag.dart';
import '../data/entitlements.dart';
import '../data/store_prices.dart';
import '../screens/store/cart_pages.dart';
import '../screens/store/store_actions.dart';
import 'nowssb_icon.dart';

/// Twelve text-free atmospheric photographs, each in its own colour mood:
/// golden amber, emerald mist, rose twilight, ocean teal, burnt copper,
/// lavender dusk, ivory sand, cobalt midnight, sage botanical, plum magenta,
/// crimson wine and silver moonlight.
const kStoreBoxBackgrounds = <String>[
  'assets/store_bg/store-mood-01.jpg',
  'assets/store_bg/store-mood-02.jpg',
  'assets/store_bg/store-mood-03.jpg',
  'assets/store_bg/store-mood-04.jpg',
  'assets/store_bg/store-mood-05.jpg',
  'assets/store_bg/store-mood-06.jpg',
  'assets/store_bg/store-mood-07.jpg',
  'assets/store_bg/store-mood-08.jpg',
  'assets/store_bg/store-mood-09.jpg',
  'assets/store_bg/store-mood-10.jpg',
  'assets/store_bg/store-mood-11.jpg',
  'assets/store_bg/store-mood-12.jpg',
];

/// The real NowssB Store image (white bag with headphones), shown as the
/// centre card inside every word's frosted folder.
const kStoreBoxStoreImage = 'assets/store/nowssb-store-mark.png';

/// Background photo index for the box at grid position [index]. The position
/// alone picks the mood, stepping through all twelve, so side-by-side and
/// stacked neighbours (2, 3 or 4 columns) never share a picture or colour.
int storeBoxBackgroundIndex(String word, int index) =>
    index % kStoreBoxBackgrounds.length;

/// Second mood shown on the right fanned card: five steps on, a different
/// colour from this box and from its neighbours.
int storeBoxAccentIndex(int index) =>
    (index + 5) % kStoreBoxBackgrounds.length;

/// Clean rounded rectangular three-image liquid glass Word Store box.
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
    this.radius = 24,
    this.showActions = true,
  });

  final String word;
  final String subtitle;
  final VoidCallback onTap;
  final String root;

  /// Kept for callers; the Devanagari spelling is shown unchanged elsewhere.
  final String? deva;
  final int? stageCount;

  /// Grid position, used to vary the background photograph.
  final int variantIndex;
  final bool owned;
  final bool inCart;
  final VoidCallback? onActionTap;
  final double radius;

  /// Shows the top-right wishlist heart and the folder's Store + action pill.
  final bool showActions;

  @override
  Widget build(BuildContext context) {

    if (!showActions) return buildBox(context, null);
    return ListenableBuilder(
      listenable: Listenable.merge(
          [CartBag.instance, Entitlements.instance, StorePrices.instance]),
      builder: (context, _) => buildBox(context, _BoxActions.of(word, root)),
    );
  }

  // ignore: library_private_types_in_public_api
  Widget buildBox(BuildContext context, _BoxActions? actions) {
    final bgIndex = storeBoxBackgroundIndex(word, variantIndex);
    final bg = kStoreBoxBackgrounds[bgIndex];
    // Left card: this box's own colour mood. Centre: the real Store image.
    // Right card: a second, different colour mood.
    final left = bg;
    const center = kStoreBoxStoreImage;
    final right = kStoreBoxBackgrounds[storeBoxAccentIndex(variantIndex)];
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth.isFinite ? constraints.maxWidth : 168.0;
        final h = constraints.maxHeight.isFinite ? constraints.maxHeight : 210.0;
        final sidePad = (w * 0.085).clamp(10.0, 20.0);
        final topPad = (h * 0.085).clamp(12.0, 22.0);
        final titleSize = (w * 0.108).clamp(14.5, 21.0);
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
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(radius),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.14),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(radius),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // 1. The box's own full-bleed atmospheric photograph.
                    Image.asset(
                      bg,
                      fit: BoxFit.cover,
                      filterQuality: FilterQuality.medium,
                      errorBuilder: (_, __, ___) =>
                          const ColoredBox(color: Color(0xFF121826)),
                    ),

                    // 2. Liquid glass above the photograph: real blur + tint.
                    BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                      child: const SizedBox.expand(),
                    ),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color(0x24FFFFFF),
                            Color(0x0D101824),
                            Color(0x2E05080F),
                          ],
                          stops: [0.0, 0.5, 1.0],
                        ),
                      ),
                    ),
                    // Soft top sheen so the title stays crisp.
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.center,
                          colors: [Color(0x40060A12), Color(0x00060A12)],
                        ),
                      ),
                    ),

                    // 3. Content.
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        sidePad,
                        topPad,
                        sidePad,
                        (h * 0.06).clamp(8.0, 16.0),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: EdgeInsets.only(
                              left: sidePad * 0.35,
                              right: actions == null
                                  ? 0
                                  : (w * 0.19).clamp(28.0, 36.0) + 4,
                            ),
                            child: Text(
                              word,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.dmSans(
                                color: Colors.white,
                                fontSize: titleSize,
                                fontWeight: FontWeight.w500,
                                letterSpacing: -0.3,
                                height: 1.15,
                                shadows: const [
                                  Shadow(color: Color(0x66000000), blurRadius: 8),
                                ],
                              ),
                            ),
                          ),
                          SizedBox(height: (h * 0.012).clamp(2.0, 5.0)),
                          Padding(
                            padding: EdgeInsets.only(left: sidePad * 0.35),
                            child: Text(
                              subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.dmSans(
                                color: Colors.white.withValues(alpha: 0.72),
                                fontSize: subSize,
                                fontWeight: FontWeight.w400,
                                letterSpacing: -0.1,
                                height: 1.2,
                                shadows: const [
                                  Shadow(color: Color(0x66000000), blurRadius: 6),
                                ],
                              ),
                            ),
                          ),
                          SizedBox(height: (h * 0.03).clamp(4.0, 10.0)),
                          Expanded(
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: _ThreePhotoLiquidFolder(
                                left: left,
                                center: center,
                                right: right,
                                onArrowTap: onActionTap ?? onTap,
                                actions: actions,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // 3b. Top-right frosted wishlist heart (ui_svgs heart).
                    if (actions != null)
                      Positioned(
                        top: (h * 0.055).clamp(8.0, 14.0),
                        right: (w * 0.07).clamp(8.0, 14.0),
                        child: _WishHeartButton(
                          word: word,
                          wished: actions.wished,
                          size: (w * 0.19).clamp(28.0, 36.0),
                          onTap: () => actions.toggleWish(),
                        ),
                      ),

                    // 4. Crisp specular liquid-glass rim.
                    IgnorePointer(
                      child: CustomPaint(
                        painter: _GlassRimPainter(radius: radius),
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

class _GlassRimPainter extends CustomPainter {
  const _GlassRimPainter({required this.radius});
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.deflate(0.6), Radius.circular(radius)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.62),
            Colors.white.withValues(alpha: 0.16),
            Colors.white.withValues(alpha: 0.10),
            Colors.white.withValues(alpha: 0.46),
          ],
          stops: const [0.0, 0.35, 0.7, 1.0],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _GlassRimPainter oldDelegate) =>
      oldDelegate.radius != radius;
}

/// Three fanned photographic mini-cards behind a frosted liquid-glass folder.
class _ThreePhotoLiquidFolder extends StatelessWidget {
  const _ThreePhotoLiquidFolder({
    required this.left,
    required this.center,
    required this.right,
    required this.onArrowTap,
    this.actions,
  });

  final String left;
  final String center;
  final String right;
  final VoidCallback onArrowTap;
  final _BoxActions? actions;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final maxW = c.maxWidth.isFinite ? c.maxWidth : 140.0;
        final maxH = c.maxHeight.isFinite ? c.maxHeight : 110.0;
        var folderW = (maxW * 0.80).clamp(70.0, 190.0);
        var totalH = folderW * 0.86;
        if (totalH > maxH) {
          totalH = maxH;
          folderW = (totalH / 0.86).clamp(60.0, 190.0);
        }
        final pocketH = totalH * 0.56;
        final sideW = folderW * 0.40;
        final sideH = totalH * 0.66;
        final centerW = folderW * 0.44;
        final centerH = totalH * 0.76;
        final cardR = (folderW * 0.09).clamp(7.0, 12.0);
        final arrow = (folderW * 0.19).clamp(18.0, 26.0);

        return SizedBox(
          width: folderW,
          height: totalH,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.bottomCenter,
            children: [
              Positioned(
                left: folderW * 0.04,
                top: totalH * 0.12,
                child: Transform.rotate(
                  angle: -0.21,
                  child: _PhotoTile(
                    asset: left,
                    width: sideW,
                    height: sideH,
                    radius: cardR,
                    alignment: Alignment.topLeft,
                  ),
                ),
              ),
              Positioned(
                right: folderW * 0.04,
                top: totalH * 0.12,
                child: Transform.rotate(
                  angle: 0.21,
                  child: _PhotoTile(
                    asset: right,
                    width: sideW,
                    height: sideH,
                    radius: cardR,
                    alignment: Alignment.bottomRight,
                  ),
                ),
              ),
              Positioned(
                top: 0,
                child: _PhotoTile(
                  key: const ValueKey('store-box-store-image'),
                  asset: center,
                  width: centerW,
                  height: centerH,
                  radius: cardR,
                  elevated: true,
                  fit: BoxFit.contain,
                  background: Colors.black,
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
                        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                        child: const SizedBox.expand(),
                      ),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Colors.white.withValues(alpha: 0.24),
                              Colors.white.withValues(alpha: 0.10),
                              const Color(0x1A0A0E18),
                            ],
                            stops: const [0.0, 0.55, 1.0],
                          ),
                        ),
                      ),
                      IgnorePointer(
                        child:
                            CustomPaint(painter: _FolderPocketBorderPainter()),
                      ),
                      if (actions == null)
                        Positioned(
                          right: (folderW * 0.07).clamp(6.0, 12.0),
                          bottom: (pocketH * 0.13).clamp(6.0, 11.0),
                          child: GestureDetector(
                            onTap: () {
                              AppHaptics.selection();
                              onArrowTap();
                            },
                            child: Container(
                              width: arrow,
                              height: arrow,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.26),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Icon(
                                Icons.north_east_rounded,
                                size: arrow * 0.58,
                                color: const Color(0xFF10131A),
                              ),
                            ),
                          ),
                        ),
                      if (actions != null)
                        Positioned(
                          left: (folderW * 0.07).clamp(6.0, 11.0),
                          right: (folderW * 0.06).clamp(5.0, 10.0),
                          bottom: (pocketH * 0.12).clamp(6.0, 10.0),
                          child: _FolderActionRow(
                            actions: actions!,
                            arrowSize: arrow,
                            onOpen: onArrowTap,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _PhotoTile extends StatelessWidget {
  const _PhotoTile({
    super.key,
    required this.asset,
    required this.width,
    required this.height,
    required this.radius,
    this.elevated = false,
    this.alignment = Alignment.center,
    this.fit = BoxFit.cover,
    this.background,
  });

  final String asset;
  final double width;
  final double height;
  final double radius;
  final bool elevated;
  final Alignment alignment;
  final BoxFit fit;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: ValueKey('store-box-photo-$asset${elevated ? '-front' : ''}'),
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: elevated ? 0.42 : 0.26),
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
            if (background != null) ColoredBox(color: background!),
            Image.asset(
              asset,
              fit: fit,
              alignment: alignment,
              filterQuality: FilterQuality.medium,
              errorBuilder: (_, __, ___) =>
                  const ColoredBox(color: Color(0xFF1A2233)),
            ),
            IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(radius),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: elevated ? 0.30 : 0.18),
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

/// Smooth rounded folder silhouette with a raised top-left shoulder tab.
Path _buildFolderPocketPath(Size size) {
  final w = size.width;
  final h = size.height;
  final r = (h * 0.22).clamp(9.0, 15.0);
  final tabH = h * 0.17;
  final tabEndX = w * 0.36;
  final slopeEndX = w * 0.50;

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
        ..strokeWidth = 1.0
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.55),
            Colors.white.withValues(alpha: 0.22),
            Colors.white.withValues(alpha: 0.36),
          ],
          stops: const [0.0, 0.5, 1.0],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _FolderPocketBorderPainter oldDelegate) => false;
}

/// Real Store state for one word box: wishlist, cart, owned, and the actions.
class _BoxActions {
  const _BoxActions({
    required this.item,
    required this.wished,
    required this.inCart,
    required this.owned,
  });

  factory _BoxActions.of(String word, String root) {
    final id = 'word:${word.trim().toLowerCase()}';
    final price = StorePrices.instance.priceFor(id);
    return _BoxActions(
      item: wordBagItem(
        name: word,
        root: root,
        img: kStoreBoxStoreImage,
        price: price,
      ),
      wished: CartBag.instance.inWish(id),
      inCart: CartBag.instance.inCart(id),
      owned: Entitlements.instance.ownsOrIncluded(id, price: price),
    );
  }

  final BagItem item;
  final bool wished;
  final bool inCart;
  final bool owned;

  String get id => item.id;

  void toggleWish() {
    AppHaptics.selection();
    if (CartBag.instance.inWish(id)) {
      CartBag.instance.removeWishlist(id);
    } else {
      CartBag.instance.addWishlist(item);
    }
  }
}

/// Frosted circular wishlist heart at the top-right of a word box.
class _WishHeartButton extends StatelessWidget {
  const _WishHeartButton({
    required this.word,
    required this.wished,
    required this.size,
    required this.onTap,
  });

  final String word;
  final bool wished;
  final double size;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: wished ? 'Remove $word from wishlist' : 'Add $word to wishlist',
      child: GestureDetector(
        key: ValueKey('store-box-wish-${word.toLowerCase()}'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ClipOval(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: wished
                    ? Colors.white.withValues(alpha: 0.94)
                    : Colors.white.withValues(alpha: 0.18),
                border: Border.all(
                  color: Colors.white.withValues(alpha: wished ? 0.95 : 0.55),
                  width: 1,
                ),
              ),
              child: Center(
                child: NowssbIcon(
                  wished ? 'heart_bold' : 'heart',
                  size: size * 0.52,
                  color: wished ? const Color(0xFFE8336D) : Colors.white,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Front of the frosted folder: Store SVG + Buy now / In cart / Play pill,
/// with the white round arrow kept at the right.
class _FolderActionRow extends StatelessWidget {
  const _FolderActionRow({
    required this.actions,
    required this.arrowSize,
    required this.onOpen,
  });

  final _BoxActions actions;
  final double arrowSize;
  final VoidCallback onOpen;

  void _openCart(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const CartPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final String label;
    final String icon;
    final VoidCallback onTap;
    if (actions.owned) {
      label = 'Play';
      icon = 'play_bold';
      onTap = onOpen;
    } else if (actions.inCart) {
      label = 'In cart';
      icon = 'check';
      onTap = () => _openCart(context);
    } else {
      label = 'Buy now';
      icon = 'bag';
      onTap = () => storeBuyNow(context, actions.item);
    }
    final h = arrowSize.clamp(18.0, 26.0);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        NowssbIcon('store', size: h * 0.72, color: Colors.white),
        SizedBox(width: h * 0.18),
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: Semantics(
              button: true,
              label: label,
              child: GestureDetector(
                key: ValueKey('store-box-action-${actions.item.title.toLowerCase()}'),
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  AppHaptics.selection();
                  onTap();
                },
                child: Container(
                  height: h,
                  padding: EdgeInsets.symmetric(horizontal: h * 0.34),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.22),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      NowssbIcon(icon, size: h * 0.5, color: const Color(0xFF10131A)),
                      SizedBox(width: h * 0.16),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            label,
                            maxLines: 1,
                            style: GoogleFonts.dmSans(
                              color: const Color(0xFF10131A),
                              fontSize: h * 0.46,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -0.1,
                              height: 1,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        SizedBox(width: h * 0.18),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            AppHaptics.selection();
            onOpen();
          },
          child: Container(
            width: arrowSize,
            height: arrowSize,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.26),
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
      ],
    );
  }
}
