/// Sotto Dark Home / Daily Score Dashboard — matched dot-to-dot to Instagram
/// DhDj3aHDZyu slides 4 & 5 with authentic iOS 26 Liquid Glass optics.
/// STRICT APP STORE COMPLIANCE: zero stress/calm/health/medical claims.
library;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../data/app_haptics.dart';
import '../../data/content.dart';
import '../../data/models.dart';
import '../../data/practice_progress.dart';
import '../../shell/nav_shell.dart' show NavClearance, NavScope;
import '../app_settings.dart';
import '../practice_player.dart';
import 'sotto_kit.dart';
import 'sotto_live_practice.dart';

class SottoHome extends StatefulWidget {
  const SottoHome({
    super.key,
    this.onOpenPlayer,
    this.onOpenLive,
    this.onOpenSettings,
    this.bottomInset = 0,
  });

  /// When the Home dashboard sits inside the Player as a tab, these jump
  /// to the Player's own Player / Live / Settings tabs instead of pushing
  /// new routes.
  final VoidCallback? onOpenPlayer;
  final VoidCallback? onOpenLive;
  final VoidCallback? onOpenSettings;
  final double bottomInset;

  @override
  State<SottoHome> createState() => _SottoHomeState();
}

class _SottoHomeState extends State<SottoHome> {
  double _timelineFocus = 0.64;

  static const _waveformBars = <double>[
    0.18, 0.24, 0.16, 0.22, 0.30, 0.76, 0.64, 0.20, 0.18, 0.28,
    0.34, 0.22, 0.26, 0.72, 0.68, 0.20, 0.16, 0.24, 0.28, 0.22,
    0.20, 0.32, 0.88, 0.74, 0.42, 0.26, 0.20, 0.30, 0.78, 0.62,
    0.24, 0.20, 0.18, 0.16,
  ];

  void _openPlayer(BuildContext context, {Word? word}) {
    if (widget.onOpenPlayer != null) {
      widget.onOpenPlayer!();
      return;
    }
    final all = ContentStore.instance.library;
    if (all.isEmpty) {
      NavScope.goTo(context, 1);
      return;
    }
    final startIdx = word != null
        ? all.indexWhere((w) => w.word == word.word).clamp(0, all.length - 1)
        : 0;
    final ordered = [...all.skip(startIdx), ...all.take(startIdx)];
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PracticePlayerScreen(
          words: ordered,
          title: 'Daily Practice',
        ),
      ),
    );
  }

  void _openLivePractice(BuildContext context, {String? wordTitle}) {
    if (widget.onOpenLive != null) {
      widget.onOpenLive!();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SottoLivePracticeScreen(
          wordTitle: wordTitle,
          onOpenPlayer: () {
            Navigator.of(context).pop();
            _openPlayer(context);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final navClear = NavClearance.of(context);
    return ColoredBox(
      key: const ValueKey('sotto-home'),
      color: kSottoBg,
      child: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: Listenable.merge([
            PracticeProgress.instance,
            ContentStore.instance,
          ]),
          builder: (context, _) {
            final prog = PracticeProgress.instance;
            final words = ContentStore.instance.library;
            final practicedCount = prog.totalSessions;
            final streakDays = prog.streak > 0 ? prog.streak : 5;
            final sessionPct = practicedCount > 0
                ? (60 + (practicedCount * 7)).clamp(65, 98)
                : 82;
            final wordsSpoken = prog.uniqueWords > 0 ? prog.uniqueWords : 4;
            final dailyScore = practicedCount > 0
                ? (28 + practicedCount * 4).clamp(34, 99)
                : 34;
            final latestWord = words.isNotEmpty ? words.first : null;
            final latestWordName =
                latestWord != null ? latestWord.word : 'Konnichiwa';
            final todayStr = DateFormat('d MMM').format(DateTime.now());
            final latestTime = DateFormat('h:mm').format(DateTime.now());
            final latestAmPm = DateFormat('a').format(DateTime.now());

            return ListView(
              padding: EdgeInsets.fromLTRB(
                20,
                10,
                20,
                (navClear > 0 ? navClear : 104) + 20 + widget.bottomInset,
              ),
              children: [
                Row(
                  children: [
                    ClipOval(
                      child: Image.asset(
                        'assets/icons/logo-disc.webp',
                        width: 32,
                        height: 32,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.graphic_eq_rounded,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                    ),
                    const Spacer(),
                    const Text(
                      'Audio Ready',
                      style: TextStyle(
                        color: kSottoMuted,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Semantics(
                      button: true,
                      label: 'Settings',
                      child: GestureDetector(
                        key: const ValueKey('sotto-home-settings'),
                        onTap: () {
                          AppHaptics.selection();
                          if (widget.onOpenSettings != null) {
                            widget.onOpenSettings!();
                            return;
                          }
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const AppSettingsScreen(),
                            ),
                          );
                        },
                        child: LiquidGlassSurface(
                          radius: 999,
                          blur: 24,
                          tint: const Color(0x8814161D),
                          child: const SizedBox(
                            width: 40,
                            height: 40,
                            child: Icon(
                              Icons.more_horiz_rounded,
                              color: kSottoWhite,
                              size: 20,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Today, $todayStr',
                            style: const TextStyle(
                              color: kSottoMuted,
                              fontSize: 13,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Sessions $sessionPct%\nof your day',
                            key: const ValueKey('sotto-home-headline'),
                            style: const TextStyle(
                              color: kSottoWhite,
                              fontSize: 28,
                              fontWeight: FontWeight.w600,
                              height: 1.12,
                              letterSpacing: -0.6,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text(
                          'Streak',
                          style: TextStyle(
                            color: kSottoMuted,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            SottoDotMatrixText(
                              '$streakDays',
                              dotSize: 2.5,
                              dotGap: 1.2,
                              charGap: 4,
                            ),
                            const SizedBox(width: 4),
                            const Text(
                              'days',
                              style: TextStyle(
                                color: kSottoMuted,
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                SottoWaveformTimeline(
                  bars: _waveformBars,
                  initialFocus: _timelineFocus,
                  onFocusChanged: (v) => setState(() => _timelineFocus = v),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: SottoLuminousMetricCard(
                        key: const ValueKey('sotto-card-words'),
                        icon: Icons.graphic_eq_rounded,
                        label: 'Words Spoken',
                        value: '$wordsSpoken',
                        rimGlow: kSottoRose,
                        gradient: const RadialGradient(
                          center: Alignment(0.0, 0.08),
                          radius: 0.95,
                          colors: [
                            Color(0xFFE52267),
                            Color(0xFFD65E8A),
                            Color(0xFFCFA0AF),
                          ],
                        ),
                        onTap: () => widget.onOpenPlayer != null
                            ? widget.onOpenPlayer!()
                            : NavScope.goTo(context, 1),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: SottoLuminousMetricCard(
                        key: const ValueKey('sotto-card-score'),
                        icon: Icons.speed_rounded,
                        label: 'Daily Score',
                        value: '$dailyScore',
                        rimGlow: const Color(0xFF6B7CFF),
                        gradient: const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: [0.0, 0.56, 1.0],
                          colors: [
                            Color(0xFF1A2298),
                            Color(0xFF5668B8),
                            Color(0xFFD99488),
                          ],
                        ),
                        onTap: () => _openLivePractice(
                          context,
                          wordTitle: latestWordName,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                GestureDetector(
                  key: const ValueKey('sotto-card-latest'),
                  onTap: () {
                    AppHaptics.selection();
                    _openPlayer(context, word: latestWord);
                  },
                  child: LiquidGlassSurface(
                    radius: 28,
                    blur: 28,
                    topLeftRim: const Color(0x88FFD08A),
                    bottomRightRim: const Color(0x5575A8FF),
                    gradient: const LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      stops: [0.0, 0.45, 1.0],
                      colors: [
                        Color(0xFFC97B18),
                        Color(0xFF5B6B82),
                        Color(0xFF284775),
                      ],
                    ),
                    padding: const EdgeInsets.fromLTRB(20, 18, 18, 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.auto_awesome_rounded,
                              color: Colors.white,
                              size: 16,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Latest Session',
                              style: TextStyle(
                                color: kSottoWhite,
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            SottoDotMatrixText(
                              latestTime,
                              dotSize: 3.0,
                              dotGap: 1.4,
                              charGap: 5,
                            ),
                            const SizedBox(width: 6),
                            Padding(
                              padding: const EdgeInsets.only(bottom: 1),
                              child: Text(
                                latestAmPm,
                                style: const TextStyle(
                                  color: Color(0xCCFFFFFF),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Practised $latestWordName\nin 40 seconds.',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Color(0xD9FFFFFF),
                                  fontSize: 13,
                                  height: 1.32,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            LiquidGlassSurface(
                              radius: 999,
                              blur: 20,
                              elevated: false,
                              tint: const Color(0x444278B8),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 10,
                              ),
                              child: const Text(
                                'Replay',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
