/// Today's routine words, shared by My Progress and My Routine.
///
/// Completion lives in [RoutineStore] under the same phone keys the routine
/// pages already write, so a tick in either place is the same tick.
library;

import '../../data/content.dart';
import '../../data/models.dart';
import '../routine/routine_store.dart';

class ScheduleSlot {
  const ScheduleSlot({
    required this.routine,
    required this.item,
    required this.index,
  });

  final Routine routine;
  final RoutineItem item;
  final int index;

  String get id => RoutineStore.doneItemKey(routine.id, item.wordKey);
  bool get done => RoutineStore.instance.isDoneToday(routine.id, item.wordKey);

  Word? get word {
    final lib = ContentStore.instance.library;
    for (final w in lib) {
      if (w.key == item.wordKey) return w;
    }
    final name = item.word.toLowerCase();
    for (final w in lib) {
      if (w.word.toLowerCase() == name) return w;
    }
    return null;
  }
}

/// Words from every routine that runs today, in routine order.
List<ScheduleSlot> todaySchedule({DateTime? now}) {
  final day = (now ?? DateTime.now()).weekday;
  final out = <ScheduleSlot>[];
  var i = 0;
  for (final r in RoutineStore.instance.routines) {
    if (!r.days.contains(day) || r.items.isEmpty) continue;
    for (final item in r.items) {
      out.add(ScheduleSlot(routine: r, item: item, index: i));
      i++;
    }
  }
  return out;
}

int todayDoneCount(List<ScheduleSlot> slots) =>
    slots.where((s) => s.done).length;
