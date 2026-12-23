/// NowssB Trending v2 — Store (Ribon, Dec 23), on a normal app's "find"
/// structure (Ribon's Instagram reference): title with round actions, a
/// search bar with a Request pill, department chips, one big featured photo
/// card with a frosted info bar, a two-column grid of photo cards with Buy
/// now and Add to Cart, and Meaning Store / eBooks gateways. NowssB frosted
/// glass over the static editorial backdrop; every card shows the Store's
/// real photography (never a text poster); no video; no platform names.
library;

import 'package:nowssb/widgets/nowssb_icon.dart';
import 'package:flutter/material.dart';

import '../../data/cart_bag.dart';
import '../../data/entitlements.dart';
import '../../data/store_catalog.dart';
import '../../data/store_prices.dart';
import '../../shell/nav_shell.dart' show NavClearance;
import '../../shell/nwsb_links.dart';
import '../store/product_detail.dart' show openAtelierWord;
import '../store/store_actions.dart';
import 'home_trending_v2.dart' show t2PriceLabel;
import 'trend_v2_kit.dart';

class TrendV2Store extends StatefulWidget {
  const TrendV2Store({super.key});
  @override
  State<TrendV2Store> createState() => _TrendV2StoreState();
}

class _TrendV2StoreState extends State<TrendV2Store> {
  final _search = TextEditingController();
  String _q = '';
  String _dept = 'All';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _open(RmWordEntry e, String pic) => openAtelierWord(
        context,
        word: e.word,
        root: e.root,
        img: pic,
        price: StorePrices.instance.priceFor('word:${e.word.toLowerCase()}'),
      );

  @override
  Widget build(BuildContext context) {
    final all = wordStoreEntries();
    final cats = kRmCategories.where((c) => c.words.isNotEmpty).take(6).toList();
    final inDept = _dept == 'All'
        ? all
        : [
            for (final c in cats)
              if (c.label == _dept) ...c.words,
          ];
    final q = _q.trim().toLowerCase();
    final shown = q.isEmpty ? inDept : inDept.where((e) => e.word.toLowerCase().contains(q) || e.root.toLowerCase().contains(q)).toList();
    final featured = all.isEmpty ? null : all[DateTime.now().day % (all.length < 6 ? all.length : 6)];
    final rows = (shown.length / 2).ceil();
    // One distinct Store photo per card on the page.
    final photos = t2PhotoMap([if (featured != null && q.isEmpty) 'drop:${featured.word}', for (final e in shown) e.word]);
    String pic(RmWordEntry e) => photos[e.word] ?? t2WordPhoto(e.word);
    final bottom = NavClearance.of(context) > 0 ? NavClearance.of(context) : MediaQuery.paddingOf(context).bottom + 48;

    return Scaffold(
      key: const ValueKey('f2-store'),
      backgroundColor: Colors.black,
      body: Stack(fit: StackFit.expand, children: [
        const Positioned.fill(child: TrendV2Backdrop()),
        SafeArea(
          bottom: false,
          child: ListenableBuilder(
            listenable: Listenable.merge([CartBag.instance, Entitlements.instance]),
            builder: (context, _) => CustomScrollView(slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 16, 0),
                  child: Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('Store', style: T2.h1, maxLines: 1, overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 4),
                        Row(children: [
                          const IconlyIcon(Icons.storefront_outlined, size: 14, color: Color(0xFFFF8A3D)),
                          const SizedBox(width: 4),
                          Flexible(child: Text('${all.length} words', style: T2.body, maxLines: 1, overflow: TextOverflow.ellipsis)),
                        ]),
                      ]),
                    ),
                    T2Round(Icons.favorite_border_rounded, key: const ValueKey('f2-store-wishlist'), tooltip: 'Wishlist', onTap: () => NwsbLinks.wishlist(context)),
                    const SizedBox(width: 8),
                    _CartButton(count: CartBag.instance.cartCount),
                  ]),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                  child: T2Search(
                    key: const ValueKey('f2-store-search'),
                    controller: _search,
                    hint: 'Search words',
                    onChanged: (v) => setState(() => _q = v),
                    action: 'Request',
                    onAction: () => NwsbLinks.requestWord(context),
                  ),
                ),
              ),
              if (featured != null && q.isEmpty)
                SliverToBoxAdapter(child: _Drop(entry: featured, pic: photos['drop:${featured.word}'] ?? t2WordPhoto(featured.word), onOpen: () => _open(featured, photos['drop:${featured.word}'] ?? t2WordPhoto(featured.word)))),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 60,
                  child: ListView(
                    key: const ValueKey('f2-store-depts'),
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
                    children: [
                      for (final d in ['All', for (final c in cats) c.label]) ...[
                        T2Chip(d, selected: d == _dept, onTap: () => setState(() => _dept = d)),
                        const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: T2Head(q.isEmpty ? 'The edit' : 'Results', eyebrow: '${shown.length} words', padding: const EdgeInsets.fromLTRB(20, 14, 12, 10)),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverList.builder(
                  itemCount: rows,
                  itemBuilder: (context, r) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: IntrinsicHeight(
                      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        for (var c = 0; c < 2; c++) ...[
                          if (c == 1) const SizedBox(width: 12),
                          Expanded(
                            child: r * 2 + c < shown.length
                                ? _Product(key: ValueKey('f2-store-card-${r * 2 + c}'), entry: shown[r * 2 + c], pic: pic(shown[r * 2 + c]), onOpen: () => _open(shown[r * 2 + c], pic(shown[r * 2 + c])))
                                : const SizedBox.shrink(),
                          ),
                        ],
                      ]),
                    ),
                  ),
                ),
              ),
              const SliverToBoxAdapter(child: T2Head('More to own', eyebrow: 'Departments', padding: EdgeInsets.fromLTRB(20, 18, 12, 10))),
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(16, 0, 16, bottom + 24),
                  child: Row(children: [
                    Expanded(
                      child: _Gateway(
                        key: const ValueKey('f2-store-meanings'),
                        icon: Icons.auto_stories_outlined,
                        title: 'Meaning Store',
                        sub: 'What every word carries',
                        glow: const Color(0xFF18C29C),
                        onTap: () => NwsbLinks.meanings(context),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _Gateway(
                        key: const ValueKey('f2-store-ebooks'),
                        icon: Icons.menu_book_outlined,
                        title: 'eBooks',
                        sub: 'Read the science of sound',
                        glow: const Color(0xFFFFB02E),
                        onTap: () => NwsbLinks.ebooks(context),
                      ),
                    ),
                  ]),
                ),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _CartButton extends StatelessWidget {
  const _CartButton({required this.count});
  final int count;
  @override
  Widget build(BuildContext context) => T2Round(
        Icons.shopping_bag_outlined,
        key: const ValueKey('f2-store-cart'),
        tooltip: 'Cart',
        badge: count,
        onTap: () => NwsbLinks.cart(context),
      );
}

class _Drop extends StatelessWidget {
  const _Drop({required this.entry, required this.pic, required this.onOpen});
  final RmWordEntry entry;
  final String pic;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final id = 'word:${entry.word.toLowerCase()}';
    final price = StorePrices.instance.priceFor(id);
    final owned = Entitlements.instance.ownsOrIncluded(id, price: price);
    final inCart = CartBag.instance.inCart(id);
    final item = wordBagItem(name: entry.word, root: entry.root, img: pic, price: price);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: T2Box(
        key: const ValueKey('f2-store-drop'),
        radius: 28,
        padding: const EdgeInsets.all(8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          GestureDetector(
            onTap: onOpen,
            child: AspectRatio(
              aspectRatio: 1.2,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: Stack(fit: StackFit.expand, children: [
                  T2Photo(pic, key: const ValueKey('f2-store-drop-photo')),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x33000000), Color(0x00000000), Color(0x66000000)],
                        stops: [0, 0.5, 1],
                      ),
                    ),
                  ),
                  const Positioned(left: 12, top: 12, child: T2Tag("TODAY'S DROP", icon: Icons.local_fire_department_rounded, light: true)),
                  Positioned(
                    left: 10,
                    right: 10,
                    bottom: 10,
                    child: T2Box(
                      radius: 20,
                      color: const Color(0xA60B0B0E),
                      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
                      child: Row(children: [
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(entry.word, style: T2.h2, maxLines: 1, overflow: TextOverflow.ellipsis),
                            const SizedBox(height: 2),
                            Text('${entry.root.isEmpty ? 'Word' : entry.root} · ${t2PriceLabel(id)}', style: T2.body, maxLines: 1, overflow: TextOverflow.ellipsis),
                          ]),
                        ),
                        const SizedBox(width: 10),
                        InkWell(
                          onTap: onOpen,
                          customBorder: const CircleBorder(),
                          child: Container(
                            width: 42,
                            height: 42,
                            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                            child: const IconlyIcon(Icons.arrow_outward_rounded, color: Colors.black, size: 20),
                          ),
                        ),
                      ]),
                    ),
                  ),
                ]),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 10, 4, 4),
            child: Row(children: [
              Expanded(
                child: T2Button(owned ? 'Open' : 'Buy now', key: const ValueKey('f2-store-drop-buy'), onTap: owned ? onOpen : () => storeBuyNow(context, item)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: T2Button(
                  owned ? 'Details' : (inCart ? 'In Cart' : 'Add to Cart'),
                  key: const ValueKey('f2-store-drop-cart'),
                  solid: false,
                  onTap: owned ? onOpen : (inCart ? () => NwsbLinks.cart(context) : () => storeAddToCart(context, item)),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _Product extends StatelessWidget {
  const _Product({super.key, required this.entry, required this.pic, required this.onOpen});
  final RmWordEntry entry;
  final String pic;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final id = 'word:${entry.word.toLowerCase()}';
    final price = StorePrices.instance.priceFor(id);
    final owned = Entitlements.instance.ownsOrIncluded(id, price: price);
    final inCart = CartBag.instance.inCart(id);
    final item = wordBagItem(name: entry.word, root: entry.root, img: pic, price: price);
    return T2Box(
      radius: 22,
      padding: const EdgeInsets.all(8),
      onTap: onOpen,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        AspectRatio(
          aspectRatio: 0.95,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Stack(fit: StackFit.expand, children: [
              T2Photo(pic),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x00000000), Color(0xB3000000)],
                    stops: [0.45, 1],
                  ),
                ),
              ),
              Positioned(right: 8, top: 8, child: T2Tag(t2PriceLabel(id), light: true)),
              Positioned(
                left: 10,
                right: 10,
                bottom: 8,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(entry.word, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700), maxLines: 1, overflow: TextOverflow.ellipsis),
                  Text(entry.root.isEmpty ? 'Word' : entry.root, style: const TextStyle(color: Color(0xCCFFFFFF), fontSize: 11), maxLines: 1, overflow: TextOverflow.ellipsis),
                ]),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 10),
        const Spacer(),
        T2Button(owned ? 'Open' : 'Buy now', dense: true, height: 34, onTap: owned ? onOpen : () => storeBuyNow(context, item)),
        const SizedBox(height: 6),
        T2Button(
          owned ? 'Practise' : (inCart ? 'In Cart' : 'Add to Cart'),
          dense: true,
          height: 34,
          solid: false,
          onTap: owned ? onOpen : (inCart ? () => NwsbLinks.cart(context) : () => storeAddToCart(context, item)),
        ),
      ]),
    );
  }
}

class _Gateway extends StatelessWidget {
  const _Gateway({super.key, required this.icon, required this.title, required this.sub, required this.glow, required this.onTap});
  final IconData icon;
  final String title;
  final String sub;
  final Color glow;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => T2Box(
        color: T2.deep,
        glow: glow,
        glowAt: Alignment.bottomRight,
        radius: 20,
        onTap: onTap,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            IconlyIcon(icon, color: Colors.white, size: 22),
            const Spacer(),
            const IconlyIcon(Icons.arrow_outward_rounded, color: T2.sub, size: 18),
          ]),
          const SizedBox(height: 26),
          Text(title, style: T2.title, maxLines: 1, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 3),
          Text(sub, style: T2.body, maxLines: 2, overflow: TextOverflow.ellipsis),
        ]),
      );
}
