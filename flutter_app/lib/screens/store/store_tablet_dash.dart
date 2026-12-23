/// Tablet Store dashboard widgets: word/meaning grids, continue listening
/// and shortcuts. Every tile uses live catalogue data and opens a real page.
library;

import 'package:nowssb/widgets/nowssb_icon.dart';
import 'package:flutter/material.dart';

import '../../data/content.dart';
import '../../data/models.dart';
import '../../data/playback_session.dart';
import '../../data/store_catalog.dart';
import '../../data/store_prices.dart';
import '../../features/coins/coins_screen.dart';
import '../practice.dart' show nwsbSlot;
import '../practice_player.dart';
import '../subscription.dart';
import '../../widgets/hero_glass.dart';
import 'meaning_store.dart';
import 'product_detail.dart';
import 'request_words.dart';
import 'store_art.dart';
import 'store_cards.dart' show money;
import 'store_word_page.dart' show storeWordPicture;
import 'word_atelier.dart';

List<RmWordEntry> storeTabletWords({int take = 8, int seed = 0}) {
  final all = <RmWordEntry>[
    for (final c in kRmCategories)
      if (c.id != 'off50')
        for (final w in c.words) w,
  ];
  if (all.isEmpty) return const [];
  final start =
      (DateTime.now().difference(DateTime.utc(2024, 1, 1)).inDays + seed) %
          all.length;
  final n = take < all.length ? take : all.length;
  return [for (var i = 0; i < n; i++) all[(start + i) % all.length]];
}

List<MsMeaning> storeTabletMeanings({int take = 6, int seed = 3}) {
  final all = kMsBaseMeanings;
  if (all.isEmpty) return const [];
  final start =
      (DateTime.now().difference(DateTime.utc(2024, 1, 1)).inDays + seed) %
          all.length;
  final n = take < all.length ? take : all.length;
  return [for (var i = 0; i < n; i++) all[(start + i) % all.length]];
}

/// A labelled grid of word cards (cover + price). Tapping opens the product.
class StoreDashWordGrid extends StatelessWidget {
  const StoreDashWordGrid({
    super.key,
    required this.title,
    required this.words,
    this.columns = 3,
    this.onSeeAll,
  });
  final String title;
  final List<RmWordEntry> words;
  final int columns;
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) {
    if (words.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _DashHead(title: title, onSeeAll: onSeeAll),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: words.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns.clamp(2, 4),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 0.78,
            ),
            itemBuilder: (context, i) => _WordTile(word: words[i]),
          ),
        ],
      ),
    );
  }
}

/// Meaning cards with catalogue art and prices.
class StoreDashMeaningGrid extends StatelessWidget {
  const StoreDashMeaningGrid({
    super.key,
    required this.title,
    required this.meanings,
    this.columns = 3,
  });
  final String title;
  final List<MsMeaning> meanings;
  final int columns;

  @override
  Widget build(BuildContext context) {
    if (meanings.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _DashHead(
            title: title,
            onSeeAll: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const MeaningStoreScreen()),
            ),
          ),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: meanings.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns.clamp(2, 4),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 0.78,
            ),
            itemBuilder: (context, i) => _MeaningTile(meaning: meanings[i]),
          ),
        ],
      ),
    );
  }
}

/// Collection "bundles": each category opens the Word Atelier.
class StoreDashCollections extends StatelessWidget {
  const StoreDashCollections({super.key, this.columns = 3});
  final int columns;

  @override
  Widget build(BuildContext context) {
    final cats = [
      for (final c in kRmCategories)
        if (c.id != 'off50' && c.words.isNotEmpty) c,
    ].take(6).toList();
    if (cats.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _DashHead(
            title: 'Collections',
            onSeeAll: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const WordAtelierScreen()),
            ),
          ),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: cats.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns.clamp(2, 4),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.15,
            ),
            itemBuilder: (context, i) {
              final c = cats[i];
              final cover = storeWordPicture(c.words.first.word, kNowssbStoreMark);
              return _DashTap(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const WordAtelierScreen()),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.asset(cover, fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Image.asset(
                                kNowssbStoreMark, fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => const ColoredBox(color: Colors.black))),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(c.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800)),
                    Text('${c.words.length} words',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Color(0x8CFFFFFF), fontSize: 11)),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Continue the live session, or this hour's first word.
class StoreContinueCard extends StatelessWidget {
  const StoreContinueCard({super.key});

  @override
  Widget build(BuildContext context) {
    final session = PlaybackSession.instance;
    final live = session.active && session.words.isNotEmpty;
    final words = live ? session.words : _sessionWords();
    if (words.isEmpty) return const SizedBox.shrink();
    final w = words[live ? session.index.clamp(0, words.length - 1) : 0];
    final art = storeWordPicture(w.word, kNowssbStoreMark);
    final title = live
        ? (session.title.isEmpty ? w.word : session.title)
        : 'Continue where you left off';
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
      child: _DashTap(
        onTap: () {
          Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => PracticePlayerScreen(
              words: words,
              title: live
                  ? (session.title.isEmpty ? w.word : session.title)
                  : w.word,
              showIntro: false,
            ),
          ));
        },
        child: HeroGlass(
          radius: 16,
          padding: const EdgeInsets.all(8),
          child: Row(children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 64,
                height: 64,
                child: Image.asset(art, fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Image.asset(kNowssbStoreMark, fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const ColoredBox(color: Colors.black))),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Continue listening',
                      style: TextStyle(
                          color: Color(0x8CFFFFFF),
                          fontSize: 11,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(w.word,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w800)),
                  Text(title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Color(0xB3FFFFFF), fontSize: 11.5)),
                ],
              ),
            ),
            const IconlyIcon(Icons.play_circle_fill_rounded, color: Colors.white, size: 28),
          ]),
        ),
      ),
    );
  }
}

/// Coins, Subscription and Request a word — all real pages.
class StoreDashShortcuts extends StatelessWidget {
  const StoreDashShortcuts({super.key});

  @override
  Widget build(BuildContext context) {
    Widget chip(IconData icon, String label, VoidCallback onTap, {Key? key}) =>
        Expanded(
          child: _DashTap(
            key: key,
            onTap: onTap,
            child: HeroGlass(
              radius: 14,
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                IconlyIcon(icon, color: Colors.white, size: 18),
                const SizedBox(height: 4),
                Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700)),
              ]),
            ),
          ),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
      child: Row(
        key: const ValueKey('store-dash-shortcuts'),
        children: [
          chip(Icons.monetization_on_outlined, 'Coins', () {
            Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const CoinsScreen()));
          }, key: const ValueKey('store-dash-coins')),
          const SizedBox(width: 6),
          chip(Icons.auto_awesome_outlined, 'Plans', () {
            Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => const SubscriptionScreen()));
          }),
          const SizedBox(width: 6),
          chip(Icons.edit_note_rounded, 'Request', () {
            Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => const RequestWordsScreen()));
          }),
        ],
      ),
    );
  }
}

class _DashHead extends StatelessWidget {
  const _DashHead({required this.title, this.onSeeAll});
  final String title;
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 2, 4, 0),
      child: Row(children: [
        Expanded(
          child: Text(title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  color: Color(0xD9FFFFFF),
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.3)),
        ),
        if (onSeeAll != null)
          GestureDetector(
            onTap: onSeeAll,
            behavior: HitTestBehavior.opaque,
            child: const Padding(
              padding: EdgeInsets.symmetric(vertical: 4, horizontal: 4),
              child: Text('See all',
                  style: TextStyle(
                      color: Color(0x8CFFFFFF),
                      fontSize: 12,
                      fontWeight: FontWeight.w600)),
            ),
          ),
      ]),
    );
  }
}

class _WordTile extends StatelessWidget {
  const _WordTile({required this.word});
  final RmWordEntry word;

  @override
  Widget build(BuildContext context) {
    final id = 'word:${word.word.toLowerCase()}';
    final price = StorePrices.instance.priceFor(id);
    final was = StorePrices.instance.regularIfOnSale(id);
    final art = storeWordPicture(word.word, storeWaveFor(word.word));
    final title = word.word.isEmpty
        ? word.word
        : '${word.word[0].toUpperCase()}${word.word.substring(1)}';
    return _DashTap(
      onTap: () => openAtelierWord(context,
          word: word.word, root: word.root, img: art, price: price),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0x14FFFFFF),
          borderRadius: BorderRadius.circular(16),
        ),
        foregroundDecoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: HeroGlassRecipe.line),),
        clipBehavior: Clip.antiAlias,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(
            child: ColoredBox(
              color: Colors.black,
              child: Image.asset(art, fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Image.asset(kNowssbStoreMark,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const SizedBox.expand())),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 7, 8, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text.rich(
                  TextSpan(children: [
                    TextSpan(text: money(price)),
                    if (was != null && was > price)
                      TextSpan(
                        text: ' ${money(was)}',
                        style: const TextStyle(
                            decoration: TextDecoration.lineThrough,
                            color: Color(0x99FFFFFF),
                            fontWeight: FontWeight.w500),
                      ),
                  ]),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ]),
      ),
    );
  }
}

class _MeaningTile extends StatelessWidget {
  const _MeaningTile({required this.meaning});
  final MsMeaning meaning;

  @override
  Widget build(BuildContext context) {
    final id = 'meaning:${meaning.word.toLowerCase()}';
    final price = StorePrices.instance.priceFor(id, shown: meaning.price);
    final art = (meaning.img.isNotEmpty ? meaning.img : kMsCardImg);
    return _DashTap(
      onTap: () => openMeaningDetail(context, meaning),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0x14FFFFFF),
          borderRadius: BorderRadius.circular(16),
        ),
        foregroundDecoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: HeroGlassRecipe.line),),
        clipBehavior: Clip.antiAlias,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(
            child: ColoredBox(
              color: Colors.black,
              child: art.startsWith('assets/')
                  ? Image.asset(art, fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Image.asset(kMsCardImg,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const SizedBox.expand()))
                  : Image.network(art, fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Image.asset(kMsCardImg,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const SizedBox.expand())),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 7, 8, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(meaning.word,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text(money(price),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ]),
      ),
    );
  }
}

class _DashTap extends StatelessWidget {
  const _DashTap({super.key, required this.onTap, required this.child});
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: child,
      );
}

List<Word> _sessionWords() {
  final all = ContentStore.instance.library;
  final slot = nwsbSlot();
  final now = all.where((w) => w.time == slot || w.time == 'any').toList();
  return now.isEmpty ? all : now;
}
