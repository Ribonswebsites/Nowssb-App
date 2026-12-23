/// NowssB Trending v2 — Store (Fashion #2).
/// Dot-to-dot rebuild on Instagram DgnJNzVGDZZ slide 1 LEFT:
/// * Bold Store header + orange bag subline + two 40pt frosted round buttons.
/// * Frosted search pill + inline warm orange "+ Request" pill.
/// * Featured TODAY'S DROP card with `assets/store/nowssb-store-mark.png`,
///   top-right stacked round buttons, floating frosted bar, and platform-neutral
///   "Buy now" (warm orange pill) + "Add to Cart" (frosted pill).
/// * Filter chips + 2-column Store edit grid using ONLY `nowssb-store-mark.png`.
library;

import 'package:flutter/material.dart';
import 'package:nowssb/widgets/nowssb_icon.dart';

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

  void _open(RmWordEntry e) => openAtelierWord(
        context,
        word: e.word,
        root: e.root,
        img: kTrendV2StoreMark,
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
    final shown = q.isEmpty
        ? inDept
        : inDept.where((e) => e.word.toLowerCase().contains(q) || e.root.toLowerCase().contains(q)).toList();
    final featured = all.isEmpty ? null : all[DateTime.now().day % (all.length < 6 ? all.length : 6)];
    final rows = (shown.length / 2).ceil();
    final bottom = NavClearance.of(context) > 0 ? NavClearance.of(context) : MediaQuery.paddingOf(context).bottom + 48;

    return Scaffold(
      key: const ValueKey('f2-store'),
      backgroundColor: Colors.white,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const Positioned.fill(child: TrendV2Backdrop()),
          SafeArea(
            bottom: false,
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header row (exact DgnJNzVGDZZ slide 1 left)
                        ListenableBuilder(
                          listenable: CartBag.instance,
                          builder: (_, __) => Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('Store', style: T2.h1, maxLines: 1, overflow: TextOverflow.ellipsis),
                                    const SizedBox(height: 3),
                                    Row(
                                      children: [
                                        const IconlyIcon(Icons.storefront_outlined, size: 13, color: T2.orange),
                                        const SizedBox(width: 5),
                                        Text('${all.length} words', style: T2.body),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              T2Round(
                                icon: Icons.favorite_border_rounded,
                                size: 40,
                                onTap: () => NwsbLinks.wishlist(context),
                              ),
                              const SizedBox(width: 8),
                              T2Round(
                                icon: Icons.shopping_bag_outlined,
                                size: 40,
                                badge: CartBag.instance.cartCount,
                                onTap: () => NwsbLinks.cart(context),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        // Frosted search pill + inline warm orange "+ Request" pill
                        T2Search(
                          controller: _search,
                          hint: 'Search words',
                          onChanged: (v) => setState(() => _q = v),
                          actionLabel: 'Request',
                          actionIcon: Icons.add_circle_outline_rounded,
                          onAction: () => NwsbLinks.requestWord(context),
                        ),
                        const SizedBox(height: 14),
                        // Filter chips
                        SizedBox(
                          height: 36,
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            physics: const BouncingScrollPhysics(),
                            children: [
                              T2Chip(label: 'All', active: _dept == 'All', onTap: () => setState(() => _dept = 'All')),
                              for (final c in cats) ...[
                                const SizedBox(width: 8),
                                T2Chip(
                                  label: c.label,
                                  active: _dept == c.label,
                                  onTap: () => setState(() => _dept = c.label),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        if (featured != null) ...[
                          _DropCard(
                            key: const ValueKey('f2-store-drop'),
                            entry: featured,
                            onOpen: () => _open(featured),
                          ),
                          const SizedBox(height: 22),
                        ],
                        T2Head(title: 'Recommended for you', eyebrow: '${shown.length} words'),
                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                ),
                if (shown.isEmpty)
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    sliver: SliverToBoxAdapter(
                      child: T2Box(
                        padding: const EdgeInsets.all(20),
                        child: Text('No words matching "$_q".', style: T2.body),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    sliver: SliverList.builder(
                      itemCount: rows,
                      itemBuilder: (_, r) {
                        final a = shown[r * 2];
                        final b = r * 2 + 1 < shown.length ? shown[r * 2 + 1] : null;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Row(
                            children: [
                              Expanded(child: _ProductTile(entry: a, onOpen: () => _open(a))),
                              const SizedBox(width: 12),
                              Expanded(
                                child: b == null
                                    ? const SizedBox.shrink()
                                    : _ProductTile(entry: b, onOpen: () => _open(b)),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                SliverToBoxAdapter(child: SizedBox(height: bottom)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DropCard extends StatelessWidget {
  const _DropCard({super.key, required this.entry, required this.onOpen});
  final RmWordEntry entry;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final id = 'word:${entry.word.toLowerCase()}';
    final price = StorePrices.instance.priceFor(id);
    final owned = price <= 0 || Entitlements.instance.ownsOrIncluded(id, price: price);

    return T2Box(
      radius: 26,
      padding: const EdgeInsets.all(10),
      onTap: onOpen,
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: SizedBox(
              height: 214,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  const T2LightArt(size: 120, tone: 2),
                  const Positioned(
                    left: 10,
                    top: 10,
                    child: T2Tag('TODAY\'S DROP', icon: Icons.local_fire_department_rounded, light: true),
                  ),
                  Positioned(
                    right: 10,
                    top: 10,
                    child: Column(
                      children: [
                        T2Round(
                          icon: Icons.favorite_border_rounded,
                          size: 36,
                          onTap: () => NwsbLinks.wishlist(context),
                        ),
                        const SizedBox(height: 8),
                        T2Round(icon: Icons.north_east_rounded, size: 36, onTap: onOpen),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 10,
                    right: 10,
                    bottom: 10,
                    child: T2Box(
                      radius: 18,
                      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                      color: const Color(0xDBFFFFFF),
                      child: Row(
                        children: [
                          const SizedBox(
                            width: 40,
                            height: 40,
                            child: T2StoreMark(radius: 10, padding: EdgeInsets.all(2)),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  entry.word,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(color: Color(0xFF18181B), fontSize: 16, fontWeight: FontWeight.w700),
                                ),
                                const SizedBox(height: 1),
                                Text(
                                  '${entry.root.isEmpty ? 'Word' : entry.root} · ${t2PriceLabel(id)}',
                                  style: T2.body,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          T2Round(icon: Icons.north_east_rounded, size: 38, light: true, onTap: onOpen),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: T2OrangePill(
                  label: owned ? 'Open' : 'Buy now',
                  onTap: owned
                      ? onOpen
                      : () => storeBuyNow(context, wordBagItem(name: entry.word, root: entry.root, img: kTrendV2StoreMark, price: price)),
                  height: 42,
                  expand: true,
                ),
              ),
              if (!owned) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: T2Button(
                    label: 'Add to Cart',
                    primary: false,
                    onTap: () => storeAddToCart(context, wordBagItem(name: entry.word, root: entry.root, img: kTrendV2StoreMark, price: price)),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _ProductTile extends StatelessWidget {
  const _ProductTile({required this.entry, required this.onOpen});
  final RmWordEntry entry;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final id = 'word:${entry.word.toLowerCase()}';
    final price = StorePrices.instance.priceFor(id);
    final owned = price <= 0 || Entitlements.instance.ownsOrIncluded(id, price: price);

    return T2Box(
      radius: 20,
      padding: const EdgeInsets.all(10),
      onTap: onOpen,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 1.04,
            child: Stack(
              fit: StackFit.expand,
              children: [
                const ClipRRect(borderRadius: BorderRadius.all(Radius.circular(14)), child: T2LightArt(size: 78, align: Alignment.center)),
                Positioned(right: 8, top: 8, child: T2Tag(t2PriceLabel(id), light: true)),
                Positioned(
                  right: 8,
                  bottom: 8,
                  child: T2Round(icon: Icons.north_east_rounded, size: 32, orange: true, onTap: onOpen),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(entry.word, style: T2.title, maxLines: 1, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 2),
          Text(
            entry.root.isEmpty ? 'Word' : entry.root,
            style: T2.body,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: T2Button(
              label: owned ? 'Open' : 'Buy now',
              compact: true,
              onTap: owned
                  ? onOpen
                  : () => storeBuyNow(context, wordBagItem(name: entry.word, root: entry.root, img: kTrendV2StoreMark, price: price)),
            ),
          ),
        ],
      ),
    );
  }
}
