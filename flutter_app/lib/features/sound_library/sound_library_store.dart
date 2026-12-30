/// Local favourites for the Sound library.
library;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

const kSoundFavKey = 'nwsb_sound_library_favs';

class SoundLibraryStore extends ChangeNotifier {
  SoundLibraryStore._();
  static final SoundLibraryStore instance = SoundLibraryStore._();

  final Set<String> _favs = <String>{};
  bool _loaded = false;

  bool isFav(String key) => _favs.contains(key);

  Future<void> load() async {
    if (_loaded) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      _favs
        ..clear()
        ..addAll(prefs.getStringList(kSoundFavKey) ?? const <String>[]);
    } catch (_) {}
    _loaded = true;
    notifyListeners();
  }

  Future<void> toggle(String key) async {
    if (key.isEmpty) return;
    if (!_favs.add(key)) _favs.remove(key);
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(kSoundFavKey, _favs.toList());
    } catch (_) {}
  }
}
