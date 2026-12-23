/// The Word Atelier — clean white word-text cards and working Wishlist/Cart/Buy.
library;
import '../ultra/ultra_tabs.dart';
import '../ultra/ultra_kit.dart' show ultraSimpleOn;

import 'package:flutter/material.dart';

import '../../data/cart_bag.dart';
import '../../data/content.dart';
import '../../data/models.dart';
import '../../data/store_catalog.dart';
import '../../data/store_prices.dart';
import '../../features/stage_practice/stage_pack.dart';
import '../../widgets/page_shell.dart';
import '../../widgets/routine_deck.dart';
import 'daily_deals.dart';
import 'product_detail.dart';
import 'store_actions.dart';
import 'store_art.dart';
import 'store_drift_banners.dart';
import 'store_home_sections.dart';
import 'store_routes.dart';
import 'store_select_sheet.dart';
import 'store_word_page.dart' show storeWordFrontPicture, storeWordPicture;
import 'store_shelf.dart';
import 'store_terms_sheet.dart';
import 'normal_store/normal_store_catalog.dart';
import 'normal_store/normal_store_theme.dart';

class WordAtelierScreen extends StatelessWidget {
  const WordAtelierScreen({super.key});

  @override
  Widget build(BuildContext context) => ultraSimpleOn
      ? const UltraStore()
      : isNormalStore(context)
      ? const NormalWordStoreScreen()
      : StoreTermsHost(
        which: 'word',
        head: 'Words described by sound',
        child: PageShell(
          eyebrow: '',
          title: 'NowssB Store',
          subtitle: 'The Word Atelier',
          film: 'assets/video/subscription-bg.mp4',
          usePageFilm: true,
          onBack: () => Navigator.of(context).pop(),
          onStorePicker: () => showStoreSelectSheet(
            context,
            current: 'word',
            onSelect: (id) => openStoreFromPicker(context, id, current: 'word'),
          ),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
              sliver: SliverList.list(children: const [_WordAtelierBody()]),
            ),
          ],
        ),
      );
}

class _WordAtelierBody extends StatefulWidget {
  const _WordAtelierBody();
  @override
  State<_WordAtelierBody> createState() => _WordAtelierBodyState();
}

class _WordAtelierBodyState extends State<_WordAtelierBody> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _match(String word, String root) {
    if (_query.isEmpty) return true;
    final q = _query.toLowerCase();
    return word.toLowerCase().contains(q) || root.toLowerCase().contains(q);
  }

  void _openWord(String word, String root, String img, num price) {
    openAtelierWord(context, word: word, root: root, img: img, price: price);
  }

  void _openViewAll(String title) {
    showStoreViewAllPanel(
      context,
      title: title,
      items: storeDefaultViewAllItems(),
      onOpenWord: _openWord,
    );
  }

  /// Library words that ship with practice stages.
  List<Word> _stageWords() => [
        for (final w in ContentStore.instance.library)
          if (StagePack.forWord(w) != null) w,
      ];

  static String _cap(String w) => w
      .split(' ')
      .map((p) => p.isEmpty ? p : '${p[0].toUpperCase()}${p.substring(1).toLowerCase()}')
      .join(' ');

  static String _stageRoot(Word w) =>
      w.origin.trim().isNotEmpty ? w.origin.trim() : 'Natural Origin';

  static String _stageLine(Word w) {
    final n = StagePack.forWord(w)?.stages.length ?? 0;
    return '$n stages · Listen and practise';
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

  void _openDeal(DailyDeal d) => openAtelierWord(
        context,
        word: d.word,
        root: d.root,
        img: kNowssbStoreMark,
        price: StorePrices.instance.priceFor('word:${d.word.toLowerCase()}'),
      );

  @override
  Widget build(BuildContext context) {
    final staged = [
      for (final w in _stageWords())
        if (_match(w.word, _stageLine(w))) w,
    ];
    final stagedKeys = {for (final w in staged) w.word.trim().toLowerCase()};

    final decks = <Widget?>[
      if (staged.isNotEmpty)
        RoutineDeck(
          title: 'Words',
          banner: 'Word Store',
          bannerSub: 'Listen and practise stage by stage',
          cards: [
            for (final w in staged)
              (() {
                final title = _cap(w.word);
                final id = 'word:${w.key.toLowerCase()}';
                final price = StorePrices.instance.priceFor(id);
                final item = wordBagItem(
                  name: title,
                  root: _stageLine(w),
                  img: kNowssbStoreMark,
                  price: price,
                );
                return WorkCard(
                  category: 'Word',
                  title: title,
                  meta: _stageLine(w),
                  action: 'Open',
                  wordText: title,
                  image: storeWordFrontPicture(title, storeWordPicture(title, kNowssbStoreMark)),
                  itemId: id,
                  price: price,
                  onTap: () => openAtelierWord(
                    context,
                    word: w.key,
                    root: _stageRoot(w),
                    img: kNowssbStoreMark,
                    price: price,
                  ),
                  onWishlist: () => _toggleWish(item),
                  onCart: () => storeAddToCart(context, item),
                  onBuy: () => storeBuyNow(context, item),
                );
              })(),
          ],
        ),
      for (final cat in kRmCategories)
        (() {
          final remaining = [
            for (final w in cat.words)
              if (!stagedKeys.contains(w.word.trim().toLowerCase()) &&
                  _match(w.word, w.root))
                w,
          ];
          if (remaining.isEmpty) return null;
          return RoutineDeck(
            title: cat.label,
            banner: cat.label,
            bannerSub: cat.sub,
            onBanner: () => _openViewAll(cat.label),
            cards: [
              for (final w in remaining)
                (() {
                  final title = w.word.isEmpty
                      ? w.word
                      : '${w.word[0].toUpperCase()}${w.word.substring(1)}';
                  final id = 'word:${w.word.toLowerCase()}';
                  final price = StorePrices.instance.priceFor(id);
                  final item = wordBagItem(
                    name: title,
                    root: w.root,
                    img: kNowssbStoreMark,
                    price: price,
                  );
                  return WorkCard(
                    category: cat.label,
                    title: title,
                    meta: w.root,
                    action: 'Open',
                    wordText: title,
                    image: storeWordFrontPicture(title, storeWordPicture(title, kNowssbStoreMark)),
                    itemId: id,
                    price: price,
                    onTap: () => openAtelierWord(
                      context,
                      word: w.word,
                      root: w.root,
                      img: kNowssbStoreMark,
                      price: price,
                    ),
                    onWishlist: () => _toggleWish(item),
                    onCart: () => storeAddToCart(context, item),
                    onBuy: () => storeBuyNow(context, item),
                  );
                })(),
            ],
          );
        })(),
    ].whereType<Widget>().toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ...everyFiveStoreRows(decks, onDeal: _openDeal),
      ],
    );
  }
}
