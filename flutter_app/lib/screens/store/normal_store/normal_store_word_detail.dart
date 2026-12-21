/// Normal-home Store Word & Meaning Detail — exact dot-to-dot match to
/// Instagram reel DhK882ltxsf (Frame 2 / scene_06_018.48s.jpg):
///   · Full-screen solid burnt terracotta (#A84C21) background, ZERO video.
///   · Translucent circular back arrow top-left + wishlist heart top-right.
///   · Giant ultra-bold condensed white uppercase word spanning behind the
///     centered flippable word card (front = common word image, tap = white
///     card with bold black word).
///   · Warm cream eyebrow + bold white display subtitle below the card.
///   · Two side-by-side pure white pill info bars (Price | Stages).
///   · Crisp Buy / Add to Cart / Open in Library action buttons.
///   · Translucent frosted glass card below (matching PERFORMANCE card) with
///     highlighted World Map + Category, Country, Capital, Currency, Language.
///   · Floating white pill bottom navigation bar.
library;

import 'package:flutter/material.dart';

import '../../../data/app_haptics.dart';
import '../../../data/cart_bag.dart';
import '../../../data/content.dart';
import '../../../data/word_origin.dart';
import '../../../features/stage_practice/stage_pack.dart';
import '../../poster/poster_kit.dart' show inr;
import '../store_word_page.dart'
    show
        StoreWordFacts,
        StoreWordLink,
        WordOriginMap,
        plainOrigin,
        storeWordFrontPicture;
import 'normal_store_theme.dart';

class NormalStoreWordDetailScreen extends StatelessWidget {
  const NormalStoreWordDetailScreen({
    super.key,
    required this.title,
    required this.meaning,
    required this.facts,
    required this.picture,
    required this.about,
    required this.open,
    required this.price,
    required this.itemId,
    required this.item,
    required this.onAddToCart,
    required this.onBuy,
    required this.onOpenOwned,
    required this.onOpenLink,
  });

  final String title;
  final bool meaning;
  final StoreWordFacts facts;
  final String picture;
  final String about;
  final bool open;
  final num price;
  final String itemId;
  final BagItem Function() item;
  final VoidCallback onAddToCart;
  final VoidCallback onBuy;
  final VoidCallback onOpenOwned;
  final void Function(StoreWordLink link) onOpenLink;

  int _stageCount() {
    final low = title.toLowerCase();
    for (final w in ContentStore.instance.library) {
      if (w.key == low || w.word.toLowerCase() == low) {
        final pack = StagePack.forWord(w);
        if (pack != null && pack.stages.isNotEmpty) return pack.stages.length;
      }
    }
    return 3;
  }

  @override
  Widget build(BuildContext context) {
    final originText = plainOrigin(facts.origin);
    final origin = wordOriginFor(title, originText);
    final frontImg = storeWordFrontPicture(title, picture);
    final stages = _stageCount();
    final priceText = open
        ? 'Owned'
        : price <= 0
            ? 'Free'
            : inr(price);
    final bgColor = meaning ? kReelGreen : kReelTerracotta;

    return NormalStoreFilmGuard(
      child: Scaffold(
        key: const ValueKey('normal-store-word-detail'),
        backgroundColor: bgColor,
        body: ListenableBuilder(
          listenable: CartBag.instance,
          builder: (context, _) {
            final wished = CartBag.instance.inWish(itemId);
            final inCart = CartBag.instance.inCart(itemId);

            return Stack(
              children: [
                CustomScrollView(
                  physics: const BouncingScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(
                      child: SafeArea(
                        bottom: false,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(18, 10, 18, 0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Top bar: translucent back + wishlist heart
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  NormalStoreCircleButton(
                                    key: const ValueKey(
                                        'normal-detail-back'),
                                    icon: Icons.arrow_back_rounded,
                                    dark: true,
                                    semanticLabel: 'Back',
                                    onTap: () => Navigator.of(context).pop(),
                                  ),
                                  NormalStoreCircleButton(
                                    key: const ValueKey('word-wish'),
                                    icon: wished
                                        ? Icons.favorite_rounded
                                        : Icons.favorite_border_rounded,
                                    dark: true,
                                    iconColor: wished
                                        ? const Color(0xFFFFD166)
                                        : kReelWhite,
                                    semanticLabel: wished
                                        ? 'Remove from wishlist'
                                        : 'Save to wishlist',
                                    onTap: () {
                                      AppHaptics.selection();
                                      if (wished) {
                                        CartBag.instance
                                            .removeWishlist(itemId);
                                      } else {
                                        CartBag.instance.addWishlist(item());
                                      }
                                    },
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),

                              // Giant condensed title behind centered flippable card
                              SizedBox(
                                height: 224,
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    // Background giant display word
                                    Positioned.fill(
                                      child: Center(
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Text(
                                            '${title.toUpperCase()}\n${origin.language.toUpperCase()}',
                                            textAlign: TextAlign.center,
                                            style: reelDisplay(
                                              size: 86,
                                              color: const Color(0xF5FFFFFF),
                                              height: 0.88,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    // Centered flippable word artwork card
                                    NormalStoreFlipArt(
                                      word: title,
                                      frontImage: frontImg,
                                      meaning: meaning,
                                      height: 204,
                                      width: 162,
                                      radius: 22,
                                      fontSize: 32,
                                      frontKey: const ValueKey(
                                          'word-flip-front'),
                                      backKey:
                                          const ValueKey('word-flip-back'),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 10),

                              // Warm cream subtitle + bold white title
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  '$title · ${origin.language}',
                                  textAlign: TextAlign.center,
                                  style: reelDisplay(
                                    size: 20,
                                    color: kReelWarmCream,
                                    height: 1.05,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 2),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  meaning
                                      ? 'MEANING, PERMANENT ACCESS'
                                      : '$stages STAGES, LISTEN & PRACTISE',
                                  textAlign: TextAlign.center,
                                  style: reelDisplay(
                                    size: 24,
                                    color: kReelWhite,
                                    height: 1.02,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),

                              // Two side-by-side white pill info bars (Price | Stages)
                              Row(
                                children: [
                                  Expanded(
                                    child: _WhiteStatPill(
                                      label: 'Price',
                                      value: priceText,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: _WhiteStatPill(
                                      label: meaning ? 'Access' : 'Stages',
                                      value: meaning ? 'Forever' : '$stages',
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),

                              // Action pills: Buy / Open + Add to Cart
                              Row(
                                children: [
                                  Expanded(
                                    child: GestureDetector(
                                      key: const ValueKey('normal-detail-buy'),
                                      onTap: open ? onOpenOwned : onBuy,
                                      child: Container(
                                        height: 50,
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 14),
                                        decoration: BoxDecoration(
                                          color: kReelWhite,
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                        child: Center(
                                          child: FittedBox(
                                            fit: BoxFit.scaleDown,
                                            child: Text(
                                              open
                                                  ? 'Open in Library'
                                                  : 'Buy now · $priceText',
                                              maxLines: 1,
                                              style: const TextStyle(
                                                color: kReelBlack,
                                                fontSize: 14.5,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  if (!open) ...[
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: GestureDetector(
                                        key: const ValueKey(
                                            'normal-detail-cart'),
                                        onTap: onAddToCart,
                                        child: Container(
                                          height: 50,
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 14),
                                          decoration: BoxDecoration(
                                            color: kReelBlack,
                                            borderRadius:
                                                BorderRadius.circular(999),
                                          ),
                                          child: Center(
                                            child: FittedBox(
                                              fit: BoxFit.scaleDown,
                                              child: Text(
                                                inCart
                                                    ? 'In Cart ✓'
                                                    : 'Add to Cart',
                                                maxLines: 1,
                                                style: const TextStyle(
                                                  color: kReelWhite,
                                                  fontSize: 14.5,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 16),

                              // Translucent glass panel (matching PERFORMANCE card)
                              // containing World Map + Category, Country, Capital, Currency, Language
                              Container(
                                key: const ValueKey('normal-detail-origin-card'),
                                padding:
                                    const EdgeInsets.fromLTRB(16, 16, 16, 16),
                                decoration: BoxDecoration(
                                  color: const Color(0x2B000000),
                                  borderRadius: BorderRadius.circular(26),
                                  border: Border.all(
                                      color: const Color(0x26FFFFFF)),
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            'ORIGIN & MAP',
                                            style: reelDisplay(
                                              size: 19,
                                              color: kReelWhite,
                                              height: 1.0,
                                            ),
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: 7,
                                          ),
                                          decoration: BoxDecoration(
                                            color: kReelWhite,
                                            borderRadius:
                                                BorderRadius.circular(999),
                                          ),
                                          child: Text(
                                            origin.country,
                                            style: const TextStyle(
                                              color: kReelBlack,
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    WordOriginMap(origin: origin),
                                  ],
                                ),
                              ),

                              // More words in collection
                              if (facts.related.isNotEmpty) ...[
                                const SizedBox(height: 18),
                                Text(
                                  'MORE WORDS',
                                  style: reelDisplay(
                                    size: 18,
                                    color: kReelWhite,
                                    height: 1.0,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                SizedBox(
                                  height: 44,
                                  child: ListView.separated(
                                    scrollDirection: Axis.horizontal,
                                    itemCount: facts.related.length,
                                    separatorBuilder: (_, __) =>
                                        const SizedBox(width: 8),
                                    itemBuilder: (context, i) {
                                      final link = facts.related[i];
                                      return GestureDetector(
                                        onTap: () => onOpenLink(link),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 16),
                                          decoration: BoxDecoration(
                                            color: const Color(0x33FFFFFF),
                                            borderRadius:
                                                BorderRadius.circular(999),
                                          ),
                                          alignment: Alignment.center,
                                          child: Text(
                                            link.title,
                                            style: const TextStyle(
                                              color: kReelWhite,
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ],

                              const SizedBox(height: 110),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                // Floating white pill bottom nav
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: NormalStoreBottomNav(
                    active: meaning
                        ? NormalStoreTab.meanings
                        : NormalStoreTab.words,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _WhiteStatPill extends StatelessWidget {
  const _WhiteStatPill({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: kReelWhite,
        borderRadius: BorderRadius.circular(999),
        boxShadow: const [
          BoxShadow(
            color: Color(0x18000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: kReelMuted,
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  value,
                  maxLines: 1,
                  style: reelDisplay(
                    size: 21,
                    color: kReelBlack,
                    height: 1.0,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
