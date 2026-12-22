/// Normal-home Store Home — flagship editorial match to Instagram reel
/// DhK882ltxsf (Frame 1 / scene_01 & scene_02):
///   · Radial-lit deep forest green (#17402D) rounded-bottom top hero, ZERO video.
///   · Minimal top bar (translucent back + See all >), gently floating featured
///     word showcase with 3-card stacked deck, crisp condensed
///     Anton display title, and pure white price pill with Buy Bag SVG.
///   · Solid off-white (#F4F4F2) lower canvas with featured word pill row,
///     black '+ Word Store' and white 'Meaning Store' SVG pills, EXPLORE STORE
///     2-column white cards with clean icons, and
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
import '../../../data/app_haptics.dart';
import '../store_actions.dart';
import '../store_art.dart';
import '../store_cards.dart' show StoreNetImage;
import '../store_word_page.dart' show storeWordFrontPicture, storeWordPicture;
import '../word_atelier.dart';
import 'normal_store_svg.dart';
import '../../../widgets/store_word_three_card_stack.dart';
import 'normal_store_theme.dart';

class NormalStoreHomeScreen extends StatefulWidget {
  const NormalStoreHomeScreen({super.key});

  @override
  State<NormalStoreHomeScreen> createState() => _NormalStoreHomeScreenState();
}

class _NormalStoreHomeScreenState extends State<NormalStoreHomeScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  String _filter = 'All';

  static const _filters = [
    'All',
    'Japanese',
    'Sanskrit',
    'Azerbaijani',
    'Owned',
    'In Cart',
  ];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  bool _matches(RmWordEntry e) {
    final id = 'word:${e.word.toLowerCase()}';
    final price = StorePrices.instance.priceFor(id);
    final origin = wordOriginFor(e.word, e.root);
    final q = _query.trim().toLowerCase();
    if (q.isNotEmpty) {
      final hay =
          '${e.word} ${e.root} ${origin.country} ${origin.capital} ${origin.language} ${origin.currency}'
              .toLowerCase();
      if (!hay.contains(q)) return false;
    }
    return switch (_filter) {
      'Japanese' => origin.language.toLowerCase().contains('japanese'),
      'Sanskrit' => origin.language.toLowerCase().contains('sanskrit') ||
          origin.language.toLowerCase().contains('hindi'),
      'Azerbaijani' => origin.country.toLowerCase().contains('azerbaijan') ||
          origin.language.toLowerCase().contains('azerbaijani'),
      'Owned' => Entitlements.instance.ownsOrIncluded(id, price: price),
      'In Cart' => CartBag.instance.inCart(id),
      _ => true,
    };
  }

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
            final heroId = 'word:${hero.word.toLowerCase()}';
            final heroRawPrice = StorePrices.instance.priceFor(heroId);
            final heroOwned =
                Entitlements.instance.ownsOrIncluded(heroId, price: heroRawPrice);
            final heroInCart = CartBag.instance.inCart(heroId);
            final heroBagItem = wordBagItem(
              name: hero.word,
              root: hero.root,
              img: heroPic,
              price: heroRawPrice,
            );
            final secondId = 'word:${second.word.toLowerCase()}';
            final secondRawPrice = StorePrices.instance.priceFor(secondId);
            final secondOwned = Entitlements.instance
                .ownsOrIncluded(secondId, price: secondRawPrice);
            final secondInCart = CartBag.instance.inCart(secondId);
            final secondBagItem = wordBagItem(
              name: second.word,
              root: second.root,
              img: secondPic,
              price: secondRawPrice,
            );
            final heroPrice = _priceLabel(heroId);
            final secondPrice = _priceLabel(secondId);
            final hasFilter = _query.trim().isNotEmpty || _filter != 'All';
            final filteredEntries =
                hasFilter ? entries.where(_matches).toList() : const <RmWordEntry>[];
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
                              SafeArea(
                                bottom: false,
                                child: Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                      16, 10, 16, 22),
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
                                          const SizedBox(width: 6),
                                          Stack(
                                            clipBehavior: Clip.none,
                                            children: [
                                              NormalStoreCircleButton(
                                                key: const ValueKey(
                                                    'normal-store-cart-btn'),
                                                icon: Icons.shopping_bag_outlined,
                                                dark: true,
                                                semanticLabel: 'Cart',
                                                onTap: () => _push(
                                                    context, const CartPage()),
                                                child: NormalSvgIcon(
                                                  svg: svgCartBag(
                                                    kReelWhite,
                                                    checked: cartCount > 0,
                                                  ),
                                                  size: 17,
                                                ),
                                              ),
                                              if (cartCount > 0)
                                                Positioned(
                                                  right: -2,
                                                  top: -2,
                                                  child: Container(
                                                    constraints:
                                                        const BoxConstraints(
                                                      minWidth: 18,
                                                      minHeight: 18,
                                                    ),
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                      horizontal: 4,
                                                    ),
                                                    decoration:
                                                        const BoxDecoration(
                                                      color: kReelWhite,
                                                      shape: BoxShape.circle,
                                                    ),
                                                    child: Center(
                                                      child: Text(
                                                        '$cartCount',
                                                        style: const TextStyle(
                                                          color: kReelBlack,
                                                          fontSize: 10,
                                                          fontWeight:
                                                              FontWeight.w800,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 12),
                                      // Top Search Bar + Filter Chips (modeled on Home Search pill)
                                      NormalStoreSearchFilterBar(
                                        controller: _searchCtrl,
                                        query: _query,
                                        onQueryChanged: (v) =>
                                            setState(() => _query = v),
                                        filters: _filters,
                                        selectedFilter: _filter,
                                        onFilterSelected: (v) =>
                                            setState(() => _filter = v),
                                        darkSurface: true,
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

                                      // 3-card stacked deck: Card 1 uncropped NOWSSB STORE -> Card 2 word visual -> Card 3 white/black word
                                      StoreWordThreeCardStack(
                                        word: hero.word,
                                        visualImage: heroPic,
                                        height: 248,
                                        radius: 20,
                                        card1Key:
                                            const ValueKey('hero-flip-front'),
                                        card2Key:
                                            const ValueKey('hero-flip-visual'),
                                        card3Key:
                                            const ValueKey('hero-flip-back'),
                                      ),
                                      const SizedBox(height: 12),

                                      // Prominent Buy now + Add to Cart action row (or Owned · Practice)
                                      if (heroOwned)
                                        AnimatedTapBounce(
                                          key: const ValueKey(
                                              'normal-hero-owned'),
                                          onTap: () => _openWord(context, hero),
                                          child: Container(
                                            height: 46,
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 18),
                                            decoration: BoxDecoration(
                                              color: kReelWhite,
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                            ),
                                            child: const Center(
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(Icons.play_arrow_rounded,
                                                      size: 18,
                                                      color: kReelBlack),
                                                  SizedBox(width: 6),
                                                  Text(
                                                    'Owned · Practice',
                                                    style: TextStyle(
                                                      color: kReelBlack,
                                                      fontSize: 14,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        )
                                      else
                                        Row(
                                          children: [
                                            Expanded(
                                              child: AnimatedTapBounce(
                                                key: const ValueKey(
                                                    'normal-hero-buy'),
                                                onTap: () {
                                                  AppHaptics.selection();
                                                  storeBuyNow(
                                                      context, heroBagItem);
                                                },
                                                child: Container(
                                                  key: const ValueKey(
                                                      'normal-hero-price-pill'),
                                                  height: 46,
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                      horizontal: 14),
                                                  decoration: BoxDecoration(
                                                    color: kReelWhite,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            999),
                                                    boxShadow: const [
                                                      BoxShadow(
                                                        color:
                                                            Color(0x2E000000),
                                                        blurRadius: 14,
                                                        offset: Offset(0, 5),
                                                      ),
                                                    ],
                                                  ),
                                                  child: Center(
                                                    child: FittedBox(
                                                      fit: BoxFit.scaleDown,
                                                      child: Row(
                                                        mainAxisSize:
                                                            MainAxisSize.min,
                                                        children: [
                                                          NormalSvgIcon(
                                                            svg: svgBuyBag(
                                                                kReelBlack),
                                                            size: 16,
                                                          ),
                                                          const SizedBox(
                                                              width: 6),
                                                          Text(
                                                            'Buy now · $heroPrice',
                                                            maxLines: 1,
                                                            style:
                                                                const TextStyle(
                                                              color: kReelBlack,
                                                              fontSize: 14,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w800,
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: AnimatedTapBounce(
                                                key: const ValueKey(
                                                    'normal-hero-cart'),
                                                onTap: () {
                                                  AppHaptics.selection();
                                                  if (heroInCart) {
                                                    CartBag.instance
                                                        .removeCart(heroId);
                                                  } else {
                                                    storeAddToCart(
                                                        context, heroBagItem);
                                                  }
                                                },
                                                child: Container(
                                                  height: 46,
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                      horizontal: 14),
                                                  decoration: BoxDecoration(
                                                    color: heroInCart
                                                        ? const Color(
                                                            0x337AE582)
                                                        : const Color(
                                                            0x22FFFFFF),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            999),
                                                    border: Border.all(
                                                      color: heroInCart
                                                          ? const Color(
                                                              0xAA7AE582)
                                                          : const Color(
                                                              0x4DFFFFFF),
                                                      width: 1.2,
                                                    ),
                                                  ),
                                                  child: Center(
                                                    child: FittedBox(
                                                      fit: BoxFit.scaleDown,
                                                      child: Row(
                                                        mainAxisSize:
                                                            MainAxisSize.min,
                                                        children: [
                                                          NormalSvgIcon(
                                                            svg: svgCartBag(
                                                              kReelWhite,
                                                              checked:
                                                                  heroInCart,
                                                            ),
                                                            size: 16,
                                                          ),
                                                          const SizedBox(
                                                              width: 6),
                                                          Text(
                                                            heroInCart
                                                                ? 'In Cart'
                                                                : 'Add to Cart',
                                                            maxLines: 1,
                                                            style:
                                                                const TextStyle(
                                                              color: kReelWhite,
                                                              fontSize: 13.5,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w700,
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  ),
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
                            // Live search / filter results when active
                            if (hasFilter) ...[
                              if (filteredEntries.isEmpty)
                                Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: kReelWhite,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          'No words match "${_query.trim().isNotEmpty ? _query.trim() : _filter}"',
                                          style: const TextStyle(
                                            color: kReelMuted,
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                      TextButton(
                                        onPressed: () => setState(() {
                                          _query = '';
                                          _searchCtrl.clear();
                                          _filter = 'All';
                                        }),
                                        child: const Text('Reset'),
                                      ),
                                    ],
                                  ),
                                )
                              else
                                ...filteredEntries.take(6).map((entry) {
                                  final eid = 'word:${entry.word.toLowerCase()}';
                                  final eRaw =
                                      StorePrices.instance.priceFor(eid);
                                  final eOwned = Entitlements.instance
                                      .ownsOrIncluded(eid, price: eRaw);
                                  final eInCart = CartBag.instance.inCart(eid);
                                  final ePic =
                                      normalStoreWordFrontImage(entry.word);
                                  final eOrig =
                                      wordOriginFor(entry.word, entry.root);
                                  final eItem = wordBagItem(
                                    name: entry.word,
                                    root: entry.root,
                                    img: ePic,
                                    price: eRaw,
                                  );
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 10),
                                    child: _FeaturedWordPurchaseCard(
                                      word: entry.word,
                                      subtitle: eOrig.language,
                                      priceLabel: _priceLabel(eid),
                                      imageUrl: ePic,
                                      owned: eOwned,
                                      inCart: eInCart,
                                      onOpen: () => _openWord(context, entry),
                                      onBuy: () {
                                        AppHaptics.selection();
                                        storeBuyNow(context, eItem);
                                      },
                                      onToggleCart: () {
                                        AppHaptics.selection();
                                        if (eInCart) {
                                          CartBag.instance.removeCart(eid);
                                        } else {
                                          storeAddToCart(context, eItem);
                                        }
                                      },
                                    ),
                                  );
                                }),
                              const SizedBox(height: 6),
                            ],

                            // Featured word card with direct Buy + Add to Cart actions
                            _FeaturedWordPurchaseCard(
                              key: const ValueKey('normal-featured-row'),
                              buyKey: const ValueKey('normal-featured-buy'),
                              cartKey: const ValueKey('normal-featured-cart'),
                              word: second.word,
                              subtitle: secondOrigin.language,
                              priceLabel: secondPrice,
                              imageUrl: secondPic,
                              owned: secondOwned,
                              inCart: secondInCart,
                              onOpen: () => _openWord(context, second),
                              onBuy: () {
                                AppHaptics.selection();
                                storeBuyNow(context, secondBagItem);
                              },
                              onToggleCart: () {
                                AppHaptics.selection();
                                if (secondInCart) {
                                  CartBag.instance.removeCart(secondId);
                                } else {
                                  storeAddToCart(context, secondBagItem);
                                }
                              },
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

                            // 2-column crisp white cards row 1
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
  });

  final Color badgeColor;
  final String svg;
  final String tag;
  final String title;
  final String subtitle;
  final String pillLabel;
  final VoidCallback onTap;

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

class _FeaturedWordPurchaseCard extends StatelessWidget {
  const _FeaturedWordPurchaseCard({
    super.key,
    this.buyKey,
    this.cartKey,
    required this.word,
    required this.subtitle,
    required this.priceLabel,
    required this.imageUrl,
    required this.owned,
    required this.inCart,
    required this.onOpen,
    required this.onBuy,
    required this.onToggleCart,
  });

  final Key? buyKey;
  final Key? cartKey;
  final String word;
  final String subtitle;
  final String priceLabel;
  final String imageUrl;
  final bool owned;
  final bool inCart;
  final VoidCallback onOpen;
  final VoidCallback onBuy;
  final VoidCallback onToggleCart;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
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
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onOpen,
            child: Row(
              children: [
                ClipOval(
                  child: SizedBox(
                    width: 44,
                    height: 44,
                    child: StoreNetImage(
                      url: imageUrl,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        word,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: kReelBlack,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: kReelMuted,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  priceLabel,
                  style: const TextStyle(
                    color: kReelBlack,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 6),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: kReelMuted,
                  size: 20,
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          if (owned)
            AnimatedTapBounce(
              onTap: onOpen,
              child: Container(
                height: 38,
                decoration: BoxDecoration(
                  color: kReelBlack,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.play_arrow_rounded,
                          size: 16, color: kReelWhite),
                      SizedBox(width: 4),
                      Text(
                        'Owned · Practice',
                        style: TextStyle(
                          color: kReelWhite,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            Row(
              children: [
                Expanded(
                  child: AnimatedTapBounce(
                    key: buyKey,
                    onTap: onBuy,
                    child: Container(
                      height: 38,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: kReelBlack,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              NormalSvgIcon(
                                svg: svgBuyBag(kReelWhite),
                                size: 14,
                              ),
                              const SizedBox(width: 6),
                              const Text(
                                'Buy',
                                maxLines: 1,
                                style: TextStyle(
                                  color: kReelWhite,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: AnimatedTapBounce(
                    key: cartKey,
                    onTap: onToggleCart,
                    child: Container(
                      height: 38,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: inCart ? const Color(0xFFE6F7EC) : kReelSoftPill,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: inCart
                              ? const Color(0xFF2E9E5B)
                              : const Color(0x22000000),
                        ),
                      ),
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              NormalSvgIcon(
                                svg: svgCartBag(kReelBlack, checked: inCart),
                                size: 14,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                inCart ? 'In Cart' : 'Add to Cart',
                                maxLines: 1,
                                style: const TextStyle(
                                  color: kReelBlack,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
