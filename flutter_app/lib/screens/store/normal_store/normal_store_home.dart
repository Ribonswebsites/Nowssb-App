/// Normal-home Store Home — exact dot-to-dot match to Instagram reel DhK882ltxsf
/// (Frame 1 / scene_02_008.92s.jpg):
///   · Solid deep forest green (#17402D) rounded-bottom top hero, ZERO video.
///   · Centered flippable featured word card + giant condensed Anton title + white price pill.
///   · Solid off-white (#F4F4F2) lower canvas with:
///       - White rounded next-word pill row with circular black '>' arrow button
///       - Two side-by-side pill action buttons (solid black left, pure white right)
///       - Condensed uppercase section header + 'See all'
///       - 2-column crisp white rounded activity/store cards with colored circular icons
///   · Floating white pill bottom navigation bar with jet-black active pill.
library;

import 'package:flutter/material.dart';

import '../../../data/cart_bag.dart';
import '../../../data/entitlements.dart';
import '../../../data/store_catalog.dart';
import '../../../data/store_prices.dart';
import '../../../data/word_origin.dart';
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
            final heroPic = storeWordFrontPicture(
              hero.word,
              storeWordPicture(hero.word, kNowssbStoreMark),
            );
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
                    // ── Deep Forest Green Top Hero Block ──────────────────
                    SliverToBoxAdapter(
                      child: Container(
                        key: const ValueKey('normal-store-hero'),
                        decoration: const BoxDecoration(
                          color: kReelGreen,
                          borderRadius: BorderRadius.vertical(
                            bottom: Radius.circular(30),
                          ),
                        ),
                        child: SafeArea(
                          bottom: false,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(18, 10, 18, 22),
                            child: Column(
                              children: [
                                // Top bar: back to Normal Home + Store title + See all >
                                Row(
                                  children: [
                                    NormalStoreCircleButton(
                                      key: const ValueKey('normal-store-back'),
                                      icon: Icons.arrow_back_rounded,
                                      dark: true,
                                      semanticLabel: 'Back to Home',
                                      onTap: () {
                                        final nav = Navigator.of(context);
                                        if (nav.canPop()) {
                                          nav.pop();
                                        } else {
                                          NavScope.goTo(context, 0);
                                        }
                                      },
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            'NowssB Store',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color: Color(0xB8FFFFFF),
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          Text(
                                            'WORD STORE',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: reelDisplay(
                                              size: 18,
                                              color: kReelWhite,
                                              height: 1.05,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    GestureDetector(
                                      onTap: () => _push(
                                          context, const WordAtelierScreen()),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 7,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0x28FFFFFF),
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                        child: const Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              'See all',
                                              style: TextStyle(
                                                color: kReelWhite,
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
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
                                  ],
                                ),
                                const SizedBox(height: 14),
                                // Centered flippable featured word card
                                GestureDetector(
                                  onLongPress: () => _openWord(context, hero),
                                  child: NormalStoreFlipArt(
                                    word: hero.word,
                                    frontImage: heroPic,
                                    height: 148,
                                    width: 148,
                                    radius: 22,
                                    fontSize: 28,
                                    frontKey: const ValueKey(
                                        'store-home-flip-front'),
                                    backKey:
                                        const ValueKey('store-home-flip-back'),
                                  ),
                                ),
                                const SizedBox(height: 14),
                                // Giant ultra-bold condensed uppercase title
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    hero.word.toUpperCase(),
                                    textAlign: TextAlign.center,
                                    style: reelDisplay(
                                      size: 40,
                                      color: kReelWhite,
                                      height: 0.94,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    '${heroOrigin.language.toUpperCase()}, 3 STAGES',
                                    textAlign: TextAlign.center,
                                    style: reelDisplay(
                                      size: 24,
                                      color: const Color(0xE8FFFFFF),
                                      height: 1.0,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 14),
                                // Pure white price pill button (opens word detail)
                                GestureDetector(
                                  key: const ValueKey('normal-store-hero-cta'),
                                  onTap: () => _openWord(context, hero),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 30,
                                      vertical: 11,
                                    ),
                                    decoration: BoxDecoration(
                                      color: kReelWhite,
                                      borderRadius: BorderRadius.circular(999),
                                      boxShadow: const [
                                        BoxShadow(
                                          color: Color(0x22000000),
                                          blurRadius: 12,
                                          offset: Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: Text(
                                      heroPrice,
                                      style: const TextStyle(
                                        color: kReelBlack,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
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

                    // ── Lower Off-White Canvas Content ────────────────────
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 108),
                      sliver: SliverList.list(
                        children: [
                          // Single-row white pill list item (matching Mango Chili row)
                          GestureDetector(
                            key: const ValueKey('normal-store-featured-row'),
                            onTap: () => _openWord(context, second),
                            child: Container(
                              padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                              decoration: BoxDecoration(
                                color: kReelWhite,
                                borderRadius: BorderRadius.circular(999),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x0E000000),
                                    blurRadius: 16,
                                    offset: Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: const BoxDecoration(
                                      color: kReelTerracotta,
                                      shape: BoxShape.circle,
                                    ),
                                    clipBehavior: Clip.antiAlias,
                                    child: StoreNetImage(
                                      url: secondPic,
                                      fit: BoxFit.cover,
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
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    secondPrice,
                                    style: const TextStyle(
                                      color: kReelBlack,
                                      fontSize: 15,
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

                          // Two side-by-side pill action buttons (+ Word Store | Meaning Store)
                          Row(
                            children: [
                              Expanded(
                                child: GestureDetector(
                                  key: const ValueKey(
                                      'normal-store-btn-words'),
                                  onTap: () => _push(
                                      context, const WordAtelierScreen()),
                                  child: Container(
                                    height: 52,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 14),
                                    decoration: BoxDecoration(
                                      color: kReelBlack,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: const Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.add_rounded,
                                            color: kReelWhite, size: 19),
                                        SizedBox(width: 6),
                                        Flexible(
                                          child: FittedBox(
                                            fit: BoxFit.scaleDown,
                                            child: Text(
                                              'Word Store',
                                              maxLines: 1,
                                              style: TextStyle(
                                                color: kReelWhite,
                                                fontSize: 14.5,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: GestureDetector(
                                  key: const ValueKey(
                                      'normal-store-btn-meanings'),
                                  onTap: () => _push(
                                      context, const MeaningStoreScreen()),
                                  child: Container(
                                    height: 52,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 14),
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
                                    child: const Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.card_giftcard_rounded,
                                            color: kReelBlack, size: 18),
                                        SizedBox(width: 6),
                                        Flexible(
                                          child: FittedBox(
                                            fit: BoxFit.scaleDown,
                                            child: Text(
                                              'Meaning Store',
                                              maxLines: 1,
                                              style: TextStyle(
                                                color: kReelBlack,
                                                fontSize: 14.5,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),

                          // Section Header (matching LAST ACTIVITY | See all)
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
                          const SizedBox(height: 12),

                          // 2-column crisp white cards row 1 (matching New order & New review)
                          Row(
                            children: [
                              Expanded(
                                child: _ReelActivityCard(
                                  badgeColor: kReelGreen,
                                  icon: Icons.shopping_bag_rounded,
                                  tag: '$wordCount words',
                                  title: 'Word Store',
                                  subtitle: 'Listen & practise',
                                  pillLabel: heroPrice,
                                  onTap: () => _push(
                                      context, const WordAtelierScreen()),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _ReelActivityCard(
                                  badgeColor: kReelTerracotta,
                                  icon: Icons.auto_stories_rounded,
                                  tag: '$wordCount origins',
                                  title: 'Meanings',
                                  subtitle: 'Word origins',
                                  pillLabel: 'Explore',
                                  onTap: () => _push(
                                      context, const MeaningStoreScreen()),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),

                          // 2-column crisp white cards row 2 (eBooks & Bag/Wishlist)
                          Row(
                            children: [
                              Expanded(
                                child: _ReelActivityCard(
                                  badgeColor: kReelTerracotta,
                                  icon: Icons.menu_book_rounded,
                                  tag: '${kEbBooks.length} books',
                                  title: 'eBooks',
                                  subtitle: 'Read the shelf',
                                  pillLabel: 'Browse',
                                  onTap: () => _push(
                                      context, const EbooksStoreScreen()),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _ReelActivityCard(
                                  badgeColor: kReelGreen,
                                  icon: Icons.favorite_rounded,
                                  tag: '$wishCount saved',
                                  title: 'Your Bag',
                                  subtitle: '$cartCount in cart',
                                  pillLabel: 'Open Cart',
                                  onTap: () =>
                                      _push(context, const CartPage()),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                // ── Floating White Pill Bottom Nav Bar ─────────────────────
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

class _ReelActivityCard extends StatelessWidget {
  const _ReelActivityCard({
    required this.badgeColor,
    required this.icon,
    required this.tag,
    required this.title,
    required this.subtitle,
    required this.pillLabel,
    required this.onTap,
  });

  final Color badgeColor;
  final IconData icon;
  final String tag;
  final String title;
  final String subtitle;
  final String pillLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: kReelWhite,
          borderRadius: BorderRadius.circular(22),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0E000000),
              blurRadius: 16,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: badgeColor,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: kReelWhite, size: 19),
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
            const SizedBox(height: 14),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: kReelBlack,
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: kReelMuted,
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 10),
              decoration: BoxDecoration(
                color: kReelSoftPill,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    pillLabel,
                    maxLines: 1,
                    style: const TextStyle(
                      color: kReelBlack,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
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
