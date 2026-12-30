/// Shared practice start used by My Progress surfaces.
///
/// A finished session marks the word done in [RoutineStore], the same set
/// My Routine reads.
library;

import 'package:flutter/material.dart';

import '../../data/app_haptics.dart';
import '../../data/practice_progress.dart';
import '../../screens/practice_player.dart';
import '../routine/routine_store.dart';
import 'progress_goal.dart';
import 'progress_schedule.dart';

Future<void> startSchedulePractice(BuildContext context, ScheduleSlot slot) async {
  final word = slot.word;
  if (word == null) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('That word is not in the library right now.'),
      behavior: SnackBarBehavior.floating,
    ));
    return;
  }
  AppHaptics.medium();
  await Navigator.of(context).push(MaterialPageRoute<void>(
    builder: (_) => PracticePlayerScreen(
      words: [word],
      title: slot.item.word,
      showIntro: false,
      routineName: slot.routine.name,
      routineMinutes: [ProgressGoal.instance.sessionMins],
    ),
  ));
  final practiced = PracticeProgress.instance.sessionsSnapshot.any((s) {
    final today = DateTime.now();
    final key = '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
    return '${s['date']}' == key && '${s['word']}'.toLowerCase() == slot.item.word.toLowerCase();
  });
  if (practiced) {
    await RoutineStore.instance.markDoneToday(slot.routine.id, slot.item.wordKey);
  }
}

ScheduleSlot? nextOpenSlot(List<ScheduleSlot> slots) {
  for (final slot in slots) {
    if (!slot.done) return slot;
  }
  return slots.isEmpty ? null : slots.first;
}
