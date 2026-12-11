/// Does a word already have a meaning in the app, and how do we open it?
/// Used by the Practice results card ("Want to know the meaning?").
library;

import 'package:flutter/material.dart';

import '../../data/content.dart';
import '../../data/models.dart';
import '../../data/store_catalog.dart';
import '../../data/word_art.dart';
import '../../screens/store/product_detail.dart' show openMeaningDetail;
import '../../screens/word_detail.dart';
import '../../widgets/content_lock.dart';

class MeaningLookup {
  const MeaningLookup({this.page, this.inWord = false});

  /// The word's Store meaning page, when the catalogue or the studio has one.
  final MsMeaning? page;

  /// The word's own entry carries a written meaning.
  final bool inWord;

  bool get exists => page != null || inWord;
}

String _k(String s) => WordArt.keyOf(s);

/// Looks the word up: Store meaning pages (built in + published from the
/// studio), then the word's own written meaning. No network.
MeaningLookup meaningFor(Word w) {
  final keys = {_k(w.word), _k(w.key), w.key.toLowerCase()};
  MsMeaning? page;
  for (final m in kMsBaseMeanings) {
    if (keys.contains(m.key) || keys.contains(_k(m.word))) page = m;
  }
  if (page == null) {
    for (final m in ContentStore.instance.meanings) {
      if (keys.contains(_k(m.key)) || keys.contains(_k(m.name))) {
        page = MsMeaning(
          word: m.name,
          key: m.key,
          root: m.sub.isNotEmpty ? m.sub : 'NowssB Meaning',
          category: 'Studio',
          price: m.price,
          img: m.img.isNotEmpty ? m.img : kMsCardImg,
        );
        break;
      }
    }
  }
  final inWord = w.meaning.trim().isNotEmpty || w.meanings.any((e) => e.trim().isNotEmpty);
  return MeaningLookup(page: page, inWord: inWord);
}

/// Opens the meaning: the Store meaning page (its own unlock / buy flow), or
/// the word's page once this account may open it.
Future<void> openMeaningFor(BuildContext context, Word w, MeaningLookup found) async {
  final page = found.page;
  if (page != null) {
    openMeaningDetail(context, page);
    return;
  }
  final nav = Navigator.of(context);
  final resolved = await ensureWordResolved(context, w);
  if (resolved == null) return;
  nav.push(MaterialPageRoute<void>(builder: (_) => WordDetail(word: resolved)));
}
