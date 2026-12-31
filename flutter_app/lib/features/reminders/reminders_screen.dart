/// Reminders page: one glow card per reminder the person can turn on or time.
///
/// Toggles write the existing notification switches and routine flags.
/// Dragging the digits writes the existing daily reminder time or routine
/// minute. Permission is requested through the same NotifCenter init the
/// rest of the app already uses.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/app_haptics.dart';
import '../../features/notifications/notif_categories.dart';
import '../../features/notifications/notif_center.dart';
import '../../features/notifications/notif_prefs.dart';
import '../../features/notifications/notif_scheduler.dart';
import '../../features/routine/routine_store.dart';
import 'reminder_look.dart';

Future<void> openReminders(
  BuildContext context, {
  String title = 'Reminders',
}) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => RemindersScreen(title: title)),
  );
}

class RemindersScreen extends StatefulWidget {
  const RemindersScreen({super.key, this.title = 'Reminders'});

  final String title;

  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen> {
  @override
  void initState() {
    super.initState();
    unawaited(_boot());
  }

  Future<void> _boot() async {
    await NotifPrefs.instance.load(fresh: true);
    await RoutineStore.instance.start();
    if (mounted) setState(() {});
  }

  Future<void> _ensurePermission() async {
    try {
      await NotifCenter.instance.init();
    } catch (_) {}
  }

  Future<void> _setCategory(NotifCategory category, bool on) async {
    AppHaptics.selection();
    if (on) await _ensurePermission();
    await NotifPrefs.instance.setOn(category, on);
    NotifScheduler.instance.replanSoon();
  }

  Future<void> _setDailyTime(int minute) async {
    await NotifPrefs.instance.setReminder(minute);
    NotifScheduler.instance.replanSoon();
  }

  Future<void> _setRoutine(Routine routine, {bool? reminder, int? minute}) async {
    AppHaptics.selection();
    if (reminder == true) await _ensurePermission();
    await RoutineStore.instance.save(routine.copyWith(
      reminder: reminder,
      minuteOfDay: minute,
      days: reminder == true && routine.days.isEmpty
          ? const {1, 2, 3, 4, 5, 6, 7}
          : null,
    ));
    NotifScheduler.instance.replanSoon();
  }

  @override
  Widget build(BuildContext context) {
    return ReminderScaffold(
      title: widget.title,
      child: ListenableBuilder(
        listenable: Listenable.merge([
          NotifPrefs.instance,
          RoutineStore.instance,
        ]),
        builder: (context, _) {
          final prefs = NotifPrefs.instance;
          final routines = RoutineStore.instance.routines;
          return ListView(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
            children: [
              ReminderGlowCard(
                key: const ValueKey('reminder-daily-card'),
                label: 'Reminder',
                on: prefs.isOn(NotifCategories.wordOfDay),
                toggleKey: const ValueKey('reminder-daily-toggle'),
                timeKey: const ValueKey('reminder-daily-time'),
                minute: prefs.reminder,
                onChanged: (v) => unawaited(_setCategory(NotifCategories.wordOfDay, v)),
                onMinute: (v) => unawaited(_setDailyTime(v)),
              ),
              const SizedBox(height: 16),
              ReminderGlowCard(
                key: const ValueKey('reminder-streak-card'),
                label: 'Streak',
                glow: const Color(0xFFD4147A),
                on: prefs.isOn(NotifCategories.streak),
                toggleKey: const ValueKey('reminder-streak-toggle'),
                minute: NotifPlanner.streakMinute,
                onChanged: (v) => unawaited(_setCategory(NotifCategories.streak, v)),
              ),
              for (final routine in routines) ...[
                const SizedBox(height: 16),
                ReminderGlowCard(
                  key: ValueKey('reminder-routine-${routine.id}'),
                  label: routine.name,
                  glow: const Color(0xFFCC2A9A),
                  height: 240,
                  on: routine.reminder,
                  minute: routine.minuteOfDay,
                  onChanged: (v) => unawaited(_setRoutine(routine, reminder: v)),
                  onMinute: (v) => unawaited(_setRoutine(routine, minute: v)),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
