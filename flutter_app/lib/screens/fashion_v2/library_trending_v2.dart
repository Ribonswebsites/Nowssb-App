/// NowssB Trending v2 — Sound Library (Ribon, Dec 23), on a normal app's
/// "find" structure (Ribon's Instagram reference): title with quick round
/// actions, a search bar with a Practise pill, filter chips, one big
/// featured photo card with a frosted info bar, a "Recommended for you"
/// rail and the full two-column grid — NowssB frosted glass over the static
/// editorial backdrop, the Store's real photography on every card, no video.
library;

import 'package:nowssb/widgets/nowssb_icon.dart';
import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../shell/nav_shell.dart' show NavClearance;
import 'trend_v2_kit.dart';

class TrendV2Library extends StatefulWidget {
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
  final bool embedded;
  final VoidCallback onBack;

  @override
  State<TrendV2Library> createState() => _TrendV2LibraryState();
}

class _TrendV2LibraryState extends State<TrendV2Library> {
  final _search = TextEditingController();
  String _q = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _q.trim().toLowerCase();
    final all = widget.words;
    final words = q.isEmpty
        ? all
        : all.where((w) => w.word.toLowerCase().contains(q) || w.meaning.toLowerCase().contains(q)).toList();
    final featured = words.isEmpty ? null : words[DateTime.now().hour % words.length];
    final rec = [for (final w in words) if (w != featured) w].take(6).toList();
    final photos = t2PhotoMap([
      if (featured != null) 'featured:${featured.word}',
      for (final w in rec) 'rec:${w.word}',
      for (final w in words) w.word,
    ]);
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
                padding: const EdgeInsets.fromLTRB(12, 10, 16, 4),
                child: Row(children: [
                  if (!widget.embedded)
                    IconButton(onPressed: widget.onBack, icon: const IconlyIcon(Icons.arrow_back_rounded, color: Colors.white))
                  else
                    const SizedBox(width: 8),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text('Sound Library', style: T2.h1, maxLines: 1)),
                      const SizedBox(height: 4),
                      Row(children: [
                        const IconlyIcon(Icons.graphic_eq_rounded, size: 14, color: Color(0xFFFF8A3D)),
                        const SizedBox(width: 4),
                        Flexible(child: Text('Shabdapathy · ${all.length} words', style: T2.body, maxLines: 1, overflow: TextOverflow.ellipsis)),
                      ]),
                    ]),
                  ),
                  T2Round(Icons.auto_stories_outlined, key: const ValueKey('f2-library-meanings'), tooltip: 'Meanings', onTap: widget.onMeanings),
                  const SizedBox(width: 8),
                  T2Round(Icons.mic_none_rounded, key: const ValueKey('f2-library-practice'), tooltip: 'Practise now', onTap: widget.onPractice),
                ]),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: T2Search(
                  key: const ValueKey('f2-library-search'),
                  controller: _search,
                  hint: 'Search words',
                  onChanged: (v) => setState(() => _q = v),
                  action: 'Practise',
                  actionIcon: Icons.mic_none_rounded,
                  onAction: widget.onPractice,
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 58,
                child: ListView.separated(
                  key: const ValueKey('f2-library-chips'),
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                  itemCount: widget.chips.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, i) => T2Chip(widget.chips[i], selected: widget.chips[i] == widget.chip, onTap: () => widget.onChip(widget.chips[i])),
                ),
              ),
            ),
            if (featured != null)
              SliverToBoxAdapter(
                child: _Featured(
                  word: featured,
                  count: words.length,
                  art: photos['featured:${featured.word}'] ?? t2WordPhoto(featured.word),
                  onPlay: () => widget.onPlayWord(featured),
                  onOpen: () => widget.onOpenWord(featured),
                ),
              ),
            if (rec.isNotEmpty) ...[
              const SliverToBoxAdapter(child: T2Head('Recommended for you', padding: EdgeInsets.fromLTRB(20, 24, 12, 12))),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 176,
                  child: ListView.separated(
                    key: const ValueKey('f2-library-rec'),
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: rec.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 12),
                    itemBuilder: (context, i) => _RecCard(
                      key: ValueKey('f2-library-rec-$i'),
                      word: rec[i],
                      art: photos['rec:${rec[i].word}'] ?? t2WordPhoto(rec[i].word),
                      onPlay: () => widget.onPlayWord(rec[i]),
                      onOpen: () => widget.onOpenWord(rec[i]),
                    ),
                  ),
                ),
              ),
            ],
            SliverToBoxAdapter(child: T2Head(q.isEmpty ? 'All sounds' : 'Results', eyebrow: '${words.length} words', padding: const EdgeInsets.fromLTRB(20, 24, 12, 12))),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, bottom + 24),
              sliver: SliverList.builder(
                itemCount: rows,
                itemBuilder: (context, r) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    for (var c = 0; c < 2; c++) ...[
                      if (c == 1) const SizedBox(width: 12),
                      Expanded(
                        child: r * 2 + c < words.length
                            ? _Tile(
                                key: ValueKey('f2-library-tile-${r * 2 + c}'),
                                word: words[r * 2 + c],
                                art: photos[words[r * 2 + c].word] ?? t2WordPhoto(words[r * 2 + c].word),
                                onPlay: () => widget.onPlayWord(words[r * 2 + c]),
                                onOpen: () => widget.onOpenWord(words[r * 2 + c]),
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

Widget _playButton({Key? key, required VoidCallback onTap, double size = 44, bool light = true}) => InkWell(
      key: key,
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: light ? Colors.white : const Color(0x33FFFFFF),
          shape: BoxShape.circle,
          border: light ? null : Border.all(color: const Color(0x4DFFFFFF)),
        ),
        child: IconlyIcon(Icons.play_arrow_rounded, color: light ? Colors.black : Colors.white, size: size * 0.6),
      ),
    );

/// The big featured card: a Store photo with a frosted info bar at its foot.
class _Featured extends StatelessWidget {
  const _Featured({required this.word, required this.count, required this.art, required this.onPlay, required this.onOpen});
  final Word word;
  final int count;
  final String art;
  final VoidCallback onPlay;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
        child: GestureDetector(
          key: const ValueKey('f2-library-featured'),
          onTap: onOpen,
          child: AspectRatio(
            aspectRatio: 1.2,
            child: Container(
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(26), border: Border.all(color: const Color(0x24FFFFFF))),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(26),
                child: Stack(fit: StackFit.expand, children: [
                  T2Photo(art, key: const ValueKey('f2-library-featured-photo')),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x33000000), Color(0x00000000), Color(0x66000000)],
                        stops: [0, 0.5, 1],
                      ),
                    ),
                  ),
                  Positioned(left: 12, top: 12, child: T2Tag('Recommended this hour · $count words', icon: Icons.headphones_rounded)),
                  Positioned(
                    left: 10,
                    right: 10,
                    bottom: 10,
                    child: T2Box(
                      radius: 20,
                      color: const Color(0xA60B0B0E),
                      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
                      child: Row(children: [
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(word.word, style: T2.h2, maxLines: 1, overflow: TextOverflow.ellipsis),
                            const SizedBox(height: 2),
                            Text('Tap to play · 2 min', style: T2.body, maxLines: 1, overflow: TextOverflow.ellipsis),
                          ]),
                        ),
                        const SizedBox(width: 10),
                        _playButton(key: const ValueKey('f2-library-play-featured'), onTap: onPlay, size: 46),
                      ]),
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ),
      );
}

/// "Recommended for you" photo card: tags on top, title and play at the foot.
class _RecCard extends StatelessWidget {
  const _RecCard({super.key, required this.word, required this.art, required this.onPlay, required this.onOpen});
  final Word word;
  final String art;
  final VoidCallback onPlay;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onOpen,
        child: SizedBox(
          width: 250,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Stack(fit: StackFit.expand, children: [
              T2Photo(art),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x14000000), Color(0xCC000000)],
                    stops: [0.3, 1],
                  ),
                ),
              ),
              Positioned(
                left: 10,
                top: 10,
                right: 10,
                child: Row(children: [
                                    const T2Tag('2 min', icon: Icons.timer_outlined),
                ]),
              ),
              Positioned(
                left: 14,
                right: 10,
                bottom: 12,
                child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(word.word, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700), maxLines: 1, overflow: TextOverflow.ellipsis),
                      Text('Tap to play', style: const TextStyle(color: Color(0xCCFFFFFF), fontSize: 11.5), maxLines: 1, overflow: TextOverflow.ellipsis),
                    ]),
                  ),
                  const SizedBox(width: 8),
                  _playButton(onTap: onPlay, size: 36),
                ]),
              ),
            ]),
          ),
        ),
      );
}

/// Grid tile: Store photo, word and a play button.
class _Tile extends StatelessWidget {
  const _Tile({super.key, required this.word, required this.art, required this.onPlay, required this.onOpen});
  final Word word;
  final String art;
  final VoidCallback onPlay;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => T2Box(
        radius: 20,
        padding: const EdgeInsets.all(8),
        onTap: onOpen,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          AspectRatio(aspectRatio: 1.15, child: T2Photo(art, radius: 14)),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(word.word, style: const TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(word.deva.isNotEmpty ? word.deva : '2 min', style: const TextStyle(color: T2.sub, fontSize: 11.5), maxLines: 1, overflow: TextOverflow.ellipsis),
              ]),
            ),
            const SizedBox(width: 6),
            _playButton(onTap: onPlay, size: 32, light: false),
          ]),
        ]),
      );
}
