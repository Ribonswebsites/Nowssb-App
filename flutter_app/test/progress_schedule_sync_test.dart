// Completing a routine word in My Routine or on Today's Schedule writes the
// same RoutineStore set, so both screens show the tick after either action.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/features/progress/my_progress_screen.dart';
import 'package:nowssb/features/progress/progress_goal.dart';
import 'package:nowssb/features/progress/progress_practice_home.dart';
import 'package:nowssb/features/progress/progress_schedule.dart';
import 'package:nowssb/features/progress/progress_words_grid.dart';
import 'package:nowssb/features/progress/today_schedule_screen.dart';
import 'package:nowssb/features/routine/routine_store.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/routine_destinations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/test_fonts.dart';

Routine _routine(String id, List<String> words) => Routine(
      id: id,
      name: 'Morning',
      days: {1, 2, 3, 4, 5, 6, 7},
      items: [
        for (final w in words) RoutineItem(wordKey: w.toLowerCase(), word: w, minutes: 3),
      ],
    );

Future<void> _pump(WidgetTester t, Widget home) async {
  t.view.physicalSize = const Size(390, 844);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(home: home));
  await t.pump();
  await t.pump(const Duration(milliseconds: 200));
}

void main() {
  setUpAll(() async {
    await loadDmSans();
    await loadTestFont('Figtree', ['assets/fonts/Figtree-Variable.ttf']);
    await loadMaterialIcons();
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await RoutineStore.instance.debugReset();
    ProgressGoal.instance.debugReset();
    await RoutineStore.instance.start();
  });

  test('today schedule lists only routines that run today', () async {
    final today = DateTime.now().weekday;
    final other = today == 1 ? 2 : 1;
    await RoutineStore.instance.save(_routine('today', ['Aarogya', 'Shanti']));
    await RoutineStore.instance.save(Routine(
      id: 'other',
      name: 'Other day',
      days: {other},
      items: const [RoutineItem(wordKey: 'nope', word: 'Nope')],
    ));
    final slots = todaySchedule();
    expect(slots.map((s) => s.item.word), ['Aarogya', 'Shanti']);
  });

  test('marking done in the shared store is visible to both readers', () async {
    await RoutineStore.instance.save(_routine('r1', ['Aarogya']));
    expect(RoutineStore.instance.isDoneToday('r1', 'aarogya'), isFalse);

    await RoutineStore.instance.toggleDoneToday('r1', 'aarogya');
    expect(todaySchedule().single.done, isTrue);

    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList(RoutineStore.doneDayKey()) ?? const <String>[];
    expect(saved, contains('r1::aarogya'));

    await RoutineStore.instance.markDoneToday('r1', 'aarogya');
    expect(RoutineStore.instance.isDoneToday('r1', 'aarogya'), isTrue);

    await RoutineStore.instance.toggleDoneToday('r1', 'aarogya');
    expect(todaySchedule().single.done, isFalse);
  });

  testWidgets('a tick on My Routine shows completed on Today\'s Schedule', (t) async {
    await RoutineStore.instance.save(_routine('r1', ['Aarogya']));
    await _pump(t, const RoutineSessionPage(routineId: 'r1'));
    expect(find.text('Mark done'), findsWidgets);
    await t.tap(find.text('Mark done').first);
    await t.pump();
    await t.pump(const Duration(milliseconds: 200));
    expect(RoutineStore.instance.isDoneToday('r1', 'aarogya'), isTrue);

    await _pump(t, const TodayScheduleScreen());
    expect(find.byKey(const ValueKey('schedule-item-r1::aarogya')), findsOneWidget);
    expect(find.byIcon(Icons.check_rounded), findsWidgets);
  });

  testWidgets('a tick on Today\'s Schedule shows Done today on My Routine', (t) async {
    await RoutineStore.instance.save(_routine('r1', ['Aarogya']));
    await _pump(t, const TodayScheduleScreen());
    await t.tap(find.byKey(const ValueKey('schedule-item-r1::aarogya')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('schedule-detail-done')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('schedule-detail-done')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 200));
    expect(RoutineStore.instance.isDoneToday('r1', 'aarogya'), isTrue);
    expect(find.text('Completed'), findsOneWidget);

    await t.tap(find.byKey(const ValueKey('schedule-detail-back')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    await t.pumpWidget(const MaterialApp(home: RoutineSessionPage(routineId: 'r1')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('Done today'), findsWidgets);
  });

  testWidgets('empty and long days stay usable', (t) async {
    await _pump(t, const TodayScheduleScreen());
    expect(find.text('Nothing scheduled today'), findsOneWidget);

    await RoutineStore.instance.save(_routine('many', [
      'One',
      'Two',
      'Three',
      'Four',
      'Five',
      'Six',
      'Seven',
      'Eight',
    ]));
    await _pump(t, const TodayScheduleScreen());
    expect(find.text('1 / 2'), findsOneWidget);
    expect(find.byKey(const ValueKey('schedule-item-many::one')), findsOneWidget);
    expect(find.byKey(const ValueKey('schedule-item-many::seven')), findsNothing);
  });

  testWidgets('practice home, grid, and hero reach real progress pages', (t) async {
    await ProgressGoal.instance.load();
    await ProgressGoal.instance.markIntroSeen();
    await RoutineStore.instance.save(_routine('r1', ['Aarogya', 'Shanti']));

    await _pump(t, const MyProgressScreen());
    for (var i = 0; i < 12 && find.text('My Progress').evaluate().isEmpty; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    await t.tap(find.byKey(const ValueKey('progress-hero')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byType(ProgressPracticeHome), findsOneWidget);
    expect(find.text('Sound\nPractice'), findsOneWidget);

    await t.tap(find.byKey(const ValueKey('practice-home-360')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Today'), findsOneWidget);

    await t.tap(find.byKey(const ValueKey('schedule-expand')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byType(ProgressWordsGrid), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('words-grid-r1::aarogya')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('schedule-detail-done')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('schedule-detail-done')));
    await t.pump();
    expect(RoutineStore.instance.isDoneToday('r1', 'aarogya'), isTrue);
  });

  test('intro scale persists the daily goal', () async {
    await ProgressGoal.instance.load();
    await ProgressGoal.instance.setGoal(6);
    ProgressGoal.instance.debugReset();
    await ProgressGoal.instance.load();
    expect(ProgressGoal.instance.goal, 6);
  });
}
