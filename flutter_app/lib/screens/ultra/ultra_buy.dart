/// The word you buy. Glass, orbs, then checkout.
///
/// Cart, wishlist, the coupons already on the account, and other words.
/// The old library dial card does not live here.
library;

import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../data/cart_bag.dart';
import '../../data/content.dart';
import '../../data/entitlements.dart';
import '../../data/models.dart';
import '../../data/store_catalog.dart';
import '../../features/economy/economy_api.dart';
import '../poster/poster_kit.dart' show inr;
import '../practice_player.dart';
import '../store/cart_pages.dart';
import '../store/store_actions.dart';
import '../../widgets/unique_orb.dart';
import '../../theme/grove.dart';
import '../../data/settings.dart';
import 'ultra_kit.dart';

const _orbs = [
  OrbVariant.roseMagenta,
  OrbVariant.sapphireCyan,
  OrbVariant.indigoAurora,
  OrbVariant.plumRing,
  OrbVariant.roseRing,
  OrbVariant.mossHorizon,
];

class UltraBuyPage extends StatefulWidget {
  const UltraBuyPage({
    super.key,
    required this.kind,
    required this.title,
    required this.root,
    required this.about,
    required this.highlights,
    required this.open,
    required this.price,
    required this.itemId,
    required this.item,
    required this.onAddToCart,
    required this.onOpenOwned,
  });

  final String kind;
  final String title;
  final String root;
  final String about;
  final List<String> highlights;
  final bool open;
  final num price;
  final String itemId;
  final BagItem Function() item;
  final VoidCallback onAddToCart;
  final VoidCallback onOpenOwned;

  @override
  State<UltraBuyPage> createState() => _UltraBuyPageState();
}

class _UltraBuyPageState extends State<UltraBuyPage> {
  String? _couponId;

  @override
  void initState() {
    super.initState();
    unawaited(EconomyMirror.instance.refreshIfStale());
  }

  String get _priceText {
    if (widget.open) return 'Yours';
    if (widget.price <= 0) return 'Free';
    return inr(widget.price);
  }

  List<Map<String, dynamic>> get _coupons {
    final raw = EconomyMirror.instance.summary['coupons'];
    if (raw is! List) return const [];
    final out = <Map<String, dynamic>>[];
    for (final e in raw) {
      if (e is! Map) continue;
      final m = Map<String, dynamic>.from(e);
      if (_couponFits(m, widget.kind)) out.add(m);
    }
    return out;
  }

  Future<void> _checkout() async {
    if (widget.open) {
      widget.onOpenOwned();
      return;
    }
    final it = widget.item();
    await CartBag.instance.addCart(it);
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CheckoutPage(items: [it], couponId: _couponId),
      ),
    );
  }

  void _cartTap() {
    if (widget.open) {
      widget.onAddToCart();
      return;
    }
    if (CartBag.instance.inCart(widget.itemId)) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const CartPage()),
      );
      return;
    }
    widget.onAddToCart();
  }

  void _wishTap() {
    final bag = CartBag.instance;
    if (bag.inWish(widget.itemId)) {
      bag.removeWishlist(widget.itemId);
    } else {
      bag.addWishlist(widget.item());
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return ListenableBuilder(
      listenable: Listenable.merge([
        CartBag.instance,
        Entitlements.instance,
        EconomyMirror.instance,
        Settings.instance,
      ]),
      builder: (context, _) {
        final bag = CartBag.instance;
        final wished = bag.inWish(widget.itemId);
        final inCart = bag.inCart(widget.itemId);
        final coupons = _coupons;
        final others = _otherWords(widget.title);
        final lines = [
          for (final h in widget.highlights)
            if (nwsbPlain(h).isNotEmpty) nwsbPlain(h),
        ];
        final about = nwsbPlain(widget.about.trim().isNotEmpty
            ? widget.about.trim()
            : lines.join('\n'));
        return Scaffold(
          key: const ValueKey('ultra-product-detail'),
          backgroundColor: groveOn ? const Color(0xFFF7F6F2) : const Color(0xFFF3F1EE),
          body: Stack(
            children: [
              if (groveOn) const Positioned.fill(child: SculptTreeBackdrop()),
              ListView(
                padding: EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 76, 20, 28 + bottom),
                children: [
                  const _OrbCluster(),
                  const SizedBox(height: 18),
                  Text(
                    widget.title,
                    style: uText(40, FontWeight.w700, height: 1.02),
                  ),
                          const SizedBox(height: 6),
                          Text(
                            widget.root.trim().isEmpty
                                ? widget.kind
                                : widget.root.trim(),
                            style: uText(15, FontWeight.w500, color: U.muted),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            _priceText,
                            style: uText(28, FontWeight.w700),
                          ),
                          if (_couponId != null && !widget.open) ...[
                            const SizedBox(height: 4),
                            Text(
                              'Coupon ready. Checkout applies it.',
                              style: uText(13, FontWeight.w500, color: U.ink2),
                            ),
                          ],
                          const SizedBox(height: 18),
                          _Glass(
                            child: Row(
                              children: [
                                const _Fact(
                                  asset: OrbVariant.periwinkleViolet,
                                  label: '3 stages',
                                ),
                                const _Fact(
                                  asset: OrbVariant.coralFlame,
                                  label: 'Listen',
                                ),
                                _Fact(
                                  asset: OrbVariant.emeraldGold,
                                  label: widget.open ? 'Yours' : 'Keep it',
                                ),
                              ],
                            ),
                          ),
                          if (about.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            _Glass(
                              child: Text(
                                about,
                                style: uText(15, FontWeight.w500, height: 1.4),
                              ),
                            ),
                          ],
                          const SizedBox(height: 16),
                          SizedBox(
                            height: 54,
                            width: double.infinity,
                            child: FilledButton(
                              key: const ValueKey('ultra-word-buy'),
                              onPressed: _checkout,
                              style: FilledButton.styleFrom(
                                backgroundColor: U.ink,
                                foregroundColor: Colors.white,
                                shape: const StadiumBorder(),
                              ),
                              child: Text(
                                widget.open ? 'Open' : 'Checkout',
                                style: uText(
                                  16,
                                  FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: _GlassPill(
                                  key: const ValueKey('ultra-word-addcart'),
                                  label: widget.open
                                      ? 'Yours'
                                      : (inCart ? 'In cart' : 'Add to cart'),
                                  onTap: _cartTap,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _GlassPill(
                                  label: wished ? 'Wishlisted' : 'Wishlist',
                                  onTap: _wishTap,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 26),
                          Text('Coupons', style: uText(20, FontWeight.w700)),
                          const SizedBox(height: 10),
                          if (coupons.isEmpty)
                            _Glass(
                              child: Text(
                                widget.open
                                    ? 'This word is already yours. Coupons apply when you buy another.'
                                    : 'No coupon on this account yet. Scratch a card and it shows up here. Coins still come off at checkout.',
                                style: uText(
                                  14,
                                  FontWeight.w500,
                                  color: U.ink2,
                                  height: 1.4,
                                ),
                              ),
                            )
                          else
                            SizedBox(
                              height: 96,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: coupons.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(width: 10),
                                itemBuilder: (_, i) {
                                  final c = coupons[i];
                                  final id = _couponIdOf(c);
                                  final on = id != null && id == _couponId;
                                  return _CouponTicket(
                                    label: _couponLabel(c),
                                    note: _couponNote(c),
                                    selected: on,
                                    onTap: id == null
                                        ? null
                                        : () => setState(() {
                                            _couponId = on ? null : id;
                                          }),
                                  );
                                },
                              ),
                            ),
                          const SizedBox(height: 26),
                          Text('Other words', style: uText(20, FontWeight.w700)),
                          const SizedBox(height: 10),
                          if (others.isEmpty)
                            Text(
                              'More words will show here.',
                              style: uText(14, FontWeight.w500, color: U.muted),
                            )
                          else
                            SizedBox(
                              height: 148,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: others.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(width: 12),
                                itemBuilder: (_, i) {
                                  final e = others[i];
                                  final item = wordBagItem(
                                    name: e.word,
                                    root: e.root,
                                    img: '',
                                  );
                                  final owned = Entitlements.instance
                                      .ownsOrIncluded(
                                    item.id,
                                    price: item.price,
                                  );
                                  return _OtherWord(
                                    word: e.word,
                                    price: owned
                                        ? 'Yours'
                                        : (item.price <= 0
                                            ? 'Free'
                                            : inr(item.price)),
                                    asset: _orbs[i % _orbs.length],
                                    onTap: () => _openOther(context, e),
                                  );
                                },
                              ),
                            ),
                        ],
                      ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: MediaQuery.paddingOf(context).top + 92,
                child: const IgnorePointer(child: _TopFade()),
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: Row(
                      children: [
                        _GlassCircle(
                          icon: Icons.arrow_back_rounded,
                          tooltip: 'Back',
                          onTap: () => Navigator.of(context).maybePop(),
                        ),
                        const Spacer(),
                        _GlassCircle(
                          widgetKey: const ValueKey('ultra-word-save'),
                          icon: wished
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          tooltip: wished ? 'Saved' : 'Wishlist',
                          ink: wished ? U.badge : U.ink,
                          onTap: _wishTap,
                        ),
                        const SizedBox(width: 10),
                        _GlassCircle(
                          widgetKey: const ValueKey('ultra-word-cart'),
                          icon: Icons.shopping_bag_outlined,
                          tooltip: 'Cart',
                          badge: bag.cartCount,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const CartPage(),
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
        );
      },
    );
  }
}

void _openOther(BuildContext context, RmWordEntry e) {
  final bag = wordBagItem(name: e.word, root: e.root, img: '');
  final owned = Entitlements.instance.ownsOrIncluded(bag.id, price: bag.price);
  final matches = ContentStore.instance.library
      .where((w) => w.word.toLowerCase() == e.word.toLowerCase())
      .toList();
  final word = matches.isEmpty ? null : matches.first;
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (ctx) => UltraBuyPage(
        kind: 'Word',
        title: e.word,
        root: e.root,
        about: word?.meaning ?? '',
        highlights: const [],
        open: owned,
        price: bag.price,
        itemId: bag.id,
        item: () => bag,
        onAddToCart: () => storeAddToCart(ctx, bag),
        onOpenOwned: () {
          if (word == null) return;
          Navigator.of(ctx).push(
            MaterialPageRoute<void>(
              builder: (_) =>
                  PracticePlayerScreen(words: [word], title: word.word),
            ),
          );
        },
      ),
    ),
  );
}

List<RmWordEntry> _otherWords(String title) {
  final me = title.trim().toLowerCase();
  final out = <RmWordEntry>[];
  for (final e in wordStoreEntries()) {
    if (e.word.trim().toLowerCase() == me) continue;
    out.add(e);
    if (out.length == 8) break;
  }
  return out;
}

bool _couponFits(Map<String, dynamic> m, String kind) {
  final scope = '${m['scope'] ?? ''}'.toLowerCase();
  if (scope.isEmpty || scope == 'any') return true;
  final k = kind.toLowerCase();
  if (k.contains('ebook') || k.contains('book')) {
    return scope.contains('ebook') || scope.contains('book');
  }
  if (k.contains('meaning')) return scope.contains('meaning');
  return scope == 'word' || scope.contains('word');
}

String? _couponIdOf(Map<String, dynamic> m) {
  final id = '${m['id'] ?? m['couponId'] ?? ''}'.trim();
  return id.isEmpty ? null : id;
}

String _couponLabel(Map<String, dynamic> m) {
  final pct = m['pct'] ?? m['percent'];
  if (pct is num && pct > 0) return '${pct.round()}% off';
  final title = '${m['title'] ?? m['name'] ?? m['rarity'] ?? ''}'.trim();
  return title.isEmpty ? 'Coupon' : title;
}

String _couponNote(Map<String, dynamic> m) {
  final cap = m['capINR'];
  if (cap is num && cap > 0) return 'Up to ${inr(cap)}';
  final scope = '${m['scope'] ?? ''}'.trim();
  return scope.isEmpty ? 'This order' : scope;
}

class _TopFade extends StatelessWidget {
  const _TopFade();

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      shaderCallback: (rect) => const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Colors.black, Colors.black, Colors.transparent],
        stops: [0, 0.42, 1],
      ).createShader(rect),
      blendMode: BlendMode.dstIn,
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: const ColoredBox(color: Color(0xB8F3F1EE)),
      ),
    );
  }
}

class _OrbCluster extends StatelessWidget {
  const _OrbCluster();

  @override
  Widget build(BuildContext context) {
    if (groveOn) {
      return const SizedBox(
        height: 150,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned(
              right: 48,
              child: GrovePlant(asset: kGroveEucalyptus, size: 96),
            ),
            GrovePlant(asset: kGroveMonstera, size: 132),
          ],
        ),
      );
    }
    return const SizedBox(
      height: 150,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            right: 36,
            child: _Orb(OrbVariant.violetLagoon, size: 92),
          ),
          _Orb(OrbVariant.midnightAmber, size: 132),
        ],
      ),
    );
  }
}

class _Orb extends StatelessWidget {
  const _Orb(this.asset, {required this.size});
  final OrbVariant asset;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.14),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipOval(child: UniqueOrb(variant: asset)),
    );
  }
}

class _Glass extends StatelessWidget {
  const _Glass({required this.child, this.padding = const EdgeInsets.all(16)});
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          width: double.infinity,
          padding: padding,
          decoration: BoxDecoration(
            color: groveOn ? const Color(0xFF5F8D6A) : Colors.white.withValues(alpha: 0.62),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: Colors.white.withValues(alpha: 0.95)),
          ),
          child: child,
        ),
      ),
    );
  }
}

class _GlassCircle extends StatelessWidget {
  const _GlassCircle({
    required this.icon,
    required this.onTap,
    required this.tooltip,
    this.ink = U.ink,
    this.badge = 0,
    this.widgetKey,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String tooltip;
  final Color ink;
  final int badge;
  final Key? widgetKey;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        key: widgetKey,
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: ClipOval(
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.7),
                border: Border.all(color: Colors.white),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Icon(icon, color: ink, size: 22),
                  if (badge > 0)
                    Positioned(
                      right: 6,
                      top: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                        decoration: const BoxDecoration(
                          color: U.ink,
                          borderRadius: BorderRadius.all(Radius.circular(8)),
                        ),
                        child: Text(
                          '$badge',
                          textAlign: TextAlign.center,
                          style: uText(10, FontWeight.w700, color: Colors.white),
                        ),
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

class _GlassPill extends StatelessWidget {
  const _GlassPill({super.key, required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            height: 50,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: Colors.white),
            ),
            child: Text(label, style: uText(15, FontWeight.w700)),
          ),
        ),
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.asset, required this.label});
  final OrbVariant asset;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          groveOn
              ? GrovePlant(asset: sculptPlantAt(asset.index), size: 46)
              : _Orb(asset, size: 42),
          const SizedBox(height: 8),
          Text(label, style: uText(13, FontWeight.w600), textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

class _CouponTicket extends StatelessWidget {
  const _CouponTicket({
    required this.label,
    required this.note,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String note;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 150,
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
        decoration: BoxDecoration(
          color: selected ? U.ink : Colors.white.withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: selected ? U.ink : Colors.white),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: uText(
                16,
                FontWeight.w700,
                color: selected ? Colors.white : U.ink,
              ),
            ),
            const Spacer(),
            Text(
              selected ? 'Selected' : note,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: uText(
                12,
                FontWeight.w500,
                color: selected ? Colors.white70 : U.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OtherWord extends StatelessWidget {
  const _OtherWord({
    required this.word,
    required this.price,
    required this.asset,
    required this.onTap,
  });

  final String word;
  final String price;
  final OrbVariant asset;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 108,
        child: Column(
          children: [
            groveOn
                ? GrovePlant(asset: sculptPlantAt(asset.index), size: 84)
                : _Orb(asset, size: 84),
            const SizedBox(height: 8),
            Text(
              word,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: uText(14, FontWeight.w700),
            ),
            Text(
              price,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: uText(12, FontWeight.w500, color: U.muted),
            ),
          ],
        ),
      ),
    );
  }
}
