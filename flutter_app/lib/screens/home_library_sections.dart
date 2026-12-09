/// "Trending words for you" and "Browse by category" as they look in the
/// Library, for both home pages. Same glass sections, same pictures, same
/// taps (play a word, open a word, open a category). The Library keeps its own.
library;

import 'package:flutter/material.dart';

import '../data/content.dart';
import '../data/models.dart';
import '../data/practice_progress.dart';
import '../data/trending_words.dart';
import '../data/word_art.dart';
import '../widgets/sound_glass.dart';
import 'practice_player.dart';
import 'sound_library.dart' show SoundCategoryScreen;
import 'word_detail.dart';

class HomeLibrarySections extends StatefulWidget {
  const HomeLibrarySections({super.key});

  @override
  State<HomeLibrarySections> createState() => _HomeLibrarySectionsState();
}

class _HomeLibrarySectionsState extends State<HomeLibrarySections> {
  final SoundArtLedger _ledger = SoundArtLedger();

  @override
  void initState() {
    super.initState();
    ContentStore.instance.addListener(_changed);
    WordArt.instance.addListener(_changed);
  }

  @override
  void dispose() {
    ContentStore.instance.removeListener(_changed);
    WordArt.instance.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  void _play(Word w) => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => PracticePlayerScreen(words: [w], title: w.word)),
      );

  /// Play all: the whole Trending list goes to the player as its queue, in
  /// order, starting from the first word.
  void _playAll(List<Word> list) {
    if (list.isEmpty) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PracticePlayerScreen(words: List.of(list), title: 'Trending words for you'),
      ),
    );
  }

  void _open(Word w) => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => WordDetail(word: w)),
      );

  void _category(String c) => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => SoundCategoryScreen(category: c)),
      );

  Word? _lastPlayed(List<Word> all) {
    for (final s in PracticeProgress.instance.sessionsSnapshot) {
      final name = '${s['word'] ?? ''}'.trim();
      if (name.isEmpty) continue;
      for (final w in all) {
        if (w.word == name) return w;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final all = ContentStore.instance.library;
    if (all.isEmpty) return _panel(_emptyState());
    // Same Trending words, same order, as the Sound Library Trending section.
    final trending = trendingWords(all).take(12).toList();
    final picks = [
      for (final w in trending)
        SlPick(word: w, art: _ledger.pick('t:${w.word}', preferred: WordArt.instance.imageFor(w.word, ''))),
    ];
    final cats = <String>{for (final w in all) ...w.categories}.toList()..sort();
    final stations = <SlStation>[
      for (final c in cats)
        () {
          final inCat = all.where((w) => w.categories.contains(c)).toList();
          final n = inCat.length;
          final names = inCat.take(3).map((w) => w.word).join(', ');
          return SlStation(
            id: c,
            title: c,
            subtitle: '$n word${n == 1 ? '' : 's'}${names.isEmpty ? '' : ' · $names'}',
            avatars: [
              for (var i = 0; i < (inCat.length < 3 ? inCat.length : 3); i++) _ledger.pick('c:$c:$i', avatar: true),
            ],
            onTap: () => _category(c),
            onLongPress: () => _category(c),
          );
        }(),
    ];
    final sections = Column(
      key: const ValueKey('home-library-sections'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlassSection(
          title: 'Trending words for you',
          subline: 'Pick up where you left off',
          slot: 'home_library_sections.Trending',
          trailing: GlassPill(label: 'Play all', onTap: () => _playAll(trending)),
          child: GlassNowPlayingGrid(
            picks: picks,
            onPlay: _play,
            onOpen: _open,
            lastPlayed: _lastPlayed(all),
            headerArt: (w) => _ledger.pick('np:${w.word}'),
          ),
        ),
        if (stations.isNotEmpty)
          GlassSection(
            title: 'Browse by category',
            subline: 'Pick a mood, open its words',
            slot: 'home_library_sections.Browse',
            child: GlassStationRow(stations: stations),
          ),
      ],
    );
    // Black glass, like the Sound Library's glass panes, on a plain black
    // plate so the glass reads black on the light Normal home and on the
    // Fashion home alike (no purple). Kept inside this panel; the rest of
    // the home and the backdrop are untouched.
    return _panel(sections);
  }

  Widget _panel(Widget child) {
    return Container(
      key: const ValueKey('home-library-panel'),
      clipBehavior: Clip.antiAlias,
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        color: Colors.black,
      ),
      child: child,
    );
  }

  /// Shown in the panel when there are no words to list yet.
  Widget _emptyState() => const Padding(
        key: ValueKey('home-library-empty'),
        padding: EdgeInsets.fromLTRB(24, 28, 24, 30),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Trending words for you',
              style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700),
            ),
            SizedBox(height: 8),
            Text(
              'No words here yet. New words will show up here soon.',
              style: TextStyle(color: Color(0x99FFFFFF), fontSize: 14),
            ),
          ],
        ),
      );
}
