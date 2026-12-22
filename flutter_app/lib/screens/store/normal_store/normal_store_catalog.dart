/// Normal-home Word Store, Meaning Store, and eBooks Store — exact dot-to-dot
/// match to Instagram reel DhK882ltxsf (Frame 3 / scene_11_029.75s.jpg):
///   · Solid off-white (#F4F4F2) background, ZERO video.
///   · Top circular back arrow + centered condensed uppercase Anton header.
///   · 2-column alternating terracotta (#A84C21) & forest green (#17402D)
///     rounded 24px cards with flippable artwork, wishlist heart, and
///     translucent pill action bar with crisp white circular '+' button.
///   · Black active / white inactive category filter pills.
///   · Floating white pill bottom navigation bar.
library;

import 'package:flutter/material.dart';

import '../../../data/app_haptics.dart';
import '../../../data/cart_bag.dart';
import '../../../data/content.dart';
import '../../../data/entitlements.dart';
import '../../../data/store_catalog.dart';
import '../../../data/store_prices.dart';
import '../../../data/word_origin.dart';
import '../../poster/poster_kit.dart' show inr;
import '../cart_pages.dart';
import '../product_detail.dart';
import '../store_actions.dart';
import '../store_art.dart';
import '../store_word_page.dart' show storeWordFrontPicture, storeWordPicture;
import 'normal_store_theme.dart';

// ── Normal Word Store (WordAtelierScreen) ───────────────────────────────────
class NormalWordStoreScreen extends StatefulWidget {
  const NormalWordStoreScreen({super.key});

  @override
  State<NormalWordStoreScreen> createState() => _NormalWordStoreScreenState();
}

class _NormalWordStoreScreenState extends State<NormalWordStoreScreen> {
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

  List<RmWordEntry> _filtered(List<RmWordEntry> all) {
    if (_filter == 'All' && _query.trim().isEmpty) return all;
    return [
      for (final e in all)
        if (_matches(e)) e,
    ];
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

  @override
  Widget build(BuildContext context) {
    return NormalStoreFilmGuard(
      child: Scaffold(
        key: const ValueKey('normal-word-store'),
        backgroundColor: kReelCanvas,
        body: ListenableBuilder(
          listenable: Listenable.merge([
            CartBag.instance,
            Entitlements.instance,
            StorePrices.instance,
          ]),
          builder: (context, _) {
            final all = wordStoreEntries();
            final shown = _filtered(all);
            final cartCount = CartBag.instance.cart.length;

            return Stack(
              children: [
                CustomScrollView(
                  physics: const BouncingScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          NormalStoreRichHeader(
                            title: 'WORD STORE',
                            eyebrow: 'ALL 3 STAGES · SOUND PRACTICE',
                            subtitle:
                                'Tap any card stack to flip between Store, Word Visual & Word Face.',
                            categoryWord:
                                shown.isNotEmpty ? shown.first.word : 'Ohayo',
                            categoryRoot: shown.isNotEmpty
                                ? shown.first.root
                                : 'Natural Origin',
                            telemetryLabel:
                                'WORD STORE · ${all.length} WORDS',
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                            child: NormalStoreSearchFilterBar(
                              controller: _searchCtrl,
                              query: _query,
                              onQueryChanged: (v) => setState(() => _query = v),
                              filters: _filters,
                              selectedFilter: _filter,
                              onFilterSelected: (v) =>
                                  setState(() => _filter = v),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (shown.isEmpty)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
                          child: _EmptyFilterCard(
                            label: 'No words match "$_filter"',
                            onReset: () => setState(() => _filter = 'All'),
                          ),
                        ),
                      )
                    else
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
                        sliver: SliverGrid(
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            mainAxisExtent: 302,
                          ),
                          delegate: SliverChildBuilderDelegate(
                            (context, i) {
                              final e = shown[i];
                              final id = 'word:${e.word.toLowerCase()}';
                              final price = StorePrices.instance.priceFor(id);
                              final owned = Entitlements.instance
                                  .ownsOrIncluded(id, price: price);
                              final inCart = CartBag.instance.inCart(id);
                              final wished = CartBag.instance.inWish(id);
                              final pic = storeWordFrontPicture(
                                e.word,
                                storeWordPicture(e.word, kNowssbStoreMark),
                              );
                              final origin = wordOriginFor(e.word, e.root);
                              final bagItem = wordBagItem(
                                name: e.word,
                                root: e.root,
                                img: pic,
                                price: price,
                              );
                              return NormalStoreGridCard(
                                word: e.word,
                                subtitle: origin.language,
                                priceLabel: price <= 0 ? 'Free' : inr(price),
                                frontImage: pic,
                                backgroundColor: kReelCardBlack,
                                country: origin.country,
                                wished: wished,
                                inCart: inCart,
                                owned: owned,
                                onOpen: () => openAtelierWord(
                                  context,
                                  word: e.word,
                                  root: e.root,
                                  img: pic,
                                  price: price,
                                ),
                                onToggleWish: () {
                                  AppHaptics.selection();
                                  if (wished) {
                                    CartBag.instance.removeWishlist(id);
                                  } else {
                                    CartBag.instance.addWishlist(bagItem);
                                  }
                                },
                                onBuy: () {
                                  AppHaptics.selection();
                                  storeBuyNow(context, bagItem);
                                },
                                onPrimaryAction: () {
                                  AppHaptics.selection();
                                  if (owned) {
                                    openAtelierWord(
                                      context,
                                      word: e.word,
                                      root: e.root,
                                      img: pic,
                                      price: price,
                                    );
                                  } else if (inCart) {
                                    CartBag.instance.removeCart(id);
                                  } else {
                                    storeAddToCart(context, bagItem);
                                  }
                                },
                              );
                            },
                            childCount: shown.length,
                          ),
                        ),
                      ),
                    if (cartCount > 0)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                          child: NormalStoreNotchedTicket(
                            title: 'Your cart',
                            subtitle:
                                '$cartCount ${cartCount == 1 ? 'item' : 'items'} ready',
                            priceLabel:
                                checkoutTotalLabel(CartBag.instance.cart),
                            ctaLabel: 'Open Cart & Checkout',
                            ctaIcon: Icons.shopping_bag_outlined,
                            onCta: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                  builder: (_) => const CartPage()),
                            ),
                          ),
                        ),
                      ),
                    const SliverToBoxAdapter(child: SizedBox(height: 100)),
                  ],
                ),
                const Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: NormalStoreBottomNav(active: NormalStoreTab.words),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

// ── Normal Meaning Store (MeaningStoreScreen) ───────────────────────────────
class NormalMeaningStoreScreen extends StatefulWidget {
  const NormalMeaningStoreScreen({super.key});

  @override
  State<NormalMeaningStoreScreen> createState() =>
      _NormalMeaningStoreScreenState();
}

class _NormalMeaningStoreScreenState extends State<NormalMeaningStoreScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  String _filter = 'All';
  static const _filters = [
    'All',
    'Japanese',
    'Sanskrit',
    'Azerbaijani',
    'Owned',
  ];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<MsMeaning> _allMeanings() {
    final baseByKey = {
      for (final m in kMsBaseMeanings) m.key.toLowerCase(): m
    };
    final liveByKey = {
      for (final m in ContentStore.instance.meanings) m.key.toLowerCase(): m,
    };
    final out = <MsMeaning>[];
    for (final entry in wordStoreEntries()) {
      final key = entry.word.trim().toLowerCase();
      final base = baseByKey[key];
      final live = liveByKey[key];
      final price = StorePrices.instance.priceFor(
        'meaning:$key',
        shown: (live != null && live.price > 0)
            ? live.price
            : (base != null && base.price > 0 ? base.price : null),
      );
      out.add(
        MsMeaning(
          word: entry.word,
          key: key,
          root: base?.root ??
              (live != null && live.sub.isNotEmpty ? live.sub : entry.root),
          category: 'Meanings',
          price: price,
          img: '',
        ),
      );
    }
    return out;
  }

  bool _matches(MsMeaning m) {
    final id = 'meaning:${m.word.toLowerCase()}';
    final origin = wordOriginFor(m.word, m.root);
    final q = _query.trim().toLowerCase();
    if (q.isNotEmpty) {
      final hay =
          '${m.word} ${m.root} ${origin.country} ${origin.capital} ${origin.language} ${origin.currency}'
              .toLowerCase();
      if (!hay.contains(q)) return false;
    }
    if (_filter == 'All') return true;
    return switch (_filter) {
      'Japanese' => origin.language.toLowerCase().contains('japanese'),
      'Sanskrit' => origin.language.toLowerCase().contains('sanskrit') ||
          origin.language.toLowerCase().contains('hindi'),
      'Azerbaijani' => origin.country.toLowerCase().contains('azerbaijan') ||
          origin.language.toLowerCase().contains('azerbaijani'),
      'Owned' => Entitlements.instance.ownsOrIncluded(id, price: m.price),
      _ => true,
    };
  }

  @override
  Widget build(BuildContext context) {
    return NormalStoreFilmGuard(
      child: Scaffold(
        key: const ValueKey('normal-meaning-store'),
        backgroundColor: kReelCanvas,
        body: ListenableBuilder(
          listenable: Listenable.merge([
            CartBag.instance,
            Entitlements.instance,
            StorePrices.instance,
          ]),
          builder: (context, _) {
            final shown = [
              for (final m in _allMeanings())
                if (_matches(m)) m,
            ];

            return Stack(
              children: [
                CustomScrollView(
                  physics: const BouncingScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          NormalStoreRichHeader(
                            title: 'MEANING STORE',
                            eyebrow: 'ORIGINS · COUNTRIES & ROOTS',
                            subtitle:
                                'Explore etymology, country origins, and 3-card word visuals.',
                            categoryWord:
                                shown.isNotEmpty ? shown.first.word : 'Prana',
                            categoryRoot: shown.isNotEmpty
                                ? shown.first.root
                                : 'Sanskrit',
                            telemetryLabel:
                                'MEANING STORE · ${shown.length} ORIGINS',
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                            child: NormalStoreSearchFilterBar(
                              controller: _searchCtrl,
                              query: _query,
                              onQueryChanged: (v) => setState(() => _query = v),
                              filters: _filters,
                              selectedFilter: _filter,
                              onFilterSelected: (v) =>
                                  setState(() => _filter = v),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (shown.isEmpty)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
                          child: _EmptyFilterCard(
                            label: 'No meanings match "$_filter"',
                            onReset: () => setState(() => _filter = 'All'),
                          ),
                        ),
                      )
                    else
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
                        sliver: SliverGrid(
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            mainAxisExtent: 302,
                          ),
                          delegate: SliverChildBuilderDelegate(
                            (context, i) {
                              final m = shown[i];
                              final id = 'meaning:${m.word.toLowerCase()}';
                              final owned = Entitlements.instance
                                  .ownsOrIncluded(id, price: m.price);
                              final inCart = CartBag.instance.inCart(id);
                              final wished = CartBag.instance.inWish(id);
                              final pic = storeWordFrontPicture(
                                m.word,
                                storeWordPicture(m.word, kNowssbStoreMark),
                              );
                              final origin = wordOriginFor(m.word, m.root);
                              final bagItem = meaningBagItem(
                                word: m.word,
                                root: m.root,
                                img: pic,
                                price: m.price,
                              );
                              return NormalStoreGridCard(
                                word: m.word,
                                subtitle: origin.country,
                                priceLabel:
                                    m.price <= 0 ? 'Free' : inr(m.price),
                                frontImage: pic,
                                backgroundColor: kReelCardBlack,
                                country: origin.country,
                                meaning: true,
                                wished: wished,
                                inCart: inCart,
                                owned: owned,
                                onOpen: () => openMeaningDetail(context, m),
                                onToggleWish: () {
                                  AppHaptics.selection();
                                  if (wished) {
                                    CartBag.instance.removeWishlist(id);
                                  } else {
                                    CartBag.instance.addWishlist(bagItem);
                                  }
                                },
                                onBuy: () {
                                  AppHaptics.selection();
                                  storeBuyNow(context, bagItem);
                                },
                                onPrimaryAction: () {
                                  AppHaptics.selection();
                                  if (owned) {
                                    openMeaningDetail(context, m);
                                  } else if (inCart) {
                                    CartBag.instance.removeCart(id);
                                  } else {
                                    storeAddToCart(context, bagItem);
                                  }
                                },
                              );
                            },
                            childCount: shown.length,
                          ),
                        ),
                      ),
                    const SliverToBoxAdapter(child: SizedBox(height: 100)),
                  ],
                ),
                const Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: NormalStoreBottomNav(active: NormalStoreTab.meanings),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

// ── Normal eBooks Store (EbooksStoreScreen) ─────────────────────────────────
class NormalEbooksStoreScreen extends StatelessWidget {
  const NormalEbooksStoreScreen({super.key});

  List<EbBook> get _books {
    final live = ContentStore.instance.books;
    if (live.isEmpty) return kEbBooks;
    final keys = {for (final b in kEbBooks) b.key};
    final merged = [...kEbBooks];
    for (final b in live) {
      if (!keys.contains(b.key)) {
        merged.add(
          EbBook(
            key: b.key,
            title: b.title,
            sub: b.sub,
            price: b.price,
            cover: b.cover.isNotEmpty ? b.cover : kEbBooks.first.cover,
            about: b.sub,
            contents: const ['Published from the NowssB studio'],
          ),
        );
      }
    }
    return merged;
  }

  @override
  Widget build(BuildContext context) {
    return NormalStoreFilmGuard(
      child: Scaffold(
        key: const ValueKey('normal-ebooks-store'),
        backgroundColor: kReelCanvas,
        body: ListenableBuilder(
          listenable: Listenable.merge([
            CartBag.instance,
            Entitlements.instance,
            StorePrices.instance,
          ]),
          builder: (context, _) {
            final books = _books;
            return Stack(
              children: [
                CustomScrollView(
                  physics: const BouncingScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(
                      child: SafeArea(
                        bottom: false,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                          child: const _CatalogHeader(title: 'EBOOKS STORE'),
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 108),
                      sliver: SliverGrid(
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          mainAxisExtent: 302,
                        ),
                        delegate: SliverChildBuilderDelegate(
                          (context, i) {
                            final b = books[i];
                            final id = 'ebook:${b.title.toLowerCase()}';
                            final price = StorePrices.instance
                                .priceFor(id, shown: b.price);
                            final owned = Entitlements.instance
                                .ownsOrIncluded(id, price: price);
                            final inCart = CartBag.instance.inCart(id);
                            final wished = CartBag.instance.inWish(id);
                            final bagItem = ebookBagItem(
                              title: b.title,
                              sub: b.sub,
                              img: b.cover,
                              price: price,
                            );
                            return NormalStoreGridCard(
                              word: b.title,
                              subtitle: 'eBook',
                              priceLabel: price <= 0 ? 'Free' : inr(price),
                              frontImage: b.cover,
                              cutout: false,
                              showFlagStripe: false,
                              backgroundColor: kReelCardBlack,
                              wished: wished,
                              inCart: inCart,
                              owned: owned,
                              onOpen: () => openEbookDetail(context, b),
                              onToggleWish: () {
                                AppHaptics.selection();
                                if (wished) {
                                  CartBag.instance.removeWishlist(id);
                                } else {
                                  CartBag.instance.addWishlist(bagItem);
                                }
                              },
                              onPrimaryAction: () {
                                AppHaptics.selection();
                                if (owned) {
                                  openEbookDetail(context, b);
                                } else if (inCart) {
                                  CartBag.instance.removeCart(id);
                                } else {
                                  storeAddToCart(context, bagItem);
                                }
                              },
                            );
                          },
                          childCount: books.length,
                        ),
                      ),
                    ),
                  ],
                ),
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

class _CatalogHeader extends StatelessWidget {
  const _CatalogHeader({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        NormalStoreCircleButton(
          icon: Icons.arrow_back_rounded,
          semanticLabel: 'Back',
          onTap: () => Navigator.of(context).pop(),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.center,
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: reelDisplay(size: 24, color: kReelBlack, height: 1.0),
            ),
          ),
        ),
        const SizedBox(width: 52),
      ],
    );
  }
}

class _FilterPillRow extends StatelessWidget {
  const _FilterPillRow({
    required this.options,
    required this.selected,
    required this.onSelect,
  });

  final List<String> options;
  final String selected;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: options.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final label = options[i];
          final active = label == selected;
          return GestureDetector(
            onTap: () => onSelect(label),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                color: active ? kReelBlack : kReelWhite,
                borderRadius: BorderRadius.circular(999),
                boxShadow: active
                    ? null
                    : const [
                        BoxShadow(
                          color: Color(0x0B000000),
                          blurRadius: 10,
                          offset: Offset(0, 3),
                        ),
                      ],
              ),
              alignment: Alignment.center,
              child: Text(
                label,
                style: TextStyle(
                  color: active ? kReelWhite : kReelBlack,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _EmptyFilterCard extends StatelessWidget {
  const _EmptyFilterCard({required this.label, required this.onReset});
  final String label;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: kReelWhite,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: kReelBlack,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: onReset,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 11),
              decoration: BoxDecoration(
                color: kReelBlack,
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Text(
                'Show All',
                style: TextStyle(
                  color: kReelWhite,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
