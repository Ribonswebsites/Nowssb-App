/// The Sound Library's Trending order, shared so the Library and the home
/// pages list the same words in the same order.
library;

import 'models.dart';
import 'practice_progress.dart';

/// How many times each word was practised (by word name).
Map<String, int> practiceCounts() {
  final out = <String, int>{};
  for (final s in PracticeProgress.instance.sessionsSnapshot) {
    final w = '${s['word'] ?? ''}'.trim();
    if (w.isEmpty) continue;
    out[w] = (out[w] ?? 0) + 1;
  }
  return out;
}

/// The Library's "Trending" list: the practised words, most practised first,
/// once there are at least three of them; otherwise the library back to front.
List<Word> trendingWords(List<Word> all, [Map<String, int>? counts]) {
  final c = counts ?? practiceCounts();
  final hot = all.where((w) => (c[w.word] ?? 0) > 0).toList()
    ..sort((a, b) => (c[b.word] ?? 0).compareTo(c[a.word] ?? 0));
  if (hot.length >= 3) return hot;
  return all.reversed.toList();
}
