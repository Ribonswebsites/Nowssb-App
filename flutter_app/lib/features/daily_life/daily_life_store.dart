/// Local Daily Life memory: first-run guide and saved practices.
library;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

const kDailyLifeGuideSeenKey = 'nwsb_daily_life_guide_seen';
const kDailyLifeSavedKey = 'nwsb_daily_life_saved';

class DailyLifeStore extends ChangeNotifier {
  DailyLifeStore._();
  static final DailyLifeStore instance = DailyLifeStore._();

  bool _guideSeen = false;
  final Set<String> _saved = <String>{};
  bool _loaded = false;

  bool get guideSeen => _guideSeen;
  bool get loaded => _loaded;
  Set<String> get saved => Set.unmodifiable(_saved);

  bool isSaved(String id) => _saved.contains(id);

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _guideSeen = prefs.getBool(kDailyLifeGuideSeenKey) ?? false;
      _saved
        ..clear()
        ..addAll(prefs.getStringList(kDailyLifeSavedKey) ?? const <String>[]);
    } catch (_) {
      _guideSeen = false;
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> markGuideSeen() async {
    _guideSeen = true;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(kDailyLifeGuideSeenKey, true);
    } catch (_) {}
  }

  Future<void> toggleSaved(String id) async {
    if (_saved.contains(id)) {
      _saved.remove(id);
    } else {
      _saved.add(id);
    }
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(kDailyLifeSavedKey, _saved.toList());
    } catch (_) {}
  }
}
