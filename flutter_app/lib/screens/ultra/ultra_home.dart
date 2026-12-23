/// Normal #2 — Ultra Simple home, laid out like the left phone on slide 4
/// of the reference: bold title + bell + menu, flat search pill, pill
/// filters, a "Featured" sideways row of image cards with stat pills and a
/// white + dark button pair, then a "Trending now" wide card, and plain rows
/// for the rest of NowssB. No background video.
library;

import 'package:flutter/material.dart';

import '../../data/cart_bag.dart';
import '../../data/content.dart';
import '../../data/models.dart';
import '../../data/notifications.dart';
import '../../data/practice_progress.dart';
import '../../data/store_catalog.dart';
import '../../data/store_prices.dart';
import '../../data/word_posters.dart';
import '../../shell/nav_shell.dart';
import '../../widgets/home_menu_drawer.dart';
import '../notifications_sheet.dart';
import '../poster/poster_kit.dart' show inr;
import '../practice_player.dart';
import '../store/cart_pages.dart';
import '../store/ebooks_store.dart';
import '../store/meaning_store.dart';
import '../store/product_detail.dart';
import '../store/store_actions.dart';
import '../store/store_word_page.dart' show storeWordFrontPicture, storeWordPicture;
import '../subscription.dart';
import '../word_detail.dart';
import '../../features/earn/earnings_screen.dart';
import 'ultra_kit.dart';

const _kStoreMark = 'assets/store/nowssb-store-mark.png';

class UltraHome extends StatefulWidget {
  const UltraHome({super.key});

  @override
  State<UltraHome> createState() => _UltraHomeState();
}

class _UltraHomeState extends State<UltraHome> {
  final _search = TextEditingController();
  String _query = '';
  String _filter = 'Trending';

  static const _filters = ['Trending', 'Words', 'Meanings', 'eBooks', 'Practice'];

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

  void _go(int tab) => NavScope.goTo(context, tab);

  void _push(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  String _pic(String word) =>
      storeWordFrontPicture(word, storeWordPicture(word, _kStoreMark));

  void _openWord(Word w) => _push(WordDetail(word: w));

  void _practise(List<Word> words, String title) {
    if (words.isEmpty) {
      _go(1);
      return;
    }
    _push(PracticePlayerScreen(words: words, title: title));
  }

  void _pickFilter(String f) {
    setState(() => _filter = f);
    switch (f) {
      case 'Meanings':
        _push(const MeaningStoreScreen());
      case 'eBooks':
        _push(const EbooksStoreScreen());
      case 'Practice':
        _go(1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final all = ContentStore.instance.library;
    final q = _query.trim().toLowerCase();
    final results = q.isEmpty
        ? const <Word>[]
        : all
            .where((w) =>
                w.word.toLowerCase().contains(q) ||
                w.meaning.toLowerCase().contains(q) ||
                w.deva.contains(q))
            .toList();
    final featured = _filter == 'Words'
        ? all
        : [...all.where((w) => w.time == 'any' || w.time.isEmpty), ...all.where((w) => w.time != 'any' && w.time.isNotEmpty)];
    final store = wordStoreEntries();

    return Scaffold(
      key: const ValueKey('ultra-home'),
      backgroundColor: U.bg,
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: Listenable.merge(
              [NotifStore.instance, CartBag.instance, PracticeProgress.instance]),
          builder: (context, _) => ListView(
            padding: EdgeInsets.zero,
            children: [
              UTopBar(
                title: 'Explore words',
                actions: [
                  URoundIcon(
                    icon: Icons.notifications_none_rounded,
                    tooltip: 'Notifications',
                    badge: NotifStore.instance.unreadCount,
                    onTap: () => showNotificationsSheet(context),
                  ),
                  URoundIcon(
                    icon: Icons.menu_rounded,
                    tooltip: 'Menu',
                    onTap: () => showHomeMenuDrawer(context, goTab: _go),
                  ),
                ],
              ),
              USearch(
                controller: _search,
                hint: 'Search',
                onChanged: (v) => setState(() => _query = v),
              ),
              const SizedBox(height: 14),
              UChipRow(
                labels: _filters,
                selected: _filter,
                onPick: _pickFilter,
              ),
              if (q.isNotEmpty) ...[
                USectionHead(results.isEmpty ? 'No words found' : 'Results'),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    children: [
                      for (final w in results)
                        URow(
                          title: w.word,
                          subtitle: w.meaning,
                          image: wordPosterPath(w.word),
                          word: w.word,
                          onTap: () => _openWord(w),
                        ),
                    ],
                  ),
                ),
              ] else ...[
                const USectionHead('Featured'),
                SizedBox(
                  height: 236,
                  child: featured.isEmpty
                      ? const Center(child: CircularProgressIndicator(color: U.ink))
                      : ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          itemCount: featured.length.clamp(0, 10),
                          separatorBuilder: (_, __) => const SizedBox(width: 12),
                          itemBuilder: (_, i) {
                            final w = featured[i];
                            return SizedBox(
                              width: 214,
                              child: UFeatureCard(
                                image: wordPosterPath(w.word),
                                word: w.word,
                                stats: [
                                  (Icons.graphic_eq_rounded, '3 stages'),
                                  if (w.origin.isNotEmpty)
                                    (Icons.public_rounded, w.origin),
                                ],
                                primaryLabel: 'Practise',
                                onPrimary: () => _practise([w], w.word),
                                secondaryLabel: 'Open',
                                onSecondary: () => _openWord(w),
                                onTap: () => _openWord(w),
                              ),
                            );
                          },
                        ),
                ),
                USectionHead('Trending now', onSeeAll: () => _go(3)),
                if (store.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: AspectRatio(
                      aspectRatio: 1.18,
                      child: Builder(builder: (context) {
                        final e = store.first;
                        final id = 'word:${e.word.toLowerCase()}';
                        final p = StorePrices.instance.priceFor(id);
                        return UFeatureCard(
                          image: _pic(e.word),
                          word: e.word,
                          heart: CartBag.instance.inWish(id),
                          onHeart: () {
                            final bag = CartBag.instance;
                            if (bag.inWish(id)) {
                              bag.removeWishlist(id);
                            } else {
                              bag.addWishlist(wordBagItem(name: e.word, root: e.root, img: _pic(e.word), price: p));
                            }
                          },
                          primaryLabel: 'Buy now',
                          onPrimary: () => openAtelierWord(context,
                              word: e.word, root: e.root, img: _pic(e.word), price: p),
                          secondaryLabel: 'See all',
                          onSecondary: () => _go(3),
                          onTap: () => openAtelierWord(context,
                              word: e.word, root: e.root, img: _pic(e.word), price: p),
                        );
                      }),
                    ),
                  ),
                USectionHead('Today', onSeeAll: () => _go(1)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    children: [
                      URow(
                        icon: Icons.play_arrow_rounded,
                        title: 'Start practice',
                        subtitle: PracticeProgress.instance.streak > 0
                            ? '${PracticeProgress.instance.streak}-day streak'
                            : 'Listen, then speak',
                        onTap: () => _go(1),
                      ),
                      URow(
                        icon: Icons.library_music_outlined,
                        title: 'Sound Library',
                        subtitle: '${all.length} words',
                        onTap: () => _go(2),
                      ),
                      URow(
                        icon: Icons.shopping_bag_outlined,
                        title: 'Store',
                        subtitle: CartBag.instance.cartCount > 0
                            ? '${CartBag.instance.cartCount} in cart'
                            : 'Words, meanings and eBooks',
                        trailing: CartBag.instance.cartCount > 0
                            ? UPillButton(
                                label: 'Cart',
                                height: 34,
                                light: false,
                                onTap: () => _push(const CartPage()),
                              )
                            : null,
                        onTap: () => _go(3),
                      ),
                      URow(
                        icon: Icons.workspace_premium_outlined,
                        title: 'Plans',
                        subtitle: 'All-access plans',
                        onTap: () => _push(const SubscriptionScreen()),
                      ),
                      URow(
                        icon: Icons.savings_outlined,
                        title: 'Earn',
                        subtitle: 'Coins, referrals and rewards',
                        onTap: () => _push(const EarningsScreen()),
                      ),
                    ],
                  ),
                ),
              ],
              const UNavGap(),
            ],
          ),
        ),
      ),
    );
  }
}
