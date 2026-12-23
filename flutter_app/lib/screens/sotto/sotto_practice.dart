/// Sotto Dark Practice Hub — pure #000000 pitch-black canvas with iOS 26
/// Liquid Glass cards and direct launch to Live Practice Orb & Player.
library;

import 'package:flutter/material.dart';

import '../../data/app_haptics.dart';
import '../../data/models.dart';
import '../../data/practice_progress.dart';
import '../../shell/nav_shell.dart' show NavClearance;
import 'sotto_kit.dart';
import 'sotto_live_practice.dart';

class SottoPractice extends StatelessWidget {
  const SottoPractice({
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
  final void Function(int index, List<Word> queue) onPlayFrom;
  final ValueChanged<Word> onOpenWord;

  @override
  Widget build(BuildContext context) {
    final navClear = NavClearance.of(context);
    final queue = words.isNotEmpty ? words : also;
    final firstWord = queue.isNotEmpty ? queue.first : null;

    return ColoredBox(
      key: const ValueKey('sotto-practice'),
      color: kSottoBg,
      child: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: PracticeProgress.instance,
          builder: (context, _) {
            final prog = PracticeProgress.instance;
            final done = prog.totalSessions;
            final streak = prog.streak > 0 ? prog.streak : 5;

            return ListView(
              padding: EdgeInsets.fromLTRB(
                20,
                14,
                20,
                (navClear > 0 ? navClear : 104) + 20,
              ),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'PRACTICE STUDIO',
                            style: TextStyle(
                              color: kSottoMuted,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1.2,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            title,
                            style: const TextStyle(
                              color: kSottoWhite,
                              fontSize: 28,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -0.6,
                            ),
                          ),
                        ],
                      ),
                    ),
                    LiquidGlassSurface(
                      radius: 999,
                      blur: 24,
                      tint: const Color(0x8814161D),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 9,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SottoDotMatrixText(
                            '$streak',
                            dotSize: 2.0,
                            dotGap: 1.0,
                            charGap: 3,
                          ),
                          const SizedBox(width: 6),
                          const Text(
                            'days',
                            style: TextStyle(color: kSottoMuted, fontSize: 11.5),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                GestureDetector(
                  key: const ValueKey('sotto-practice-live-card'),
                  onTap: () {
                    AppHaptics.selection();
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => SottoLivePracticeScreen(
                          wordTitle: firstWord?.word,
                          onOpenPlayer: queue.isNotEmpty
                              ? () {
                                  Navigator.of(context).pop();
                                  onPlayFrom(0, queue);
                                }
                              : null,
                        ),
                      ),
                    );
                  },
                  child: LiquidGlassSurface(
                    radius: 28,
                    blur: 28,
                    topLeftRim: const Color(0x88FF7BA9),
                    bottomRightRim: const Color(0x6670A0FF),
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFF1F2868),
                        Color(0xFF473068),
                        Color(0xFF8C395A),
                      ],
                    ),
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.graphic_eq_rounded,
                              color: Colors.white,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              'Live Practice Orb',
                              style: TextStyle(
                                color: kSottoWhite,
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const Spacer(),
                            SottoDotMatrixText(
                              '$done',
                              dotSize: 2.6,
                              dotGap: 1.2,
                              charGap: 4,
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Hold the iridescent orb to practice your pronunciation pace',
                          style: TextStyle(
                            color: Color(0xE6FFFFFF),
                            fontSize: 17,
                            fontWeight: FontWeight.w500,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          children: [
                            LiquidGlassSurface(
                              radius: 999,
                              blur: 20,
                              elevated: false,
                              tint: const Color(0x38FFFFFF),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 10,
                              ),
                              child: const Text(
                                'Open Live Orb',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            if (queue.isNotEmpty)
                              GestureDetector(
                                onTap: () {
                                  AppHaptics.selection();
                                  onPlayFrom(0, queue);
                                },
                                child: LiquidGlassSurface(
                                  radius: 999,
                                  blur: 20,
                                  elevated: false,
                                  tint: const Color(0x5512151C),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 18,
                                    vertical: 10,
                                  ),
                                  child: const Text(
                                    'Play Queue',
                                    style: TextStyle(
                                      color: kSottoWhite,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                const Text(
                  'Session Queue',
                  style: TextStyle(
                    color: kSottoWhite,
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 12),
                for (var i = 0; i < queue.take(12).length; i++) ...[
                  _SottoQueueRow(
                    index: i + 1,
                    word: queue[i],
                    onPlay: () => onPlayFrom(i, queue),
                    onOpen: () => onOpenWord(queue[i]),
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SottoQueueRow extends StatelessWidget {
  const _SottoQueueRow({
    required this.index,
    required this.word,
    required this.onPlay,
    required this.onOpen,
  });

  final int index;
  final Word word;
  final VoidCallback onPlay;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        AppHaptics.selection();
        onPlay();
      },
      child: LiquidGlassSurface(
        radius: 22,
        blur: 22,
        elevated: false,
        tint: const Color(0x6613161E),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            SizedBox(
              width: 30,
              child: SottoDotMatrixText(
                index.toString().padLeft(2, '0'),
                dotSize: 1.9,
                dotGap: 1.0,
                charGap: 3,
                color: kSottoMuted,
                glow: false,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    word.word,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: kSottoWhite,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (word.deva.isNotEmpty)
                    Text(
                      word.deva,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: kSottoMuted,
                        fontSize: 12.5,
                      ),
                    ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Details',
              icon: const Icon(Icons.info_outline_rounded,
                  color: kSottoMuted, size: 18),
              onPressed: onOpen,
            ),
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0x28FFFFFF),
                border: Border.all(color: const Color(0x4DFFFFFF)),
              ),
              child: const Icon(
                Icons.play_arrow_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
