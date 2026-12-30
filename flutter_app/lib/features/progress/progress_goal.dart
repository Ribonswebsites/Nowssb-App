/// Daily practice goal set by the My Progress intro scale, kept on the phone.
library;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ProgressGoal extends ChangeNotifier {
  ProgressGoal._();
  static final instance = ProgressGoal._();

  static const prefKey = 'nwsb_progress_daily_goal';
  static const sessionKey = 'nwsb_progress_session_mins';
  static const modeKey = 'nwsb_progress_mode';
  static const introKey = 'nwsb_progress_intro_v1';
  static const minGoal = 1;
  static const maxGoal = 8;

  int _goal = 3;
  int _sessionMins = 3;
  int _mode = 1;
  bool _loaded = false;
  bool _introSeen = false;

  int get goal => _goal;
  int get sessionMins => _sessionMins;
  int get mode => _mode;
  bool get loaded => _loaded;
  bool get introSeen => _introSeen;

  static const modeNames = ['FOCUS', 'EASY', 'DEEP'];

  String get modeName => modeNames[_mode.clamp(0, 2)];

  Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      _goal = (p.getInt(prefKey) ?? 3).clamp(minGoal, maxGoal);
      _sessionMins = (p.getInt(sessionKey) ?? 3).clamp(1, 12);
      _mode = (p.getInt(modeKey) ?? 1).clamp(0, 2);
      _introSeen = p.getBool(introKey) ?? false;
    } catch (_) {}
    _loaded = true;
    notifyListeners();
  }

  Future<void> setSessionMins(int value) async {
    final next = value.clamp(1, 12);
    if (next == _sessionMins && _loaded) return;
    _sessionMins = next;
    notifyListeners();
    try {
      final p = await SharedPreferences.getInstance();
      await p.setInt(sessionKey, next);
    } catch (_) {}
  }

  Future<void> setMode(int value) async {
    final next = value.clamp(0, 2);
    if (next == _mode && _loaded) return;
    _mode = next;
    notifyListeners();
    try {
      final p = await SharedPreferences.getInstance();
      await p.setInt(modeKey, next);
    } catch (_) {}
  }

  Future<void> setGoal(int value) async {
    final next = value.clamp(minGoal, maxGoal);
    if (next == _goal && _loaded) return;
    _goal = next;
    notifyListeners();
    try {
      final p = await SharedPreferences.getInstance();
      await p.setInt(prefKey, next);
    } catch (_) {}
  }

  Future<void> markIntroSeen() async {
    _introSeen = true;
    notifyListeners();
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool(introKey, true);
    } catch (_) {}
  }

  Future<void> reopenIntro() async {
    _introSeen = false;
    notifyListeners();
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool(introKey, false);
    } catch (_) {}
  }

  @visibleForTesting
  void debugReset() {
    _goal = 3;
    _sessionMins = 3;
    _mode = 1;
    _loaded = false;
    _introSeen = false;
  }
}
