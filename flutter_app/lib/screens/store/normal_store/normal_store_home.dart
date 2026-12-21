/// Normal-home Store Home — flagship editorial match to Instagram reel
/// DhK882ltxsf (Frame 1 / scene_01 & scene_02):
///   · Radial-lit deep forest green (#17402D) rounded-bottom top hero, ZERO video.
///   · Minimal top bar (translucent back + See all >), gently floating featured
///     word showcase with soft shadow & ambient SVG sparkles, crisp condensed
///     Anton display title, and pure white price pill with Buy Bag SVG.
///   · Solid off-white (#F4F4F2) lower canvas with featured word pill row,
///     black '+ Word Store' and white 'Meaning Store' SVG pills, EXPLORE STORE
///     2-column white cards with animated floating golden star SVG arc, and
///     floating white pill bottom nav bar with sliding black active pill.
library;

import 'package:flutter/material.dart';

import '../../../data/cart_bag.dart';
import '../../../data/entitlements.dart';
import '../../../data/store_catalog.dart';
import '../../../data/store_prices.dart';
import '../../../data/word_origin.dart';
import '../../../data/word_photos.dart';
import '../../../shell/nav_shell.dart';
import '../../poster/poster_kit.dart' show inr;
import '../cart_pages.dart';
import '../ebooks_store.dart';
import '../meaning_store.dart';
import '../product_detail.dart';
import '../store_art.dart';
import '../store_cards.dart' show StoreNetImage;
import '../store_word_page.dart' show storeWordFrontPicture, storeWordPicture;
import '../word_atelier.dart';
import 'normal_store_svg.dart';
import 'normal_store_theme.dart';

class NormalStoreHomeScreen extends StatelessWidget {
  const NormalStoreHomeScreen({super.key});

  String _priceLabel(String id) {
    final p = StorePrices.instance.priceFor(id);
    if (p <= 0) return 'Free';
    if (Entitlements.instance.ownsOrIncluded(id, price: p)) return 'Owned';
    return inr(p);
  }

  void _openWord(BuildContext context, RmWordEntry entry) {
    final pic = storeWordFrontPicture(
      entry.word,
      storeWordPicture(entry.word, kNowssbStoreMark),
    );
    openAtelierWord(
      context,
      word: entry.word,
      root: entry.root,
      img: pic,
      price: StorePrices.instance.priceFor(
        'word:${entry.word.toLowerCase()}',
      ),
    );
  }

  void _push(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    return NormalStoreFilmGuard(
      child: Scaffold(
        key: const ValueKey('normal-store-home'),
        backgroundColor: kReelCanvas,
        body: ListenableBuilder(
          listenable: Listenable.merge([
            CartBag.instance,
            Entitlements.instance,
            StorePrices.instance,
          ]),
          builder: (context, _) {
            final entries = wordStoreEntries();
            final hero = entries.firstWhere(
              (e) => (wordPhotoFor(e.word) ?? '').isNotEmpty,
              orElse: () => entries.isNotEmpty
                  ? entries.first
                  : const RmWordEntry('Ohayo', 'Natural Origin'),
            );
            final second = entries.firstWhere(
              (e) => e.word.toLowerCase() != hero.word.toLowerCase(),
              orElse: () => const RmWordEntry('Konnichiwa', 'Natural Origin'),
            );
            final heroPic = normalStoreWordFrontImage(hero.word);
            final secondPic = normalStoreWordFrontImage(second.word);
            final heroCat = wordCategoryFor(hero.word, hero.root);
            final heroOrigin = wordOriginFor(hero.word, hero.root);
            final secondOrigin = wordOriginFor(second.word, second.root);
            final heroPrice = _priceLabel('word:${hero.word.toLowerCase()}');
            final secondPrice = _priceLabel('word:${second.word.toLowerCase()}');
            final wordCount = entries.length;
            final cartCount = CartBag.instance.cart.length;
            final wishCount = CartBag.instance.wishlist.length;

            return Stack(
              children: [
                CustomScrollView(
                  physics: const BouncingScrollPhysics(),
                  slivers: [
                    // ── Rich Obsidian Top Hero (Full-Height LEFT Flag Stripe + Animated RIGHT Category SVG + Flipping Word Photo)
                    SliverToBoxAdapter(
                      child: ClipRRect(
                        borderRadius: const BorderRadius.only(
                          bottomLeft: Radius.circular(32),
                          bottomRight: Radius.circular(32),
                        ),
                        child: Container(
                          key: const ValueKey('normal-store-hero'),
                          decoration: const BoxDecoration(
                            color: kReelObsidian,
                            gradient: kReelObsidianHeroGradient,
                            boxShadow: [
                              BoxShadow(
                                color: Color(0x33000000),
                                blurRadius: 24,
                                offset: Offset(0, 10),
                              ),
                            ],
                          ),
                          child: Stack(
                            children: [
                              // Full-height top-to-bottom country-flag stripe flush on the LEFT edge
                              Positioned(
                                left: 0,
                                top: 0,
                                bottom: 0,
                                child: IgnorePointer(
                                  child: CountryFlagVerticalStripe(
                                    key: const ValueKey('hero-flag-stripe'),
                                    country: heroOrigin.country,
                                    width: 12,
                                  ),
                                ),
                              ),
                              SafeArea(
                                bottom: false,
                                child: Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                      26, 10, 16, 22),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      // Precision top bar: back + store telemetry pill + See all + Wishlist
                                      Row(
                                        children: [
                                          NormalStoreCircleButton(
                                            key: const ValueKey(
                                                'normal-store-back'),
                                            icon: Icons.arrow_back_rounded,
                                            dark: true,
                                            semanticLabel: 'Back',
                                            onTap: () {
                                              if (Navigator.of(context)
                                                  .canPop()) {
                                                Navigator.of(context).pop();
                                              } else {
                                                NavScope.goTo(context, 0);
                                              }
                                            },
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Align(
                                              alignment: Alignment.centerLeft,
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 10,
                                                  vertical: 6,
                                                ),
                                                decoration: BoxDecoration(
                                                  color:
                                                      const Color(0xFF17181E),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          999),
                                                  border: Border.all(
                                                    color:
                                                        const Color(0x2BFFFFFF),
                                                  ),
                                                ),
                                                child: Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    Container(
                                                      width: 6,
                                                      height: 6,
                                                      decoration: BoxDecoration(
                                                        color: heroCat.accent,
                                                        shape: BoxShape.circle,
                                                      ),
                                                    ),
                                                    const SizedBox(width: 6),
                                                    Flexible(
                                                      child: Text(
                                                        'STORE · $wordCount WORDS',
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: const TextStyle(
                                                          color: kReelWhite,
                                                          fontSize: 10.5,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          letterSpacing: 0.7,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          AnimatedTapBounce(
                                            onTap: () => _push(context,
                                                const WordAtelierScreen()),
                                            child: Container(
                                              height: 36,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 12),
                                              decoration: BoxDecoration(
                                                color: const Color(0x26FFFFFF),
                                                borderRadius:
                                                    BorderRadius.circular(999),
                                                border: Border.all(
                                                  color:
                                                      const Color(0x30FFFFFF),
                                                ),
                                              ),
                                              child: const Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Text(
                                                    'See all',
                                                    style: TextStyle(
                                                      color: kReelWhite,
                                                      fontSize: 12,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                                  SizedBox(width: 2),
                                                  Icon(
                                                    Icons.chevron_right_rounded,
                                                    size: 16,
                                                    color: kReelWhite,
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          NormalStoreCircleButton(
                                            icon: Icons.favorite_border_rounded,
                                            dark: true,
                                            semanticLabel: 'Wishlist',
                                            onTap: () => _push(
                                                context, const WishlistPage()),
                                            child: NormalSvgIcon(
                                              svg: svgWishlistHeart(
                                                wishCount > 0
                                                    ? const Color(0xFFFFD166)
                                                    : kReelWhite,
                                                filled: wishCount > 0,
                                              ),
                                              size: 17,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 14),

                                      // Complex hero header row: eyebrow + condensed title on left, Animated Category SVG on RIGHT
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.center,
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 8,
                                                    vertical: 3,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: heroCat.accent
                                                        .withValues(
                                                            alpha: 0.14),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            999),
                                                    border: Border.all(
                                                      color: heroCat.accent
                                                          .withValues(
                                                              alpha: 0.36),
                                                    ),
                                                  ),
                                                  child: Text(
                                                    'FEATURED · ${heroCat.label.toUpperCase()}',
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                      color: heroCat.accent,
                                                      fontSize: 10,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      letterSpacing: 0.9,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(height: 6),
                                                FittedBox(
                                                  fit: BoxFit.scaleDown,
                                                  alignment:
                                                      Alignment.centerLeft,
                                                  child: Text(
                                                    hero.word.toUpperCase(),
                                                    style: reelDisplay(
                                                      size: 38,
                                                      color: kReelWhite,
                                                      height: 0.94,
                                                      letterSpacing: 0.5,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(height: 5),
                                                Row(
                                                  children: [
                                                    CountryFlagSvg(
                                                      country:
                                                          heroOrigin.country,
                                                      width: 18,
                                                      height: 12,
                                                    ),
                                                    const SizedBox(width: 6),
                                                    Expanded(
                                                      child: Text(
                                                        '${heroOrigin.language.toUpperCase()} · ${heroOrigin.country.toUpperCase()}',
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: const TextStyle(
                                                          color:
                                                              Color(0xC8FFFFFF),
                                                          fontSize: 11,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          letterSpacing: 0.8,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          AnimatedCategorySvg(
                                            key: const ValueKey(
                                                'hero-category-svg'),
                                            word: hero.word,
                                            root: hero.root,
                                            size: 52,
                                            showLabel: true,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 14),

                                      // Restored flipping word photograph (tap flips 3D to white bold-black word card)
                                      SizedBox(
                                        height: 174,
                                        child: Stack(
                                          fit: StackFit.expand,
                                          children: [
                                            NormalStoreFlipArt(
                                              word: hero.word,
                                              frontImage: heroPic,
                                              cutout: false,
                                              height: 174,
                                              width: double.infinity,
                                              radius: 20,
                                              fontSize: 36,
                                              frontKey: const ValueKey(
                                                  'hero-flip-front'),
                                              backKey: const ValueKey(
                                                  'hero-flip-back'),
                                            ),
                                            Positioned(
                                              right: 10,
                                              bottom: 10,
                                              child: IgnorePointer(
                                                child: Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 9,
                                                    vertical: 4,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color:
                                                        const Color(0x99000000),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            999),
                                                    border: Border.all(
                                                      color: const Color(
                                                          0x30FFFFFF),
                                                    ),
                                                  ),
                                                  child: const Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      Icon(
                                                        Icons.flip_rounded,
                                                        size: 12,
                                                        color: kReelWhite,
                                                      ),
                                                      SizedBox(width: 4),
                                                      Text(
                                                        'Tap to flip',
                                                        style: TextStyle(
                                                          color: kReelWhite,
                                                          fontSize: 10.5,
                                                          fontWeight:
                                                              FontWeight.w600,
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
                                      const SizedBox(height: 12),

                                      // Bottom telemetry + crisp white price CTA row
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 10,
                                                vertical: 9,
                                              ),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFF16171C),
                                                borderRadius:
                                                    BorderRadius.circular(16),
                                                border: Border.all(
                                                  color:
                                                      const Color(0x24FFFFFF),
                                                ),
                                              ),
                                              child: Row(
                                                children: [
                                                  const Icon(
                                                    Icons.layers_rounded,
                                                    size: 14,
                                                    color: kReelWarmCream,
                                                  ),
                                                  const SizedBox(width: 6),
                                                  Expanded(
                                                    child: Text(
                                                      'All 3 stages · ${heroOrigin.capital}',
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: const TextStyle(
                                                        color:
                                                            Color(0xD9FFFFFF),
                                                        fontSize: 11.5,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          AnimatedTapBounce(
                                            onTap: () =>
                                                _openWord(context, hero),
                                            child: Container(
                                              key: const ValueKey(
                                                  'normal-hero-price-pill'),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 20,
                                                vertical: 11,
                                              ),
                                              decoration: BoxDecoration(
                                                color: kReelWhite,
                                                borderRadius:
                                                    BorderRadius.circular(999),
                                                boxShadow: const [
                                                  BoxShadow(
                                                    color: Color(0x2E000000),
                                                    blurRadius: 14,
                                                    offset: Offset(0, 5),
                                                  ),
                                                ],
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  NormalSvgIcon(
                                                    svg: svgBuyBag(kReelBlack),
                                                    size: 16,
                                                  ),
                                                  const SizedBox(width: 7),
                                                  Text(
                                                    heroPrice,
                                                    style: const TextStyle(
                                                      color: kReelBlack,
                                                      fontSize: 15,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // ── Off-White Lower Canvas ────────────────────────────
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Featured word pill row (circular thumb + title + price + black '>' circle)
                            AnimatedTapBounce(
                              key: const ValueKey('normal-featured-row'),
                              onTap: () => _openWord(context, second),
                              child: Container(
                                padding:
                                    const EdgeInsets.fromLTRB(10, 10, 10, 10),
                                decoration: BoxDecoration(
                                  color: kReelWhite,
                                  borderRadius: BorderRadius.circular(999),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0x0D000000),
                                      blurRadius: 14,
                                      offset: Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  children: [
                                    ClipOval(
                                      child: SizedBox(
                                        width: 44,
                                        height: 44,
                                        child: StoreNetImage(
                                          url: secondPic,
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        '${second.word}, ${secondOrigin.language}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: kReelBlack,
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      secondPrice,
                                      style: const TextStyle(
                                        color: kReelBlack,
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Container(
                                      width: 40,
                                      height: 40,
                                      decoration: const BoxDecoration(
                                        color: kReelBlack,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.chevron_right_rounded,
                                        color: kReelWhite,
                                        size: 22,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),

                            // Dual action pill row: solid black left + pure white right with custom SVGs
                            Row(
                              children: [
                                Expanded(
                                  child: _ActionPillButton(
                                    key: const ValueKey('normal-cta-words'),
                                    filled: true,
                                    svg: svgBuyBag(kReelWhite),
                                    label: 'Word Store',
                                    onTap: () => _push(
                                        context, const WordAtelierScreen()),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _ActionPillButton(
                                    key: const ValueKey('normal-cta-meanings'),
                                    filled: false,
                                    svg: svgNavMeanings(kReelBlack),
                                    label: 'Meaning Store',
                                    onTap: () => _push(
                                        context, const MeaningStoreScreen()),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 22),

                            // Section header: EXPLORE STORE + See all
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'EXPLORE STORE',
                                    style: reelDisplay(
                                      size: 20,
                                      color: kReelBlack,
                                      height: 1.0,
                                    ),
                                  ),
                                ),
                                GestureDetector(
                                  onTap: () => _push(
                                      context, const WordAtelierScreen()),
                                  child: const Text(
                                    'See all',
                                    style: TextStyle(
                                      color: kReelMuted,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),

                            // 2-column crisp white cards row 1 (with floating golden star arc like scene_02!)
                            Row(
                              children: [
                                Expanded(
                                  child: _ReelActivityCard(
                                    badgeColor: kReelGreen,
                                    svg: svgBuyBag(kReelWhite),
                                    tag: '$wordCount words',
                                    title: 'Word Store',
                                    subtitle: 'Listen & practise',
                                    pillLabel: heroPrice,
                                    onTap: () => _push(
                                        context, const WordAtelierScreen()),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _ReelActivityCard(
                                    badgeColor: kReelTerracotta,
                                    svg: svgNavMeanings(kReelWhite),
                                    tag: '$wordCount origins',
                                    title: 'Meanings',
                                    subtitle: 'Word origins',
                                    pillLabel: 'Explore',
                                    showSparkleArc: true,
                                    onTap: () => _push(
                                        context, const MeaningStoreScreen()),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),

                            // 2-column crisp white cards row 2 (eBooks + Saved/Wishlist)
                            Row(
                              children: [
                                Expanded(
                                  child: _ReelActivityCard(
                                    badgeColor: kReelTerracotta,
                                    svg: svgNavWords(kReelWhite),
                                    tag: '3 books',
                                    title: 'eBooks',
                                    subtitle: 'Read the shelf',
                                    pillLabel: 'Open',
                                    onTap: () => _push(
                                        context, const EbooksStoreScreen()),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _ReelActivityCard(
                                    badgeColor: kReelGreen,
                                    svg: svgWishlistHeart(kReelWhite,
                                        filled: true),
                                    tag: '$wishCount saved',
                                    title: 'Wishlist',
                                    subtitle: '$cartCount in cart',
                                    pillLabel: wishCount > 0 ? 'Saved' : 'View',
                                    onTap: () => _push(
                                        context, const WishlistPage()),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 112),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),

                // Floating white pill bottom nav
                const Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: NormalStoreBottomNav(active: NormalStoreTab.store),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ActionPillButton extends StatelessWidget {
  const _ActionPillButton({
    super.key,
    required this.filled,
    required this.svg,
    required this.label,
    required this.onTap,
  });

  final bool filled;
  final String svg;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = filled ? kReelWhite : kReelBlack;
    return AnimatedTapBounce(
      onTap: onTap,
      child: Container(
        height: 52,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: filled ? kReelBlack : kReelWhite,
          borderRadius: BorderRadius.circular(999),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0F000000),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            NormalSvgIcon(svg: svg, size: 18),
            const SizedBox(width: 7),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    color: fg,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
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

class _ReelActivityCard extends StatelessWidget {
  const _ReelActivityCard({
    required this.badgeColor,
    required this.svg,
    required this.tag,
    required this.title,
    required this.subtitle,
    required this.pillLabel,
    required this.onTap,
    this.showSparkleArc = false,
  });

  final Color badgeColor;
  final String svg;
  final String tag;
  final String title;
  final String subtitle;
  final String pillLabel;
  final VoidCallback onTap;
  final bool showSparkleArc;

  @override
  Widget build(BuildContext context) {
    return AnimatedTapBounce(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: kReelWhite,
          borderRadius: BorderRadius.circular(22),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0D000000),
              blurRadius: 14,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: badgeColor,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: NormalSvgIcon(svg: svg, size: 19),
                      ),
                    ),
                    if (showSparkleArc)
                      const Positioned(
                        left: -10,
                        top: -8,
                        child: FloatingSparkleArc(),
                      ),
                  ],
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    tag,
                    textAlign: TextAlign.right,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: kReelMuted,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: kReelBlack,
                fontSize: 15,
                fontWeight: FontWeight.w700,
                height: 1.15,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: kReelMuted,
                fontSize: 12,
                fontWeight: FontWeight.w500,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              height: 34,
              width: double.infinity,
              decoration: BoxDecoration(
                color: kReelSoftPill,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text(
                      pillLabel,
                      maxLines: 1,
                      style: const TextStyle(
                        color: kReelBlack,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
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
