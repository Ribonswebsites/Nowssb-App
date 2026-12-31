/// The older My Progress numbers: streak, minutes, words, this week, and
/// today's goals. Opened from the chart button on the new page.
library;

import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../data/practice_progress.dart';
import 'progress_center.dart';
import 'progress_goal.dart';
import 'progress_look.dart';
import 'progress_schedule.dart';
import 'progress_sources.dart';

class ProgressStatsScreen extends StatelessWidget {
  const ProgressStatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    return Scaffold(
      backgroundColor: const Color(0xFFE7E4DC),
      body: ListenableBuilder(
        listenable: Listenable.merge([
          PracticeProgress.instance,
          ProgressCenter.instance,
          ProgressGoal.instance,
        ]),
        builder: (context, _) {
          final p = PracticeProgress.instance;
          final slots = todaySchedule();
          final goals = ProgressCenter.instance.items;
          return ListView(
            padding: EdgeInsets.fromLTRB(20, pad.top + 12, 20, 28),
            children: [
              Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: const CircleAvatar(
                      backgroundColor: Colors.white,
                      child: Icon(Icons.arrow_back_rounded, color: ProgressLook.ink),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text('Your numbers', style: ProgressLook.text(size: 26, weight: FontWeight.w700)),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  _Stat(
                    label: 'Streak',
                    value: '${p.streak}',
                    icon: Icons.local_fire_department_rounded,
                    fill: const Color(0xFFF4F43A),
                    ink: ProgressLook.ink,
                  ),
                  const SizedBox(width: 10),
                  _Stat(
                    label: 'Minutes',
                    value: '${p.totalMinutes}',
                    icon: Icons.graphic_eq_rounded,
                    fill: Colors.white,
                    ink: ProgressLook.ink,
                  ),
                  const SizedBox(width: 10),
                  _Stat(
                    label: 'Words',
                    value: '${p.totalSessions}',
                    icon: Icons.menu_book_rounded,
                    fill: const Color(0xFFFF6B4A),
                    ink: Colors.white,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _Glass(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Today', style: ProgressLook.text(size: 13, color: ProgressLook.mute)),
                    const SizedBox(height: 6),
                    Text(
                      '${p.todaySessions} of ${ProgressGoal.instance.goal} words · ${todayDoneCount(slots)} of ${slots.length} routine words done',
                      style: ProgressLook.text(size: 16, weight: FontWeight.w600, height: 1.35),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _Glass(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('This week', style: ProgressLook.text(size: 13, color: ProgressLook.mute)),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        for (final d in p.thisWeekDays)
                          Expanded(
                            child: Column(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(14),
                                  child: BackdropFilter(
                                    filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                                    child: Container(
                                      height: 42,
                                      margin: const EdgeInsets.symmetric(horizontal: 3),
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: d.done
                                            ? const Color(0xFFF4F43A)
                                            : Colors.white.withValues(alpha: 0.55),
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: d.isToday ? ProgressLook.ink : Colors.white,
                                          width: d.isToday ? 1.8 : 1,
                                        ),
                                        boxShadow: d.isToday
                                            ? [
                                                BoxShadow(
                                                  color: const Color(0xFFF4F43A).withValues(alpha: 0.45),
                                                  blurRadius: 10,
                                                ),
                                              ]
                                            : null,
                                      ),
                                      child: d.done
                                          ? const Icon(Icons.check_rounded, size: 16, color: ProgressLook.ink)
                                          : null,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  d.date.substring(8),
                                  style: ProgressLook.text(
                                    size: 11,
                                    weight: d.isToday ? FontWeight.w800 : FontWeight.w500,
                                    color: d.isToday ? ProgressLook.ink : ProgressLook.mute,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _Glass(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Today's goals", style: ProgressLook.text(size: 13, color: ProgressLook.mute)),
                    const SizedBox(height: 8),
                    for (final g in goals) _GoalRow(item: g),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.label,
    required this.value,
    required this.icon,
    required this.fill,
    required this.ink,
  });
  final String label;
  final String value;
  final IconData icon;
  final Color fill;
  final Color ink;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        height: 118,
        padding: const EdgeInsets.fromLTRB(12, 10, 10, 12),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(color: fill.withValues(alpha: 0.35), blurRadius: 16, offset: const Offset(0, 8)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 16, color: ink),
                const Spacer(),
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: ink == Colors.white ? Colors.white.withValues(alpha: 0.22) : ProgressLook.ink,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.north_east_rounded, size: 13, color: ink == Colors.white ? Colors.white : Colors.white),
                ),
              ],
            ),
            const Spacer(),
            Text(value, style: ProgressLook.text(size: 28, weight: FontWeight.w700, color: ink, height: 1)),
            Text(label, style: ProgressLook.text(size: 12, color: ink.withValues(alpha: 0.72))),
          ],
        ),
      ),
    );
  }
}

class _Glass extends StatelessWidget {
  const _Glass({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.62),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white.withValues(alpha: 0.9)),
            boxShadow: [
              BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 18, offset: const Offset(0, 8)),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

class _GoalRow extends StatelessWidget {
  const _GoalRow({required this.item});
  final ProgressItem item;

  @override
  Widget build(BuildContext context) {
    final pill = item.complete ? const Color(0xFF1F8A4C) : const Color(0xFFF4F43A);
    final pillInk = item.complete ? Colors.white : ProgressLook.ink;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: GestureDetector(
        onTap: () => ProgressRoutes.open(context, item.kind),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(item.title, style: ProgressLook.text(weight: FontWeight.w700)),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: pill, borderRadius: BorderRadius.circular(14)),
                    child: Text(
                      item.complete ? 'Done' : 'Open',
                      style: ProgressLook.text(size: 12, weight: FontWeight.w700, color: pillInk),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(item.line, style: ProgressLook.text(size: 13, color: ProgressLook.mute)),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: item.value,
                  minHeight: 6,
                  backgroundColor: const Color(0xFFE6E2D8),
                  color: item.complete ? const Color(0xFF1F8A4C) : const Color(0xFFFF6B4A),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
