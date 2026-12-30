/// My Progress — the light product page.
///
/// First open shows the intro guide. After that the page follows the bike-app
/// layout: status pill, hero, three round actions, and the bottom cards.
/// The yellow card opens Today's Schedule.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/app_haptics.dart';
import '../../data/practice_progress.dart';
import '../../screens/practice_player.dart';
import '../routine/routine_store.dart';
import 'progress_goal.dart';
import 'progress_intro_screen.dart';
import 'progress_look.dart';
import 'progress_picture.dart';
import 'progress_modes_screen.dart';
import 'progress_practice_home.dart';
import 'progress_schedule.dart';
import 'progress_schedule_detail.dart';
import 'progress_sources.dart';
import 'progress_stats_screen.dart';
import 'today_schedule_screen.dart';

class MyProgressScreen extends StatefulWidget {
  const MyProgressScreen({super.key, this.forceIntro = false});

  /// Tests and the reopen control can force the guide.
  final bool forceIntro;

  @override
  State<MyProgressScreen> createState() => _MyProgressScreenState();
}

class _MyProgressScreenState extends State<MyProgressScreen> {
  bool _ready = false;
  bool _showIntro = false;

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    await ProgressGoal.instance.load();
    unawaited(RoutineStore.instance.start());
    unawaited(PracticeProgress.instance.start());
    ProgressSources.instance.start();
    if (!mounted) return;
    setState(() {
      _ready = true;
      _showIntro = widget.forceIntro || !ProgressGoal.instance.introSeen;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return const Scaffold(backgroundColor: ProgressLook.page, body: SizedBox.expand());
    }
    if (_showIntro) {
      return ProgressIntroScreen(onFinished: () {
        if (mounted) setState(() => _showIntro = false);
      });
    }
    return const MyProgressBody();
  }
}

class MyProgressBody extends StatefulWidget {
  const MyProgressBody({super.key});

  @override
  State<MyProgressBody> createState() => _MyProgressBodyState();
}

class _MyProgressBodyState extends State<MyProgressBody> {
  @override
  void initState() {
    super.initState();
    RoutineStore.instance.addListener(_tick);
    PracticeProgress.instance.addListener(_tick);
    ProgressGoal.instance.addListener(_tick);
  }

  @override
  void dispose() {
    RoutineStore.instance.removeListener(_tick);
    PracticeProgress.instance.removeListener(_tick);
    ProgressGoal.instance.removeListener(_tick);
    super.dispose();
  }

  void _tick() {
    if (mounted) setState(() {});
  }

  Future<void> _openSchedule() async {
    AppHaptics.selection();
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const TodayScheduleScreen()));
  }

  Future<void> _reopenGuide() async {
    AppHaptics.selection();
    await ProgressGoal.instance.reopenIntro();
    if (!mounted) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => ProgressIntroScreen(onFinished: () => Navigator.pop(context)),
    ));
  }

  Future<void> _startNext() async {
    final slots = todaySchedule();
    ScheduleSlot? next;
    for (final s in slots) {
      if (!s.done) {
        next = s;
        break;
      }
    }
    next ??= slots.isEmpty ? null : slots.first;
    final word = next?.word;
    if (word == null) {
      await _openSchedule();
      return;
    }
    AppHaptics.medium();
    final mins = ProgressGoal.instance.sessionMins;
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => PracticePlayerScreen(
        words: [word],
        title: next!.item.word,
        showIntro: false,
        routineName: next.routine.name,
        routineMinutes: [mins],
      ),
    ));
    final practiced = PracticeProgress.instance.sessionsSnapshot.any((s) {
      final today = DateTime.now();
      final key = '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
      return '${s['date']}' == key && '${s['word']}'.toLowerCase() == next!.item.word.toLowerCase();
    });
    if (practiced) {
      await RoutineStore.instance.markDoneToday(next!.routine.id, next.item.wordKey);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    final size = MediaQuery.sizeOf(context);
    final practice = PracticeProgress.instance;
    final slots = todaySchedule();
    final done = todayDoneCount(slots);
    final goal = ProgressGoal.instance.goal;
    final pct = goal <= 0 ? 0 : ((practice.todaySessions / goal) * 100).round().clamp(0, 100);
    ScheduleSlot? next;
    for (final s in slots) {
      if (!s.done) {
        next = s;
        break;
      }
    }
    final status = slots.isEmpty ? 'Today' : '$done/${slots.length}';

    return Scaffold(
      backgroundColor: ProgressLook.page,
      body: Stack(
        children: [
          Positioned(
            right: -size.width * 0.04,
            top: pad.top + size.height * 0.08,
            width: size.width * 1.08,
            height: size.height * 0.70,
            child: GestureDetector(
              key: const ValueKey('progress-hero'),
              onTap: () {
                AppHaptics.selection();
                Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ProgressPracticeHome()));
              },
              child: const ProgressEdgeFade(
                side: 0.06,
                child: Image(
                  image: AssetImage('assets/progress/hero_sound.jpg'),
                  fit: BoxFit.contain,
                  alignment: Alignment.centerRight,
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(20, pad.top + 10, 20, pad.bottom + 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    _Round(
                      key: const ValueKey('progress-back'),
                      onTap: () => Navigator.of(context).maybePop(),
                      child: const Icon(Icons.chevron_left_rounded, color: ProgressLook.ink, size: 26),
                    ),
                    const Spacer(),
                    GestureDetector(
                      key: const ValueKey('progress-connected'),
                      onTap: _openSchedule,
                      child: Container(
                        height: 48,
                        padding: const EdgeInsets.only(left: 18, right: 5),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(26),
                        ),
                        child: Row(
                          children: [
                            Text(status, style: ProgressLook.text(size: 15, weight: FontWeight.w600)),
                            const SizedBox(width: 12),
                            Container(
                              width: 38,
                              height: 38,
                              decoration: const BoxDecoration(color: ProgressLook.yellow, shape: BoxShape.circle),
                              child: const Icon(Icons.link_rounded, size: 18, color: ProgressLook.ink),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                Text('NowssB', style: ProgressLook.text(size: 36, weight: FontWeight.w700, height: 1)),
                const SizedBox(height: 4),
                GestureDetector(
                  key: const ValueKey('progress-reopen-guide'),
                  onTap: _reopenGuide,
                  child: Text('My Progress', style: ProgressLook.text(size: 16, weight: FontWeight.w500, color: ProgressLook.mute)),
                ),
                const Spacer(),
                Transform.translate(
                  offset: const Offset(0, -36),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _Round(
                        key: const ValueKey('progress-lock'),
                        size: 62,
                        fill: Colors.white,
                        onTap: _startNext,
                        child: const Icon(Icons.lock_outline_rounded, color: ProgressLook.ink, size: 24),
                      ),
                      const SizedBox(width: 16),
                      _Round(
                        key: const ValueKey('progress-chart'),
                        size: 62,
                        fill: Colors.white,
                        onTap: () {
                          AppHaptics.selection();
                          Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ProgressStatsScreen()));
                        },
                        child: const Icon(Icons.bar_chart_rounded, color: ProgressLook.ink, size: 26),
                      ),
                      const SizedBox(width: 16),
                      _Round(
                        key: const ValueKey('progress-settings'),
                        size: 62,
                        fill: Colors.white,
                        onTap: () {
                          AppHaptics.selection();
                          Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ProgressModesScreen()));
                        },
                        child: const Icon(Icons.settings_outlined, color: ProgressLook.ink, size: 24),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 128,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    clipBehavior: Clip.none,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 36),
                        child: _Round(
                          key: const ValueKey('progress-start'),
                          size: 52,
                          fill: const Color(0xFFD0D0D0),
                          onTap: _startNext,
                          child: const Icon(Icons.bolt_rounded, color: ProgressLook.ink, size: 26),
                        ),
                      ),
                      const SizedBox(width: 12),
                      GestureDetector(
                        key: const ValueKey('progress-mode-card'),
                        onTap: _openSchedule,
                        child: Container(
                          width: 156,
                          padding: const EdgeInsets.fromLTRB(16, 12, 12, 14),
                          decoration: BoxDecoration(color: ProgressLook.yellow, borderRadius: BorderRadius.circular(28)),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Align(
                                alignment: Alignment.topRight,
                                child: GestureDetector(
                                  onTap: () {
                                    AppHaptics.selection();
                                    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ProgressModesScreen()));
                                  },
                                  child: Container(
                                    width: 30,
                                    height: 30,
                                    decoration: const BoxDecoration(color: ProgressLook.ink, shape: BoxShape.circle),
                                    child: const Icon(Icons.tune_rounded, color: Colors.white, size: 15),
                                  ),
                                ),
                              ),
                              const Spacer(),
                              Text('$pct%', style: ProgressLook.text(size: 32, weight: FontWeight.w700, height: 1)),
                              Text('of daily goal', style: ProgressLook.text(size: 12, weight: FontWeight.w500)),
                              const SizedBox(height: 2),
                              Text(ProgressGoal.instance.modeName, style: ProgressLook.text(size: 13, weight: FontWeight.w700)),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      GestureDetector(
                        key: const ValueKey('progress-next-card'),
                        onTap: () {
                          if (next == null) {
                            _openSchedule();
                          } else {
                            Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ScheduleDetailScreen(slot: next!)));
                          }
                        },
                        child: Container(
                          width: 156,
                          padding: const EdgeInsets.fromLTRB(16, 16, 14, 14),
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(28)),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                next == null ? '${practice.streak}' : '${next.item.minutes}',
                                style: ProgressLook.text(size: 32, weight: FontWeight.w700, height: 1),
                              ),
                              const Spacer(),
                              Text(
                                next == null ? 'Day streak' : 'Next word',
                                style: ProgressLook.text(size: 13, color: ProgressLook.mute),
                              ),
                              Text(
                                next == null ? '${practice.totalMinutes} min' : next.item.word,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: ProgressLook.text(size: 14, weight: FontWeight.w700),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Round extends StatelessWidget {
  const _Round({super.key, required this.onTap, required this.child, this.size = 46, this.fill = const Color(0xFFF3F3F3)});
  final VoidCallback onTap;
  final Widget child;
  final double size;
  final Color fill;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: fill,
          shape: BoxShape.circle,
          boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 8, offset: Offset(0, 2))],
        ),
        child: Center(child: child),
      ),
    );
  }
}

/// Opens My Progress from Profile, the menu, or a test.
Future<void> openMyProgress(BuildContext context) {
  return Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const MyProgressScreen()));
}
