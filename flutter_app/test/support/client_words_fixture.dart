// The teacher word data (stages, spellings, timings) that the stage tests
// run on. The recordings themselves were removed from the app on Dec 11, 2026
// (Ribon re-adds them), so `assets/content/client_words.json` is empty and the
// tests read this copy of the data instead. When words are shipped again the
// real file wins and the recording tests switch back on by themselves.
import 'dart:convert';
import 'dart:io';

/// Items of `client_words.json` when the app ships recordings, else the
/// saved copy from before they were removed.
List<dynamic> clientWordItems() {
  List<dynamic> read(String path) =>
      (jsonDecode(File(path).readAsStringSync()) as Map)['items'] as List<dynamic>;
  final real = read('assets/content/client_words.json');
  return real.isNotEmpty ? real : read('test/fixtures/client_words_fixture.json');
}

/// True while the app bundles teacher recordings (`assets/words/`).
bool get shippedRecordings => Directory('assets/words').existsSync();

/// Pass as `skip:` on a test that plays or scores a real teacher recording.
String? get skipNoRecordings => shippedRecordings
    ? null
    : 'No teacher recordings are bundled right now (removed Dec 11, 2026). Runs again when assets/words/ is back.';
