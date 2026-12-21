/// Full Cart, Wishlist and Checkout pages opened from the Store bag sheets.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/billing_config.dart';
import '../../data/cart_bag.dart';
import '../../data/entitlements.dart';
import '../../data/store_prices.dart';
import '../../theme/tokens.dart';
import '../../widgets/cart_add_animation.dart';
import '../../widgets/page_shell.dart';
import '../../features/economy/money.dart';
import '../../features/programs/store_extras.dart';
import '../nwsb_sign_in_sheet.dart';
import '../subscription.dart';
import 'bag_ui.dart';
import 'store_routes.dart';
import 'store_select_sheet.dart';
import 'normal_store/normal_store_bag.dart';
import 'normal_store/normal_store_theme.dart';
import '../../admin/template/editable.dart';

String _money(num value) {
  if (value <= 0) return 'Included';
  return FxBook.instance.formatPrice(value);
}

class CartPage extends StatelessWidget {
  const CartPage({super.key});

  @override
  Widget build(BuildContext context) {
    if (isNormalStore(context)) return const NormalCartPage();
    return _BagScaffold(
      title: 'Cart',
      eyebrow: 'NowssB Store',
      child: ListenableBuilder(
        listenable: Listenable.merge([CartBag.instance, Entitlements.instance]),
        builder: (context, _) {
          final bag = CartBag.instance;
          if (bag.cart.isEmpty) {
            return _PageEmpty(
              title: 'Nothing in the bag',
              body: 'Add a word, meaning or ebook from the Store.',
              action: 'Back to Store',
              onAction: () => Navigator.of(context).pop(),
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
            children: [
              for (final it in bag.cart) _CartTile(item: it),
              const SizedBox(height: 12),
              _TotalRow(label: 'Subtotal', value: _money(_payable(bag.cart))),
              const SizedBox(height: 16),
              _GoldBtn(
                label: 'Checkout on Google Play',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const CheckoutPage()),
                ),
              ),
              const _PurchasesBlock(),
            ],
          );
        },
      ),
    );
  }
}

class WishlistPage extends StatelessWidget {
  const WishlistPage({super.key});

  @override
  Widget build(BuildContext context) {
    if (isNormalStore(context)) return const NormalWishlistPage();
    return _BagScaffold(
      title: 'Wishlist',
      eyebrow: 'NowssB Store',
      child: ListenableBuilder(
        listenable: CartBag.instance,
        builder: (context, _) {
          final bag = CartBag.instance;
          if (bag.wishlist.isEmpty) {
            return _PageEmpty(
              title: 'Nothing saved',
              body: 'Tap the heart on a word, meaning or ebook.',
              action: 'Back to Store',
              onAction: () => Navigator.of(context).pop(),
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
            children: [for (final it in bag.wishlist) _WishTile(item: it)],
          );
        },
      ),
    );
  }
}

/// The cart total as the checkout shows it (main's chip-inr money logic):
/// what's still payable, or 'Included' when nothing is.
/// Whole rupees on the door (₹99, not ₹99.00; paise kept when real).
String checkoutTotalLabel(List<BagItem> items) => _wholeMoney(_payable(items));

String _wholeMoney(num value) => value <= 0 ? 'Included' : FxBook.instance.formatPrice(value, whole: true);

/// True when [it] needs no payment (free, owned or in the plan).
bool checkoutLineOpen(BagItem it) {
  final price = StorePrices.instance.priceFor(it.id, shown: it.price);
  return price <= 0 || Entitlements.instance.ownsOrIncluded(it.id, price: price);
}

/// One line's price, 'Free' when it costs nothing.
String checkoutPriceLabel(BagItem it) {
  final price = StorePrices.instance.priceFor(it.id, shown: it.price);
  return price <= 0 ? 'Free' : _wholeMoney(price);
}

/// 'Free' / 'Owned' / 'In your plan' for an open line, else null.
String? checkoutLineStatus(BagItem it) {
  if (!checkoutLineOpen(it)) return null;
  if (StorePrices.instance.priceFor(it.id, shown: it.price) <= 0) return 'Free';
  return Entitlements.instance.ownsItem(it.id) ? 'Owned' : 'In your plan';
}

/// What the cart still costs: items not owned and not included in a plan.
num _payable(List<BagItem> items) {
  final e = Entitlements.instance;
  num total = 0;
  for (final it in items) {
    final price = StorePrices.instance.priceFor(it.id, shown: it.price);
    if (price <= 0 || e.ownsOrIncluded(it.id, price: price)) continue;
    total += price;
  }
  return total;
}

/// Checkout for digital items: every word, meaning, Signature piece and
/// ebook is bought on Google Play, one purchase per item (or ten words as a
/// bundle). There is no address, no card form and no order on the phone —
/// an item is yours when the server has confirmed the Play purchase and
/// written it to your account (users/{uid}/owned).
class CheckoutPage extends StatefulWidget {
  const CheckoutPage({super.key, this.items});

  /// Buy just these (an "Unlock" button); null = the whole cart.
  final List<BagItem>? items;

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  String? _message;

  List<BagItem> get _items => widget.items ?? CartBag.instance.cart;

  bool _open(BagItem it) {
    final price = StorePrices.instance.priceFor(it.id, shown: it.price);
    return price <= 0 || Entitlements.instance.ownsOrIncluded(it.id, price: price);
  }

  String _priceLabel(BagItem it) {
    final price = StorePrices.instance.priceFor(it.id, shown: it.price);
    return price <= 0 ? 'Free' : _money(price);
  }

  /// Cart lines for the server checkout: {id, kind, title, price, qty}.
  List<Map<String, dynamic>> _lines(List<BagItem> toBuy) => [
        for (final it in toBuy)
          {
            'id': it.id,
            'kind': contentKindOfItem(it.id) ?? it.kind.toLowerCase(),
            'title': it.title,
            'price': StorePrices.instance.priceFor(it.id, shown: it.price),
            'qty': 1,
          },
      ];

  void _paid(List<BagItem> bought, Map<String, dynamic> result) {
    // Owned at once in the list, detail and cart (no re-buy) while the
    // server writes users/{uid}/owned.
    Entitlements.instance.markPaid([for (final it in bought) it.id]);
    for (final it in bought) {
      CartBag.instance.removeCart(it.id);
    }
    if (!mounted) return;
    setState(() => _message = bought.length == 1
        ? '${bought.first.title} is yours. It opens on every phone you sign in to.'
        : 'Your ${bought.length} items are yours. They open on every phone you sign in to.');
  }

  @override
  Widget build(BuildContext context) {
    return _BagScaffold(
      title: 'Checkout',
      eyebrow: 'NowssB Store',
      child: ListenableBuilder(
        listenable: Listenable.merge([
          CartBag.instance,
          Entitlements.instance,
          StorePrices.instance,
        ]),
        builder: (context, _) {
          final items = _items;
          final toBuy = [for (final it in items) if (!_open(it)) it];
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
            children: [
              if (items.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(bottom: 16),
                  child: EditableLabel('cart_pages.CheckoutPage',
                    'Your cart is empty.',
                    style: TextStyle(color: Color(0x99FFFFFF)),
                  ),
                )
              else ...[
                _CheckoutSummary(
                  total: items.length,
                  toPay: toBuy.length,
                ),
                for (final it in items)
                  _CheckoutRow(
                    item: it,
                    price: _priceLabel(it),
                    state: _open(it)
                        ? (StorePrices.instance.priceFor(it.id, shown: it.price) <= 0
                            ? 'Free'
                            : Entitlements.instance.ownsItem(it.id)
                                ? 'Owned'
                                : 'In your plan')
                        : null,
                  ),
              ],
              const SizedBox(height: 10),
              const EditableLabel('cart_pages.CheckoutPage',
                'HOW YOU PAY',
                style: TextStyle(
                  fontSize: 10,
                  letterSpacing: 2,
                  color: Color(0xB3FFFFFF),
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              const EditableLabel('cart_pages.CheckoutPage',
                'Words, meanings and ebooks are digital: nothing is shipped. You pay securely on Google Play in your own currency; coupons and coins can lower the price. Items unlock on every phone you sign in to once Google confirms the payment.',
                style: TextStyle(color: Color(0x99FFFFFF), fontSize: 12.5, height: 1.5),
              ),
              const SizedBox(height: 14),
              if (toBuy.isNotEmpty && !Entitlements.instance.signedIn)
                _GoldBtn(
                  label: 'Sign in to pay',
                  onTap: () => NwsbSignInPage.open(context),
                )
              else if (toBuy.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0x52000000),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0x17FFFFFF)),
                  ),
                  child: CheckoutPanel(
                    items: _lines(toBuy),
                    onPaid: (r) => _paid(toBuy, r),
                  ),
                ),
              if (_message != null) ...[
                const SizedBox(height: 14),
                Text(_message!, style: const TextStyle(color: Color(0xFFA5D6A7))),
              ],
              const SizedBox(height: 18),
              if (toBuy.isEmpty && items.isNotEmpty)
                _GoldBtn(
                  label: 'Done',
                  // Free / owned / in-plan items need no payment: Done takes
                  // them out of the cart (badge follows CartBag).
                  onTap: () {
                    for (final it in items) {
                      if (_open(it)) CartBag.instance.removeCart(it.id);
                    }
                    Navigator.of(context).maybePop();
                  },
                )
              else if (toBuy.isNotEmpty)
                _GoldBtn(
                  label: 'See plans that include these',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const SubscriptionScreen()),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// One line that says what is in the cart and what (if anything) is owed,
/// so an 'In your plan' row is never read as something left to buy.
class _CheckoutSummary extends StatelessWidget {
  const _CheckoutSummary({required this.total, required this.toPay});
  final int total;
  final int toPay;

  static String text(int total, int toPay) {
    final free = total - toPay;
    String n(int c) => '$c item${c == 1 ? '' : 's'}';
    if (toPay == 0) {
      return '${n(total)} in your cart. Nothing to pay: ${total == 1 ? 'it is' : 'they are'} already yours.';
    }
    if (free == 0) return '${n(total)} in your cart, ${n(toPay)} to pay for.';
    return '${n(total)} in your cart: ${n(toPay)} to pay for, ${n(free)} already yours (nothing to pay).';
  }

  @override
  Widget build(BuildContext context) => Container(
        key: const ValueKey('checkout-summary'),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xCC0B0A14),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: toPay == 0 ? const Color(0x80A5D6A7) : const Color(0x33FFFFFF)),
        ),
        child: Row(
          children: [
            Icon(toPay == 0 ? Icons.check_circle_rounded : Icons.shopping_bag_outlined,
                size: 18, color: toPay == 0 ? const Color(0xFFA5D6A7) : NwsbColors.goldLight),
            const SizedBox(width: 10),
            Expanded(
              child: Text(text(total, toPay),
                  style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w600, height: 1.35)),
            ),
          ],
        ),
      );
}

class _CheckoutRow extends StatelessWidget {
  const _CheckoutRow({
    required this.item,
    required this.price,
    required this.state,
  });
  final BagItem item;
  final String price;

  /// 'Free' / 'Owned' / 'In your plan', or null when it still has to be bought.
  final String? state;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0x52000000),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x17FFFFFF)),
      ),
      child: Row(
        children: [
          bagThumb(item.image, wordTitle: item.kind.toLowerCase().contains('ebook') ? null : item.title),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                // A row that is Free / Owned / In your plan is not for sale:
                // it never shows a price.
                Text(state == null ? '${item.kind} · $price' : '${item.kind} · nothing to pay',
                    style: const TextStyle(fontSize: 11, color: Color(0x80FFFFFF))),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (state != null)
            Text(state!, style: const TextStyle(color: Color(0xFFA5D6A7), fontWeight: FontWeight.w700, fontSize: 12)),
        ],
      ),
    );
  }
}

class _BuyOnPlayPill extends StatelessWidget {
  const _BuyOnPlayPill({required this.onTap});
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Opacity(
        opacity: onTap == null ? 0.5 : 1,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(99),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.shop_rounded, size: 14, color: NwsbColors.ink),
              SizedBox(width: 5),
              EditableLabel('cart_pages.BuyOnPlayPill',
                'Buy on Google Play',
                style: TextStyle(color: NwsbColors.ink, fontWeight: FontWeight.w800, fontSize: 11.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The items this account really owns (server-confirmed), instead of the
/// old phone-only "orders".
class _PurchasesBlock extends StatelessWidget {
  const _PurchasesBlock();

  static String _label(String docId) {
    final i = docId.indexOf('_');
    if (i <= 0) return docId;
    final kind = docId.substring(0, i);
    final name = docId.substring(i + 1).replaceAll('_', ' ');
    final nice = name.isEmpty ? name : name[0].toUpperCase() + name.substring(1);
    return '$nice · ${kind[0].toUpperCase()}${kind.substring(1)}';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Entitlements.instance,
      builder: (context, _) {
        final owned = Entitlements.instance.owned.toList()..sort();
        if (owned.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 28),
            const EditableLabel('cart_pages.CartPage',
              'YOUR PURCHASES',
              style: TextStyle(
                fontSize: 10,
                letterSpacing: 2,
                color: Color(0xB3FFFFFF),
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            for (final id in owned.take(20))
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(_label(id), style: const TextStyle(fontSize: 12, color: Color(0x99FFFFFF))),
              ),
          ],
        );
      },
    );
  }
}

/// Cart, wishlist and checkout wear the Store's own shell (PageShell: the
/// brand back control, "NowssB Store" heading, the bag and the store picker),
/// the same as the four departments.
class _BagScaffold extends StatelessWidget {
  const _BagScaffold({
    required this.eyebrow,
    required this.title,
    required this.child,
  });
  final String eyebrow, title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return PageShell(
      eyebrow: '',
      title: 'NowssB Store',
      subtitle: title,
      film: 'assets/video/subscription-bg.mp4',
      usePageFilm: true,
      onBack: () => Navigator.of(context).pop(),
      onStorePicker: () => showStoreSelectSheet(
        context,
        onSelect: (id) => openStoreFromPicker(context, id, current: ''),
      ),
      slivers: [
        SliverFillRemaining(hasScrollBody: true, child: child),
      ],
    );
  }
}

class _CartTile extends StatelessWidget {
  const _CartTile({required this.item});
  final BagItem item;

  @override
  Widget build(BuildContext context) {
    final bag = CartBag.instance;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0x52000000),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x17FFFFFF)),
      ),
      child: Row(
        children: [
          bagThumb(item.image, size: 56, wordTitle: item.kind.toLowerCase().contains('ebook') ? null : item.title),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '${item.kind} · ${_money(StorePrices.instance.priceFor(item.id, shown: item.price))}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0x80FFFFFF),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    ListenableBuilder(
                      listenable: Entitlements.instance,
                      builder: (context, _) {
                        final price = StorePrices.instance.priceFor(item.id, shown: item.price);
                        if (price <= 0 || Entitlements.instance.ownsOrIncluded(item.id, price: price)) {
                          return Text(
                            price <= 0 ? 'Free' : Entitlements.instance.ownsItem(item.id) ? 'Owned' : 'In your plan',
                            style: const TextStyle(color: Color(0xFFA5D6A7), fontWeight: FontWeight.w700, fontSize: 12),
                          );
                        }
                        return _BuyOnPlayPill(
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(builder: (_) => CheckoutPage(items: [item])),
                          ),
                        );
                      },
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => bag.removeCart(item.id),
                      child: const EditableLabel('cart_pages.CartTile',
                        'Remove',
                        style: TextStyle(
                          fontSize: 11,
                          color: Color(0x99FFFFFF),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WishTile extends StatelessWidget {
  const _WishTile({required this.item});
  final BagItem item;

  @override
  Widget build(BuildContext context) {
    final bag = CartBag.instance;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0x52000000),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x17FFFFFF)),
      ),
      child: Row(
        children: [
          bagThumb(item.image, size: 56, wordTitle: item.kind.toLowerCase().contains('ebook') ? null : item.title),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '${item.kind} · ${_money(StorePrices.instance.priceFor(item.id, shown: item.price))}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0x80FFFFFF),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    GestureDetector(
                      onTap: () async {
                        await bag.moveWishToCart(item.id);
                        if (!context.mounted) return;
                        CartAddAnimation.play(
                          context,
                          fromContext: context,
                          item: item,
                        );
                      },
                      child: const EditableLabel('cart_pages.WishTile',
                        'Add to cart',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => bag.removeWishlist(item.id),
                      child: const EditableLabel('cart_pages.WishTile',
                        'Remove',
                        style: TextStyle(
                          fontSize: 11,
                          color: Color(0x99FFFFFF),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TotalRow extends StatelessWidget {
  const _TotalRow({required this.label, required this.value});
  final String label, value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        EditableLabel('cart_pages.TotalRow', label, style: const TextStyle(color: Color(0x99FFFFFF))),
        const Spacer(),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _GoldBtn extends StatelessWidget {
  const _GoldBtn({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 15),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: Colors.white,
        ),
        child: EditableLabel('cart_pages.GoldBtn',
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: NwsbColors.ink,
          ),
        ),
      ),
    );
  }
}

class _PageEmpty extends StatelessWidget {
  const _PageEmpty({
    required this.title,
    required this.body,
    required this.action,
    required this.onAction,
  });
  final String title, body, action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            EditableLabel('cart_pages.PageEmpty',
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            EditableLabel('cart_pages.PageEmpty',
              body,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0x99FFFFFF), height: 1.5),
            ),
            const SizedBox(height: 20),
            _GoldBtn(label: action, onTap: onAction),
          ],
        ),
      ),
    );
  }
}
