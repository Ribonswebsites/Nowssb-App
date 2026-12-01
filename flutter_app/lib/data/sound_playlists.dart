/// Sound Library playlists for the home Playlist row, and the per-account
/// Recently Played list used on the phone home.
library;

import 'package:shared_preferences/shared_preferences.dart';

import '../screens/practice_player.dart' show playerCoverArtFor;
import '../screens/store/store_word_page.dart' show kBannedWordPhotos;
import 'models.dart';
import 'word_posters.dart';

export 'recently_played.dart';

/// One Sound Library category and the words in it.
class SoundPlaylist {
  const SoundPlaylist({
    required this.name,
    required this.words,
    required this.cover,
  });

  final String name;
  final List<Word> words;
  final String cover;

  int get trackCount => words.length;

  String get tracksLabel {
    final n = trackCount;
    return n == 1 ? '1 Track' : '$n Tracks';
  }
}

const _collectionArts = <String>[
  'assets/store/collections/elements.webp',
  'assets/store/collections/sacred.webp',
  'assets/store/collections/nature.webp',
  'assets/store/collections/peace.webp',
  'assets/store/collections/cosmos.webp',
  'assets/store/collections/identity.webp',
  'assets/store/collections/family.webp',
  'assets/store/collections/ancient.webp',
  'assets/store/collections/warriors.webp',
  'assets/store/collections/mythical.webp',
  'assets/store/collections/elite.webp',
  'assets/store/collections/premium.webp',
  'assets/store/collections/sale.webp',
  'assets/store/collections/black.webp',
  'assets/store/collections/white.webp',
];

bool _bannedArt(String path) {
  final low = path.toLowerCase();
  return kBannedWordPhotos.any(
    (w) =>
        low.contains('/$w.') ||
        low.contains('/$w-') ||
        low.contains('/$w.webp'),
  );
}

bool _usableArt(String path, Set<String> used) {
  if (path.isEmpty || _bannedArt(path) || used.contains(path)) return false;
  return true;
}

String _coverForWords(List<Word> words, Set<String> used) {
  for (final w in words) {
    final art = playerCoverArtFor(w, 0);
    if (_usableArt(art, used) && art != kNowssbPoster) return art;
  }
  for (final art in _collectionArts) {
    if (_usableArt(art, used)) return art;
  }
  for (final w in words) {
    final art = playerCoverArtFor(w, 0);
    if (_usableArt(art, used)) return art;
  }
  return kNowssbPoster;
}

/// Cover for one word in a list, never repeating an already used path
/// when another real picture is available.
String uniqueWordArt(Word word, Set<String> used) {
  final own = playerCoverArtFor(word, 0);
  if (_usableArt(own, used) && own != kNowssbPoster) {
    used.add(own);
    return own;
  }
  for (final art in _collectionArts) {
    if (_usableArt(art, used)) {
      used.add(art);
      return art;
    }
  }
  if (_usableArt(own, used)) {
    used.add(own);
    return own;
  }
  used.add(own);
  return own;
}

/// The largest Sound Library categories in [all], each with its own cover.
List<SoundPlaylist> soundPlaylists(List<Word> all, {int limit = 4}) {
  final by = <String, List<Word>>{};
  for (final w in all) {
    for (final c in w.categories) {
      final k = c.trim();
      if (k.isEmpty) continue;
      (by[k] ??= <Word>[]).add(w);
    }
  }
  final ranked = [for (final e in by.entries) MapEntry(e.key, e.value)]
    ..sort((a, b) {
      final c = b.value.length.compareTo(a.value.length);
      return c != 0 ? c : a.key.compareTo(b.key);
    });
  final used = <String>{};
  final out = <SoundPlaylist>[];
  for (final e in ranked) {
    if (out.length >= limit) break;
    final cover = _coverForWords(e.value, used);
    used.add(cover);
    out.add(SoundPlaylist(name: e.key, words: e.value, cover: cover));
  }
  return out;
}

/// Line under a title: origin, else body area, else NowssB.
String playlistArtist(Word word) {
  final origin = word.origin.trim();
  if (origin.isNotEmpty) return origin;
  final organ = word.organ.trim();
  if (organ.isNotEmpty) return organ;
  return 'NowssB';
}

/// Grey second line on a track row: category and type.
String playlistTrackSub(Word word) {
  final cat = word.categories.isNotEmpty ? word.categories.first.trim() : '';
  final kind = word.time.trim().isNotEmpty ? word.time.trim() : 'Word';
  if (cat.isEmpty) return kind;
  return '$cat  ·  $kind';
}

/// How long this word's spoken parts last, or null when the app does not
/// know (no timed parts). Never a made-up length.
Duration? playlistDurationOf(Word word) {
  if (word.parts.isNotEmpty) {
    final sec = word.parts.fold<double>(0, (a, p) => a + p.hold);
    if (sec > 0) return Duration(milliseconds: (sec * 1000).round());
  }
  return null;
}

/// m:ss, or '--:--' for a length nobody knows.
String formatPlaylistTime(Duration? d) {
  if (d == null) return '--:--';
  final total = d.inSeconds;
  final m = total ~/ 60;
  final s = total % 60;
  return '$m:${s.toString().padLeft(2, '0')}';
}

const likedWordsKey = 'nwsb_liked_words';

Future<Set<String>> loadLikedWords() async {
  final prefs = await SharedPreferences.getInstance();
  return (prefs.getStringList(likedWordsKey) ?? const <String>[]).toSet();
}

Future<bool> toggleLikedWord(String name) async {
  final prefs = await SharedPreferences.getInstance();
  final set = (prefs.getStringList(likedWordsKey) ?? const <String>[]).toSet();
  if (set.contains(name)) {
    set.remove(name);
  } else {
    set.add(name);
  }
  await prefs.setStringList(likedWordsKey, set.toList());
  return set.contains(name);
}
