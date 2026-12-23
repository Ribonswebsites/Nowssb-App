/// Shared colours, greeting and account name for the Playlist pages.
library;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart' show Color;
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/day_part.dart';
import '../../data/firebase.dart';

const kPlaylistVoid = Color(0xFF07080C);
const kPlaylistInk = Color(0xFF111218);
const kPlaylistPanel = Color(0xFF16171E);
const kPlaylistSheet = Color(0xFFF6F6F8);
const kPlaylistTitle = Color(0xFF1A1A22);
const kPlaylistMuted = Color(0xFF6B6E7A);
const kPlaylistHair = Color(0xFFD4D6DC);

/// Time-of-day greeting used on Playlist home. Night uses Good Evening.
String playlistGreeting() {
  return switch (DayClock.part) {
    DayPart.morning => 'Good Morning!',
    DayPart.afternoon => 'Good Afternoon!',
    DayPart.evening => 'Good Evening!',
    DayPart.night => 'Good Evening!',
  };
}

/// Prefs name, else the signed-in display name, else [fallback].
Future<String> loadPlaylistUserName({String fallback = 'Listener'}) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('nowssb_name')?.trim() ?? '';
    if (saved.isNotEmpty) return saved;
    if (NwsbFirebase.ready) {
      final n = FirebaseAuth.instance.currentUser?.displayName?.trim() ?? '';
      if (n.isNotEmpty) return n;
    }
  } catch (_) {}
  return fallback;
}

/// One or two lines for the side-menu name.
List<String> splitDisplayName(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((s) => s.isNotEmpty)
      .toList();
  if (parts.length >= 2) {
    return [parts.first, parts.sublist(1).join(' ')];
  }
  return [name.trim().isEmpty ? 'Listener' : name.trim()];
}

/// First word, for the Playlist home greeting.
String firstNameOf(String name) {
  final lines = splitDisplayName(name);
  return lines.first;
}
