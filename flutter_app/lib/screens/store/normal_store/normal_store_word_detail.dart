/// Normal-home Store Word & Meaning Detail — combining the previous Store
/// Word Detail styling (Meaning / Listen / Practice tabs, prominent Wishlist
/// heart pill, Discover editorial section) with the Instagram reel's tactile
/// polish, radial-lit terracotta/forest-green palette, animated SVGs, warm
/// editorial Origin & Map card, and floating white pill nav — ZERO video.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../data/app_haptics.dart';
import '../../../data/cart_bag.dart';
import '../cart_pages.dart';
import '../../../data/content.dart';
import '../../../data/word_origin.dart';
import '../../../features/stage_practice/stage_pack.dart';
import '../../poster/poster_kit.dart' show inr;
import '../store_word_page.dart'
    show
        StoreWordFacts,
        StoreWordFlipCard,
        StoreWordLink,
        plainOrigin;
import 'normal_store_svg.dart';
import 'normal_store_theme.dart';

enum _DetailTab { meaning, listen, practice }

class NormalStoreWordDetailScreen extends StatefulWidget {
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

  @override
  State<NormalStoreWordDetailScreen> createState() =>
      _NormalStoreWordDetailScreenState();
}

class _NormalStoreWordDetailScreenState
    extends State<NormalStoreWordDetailScreen> {
  _DetailTab _tab = _DetailTab.meaning;

  int _stageCount() {
    final low = widget.title.toLowerCase();
    for (final w in ContentStore.instance.library) {
      if (w.key == low || w.word.toLowerCase() == low) {
        final pack = StagePack.forWord(w);
        if (pack != null && pack.stages.isNotEmpty) return pack.stages.length;
      }
    }
    return 3;
  }

  String get _cleanAbout {
    final a = widget.about.trim();
    final low = a.toLowerCase();
    if (low.contains('vibrational signature') ||
        low.contains('predates its dictionary')) {
      return '';
    }
    return a;
  }

  (String, String) _tabCopy(int stages) {
    final t = widget.title;
    switch (_tab) {
      case _DetailTab.meaning:
        final head = widget.facts.categorySub.isNotEmpty
            ? widget.facts.categorySub
            : (widget.meaning
                ? 'What $t means'
                : 'Listen and practise stage by stage');
        final body = _cleanAbout.isNotEmpty
            ? _cleanAbout
            : (widget.facts.line.trim().isNotEmpty
                ? widget.facts.line.trim()
                : 'Three stages to listen and practise. Yours to keep forever.');
        return (head, body);
      case _DetailTab.listen:
        return (
          'Hear $t said right',
          '$stages stages included. Open $t in the Player, pick a stage, listen carefully, and feel the natural cadence.',
        );
      case _DetailTab.practice:
        return (
          'Practise $t in the Player',
          'Pick a stage in the Player, tap Practice, say it back and get an instant on-device score with what to fix.',
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final originText = plainOrigin(widget.facts.origin);
    final origin = wordOriginFor(widget.title, originText);
    final frontImg = normalStoreWordFrontImage(
      widget.title,
      fallback: widget.picture,
    );
    final category = wordCategoryFor(widget.title, originText);
    final stages = _stageCount();
    final letters =
        widget.title.replaceAll(RegExp(r'[^A-Za-z]'), '').length;
    final priceText = widget.open
        ? 'Owned'
        : widget.price <= 0
            ? 'Free'
            : inr(widget.price);
    const bgColor = kReelObsidian;
    const bgGradient = kReelObsidianHeroGradient;
    final accentColor = widget.meaning ? kReelGreen : kReelTerracotta;
    final (tabHead, tabBody) = _tabCopy(stages);
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return NormalStoreFilmGuard(
      child: Scaffold(
        key: const ValueKey('normal-store-word-detail'),
        backgroundColor: bgColor,
        body: DecoratedBox(
          decoration: BoxDecoration(gradient: bgGradient),
          child: ListenableBuilder(
            listenable: CartBag.instance,
            builder: (context, _) {
              final wished = CartBag.instance.inWish(widget.itemId);
              final inCart = CartBag.instance.inCart(widget.itemId);

              return Stack(
                children: [
                  CustomScrollView(
                    physics: const BouncingScrollPhysics(),
                    slivers: [
                      SliverToBoxAdapter(
                        child: SafeArea(
                          bottom: false,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(26, 10, 16, 0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // Precision top bar: back + layered telemetry pill + Wishlist heart
                                Row(
                                  children: [
                                    NormalStoreCircleButton(
                                      key: const ValueKey('normal-detail-back'),
                                      icon: Icons.arrow_back_rounded,
                                      dark: true,
                                      semanticLabel: 'Back',
                                      onTap: () => Navigator.of(context).pop(),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 6,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF17181E),
                                          borderRadius:
                                              BorderRadius.circular(999),
                                          border: Border.all(
                                            color: const Color(0x2EFFFFFF),
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            CountryFlagSvg(
                                              key: const ValueKey(
                                                  'detail-top-flag'),
                                              country: origin.country,
                                              width: 19,
                                              height: 13,
                                            ),
                                            const SizedBox(width: 7),
                                            Expanded(
                                              child: Text(
                                                '${origin.language.toUpperCase()} · ${origin.country}',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  color: kReelWhite,
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w700,
                                                  letterSpacing: 0.4,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 7,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: category.accent
                                                    .withValues(alpha: 0.16),
                                                borderRadius:
                                                    BorderRadius.circular(999),
                                              ),
                                              child: Text(
                                                '$stages STAGES',
                                                style: TextStyle(
                                                  color: category.accent,
                                                  fontSize: 9.5,
                                                  fontWeight: FontWeight.w800,
                                                  letterSpacing: 0.5,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Stack(
                                      clipBehavior: Clip.none,
                                      children: [
                                        NormalStoreCircleButton(
                                          key: const ValueKey(
                                              'word-detail-cart-btn'),
                                          icon: Icons.shopping_bag_outlined,
                                          dark: true,
                                          semanticLabel: 'Cart',
                                          onTap: () => Navigator.of(context)
                                              .push(MaterialPageRoute<void>(
                                                  builder: (_) =>
                                                      const CartPage())),
                                          child: NormalSvgIcon(
                                            svg: svgCartBag(
                                              kReelWhite,
                                              checked: CartBag
                                                  .instance.cart.isNotEmpty,
                                            ),
                                            size: 18,
                                          ),
                                        ),
                                        if (CartBag.instance.cart.isNotEmpty)
                                          Positioned(
                                            right: -2,
                                            top: -2,
                                            child: Container(
                                              constraints: const BoxConstraints(
                                                minWidth: 18,
                                                minHeight: 18,
                                              ),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 4),
                                              decoration: const BoxDecoration(
                                                color: kReelWhite,
                                                shape: BoxShape.circle,
                                              ),
                                              child: Center(
                                                child: Text(
                                                  '${CartBag.instance.cart.length}',
                                                  style: const TextStyle(
                                                    color: kReelBlack,
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(width: 8),
                                    AnimatedContainer(
                                      key: const ValueKey('word-wish'),
                                      duration:
                                          const Duration(milliseconds: 220),
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                        color: wished
                                            ? kReelWhite
                                            : const Color(0xFF1A1B22),
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: wished
                                              ? kReelWhite
                                              : const Color(0x38FFFFFF),
                                        ),
                                        boxShadow: wished
                                            ? const [
                                                BoxShadow(
                                                  color: Color(0x26000000),
                                                  blurRadius: 12,
                                                  offset: Offset(0, 4),
                                                ),
                                              ]
                                            : null,
                                      ),
                                      child: Center(
                                        child: AnimatedWishlistHeartSvg(
                                          wished: wished,
                                          size: 20,
                                          activeColor: const Color(0xFFE53935),
                                          inactiveColor: kReelWhite,
                                          burstColor: const Color(0xFFFFD166),
                                          onTap: () {
                                            AppHaptics.selection();
                                            if (wished) {
                                              CartBag.instance
                                                  .removeWishlist(widget.itemId);
                                            } else {
                                              CartBag.instance
                                                  .addWishlist(widget.item());
                                            }
                                          },
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),

                                // Rich editorial header block: micro-category pill + bold Anton title on left, Animated Category SVG medallion on RIGHT
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 3,
                                            ),
                                            decoration: BoxDecoration(
                                              color: category.accent
                                                  .withValues(alpha: 0.14),
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                              border: Border.all(
                                                color: category.accent
                                                    .withValues(alpha: 0.34),
                                              ),
                                            ),
                                            child: Text(
                                              '${category.label.toUpperCase()} · ${originText.isNotEmpty ? originText.toUpperCase() : 'NATURAL ORIGIN'}',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                color: category.accent,
                                                fontSize: 10,
                                                fontWeight: FontWeight.w800,
                                                letterSpacing: 0.9,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          FittedBox(
                                            fit: BoxFit.scaleDown,
                                            alignment: Alignment.centerLeft,
                                            child: Text(
                                              widget.title.toUpperCase(),
                                              maxLines: 1,
                                              style: reelDisplay(
                                                size: 46,
                                                color: kReelWhite,
                                                height: 0.92,
                                                letterSpacing: 0.5,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            'All $stages stages included · $letters letters · Forever',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: Color(0xCCFFFFFF),
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    AnimatedCategorySvg(
                                      key: const ValueKey(
                                          'detail-category-svg'),
                                      word: widget.title,
                                      root: originText,
                                      size: 56,
                                      showLabel: true,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),

                                // Complex engineered telemetry/bento strip directly below header
                                Container(
                                  key: const ValueKey('detail-word-world-box'),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 9,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF15161B),
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(
                                      color: const Color(0x28FFFFFF),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      // Origin flag + capital + coordinates
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                CountryFlagSvg(
                                                  country: origin.country,
                                                  width: 16,
                                                  height: 11,
                                                ),
                                                const SizedBox(width: 6),
                                                Expanded(
                                                  child: Text(
                                                    '${origin.country} · ${origin.capital}',
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      color: kReelWhite,
                                                      fontSize: 12,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              '${origin.lat.abs().toStringAsFixed(1)}°${origin.lat >= 0 ? 'N' : 'S'} · ${origin.lon.abs().toStringAsFixed(1)}°${origin.lon >= 0 ? 'E' : 'W'} · ${origin.language}',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                color: Color(0xA6FFFFFF),
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Container(
                                        width: 1,
                                        height: 30,
                                        margin: const EdgeInsets.symmetric(
                                            horizontal: 8),
                                        color: const Color(0x24FFFFFF),
                                      ),
                                      // Mini country silhouette map reticle
                                      Container(
                                        key: const ValueKey(
                                            'detail-mini-world-map'),
                                        width: 44,
                                        height: 38,
                                        padding: const EdgeInsets.all(4),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF0A0B0F),
                                          borderRadius:
                                              BorderRadius.circular(10),
                                          border: Border.all(
                                            color: const Color(0x24FFFFFF),
                                          ),
                                        ),
                                        child: Center(
                                          child: CountryMapSvg(
                                            country: origin.country,
                                            fill: accentColor,
                                            stroke: kReelWhite,
                                            size: 30,
                                          ),
                                        ),
                                      ),
                                      Container(
                                        width: 1,
                                        height: 30,
                                        margin: const EdgeInsets.symmetric(
                                            horizontal: 8),
                                        color: const Color(0x24FFFFFF),
                                      ),
                                      // Stage & audio spec readout
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.end,
                                        children: [
                                          const Text(
                                            'INCLUDES',
                                            style: TextStyle(
                                              color: Color(0x88FFFFFF),
                                              fontSize: 9,
                                              fontWeight: FontWeight.w700,
                                              letterSpacing: 0.8,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            'All $stages stages',
                                            style: const TextStyle(
                                              color: kReelWhite,
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 12),

                                // Crisp SVG action buttons: Buy now + Add to Cart
                                Row(
                                  children: [
                                    Expanded(
                                      child: AnimatedTapBounce(
                                        key: const ValueKey(
                                            'normal-detail-buy'),
                                        onTap: widget.open
                                            ? widget.onOpenOwned
                                            : widget.onBuy,
                                        child: Container(
                                          height: 52,
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 14),
                                          decoration: BoxDecoration(
                                            color: kReelWhite,
                                            borderRadius:
                                                BorderRadius.circular(999),
                                            boxShadow: const [
                                              BoxShadow(
                                                color: Color(0x22000000),
                                                blurRadius: 14,
                                                offset: Offset(0, 5),
                                              ),
                                            ],
                                          ),
                                          child: Center(
                                            child: FittedBox(
                                              fit: BoxFit.scaleDown,
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  NormalSvgIcon(
                                                    svg: svgBuyBag(kReelBlack),
                                                    size: 19,
                                                  ),
                                                  const SizedBox(width: 7),
                                                  Text(
                                                    widget.open
                                                        ? 'Owned · Practice'
                                                        : 'Buy now · $priceText',
                                                    maxLines: 1,
                                                    style: const TextStyle(
                                                      color: kReelBlack,
                                                      fontSize: 14.5,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    if (!widget.open) ...[
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: AnimatedTapBounce(
                                          key: const ValueKey(
                                              'normal-detail-cart'),
                                          onTap: () {
                                            AppHaptics.selection();
                                            if (inCart) {
                                              CartBag.instance
                                                  .removeCart(widget.itemId);
                                            } else {
                                              widget.onAddToCart();
                                            }
                                          },
                                          child: Container(
                                            height: 52,
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 14),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFF1C1C22),
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                              border: Border.all(
                                                color: const Color(0x38FFFFFF),
                                              ),
                                              boxShadow: const [
                                                BoxShadow(
                                                  color: Color(0x28000000),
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
                                                      svg: svgCartBag(
                                                        kReelWhite,
                                                        checked: inCart,
                                                      ),
                                                      size: 19,
                                                    ),
                                                    const SizedBox(width: 7),
                                                    Text(
                                                      inCart
                                                          ? 'In Cart'
                                                          : 'Add to Cart',
                                                      maxLines: 1,
                                                      style: const TextStyle(
                                                        color: kReelWhite,
                                                        fontSize: 14.5,
                                                        fontWeight:
                                                            FontWeight.w700,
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
                                  ],
                                ),
                                const SizedBox(height: 12),

                                // Meaning / Listen / Practice mode tabs
                                Row(
                                  key: const ValueKey('normal-detail-tabs'),
                                  children: [
                                    _DetailModeTab(
                                      icon: Icons.menu_book_rounded,
                                      label: 'Meaning',
                                      selected: _tab == _DetailTab.meaning,
                                      onTap: () => setState(
                                          () => _tab = _DetailTab.meaning),
                                    ),
                                    const SizedBox(width: 8),
                                    _DetailModeTab(
                                      icon: Icons.graphic_eq_rounded,
                                      label: 'Listen',
                                      selected: _tab == _DetailTab.listen,
                                      onTap: () => setState(
                                          () => _tab = _DetailTab.listen),
                                    ),
                                    const SizedBox(width: 8),
                                    _DetailModeTab(
                                      icon: Icons.self_improvement_rounded,
                                      label: 'Practice',
                                      selected: _tab == _DetailTab.practice,
                                      onTap: () => setState(
                                          () => _tab = _DetailTab.practice),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),

                                // 3-card stacked deck: Card 1 uncropped NOWSSB STORE -> Card 2 word visual -> Card 3 white/black word
                                StoreWordFlipCard(
                                  key: const ValueKey('word-flip'),
                                  word: widget.title,
                                  front: frontImg,
                                  meaning: widget.meaning,
                                  height: 264,
                                  radius: 22,
                                ),
                                const SizedBox(height: 14),

                                // Dynamic tab copy + meta chips
                                AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 220),
                                  child: Column(
                                    key: ValueKey(_tab),
                                    children: [
                                      Text(
                                        tabHead,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          color: kReelWhite,
                                          fontSize: 18,
                                          fontWeight: FontWeight.w800,
                                          height: 1.2,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        tabBody,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          color: Color(0xDCFFFFFF),
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w500,
                                          height: 1.4,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Wrap(
                                  alignment: WrapAlignment.center,
                                  spacing: 14,
                                  runSpacing: 6,
                                  children: [
                                    _MetaInline(
                                      icon: Icons.public_rounded,
                                      text: origin.country,
                                    ),
                                    if (letters > 0)
                                      _MetaInline(
                                        icon: Icons.text_fields_rounded,
                                        text: '$letters letters',
                                      ),
                                    const _MetaInline(
                                      icon: Icons.all_inclusive_rounded,
                                      text: 'Forever',
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),

                                // Two side-by-side pure white stat pills (Price | Stages)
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
                                        label: widget.meaning
                                            ? 'Access'
                                            : 'Includes',
                                        value: widget.meaning
                                            ? 'Forever'
                                            : 'All $stages stages',
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),

                                const SizedBox(height: 22),

                                // Refined Warm Editorial Origin & Map Card
                                NormalStoreOriginMapCard(
                                  origin: origin,
                                  accentColor: accentColor,
                                ),
                                const SizedBox(height: 18),

                                // Editorial "Discover the sound of <Word>" card (harmonized from previous styling)
                                _DiscoverEditorialCard(
                                  title: widget.title,
                                  meaning: widget.meaning,
                                  priceText: priceText,
                                  open: widget.open,
                                  accentColor: accentColor,
                                  onBuy: widget.open
                                      ? widget.onOpenOwned
                                      : widget.onBuy,
                                ),

                                if (widget.facts.related.isNotEmpty) ...[
                                  const SizedBox(height: 18),
                                  Container(
                                    padding: const EdgeInsets.all(18),
                                    decoration: BoxDecoration(
                                      color: kReelWarmCard,
                                      borderRadius: BorderRadius.circular(24),
                                      border: Border.all(
                                          color: kReelWarmBorder),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'RELATED WORDS',
                                          style: reelDisplay(
                                            size: 18,
                                            color: kReelBlack,
                                            height: 1.0,
                                          ),
                                        ),
                                        const SizedBox(height: 10),
                                        Wrap(
                                          spacing: 8,
                                          runSpacing: 8,
                                          children: [
                                            for (final l
                                                in widget.facts.related.take(6))
                                              GestureDetector(
                                                onTap: () =>
                                                    widget.onOpenLink(l),
                                                child: Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 14,
                                                    vertical: 8,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: kReelCanvas,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            999),
                                                    border: Border.all(
                                                        color: kReelWarmBorder),
                                                  ),
                                                  child: Text(
                                                    l.title,
                                                    style: const TextStyle(
                                                      color: kReelBlack,
                                                      fontSize: 13,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],

                                // Generous scroll clearance above floating pill nav bar
                                SizedBox(height: 120 + bottomInset),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),


                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: NormalStoreBottomNav(
                      active: widget.meaning
                          ? NormalStoreTab.meanings
                          : NormalStoreTab.words,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _DetailModeTab extends StatelessWidget {
  const _DetailModeTab({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: () {
          AppHaptics.selection();
          onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: selected ? kReelWhite : const Color(0x24FFFFFF),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? kReelWhite : const Color(0x30FFFFFF),
            ),
            boxShadow: selected
                ? const [
                    BoxShadow(
                      color: Color(0x20000000),
                      blurRadius: 10,
                      offset: Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    icon,
                    size: 15,
                    color: selected ? kReelBlack : kReelWhite,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    label,
                    maxLines: 1,
                    style: TextStyle(
                      color: selected ? kReelBlack : kReelWhite,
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
    );
  }
}

class _MetaInline extends StatelessWidget {
  const _MetaInline({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: kReelWarmCream),
        const SizedBox(width: 5),
        Text(
          text,
          style: const TextStyle(
            color: Color(0xE6FFFFFF),
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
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
            color: Color(0x1C000000),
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

// ── Warm Editorial Origin & Map Card (replaces dark navy map box) ───────────

class NormalStoreOriginMapCard extends StatefulWidget {
  const NormalStoreOriginMapCard({
    super.key,
    required this.origin,
    required this.accentColor,
  });

  final WordOrigin origin;
  final Color accentColor;

  @override
  State<NormalStoreOriginMapCard> createState() =>
      _NormalStoreOriginMapCardState();
}

class _NormalStoreOriginMapCardState extends State<NormalStoreOriginMapCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  Widget _infoRow(IconData icon, String label, String value, String key) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: widget.accentColor.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 16, color: widget.accentColor),
          ),
          const SizedBox(width: 11),
          SizedBox(
            width: 78,
            child: Text(
              label,
              style: const TextStyle(
                color: Color(0xFF7A7369),
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              key: ValueKey(key),
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: kReelBlack,
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                height: 1.25,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.origin;
    return Container(
      key: const ValueKey('word-origin-map'),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      decoration: BoxDecoration(
        color: kReelWarmCard,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: kReelWarmBorder, width: 1.1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x22000000),
            blurRadius: 22,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'ORIGIN & MAP',
                  style: reelDisplay(
                    size: 20,
                    color: kReelBlack,
                    height: 1.0,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: widget.accentColor,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CountryFlagSvg(
                      key: const ValueKey('origin-header-flag'),
                      country: o.country,
                      width: 18,
                      height: 12,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      o.country,
                      style: const TextStyle(
                        color: kReelWhite,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Warm sand & stone vector world map with pulsing beacon
          Container(
            height: 194,
            decoration: BoxDecoration(
              color: const Color(0xFFF1ECE2),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFE3DACB)),
            ),
            clipBehavior: Clip.antiAlias,
            child: LayoutBuilder(
              builder: (context, box) {
                final w = box.maxWidth;
                final h = box.maxHeight;
                final pinX = ((o.lon + 180.0) / 360.0) * w;
                final pinY = ((85.0 - o.lat) / 145.0) * h;
                final estW = (o.country.length * 7.2 + 22).clamp(52.0, 140.0);
                final left = (pinX - estW / 2).clamp(8.0, math.max(8.0, w - estW - 8.0)).toDouble();
                final top = pinY > 40 ? pinY - 34 : pinY + 12;
                return Stack(
                  children: [
                    Positioned.fill(
                      child: AnimatedBuilder(
                        animation: _pulseCtrl,
                        builder: (context, _) {
                          return CustomPaint(
                            painter: _WarmEditorialWorldMapPainter(
                              lat: o.lat,
                              lon: o.lon,
                              country: o.country,
                              accentColor: widget.accentColor,
                              pulse: _pulseCtrl.value,
                            ),
                            child: const SizedBox.expand(),
                          );
                        },
                      ),
                    ),
                    Positioned(
                      left: left,
                      top: top,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: kReelWhite,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: widget.accentColor.withValues(alpha: 0.28),
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x26000000),
                              blurRadius: 8,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Text(
                          o.country,
                          style: const TextStyle(
                            color: kReelBlack,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            height: 1.15,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          // Dedicated Country Map Silhouette SVG + Flag editorial spotlight
          Container(
            key: const ValueKey('origin-country-spotlight'),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF5F1E8),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFE6DEC9)),
            ),
            child: Row(
              children: [
                Container(
                  width: 68,
                  height: 68,
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: kReelWhite,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE6DEC9)),
                  ),
                  child: CountryMapSvg(
                    key: const ValueKey('origin-country-map-svg'),
                    country: o.country,
                    fill: widget.accentColor,
                    stroke: widget.accentColor,
                    size: 56,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CountryFlagSvg(
                            country: o.country,
                            width: 22,
                            height: 15,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              o.country,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: kReelBlack,
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                height: 1.15,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${o.capital} · ${o.language}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: kReelMuted,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${o.lat.abs().toStringAsFixed(1)}°${o.lat >= 0 ? 'N' : 'S'}, ${o.lon.abs().toStringAsFixed(1)}°${o.lon >= 0 ? 'E' : 'W'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: widget.accentColor,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          _infoRow(Icons.category_outlined, 'Category', o.category,
              'origin-category'),
          const Divider(height: 1, color: Color(0xFFECE5DA)),
          Padding(
            key: const ValueKey('origin-country'),
            padding: const EdgeInsets.symmetric(vertical: 9),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: widget.accentColor.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(Icons.public_rounded,
                      size: 15, color: widget.accentColor),
                ),
                const SizedBox(width: 10),
                const SizedBox(
                  width: 78,
                  child: Text(
                    'Country',
                    style: TextStyle(
                      color: kReelMuted,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      CountryFlagSvg(
                        country: o.country,
                        width: 18,
                        height: 12,
                      ),
                      const SizedBox(width: 7),
                      Flexible(
                        child: Text(
                          o.country,
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                            color: kReelBlack,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            height: 1.25,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFFECE5DA)),
          _infoRow(Icons.location_city_rounded, 'Capital', o.capital,
              'origin-capital'),
          const Divider(height: 1, color: Color(0xFFECE5DA)),
          _infoRow(Icons.payments_outlined, 'Currency', o.currency,
              'origin-currency'),
          const Divider(height: 1, color: Color(0xFFECE5DA)),
          _infoRow(Icons.translate_rounded, 'Language', o.language,
              'origin-language'),
        ],
      ),
    );
  }
}

class _DiscoverEditorialCard extends StatelessWidget {
  const _DiscoverEditorialCard({
    required this.title,
    required this.meaning,
    required this.priceText,
    required this.open,
    required this.accentColor,
    required this.onBuy,
  });

  final String title;
  final bool meaning;
  final String priceText;
  final bool open;
  final Color accentColor;
  final VoidCallback onBuy;

  @override
  Widget build(BuildContext context) {
    Widget checkRow(String text) => Padding(
          padding: const EdgeInsets.only(bottom: 9),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 20,
                height: 20,
                margin: const EdgeInsets.only(top: 1),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.check_rounded, size: 13, color: accentColor),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  text,
                  style: const TextStyle(
                    color: Color(0xFF2B2825),
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        );

    return Container(
      key: const ValueKey('normal-detail-discover'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: kReelWarmCard,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: kReelWarmBorder, width: 1.1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1E000000),
            blurRadius: 20,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 12,
                height: 8,
                decoration: BoxDecoration(
                  color: accentColor,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'NATURAL ORIGIN',
                style: TextStyle(
                  color: Color(0xFF7A7369),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.0,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'DISCOVER THE SOUND OF ${title.toUpperCase()}',
            style: reelDisplay(
              size: 26,
              color: kReelBlack,
              height: 1.02,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _DiscoverChip(icon: Icons.sell_outlined, label: priceText),
              const _DiscoverChip(
                  icon: Icons.all_inclusive_rounded, label: 'Owned forever'),
              _DiscoverChip(
                icon: Icons.library_books_outlined,
                label: meaning ? 'Meanings' : 'Words',
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            'Three stages to listen and practise. Pick a stage in the Player, listen, say it back, and NowssB scores your take.',
            style: TextStyle(
              color: Color(0xFF524D47),
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 14),
          checkRow('3 stages, voice only or with music'),
          checkRow('Scored on your phone with what to fix'),
          checkRow('Permanent access — owned words never expire'),
          const SizedBox(height: 10),
          // Harmonized bottom Buy Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: kReelBlack,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: kReelWhite,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        open ? 'Owned forever' : '$priceText · forever',
                        style: const TextStyle(
                          color: Color(0xB8FFFFFF),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                AnimatedTapBounce(
                  onTap: onBuy,
                  child: Container(
                    height: 44,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: kReelWhite,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Center(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          NormalSvgIcon(
                            svg: svgBuyBag(kReelBlack),
                            size: 16,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            open ? 'Owned · Practice' : 'Buy now',
                            style: const TextStyle(
                              color: kReelBlack,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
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
        ],
      ),
    );
  }
}

class _DiscoverChip extends StatelessWidget {
  const _DiscoverChip({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF0EAE0),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: const Color(0xFF4F4942)),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF2B2825),
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Warm Editorial Vector World Map Painter ─────────────────────────────────

const List<(String, List<double>)> _kWarmContinents = [
  (
    'north_america',
    [-168, 66, -160, 71, -140, 70, -125, 70, -110, 68, -95, 70, -85, 73, -80, 73, -70, 68, -62, 60, -56, 52, -64, 47, -70, 43, -74, 40, -76, 35, -81, 31, -80, 25, -84, 30, -90, 29, -94, 29, -97, 26, -97, 22, -94, 18, -91, 14, -87, 13, -83, 9, -79, 9, -81, 8, -83, 10, -86, 12, -92, 15, -96, 16, -101, 17, -105, 20, -106, 23, -110, 24, -112, 27, -114, 30, -117, 32, -120, 34, -122, 37, -124, 40, -124, 43, -124, 48, -127, 51, -131, 54, -135, 57, -140, 60, -148, 60, -153, 58, -158, 56, -162, 55, -165, 60, -166, 64]
  ),
  (
    'greenland',
    [-68, 76, -60, 75, -50, 72, -42, 68, -44, 60, -48, 61, -52, 65, -55, 68, -60, 72, -68, 76]
  ),
  (
    'south_america',
    [-79, 9, -77, 8, -72, 12, -68, 11, -62, 10, -60, 8, -56, 6, -52, 4, -50, 0, -44, -2, -40, -3, -35, -5, -35, -8, -38, -13, -39, -17, -41, -22, -43, -23, -48, -26, -52, -32, -56, -35, -58, -38, -62, -40, -63, -42, -65, -45, -66, -50, -68, -52, -68, -55, -71, -53, -73, -50, -74, -46, -74, -42, -73, -37, -72, -32, -71, -28, -70, -20, -72, -16, -76, -14, -78, -8, -80, -4, -80, 0, -79, 3, -77, 7]
  ),
  (
    'africa',
    [-6, 35, 0, 36, 10, 37, 11, 33, 20, 32, 25, 32, 30, 31, 32, 31, 34, 28, 35, 24, 37, 20, 39, 15, 43, 12, 48, 11, 51, 12, 48, 5, 43, 0, 41, -2, 40, -6, 39, -10, 36, -15, 35, -20, 33, -26, 30, -31, 27, -34, 20, -35, 18, -33, 15, -27, 14, -22, 12, -17, 12, -12, 13, -8, 9, -2, 9, 4, 6, 4, 3, 6, -2, 5, -5, 5, -8, 4, -13, 8, -16, 12, -17, 15, -16, 21, -13, 24, -16, 28]
  ),
  (
    'europe',
    [-9, 37, -9, 42, -8, 43, -2, 43, -1, 46, -4, 48, -1, 49, 2, 51, 4, 52, 7, 53, 8, 54, 8, 57, 10, 58, 12, 56, 13, 55, 16, 56, 19, 55, 21, 56, 24, 58, 22, 60, 21, 62, 25, 65, 24, 66, 26, 69, 28, 71, 26, 71, 22, 70, 18, 69, 15, 68, 12, 65, 10, 64, 7, 62, 5, 60, 5, 59, 8, 58, 6, 58, 5, 60, 6, 62, 10, 64, 12, 66, 14, 68, 17, 69, 20, 70, 25, 71, 29, 70, 31, 70, 40, 68, 44, 66, 50, 67, 56, 68, 60, 70, 66, 72, 70, 72, 70, 68, 66, 68, 60, 66, 60, 62, 55, 60, 50, 58, 48, 55, 44, 50, 40, 46, 38, 44, 36, 42, 32, 40, 28, 38, 26, 38, 24, 36, 22, 36, 20, 37, 14, 38, 12, 40, 8, 38, 3, 36, 0, 37, -5, 36]
  ),
  (
    'asia',
    [27, 36, 30, 40, 36, 42, 40, 43, 44, 40, 48, 38, 50, 30, 48, 28, 44, 26, 40, 24, 36, 28, 34, 31, 35, 33, 36, 36, 40, 38, 44, 40, 48, 42, 52, 43, 56, 44, 60, 44, 62, 40, 60, 36, 56, 27, 52, 25, 48, 30, 52, 27, 57, 25, 58, 22, 62, 22, 66, 25, 68, 23, 70, 21, 72, 20, 73, 16, 76, 10, 77, 8, 80, 6, 80, 10, 82, 14, 85, 20, 87, 21, 89, 22, 92, 21, 92, 18, 94, 16, 96, 16, 98, 10, 98, 8, 100, 13, 102, 12, 104, 10, 105, 9, 106, 11, 107, 14, 109, 16, 109, 20, 106, 21, 108, 19, 109, 21, 112, 22, 114, 23, 118, 24, 120, 28, 122, 31, 122, 34, 120, 37, 122, 39, 124, 40, 126, 37, 128, 35, 129, 37, 128, 40, 130, 42, 132, 43, 135, 44, 138, 46, 140, 48, 142, 50, 142, 54, 138, 54, 135, 52, 135, 48, 140, 46, 135, 44, 132, 43, 131, 46, 135, 48, 138, 52, 141, 54, 140, 58, 142, 59, 150, 59, 156, 60, 160, 60, 163, 62, 170, 66, 180, 68, 180, 70, 170, 70, 160, 72, 150, 72, 140, 74, 130, 73, 120, 74, 110, 76, 100, 77, 90, 76, 80, 73, 70, 72, 66, 72, 60, 70, 55, 68, 50, 67, 44, 66, 40, 68, 36, 64, 34, 60, 30, 56, 27, 50, 28, 44, 38, 40, 36, 36, 36, 32, 40, 27, 36]
  ),
  (
    'japan',
    [130, 31, 131, 33, 133, 34, 135, 34, 136, 35, 138, 35, 140, 36, 141, 38, 142, 40, 141, 41, 140, 38, 139, 37, 137, 36, 136, 36, 134, 35, 132, 34, 131, 32]
  ),
  (
    'japan',
    [141, 42, 143, 42, 145, 43, 145, 44, 143, 45, 142, 45, 141, 43]
  ),
  (
    'uk',
    [-5, 50, -3, 50.5, 1, 51, 1.5, 52.5, 0, 53.5, -1, 54.5, -2, 56, -3, 58.5, -5, 58.5, -6, 57, -5, 56, -4.5, 55, -3, 54, -3.5, 53, -4.5, 52, -5, 51]
  ),
  (
    'uk',
    [-10, 51.5, -6, 52, -6, 54, -7, 55.3, -8.5, 55, -10, 54, -10, 52]
  ),
  (
    'australia',
    [114, -22, 113, -26, 115, -32, 118, -34, 122, -34, 126, -32, 130, -32, 134, -33, 136, -35, 138, -35, 140, -38, 144, -38, 147, -38, 150, -37, 151, -34, 153, -30, 153, -27, 151, -24, 146, -19, 145, -15, 143, -12, 142, -11, 140, -17, 136, -12, 132, -12, 130, -14, 128, -14, 125, -14, 122, -18, 118, -20]
  ),
  (
    'africa',
    [49, -12, 50, -15, 48, -20, 47, -25, 45, -25, 44, -22, 44, -18, 47, -14]
  ),
  (
    'new_zealand',
    [173, -35, 175, -37, 178, -38, 178, -40, 176, -41, 175, -39]
  ),
  (
    'new_zealand',
    [167, -46, 170, -44, 172, -43, 174, -41, 172, -41, 170, -43, 168, -44, 166, -46]
  ),
  (
    'se_asia',
    [96, 5, 100, 2, 104, -3, 106, -6, 110, -7, 114, -8, 116, -9, 114, -8, 110, -6, 106, -5, 102, -2, 98, 3]
  ),
  (
    'se_asia',
    [109, 2, 114, 4, 117, 6, 119, 5, 117, 1, 114, -2, 110, -3, 109, 0]
  ),
];

class _WarmEditorialWorldMapPainter extends CustomPainter {
  const _WarmEditorialWorldMapPainter({
    required this.lat,
    required this.lon,
    required this.country,
    required this.accentColor,
    required this.pulse,
  });

  final double lat;
  final double lon;
  final String country;
  final Color accentColor;
  final double pulse;

  Offset _project(double lonDeg, double latDeg, Size size) {
    final x = ((lonDeg + 180.0) / 360.0) * size.width;
    final y = ((85.0 - latDeg) / 145.0) * size.height;
    return Offset(x, y);
  }

  bool _isHighlighted(String regionId) {
    final c = country.toLowerCase();
    if (c.contains('japan') && regionId == 'japan') return true;
    if ((c.contains('kingdom') || c.contains('england') || c.contains('britain')) &&
        regionId == 'uk') {
      return true;
    }
    if (c.contains('australia') && regionId == 'australia') return true;
    if (c.contains('zealand') && regionId == 'new_zealand') return true;
    return false;
  }

  @override
  void paint(Canvas canvas, Size size) {
    // Warm sand ocean gradient
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFF6F2EA), Color(0xFFECE5D8)],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, bgPaint);

    // Subtle warm graticule grid
    final gridPaint = Paint()
      ..color = const Color(0xFFDFD6C7)
      ..strokeWidth = 0.7;
    for (int i = 1; i < 6; i++) {
      final y = size.height * i / 6;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    for (int i = 1; i < 10; i++) {
      final x = size.width * i / 10;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }

    // Continents in warm muted stone; highlighted country in accent tint
    final landFill = Paint()..color = const Color(0xFFD5CCC0);
    final landStroke = Paint()
      ..color = const Color(0xFFBBAE9E)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9
      ..strokeJoin = StrokeJoin.round;
    final hiFill = Paint()..color = accentColor.withValues(alpha: 0.78);
    final hiStroke = Paint()
      ..color = accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeJoin = StrokeJoin.round;

    for (final (regionId, poly) in _kWarmContinents) {
      final path = Path();
      for (int i = 0; i + 1 < poly.length; i += 2) {
        final pt = _project(poly[i], poly[i + 1], size);
        if (i == 0) {
          path.moveTo(pt.dx, pt.dy);
        } else {
          path.lineTo(pt.dx, pt.dy);
        }
      }
      path.close();
      final hi = _isHighlighted(regionId);
      canvas.drawPath(path, hi ? hiFill : landFill);
      canvas.drawPath(path, hi ? hiStroke : landStroke);
    }

    // Target pin coordinates
    final pin = _project(lon, lat, size);

    // Soft radial warmth around origin
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          accentColor.withValues(alpha: 0.28),
          accentColor.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromCircle(center: pin, radius: 34));
    canvas.drawCircle(pin, 34, glowPaint);

    // Animated pulsing beacon ring
    final ringR = 8 + pulse * 18;
    final ringAlpha = (1.0 - pulse).clamp(0.0, 1.0) * 0.55;
    canvas.drawCircle(
      pin,
      ringR,
      Paint()
        ..color = accentColor.withValues(alpha: ringAlpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    // Secondary soft inner halo + crisp pin dot
    canvas.drawCircle(
      pin,
      7.5,
      Paint()..color = accentColor.withValues(alpha: 0.25),
    );
    canvas.drawCircle(
      pin,
      4.5,
      Paint()..color = accentColor,
    );
    canvas.drawCircle(
      pin,
      2.0,
      Paint()..color = kReelWhite,
    );


  }

  @override
  bool shouldRepaint(_WarmEditorialWorldMapPainter old) =>
      old.lat != lat ||
      old.lon != lon ||
      old.country != country ||
      old.accentColor != accentColor ||
      old.pulse != pulse;
}
