/// NowssB Trending v2 — Sound Library (Ribon, Dec 23). Its own layout:
/// a slim title bar, a recommended-audio banner topped by a thin wave strip,
/// horizontal category chips and a compact two-column audio tile grid —
/// over the static editorial backdrop, no background video.
library;

import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../shell/nav_shell.dart' show NavClearance;
import '../../theme/fashion_trending.dart';
import 'trend_v2_kit.dart';

class TrendV2Library extends StatelessWidget {
  const TrendV2Library({
    super.key,
    required this.words,
    required this.chips,
    required this.chip,
    required this.onChip,
    required this.onPlayWord,
    required this.onOpenWord,
    required this.onMeanings,
    required this.onPractice,
    required this.art,
    required this.embedded,
    required this.onBack,
  });

  final List<Word> words;
  final List<String> chips;
  final String chip;
  final ValueChanged<String> onChip;
  final ValueChanged<Word> onPlayWord;
  final ValueChanged<Word> onOpenWord;
  final VoidCallback onMeanings;
  final VoidCallback onPractice;
  final String Function(String word) art;
  final bool embedded;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final featured = words.isEmpty ? null : words[DateTime.now().hour % words.length];
    final rows = (words.length / 2).ceil();
    final bottom = NavClearance.of(context) > 0 ? NavClearance.of(context) : MediaQuery.paddingOf(context).bottom + 48;
    return Scaffold(
      key: const ValueKey('f2-library'),
      backgroundColor: Colors.black,
      body: Stack(fit: StackFit.expand, children: [
        const Positioned.fill(child: TrendV2Backdrop()),
        SafeArea(
          bottom: false,
          child: CustomScrollView(slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 16, 4),
                child: Row(children: [
                  if (!embedded)
                    IconButton(onPressed: onBack, icon: const Icon(Icons.arrow_back_rounded, color: Colors.white))
                  else
                    const SizedBox(width: 8),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('SHABDAPATHY · ${words.length} WORDS', style: T2.eyebrow, maxLines: 1, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 4),
                      const Text('Sound Library', style: T2.h1, maxLines: 1, overflow: TextOverflow.ellipsis),
                    ]),
                  ),
                  const T2Badge(Icons.graphic_eq_rounded, size: 42, color: Color(0xFFFFC566)),
                ]),
              ),
            ),
            if (featured != null)
              SliverToBoxAdapter(child: _Featured(word: featured, art: art(featured.word), onPlay: () => onPlayWord(featured), onOpen: () => onOpenWord(featured))),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 58,
                child: ListView.separated(
                  key: const ValueKey('f2-library-chips'),
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                  itemCount: chips.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, i) => T2Chip(chips[i], selected: chips[i] == chip, onTap: () => onChip(chips[i])),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                child: Row(children: [
                  Expanded(child: _Gate(key: const ValueKey('f2-library-practice'), icon: Icons.mic_none_rounded, label: 'Practise now', onTap: onPractice)),
                  const SizedBox(width: 10),
                  Expanded(child: _Gate(key: const ValueKey('f2-library-meanings'), icon: Icons.auto_stories_outlined, label: 'Meanings', onTap: onMeanings)),
                ]),
              ),
            ),
            const SliverToBoxAdapter(child: T2Head('All sounds', eyebrow: 'Tap to play', padding: EdgeInsets.fromLTRB(20, 16, 12, 10))),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, bottom + 24),
              sliver: SliverList.builder(
                itemCount: rows,
                itemBuilder: (context, r) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    for (var c = 0; c < 2; c++) ...[
                      if (c == 1) const SizedBox(width: 10),
                      Expanded(
                        child: r * 2 + c < words.length
                            ? _Tile(
                                key: ValueKey('f2-library-tile-${r * 2 + c}'),
                                word: words[r * 2 + c],
                                art: art(words[r * 2 + c].word),
                                onPlay: () => onPlayWord(words[r * 2 + c]),
                                onOpen: () => onOpenWord(words[r * 2 + c]),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ]),
                ),
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}

class _Featured extends StatelessWidget {
  const _Featured({required this.word, required this.art, required this.onPlay, required this.onOpen});
  final Word word;
  final String art;
  final VoidCallback onPlay;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
        child: T2Box(
          key: const ValueKey('f2-library-featured'),
          padding: EdgeInsets.zero,
          color: const Color(0xF0090909),
          radius: 24,
          onTap: onOpen,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            // The wave film as a slim waveform strip — an accent, not a page film.
            const ClipRRect(
              borderRadius: BorderRadius.vertical(top: Radius.circular(23)),
              child: T2WaveStrip(key: ValueKey('f2-library-wave-strip'), hue: TrendHue.amber, height: 58),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
              child: Row(children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: SizedBox(width: 64, height: 64, child: Image.asset(art, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFF1A1B21)))),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('RECOMMENDED THIS HOUR', style: T2.eyebrow, maxLines: 1, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 5),
                    Text(word.word, style: T2.h2, maxLines: 1, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 2),
                    Text(word.meaning.isNotEmpty ? word.meaning : word.benefit, style: T2.body, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ]),
                ),
                const SizedBox(width: 10),
                InkWell(
                  key: const ValueKey('f2-library-play-featured'),
                  onTap: onPlay,
                  customBorder: const CircleBorder(),
                  child: Container(
                    width: 50,
                    height: 50,
                    decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                    child: const Icon(Icons.play_arrow_rounded, color: Colors.black, size: 30),
                  ),
                ),
              ]),
            ),
          ]),
        ),
      );
}

class _Gate extends StatelessWidget {
  const _Gate({super.key, required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => T2Box(
        radius: 16,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        color: const Color(0xE6111216),
        onTap: onTap,
        child: Row(children: [
          Icon(icon, size: 18, color: Colors.white),
          const SizedBox(width: 8),
          Expanded(child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis)),
          const Icon(Icons.arrow_outward_rounded, size: 16, color: T2.muted),
        ]),
      );
}

class _Tile extends StatelessWidget {
  const _Tile({super.key, required this.word, required this.art, required this.onPlay, required this.onOpen});
  final Word word;
  final String art;
  final VoidCallback onPlay;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => T2Box(
        radius: 18,
        padding: const EdgeInsets.all(8),
        color: const Color(0xEB111216),
        onTap: onOpen,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          AspectRatio(
            aspectRatio: 1.35,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.asset(art, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFF1A1B21))),
            ),
          ),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(word.word, style: const TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
                if (word.deva.isNotEmpty)
                  Text(word.deva, style: const TextStyle(color: T2.sub, fontSize: 11.5), maxLines: 1, overflow: TextOverflow.ellipsis),
              ]),
            ),
            const SizedBox(width: 6),
            InkWell(
              onTap: onPlay,
              customBorder: const CircleBorder(),
              child: Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: const Color(0x4DFFFFFF))),
                child: const Icon(Icons.play_arrow_rounded, size: 18, color: Colors.white),
              ),
            ),
          ]),
        ]),
      );
}
