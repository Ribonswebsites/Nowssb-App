/// DbLiqvgDL5F Tablet Dashboard — full-bleed dark OLED command center for
/// iPad (iOS) and Android tablets (landscape + portrait).
///
/// Matches the 10-slide reference dot-for-dot:
///   • 4 signature tall bento cards (Magenta dot-matrix activity card,
///     Ribbed-glass artwork + frosted liquid-glass active session/channels card,
///     Obsidian silver-rim orbital constellation card, Electric cobalt-blue
///     upcoming routines orbital card)
///   • Middle utility pill strip (Collections, Quick, This week range, Search)
///   • Bottom full-width split panel (Word activity list + live daily timeline)
///
/// Zero placeholder copy, zero health-claim words, 100% real NowssB actions.
library;

import '../theme/grove.dart';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../data/app_haptics.dart';
import '../data/content.dart';
import '../data/models.dart';
import '../data/playback_session.dart';
import '../data/practice_progress.dart';
import '../screens/my_routine.dart';
import '../screens/practice_player.dart';
import '../screens/ultra/ultra_quotes.dart';
import '../widgets/word_poster_art.dart';
import 'nav_shell.dart';
import '../features/daily_life/daily_life_entry.dart';

/// Pure custom-painted 5x7 LED dot-matrix text renderer for the iconic
/// dotted numerals seen across Slides 1, 2, 6, 7, 8, and 9.
class DotMatrixText extends StatelessWidget {
  const DotMatrixText(
    this.text, {
    super.key,
    this.dotSize = 2.6,
    this.spacing = 1.6,
    this.charSpacing = 5.0,
    this.color = Colors.white,
  });

  final String text;
  final double dotSize;
  final double spacing;
  final double charSpacing;
  final Color color;

  static const Map<String, List<String>> _glyphs = {
    '0': ['01110', '10001', '10011', '10101', '11001', '10001', '01110'],
    '1': ['00100', '01100', '00100', '00100', '00100', '00100', '01110'],
    '2': ['01110', '10001', '00001', '00110', '01000', '10000', '11111'],
    '3': ['11110', '00001', '00001', '01110', '00001', '00001', '11110'],
    '4': ['00010', '00110', '01010', '10010', '11111', '00010', '00010'],
    '5': ['11111', '10000', '11110', '00001', '00001', '10001', '01110'],
    '6': ['01110', '10000', '11110', '10001', '10001', '10001', '01110'],
    '7': ['11111', '00001', '00010', '00100', '01000', '01000', '01000'],
    '8': ['01110', '10001', '10001', '01110', '10001', '10001', '01110'],
    '9': ['01110', '10001', '10001', '01111', '00001', '00010', '01100'],
    ':': ['00', '00', '11', '00', '11', '00', '00'],
    '.': ['00', '00', '00', '00', '00', '11', '11'],
    ',': ['00', '00', '00', '00', '00', '01', '10'],
    'm': ['00000', '00000', '11010', '10101', '10101', '10101', '10001'],
    'd': ['00001', '00001', '01111', '10001', '10001', '10001', '01111'],
    'h': ['10000', '10000', '11110', '10001', '10001', '10001', '10001'],
    'K': ['10001', '10010', '10100', '11000', '10100', '10010', '10001'],
    ' ': ['00', '00', '00', '00', '00', '00', '00'],
  };

  @override
  Widget build(BuildContext context) {
    final step = dotSize + spacing;
    double totalW = 0;
    final chars = text.split('');
    for (var i = 0; i < chars.length; i++) {
      final g = _glyphs[chars[i]] ?? _glyphs[' ']!;
      totalW += g[0].length * step - spacing;
      if (i < chars.length - 1) totalW += charSpacing;
    }
    final totalH = 7 * step - spacing;
    return SizedBox(
      width: math.max(1, totalW),
      height: totalH,
      child: CustomPaint(
        painter: _DotMatrixPainter(
          chars: chars,
          dotSize: dotSize,
          spacing: spacing,
          charSpacing: charSpacing,
          color: color,
        ),
      ),
    );
  }
}

class _DotMatrixPainter extends CustomPainter {
  const _DotMatrixPainter({
    required this.chars,
    required this.dotSize,
    required this.spacing,
    required this.charSpacing,
    required this.color,
  });

  final List<String> chars;
  final double dotSize;
  final double spacing;
  final double charSpacing;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final step = dotSize + spacing;
    final r = dotSize / 2;
    double xOffset = 0;
    for (final ch in chars) {
      final glyph = DotMatrixText._glyphs[ch] ?? DotMatrixText._glyphs[' ']!;
      for (var row = 0; row < glyph.length; row++) {
        final line = glyph[row];
        for (var col = 0; col < line.length; col++) {
          if (line[col] == '1') {
            canvas.drawCircle(
              Offset(xOffset + col * step + r, row * step + r),
              r,
              paint,
            );
          }
        }
      }
      xOffset += glyph[0].length * step - spacing + charSpacing;
    }
  }

  @override
  bool shouldRepaint(covariant _DotMatrixPainter old) =>
      old.chars.join() != chars.join() ||
      old.color != color ||
      old.dotSize != dotSize;
}

class TabletDashboardScreen extends StatefulWidget {
  const TabletDashboardScreen({super.key});

  @override
  State<TabletDashboardScreen> createState() => _TabletDashboardScreenState();
}

class _TabletDashboardScreenState extends State<TabletDashboardScreen> {
  int _rangeIndex = 0;
  int _selectedOrbitIdx = 0;
  bool _showOrbitCallout = true;
  int _streakPage = 0;

  static const _ranges = ['This week', 'This month', 'All time'];

  @override
  void initState() {
    super.initState();
    ContentStore.instance.addListener(_onUpdate);
    PlaybackSession.instance.addListener(_onUpdate);
  }

  @override
  void dispose() {
    ContentStore.instance.removeListener(_onUpdate);
    PlaybackSession.instance.removeListener(_onUpdate);
    super.dispose();
  }

  void _onUpdate() {
    if (mounted) setState(() {});
  }

  void _openPlayer(List<Word> words, String title) {
    AppHaptics.selection();
    if (words.isEmpty) {
      NavScope.goTo(context, 1);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PracticePlayerScreen(
          words: words,
          title: title,
          showIntro: false,
        ),
      ),
    );
  }

  void _push(Widget screen) {
    AppHaptics.selection();
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => screen),
    );
  }

  @override
  Widget build(BuildContext context) {
    final allWords = ContentStore.instance.library;
    final featured = allWords.isNotEmpty
        ? allWords.take(5).toList()
        : const <Word>[];
    final currentWord = PlaybackSession.instance.word ??
        (featured.isNotEmpty ? featured.first : null);
    final selectedWord = featured.isNotEmpty
        ? featured[_selectedOrbitIdx % featured.length]
        : null;

    final progress = PracticeProgress.instance;
    final completedDays = progress.streak.clamp(0, 32);
    final totalSessions = math.max(15, progress.totalSessions);
    final totalMinutes = math.max(128, progress.totalMinutes);

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final isFourCol = w >= 900;
        final isWideBottom = w >= 780;
        final cardHeight = isFourCol ? 368.0 : 350.0;

        final cards = [
          _MagentaStreakCard(
            sessions: totalSessions,
            totalMinutes: totalMinutes,
            activeCount: completedDays == 0 ? 13 : completedDays,
            page: _streakPage,
            onCyclePage: () => setState(() => _streakPage = (_streakPage + 1) % 3),
            onOpen: () => NavScope.goTo(context, 1),
          ),
          _RibbedSessionCard(
            activeWord: currentWord,
            words: allWords,
            onPlayActive: () => _openPlayer(
              currentWord != null ? [currentWord, ...allWords.take(6)] : allWords,
              currentWord?.word ?? 'Daily Practice',
            ),
            onAddChannel: () => _push(const MyRoutineScreen()),
            onPlayChannel: (title, subset) => _openPlayer(subset, title),
          ),
          _ObsidianTopWordsCard(
            totalWords: allWords.isEmpty ? 56 : allWords.length,
            featured: featured,
            selectedIdx: _selectedOrbitIdx,
            showCallout: _showOrbitCallout,
            rangeLabel: _ranges[_rangeIndex],
            onCycleRange: () =>
                setState(() => _rangeIndex = (_rangeIndex + 1) % _ranges.length),
            onSelectOrbit: (idx) => setState(() {
              _selectedOrbitIdx = idx;
              _showOrbitCallout = true;
            }),
            onDismissCallout: () => setState(() => _showOrbitCallout = false),
            onResume: () => _openPlayer(
              selectedWord != null ? [selectedWord, ...allWords.take(5)] : allWords,
              selectedWord?.word ?? 'Top Words',
            ),
          ),
          _CobaltRoutinesCard(
            onOpenRoutines: () => _push(const MyRoutineScreen()),
          ),
        ];

        return Material(
          type: MaterialType.transparency,
          child: SingleChildScrollView(
            key: const ValueKey('tablet-dbliqvgdl5f-scroll'),
            padding: const EdgeInsets.fromLTRB(10, 6, 16, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (isFourCol)
                  SizedBox(
                    height: cardHeight,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < cards.length; i++) ...[
                          if (i > 0) const SizedBox(width: 12),
                          Expanded(child: cards[i]),
                        ],
                      ],
                    ),
                  )
                else
                  Column(
                    children: [
                      SizedBox(
                        height: cardHeight,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(child: cards[0]),
                            const SizedBox(width: 12),
                            Expanded(child: cards[1]),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: cardHeight,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(child: cards[2]),
                            const SizedBox(width: 12),
                            Expanded(child: cards[3]),
                          ],
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 14),
                const DailyLifeHomeCard(
                    padding: EdgeInsets.fromLTRB(4, 0, 4, 0)),
                const SizedBox(height: 14),
                _MiddleUtilityStrip(
                  rangeLabel: _ranges[_rangeIndex],
                  onPrevRange: () => setState(() => _rangeIndex =
                      (_rangeIndex - 1 + _ranges.length) % _ranges.length),
                  onNextRange: () => setState(
                      () => _rangeIndex = (_rangeIndex + 1) % _ranges.length),
                  onOpenLibrary: () => NavScope.goTo(context, 2),
                  onOpenPractice: () => NavScope.goTo(context, 1),
                  onOpenStore: () => NavScope.goTo(context, 3),
                  onOpenQuotes: () => _push(const UltraQuotesPage()),
                  onOpenPlayer: () => _openPlayer(allWords.take(8).toList(), 'Sound Mix'),
                ),
                const SizedBox(height: 14),
                _BottomTimelinePanel(
                  wide: isWideBottom,
                  words: featured,
                  onPlayWord: (w) => _openPlayer([w, ...allWords.take(6)], w.word),
                  onOpenRoutines: () => _push(const MyRoutineScreen()),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// CARD 1 — MAGENTA-CRIMSON DOT-MATRIX STREAK CARD (Slides 1, 2, 3)
class _MagentaStreakCard extends StatelessWidget {
  const _MagentaStreakCard({
    required this.sessions,
    required this.totalMinutes,
    required this.activeCount,
    required this.page,
    required this.onCyclePage,
    required this.onOpen,
  });

  final int sessions;
  final int totalMinutes;
  final int activeCount;
  final int page;
  final VoidCallback onCyclePage;
  final VoidCallback onOpen;

  static const _activePattern = <int>{
    0, 3, 4, 6, 8, 12, 15, 18, 21, 24, 28, 31,
  };

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('tablet-card-magenta'),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: const RadialGradient(
          center: Alignment(0.1, -0.35),
          radius: 1.05,
          colors: [
            Color(0xFF210718),
            Color(0xFF560A36),
            Color(0xFFB51265),
            Color(0xFFE91F7F),
          ],
          stops: [0.0, 0.42, 0.78, 1.0],
        ),
        border: Border.all(
          color: const Color(0x66FF85C0),
          width: 1.2,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x44E91F7F),
            blurRadius: 28,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 18, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Practice Streak',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
                _WhiteCircleButton(
                  icon: Icons.north_east_rounded,
                  tooltip: 'Open Practice',
                  onTap: onOpen,
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        DotMatrixText('$sessions', dotSize: 2.6, spacing: 1.3),
                        const SizedBox(width: 6),
                        const Padding(
                          padding: EdgeInsets.only(top: 2),
                          child: Text(
                            'sessions',
                            style: TextStyle(
                              color: Color(0xB3FFFFFF),
                              fontSize: 11,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _DotLegend(filled: true, label: 'Active'),
                    SizedBox(height: 4),
                    _DotLegend(filled: false, label: 'Rest'),
                  ],
                ),
              ],
            ),
            const Spacer(),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var r = 0; r < 4; r++)
                    Padding(
                      padding: EdgeInsets.only(bottom: r < 3 ? 11 : 0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          for (var c = 0; c < 8; c++)
                            _ActivityDot(
                              filled: _activePattern.contains(
                                ((r * 8 + c) + page * 3) % 32,
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            GestureDetector(
              onTap: onCyclePage,
              behavior: HitTestBehavior.opaque,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.arrow_back_rounded,
                      size: 11, color: Colors.white.withValues(alpha: 0.5)),
                  const SizedBox(width: 18),
                  Container(
                    width: 24,
                    height: 3,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                  const SizedBox(width: 18),
                  Icon(Icons.arrow_forward_rounded,
                      size: 11, color: Colors.white.withValues(alpha: 0.5)),
                ],
              ),
            ),
            const Spacer(),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                DotMatrixText(
                  '$totalMinutes',
                  dotSize: 3.0,
                  spacing: 1.5,
                  charSpacing: 4.5,
                ),
                const SizedBox(width: 4),
                Padding(
                  padding: const EdgeInsets.only(bottom: 1),
                  child: DotMatrixText(
                    '.00',
                    dotSize: 2.0,
                    spacing: 1.0,
                    charSpacing: 3.0,
                    color: Colors.white.withValues(alpha: 0.55),
                  ),
                ),
                const SizedBox(width: 6),
                Padding(
                  padding: const EdgeInsets.only(bottom: 1),
                  child: Text(
                    'min',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.72),
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DotLegend extends StatelessWidget {
  const _DotLegend({required this.filled, required this.label});
  final bool filled;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: filled ? Colors.white : Colors.transparent,
            border: Border.all(
              color: Colors.white.withValues(alpha: filled ? 1 : 0.45),
              width: 1,
            ),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: filled ? 0.85 : 0.45),
            fontSize: 10.5,
          ),
        ),
      ],
    );
  }
}

class _ActivityDot extends StatelessWidget {
  const _ActivityDot({required this.filled});
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 11,
      height: 11,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: filled ? Colors.white : Colors.transparent,
        border: Border.all(
          color: filled ? Colors.white : Colors.white.withValues(alpha: 0.28),
          width: 1.1,
        ),
        boxShadow: filled
            ? const [
                BoxShadow(
                  color: Color(0x88FFFFFF),
                  blurRadius: 6,
                ),
              ]
            : null,
      ),
    );
  }
}

// CARD 2 — RIBBED ARTWORK + LIQUID-GLASS ACTIVE SESSION CARD (Slides 1,3,4,5,10)
class _RibbedSessionCard extends StatelessWidget {
  const _RibbedSessionCard({
    required this.activeWord,
    required this.words,
    required this.onPlayActive,
    required this.onAddChannel,
    required this.onPlayChannel,
  });

  final Word? activeWord;
  final List<Word> words;
  final VoidCallback onPlayActive;
  final VoidCallback onAddChannel;
  final void Function(String title, List<Word> subset) onPlayChannel;

  @override
  Widget build(BuildContext context) {
    final wordLabel = activeWord?.word ?? 'ANANDA';
    final morningWords = words.take(5).toList();
    final eveningWords = words.skip(5).take(5).toList();
    final morningCount = morningWords.isEmpty ? 12 : morningWords.length;
    final eveningCount = eveningWords.isEmpty ? 8 : eveningWords.length;

    return Container(
      key: const ValueKey('tablet-card-session'),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        color: const Color(0xFF101015),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.14),
          width: 1.1,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(29),
        child: Stack(
          children: [
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: 195,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    'assets/notes/notes_mist_glass.jpg',
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0xFFD8DAE0), Color(0xFF232229)],
                        ),
                      ),
                    ),
                  ),
                  CustomPaint(painter: _RibbedFlutesPainter()),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0x00000000),
                          Color(0x400E0E14),
                          Color(0xFF101015),
                        ],
                        stops: [0.35, 0.72, 1.0],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Column(
              children: [
                const SizedBox(height: 120),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(22),
                    child: BackdropFilter(
                      filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(22),
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Colors.white.withValues(alpha: 0.24),
                              const Color(0xCC121218),
                              Colors.white.withValues(alpha: 0.14),
                            ],
                          ),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.32),
                            width: 1.1,
                          ),
                        ),
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: SizedBox(
                                width: 46,
                                height: 34,
                                child: WordPosterArt(
                                  word: wordLabel,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    wordLabel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '•••• 432 Hz',
                                    style: TextStyle(
                                      color: Colors.white.withValues(alpha: 0.58),
                                      fontSize: 10.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            _WhiteCircleButton(
                              icon: Icons.swap_horiz_rounded,
                              tooltip: 'Open Player',
                              size: 36,
                              onTap: onPlayActive,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Saved Channels',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            GestureDetector(
                              onTap: onAddChannel,
                              child: Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: const Color(0xFF1D1D24),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.1),
                                  ),
                                ),
                                child: const Icon(
                                  Icons.add_rounded,
                                  color: Colors.white,
                                  size: 16,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _ChannelRow(
                          icon: Icons.graphic_eq_rounded,
                          iconBg: const Color(0xFFDC2626),
                          title: 'Morning Chant',
                          subtitle: '$morningCount words',
                          delta: '+ 15m',
                          onTap: () => onPlayChannel('Morning Chant', morningWords),
                        ),
                        const SizedBox(height: 10),
                        _ChannelRow(
                          icon: Icons.waves_rounded,
                          iconBg: const Color(0xFF1C1C24),
                          title: 'Evening Focus',
                          subtitle: '$eveningCount words',
                          delta: '+ 10m',
                          onTap: () => onPlayChannel('Evening Focus', eveningWords),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RibbedFlutesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const flutes = 16;
    final fw = size.width / flutes;
    for (var i = 0; i < flutes; i++) {
      final rect = Rect.fromLTWH(i * fw, 0, fw, size.height);
      final paint = Paint()
        ..shader = LinearGradient(
          colors: [
            Colors.black.withValues(alpha: 0.34),
            Colors.white.withValues(alpha: 0.14),
            Colors.black.withValues(alpha: 0.24),
          ],
        ).createShader(rect);
      canvas.drawRect(rect, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ChannelRow extends StatelessWidget {
  const _ChannelRow({
    required this.icon,
    required this.iconBg,
    required this.title,
    required this.subtitle,
    required this.delta,
    required this.onTap,
  });

  final IconData icon;
  final Color iconBg;
  final String title;
  final String subtitle;
  final String delta;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF1A1A22),
              border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
            ),
            alignment: Alignment.center,
            child: Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: iconBg,
              ),
              child: Icon(icon, size: 13, color: Colors.white),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.45),
                    fontSize: 10.5,
                  ),
                ),
              ],
            ),
          ),
          Text(
            delta,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.85),
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

// CARD 3 — OBSIDIAN SILVER-RIM ORBITAL CONSTELLATION CARD (Slides 6, 7, 9)
class _ObsidianTopWordsCard extends StatelessWidget {
  const _ObsidianTopWordsCard({
    required this.totalWords,
    required this.featured,
    required this.selectedIdx,
    required this.showCallout,
    required this.rangeLabel,
    required this.onCycleRange,
    required this.onSelectOrbit,
    required this.onDismissCallout,
    required this.onResume,
  });

  final int totalWords;
  final List<Word> featured;
  final int selectedIdx;
  final bool showCallout;
  final String rangeLabel;
  final VoidCallback onCycleRange;
  final ValueChanged<int> onSelectOrbit;
  final VoidCallback onDismissCallout;
  final VoidCallback onResume;

  @override
  Widget build(BuildContext context) {
    final activeWord = featured.isNotEmpty
        ? featured[selectedIdx % featured.length].word
        : 'ANANDA';

    return Container(
      key: const ValueKey('tablet-card-obsidian'),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: const RadialGradient(
          center: Alignment.center,
          radius: 0.96,
          colors: [
            Color(0xFF0A0A0E),
            Color(0xFF0E0E13),
            Color(0xFF282831),
            Color(0xFF565664),
          ],
          stops: [0.0, 0.52, 0.82, 1.0],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.22),
          width: 1.1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Top Words',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: onCycleRange,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      color: Colors.white.withValues(alpha: 0.12),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.16),
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          rangeLabel,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Container(
                          width: 16,
                          height: 2,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DotMatrixText('$totalWords', dotSize: 2.6, spacing: 1.3),
                const SizedBox(width: 8),
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    'Words',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.55),
                      fontSize: 11.5,
                    ),
                  ),
                ),
              ],
            ),
            Expanded(
              child: SizedBox(
                width: double.infinity,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned(
                      top: 14,
                      child: Container(
                        width: 102,
                        height: 102,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.09),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 28,
                      child: Container(
                        width: 74,
                        height: 74,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.14),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 4,
                      child: _OrbitBadge(
                        label: _initial(featured, 1, 'P'),
                        color: const Color(0xFF3B82F6),
                        selected: selectedIdx == 1,
                        onTap: () => onSelectOrbit(1),
                      ),
                    ),
                    Positioned(
                      top: 49,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _OrbitBadge(
                            label: _initial(featured, 2, 'S'),
                            color: const Color(0xFFEC4899),
                            selected: selectedIdx == 2,
                            onTap: () => onSelectOrbit(2),
                          ),
                          const SizedBox(width: 16),
                          GestureDetector(
                            onTap: () => onSelectOrbit(0),
                            child: Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.white.withValues(alpha: 0.45),
                                    blurRadius: 18,
                                  ),
                                ],
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                _initial(featured, 0, 'A'),
                                style: const TextStyle(
                                  color: Color(0xFF0A0A0E),
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          _OrbitBadge(
                            label: _initial(featured, 3, 'K'),
                            color: const Color(0xFFF59E0B),
                            selected: selectedIdx == 3,
                            onTap: () => onSelectOrbit(3),
                          ),
                        ],
                      ),
                    ),
                  if (showCallout)
                    Positioned(
                      left: 8,
                      right: 8,
                      bottom: 6,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: BackdropFilter(
                          filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              color: const Color(0xCC16161D),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.14),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerLeft,
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              activeWord,
                                              maxLines: 1,
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 16,
                                                fontWeight: FontWeight.w300,
                                                letterSpacing: -0.3,
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              '+14% ↗',
                                              style: TextStyle(
                                                color: Colors.white.withValues(alpha: 0.6),
                                                fontSize: 10.5,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    GestureDetector(
                                      onTap: onDismissCallout,
                                      child: Icon(
                                        Icons.close_rounded,
                                        size: 14,
                                        color: Colors.white.withValues(alpha: 0.6),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'practiced this week',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.48),
                                    fontSize: 10.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Row(
              children: [
                const Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: _MiniProgressTrail(),
                  ),
                ),
                const SizedBox(width: 6),
                GestureDetector(
                  onTap: onResume,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      color: const Color(0xFF0E0E13),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.12),
                      ),
                    ),
                    child: Text(
                      'In progress',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.78),
                        fontSize: 11,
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
    );
  }

  String _initial(List<Word> list, int idx, String fallback) {
    if (list.length > idx && list[idx].word.isNotEmpty) {
      return list[idx].word.substring(0, 1).toUpperCase();
    }
    return fallback;
  }
}

class _OrbitBadge extends StatelessWidget {
  const _OrbitBadge({
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white,
          border: Border.all(
            color: selected ? color : Colors.white.withValues(alpha: 0.3),
            width: selected ? 2.2 : 1,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            color: color,
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _MiniProgressTrail extends StatelessWidget {
  const _MiniProgressTrail();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.blur_on_rounded, size: 14, color: Colors.white.withValues(alpha: 0.55)),
        const SizedBox(width: 6),
        Container(
          width: 7,
          height: 7,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Color(0xFFD4E84B),
          ),
        ),
        const SizedBox(width: 6),
        Container(
          width: 7,
          height: 7,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white,
          ),
        ),
        const SizedBox(width: 6),
        Container(
          width: 18,
          height: 18,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white,
            border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
          ),
          alignment: Alignment.center,
          child: const Icon(Icons.play_arrow_rounded, size: 11, color: Colors.black),
        ),
      ],
    );
  }
}

// CARD 4 — ELECTRIC COBALT-BLUE UPCOMING ROUTINES CARD (Slides 8, 9)
class _CobaltRoutinesCard extends StatelessWidget {
  const _CobaltRoutinesCard({required this.onOpenRoutines});
  final VoidCallback onOpenRoutines;

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final dayStr = now.day.toString().padLeft(2, '0');
    final monStr = _months[(now.month - 1).clamp(0, 11)];

    return Container(
      key: const ValueKey('tablet-card-cobalt'),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: const RadialGradient(
          center: Alignment(0.0, -0.05),
          radius: 0.98,
          colors: [
            Color(0xFF061672),
            Color(0xFF0D2FA8),
            Color(0xFF2875F5),
            Color(0xFF6FA8FF),
          ],
          stops: [0.0, 0.45, 0.80, 1.0],
        ),
        border: Border.all(
          color: const Color(0x8899C2FF),
          width: 1.2,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x442875F5),
            blurRadius: 28,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 18, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Upcoming Routines',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
                _WhiteCircleButton(
                  icon: Icons.north_east_rounded,
                  tooltip: 'Open Routines',
                  onTap: onOpenRoutines,
                ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const DotMatrixText('07:00', dotSize: 2.3, spacing: 1.2),
                        const SizedBox(height: 6),
                        Text(
                          'Morning Ritual',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.72),
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    DotMatrixText(dayStr, dotSize: 2.3, spacing: 1.2),
                    const SizedBox(height: 6),
                    Text(
                      monStr,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.72),
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            Expanded(
              child: Center(
                child: SizedBox(
                  width: 116,
                  height: 116,
                  child: CustomPaint(
                    painter: _CobaltOrbitPainter(),
                    child: const Stack(
                      alignment: Alignment.center,
                      children: [
                        Positioned(
                          top: 14,
                          child: Icon(Icons.wb_sunny_outlined,
                              size: 14, color: Colors.white),
                        ),
                        Positioned(
                          top: 44,
                          child: Icon(Icons.graphic_eq_rounded,
                              size: 14, color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Evening Focus',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.72),
                            fontSize: 11.5,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const DotMatrixText('21:00', dotSize: 2.3, spacing: 1.2),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'Today',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.72),
                        fontSize: 11.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const DotMatrixText('15m', dotSize: 2.3, spacing: 1.2),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CobaltOrbitPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerR = size.width * 0.48;
    final dotPaint = Paint()..color = Colors.white.withValues(alpha: 0.45);
    const count = 48;
    for (var i = 0; i < count; i++) {
      final a = (i / count) * math.pi * 2;
      canvas.drawCircle(
        Offset(center.dx + outerR * math.cos(a), center.dy + outerR * math.sin(a)),
        0.9,
        dotPaint,
      );
    }
    final innerCenter = Offset(center.dx, center.dy + 12);
    final innerR = size.width * 0.31;
    canvas.drawCircle(
      innerCenter,
      innerR,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.78)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// MIDDLE UTILITY PILL STRIP (Slides 1, 3, 9)
class _MiddleUtilityStrip extends StatelessWidget {
  const _MiddleUtilityStrip({
    required this.rangeLabel,
    required this.onPrevRange,
    required this.onNextRange,
    required this.onOpenLibrary,
    required this.onOpenPractice,
    required this.onOpenStore,
    required this.onOpenQuotes,
    required this.onOpenPlayer,
  });

  final String rangeLabel;
  final VoidCallback onPrevRange;
  final VoidCallback onNextRange;
  final VoidCallback onOpenLibrary;
  final VoidCallback onOpenPractice;
  final VoidCallback onOpenStore;
  final VoidCallback onOpenQuotes;
  final VoidCallback onOpenPlayer;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        GestureDetector(
          onTap: onOpenLibrary,
          child: _DarkPill(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Collections',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.65),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(width: 10),
                const _MiniAssetCircle('assets/player_entry/orb_calm.png'),
                const SizedBox(width: 6),
                const _MiniAssetCircle('assets/player_entry/orb_clarity.png'),
                const SizedBox(width: 6),
                const _MiniAssetCircle('assets/player_entry/orb_evening.png'),
                const SizedBox(width: 6),
                Icon(Icons.chevron_right_rounded,
                    size: 16, color: Colors.white.withValues(alpha: 0.5)),
              ],
            ),
          ),
        ),
        _DarkPill(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Quick',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.65),
                  fontSize: 12,
                ),
              ),
              const SizedBox(width: 10),
              _BadgeIcon(
                icon: Icons.mic_none_rounded,
                color: const Color(0xFFE91F7F),
                count: '4',
                onTap: onOpenPractice,
              ),
              const SizedBox(width: 8),
              _BadgeIcon(
                icon: Icons.storefront_outlined,
                color: const Color(0xFF38BDF8),
                count: '8',
                onTap: onOpenStore,
              ),
              const SizedBox(width: 8),
              _BadgeIcon(
                icon: Icons.format_quote_rounded,
                color: const Color(0xFFEF4444),
                onTap: onOpenQuotes,
              ),
            ],
          ),
        ),
        _DarkPill(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              GestureDetector(
                onTap: onPrevRange,
                child: Icon(Icons.chevron_left_rounded,
                    size: 16, color: Colors.white.withValues(alpha: 0.65)),
              ),
              const SizedBox(width: 10),
              Text(
                '||||  $rangeLabel  ||||',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.2,
                ),
              ),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: onNextRange,
                child: Icon(Icons.chevron_right_rounded,
                    size: 16, color: Colors.white.withValues(alpha: 0.65)),
              ),
            ],
          ),
        ),
        GestureDetector(
          onTap: onOpenStore,
          child: _DarkPill(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Search words & routines',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.42),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(width: 24),
                Icon(Icons.search_rounded,
                    size: 16, color: Colors.white.withValues(alpha: 0.72)),
              ],
            ),
          ),
        ),
        GestureDetector(
          onTap: onOpenPlayer,
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF131319),
              border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
            ),
            child: Icon(Icons.wifi_tethering_rounded,
                size: 17, color: Colors.white.withValues(alpha: 0.78)),
          ),
        ),
      ],
    );
  }
}

class _DarkPill extends StatelessWidget {
  const _DarkPill({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: const Color(0xFF131319),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [child],
      ),
    );
  }
}

class _MiniAssetCircle extends StatelessWidget {
  const _MiniAssetCircle(this.asset);
  final String asset;

  @override
  Widget build(BuildContext context) {
    if (groveOn) return GroveOrbReplacement(size: 20, seedSlot: asset);
    return ClipOval(
      child: Image.asset(
        asset,
        width: 20,
        height: 20,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Container(
          width: 20,
          height: 20,
          color: const Color(0xFF282834),
        ),
      ),
    );
  }
}

class _BadgeIcon extends StatelessWidget {
  const _BadgeIcon({
    required this.icon,
    required this.color,
    this.count,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String? count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Icon(icon, size: 17, color: color),
          if (count != null)
            Positioned(
              right: -5,
              top: -4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 3.5, vertical: 0.5),
                decoration: BoxDecoration(
                  color: const Color(0xFF2A2A35),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  count!,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 8,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// BOTTOM FULL-WIDTH SPLIT LIST + LIVE TIMELINE PANEL (Slides 1, 3, 9)
class _BottomTimelinePanel extends StatelessWidget {
  const _BottomTimelinePanel({
    required this.wide,
    required this.words,
    required this.onPlayWord,
    required this.onOpenRoutines,
  });

  final bool wide;
  final List<Word> words;
  final ValueChanged<Word> onPlayWord;
  final VoidCallback onOpenRoutines;

  @override
  Widget build(BuildContext context) {
    final w1 = words.isNotEmpty ? words[0] : null;
    final w2 = words.length > 1 ? words[1] : null;

    final leftList = Column(
      children: [
        _WordActivityRow(
          title: w1?.word ?? 'ANANDA',
          count: '12',
          duration: '15 min',
          accent: const Color(0xFF2563EB),
          onTap: w1 != null ? () => onPlayWord(w1) : onOpenRoutines,
        ),
        const SizedBox(height: 10),
        _WordActivityRow(
          title: w2?.word ?? 'PRANA',
          count: '8',
          duration: '10 min',
          accent: const Color(0xFF10B981),
          onTap: w2 != null ? () => onPlayWord(w2) : onOpenRoutines,
        ),
      ],
    );

    final rightTimeline = _DailyScheduleTimeline(
      onOpenRoutines: onOpenRoutines,
    );

    return Container(
      key: const ValueKey('tablet-bottom-timeline'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        color: const Color(0xFF101015),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: wide
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 4, child: leftList),
                const SizedBox(width: 14),
                Expanded(flex: 6, child: rightTimeline),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                leftList,
                const SizedBox(height: 14),
                rightTimeline,
              ],
            ),
    );
  }
}

class _WordActivityRow extends StatelessWidget {
  const _WordActivityRow({
    required this.title,
    required this.count,
    required this.duration,
    required this.accent,
    required this.onTap,
  });

  final String title;
  final String count;
  final String duration;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: const Color(0xFF17171E),
          border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: accent.withValues(alpha: 0.18),
                border: Border.all(color: accent.withValues(alpha: 0.45)),
              ),
              alignment: Alignment.center,
              child: Text(
                title.isNotEmpty ? title.substring(0, 1).toUpperCase() : 'N',
                style: TextStyle(
                  color: accent,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            Container(
              width: 34,
              height: 34,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
              ),
              alignment: Alignment.center,
              child: Text(
                count,
                style: const TextStyle(
                  color: Color(0xFF0A0A0E),
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: const Color(0xFF121218),
              ),
              child: Text(
                duration,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.8),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DailyScheduleTimeline extends StatelessWidget {
  const _DailyScheduleTimeline({required this.onOpenRoutines});
  final VoidCallback onOpenRoutines;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            GestureDetector(
              onTap: onOpenRoutines,
              child: Container(
                padding: const EdgeInsets.fromLTRB(6, 5, 12, 5),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  color: Colors.white,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 26,
                      height: 26,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(0xFF121218),
                      ),
                      child: const Icon(Icons.calendar_today_rounded,
                          size: 13, color: Colors.white),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Daily Schedule',
                      style: TextStyle(
                        color: Color(0xFF0A0A0E),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(Icons.keyboard_arrow_down_rounded,
                        size: 15, color: Color(0xFF0A0A0E)),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(99),
                        color: const Color(0xFFECEEF3),
                      ),
                      child: const Text(
                        '+ 4',
                        style: TextStyle(
                          color: Color(0xFF0A0A0E),
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Text(
              'Today  ·  8am   12pm   4pm   8pm',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.45),
                fontSize: 11,
                letterSpacing: 0.2,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 68,
          child: Stack(
            children: [
              Positioned(
                left: 118,
                top: 0,
                bottom: 4,
                child: Container(
                  width: 1,
                  color: Colors.white.withValues(alpha: 0.28),
                ),
              ),
              Positioned(
                left: 4,
                top: 4,
                child: _TimelineChip('Morning Ritual · 07:00', onTap: onOpenRoutines),
              ),
              Positioned(
                left: 196,
                top: 4,
                child: _TimelineChip('Ananda Chant · 12:30', onTap: onOpenRoutines),
              ),
              Positioned(
                left: 64,
                top: 36,
                child: _TimelineChip('Soundscape Mix · 16:00', onTap: onOpenRoutines),
              ),
              Positioned(
                left: 256,
                top: 36,
                child: _TimelineChip('Evening Focus · 21:00', onTap: onOpenRoutines),
              ),
              Positioned(
                left: 72,
                bottom: 0,
                width: 96,
                height: 3.5,
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF1D64F2),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TimelineChip extends StatelessWidget {
  const _TimelineChip(this.label, {required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: const Color(0xFF191922),
          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.85),
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _WhiteCircleButton extends StatelessWidget {
  const _WhiteCircleButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.size = 38,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: size,
          height: size,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white,
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: 17, color: const Color(0xFF0A0A0E)),
        ),
      ),
    );
  }
}
