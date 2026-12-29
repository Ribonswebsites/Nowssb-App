/// Normal #2 — Ultra Simple Cart and Wishlist: light page, bold title,
/// plain rows with rounded pictures, pill buttons.
library;

import 'package:nowssb/widgets/nowssb_icon.dart';
import 'package:flutter/material.dart';

import '../../data/cart_bag.dart';
import '../../data/settings.dart';
import '../../theme/grove.dart';
import '../../data/entitlements.dart';
import '../../data/store_prices.dart';
import '../poster/poster_kit.dart' show inr;
import '../store/cart_pages.dart' show CheckoutPage, checkoutTotalLabel;
import 'ultra_kit.dart';

class UltraCartPage extends StatelessWidget {
  const UltraCartPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const ValueKey('ultra-cart-page'),
      backgroundColor: groveOn ? const Color(0xFFF7F6F2) : U.bg,
      body: Stack(
        children: [
          if (groveOn) const Positioned.fill(child: SculptTreeBackdrop()),
          if (groveOn) const Positioned.fill(child: GroveCornerFoliage()),
          SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: Listenable.merge(
              [CartBag.instance, Entitlements.instance, StorePrices.instance]),
          builder: (context, _) {
            final items = CartBag.instance.cart;
            return Column(
              children: [
                UTopBar(
                  title: 'Cart',
                  onBack: () => Navigator.of(context).maybePop(),
                ),
                Expanded(
                  child: items.isEmpty
                      ? _Empty(
                          icon: Icons.shopping_bag_outlined,
                          title: 'Your cart is empty',
                          body: 'Add a word, meaning or eBook from the Store.',
                          action: 'Back to Store',
                          onAction: () => Navigator.of(context).maybePop(),
                        )
                      : ListView(
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                          children: [
                            for (final it in items)
                              URow(
                                title: it.title,
                                subtitle:
                                    '${it.subtitle} · ${it.price <= 0 ? 'Free' : inr(it.price)}',
                                image: it.image,
                                word: it.title,
                                trailing: URoundIcon(
                                  icon: Icons.close_rounded,
                                  tooltip: 'Remove',
                                  onTap: () => CartBag.instance.removeCart(it.id),
                                ),
                              ),
                            const SizedBox(height: 12),
                            Container(height: 1, color: U.line),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Expanded(
                                  child: Text('Total',
                                      style: uText(15, FontWeight.w600, color: U.muted)),
                                ),
                                Text(checkoutTotalLabel(items),
                                    style: uText(20, FontWeight.w700)),
                              ],
                            ),
                          ],
                        ),
                ),
                if (items.isNotEmpty)
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                        20, 8, 20, 16 + MediaQuery.paddingOf(context).bottom),
                    child: SizedBox(
                      width: double.infinity,
                      child: _BlackPill(
                        label: 'Checkout',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(builder: (_) => const CheckoutPage()),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
          ),
        ],
      ),
    );
  }
}

class UltraWishlistPage extends StatelessWidget {
  const UltraWishlistPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const ValueKey('ultra-wishlist-page'),
      backgroundColor: groveOn ? const Color(0xFFF7F6F2) : U.bg,
      body: Stack(
        children: [
          if (groveOn) const Positioned.fill(child: SculptTreeBackdrop()),
          if (groveOn) const Positioned.fill(child: GroveCornerFoliage()),
          SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: CartBag.instance,
          builder: (context, _) {
            final items = CartBag.instance.wishlist;
            return Column(
              children: [
                UTopBar(
                  title: 'Wishlist',
                  onBack: () => Navigator.of(context).maybePop(),
                ),
                Expanded(
                  child: items.isEmpty
                      ? _Empty(
                          icon: Icons.favorite_border_rounded,
                          title: 'Nothing saved yet',
                          body: 'Tap the heart on a word to save it here.',
                          action: 'Back to Store',
                          onAction: () => Navigator.of(context).maybePop(),
                        )
                      : ListView(
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                          children: [
                            for (final it in items)
                              URow(
                                title: it.title,
                                subtitle:
                                    '${it.subtitle} · ${it.price <= 0 ? 'Free' : inr(it.price)}',
                                image: it.image,
                                word: it.title,
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    GestureDetector(
                                      onTap: () => CartBag.instance.moveWishToCart(it.id),
                                      child: Container(
                                        height: 34,
                                        padding: const EdgeInsets.symmetric(horizontal: 12),
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          color: U.chipInk,
                                          borderRadius: BorderRadius.circular(17),
                                        ),
                                        child: Text('Add to Cart',
                                            style: uText(12, FontWeight.w700,
                                                color: Colors.white)),
                                      ),
                                    ),
                                    URoundIcon(
                                      icon: Icons.close_rounded,
                                      tooltip: 'Remove',
                                      onTap: () => CartBag.instance.removeWishlist(it.id),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                ),
              ],
            );
          },
        ),
          ),
        ],
      ),
    );
  }
}

class _BlackPill extends StatelessWidget {
  const _BlackPill({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: 54,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: groveOn ? kGroveSage : U.chipInk,
          borderRadius: BorderRadius.circular(27),
        ),
        child: Text(label,
            style: uText(15.5, FontWeight.w700, color: Colors.white)),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({
    required this.icon,
    required this.title,
    required this.body,
    required this.action,
    required this.onAction,
  });
  final IconData icon;
  final String title;
  final String body;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(color: U.chip, shape: BoxShape.circle),
              child: IconlyIcon(icon, size: 30, color: U.ink),
            ),
            const SizedBox(height: 16),
            Text(title, style: uText(18, FontWeight.w700)),
            const SizedBox(height: 6),
            Text(body,
                textAlign: TextAlign.center,
                style: uText(13.5, FontWeight.w500, color: U.muted)),
            const SizedBox(height: 18),
            _BlackPill(label: action, onTap: onAction),
          ],
        ),
      ),
    );
  }
}
