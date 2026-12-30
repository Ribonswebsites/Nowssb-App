/// Grid of today's routine words, in the crop-productions layout.
library;

import 'dart:ui';

import 'package:flutter/material.dart';

import '../../data/app_haptics.dart';
import '../../data/practice_progress.dart';
import '../../screens/my_routine.dart';
import '../routine/routine_store.dart';
import 'progress_goal.dart';
import 'progress_look.dart';
import 'progress_picture.dart';
import 'progress_schedule.dart';
import 'progress_schedule_detail.dart';

class ProgressWordsGrid extends StatefulWidget {
  const ProgressWordsGrid({super.key});

  @override
  State<ProgressWordsGrid> createState() => _ProgressWordsGridState();
}

class _ProgressWordsGridState extends State<ProgressWordsGrid> {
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

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    final slots = todaySchedule();
    final done = todayDoneCount(slots);
    final streak = PracticeProgress.instance.streak;
    final goal = ProgressGoal.instance.goal;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F4F2),
      body: Stack(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(18, pad.top + 6, 18, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    GestureDetector(
                      key: const ValueKey('words-grid-back'),
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                        child: const Icon(Icons.arrow_back_rounded, size: 18, color: ProgressLook.ink),
                      ),
                    ),
                    const Spacer(),
                    Text('My words', style: ProgressLook.text(size: 13, color: ProgressLook.mute)),
                    const Spacer(),
                    const SizedBox(width: 36),
                  ],
                ),
                const SizedBox(height: 10),
                Text('Today\'s\nwords', style: ProgressLook.text(size: 38, weight: FontWeight.w300, height: 1.02)),
                const SizedBox(height: 14),
                Row(
                  children: [
                    _Stat(icon: Icons.check_circle_outline, label: '$done done'),
                    const SizedBox(width: 14),
                    _Stat(icon: Icons.local_fire_department_outlined, label: '$streak streak'),
                    const Spacer(),
                    Text('$goal', style: ProgressLook.text(size: 28, weight: FontWeight.w600)),
                    const SizedBox(width: 4),
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text('goal', style: ProgressLook.text(size: 13, color: ProgressLook.mute)),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Expanded(
                  child: slots.isEmpty
                      ? Center(
                          child: Text('No words scheduled today', style: ProgressLook.text(color: ProgressLook.mute)),
                        )
                      : GridView.builder(
                          padding: EdgeInsets.only(bottom: 110 + pad.bottom),
                          itemCount: slots.length,
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            childAspectRatio: 0.92,
                          ),
                          itemBuilder: (context, i) {
                            final slot = slots[i];
                            return GestureDetector(
                              key: ValueKey('words-grid-${slot.id}'),
                              onTap: () {
                                AppHaptics.selection();
                                Navigator.of(context).push(MaterialPageRoute<void>(
                                  builder: (_) => ScheduleDetailScreen(slot: slot),
                                ));
                              },
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(22),
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    ProgressPicture(word: slot.item.word, fallbackIndex: slot.index),
                                    const DecoratedBox(
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: [Color(0x00000000), Color(0x99000000)],
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      left: 10,
                                      top: 10,
                                      child: Container(
                                        width: 26,
                                        height: 26,
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          color: slot.done ? ProgressLook.yellow : ProgressLook.badge,
                                          shape: BoxShape.circle,
                                        ),
                                        child: Text(
                                          slot.done ? '✓' : '${i + 1}',
                                          style: ProgressLook.text(
                                            size: 11,
                                            weight: FontWeight.w700,
                                            color: slot.done ? ProgressLook.ink : Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      left: 12,
                                      bottom: 12,
                                      right: 12,
                                      child: Text(
                                        slot.item.word,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: ProgressLook.text(size: 16, weight: FontWeight.w600, color: Colors.white),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 14 + pad.bottom,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: Container(
                  height: 64,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  color: const Color(0xCCFFFFFF),
                  child: Row(
                    children: [
                      Text(
                        slots.isEmpty ? 'Add a routine' : '$done of ${slots.length} done',
                        style: ProgressLook.text(size: 14, weight: FontWeight.w600),
                      ),
                      const Spacer(),
                      GestureDetector(
                        key: const ValueKey('words-grid-add'),
                        onTap: () {
                          AppHaptics.selection();
                          Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const MyRoutineScreen()));
                        },
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: const BoxDecoration(color: ProgressLook.lime, shape: BoxShape.circle),
                          child: const Icon(Icons.add_rounded, color: ProgressLook.ink),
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
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: ProgressLook.mute),
        const SizedBox(width: 4),
        Text(label, style: ProgressLook.text(size: 13, color: ProgressLook.mute)),
      ],
    );
  }
}
