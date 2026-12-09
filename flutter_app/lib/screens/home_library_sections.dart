/// "Trending words for you" and "Browse by category" as they look in the
/// Library, for both home pages. Same glass sections, same pictures, same
/// taps (play a word, open a word, open a category). The Library keeps its own.
library;

import 'package:flutter/material.dart';

import '../data/content.dart';
import '../data/models.dart';
import '../data/practice_progress.dart';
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
    if (all.isEmpty) return const SizedBox.shrink();
    final trending = all.take(12).toList();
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
          trailing: GlassPill(label: 'Play all', onTap: () => _play(trending.first)),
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
    // Same dark, purple glass look as the Library, kept inside its own panel so
    // the rest of the (light) home is untouched.
    return Container(
      key: const ValueKey('home-library-panel'),
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2A1450), Color(0xFF120A26), Color(0xFF1F0F3D)],
        ),
        boxShadow: const [
          BoxShadow(color: Color(0x33000000), blurRadius: 18, offset: Offset(0, 10)),
        ],
      ),
      child: sections,
    );
  }
}
