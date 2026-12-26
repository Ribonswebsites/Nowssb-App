/// Full Cart, Wishlist and Checkout pages opened from the Store bag sheets.
library;
import 'package:nowssb/widgets/nowssb_icon.dart';
import '../ultra/ultra_bag.dart';
import '../ultra/ultra_kit.dart';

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
    if (ultraSimpleOn) return const UltraCartPage();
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
                label: 'Checkout',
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
    if (ultraSimpleOn) return const UltraWishlistPage();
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
/// ebook is bought via secure in-app checkout, one purchase per item (or ten
/// words as a bundle). There is no address, no card form and no order on the
/// phone — an item is yours when the server has confirmed the purchase and
/// written it to your account (users/{uid}/owned).
class CheckoutPage extends StatefulWidget {
  const CheckoutPage({super.key, this.items, this.couponId});

  /// Buy just these (an "Unlock" button); null = the whole cart.
  final List<BagItem>? items;

  /// A coupon chosen on the word page. Checkout applies it to the quote.
  final String? couponId;

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  String? _message;
  final _paymentCardKey = GlobalKey();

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

  void _scrollToPayment() {
    final ctx = _paymentCardKey.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (ultraSimpleOn) return _ultraCheckout(context);
    const canvas = Color(0xFF0D0E12);
    return Scaffold(
      backgroundColor: canvas,
      body: ListenableBuilder(
        listenable: Listenable.merge([
          CartBag.instance,
          Entitlements.instance,
          StorePrices.instance,
        ]),
        builder: (context, _) {
          final items = _items;
          final toBuy = [for (final it in items) if (!_open(it)) it];
          final payable = _payable(toBuy);
          final signedIn = Entitlements.instance.signedIn;
          final topPad = MediaQuery.paddingOf(context).top;

          return CustomScrollView(
            slivers: [
              // ── Top Hero Section (District-style dark gradient, ZERO video) ──
              SliverToBoxAdapter(
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0xFF3A0F1F),
                        Color(0xFF210B14),
                        canvas,
                      ],
                      stops: [0.0, 0.62, 1.0],
                    ),
                  ),
                  padding: EdgeInsets.fromLTRB(16, topPad + 10, 16, 22),
                  child: Column(
                    children: [
                      // Top navigation bar
                      Row(
                        children: [
                          _CheckoutCircleAction(
                            icon: Icons.arrow_back_rounded,
                            tooltip: 'Back',
                            onTap: () => Navigator.of(context).maybePop(),
                          ),
                          const Spacer(),
                          const StoreBagBar(),
                          const SizedBox(width: 8),
                          _CheckoutStoresPill(
                            onTap: () => showStoreSelectSheet(
                              context,
                              onSelect: (id) => openStoreFromPicker(context, id, current: ''),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      // Eyebrow
                      const Text(
                        'NOWSSB CHECKOUT',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 2.0,
                        ),
                      ),
                      const SizedBox(height: 10),
                      // Ribbon pill
                      const _CheckoutRibbon(
                        text: 'COINS COVER UP TO 30%',
                      ),
                      const SizedBox(height: 12),
                      // Notched white ticket card
                      _CheckoutTicketCard(
                        headline: items.isEmpty
                            ? 'Your cart is empty.'
                            : toBuy.isEmpty
                                ? 'All set'
                                : 'You pay ${_money(payable)}',
                        subtitle: items.isEmpty
                            ? 'Add a word, meaning or ebook'
                            : toBuy.isEmpty
                                ? '${items.length} item${items.length == 1 ? '' : 's'} · Already yours'
                                : '${toBuy.length} item${toBuy.length == 1 ? '' : 's'} · Instant digital unlock',
                      ),
                      const SizedBox(height: 14),
                      // Concise unlock note
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          'Unlocks instantly on every device you sign in to',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Color(0xD9FFFFFF),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            height: 1.35,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Bordered dark pill CTA
                      if (items.isEmpty)
                        _CheckoutHeroPill(
                          label: 'Back to Store',
                          onTap: () => Navigator.of(context).maybePop(),
                        )
                      else if (toBuy.isNotEmpty)
                        _CheckoutHeroPill(
                          label: signedIn ? 'Apply coins & coupons' : 'Sign in to pay',
                          onTap: signedIn
                              ? _scrollToPayment
                              : () => NwsbSignInPage.open(context),
                        ),
                    ],
                  ),
                ),
              ),

              // ── Body on solid #0D0E12 ──
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                sliver: SliverList.list(
                  children: [
                    if (items.isNotEmpty) ...[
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
                  ],
                ),
              ),

              // ── Full-width Coins / Offer Strip ──
              if (toBuy.isNotEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: _CheckoutOfferStrip(
                      text: 'Coins can cover up to 30% of this order',
                      onTap: _scrollToPayment,
                    ),
                  ),
                ),

              // ── Payment Summary Card + Order Confirmed + Plans Banner ──
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 44),
                sliver: SliverList.list(
                  children: [
                    if (_message != null) ...[
                      _CheckoutConfirmedCard(message: _message!),
                      const SizedBox(height: 16),
                    ],
                    if (toBuy.isNotEmpty)
                      Container(
                        key: _paymentCardKey,
                        decoration: BoxDecoration(
                          color: const Color(0xFF1A1B20),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0x14FFFFFF)),
                          gradient: const RadialGradient(
                            center: Alignment(0, -1.15),
                            radius: 1.25,
                            colors: [
                              Color(0xFF252D46),
                              Color(0xFF1A1B20),
                            ],
                          ),
                        ),
                        padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
                        child: signedIn
                            ? CheckoutPanel(
                                items: _lines(toBuy),
                                fallbackTotal: payable,
                                initialCouponId: widget.couponId,
                                onPaid: (r) => _paid(toBuy, r),
                              )
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    children: [
                                      const Expanded(
                                        child: Text(
                                          'List price',
                                          style: TextStyle(color: Color(0xB3FFFFFF), fontSize: 12.5),
                                        ),
                                      ),
                                      Text(
                                        _money(payable),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const Divider(color: Color(0x1FFFFFFF), height: 22),
                                  Row(
                                    children: [
                                      const Expanded(
                                        child: Text(
                                          'You pay',
                                          style: TextStyle(color: Color(0xB3FFFFFF), fontSize: 13),
                                        ),
                                      ),
                                      Text(
                                        _money(payable),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 16,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  const Text(
                                    'Coins can cover up to 30% of this order. Final price includes applicable taxes.',
                                    style: TextStyle(
                                      color: Color(0x8AFFFFFF),
                                      fontSize: 11.5,
                                      height: 1.4,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  FilledButton(
                                    onPressed: () => NwsbSignInPage.open(context),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: Colors.white,
                                      foregroundColor: const Color(0xFF0D0E12),
                                      shape: const StadiumBorder(),
                                      padding: const EdgeInsets.symmetric(vertical: 15),
                                      elevation: 0,
                                    ),
                                    child: const Text(
                                      'Sign in to pay',
                                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    if (toBuy.isEmpty && items.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      FilledButton(
                        onPressed: () {
                          for (final it in items) {
                            if (_open(it)) CartBag.instance.removeCart(it.id);
                          }
                          Navigator.of(context).maybePop();
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: const Color(0xFF0D0E12),
                          shape: const StadiumBorder(),
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          elevation: 0,
                        ),
                        child: const Text(
                          'Done',
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                        ),
                      ),
                    ],
                    if (toBuy.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      _CheckoutPlansBanner(
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(builder: (_) => const SubscriptionScreen()),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
  /// Normal #2 — Ultra Simple checkout: light page, bold title, plain item
  /// rows, and the payment panel in a dark rounded card like the reference's
  /// bottom panel. No background video.
  Widget _ultraCheckout(BuildContext context) {
    return Scaffold(
      key: const ValueKey('ultra-checkout'),
      backgroundColor: U.bg,
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: Listenable.merge([
            CartBag.instance,
            Entitlements.instance,
            StorePrices.instance,
          ]),
          builder: (context, _) {
            final items = _items;
            final toBuy = [for (final it in items) if (!_open(it)) it];
            final payable = _payable(toBuy);
            final signedIn = Entitlements.instance.signedIn;
            return ListView(
              padding: EdgeInsets.fromLTRB(
                  0, 0, 0, 24 + MediaQuery.paddingOf(context).bottom),
              children: [
                UTopBar(
                  title: 'Checkout',
                  onBack: () => Navigator.of(context).maybePop(),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        items.isEmpty
                            ? 'Your cart is empty.'
                            : toBuy.isEmpty
                                ? 'All set'
                                : 'You pay ${_money(payable)}',
                        style: uText(26, FontWeight.w700, spacing: -0.4),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        items.isEmpty
                            ? 'Add a word, meaning or eBook from the Store.'
                            : 'Unlocks instantly on every device you sign in to',
                        style: uText(13.5, FontWeight.w500, color: U.muted),
                      ),
                    ],
                  ),
                ),
                if (items.isNotEmpty) ...[
                  USectionHead('Your order'),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      children: [
                        for (final it in items)
                          URow(
                            title: it.title,
                            subtitle: it.subtitle,
                            image: it.image,
                            word: it.title,
                            trailing: Text(
                              _open(it)
                                  ? (StorePrices.instance.priceFor(it.id, shown: it.price) <= 0
                                      ? 'Free'
                                      : Entitlements.instance.ownsItem(it.id)
                                          ? 'Owned'
                                          : 'In your plan')
                                  : _priceLabel(it),
                              style: uText(14.5, FontWeight.w700),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
                if (_message != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: U.chip,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(_message!, style: uText(14, FontWeight.w500)),
                    ),
                  ),
                if (toBuy.isNotEmpty)
                  Container(
                    key: _paymentCardKey,
                    margin: const EdgeInsets.fromLTRB(16, 22, 16, 0),
                    padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
                    decoration: BoxDecoration(
                      color: U.dark,
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Payment summary',
                          textAlign: TextAlign.center,
                          style: uText(17, FontWeight.w700, color: Colors.white),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Coins can cover up to 30% of this order',
                          textAlign: TextAlign.center,
                          style: uText(12.5, FontWeight.w500, color: U.darkMuted),
                        ),
                        const SizedBox(height: 16),
                        if (signedIn)
                          CheckoutPanel(
                            items: _lines(toBuy),
                            fallbackTotal: payable,
                            initialCouponId: widget.couponId,
                            onPaid: (r) => _paid(toBuy, r),
                          )
                        else ...[
                          Row(
                            children: [
                              Expanded(child: Text('You pay', style: uText(12.5, FontWeight.w500, color: U.darkMuted))),
                              Text(_money(payable), style: uText(17, FontWeight.w700, color: Colors.white)),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Final price includes applicable taxes.',
                            style: uText(12.5, FontWeight.w500, color: U.darkMuted),
                          ),
                          const SizedBox(height: 16),
                          UWhitePillButton(
                            label: 'Sign in to pay',
                            onTap: () => NwsbSignInPage.open(context),
                          ),
                        ],
                      ],
                    ),
                  ),
                if (toBuy.isEmpty && items.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
                    child: UDarkPillButton(
                      label: 'Done',
                      onTap: () {
                        for (final it in items) {
                          if (_open(it)) CartBag.instance.removeCart(it.id);
                        }
                        Navigator.of(context).maybePop();
                      },
                    ),
                  ),
                if (toBuy.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                    child: URow(
                      icon: Icons.workspace_premium_outlined,
                      title: 'All-Access Plans',
                      subtitle: 'Unlock every word with one plan',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                            builder: (_) => const SubscriptionScreen()),
                      ),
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

class _CheckoutCircleAction extends StatelessWidget {
  const _CheckoutCircleAction({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: const Color(0x33000000),
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0x26FFFFFF)),
            ),
            alignment: Alignment.center,
            child: IconlyIcon(icon, color: Colors.white, size: 20),
          ),
        ),
      ),
    );
  }
}

class _CheckoutStoresPill extends StatelessWidget {
  const _CheckoutStoresPill({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0x33000000),
      shape: const StadiumBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: const Color(0x26FFFFFF)),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconlyIcon(Icons.storefront_outlined, color: Colors.white, size: 16),
              SizedBox(width: 6),
              Text(
                'Stores',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CheckoutRibbon extends StatelessWidget {
  const _CheckoutRibbon({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0x3DFFFFFF),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: const Color(0x26FFFFFF)),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.9,
        ),
      ),
    );
  }
}

class _TicketCardClipper extends CustomClipper<Path> {
  const _TicketCardClipper({this.radius = 14, this.notchRadius = 9});
  final double radius;
  final double notchRadius;

  @override
  Path getClip(Size size) {
    final w = size.width;
    final h = size.height;
    final midY = h * 0.5;
    final r = radius;
    final nr = notchRadius;

    final path = Path()
      ..moveTo(r, 0)
      ..lineTo(w - r, 0)
      ..quadraticBezierTo(w, 0, w, r)
      ..lineTo(w, midY - nr)
      ..arcToPoint(
        Offset(w, midY + nr),
        radius: Radius.circular(nr),
        clockwise: false,
      )
      ..lineTo(w, h - r)
      ..quadraticBezierTo(w, h, w - r, h)
      ..lineTo(r, h)
      ..quadraticBezierTo(0, h, 0, h - r)
      ..lineTo(0, midY + nr)
      ..arcToPoint(
        Offset(0, midY - nr),
        radius: Radius.circular(nr),
        clockwise: false,
      )
      ..lineTo(0, r)
      ..quadraticBezierTo(0, 0, r, 0)
      ..close();
    return path;
  }

  @override
  bool shouldReclip(covariant _TicketCardClipper oldClipper) =>
      oldClipper.radius != radius || oldClipper.notchRadius != notchRadius;
}

class _CheckoutTicketCard extends StatelessWidget {
  const _CheckoutTicketCard({
    required this.headline,
    required this.subtitle,
  });
  final String headline;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 320),
      child: ClipPath(
        clipper: const _TicketCardClipper(),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
          decoration: const BoxDecoration(
            color: Color(0xFFFFF7FA),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                headline,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFF1A1016),
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(
                    width: 24,
                    child: Divider(color: Color(0x336B4C58), thickness: 1),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      subtitle,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF6B4C58),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const SizedBox(
                    width: 24,
                    child: Divider(color: Color(0x336B4C58), thickness: 1),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CheckoutHeroPill extends StatelessWidget {
  const _CheckoutHeroPill({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF1C151B),
      shape: const StadiumBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: const Color(0xCCFFFFFF), width: 1.1),
          ),
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _CheckoutOfferStrip extends StatelessWidget {
  const _CheckoutOfferStrip({required this.text, required this.onTap});
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                Color(0xFF1D2C3D),
                Color(0xFF16181E),
                Color(0xFF16181E),
              ],
              stops: [0.0, 0.35, 1.0],
            ),
            border: Border.symmetric(
              horizontal: BorderSide(color: Color(0x14FFFFFF)),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: const Color(0x264DA3FF),
                  borderRadius: BorderRadius.circular(8),
                ),
                alignment: Alignment.center,
                child: const IconlyIcon(
                  Icons.card_giftcard_rounded,
                  size: 16,
                  color: Color(0xFF7CC0FF),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  text,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const IconlyIcon(
                Icons.chevron_right_rounded,
                size: 20,
                color: Color(0x99FFFFFF),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CheckoutConfirmedCard extends StatelessWidget {
  const _CheckoutConfirmedCard({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF13221B),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0x4D66BB6A)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const IconlyIcon(Icons.check_circle_rounded, color: Color(0xFF81C784), size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Order confirmed',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  message,
                  style: const TextStyle(
                    color: Color(0xCCA5D6A7),
                    fontSize: 12.5,
                    height: 1.4,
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

class _CheckoutPlansBanner extends StatelessWidget {
  const _CheckoutPlansBanner({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0x1AFFFFFF)),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF1A2924),
            Color(0xFF15191D),
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'ALL-ACCESS PLANS',
            style: TextStyle(
              color: Color(0xFF8AD8B5),
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.6,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Unlock every word, meaning & ebook with a plan',
            style: TextStyle(
              color: Colors.white,
              fontSize: 15.5,
              fontWeight: FontWeight.w800,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: onTap,
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: const Color(0xFF0D0E12),
              shape: const StadiumBorder(),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
              elevation: 0,
            ),
            child: const Text(
              'See plans that include these',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
            ),
          ),
        ],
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
          color: const Color(0xFF16181E),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: toPay == 0 ? const Color(0x66A5D6A7) : const Color(0x14FFFFFF),
          ),
        ),
        child: Row(
          children: [
            IconlyIcon(
              toPay == 0 ? Icons.check_circle_rounded : Icons.shopping_bag_outlined,
              size: 18,
              color: toPay == 0 ? const Color(0xFFA5D6A7) : const Color(0xFFD9B675),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text(total, toPay),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  height: 1.35,
                ),
              ),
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
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1B20),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0x14FFFFFF)),
      ),
      child: Row(
        children: [
          bagThumb(
            item.image,
            size: 54,
            wordTitle: item.kind.toLowerCase().contains('ebook') ? null : item.title,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  state == null ? '${item.kind} · $price' : '${item.kind} · nothing to pay',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: Color(0x99FFFFFF),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Instant digital unlock · All devices',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: Color(0x73FFFFFF),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          if (state != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0x1FA5D6A7),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: const Color(0x4DA5D6A7)),
              ),
              child: Text(
                state!,
                style: const TextStyle(
                  color: Color(0xFFA5D6A7),
                  fontWeight: FontWeight.w700,
                  fontSize: 11.5,
                ),
              ),
            )
          else
            Container(
              width: 30,
              height: 30,
              decoration: const BoxDecoration(
                color: Color(0xFF262830),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: const IconlyIcon(
                Icons.verified_outlined,
                size: 15,
                color: Color(0xB3FFFFFF),
              ),
            ),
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
              IconlyIcon(Icons.shop_rounded, size: 14, color: NwsbColors.ink),
              SizedBox(width: 5),
              EditableLabel('cart_pages.BuyOnPlayPill',
                'Buy now',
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
