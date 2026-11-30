/// Words this account (or this phone, when signed out) has played, newest first.
library;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'firebase.dart';
import 'models.dart';

/// Words the signed-in account (or this phone, when signed out) played,
/// newest first.
class RecentlyPlayed extends ChangeNotifier {
  RecentlyPlayed._();
  static final RecentlyPlayed instance = RecentlyPlayed._();

  static const _prefix = 'nwsb_recently_played_v1';
  static const _max = 30;

  List<String> _keys = const [];
  var _ready = false;

  bool get ready => _ready;
  List<String> get keys => List.unmodifiable(_keys);

  String _storageKey() {
    String? uid;
    if (NwsbFirebase.ready) {
      try {
        uid = FirebaseAuth.instance.currentUser?.uid;
      } catch (_) {
        uid = null;
      }
    }
    if (uid == null || uid.isEmpty) return _prefix;
    return '${_prefix}_$uid';
  }

  Future<void> ensureLoaded() async {
    if (_ready) return;
    final prefs = await SharedPreferences.getInstance();
    _keys = prefs.getStringList(_storageKey()) ?? const <String>[];
    _ready = true;
    notifyListeners();
  }

  /// Reload when the signed-in account changes.
  Future<void> reload() async {
    _ready = false;
    await ensureLoaded();
  }

  Future<void> record(Word word) async {
    await ensureLoaded();
    final key = word.key.trim().isEmpty ? word.word.trim() : word.key.trim();
    if (key.isEmpty) return;
    final next = [
      key,
      for (final k in _keys)
        if (k != key) k,
    ];
    if (next.length > _max) next.removeRange(_max, next.length);
    if (next.join('\u0001') == _keys.join('\u0001')) return;
    _keys = next;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_storageKey(), _keys);
  }

  List<Word> wordsFrom(List<Word> library, {int limit = 8}) {
    if (_keys.isEmpty) return const [];
    final byKey = {for (final w in library) w.key: w};
    final byName = {for (final w in library) w.word: w};
    final out = <Word>[];
    final seen = <String>{};
    for (final k in _keys) {
      final w = byKey[k] ?? byName[k];
      if (w == null) continue;
      if (!seen.add(w.key)) continue;
      out.add(w);
      if (out.length >= limit) break;
    }
    return out;
  }
}
