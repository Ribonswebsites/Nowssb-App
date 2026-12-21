/// Normal-home Cart, Wishlist, and Checkout — exact dot-to-dot match to
/// Instagram reel DhK882ltxsf (Frame 3 / scene_11_029.75s.jpg):
///   · Solid off-white (#F4F4F2) background, ZERO video.
///   · 2-column alternating terracotta (#A84C21) & forest green (#17402D)
///     cards for saved/cart items.
///   · Deep forest green (#17402D) notched ticket summary card at the bottom
///     with semicircular side cutouts, dashed divider, giant white total price,
///     and full-width pure white pill CTA button ('Checkout' / 'Buy now').
///   · Floating white pill bottom navigation bar.
library;

import 'package:flutter/material.dart';

import '../../../data/app_haptics.dart';
import '../../../data/cart_bag.dart';
import '../../../data/word_origin.dart';
import '../../../data/entitlements.dart';
import '../../../data/store_prices.dart';
import '../cart_pages.dart';
import '../store_art.dart';
import '../store_word_page.dart' show storeWordFrontPicture, storeWordPicture;
import '../word_atelier.dart';
import 'normal_store_theme.dart';

// ── Normal Cart Page ────────────────────────────────────────────────────────
class NormalCartPage extends StatelessWidget {
  const NormalCartPage({super.key});

  @override
  Widget build(BuildContext context) {
    return NormalStoreFilmGuard(
      child: Scaffold(
        key: const ValueKey('normal-cart-page'),
        backgroundColor: kReelCanvas,
        body: ListenableBuilder(
          listenable: Listenable.merge([
            CartBag.instance,
            Entitlements.instance,
            StorePrices.instance,
          ]),
          builder: (context, _) {
            final items = CartBag.instance.cart;
            final totalLabel = checkoutTotalLabel(items);

            return Stack(
              children: [
                CustomScrollView(
                  physics: const BouncingScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(
                      child: SafeArea(
                        bottom: false,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                          child: Row(
                            children: [
                              NormalStoreCircleButton(
                                icon: Icons.arrow_back_rounded,
                                semanticLabel: 'Back',
                                onTap: () => Navigator.of(context).pop(),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'YOUR CART',
                                  textAlign: TextAlign.center,
                                  style: reelDisplay(
                                    size: 24,
                                    color: kReelBlack,
                                    height: 1.0,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 52),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (items.isEmpty)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                          child: _BagEmptyState(
                            icon: Icons.shopping_bag_outlined,
                            title: 'Your cart is empty',
                            body:
                                'Add words, meanings, or ebooks to build your collection.',
                            cta: 'Browse Word Store',
                            onTap: () => Navigator.of(context).pushReplacement(
                              MaterialPageRoute<void>(
                                  builder: (_) => const WordAtelierScreen()),
                            ),
                          ),
                        ),
                      )
                    else ...[
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        sliver: SliverGrid(
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            mainAxisExtent: 256,
                          ),
                          delegate: SliverChildBuilderDelegate(
                            (context, i) {
                              final it = items[i];
                              final pic = it.image.isNotEmpty
                                  ? it.image
                                  : storeWordFrontPicture(
                                      it.title,
                                      storeWordPicture(
                                          it.title, kNowssbStoreMark),
                                    );
                              final priceText = checkoutPriceLabel(it);
                              final owned = checkoutLineOpen(it);
                              final wished = CartBag.instance.inWish(it.id);
                              return NormalStoreGridCard(
                                word: it.title,
                                subtitle: it.kind,
                                priceLabel: priceText,
                                frontImage: pic,
                                backgroundColor: kReelCardBlack,
                                country: wordOriginFor(it.title, '').country,
                                showFlagStripe: !it.id.startsWith('ebook:'),
                                meaning: it.id.startsWith('meaning:'),
                                cutout: false,
                                wished: wished,
                                inCart: true,
                                owned: owned,
                                secondaryIcon: Icons.delete_outline_rounded,
                                centerLabel: it.id.startsWith('meaning:')
                                    ? 'Forever'
                                    : it.id.startsWith('ebook:')
                                        ? 'eBook'
                                        : 'All 3 stages',
                                onOpen: () {},
                                onToggleWish: () {
                                  AppHaptics.selection();
                                  if (wished) {
                                    CartBag.instance.removeWishlist(it.id);
                                  } else {
                                    CartBag.instance.addWishlist(it);
                                  }
                                },
                                onSecondaryAction: () {
                                  AppHaptics.selection();
                                  CartBag.instance.removeCart(it.id);
                                },
                                onPrimaryAction: () {
                                  AppHaptics.selection();
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) =>
                                          CheckoutPage(items: [it]),
                                    ),
                                  );
                                },
                              );
                            },
                            childCount: items.length,
                          ),
                        ),
                      ),
                      // Deep forest green notched ticket summary card
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                          child: NormalStoreNotchedTicket(
                            title: 'Cart total',
                            subtitle:
                                '${items.length} ${items.length == 1 ? 'item' : 'items'}, permanent access',
                            priceLabel: totalLabel,
                            ctaLabel: 'Checkout',
                            ctaIcon: Icons.card_giftcard_rounded,
                            onCta: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                  builder: (_) => const CheckoutPage()),
                            ),
                          ),
                        ),
                      ),
                    ],
                    const SliverToBoxAdapter(child: SizedBox(height: 100)),
                  ],
                ),
                const Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: NormalStoreBottomNav(active: NormalStoreTab.cart),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

// ── Normal Wishlist Page ────────────────────────────────────────────────────
class NormalWishlistPage extends StatelessWidget {
  const NormalWishlistPage({super.key});

  @override
  Widget build(BuildContext context) {
    return NormalStoreFilmGuard(
      child: Scaffold(
        key: const ValueKey('normal-wishlist-page'),
        backgroundColor: kReelCanvas,
        body: ListenableBuilder(
          listenable: Listenable.merge([
            CartBag.instance,
            Entitlements.instance,
            StorePrices.instance,
          ]),
          builder: (context, _) {
            final items = CartBag.instance.wishlist;

            return Stack(
              children: [
                CustomScrollView(
                  physics: const BouncingScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(
                      child: SafeArea(
                        bottom: false,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                          child: Row(
                            children: [
                              NormalStoreCircleButton(
                                icon: Icons.arrow_back_rounded,
                                semanticLabel: 'Back',
                                onTap: () => Navigator.of(context).pop(),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'WISHLIST',
                                  textAlign: TextAlign.center,
                                  style: reelDisplay(
                                    size: 24,
                                    color: kReelBlack,
                                    height: 1.0,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 52),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (items.isEmpty)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                          child: _BagEmptyState(
                            icon: Icons.favorite_border_rounded,
                            title: 'Nothing saved yet',
                            body:
                                'Tap the heart on any word, meaning, or ebook to keep it here.',
                            cta: 'Browse Word Store',
                            onTap: () => Navigator.of(context).pushReplacement(
                              MaterialPageRoute<void>(
                                  builder: (_) => const WordAtelierScreen()),
                            ),
                          ),
                        ),
                      )
                    else ...[
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        sliver: SliverGrid(
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            mainAxisExtent: 256,
                          ),
                          delegate: SliverChildBuilderDelegate(
                            (context, i) {
                              final it = items[i];
                              final pic = it.image.isNotEmpty
                                  ? it.image
                                  : storeWordFrontPicture(
                                      it.title,
                                      storeWordPicture(
                                          it.title, kNowssbStoreMark),
                                    );
                              final priceText = checkoutPriceLabel(it);
                              final owned = checkoutLineOpen(it);
                              final inCart = CartBag.instance.inCart(it.id);
                              return NormalStoreGridCard(
                                word: it.title,
                                subtitle: it.kind,
                                priceLabel: priceText,
                                frontImage: pic,
                                backgroundColor: kReelCardBlack,
                                country: wordOriginFor(it.title, '').country,
                                showFlagStripe: !it.id.startsWith('ebook:'),
                                meaning: it.id.startsWith('meaning:'),
                                cutout: false,
                                wished: true,
                                inCart: inCart,
                                owned: owned,
                                secondaryIcon: Icons.delete_outline_rounded,
                                onOpen: () {},
                                onToggleWish: () {
                                  AppHaptics.selection();
                                  CartBag.instance.removeWishlist(it.id);
                                },
                                onSecondaryAction: () {
                                  AppHaptics.selection();
                                  CartBag.instance.removeWishlist(it.id);
                                },
                                onPrimaryAction: () {
                                  AppHaptics.selection();
                                  if (!inCart) {
                                    CartBag.instance.addCart(it);
                                  }
                                },
                              );
                            },
                            childCount: items.length,
                          ),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                          child: NormalStoreNotchedTicket(
                            title: 'Saved collection',
                            subtitle:
                                '${items.length} saved ${items.length == 1 ? 'item' : 'items'}',
                            priceLabel: checkoutTotalLabel(items),
                            ctaLabel: 'Move All to Cart',
                            ctaIcon: Icons.shopping_bag_outlined,
                            onCta: () {
                              AppHaptics.selection();
                              for (final it in items) {
                                CartBag.instance.addCart(it);
                              }
                              Navigator.of(context).pushReplacement(
                                MaterialPageRoute<void>(
                                    builder: (_) => const CartPage()),
                              );
                            },
                          ),
                        ),
                      ),
                    ],
                    const SliverToBoxAdapter(child: SizedBox(height: 100)),
                  ],
                ),
                const Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: NormalStoreBottomNav(active: NormalStoreTab.wishlist),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _BagEmptyState extends StatelessWidget {
  const _BagEmptyState({
    required this.icon,
    required this.title,
    required this.body,
    required this.cta,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String body;
  final String cta;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: kReelWhite,
        borderRadius: BorderRadius.circular(26),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0E000000),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              color: kReelGreen,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: kReelWhite, size: 26),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: reelDisplay(size: 22, color: kReelBlack, height: 1.05),
          ),
          const SizedBox(height: 6),
          Text(
            body,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: kReelMuted,
              fontSize: 13.5,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 18),
          GestureDetector(
            onTap: onTap,
            child: Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 26),
              decoration: BoxDecoration(
                color: kReelBlack,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    cta,
                    style: const TextStyle(
                      color: kReelWhite,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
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
