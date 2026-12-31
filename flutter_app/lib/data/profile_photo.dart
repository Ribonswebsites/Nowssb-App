/// The signed-in user's profile photo, from the same sources Profile uses.
///
/// Order: a file picked on this phone ([prefsPathKey]), then a saved or
/// uploaded URL ([prefsUrlKey]), then the account [photoURL], then the
/// bundled default 3D figurine. Never a letter, never the Store bag. [notifyListeners] so every
/// [UserAvatar] updates as soon as the photo changes.
library;

import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'firebase.dart';

/// Local gallery/camera file path, as written by Profile.
const kProfilePhotoPathKey = 'nwsb_photo_path';

/// Saved http(s) photo URL (upload or a prebuilt NowssB face).
const kProfilePhotoUrlKey = 'nwsb_local_photo';

/// Bundled fallback when the user has not chosen a photo, or the chosen
/// one fails to load. Already in pubspec (`assets/profile/rails/`).
const kDefaultAvatarAsset = 'assets/avatars/figurine_headphones.webp';

class ProfilePhoto extends ChangeNotifier {
  ProfilePhoto._();
  static final instance = ProfilePhoto._();

  /// Tests: when non-null, skip prefs/account. An empty string forces the default asset.
  static String? debugUrl;

  /// Tests: local file override. An empty string means no file.
  static String? debugPath;

  String? _path;
  String? _url;
  bool _loaded = false;
  Future<void>? _loading;

  bool get loaded => _loaded;

  /// The local file, if it still exists.
  String? get filePath {
    if (debugPath != null) return debugPath!.isEmpty ? null : debugPath;
    final p = _path;
    if (p == null || p.isEmpty) return null;
    if (p.startsWith('assets/')) return p;
    if (!File(p).existsSync()) return null;
    return p;
  }

  /// The remembered or account http(s) URL, if any.
  String? get networkUrl {
    if (debugUrl != null) return debugUrl!.isEmpty ? null : debugUrl;
    final u = _url;
    if (u == null || !u.startsWith('http')) return null;
    return u;
  }

  bool get hasChosenPhoto => filePath != null || networkUrl != null;

  /// Load from prefs and the account. Safe to call often; no-ops when unchanged.
  Future<void> refresh() {
    return _loading ??= _refresh().whenComplete(() => _loading = null);
  }

  Future<void> _refresh() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      var path = prefs.getString(kProfilePhotoPathKey);
      final bundled = path != null && path.startsWith('assets/');
      if (!bundled && path != null && path.isNotEmpty && !File(path).existsSync()) {
        path = null;
      }
      var url = prefs.getString(kProfilePhotoUrlKey) ?? '';
      if (url.isEmpty && NwsbFirebase.ready) {
        url = FirebaseAuth.instance.currentUser?.photoURL ?? '';
      }
      final u = url.startsWith('http') ? url : null;
      _bind(path: (path != null && path.isNotEmpty) ? path : null, url: u);
    } catch (_) {
      _bind(path: _path, url: _url);
    }
  }

  /// Push a newly picked local file so every avatar updates at once.
  /// Prefs are written by the caller (Profile) or by this method.
  Future<void> setLocalFile(String path, {bool writePrefs = true}) async {
    if (writePrefs) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(kProfilePhotoPathKey, path);
    }
    _bind(path: path, url: _url);
  }

  /// Push a saved http(s) URL and drop the local file (prebuilt or uploaded).
  Future<void> setNetworkUrl(String url, {bool writePrefs = true}) async {
    if (writePrefs) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(kProfilePhotoUrlKey, url);
      await prefs.remove(kProfilePhotoPathKey);
    }
    _bind(path: null, url: url);
  }

  /// In-memory bind after Profile has already written prefs.
  void bind({String? path, String? url}) => _bind(path: path, url: url);

  void _bind({String? path, String? url}) {
    final p = (path != null && path.isNotEmpty) ? path : null;
    final u = (url != null && url.startsWith('http')) ? url : null;
    final changed = p != _path || u != _url || !_loaded;
    _path = p;
    _url = u;
    _loaded = true;
    if (changed) notifyListeners();
  }

  /// Reset test overrides and in-memory state. Does not touch prefs.
  @visibleForTesting
  void resetForTest() {
    debugUrl = null;
    debugPath = null;
    _path = null;
    _url = null;
    _loaded = false;
    _loading = null;
  }
}
