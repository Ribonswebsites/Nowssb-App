/// One schedule word, in the Bunker Hill flight-detail layout.
///
/// Header, two-line title, sound-meditation hero with vertical slats, and a
/// white sheet with the routine, a progress bar, and the done control.
library;

import 'package:flutter/material.dart';

import '../../data/app_haptics.dart';
import '../../data/practice_progress.dart';
import '../routine/routine_store.dart';
import 'progress_look.dart';
import 'progress_picture.dart';
import 'progress_practice.dart';
import 'progress_schedule.dart';
import 'progress_words_grid.dart';

class ScheduleDetailScreen extends StatelessWidget {
  const ScheduleDetailScreen({super.key, required this.slot});
  final ScheduleSlot slot;

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    final size = MediaQuery.sizeOf(context);
    return ListenableBuilder(
      listenable: Listenable.merge([RoutineStore.instance, PracticeProgress.instance]),
      builder: (context, _) {
        final done = slot.done;
        final slots = todaySchedule();
        final finished = todayDoneCount(slots);
        final total = slots.isEmpty ? 1 : slots.length;
        final progress = (finished / total).clamp(0.0, 1.0);
        return Scaffold(
          backgroundColor: const Color(0xFFE4E4E4),
          body: Stack(
            fit: StackFit.expand,
            children: [
              Positioned(
                left: 0,
                right: 0,
                top: size.height * 0.16,
                bottom: 150 + pad.bottom,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    progressWordHasImage(slot.item.word)
                        ? ProgressPicture(word: slot.item.word, fallbackIndex: slot.index, fit: BoxFit.cover)
                        : Image.asset('assets/progress/detail_sound.jpg', fit: BoxFit.cover, alignment: Alignment.topCenter),
                    const IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0xFFE4E4E4), Color(0x00E4E4E4)],
                            stops: [0.0, 0.28],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 18,
                right: 18,
                top: pad.top + 8,
                child: Row(
                  children: [
                    _CircleBtn(
                      key: const ValueKey('schedule-detail-back'),
                      icon: Icons.arrow_back_rounded,
                      onTap: () => Navigator.pop(context),
                    ),
                    Expanded(
                      child: Text('View Word', textAlign: TextAlign.center, style: ProgressLook.text(size: 16, weight: FontWeight.w600)),
                    ),
                    _CircleBtn(
                      key: const ValueKey('schedule-detail-expand'),
                      icon: Icons.open_in_full_rounded,
                      onTap: () {
                        AppHaptics.selection();
                        Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ProgressWordsGrid()));
                      },
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 22,
                right: 22,
                top: pad.top + 68,
                child: Text(
                  '${slot.item.word}\n${slot.routine.name}',
                  style: ProgressLook.text(size: 40, weight: FontWeight.w700, height: 0.98),
                ),
              ),
              Positioned(
                left: 14,
                right: 14,
                bottom: 12 + pad.bottom,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 18, offset: Offset(0, 6))],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(slot.item.word, style: ProgressLook.text(size: 20, weight: FontWeight.w700)),
                          ),
                          Text(
                            done ? 'Done' : 'Open',
                            style: ProgressLook.text(size: 13, weight: FontWeight.w600, color: ProgressLook.mute),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${slot.routine.name}  ·  ${slot.item.minutes} min  ·  ${slot.routine.timeLabel}',
                        style: ProgressLook.text(size: 13, color: ProgressLook.mute),
                      ),
                      const SizedBox(height: 14),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 8,
                          backgroundColor: const Color(0xFFEDEDED),
                          color: ProgressLook.yellow,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Text('$finished of $total today', style: ProgressLook.text(size: 12, color: ProgressLook.mute)),
                          const Spacer(),
                          Text('${slot.item.minutes} min', style: ProgressLook.text(size: 12, weight: FontWeight.w600)),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              key: const ValueKey('schedule-detail-done'),
                              onTap: () {
                                AppHaptics.selection();
                                RoutineStore.instance.toggleDoneToday(slot.routine.id, slot.item.wordKey);
                              },
                              child: Container(
                                height: 48,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: done ? ProgressLook.yellow : const Color(0xFFF1F1F1),
                                  borderRadius: BorderRadius.circular(24),
                                ),
                                child: Text(done ? 'Completed' : 'Mark done', style: ProgressLook.text(weight: FontWeight.w700)),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          GestureDetector(
                            key: const ValueKey('schedule-detail-start'),
                            onTap: () => startSchedulePractice(context, slot),
                            child: Container(
                              height: 48,
                              padding: const EdgeInsets.symmetric(horizontal: 18),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(color: ProgressLook.ink, borderRadius: BorderRadius.circular(24)),
                              child: Text('Start', style: ProgressLook.text(weight: FontWeight.w700, color: Colors.white)),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _CircleBtn extends StatelessWidget {
  const _CircleBtn({super.key, required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
        child: Icon(icon, color: ProgressLook.ink, size: 20),
      ),
    );
  }
}
