/// Normal #2 — Ultra Simple: Practice, Sound Library and Store tabs, plus
/// the Meaning and eBook catalogues. Same pieces as the home: bold title,
/// flat search pill, pill filters, rounded image cards, plain rows.
library;

import 'package:flutter/material.dart';

import '../../data/cart_bag.dart';
import '../../data/content.dart';
import '../../data/day_part.dart';
import '../../data/entitlements.dart';
import '../../data/models.dart';
import '../../data/store_catalog.dart';
import '../../data/store_prices.dart';
import '../../data/word_origin.dart';
import '../../data/word_posters.dart';
import '../../shell/nav_shell.dart';
import '../poster/poster_kit.dart' show inr;
import '../practice.dart' show nwsbSlot;
import '../practice_player.dart';
import '../store/cart_pages.dart';
import '../store/product_detail.dart';
import '../store/store_actions.dart';
import '../store/store_word_page.dart' show storeWordFrontPicture, storeWordPicture;
import '../word_detail.dart';
import 'ultra_kit.dart';

const _kStoreMark = 'assets/store/nowssb-store-mark.png';

const _slotTitle = {
  'morning': 'Morning Ritual',
  'afternoon': 'Afternoon Session',
  'evening': 'Evening Practice',
  'night': 'Night Restoration',
};

String ultraWordPic(String word) =>
    storeWordFrontPicture(word, storeWordPicture(word, _kStoreMark));

void _push(BuildContext context, Widget page) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

Widget _cartAction(BuildContext context) => ListenableBuilder(
      listenable: CartBag.instance,
      builder: (context, _) => URoundIcon(
        icon: Icons.shopping_bag_outlined,
        tooltip: 'Cart',
        badge: CartBag.instance.cartCount,
        onTap: () => _push(context, const CartPage()),
      ),
    );

// ───────────────────────────── Practice ─────────────────────────────

class UltraPractice extends StatefulWidget {
  const UltraPractice({super.key});

  @override
  State<UltraPractice> createState() => _UltraPracticeState();
}

class _UltraPracticeState extends State<UltraPractice> {
  @override
  void initState() {
    super.initState();
    ContentStore.instance.addListener(_refresh);
  }

  @override
  void dispose() {
    ContentStore.instance.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final slot = nwsbSlot();
    final all = ContentStore.instance.library;
    final now = all.where((w) => w.time == slot || w.time == 'any').toList();
    final rest = all.where((w) => !now.contains(w)).toList();
    final session = now.isEmpty ? rest : now;
    final title = _slotTitle[slot] ?? 'Practice';

    void start(List<Word> words, String t) {
      if (words.isEmpty) return;
      _push(context, PracticePlayerScreen(words: words, title: t));
    }

    return Scaffold(
      key: const ValueKey('ultra-practice'),
      backgroundColor: U.bg,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const UTopBar(title: 'Practice'),
            if (session.isNotEmpty) ...[
              const USectionHead('Featured'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: AspectRatio(
                  aspectRatio: 1.05,
                  child: UFeatureCard(
                    image: wordPosterPath(session.first.word),
                    word: session.first.word,
                    stats: [
                      (Icons.schedule_rounded, title),
                      (Icons.graphic_eq_rounded, '${session.length} words'),
                    ],
                    primaryLabel: 'Start',
                    onPrimary: () => start(session, title),
                    secondaryLabel: 'Open',
                    onSecondary: () =>
                        _push(context, WordDetail(word: session.first)),
                    onTap: () => start(session, title),
                  ),
                ),
              ),
            ],
            USectionHead(
              'This session',
              onSeeAll: session.isEmpty ? null : () => start(session, title),
              seeAll: 'Play all',
            ),
            if (all.isEmpty)
              Padding(
                padding: const EdgeInsets.all(24),
                child: Text('Your words are loading.',
                    textAlign: TextAlign.center,
                    style: uText(14, FontWeight.w500, color: U.muted)),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  for (final w in now.isEmpty ? session : now)
                    URow(
                      title: w.word,
                      subtitle: w.organ.isNotEmpty ? w.organ : w.meaning,
                      image: wordPosterPath(w.word),
                      word: w.word,
                      onTap: () => _push(context, WordDetail(word: w)),
                    ),
                ],
              ),
            ),
            if (now.isNotEmpty && rest.isNotEmpty) ...[
              const USectionHead('Also today'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    for (final w in rest)
                      URow(
                        title: w.word,
                        subtitle: w.organ.isNotEmpty ? w.organ : w.meaning,
                        image: wordPosterPath(w.word),
                        word: w.word,
                        onTap: () => _push(context, WordDetail(word: w)),
                      ),
                  ],
                ),
              ),
            ],
            const UNavGap(),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────────── Library ─────────────────────────────

class UltraLibrary extends StatefulWidget {
  const UltraLibrary({super.key, this.embedded = true});
  final bool embedded;

  @override
  State<UltraLibrary> createState() => _UltraLibraryState();
}

class _UltraLibraryState extends State<UltraLibrary> {
  final _search = TextEditingController();
  String _q = '';
  String _filter = 'All';

  @override
  void initState() {
    super.initState();
    ContentStore.instance.addListener(_refresh);
  }

  @override
  void dispose() {
    ContentStore.instance.removeListener(_refresh);
    _search.dispose();
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final all = ContentStore.instance.library;
    final cats = <String>{for (final w in all) ...w.categories}
        .where((c) => c.trim().isNotEmpty)
        .take(8)
        .toList();
    final q = _q.trim().toLowerCase();
    final shown = all.where((w) {
      if (_filter != 'All' && !w.categories.contains(_filter)) return false;
      if (q.isEmpty) return true;
      return w.word.toLowerCase().contains(q) ||
          w.meaning.toLowerCase().contains(q) ||
          w.deva.contains(q);
    }).toList();

    return Scaffold(
      key: const ValueKey('ultra-library'),
      backgroundColor: U.bg,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            UTopBar(
              title: 'Sound Library',
              onBack: widget.embedded ? null : () => Navigator.of(context).maybePop(),
            ),
            USearch(
              controller: _search,
              hint: 'Search',
              onChanged: (v) => setState(() => _q = v),
            ),
            const SizedBox(height: 14),
            UChipRow(
              labels: ['All', ...cats],
              selected: _filter,
              onPick: (f) => setState(() => _filter = f),
            ),
            USectionHead(shown.isEmpty ? 'No words found' : '${shown.length} words',
                onSeeAll: shown.isEmpty
                    ? null
                    : () => _push(
                        context,
                        PracticePlayerScreen(
                            words: shown, title: 'Sound Library')),
                seeAll: 'Play all'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: shown.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 16,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.74,
                ),
                itemBuilder: (_, i) {
                  final w = shown[i];
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: UFeatureCard(
                          image: wordPosterPath(w.word),
                          word: w.word,
                          radius: 22,
                          primaryLabel: 'Practise',
                          onPrimary: () => _push(context,
                              PracticePlayerScreen(words: [w], title: w.word)),
                          secondaryLabel: 'Open',
                          onSecondary: () => _push(context, WordDetail(word: w)),
                          onTap: () => _push(context, WordDetail(word: w)),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(w.word,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: uText(14.5, FontWeight.w700)),
                      if (w.meaning.isNotEmpty)
                        Text(w.meaning,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: uText(12, FontWeight.w500, color: U.muted)),
                    ],
                  );
                },
              ),
            ),
            if (widget.embedded) const UNavGap() else const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────────── Store ─────────────────────────────

String _priceLabel(String id) {
  final p = StorePrices.instance.priceFor(id);
  if (p <= 0) return 'Free';
  if (Entitlements.instance.ownsOrIncluded(id, price: p)) return 'Owned';
  return inr(p);
}

class UltraStore extends StatefulWidget {
  const UltraStore({super.key});

  @override
  State<UltraStore> createState() => _UltraStoreState();
}

class _UltraStoreState extends State<UltraStore> {
  final _search = TextEditingController();
  String _q = '';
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
    _search.dispose();
    super.dispose();
  }

  bool _matches(RmWordEntry e) {
    final id = 'word:${e.word.toLowerCase()}';
    final price = StorePrices.instance.priceFor(id);
    final origin = wordOriginFor(e.word, e.root);
    final q = _q.trim().toLowerCase();
    if (q.isNotEmpty) {
      final hay =
          '${e.word} ${e.root} ${origin.country} ${origin.language} ${origin.currency}'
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

  void _open(RmWordEntry e) => openAtelierWord(
        context,
        word: e.word,
        root: e.root,
        img: ultraWordPic(e.word),
        price: StorePrices.instance.priceFor('word:${e.word.toLowerCase()}'),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const ValueKey('ultra-store'),
      backgroundColor: U.bg,
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: Listenable.merge(
              [CartBag.instance, Entitlements.instance, StorePrices.instance]),
          builder: (context, _) {
            final all = wordStoreEntries();
            final shown = all.where(_matches).toList();
            return ListView(
              padding: EdgeInsets.zero,
              children: [
                UTopBar(
                  title: 'Store',
                  actions: [
                    URoundIcon(
                      icon: Icons.favorite_border_rounded,
                      tooltip: 'Wishlist',
                      badge: CartBag.instance.wishCount,
                      onTap: () => _push(context, const WishlistPage()),
                    ),
                    _cartAction(context),
                  ],
                ),
                USearch(
                  controller: _search,
                  hint: 'Search',
                  onChanged: (v) => setState(() => _q = v),
                ),
                const SizedBox(height: 14),
                UChipRow(
                  labels: _filters,
                  selected: _filter,
                  onPick: (f) => setState(() => _filter = f),
                ),
                if (_q.isEmpty && _filter == 'All' && all.isNotEmpty) ...[
                  const USectionHead('Featured'),
                  SizedBox(
                    height: 236,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: all.length.clamp(0, 8),
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (_, i) => SizedBox(
                        width: 214,
                        child: _StoreFeatureCard(entry: all[i], onOpen: () => _open(all[i])),
                      ),
                    ),
                  ),
                ],
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: UPillButton(
                          label: 'Meaning Store',
                          height: 44,
                          light: false,
                          onTap: () => _push(context, const UltraMeaningStore()),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: UPillButton(
                          label: 'eBooks',
                          height: 44,
                          onTap: () => _push(context, const UltraEbooksStore()),
                        ),
                      ),
                    ],
                  ),
                ),
                USectionHead(shown.isEmpty ? 'Nothing here yet' : 'All words'),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: shown.length,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 16,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.72,
                    ),
                    itemBuilder: (_, i) => _StoreGridCard(
                      entry: shown[i],
                      onOpen: () => _open(shown[i]),
                    ),
                  ),
                ),
                const UNavGap(),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _StoreFeatureCard extends StatelessWidget {
  const _StoreFeatureCard({required this.entry, required this.onOpen});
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
    return UFeatureCard(
      image: pic,
      word: entry.word,
      stats: [
        (Icons.sell_outlined, _priceLabel(id)),
        if (entry.root.isNotEmpty) (Icons.public_rounded, entry.root),
      ],
      primaryLabel: owned ? 'Open' : 'Buy now',
      onPrimary: owned
          ? onOpen
          : () => storeBuyNow(context, item),
      secondaryLabel: owned ? 'Practise' : (inCart ? 'In Cart' : 'Add to Cart'),
      onSecondary: owned
          ? onOpen
          : inCart
              ? () => _push(context, const CartPage())
              : () => storeAddToCart(context, item),
      onTap: onOpen,
    );
  }
}

class _StoreGridCard extends StatelessWidget {
  const _StoreGridCard({required this.entry, required this.onOpen});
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: UFeatureCard(
            image: pic,
            word: entry.word,
            radius: 22,
            stats: [(Icons.sell_outlined, _priceLabel(id))],
            onTap: onOpen,
          ),
        ),
        const SizedBox(height: 8),
        Text(entry.word,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: uText(14.5, FontWeight.w700)),
        Text(entry.root,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: uText(12, FontWeight.w500, color: U.muted)),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _SmallBtn(
                label: owned ? 'Open' : 'Buy now',
                filled: true,
                onTap: owned ? onOpen : () => storeBuyNow(context, item),
              ),
            ),
            if (!owned) ...[
              const SizedBox(width: 6),
              Expanded(
                child: _SmallBtn(
                  label: inCart ? 'In Cart' : 'Add to Cart',
                  filled: false,
                  onTap: inCart
                      ? () => _push(context, const CartPage())
                      : () => storeAddToCart(context, item),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _SmallBtn extends StatelessWidget {
  const _SmallBtn({required this.label, required this.filled, required this.onTap});
  final String label;
  final bool filled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: 34,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          color: filled ? U.chipInk : U.chip,
          borderRadius: BorderRadius.circular(17),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(label,
            maxLines: 1,
            style: uText(11.5, FontWeight.w700,
                color: filled ? Colors.white : U.ink)),
        ),
      ),
    );
  }
}

// ───────────────────────── Meaning catalogue ─────────────────────────

class UltraMeaningStore extends StatefulWidget {
  const UltraMeaningStore({super.key});

  @override
  State<UltraMeaningStore> createState() => _UltraMeaningStoreState();
}

class _UltraMeaningStoreState extends State<UltraMeaningStore> {
  final _search = TextEditingController();
  String _q = '';
  String _filter = 'All';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cats = <String>{for (final m in kMsBaseMeanings) m.category}.toList();
    final q = _q.trim().toLowerCase();
    final shown = kMsBaseMeanings.where((m) {
      if (_filter != 'All' && m.category != _filter) return false;
      if (q.isEmpty) return true;
      return '${m.word} ${m.root} ${m.category}'.toLowerCase().contains(q);
    }).toList();
    return Scaffold(
      key: const ValueKey('ultra-meaning-store'),
      backgroundColor: U.bg,
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: Listenable.merge(
              [CartBag.instance, Entitlements.instance, StorePrices.instance]),
          builder: (context, _) => ListView(
            padding: EdgeInsets.zero,
            children: [
              UTopBar(
                title: 'Meaning Store',
                onBack: () => Navigator.of(context).maybePop(),
                actions: [_cartAction(context)],
              ),
              USearch(
                controller: _search,
                onChanged: (v) => setState(() => _q = v),
              ),
              const SizedBox(height: 14),
              UChipRow(
                labels: ['All', ...cats],
                selected: _filter,
                onPick: (f) => setState(() => _filter = f),
              ),
              USectionHead(shown.isEmpty ? 'Nothing found' : 'Meanings'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    for (final m in shown)
                      Builder(builder: (context) {
                        final id = 'meaning:${m.word.toLowerCase()}';
                        final item = meaningBagItem(
                            word: m.word, root: m.root, img: m.img, price: m.price);
                        final owned = Entitlements.instance
                            .ownsOrIncluded(id, price: StorePrices.instance.priceFor(id, shown: m.price));
                        final inCart = CartBag.instance.inCart(id);
                        return URow(
                          title: m.word,
                          subtitle: '${m.root} · ${_priceLabel(id)}',
                          image: m.img,
                          onTap: () => openMeaningDetail(context, m),
                          trailing: owned
                              ? null
                              : Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _SmallBtn(
                                      label: 'Buy now',
                                      filled: true,
                                      onTap: () => storeBuyNow(context, item),
                                    ),
                                    const SizedBox(width: 6),
                                    _SmallBtn(
                                      label: inCart ? 'In Cart' : 'Add to Cart',
                                      filled: false,
                                      onTap: inCart
                                          ? () => _push(context, const CartPage())
                                          : () => storeAddToCart(context, item),
                                    ),
                                  ],
                                ),
                        );
                      }),
                  ],
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}

// ───────────────────────── eBook catalogue ─────────────────────────

class UltraEbooksStore extends StatelessWidget {
  const UltraEbooksStore({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const ValueKey('ultra-ebooks-store'),
      backgroundColor: U.bg,
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: Listenable.merge(
              [CartBag.instance, Entitlements.instance, StorePrices.instance]),
          builder: (context, _) => ListView(
            padding: EdgeInsets.zero,
            children: [
              UTopBar(
                title: 'eBooks',
                onBack: () => Navigator.of(context).maybePop(),
                actions: [_cartAction(context)],
              ),
              const USectionHead('Books'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    for (final b in kEbBooks)
                      Builder(builder: (context) {
                        final id = 'ebook:${b.title.toLowerCase()}';
                        final item = ebookBagItem(
                            title: b.title, sub: b.sub, img: b.cover, price: b.price);
                        final owned = Entitlements.instance.ownsOrIncluded(id,
                            price: StorePrices.instance.priceFor(id, shown: b.price));
                        final inCart = CartBag.instance.inCart(id);
                        return URow(
                          title: b.title,
                          subtitle: '${b.sub} · ${_priceLabel(id)}',
                          image: b.cover,
                          onTap: () => openEbookDetail(context, b),
                          trailing: owned
                              ? null
                              : Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _SmallBtn(
                                      label: 'Buy now',
                                      filled: true,
                                      onTap: () => storeBuyNow(context, item),
                                    ),
                                    const SizedBox(width: 6),
                                    _SmallBtn(
                                      label: inCart ? 'In Cart' : 'Add to Cart',
                                      filled: false,
                                      onTap: inCart
                                          ? () => _push(context, const CartPage())
                                          : () => storeAddToCart(context, item),
                                    ),
                                  ],
                                ),
                        );
                      }),
                  ],
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}

// Keep the day-part import used (slot titles follow the hour).
// ignore: unused_element
String _dayPart() => dayPartFor(DayClock.now()).slot;
