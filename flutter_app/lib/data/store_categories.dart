/// Store word categories Ribon asked for (Dec 25): "1st countries name,
/// their 10 famous words, their currency, their capital — that is those
/// are the categories". Shared by the Store tab and the word catalogues.
library;

import 'word_art.dart';

/// Pill labels, in order. Owned / In Cart stay after them.
const kStoreCategoryFilters = <String>[
  'All',
  'Countries',
  'Famous Words',
  'Currencies',
  'Capitals',
];

const _countryWords = <String>{
  'america', 'armenia', 'bahrain', 'turkmenistan', 'india', 'japan', 'azerbaijan', 'china',
  'france', 'italy', 'spain', 'portugal', 'netherlands', 'southafrica',
  'unitedstates', 'usa', 'uae', 'russia', 'canada', 'germany', 'greece',
};

const _currencyWords = <String>{
  'manat', 'manaat', 'turkmenistanmanat', 'azerbaijanimanat', 'yen',
  'japaneseyen', 'rupee', 'indianrupee', 'dollar', 'usdollar', 'dirham',
  'uaedirham', 'euro', 'yuan', 'rand', 'ruble', 'rouble', 'pound', 'riyal',
  'krone',
};

const _capitalWords = <String>{
  'washington', 'washingtondc', 'abudhabi', 'ashgabat', 'tokyo', 'baku', 'manama',
  'newdelhi', 'delhi', 'beijing', 'paris', 'rome', 'madrid', 'lisbon',
  'amsterdam', 'pretoria', 'london', 'moscow', 'ottawa', 'berlin', 'athens',
};

/// The category pill a Store word belongs to.
String storeCategoryOf(String word) {
  final k = WordArt.keyOf(word);
  if (_countryWords.contains(k)) return 'Countries';
  if (_currencyWords.contains(k) || k.endsWith('manat')) return 'Currencies';
  if (_capitalWords.contains(k)) return 'Capitals';
  return 'Famous Words';
}

/// True when [word] belongs under the pill [filter].
bool storeCategoryMatches(String filter, String word) =>
    filter == 'All' || storeCategoryOf(word) == filter;

/// Short label for a category, used in suggestion subtitles.
String storeCategorySubtitle(String word, String country) {
  final c = storeCategoryOf(word);
  final label = switch (c) {
    'Countries' => 'Country',
    'Currencies' => 'Currency',
    'Capitals' => 'Capital',
    _ => 'Famous word',
  };
  return country.trim().isEmpty ? label : '$label · $country';
}

const _fold = <String, String>{
  'ā': 'a', 'á': 'a', 'à': 'a', 'â': 'a', 'ä': 'a', 'ã': 'a',
  'ē': 'e', 'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e',
  'ī': 'i', 'í': 'i', 'ì': 'i', 'î': 'i', 'ï': 'i',
  'ō': 'o', 'ó': 'o', 'ò': 'o', 'ô': 'o', 'ö': 'o', 'õ': 'o',
  'ū': 'u', 'ú': 'u', 'ù': 'u', 'û': 'u', 'ü': 'u',
  'ñ': 'n', 'ç': 'c',
};

/// Lower-case, accent-folded, letters and digits only.
String foldSearchText(String s) {
  final b = StringBuffer();
  for (final ch in s.toLowerCase().split('')) {
    b.write(_fold[ch] ?? ch);
  }
  return b.toString().replaceAll(RegExp(r'[^a-z0-9]+'), '');
}

int _editDistance(String a, String b) {
  if (a.isEmpty) return b.length;
  if (b.isEmpty) return a.length;
  var prev = List<int>.generate(b.length + 1, (i) => i);
  for (var i = 1; i <= a.length; i++) {
    final cur = List<int>.filled(b.length + 1, 0)..[0] = i;
    for (var j = 1; j <= b.length; j++) {
      final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
      var v = prev[j] + 1;
      if (cur[j - 1] + 1 < v) v = cur[j - 1] + 1;
      if (prev[j - 1] + cost < v) v = prev[j - 1] + cost;
      cur[j] = v;
    }
    prev = cur;
  }
  return prev[b.length];
}

bool _isSubsequence(String q, String w) {
  var i = 0;
  for (var j = 0; j < w.length && i < q.length; j++) {
    if (w.codeUnitAt(j) == q.codeUnitAt(i)) i++;
  }
  return i == q.length;
}

/// How well [word] (plus its [extra] facts) answers [query]. Lower is
/// better. 0 = exact, then prefix, substring, facts, then fuzzy.
double storeSearchScore(String query, String word, [String extra = '']) {
  final q = foldSearchText(query);
  final w = foldSearchText(word);
  if (q.isEmpty) return 100;
  if (w == q) return 0;
  if (w.startsWith(q)) return 1;
  if (w.contains(q)) return 2;
  final x = foldSearchText(extra);
  if (x.contains(q)) return 3;
  var best = 10.0 + _editDistance(q, w);
  if (w.length > q.length) {
    final head = _editDistance(q, w.substring(0, q.length)) + 10.5;
    if (head < best) best = head;
  }
  if (_isSubsequence(q, w)) best -= 3;
  final qs = q.split('').toSet();
  final shared = qs.where(w.contains).length;
  best -= 1.5 * shared / qs.length;
  return best;
}

/// Ranked search suggestions for [query] over [items]. Direct matches
/// first; when nothing matches directly, the closest words instead, so
/// the list is never empty while the catalogue has words.
List<T> storeSearchSuggestions<T>(
  String query,
  List<T> items,
  String Function(T) wordOf,
  String Function(T) extraOf, {
  int limit = 6,
}) {
  if (items.isEmpty) return <T>[];
  final q = query.trim();
  if (q.isEmpty) return storePopularWords(items, wordOf, limit: limit);
  final scored = [
    for (final it in items) (it, storeSearchScore(q, wordOf(it), extraOf(it))),
  ]..sort((a, b) => a.$2.compareTo(b.$2));
  final direct = [for (final s in scored) if (s.$2 <= 3) s.$1];
  final pick = direct.isNotEmpty ? direct : [for (final s in scored) s.$1];
  return pick.take(limit).toList();
}

/// True when any item matches [query] directly (word or facts).
bool storeSearchHasDirect<T>(
  String query,
  List<T> items,
  String Function(T) wordOf,
  String Function(T) extraOf,
) {
  for (final it in items) {
    if (storeSearchScore(query, wordOf(it), extraOf(it)) <= 3) return true;
  }
  return false;
}

const _popularOrder = <String>[
  'ohayo', 'ananda', 'namaskar', 'america', 'manat', 'shakti',
  'konnichiwa', 'washington', 'arigatou', 'aarogya',
];

/// Well-known words to offer before anything is typed.
List<T> storePopularWords<T>(List<T> items, String Function(T) wordOf,
    {int limit = 6}) {
  final out = <T>[];
  for (final key in _popularOrder) {
    for (final it in items) {
      if (WordArt.keyOf(wordOf(it)) == key && !out.contains(it)) {
        out.add(it);
        break;
      }
    }
    if (out.length >= limit) return out;
  }
  for (final it in items) {
    if (out.length >= limit) break;
    if (!out.contains(it)) out.add(it);
  }
  return out;
}
