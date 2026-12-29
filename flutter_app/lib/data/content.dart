/// Content, on the same three-stage contract the website uses.
///
/// app/js/part069.js and part073.js both do this and this file is the port
/// of it. The order matters and it is not arbitrary:
///
///   1. What ships. Bundled JSON, read from the app itself, so no screen is
///      ever empty — not on first launch, not on a dead network, not while
///      Firestore is still connecting.
///   2. The last copy seen. Written to disk every time Firestore answers, so
///      a publish you already received survives being offline.
///   3. Firestore, WATCHED rather than fetched. A word published from the
///      studio reaches this app the moment it reaches the website, with no
///      Play release and no restart.
///
/// Each stage only ever overwrites the one before it if it actually has
/// something — an empty snapshot never blanks a screen that was full.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:shared_preferences/shared_preferences.dart';

import 'firebase.dart';
import 'models.dart';
import 'store_catalog.dart' show isRemovedWord;

class ContentStore extends ChangeNotifier {
  ContentStore._();
  static final ContentStore instance = ContentStore._();

  static const _kLibrary = 'nwsb_content_library';
  static const _kBooks = 'nwsb_content_books';
  static const _kWords = 'nwsb_content_words';
  static const _kMeanings = 'nwsb_content_meanings';
  static const _kPublished = 'nwsb_content_words_published_v1';

  /// The library before admin-mode edits: shipped → cached → content/library.
  List<Word> _base = const [];

  /// Admin-mode words — the `words/{key}` collection, raw, by key. A doc
  /// with `status: 'archived'` takes the word out; any other doc replaces
  /// (or adds) the word with that key.
  Map<String, Map<String, dynamic>> _published = const {};

  /// Words that ship inside the app with their own client recordings
  /// (assets/content/client_words.json). Kept apart from library.json
  /// because tools/export-content.mjs rewrites that file on every build,
  /// and apart from `_base` because a Firestore content/library publish
  /// replaces `_base` wholesale. Each one is added to the library unless a
  /// word with the same key is already there (or archived in admin mode).
  List<Word> _client = const [];
  Map<String, Map<String, dynamic>> _clientRaw = const {};

  List<Word> _library = const [];
  List<Book> _books = const [];
  List<Shelf> _shelves = const [];
  List<Meaning> _meanings = const [];

  List<Word> get library => _library;
  List<Book> get books => _books;
  List<Shelf> get shelves => _shelves;
  List<Meaning> get meanings => _meanings;

  bool _started = false;
  final List<StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>> _subs =
      [];

  /// Stages one and two, both synchronous as far as the UI is concerned:
  /// by the time the first frame is built there is already something to
  /// draw. Stage three is started and left running.
  Future<void> start() async {
    if (_started) return;
    _started = true;

    await _loadShipped();
    await _loadCached();
    _recompute();
    notifyListeners();

    _watch();
  }

  // ── 1. What ships ──────────────────────────────────────────────────
  Future<void> _loadShipped() async {
    _base = await _bundle('assets/content/library.json', Word.from);
    _books = await _bundle('assets/content/books.json', Book.from);
    _shelves = await _bundle('assets/content/words.json', Shelf.from);
    _meanings = await _bundle('assets/content/meanings.json', Meaning.from);
    await _loadClientWords();
  }

  Future<void> _loadClientWords() async {
    try {
      final raw = jsonDecode(
          await rootBundle.loadString('assets/content/client_words.json'));
      final items = raw is Map ? raw['items'] : raw;
      if (items is! List) return;
      _setClientWords(items);
    } catch (e) {
      debugPrint('NowssB content: no client words ($e)');
    }
  }

  /// Test hook: load client words (raw maps) and rebuild the library.
  @visibleForTesting
  void debugSetClientWords(List<dynamic> items) {
    _setClientWords(items);
    _recompute();
    notifyListeners();
  }

  void _setClientWords(List<dynamic> items) {
    final words = <Word>[];
    final byKey = <String, Map<String, dynamic>>{};
    for (final it in items) {
      if (it is! Map) continue;
      final m = Map<String, dynamic>.from(it);
      final w = Word.from(m);
      if (w == null) continue;
      words.add(w);
      byKey[w.key] = m;
    }
    _client = words;
    _clientRaw = byKey;
  }

  /// The raw shipped entry for a client-recorded word (with its `practice`
  /// block), or null when [key] is not one.
  Map<String, dynamic>? clientWordRaw(String key) => _clientRaw[key];

  /// Keys of every word that ships with the client's own recordings.
  Iterable<String> get clientWordKeys => _clientRaw.keys;

  /// Client-recorded words as parsed, before the library's filters.
  @visibleForTesting
  List<Word> get clientWords => _client;

  Future<List<T>> _bundle<T>(String path, T? Function(dynamic) parse) async {
    try {
      final raw = jsonDecode(await rootBundle.loadString(path));
      final items = raw is Map ? raw['items'] : raw;
      if (items is! List) return const [];
      return items.map(parse).whereType<T>().toList();
    } catch (e) {
      // A missing bundled file is not fatal — Firestore is still coming.
      debugPrint('NowssB content: no shipped copy at $path ($e)');
      return <T>[];
    }
  }

  // ── 2. The last copy seen ──────────────────────────────────────────
  Future<void> _loadCached() async {
    final p = await SharedPreferences.getInstance();
    _base = _cached(p, _kLibrary, Word.from) ?? _base;
    try {
      final raw = p.getString(_kPublished);
      if (raw != null && raw.isNotEmpty) {
        final m = jsonDecode(raw);
        if (m is Map) {
          _published = {
            for (final e in m.entries)
              if (e.value is Map)
                '${e.key}': Map<String, dynamic>.from(e.value as Map),
          };
        }
      }
    } catch (_) {}
    _books = _cached(p, _kBooks, Book.from) ?? _books;
    _shelves = _cached(p, _kWords, Shelf.from) ?? _shelves;
    _meanings = _cached(p, _kMeanings, Meaning.from) ?? _meanings;
  }

  List<T>? _cached<T>(
      SharedPreferences p, String key, T? Function(dynamic) parse) {
    final s = p.getString(key);
    if (s == null || s.isEmpty) return null;
    try {
      final raw = jsonDecode(s);
      if (raw is! List) return null;
      final out = raw.map(parse).whereType<T>().toList();
      return out.isEmpty ? null : out;
    } catch (_) {
      return null;
    }
  }

  Future<void> _cache(String key, List<dynamic> raw) async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(key, jsonEncode(raw));
    } catch (_) {
      // Out of disk, or a platform that refuses. The app still works; it
      // just starts from the shipped copy next time.
    }
  }

  // ── 3. Firestore, watched ──────────────────────────────────────────
  void _watch() {
    // No Firebase on this build yet — see lib/data/firebase.dart. The two
    // local stages above already ran, so the app is full rather than empty;
    // it just does not receive published edits until google-services.json
    // lands. Touching FirebaseFirestore.instance without an initialised app
    // throws, so this is a return and not a try/catch.
    if (!NwsbFirebase.ready) return;

    final db = FirebaseFirestore.instance;
    _bind(db, 'library', _kLibrary, Word.from, (v) {
      _base = v;
      _recompute();
    });
    _watchPublished(db);
    _bind(db, 'books', _kBooks, Book.from, (v) => _books = v);
    _bind(db, 'words', _kWords, Shelf.from, (v) => _shelves = v);
    _bind(db, 'meanings', _kMeanings, Meaning.from, (v) => _meanings = v);
  }

  void _bind<T>(
    FirebaseFirestore db,
    String docId,
    String cacheKey,
    T? Function(dynamic) parse,
    void Function(List<T>) assign,
  ) {
    _subs.add(
      db.collection('content').doc(docId).snapshots().listen(
        (snap) {
          if (!snap.exists) return;
          final items = snap.data()?['items'];
          if (items is! List) return;
          final clean = items.map(parse).whereType<T>().toList();
          // An empty or unparseable publish never blanks a full screen.
          if (clean.isEmpty) return;
          assign(clean);
          notifyListeners();
          _cache(cacheKey, items);
        },
        // Offline, or refused by the rules. The cache stands and the app
        // carries on — exactly what the web does.
        onError: (e) => debugPrint('NowssB content: $docId — $e'),
      ),
    );
  }

  // ── 4. Admin-mode words (words/{key}) ──────────────────────────────
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _wordsSub;

  void _watchPublished(FirebaseFirestore db) {
    _wordsSub = db.collection('words').snapshots().listen(
      (snap) {
        // A first answer from an empty local cache is not "no words".
        if (snap.metadata.isFromCache && snap.docs.isEmpty) return;
        final next = <String, Map<String, dynamic>>{};
        for (final d in snap.docs) {
          final m = Map<String, dynamic>.from(d.data());
          m.remove('updatedAt');
          m.remove('createdAt');
          m['key'] ??= d.id;
          next[d.id] = m;
        }
        _published = next;
        _recompute();
        notifyListeners();
        _cachePublished();
      },
      onError: (e) => debugPrint('NowssB content: words — $e'),
    );
  }

  Future<void> _cachePublished() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(_kPublished, jsonEncode(_published));
    } catch (_) {}
  }

  /// Base library with admin-mode edits laid over it, in the base order;
  /// brand-new words go at the end.
  void _recompute() {
    // Removed words (store_catalog.dart kRemovedWordKeys) stay out even
    // when a published doc or an old cache still carries one.
    final all = [
      for (final w in _withClientWords(_overlayPublished()))
        if (!isRemovedWord(w.key) && !isRemovedWord(w.word)) w
    ];
    // Only words with the client's own recordings are shown. Every other
    // word keeps its data and assets and comes back the moment its
    // recording is added to client_words.json (or this switch is off). With
    // no recordings at all the library is simply empty (the screens show
    // their empty states) until the recordings are added again.
    final recorded = {for (final w in _client) w.key};
    _library = recordedWordsOnly
        ? [for (final w in all) if (recorded.contains(w.key)) w]
        : all;
  }

  /// Show only words that have the client's recordings (Ribon, Nov 24).
  /// Off in the unit-test runner, whose fixtures use the full library; a
  /// test of the switch sets it on.
  static bool recordedWordsOnly = !_runningTests;
  static bool get _runningTests {
    try {
      return Platform.environment.containsKey('FLUTTER_TEST');
    } catch (_) {
      return false;
    }
  }

  /// Recomputes the shown library after [recordedWordsOnly] changes.
  @visibleForTesting
  /// Test hook: show exactly [words] as the library (empty for the empty state).
  @visibleForTesting
  void debugSetLibrary(List<Word> words) {
    _library = List.of(words);
    notifyListeners();
  }

  void debugRecompute() {
    _recompute();
    notifyListeners();
  }

  List<Word> _withClientWords(List<Word> lib) {
    if (_client.isEmpty) return lib;
    final byClient = {for (final w in _client) w.key: w};
    final merged = <Word>[];
    final have = <String>{};
    for (final w in lib) {
      have.add(w.key);
      final cw = byClient[w.key];
      if (cw == null || _published[w.key]?['status'] == 'archived') {
        merged.add(w);
        continue;
      }
      merged.add(Word(
        key: w.key,
        word: w.word.isNotEmpty ? w.word : cw.word,
        deva: cw.deva.isNotEmpty ? cw.deva : w.deva,
        translit: w.translit.isNotEmpty ? w.translit : cw.translit,
        phonetic: w.phonetic.isNotEmpty ? w.phonetic : cw.phonetic,
        parts: w.parts.isNotEmpty ? w.parts : cw.parts,
        audioMale: cw.audioMale.isNotEmpty ? cw.audioMale : w.audioMale,
        audioFemale:
            cw.audioFemale.isNotEmpty ? cw.audioFemale : w.audioFemale,
        organ: w.organ,
        origin: w.origin.isNotEmpty ? w.origin : cw.origin,
        benefit: w.benefit,
        meaning: cw.meaning.isNotEmpty ? cw.meaning : w.meaning,
        mouthPos: w.mouthPos,
        resonance: w.resonance,
        mistake: w.mistake,
        tip: w.tip,
        categories: w.categories.isNotEmpty ? w.categories : cw.categories,
        gender: w.gender,
        time: w.time,
        price: w.price,
        img: w.img.isNotEmpty ? w.img : cw.img,
        audio: cw.audio.isNotEmpty ? cw.audio : w.audio,
        description: cw.description.isNotEmpty ? cw.description : w.description,
        meanings: w.meanings.isNotEmpty ? w.meanings : cw.meanings,
        stage: w.stage,
        video: w.video,
        videoPoster: w.videoPoster,
        images: w.images,
        stages: cw.stages.isNotEmpty ? cw.stages : w.stages,
        notes: w.notes,
      ));
    }
    for (final w in _client) {
      if (!have.contains(w.key) && _published[w.key]?['status'] != 'archived') {
        merged.add(w);
      }
    }
    return merged;
  }

  List<Word> _overlayPublished() {
    if (_published.isEmpty) return _base;
    final out = <Word>[];
    final seen = <String>{};
    for (final w in _base) {
      seen.add(w.key);
      final over = _published[w.key];
      if (over == null) {
        out.add(w);
        continue;
      }
      if (over['status'] == 'archived') continue;
      out.add(Word.from(over) ?? w);
    }
    for (final e in _published.entries) {
      if (seen.contains(e.key) || e.value['status'] == 'archived') continue;
      final w = Word.from(e.value);
      if (w != null) out.add(w);
    }
    return out;
  }

  /// The admin-mode doc for [key], raw, if there is one.
  Map<String, dynamic>? publishedFor(String key) => _published[key];

  /// Every word the app knows about including archived admin-mode ones —
  /// for the admin word list.
  List<Word> get baseLibrary => _base;

  @override
  void dispose() {
    _wordsSub?.cancel();
    for (final s in _subs) {
      s.cancel();
    }
    _subs.clear();
    super.dispose();
  }
}
