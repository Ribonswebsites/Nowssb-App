/// One working horizontal card row for Store shelves.
///
/// Word and Meaning cards use a clean pure white background card with bold
/// dark word text, zero overlapping logo badges, and a clear NowssB white/black
/// Wishlist + Cart + Buy action bar.
library;

import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'hero_glass.dart';

import '../admin/template/editable.dart';
import '../data/app_haptics.dart';
import '../data/cart_bag.dart';
import '../data/entitlements.dart';
import 'nwsb_icon.dart';

const kRoutineArts = <String>[
  'assets/routine/trusting-the-breath.png',
  'assets/routine/positive-self-talk.png',
  'assets/routine/your-body-knows.png',
  'assets/routine/stillness.png',
  'assets/routine/softer-voice.png',
  'assets/routine/quiet-within.png',
];

/// Clean pure white background card displaying bold dark text of whatever word
/// it is. Always used for Word Store and Meaning Store cards, thumbnails, and
/// word detail heroes.
class StoreWordTextCard extends StatelessWidget {
  const StoreWordTextCard({
    super.key,
    required this.word,
    this.height,
    this.subtitle,
    this.radius = 18,
    this.fontSize = 36,
    this.padding = const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
  });

  final String word;
  final double? height;
  final String? subtitle;
  final double radius;
  final double fontSize;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final text = word.trim().toUpperCase();
    return Container(
      height: height,
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: const Color(0x14000000)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              text,
              maxLines: 1,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: const Color(0xFF0A0C12),
                fontSize: fontSize,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.4,
                height: 1.05,
              ),
            ),
          ),
          if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              subtitle!.trim().toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0x8A0A0C12),
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.6,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class WorkCard {
  const WorkCard({
    required this.category,
    required this.title,
    required this.meta,
    required this.action,
    required this.onTap,
    this.onBuy,
    this.onCart,
    this.onWishlist,
    this.itemId,
    this.price,
    this.wordText,
    this.wordSubtitle,
    this.image,
    this.flip,
    this.tint = const Color(0xFFE9C1A5),
  });

  final String category;
  final String title;
  final String meta;
  final String action;
  final VoidCallback onTap;
  final VoidCallback? onBuy;
  final VoidCallback? onCart;
  final VoidCallback? onWishlist;
  final String? itemId;
  final num? price;
  /// When set, renders a clean white background card with bold dark word text.
  final String? wordText;
  final String? wordSubtitle;
  final String? image;
  final String? flip;
  final Color tint;
}

/// Title, banner and one horizontal row.
class RoutineDeck extends StatefulWidget {
  const RoutineDeck({
    super.key,
    required this.title,
    required this.banner,
    required this.bannerSub,
    required this.cards,
    this.onBanner,
  });

  final String title;
  final String banner;
  final String bannerSub;
  final List<WorkCard> cards;
  final VoidCallback? onBanner;

  @override
  State<RoutineDeck> createState() => _RoutineDeckState();
}

class _RoutineDeckState extends State<RoutineDeck> {
  @override
  Widget build(BuildContext context) {
    final n = widget.cards.length;
    final hasShop = widget.cards.any((c) => c.onBuy != null || c.onCart != null);
    final textScale = MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 1.5);
    final rowHeight = hasShop ? (396 + (textScale - 1.0) * 60) : (352 + (textScale - 1.0) * 50);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _Banner(
            title: widget.banner,
            subtitle: widget.bannerSub,
            onTap: widget.onBanner ?? (n == 0 ? null : widget.cards.first.onTap),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: rowHeight,
            child: LayoutBuilder(
              builder: (context, box) => ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: n,
                separatorBuilder: (_, __) => const SizedBox(width: 14),
                itemBuilder: (_, i) => _RoutineCard(
                  card: widget.cards[i],
                  image: widget.cards[i].image ?? kRoutineArts[i % kRoutineArts.length],
                  width: math.min(310, box.maxWidth),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.title, required this.subtitle, this.onTap});
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap == null
            ? null
            : () {
                AppHaptics.selection();
                onTap!();
              },
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700, height: 1.08),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white70, fontSize: 14),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                child: const Icon(Icons.arrow_forward_rounded, color: Colors.black),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoutineCard extends StatelessWidget {
  const _RoutineCard({required this.card, required this.image, this.width = 310});
  final WorkCard card;
  final double width;
  final String image;

  @override
  Widget build(BuildContext context) {
    const radius = 24.0;
    final shop = card.onBuy != null || card.onCart != null;
    return SizedBox(
      width: width,
      child: GestureDetector(
        onTap: () {
          AppHaptics.selection();
          card.onTap();
        },
        child: shop ? _shopFace(radius) : _plainFace(radius),
      ),
    );
  }

  Widget _plainFace(double radius) {
    return Column(
      children: [
        _glass(
          radius,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(card.category, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xC6FFFFFF), fontSize: 12)),
              const SizedBox(height: 10),
              if (card.wordText != null)
                StoreWordTextCard(word: card.wordText!, subtitle: card.wordSubtitle, height: 160)
              else
                _photo(image, height: 160, fit: BoxFit.cover),
              const SizedBox(height: 12),
              Text(card.meta, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xBFFFFFFF), fontSize: 12)),
              const SizedBox(height: 4),
              Text(card.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800, height: 1.15)),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(18)),
          child: Row(
            children: [
              Expanded(child: Text(card.action, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600))),
              const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 18),
            ],
          ),
        ),
      ],
    );
  }

  Widget _shopFace(double radius) {
    return _glass(
      radius,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(card.category, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xC6FFFFFF), fontSize: 12)),
          const SizedBox(height: 10),
          if (card.wordText != null && card.image != null)
            StoreWordFlipPicture(
              word: card.wordText!,
              front: card.image!,
              subtitle: card.wordSubtitle,
              height: 196,
            )
          else if (card.wordText != null)
            StoreWordTextCard(word: card.wordText!, subtitle: card.wordSubtitle, height: 196)
          else
            _photo(image, height: 196, fit: BoxFit.cover),
          const SizedBox(height: 14),
          Text(card.meta, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xBFFFFFFF), fontSize: 12)),
          const SizedBox(height: 4),
          Text(card.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800, height: 1.15)),
          const Spacer(),
          _CardActions(
            itemId: card.itemId,
            price: card.price,
            onTap: card.onTap,
            onWishlist: card.onWishlist,
            onCart: card.onCart,
            onBuy: card.onBuy,
          ),
        ],
      ),
    );
  }

  Widget _glass(double radius, {double? height, required Widget child}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: HeroGlassRecipe.blurSigma, sigmaY: HeroGlassRecipe.blurSigma),
        child: Container(
          height: height,
          width: double.infinity,
          decoration: BoxDecoration(
            color: HeroGlassRecipe.fill,
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: HeroGlassRecipe.line),
          ),
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
          child: child,
        ),
      ),
    );
  }

  Widget _photo(String src, {required double height, required BoxFit fit}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: ColoredBox(
        color: Colors.black,
        child: src.startsWith('http')
            ? Image.network(src, height: height, width: double.infinity, fit: fit, errorBuilder: (_, __, ___) => SizedBox(height: height))
            : EditableImage.asset(src, height: height, width: double.infinity, fit: fit, slot: 'routine_deck.RoutineCard'),
      ),
    );
  }
}

class _CardActions extends StatelessWidget {
  const _CardActions({
    required this.itemId,
    required this.price,
    required this.onTap,
    required this.onWishlist,
    required this.onCart,
    required this.onBuy,
  });

  final String? itemId;
  final num? price;
  final VoidCallback onTap;
  final VoidCallback? onWishlist;
  final VoidCallback? onCart;
  final VoidCallback? onBuy;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([CartBag.instance, Entitlements.instance]),
      builder: (context, _) {
        final id = itemId;
        final wished = id != null && CartBag.instance.inWish(id);
        final inCart = id != null && CartBag.instance.inCart(id);
        final owned = id != null && Entitlements.instance.ownsOrIncluded(id, price: price ?? 1);
        return Row(
          children: [
            if (onWishlist != null) ...[
              Semantics(
                button: true,
                toggled: wished,
                label: wished ? 'Remove from wishlist' : 'Save to wishlist',
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    AppHaptics.selection();
                    onWishlist!();
                  },
                  child: Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: wished ? Colors.white : const Color(0xCC0A0C12),
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0x4DFFFFFF)),
                    ),
                    child: Icon(
                      wished ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                      size: 18,
                      color: wished ? const Color(0xFF0A0C12) : Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
            ],
            if (!owned && onCart != null) ...[
              Semantics(
                button: true,
                label: inCart ? 'In cart' : 'Add to cart',
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    AppHaptics.selection();
                    onCart!();
                  },
                  child: Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: inCart ? Colors.white : const Color(0xCC0A0C12),
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0x4DFFFFFF)),
                    ),
                    child: inCart
                        ? const Icon(Icons.check_rounded, size: 18, color: Color(0xFF0A0C12))
                        : const NwsbIcon(NwsbMarks.cart, size: 17, color: Colors.white),
                  ),
                ),
              ),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  AppHaptics.selection();
                  if (owned) {
                    onTap();
                  } else {
                    (onBuy ?? onTap)();
                  }
                },
                child: Container(
                  height: 40,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          owned ? 'Yours · Open' : 'Buy Now',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0A0C12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      owned
                          ? const Icon(Icons.arrow_forward_rounded, size: 16, color: Color(0xFF0A0C12))
                          : const NwsbIcon(NwsbMarks.bag, size: 15, color: Color(0xFF0A0C12)),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}


/// A Store card picture that flips on tap: the word's own picture on the
/// front, a pure white card with the word in bold black on the back.
class StoreWordFlipPicture extends StatefulWidget {
  const StoreWordFlipPicture({
    super.key,
    required this.word,
    required this.front,
    this.subtitle,
    this.height = 196,
  });

  final String word;
  final String front;
  final String? subtitle;
  final double height;

  @override
  State<StoreWordFlipPicture> createState() => _StoreWordFlipPictureState();
}

class _StoreWordFlipPictureState extends State<StoreWordFlipPicture> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 520));
  bool _back = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _toggle() {
    AppHaptics.selection();
    setState(() => _back = !_back);
    if (_back) {
      _c.forward();
    } else {
      _c.reverse();
    }
  }

  Widget _front() {
    final src = widget.front;
    return ClipRRect(
      key: const ValueKey('card-flip-front'),
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: ColoredBox(
          color: Colors.black,
          child: src.startsWith('http')
              ? Image.network(src, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox())
              : EditableImage.asset(src, fit: BoxFit.cover, slot: 'routine_deck.RoutineCard'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: const ValueKey('card-flip'),
      behavior: HitTestBehavior.opaque,
      onTap: _toggle,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = Curves.easeInOutCubic.transform(_c.value);
          final showBack = t >= 0.5;
          final face = showBack
              ? Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()..rotateY(math.pi),
                  child: KeyedSubtree(
                    key: const ValueKey('card-flip-back'),
                    child: StoreWordTextCard(
                      word: widget.word,
                      subtitle: widget.subtitle,
                      height: widget.height,
                    ),
                  ),
                )
              : _front();
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0012)
              ..rotateY(t * math.pi),
            child: face,
          );
        },
      ),
    );
  }
}
