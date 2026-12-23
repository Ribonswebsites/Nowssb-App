/// NowssB Trending v2 — Practice (Ribon, Dec 23): a clean session header,
/// horizontal word selector pills, a dark playback deck with a slim wave
/// accent and compact numbered session rows. Static editorial backdrop —
/// no background video, no repeated split cards.
library;

import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../data/practice_progress.dart';
import '../../shell/nav_shell.dart' show NavClearance;
import '../../theme/fashion_trending.dart';
import 'trend_v2_kit.dart';

class TrendV2Practice extends StatefulWidget {
  const TrendV2Practice({
    super.key,
    required this.title,
    required this.words,
    required this.also,
    required this.onPlayFrom,
    required this.onOpenWord,
  });

  final String title;
  final List<Word> words;
  final List<Word> also;

  /// Opens the player on [words] starting at the given index.
  final ValueChanged<int> onPlayFrom;
  final ValueChanged<Word> onOpenWord;

  @override
  State<TrendV2Practice> createState() => _TrendV2PracticeState();
}

class _TrendV2PracticeState extends State<TrendV2Practice> {
  int _i = 0;

  @override
  Widget build(BuildContext context) {
    final words = widget.words;
    final i = words.isEmpty ? 0 : _i.clamp(0, words.length - 1);
    final w = words.isEmpty ? null : words[i];
    final nav = Navigator.of(context).canPop();
    final bottom = NavClearance.of(context) > 0 ? NavClearance.of(context) : MediaQuery.paddingOf(context).bottom + 48;
    final done = PracticeProgress.instance.todaySessions;
    const goal = PracticeProgress.dailyPracticeGoal;

    return Scaffold(
      key: const ValueKey('f2-practice'),
      backgroundColor: Colors.black,
      body: Stack(fit: StackFit.expand, children: [
        const Positioned.fill(child: TrendV2Backdrop()),
        SafeArea(
          bottom: false,
          child: ListView(
            padding: EdgeInsets.fromLTRB(0, 6, 0, bottom + 24),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 16, 0),
                child: Row(children: [
                  if (nav)
                    IconButton(onPressed: () => Navigator.of(context).maybePop(), icon: const Icon(Icons.arrow_back_rounded, color: Colors.white))
                  else
                    const SizedBox(width: 8),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('TODAY · PRACTICE', style: T2.eyebrow),
                      const SizedBox(height: 4),
                      Text(widget.title, style: T2.h1, maxLines: 1, overflow: TextOverflow.ellipsis),
                    ]),
                  ),
                  Container(
                    key: const ValueKey('f2-practice-progress'),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(color: const Color(0xE6111216), borderRadius: BorderRadius.circular(20), border: Border.all(color: T2.line)),
                    child: Text('${done > goal ? goal : done}/$goal today', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
                  ),
                ]),
              ),
              if (words.isNotEmpty) ...[
                SizedBox(
                  height: 62,
                  child: ListView.separated(
                    key: const ValueKey('f2-practice-pills'),
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 6),
                    itemCount: words.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (context, k) => T2Chip(words[k].word, selected: k == i, onTap: () => setState(() => _i = k)),
                  ),
                ),
                _Deck(
                  word: w!,
                  index: i,
                  total: words.length,
                  onPlay: () => widget.onPlayFrom(i),
                  onPrev: i > 0 ? () => setState(() => _i = i - 1) : null,
                  onNext: i < words.length - 1 ? () => setState(() => _i = i + 1) : null,
                  onOpen: () => widget.onOpenWord(w),
                ),
                const T2Head('This session', eyebrow: 'Tap a word to open it'),
                _Rows(key: const ValueKey('f2-practice-rows'), words: words, start: 0, selected: i, onTap: widget.onOpenWord),
              ],
              if (widget.also.isNotEmpty) ...[
                const T2Head('Also today', eyebrow: 'Every other word'),
                _Rows(words: widget.also.take(8).toList(), start: words.length, selected: -1, onTap: widget.onOpenWord),
              ],
            ],
          ),
        ),
      ]),
    );
  }
}

class _Deck extends StatelessWidget {
  const _Deck({required this.word, required this.index, required this.total, required this.onPlay, required this.onPrev, required this.onNext, required this.onOpen});
  final Word word;
  final int index;
  final int total;
  final VoidCallback onPlay;
  final VoidCallback? onPrev;
  final VoidCallback? onNext;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
        child: T2Box(
          key: const ValueKey('f2-practice-deck'),
          color: const Color(0xF2080809),
          radius: 28,
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
          onTap: onOpen,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Text('WORD ${index + 1} OF $total', style: T2.eyebrow),
              const Spacer(),
              const T2Dot(Color(0xFF2F8BFF)),
            ]),
            const SizedBox(height: 16),
            Text(word.word, style: const TextStyle(color: Colors.white, fontSize: 36, height: 1, fontWeight: FontWeight.w700, letterSpacing: -0.8), maxLines: 1, overflow: TextOverflow.ellipsis),
            if (word.deva.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(word.deva, style: const TextStyle(color: T2.sub, fontSize: 18), maxLines: 1, overflow: TextOverflow.ellipsis),
            ],
            const SizedBox(height: 6),
            Text(word.meaning.isNotEmpty ? word.meaning : word.benefit, style: T2.body, maxLines: 2, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 18),
            // Slim wave accent as the deck's "waveform".
            const T2WaveStrip(key: ValueKey('f2-practice-wave'), hue: TrendHue.cobalt, height: 46, radius: 14),
            const SizedBox(height: 18),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              IconButton(onPressed: onPrev, icon: Icon(Icons.skip_previous_rounded, color: onPrev == null ? T2.muted : Colors.white, size: 30)),
              const SizedBox(width: 18),
              InkWell(
                key: const ValueKey('f2-practice-play'),
                onTap: onPlay,
                customBorder: const CircleBorder(),
                child: Container(
                  width: 66,
                  height: 66,
                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  child: const Icon(Icons.play_arrow_rounded, color: Colors.black, size: 38),
                ),
              ),
              const SizedBox(width: 18),
              IconButton(onPressed: onNext, icon: Icon(Icons.skip_next_rounded, color: onNext == null ? T2.muted : Colors.white, size: 30)),
            ]),
          ]),
        ),
      );
}

class _Rows extends StatelessWidget {
  const _Rows({super.key, required this.words, required this.start, required this.selected, required this.onTap});
  final List<Word> words;
  final int start;
  final int selected;
  final ValueChanged<Word> onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Container(
          decoration: BoxDecoration(color: const Color(0xEB0D0E11), borderRadius: BorderRadius.circular(20), border: Border.all(color: T2.line)),
          clipBehavior: Clip.antiAlias,
          child: Material(
            color: Colors.transparent,
            child: Column(children: [
              for (var k = 0; k < words.length; k++) ...[
                if (k > 0) const T2Divider(indent: 56),
                InkWell(
                  onTap: () => onTap(words[k]),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Row(children: [
                      SizedBox(
                        width: 28,
                        child: Text((start + k + 1).toString().padLeft(2, '0'),
                            style: TextStyle(color: k == selected ? Colors.white : T2.muted, fontSize: 13, fontWeight: FontWeight.w700)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(words[k].word, style: T2.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                          Text(words[k].meaning.isNotEmpty ? words[k].meaning : words[k].benefit, style: T2.body, maxLines: 1, overflow: TextOverflow.ellipsis),
                        ]),
                      ),
                      if (k == selected) ...[const T2Dot(Color(0xFF2F8BFF)), const SizedBox(width: 10)],
                      const Icon(Icons.chevron_right_rounded, color: T2.muted, size: 20),
                    ]),
                  ),
                ),
              ],
            ]),
          ),
        ),
      );
}
