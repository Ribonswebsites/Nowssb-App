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
import '../../../data/word_posters.dart';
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
            final hero = entries.isNotEmpty
                ? entries.first
                : const RmWordEntry('Ohayo', 'Natural Origin');
            final second = entries.length > 1
                ? entries[1]
                : const RmWordEntry('Konnichiwa', 'Natural Origin');
            final heroPic = wordPosterPath(hero.word);
            final secondPic = storeWordFrontPicture(
              second.word,
              storeWordPicture(second.word, kNowssbStoreMark),
            );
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
                    // ── Spacious Radial-Lit Sleek Black Top Hero + Flag Stripe ──
                    SliverToBoxAdapter(
                      child: Container(
                        key: const ValueKey('normal-store-hero'),
                        decoration: const BoxDecoration(
                          color: kReelObsidian,
                          gradient: kReelObsidianHeroGradient,
                          borderRadius: BorderRadius.vertical(
                            bottom: Radius.circular(34),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Color(0x2E000000),
                              blurRadius: 24,
                              offset: Offset(0, 10),
                            ),
                          ],
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Stack(
                          children: [
                            SafeArea(
                              bottom: false,
                              child: Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(18, 12, 22, 28),
                            child: Column(
                              children: [
                                // Clean minimal top bar (back + See all > + Wishlist SVG)
                                Row(
                                  children: [
                                    NormalStoreCircleButton(
                                      key: const ValueKey('normal-store-back'),
                                      icon: Icons.arrow_back_rounded,
                                      dark: true,
                                      semanticLabel: 'Back to Home',
                                      onTap: () {
                                        if (Navigator.of(context).canPop()) {
                                          Navigator.of(context).pop();
                                        } else {
                                          NavScope.goTo(context, 0);
                                        }
                                      },
                                    ),
                                    const Spacer(),
                                    AnimatedTapBounce(
                                      onTap: () => _push(
                                          context, const WordAtelierScreen()),
                                      child: Container(
                                        height: 38,
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 15),
                                        decoration: BoxDecoration(
                                          color: const Color(0x2EFFFFFF),
                                          borderRadius:
                                              BorderRadius.circular(999),
                                          border: Border.all(
                                            color: const Color(0x30FFFFFF),
                                          ),
                                        ),
                                        child: const Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              'See all',
                                              style: TextStyle(
                                                color: kReelWhite,
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            SizedBox(width: 4),
                                            Icon(
                                              Icons.chevron_right_rounded,
                                              size: 17,
                                              color: kReelWhite,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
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
                                        size: 18,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 18),

                                // Spacious floating featured word showcase with ambient sparkles
                                SizedBox(
                                  height: 188,
                                  child: Stack(
                                    alignment: Alignment.center,
                                    clipBehavior: Clip.none,
                                    children: [
                                      // Subtle soft radial halo behind floating card
                                      Container(
                                        width: 176,
                                        height: 176,
                                        decoration: const BoxDecoration(
                                          shape: BoxShape.circle,
                                          gradient: RadialGradient(
                                            colors: [
                                              Color(0x24FFFFFF),
                                              Color(0x00FFFFFF),
                                            ],
                                          ),
                                        ),
                                      ),
                                      const Positioned.fill(
                                        child: FloatingHeroSparkles(
                                          color: Color(0xFFD8D8E2),
                                        ),
                                      ),
                                      GentleFloatWidget(
                                        amplitude: 5.0,
                                        tilt: 0.011,
                                        child: NormalStoreFlipArt(
                                          word: hero.word,
                                          frontImage: heroPic,
                                          cutout: true,
                                          height: 176,
                                          width: 196,
                                          radius: 24,
                                          fontSize: 30,
                                          frontKey: const ValueKey(
                                              'hero-flip-front'),
                                          backKey: const ValueKey(
                                              'hero-flip-back'),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 14),

                                // Crisp condensed display title + subtle eyebrow
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    hero.word.toUpperCase(),
                                    textAlign: TextAlign.center,
                                    style: reelDisplay(
                                      size: 42,
                                      color: kReelWhite,
                                      height: 0.94,
                                      letterSpacing: 0.4,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 5),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      CountryFlagSvg(
                                        country: heroOrigin.country,
                                        width: 18,
                                        height: 12,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        '${heroOrigin.language.toUpperCase()} · ALL 3 STAGES',
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          color: Color(0xCCD8D8E2),
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 1.1,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 16),

                                // Pure white price pill with Buy Bag SVG icon
                                AnimatedTapBounce(
                                  key: const ValueKey('normal-hero-price-pill'),
                                  onTap: () => _openWord(context, hero),
                                  child: Container(
                                    height: 46,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 24),
                                    decoration: BoxDecoration(
                                      color: kReelWhite,
                                      borderRadius: BorderRadius.circular(999),
                                      boxShadow: const [
                                        BoxShadow(
                                          color: Color(0x28000000),
                                          blurRadius: 16,
                                          offset: Offset(0, 6),
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        NormalSvgIcon(
                                          svg: svgBuyBag(kReelBlack),
                                          size: 17,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          heroPrice,
                                          style: const TextStyle(
                                            color: kReelBlack,
                                            fontSize: 16,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                            Positioned(
                              right: 6,
                              top: MediaQuery.paddingOf(context).top + 60,
                              bottom: 28,
                              child: IgnorePointer(
                                child: CountryFlagVerticalStripe(
                                  key: const ValueKey('hero-flag-stripe'),
                                  country: heroOrigin.country,
                                  width: 6,
                                ),
                              ),
                            ),
                          ],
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
