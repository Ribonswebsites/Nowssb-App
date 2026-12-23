/// NowssB Trending v2 — Store (Ribon, Dec 23). A dark editorial magazine:
/// slim search, a featured drop spotlight with a subtle wave accent,
/// department chips, two-column matte product cards with Buy now and Add to
/// Cart, and Meaning Store / eBooks gateway tiles. Static editorial
/// backdrop, no background video, no platform store names.
library;

import 'package:flutter/material.dart';

import '../../data/cart_bag.dart';
import '../../data/entitlements.dart';
import '../../data/store_catalog.dart';
import '../../data/store_prices.dart';
import '../../shell/nav_shell.dart' show NavClearance;
import '../../shell/nwsb_links.dart';
import '../../theme/fashion_trending.dart';
import '../store/product_detail.dart' show openAtelierWord;
import '../store/store_actions.dart';
import '../ultra/ultra_tabs.dart' show ultraWordPic;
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

  void _open(RmWordEntry e) => openAtelierWord(
        context,
        word: e.word,
        root: e.root,
        img: ultraWordPic(e.word),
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
                    const Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('THE NOWSSB ISSUE', style: T2.eyebrow, maxLines: 1, overflow: TextOverflow.ellipsis),
                        SizedBox(height: 4),
                        Text('Store', style: TextStyle(color: Colors.white, fontSize: 34, height: 1, fontWeight: FontWeight.w700, letterSpacing: -1)),
                      ]),
                    ),
                    _CartButton(count: CartBag.instance.cartCount),
                  ]),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: Container(
                    height: 46,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xE6121318),
                      borderRadius: BorderRadius.circular(23),
                      border: Border.all(color: T2.line),
                    ),
                    child: Row(children: [
                      const Icon(Icons.search_rounded, color: T2.sub, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          key: const ValueKey('f2-store-search'),
                          controller: _search,
                          onChanged: (v) => setState(() => _q = v),
                          style: const TextStyle(color: Colors.white, fontSize: 14),
                          cursorColor: Colors.white,
                          decoration: const InputDecoration(
                            isCollapsed: true,
                            border: InputBorder.none,
                            hintText: 'Search words and meanings',
                            hintStyle: TextStyle(color: T2.muted, fontSize: 14),
                          ),
                        ),
                      ),
                      if (_q.isNotEmpty)
                        GestureDetector(
                          onTap: () => setState(() {
                            _search.clear();
                            _q = '';
                          }),
                          child: const Icon(Icons.close_rounded, color: T2.sub, size: 18),
                        ),
                    ]),
                  ),
                ),
              ),
              if (featured != null && q.isEmpty)
                SliverToBoxAdapter(child: _Drop(entry: featured, onOpen: () => _open(featured))),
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
                                ? _Product(key: ValueKey('f2-store-card-${r * 2 + c}'), entry: shown[r * 2 + c], onOpen: () => _open(shown[r * 2 + c]))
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
  Widget build(BuildContext context) => InkWell(
        key: const ValueKey('f2-store-cart'),
        onTap: () => NwsbLinks.cart(context),
        customBorder: const CircleBorder(),
        child: Stack(clipBehavior: Clip.none, children: [
          const T2Badge(Icons.shopping_bag_outlined, size: 44),
          if (count > 0)
            Positioned(
              right: -2,
              top: -2,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
                child: Text('$count', style: const TextStyle(color: Colors.black, fontSize: 10, fontWeight: FontWeight.w800)),
              ),
            ),
        ]),
      );
}

class _Drop extends StatelessWidget {
  const _Drop({required this.entry, required this.onOpen});
  final RmWordEntry entry;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final id = 'word:${entry.word.toLowerCase()}';
    final price = StorePrices.instance.priceFor(id);
    final pic = ultraWordPic(entry.word);
    final owned = Entitlements.instance.ownsOrIncluded(id, price: price);
    final inCart = CartBag.instance.inCart(id);
    final item = wordBagItem(name: entry.word, root: entry.root, img: pic, price: price);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Container(
        key: const ValueKey('f2-store-drop'),
        decoration: BoxDecoration(
          color: Colors.black,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: T2.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(
            height: 190,
            child: Stack(fit: StackFit.expand, children: [
              Image.asset(pic, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFF1A1B21))),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x00000000), Color(0xE6000000)],
                    stops: [0.35, 1],
                  ),
                ),
              ),
              Positioned(
                left: 16,
                top: 14,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                  child: const Text("TODAY'S DROP", style: TextStyle(color: Colors.black, fontSize: 10.5, fontWeight: FontWeight.w800, letterSpacing: 1)),
                ),
              ),
              Positioned(
                left: 16,
                right: 16,
                bottom: 12,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(entry.word, style: const TextStyle(color: Colors.white, fontSize: 30, height: 1, fontWeight: FontWeight.w700, letterSpacing: -0.6), maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 4),
                  Text('${entry.root.isEmpty ? 'Healing word' : entry.root} · ${t2PriceLabel(id)}', style: T2.body, maxLines: 1, overflow: TextOverflow.ellipsis),
                ]),
              ),
            ]),
          ),
          // The wave film as a thin emerald accent line under the picture.
          const T2WaveStrip(key: ValueKey('f2-store-drop-wave'), hue: TrendHue.emerald, height: 12),
          Padding(
            padding: const EdgeInsets.all(14),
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
  const _Product({super.key, required this.entry, required this.onOpen});
  final RmWordEntry entry;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final id = 'word:${entry.word.toLowerCase()}';
    final price = StorePrices.instance.priceFor(id);
    final pic = ultraWordPic(entry.word);
    final owned = Entitlements.instance.ownsOrIncluded(id, price: price);
    final inCart = CartBag.instance.inCart(id);
    final item = wordBagItem(name: entry.word, root: entry.root, img: pic, price: price);
    return T2Box(
      color: T2.card2,
      radius: 20,
      padding: const EdgeInsets.all(8),
      onTap: onOpen,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        AspectRatio(
          aspectRatio: 0.92,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.asset(pic, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFF1A1B21))),
          ),
        ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(children: [
            Expanded(child: Text(entry.word, style: T2.title, maxLines: 1, overflow: TextOverflow.ellipsis)),
            const SizedBox(width: 6),
            Text(t2PriceLabel(id), style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w700)),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 2, 4, 10),
          child: Text(entry.root.isEmpty ? 'Healing word' : entry.root, style: T2.body, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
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
            Icon(icon, color: Colors.white, size: 22),
            const Spacer(),
            const Icon(Icons.arrow_outward_rounded, color: T2.sub, size: 18),
          ]),
          const SizedBox(height: 26),
          Text(title, style: T2.title, maxLines: 1, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 3),
          Text(sub, style: T2.body, maxLines: 2, overflow: TextOverflow.ellipsis),
        ]),
      );
}
