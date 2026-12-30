// Renders My Progress intro, main page, Today's Schedule, and the new pages.
// flutter test test/my_progress_shots_test.dart --dart-define=PROGRESS_SHOTS=/tmp/progress-shots
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/features/progress/my_progress_screen.dart';
import 'package:nowssb/features/progress/progress_goal.dart';
import 'package:nowssb/features/progress/progress_intro_screen.dart';
import 'package:nowssb/features/progress/progress_practice_home.dart';
import 'package:nowssb/features/progress/progress_schedule.dart';
import 'package:nowssb/features/progress/progress_schedule_detail.dart';
import 'package:nowssb/features/progress/progress_words_grid.dart';
import 'package:nowssb/features/progress/today_schedule_screen.dart';
import 'package:nowssb/features/routine/routine_store.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/test_fonts.dart';

const _out = String.fromEnvironment('PROGRESS_SHOTS');
final _key = GlobalKey();

Future<void> _shot(WidgetTester t, String name) async {
  if (_out.isEmpty) return;
  final ro = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await ro.toImage(pixelRatio: 2);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Future<void> _mount(WidgetTester t, Widget home) async {
  t.view.physicalSize = const Size(390, 844);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    home: RepaintBoundary(key: _key, child: home),
  ));
  await t.pump();
  await t.pump(const Duration(milliseconds: 400));
  final ctx = t.element(find.byType(MaterialApp));
  await t.runAsync(() async {
    for (final asset in const [
      'assets/progress/hero_headphones.jpg',
      'assets/progress/hero_sound.jpg',
      'assets/progress/hero_wisk.jpg',
      'assets/progress/detail_sound.jpg',
      'assets/progress/intro_sound.jpg',
      'assets/progress/map_dark.jpg',
      'assets/progress/item_0.jpg',
      'assets/progress/item_1.jpg',
      'assets/progress/item_2.jpg',
      'assets/progress/item_3.jpg',
      'assets/progress/item_4.jpg',
      'assets/progress/item_5.jpg',
      'assets/progress/item_6.jpg',
      'assets/progress/item_7.jpg',
    ]) {
      await precacheImage(AssetImage(asset), ctx);
    }
  });
  await t.pump();
  await t.pump(const Duration(milliseconds: 200));
}

void main() {
  setUpAll(() async {
    await loadDmSans();
    await loadTestFont('Figtree', ['assets/fonts/Figtree-Variable.ttf']);
    await loadTestFont('GreatVibes', ['assets/fonts/GreatVibes-Regular.ttf']);
    await loadMaterialIcons();
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({'nwsb_progress_intro_v1': true});
    ProgressGoal.instance.debugReset();
    await RoutineStore.instance.debugReset();
    await RoutineStore.instance.start();
    await RoutineStore.instance.save(const Routine(
      id: 'shot',
      name: 'Morning',
      days: {1, 2, 3, 4, 5, 6, 7},
      items: [
        RoutineItem(wordKey: 'aarogya', word: 'Aarogya'),
        RoutineItem(wordKey: 'shanti', word: 'Shanti'),
        RoutineItem(wordKey: 'prem', word: 'Prem'),
        RoutineItem(wordKey: 'daya', word: 'Daya'),
        RoutineItem(wordKey: 'satya', word: 'Satya'),
        RoutineItem(wordKey: 'kripa', word: 'Kripa'),
      ],
    ));
  });

  testWidgets('intro, main and schedule render', (t) async {
    await _mount(t, const ProgressIntroScreen());
    expect(find.text('Set Your'), findsOneWidget);
    await _shot(t, 'intro');

    await _mount(t, const MyProgressScreen());
    for (var i = 0; i < 12 && find.text('My Progress').evaluate().isEmpty; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('My Progress'), findsOneWidget);
    await _shot(t, 'main');

    await _mount(t, const TodayScheduleScreen());
    expect(find.text('Today'), findsOneWidget);
    await _shot(t, 'schedule');

    await _mount(t, const ProgressPracticeHome());
    expect(find.text('Sound\nPractice'), findsOneWidget);
    await _shot(t, 'practice');

    final slot = todaySchedule().first;
    await _mount(t, ScheduleDetailScreen(slot: slot));
    expect(find.text('View Word'), findsOneWidget);
    expect(find.byKey(const ValueKey('schedule-detail-done')), findsOneWidget);
    await _shot(t, 'detail');

    await _mount(t, const ProgressWordsGrid());
    expect(find.text('Today\'s\nwords'), findsOneWidget);
    await _shot(t, 'grid');
  });
}
