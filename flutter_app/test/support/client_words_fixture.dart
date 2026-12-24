// The teacher word data (stages, spellings, timings) that the stage tests
// run on. The recordings themselves were removed from the app on Dec 11, 2026
// (Ribon re-adds them), so `assets/content/client_words.json` is empty and the
// tests read this copy of the data instead. When words are shipped again the
// real file wins and the recording tests switch back on by themselves.
import 'dart:convert';
import 'dart:io';

/// The full teacher word data (all 10 words as they were before the Dec 11,
/// 2026 removal). Tests load it so words that are not bundled right now can
/// still be tested as data; tests that need a word's audio files skip when
/// that word is not bundled ([wordBundled]).
List<dynamic> clientWordItems() {
  // The shipped teacher words win whenever the app ships any, so the stage
  // tests practise exactly the stages and recordings in the app.
  final shipped = File('assets/content/client_words.json');
  if (shipped.existsSync()) {
    final items =
        (jsonDecode(shipped.readAsStringSync()) as Map)['items'] as List<dynamic>;
    if (items.isNotEmpty) return items;
  }
  return (jsonDecode(File('test/fixtures/client_words_fixture.json').readAsStringSync()) as Map)['items'] as List<dynamic>;
}

/// True while the app bundles any teacher recordings (`assets/words/`).
bool get shippedRecordings => Directory('assets/words').existsSync();

/// True while [key]'s recordings are bundled (`assets/words/<key>/`).
bool wordBundled(String key) => Directory('assets/words/$key').existsSync();

/// True while every teacher word's recordings are bundled.
bool get allRecordingsBundled => const [
      'america', 'ramram', 'washington', 'konnichiwa', 'namaskar',
      'ohayo', 'kudasai', 'arigatou', 'ragazzo', 'abu_dhabi',
    ].every(wordBundled);

/// Pass as `skip:` on a test that plays or scores a real teacher recording.
String? get skipNoRecordings => shippedRecordings
    ? null
    : 'No teacher recordings are bundled right now (removed Dec 11, 2026). Runs again when assets/words/ is back.';
