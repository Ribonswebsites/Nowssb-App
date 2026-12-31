/// The older My Progress numbers: streak, minutes, words, this week, and
/// today's goals. Opened from the chart button on the new page.
library;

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
      backgroundColor: ProgressLook.page,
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
                  _Stat(label: 'Streak', value: '${p.streak}'),
                  const SizedBox(width: 10),
                  _Stat(label: 'Minutes', value: '${p.totalMinutes}'),
                  const SizedBox(width: 10),
                  _Stat(label: 'Words', value: '${p.totalSessions}'),
                ],
              ),
              const SizedBox(height: 16),
              _Card(
                title: 'Today',
                child: Text(
                  '${p.todaySessions} of ${ProgressGoal.instance.goal} words · ${todayDoneCount(slots)} of ${slots.length} routine words done',
                  style: ProgressLook.text(size: 15, height: 1.35),
                ),
              ),
              const SizedBox(height: 12),
              _Card(
                title: 'This week',
                child: Row(
                  children: [
                    for (final d in p.thisWeekDays)
                      Expanded(
                        child: Column(
                          children: [
                            Container(
                              height: 36,
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              decoration: BoxDecoration(
                                color: d.done ? ProgressLook.yellow : Colors.white,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: d.isToday ? ProgressLook.ink : ProgressLook.line),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(d.date.substring(8), style: ProgressLook.text(size: 11, color: ProgressLook.mute)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _Card(
                title: "Today's goals",
                child: Column(
                  children: [
                    for (final g in goals)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(g.title, style: ProgressLook.text(weight: FontWeight.w600)),
                        subtitle: Text(g.line, style: ProgressLook.text(size: 13, color: ProgressLook.mute)),
                        trailing: Text(g.complete ? 'Done' : 'Open', style: ProgressLook.text(size: 13, weight: FontWeight.w700)),
                        onTap: () => ProgressRoutes.open(context, g.kind),
                      ),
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
  const _Stat({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value, style: ProgressLook.text(size: 26, weight: FontWeight.w700)),
            Text(label, style: ProgressLook.text(size: 12, color: ProgressLook.mute)),
          ],
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.title, required this.child});
  final String title;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(color: const Color(0xFFF7F7F7), borderRadius: BorderRadius.circular(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: ProgressLook.text(size: 13, color: ProgressLook.mute)),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}
