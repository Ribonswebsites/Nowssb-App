/// The Meaning Store — shows ONLY the meanings for words in the Word Store,
/// using clean white word-text cards and working Wishlist / Cart / Buy.
library;
import '../ultra/ultra_tabs.dart';
import '../ultra/ultra_kit.dart' show ultraSimpleOn;

import 'package:flutter/material.dart';

import '../../data/cart_bag.dart';
import '../../data/content.dart';
import '../../data/store_catalog.dart';
import '../../data/store_prices.dart';
import '../../widgets/page_shell.dart';
import '../../widgets/routine_deck.dart';
import 'product_detail.dart';
import 'store_actions.dart';
import 'store_art.dart';
import 'store_home_sections.dart';
import 'store_routes.dart';
import 'store_select_sheet.dart';
import 'store_shelf.dart';
import 'store_terms_sheet.dart';
import 'normal_store/normal_store_catalog.dart';
import 'normal_store/normal_store_theme.dart';

class MeaningStoreScreen extends StatelessWidget {
  const MeaningStoreScreen({super.key});

  @override
  Widget build(BuildContext context) => ultraSimpleOn
      ? const UltraMeaningStore()
      : isNormalStore(context)
      ? const NormalMeaningStoreScreen()
      : StoreTermsHost(
        which: 'meaning',
        head: 'Meanings described by sound',
        child: PageShell(
          eyebrow: '',
          title: 'NowssB Store',
          subtitle: 'Meaning Store',
          film: 'assets/video/subscription-bg.mp4',
          usePageFilm: true,
          onBack: () => Navigator.of(context).pop(),
          onStorePicker: () => showStoreSelectSheet(
            context,
            current: 'meaning',
            onSelect: (id) =>
                openStoreFromPicker(context, id, current: 'meaning'),
          ),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
              sliver: SliverList.list(children: const [_MeaningStoreBody()]),
            ),
          ],
        ),
      );
}

class _MeaningStoreBody extends StatefulWidget {
  const _MeaningStoreBody();
  @override
  State<_MeaningStoreBody> createState() => _MeaningStoreBodyState();
}

class _MeaningStoreBodyState extends State<_MeaningStoreBody> {
  /// Exact 1-to-1 match with the words currently in the Word Store.
  List<MsMeaning> get _meanings {
    final baseByKey = {for (final m in kMsBaseMeanings) m.key.toLowerCase(): m};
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

  void _toggleWish(BagItem item) {
    if (CartBag.instance.inWish(item.id)) {
      CartBag.instance.removeWishlist(item.id);
    } else {
      CartBag.instance.addWishlist(item);
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(
          content: Text('Saved ${item.title} to wishlist'),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _openViewAll(String title) {
    showStoreViewAllPanel(
      context,
      title: title,
      items: storeDefaultViewAllItems(),
      onOpenWord: (word, root, img, price) {
        final hit = _meanings
            .where((m) => m.word.toLowerCase() == word.toLowerCase())
            .toList();
        if (hit.isNotEmpty) openMeaningDetail(context, hit.first);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final all = _meanings;
    final decks = <Widget>[
      if (all.isNotEmpty)
        RoutineDeck(
          title: 'Meanings',
          banner: 'Word Meanings',
          bannerSub: '${all.length} meaning${all.length == 1 ? '' : 's'} for your Store words',
          onBanner: () => _openViewAll('Meanings'),
          cards: [
            for (final m in all)
              (() {
                final id = 'meaning:${m.word.toLowerCase()}';
                final price = StorePrices.instance.priceFor(id, shown: m.price);
                final item = meaningBagItem(
                  word: m.word,
                  root: m.root,
                  img: kNowssbStoreMark,
                  price: price,
                );
                return WorkCard(
                  category: 'Meaning',
                  title: m.word,
                  meta: m.root,
                  action: 'Open',
                  wordText: m.word,
                  wordSubtitle: 'Meaning',
                  itemId: id,
                  price: price,
                  onTap: () => openMeaningDetail(context, m),
                  onWishlist: () => _toggleWish(item),
                  onCart: () => storeAddToCart(context, item),
                  onBuy: () => storeBuyNow(context, item),
                );
              })(),
          ],
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: decks,
    );
  }
}
