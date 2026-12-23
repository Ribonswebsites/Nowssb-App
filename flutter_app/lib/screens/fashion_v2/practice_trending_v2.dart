/// NowssB Trending v2 — Practice (Ribon, Dec 23), on a normal workout
/// app's structure (Ribon's Instagram reference): a top bar with the
/// session and today's count, a segmented progress bar of the session's
/// words, one big progress ring with NowssB's wave film framed inside it at
/// its natural size (never stretched), the word, a frosted stat row, a tip
/// card and the play controls, then the session list. NowssB frosted glass
/// over the static editorial backdrop.
library;

import 'package:nowssb/widgets/nowssb_icon.dart';
import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../data/practice_progress.dart';
import '../../shell/nav_shell.dart' show NavClearance;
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
            padding: EdgeInsets.fromLTRB(0, 8, 0, bottom + 24),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                child: Row(children: [
                  if (nav)
                    T2Round(Icons.arrow_back_rounded, tooltip: 'Back', onTap: () => Navigator.of(context).maybePop())
                  else
                    const T2Badge(Icons.graphic_eq_rounded, size: 44, color: Color(0xFFFF8A3D)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(children: [
                      Text(widget.title, style: T2.title.copyWith(fontSize: 16), maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center),
                      const SizedBox(height: 2),
                      Text(words.isEmpty ? 'Practice' : 'Word ${i + 1} of ${words.length}', style: T2.body, maxLines: 1, textAlign: TextAlign.center),
                    ]),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    key: const ValueKey('f2-practice-progress'),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const IconlyIcon(Icons.check_circle_outline_rounded, size: 14, color: Colors.black),
                      const SizedBox(width: 4),
                      Text('${done > goal ? goal : done}/$goal', style: const TextStyle(color: Colors.black, fontSize: 12.5, fontWeight: FontWeight.w700)),
                    ]),
                  ),
                ]),
              ),
              if (words.isNotEmpty) ...[
                // Segmented progress: one bar per word, tap to jump.
                Padding(
                  key: const ValueKey('f2-practice-pills'),
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                  child: Column(children: [
                    Row(children: [
                      Expanded(child: Text(w!.word, style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis)),
                      if (i < words.length - 1)
                        Flexible(child: Text('Next: ${words[i + 1].word}', style: const TextStyle(color: T2.sub, fontSize: 11.5), maxLines: 1, overflow: TextOverflow.ellipsis)),
                    ]),
                    const SizedBox(height: 8),
                    Row(children: [
                      for (var k = 0; k < words.length; k++) ...[
                        Expanded(
                          child: GestureDetector(
                            key: ValueKey('f2-practice-seg-$k'),
                            onTap: () => setState(() => _i = k),
                            behavior: HitTestBehavior.opaque,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Container(
                                height: 4,
                                decoration: BoxDecoration(
                                  gradient: k <= i ? const LinearGradient(colors: [Color(0xFFFF8A3D), Color(0xFFFFB86B)]) : null,
                                  color: k <= i ? null : const Color(0x26FFFFFF),
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (k < words.length - 1) const SizedBox(width: 5),
                      ],
                    ]),
                  ]),
                ),
                _Deck(
                  word: w,
                  index: i,
                  total: words.length,
                  done: done > goal ? goal : done,
                  goal: goal,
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
  const _Deck({required this.word, required this.index, required this.total, required this.done, required this.goal, required this.onPlay, required this.onPrev, required this.onNext, required this.onOpen});
  final Word word;
  final int index;
  final int total;
  final int done;
  final int goal;
  final VoidCallback onPlay;
  final VoidCallback? onPrev;
  final VoidCallback? onNext;
  final VoidCallback onOpen;

  Widget _stat(IconData icon, Color tint, String value, String label) => Expanded(
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          IconlyIcon(icon, size: 18, color: tint),
          const SizedBox(width: 6),
          Flexible(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(value, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700), maxLines: 1, overflow: TextOverflow.ellipsis),
              Text(label, style: const TextStyle(color: T2.sub, fontSize: 10), maxLines: 1, overflow: TextOverflow.ellipsis),
            ]),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final ring = (MediaQuery.sizeOf(context).width * 0.62).clamp(190.0, 250.0);
    final line = word.deva;
    return Padding(
      key: const ValueKey('f2-practice-deck'),
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Center(
          child: T2Ring(
            key: const ValueKey('f2-practice-ring'),
            value: (index + 1) / total,
            size: ring,
            stroke: 9,
            // NowssB's wave film inside the ring, at its natural 16:9 size.
            child: T2WaveCircle(key: const ValueKey('f2-practice-wave-ring'), size: ring - 34),
          ),
        ),
        const SizedBox(height: 16),
        Text(word.word, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 30, height: 1.05, fontWeight: FontWeight.w700, letterSpacing: -0.6), maxLines: 1, overflow: TextOverflow.ellipsis),
        if (line.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(line, textAlign: TextAlign.center, style: T2.body, maxLines: 2, overflow: TextOverflow.ellipsis),
        ],
        const SizedBox(height: 16),
        T2Box(
          radius: 22,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.1,
            child: Row(children: [
              _stat(Icons.graphic_eq_rounded, const Color(0xFFFF6B8B), '${index + 1}/$total', 'Words'),
              Container(width: 1, height: 28, color: T2.line),
              _stat(Icons.timer_outlined, const Color(0xFFFFB02E), '2 min', 'Per word'),
              Container(width: 1, height: 28, color: T2.line),
              _stat(Icons.check_circle_outline_rounded, const Color(0xFF9C7BFF), '$done/$goal', 'Today'),
            ]),
          ),
        ),
        const SizedBox(height: 12),
        T2Box(
          key: const ValueKey('f2-practice-tip'),
          radius: 20,
          color: const Color(0xCC1A1424),
          glow: const Color(0xFF9C7BFF),
          glowAt: Alignment.centerLeft,
          padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
          child: Row(children: [
            const IconlyIcon(Icons.lightbulb_outline_rounded, size: 20, color: Color(0xFFFFC566)),
            const SizedBox(width: 10),
            const Expanded(child: Text('Speak slowly — feel each sound.', style: TextStyle(color: Colors.white, fontSize: 12.5), maxLines: 2, overflow: TextOverflow.ellipsis)),
            const SizedBox(width: 8),
            T2Button('Meaning', key: const ValueKey('f2-practice-meaning'), dense: true, height: 34, solid: false, onTap: onOpen),
          ]),
        ),
        const SizedBox(height: 14),
        Row(children: [
          T2Round(Icons.skip_previous_rounded, key: const ValueKey('f2-practice-prev'), size: 52, tooltip: 'Previous word', onTap: onPrev),
          const SizedBox(width: 12),
          Expanded(
            child: Material(
              key: const ValueKey('f2-practice-play'),
              color: Colors.white,
              shape: const StadiumBorder(),
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: onPlay,
                child: const SizedBox(
                  height: 52,
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    IconlyIcon(Icons.play_arrow_rounded, color: Colors.black, size: 24),
                    SizedBox(width: 6),
                    Text('Play word', style: TextStyle(color: Colors.black, fontSize: 15, fontWeight: FontWeight.w700)),
                  ]),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          T2Round(Icons.skip_next_rounded, key: const ValueKey('f2-practice-next'), size: 52, tooltip: 'Next word', onTap: onNext),
        ]),
      ]),
    );
  }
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
                          Text(words[k].deva.isNotEmpty ? words[k].deva : '2 min · tap to open', style: T2.body, maxLines: 1, overflow: TextOverflow.ellipsis),
                        ]),
                      ),
                      if (k == selected) ...[const T2Dot(Color(0xFF2F8BFF)), const SizedBox(width: 10)],
                      const IconlyIcon(Icons.chevron_right_rounded, color: T2.muted, size: 20),
                    ]),
                  ),
                ),
              ],
            ]),
          ),
        ),
      );
}
