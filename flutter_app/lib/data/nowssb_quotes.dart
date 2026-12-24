/// NowssB Quotes — quiet reflections on sound, stillness, breath and
/// presence, plus the saved-quotes store.
///
/// Every line here is an original NowssB reflection written for the app.
/// None is attributed to a person. The quote of the day follows the local
/// date, so it changes once a day and is the same for everyone on that day.
library;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum QuoteTheme { stillness, sound, breath, presence }

extension QuoteThemeLabel on QuoteTheme {
  String get label => switch (this) {
        QuoteTheme.stillness => 'Stillness',
        QuoteTheme.sound => 'Sound',
        QuoteTheme.breath => 'Breath',
        QuoteTheme.presence => 'Presence',
      };
}

class NowssbQuote {
  const NowssbQuote(this.id, this.text, this.theme);
  final String id;
  final String text;
  final QuoteTheme theme;
}

/// Filter pills on the Quotes page, in order.
const List<String> kQuoteFilters = [
  'All',
  'Stillness',
  'Sound',
  'Breath',
  'Presence',
  'Saved',
];

const List<NowssbQuote> kNowssbQuotes = [
  NowssbQuote('still-01',
      'Stillness is not the absence of sound. It is the moment you stop chasing it.',
      QuoteTheme.stillness),
  NowssbQuote('still-02',
      'Sit quietly long enough, and even the smallest sound becomes a teacher.',
      QuoteTheme.stillness),
  NowssbQuote('still-03',
      'Let the day settle like dust after a bell has rung.',
      QuoteTheme.stillness),
  NowssbQuote('still-04',
      'A quiet mind does not push thoughts away. It simply lets them pass like distant footsteps.',
      QuoteTheme.stillness),
  NowssbQuote('still-05',
      'Between one sound and the next, there is a pause. Rest there.',
      QuoteTheme.stillness),
  NowssbQuote('still-06',
      'Stillness begins the moment you stop explaining yourself to yourself.',
      QuoteTheme.stillness),
  NowssbQuote('still-07',
      'The quiet room is already waiting. All you have to do is arrive.',
      QuoteTheme.stillness),

  NowssbQuote('sound-01',
      'Every word began as a breath shaped by sound. Say it slowly and hear where it came from.',
      QuoteTheme.sound),
  NowssbQuote('sound-02',
      'Listen to a word until it stops being letters and becomes music.',
      QuoteTheme.sound),
  NowssbQuote('sound-03',
      'A single note, held with care, can carry a whole afternoon.',
      QuoteTheme.sound),
  NowssbQuote('sound-04',
      'Sound travels outward, but listening brings it home.',
      QuoteTheme.sound),
  NowssbQuote('sound-05',
      'Let each syllable land fully before the next one begins.',
      QuoteTheme.sound),
  NowssbQuote('sound-06',
      'The voice you practise with today is the one you will recognise tomorrow.',
      QuoteTheme.sound),
  NowssbQuote('sound-07',
      'Even silence has a sound, if you listen closely enough.',
      QuoteTheme.sound),

  NowssbQuote('breath-01',
      'Breathe in slowly. Let the word arrive on the breath going out.',
      QuoteTheme.breath),
  NowssbQuote('breath-02',
      'One unhurried breath is enough to begin again.',
      QuoteTheme.breath),
  NowssbQuote('breath-03',
      'Follow the breath as you would follow a quiet melody, without trying to lead it.',
      QuoteTheme.breath),
  NowssbQuote('breath-04',
      'Before you speak a word, notice the breath that carries it.',
      QuoteTheme.breath),
  NowssbQuote('breath-05',
      'A slow breath turns a rushed moment into a spacious one.',
      QuoteTheme.breath),
  NowssbQuote('breath-06',
      'Count nothing. Just feel the breath come in and the breath go out.',
      QuoteTheme.breath),
  NowssbQuote('breath-07',
      'The breath is the oldest rhythm. Practise keeping time with it.',
      QuoteTheme.breath),

  NowssbQuote('pres-01',
      'Be where the sound is, and the rest of the day can wait.',
      QuoteTheme.presence),
  NowssbQuote('pres-02',
      'Presence is simply giving one word your whole attention.',
      QuoteTheme.presence),
  NowssbQuote('pres-03',
      'You do not need to go anywhere to be here.',
      QuoteTheme.presence),
  NowssbQuote('pres-04',
      'Notice the sound around you, then the quiet inside it. That is where you are.',
      QuoteTheme.presence),
  NowssbQuote('pres-05',
      'The present moment is the only place a word can truly be spoken.',
      QuoteTheme.presence),
  NowssbQuote('pres-06',
      'Return gently, as many times as it takes. Returning is the practice.',
      QuoteTheme.presence),
  NowssbQuote('pres-07',
      'Give this moment the attention you would give a song you love.',
      QuoteTheme.presence),
];

int _dayNumber(DateTime d) =>
    DateTime.utc(d.year, d.month, d.day).difference(DateTime.utc(2024, 1, 1)).inDays;

/// Index of the quote of the day for [day] (local date). Walks the whole
/// list with a stride before repeating.
int quoteOfDayIndex(DateTime day, [int? length]) {
  final n = length ?? kNowssbQuotes.length;
  if (n <= 1) return 0;
  final stride = n % 7 == 0 ? 3 : 7;
  return (_dayNumber(day) * stride) % n;
}

/// The quote of the day for [day], or today when [day] is null.
NowssbQuote quoteOfDay([DateTime? day]) =>
    kNowssbQuotes[quoteOfDayIndex(day ?? DateTime.now())];

NowssbQuote? quoteById(String id) {
  for (final q in kNowssbQuotes) {
    if (q.id == id) return q;
  }
  return null;
}

/// Quotes shown under [filter] ('All', a theme label, or 'Saved').
List<NowssbQuote> quotesForFilter(String filter, Set<String> saved) {
  if (filter == 'All') return kNowssbQuotes;
  if (filter == 'Saved') {
    return [for (final q in kNowssbQuotes) if (saved.contains(q.id)) q];
  }
  return [for (final q in kNowssbQuotes) if (q.theme.label == filter) q];
}

/// Saved quotes, kept on the phone so they survive restarts on iOS and
/// Android alike.
class SavedQuotes extends ChangeNotifier {
  SavedQuotes._();
  static final SavedQuotes instance = SavedQuotes._();

  static const prefsKey = 'nwsb_saved_quotes_v1';

  final Set<String> _ids = <String>{};
  Future<void>? _loading;
  bool _loaded = false;

  bool get loaded => _loaded;
  Set<String> get ids => Set.unmodifiable(_ids);
  int get count => _ids.length;
  bool isSaved(String id) => _ids.contains(id);

  Future<void> ensureLoaded() => _loading ??= _load();

  Future<void> _load() async {
    try {
      final p = await SharedPreferences.getInstance();
      _ids
        ..clear()
        ..addAll((p.getStringList(prefsKey) ?? const <String>[])
            .where((id) => quoteById(id) != null));
    } catch (_) {}
    _loaded = true;
    notifyListeners();
  }

  Future<void> toggle(String id) async {
    await ensureLoaded();
    if (!_ids.remove(id)) _ids.add(id);
    notifyListeners();
    await _persist();
  }

  Future<void> _persist() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setStringList(prefsKey, _ids.toList()..sort());
    } catch (_) {}
  }

  /// Test hook: forget everything in memory and reload from prefs.
  @visibleForTesting
  void resetForTest() {
    _ids.clear();
    _loading = null;
    _loaded = false;
  }
}
