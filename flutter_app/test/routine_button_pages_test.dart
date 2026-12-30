// Each My routine control opens its own page. Taps every home button and
// checks the destination, then writes a contact sheet when PAGE_SHOTS is set.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nowssb/data/content.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/features/routine/routine_store.dart';
import 'package:nowssb/screens/my_routine.dart';
import 'package:nowssb/screens/practice_player.dart';
import 'package:nowssb/screens/routine_destinations.dart';
import 'package:nowssb/screens/routine_insights.dart';
import 'package:nowssb/screens/routine_time_page.dart';
import 'package:nowssb/screens/sound_library.dart';
import 'package:nowssb/theme/theme.dart';

import 'fake_video_platform.dart';
import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';
import 'support/test_fonts.dart';

const _out = String.fromEnvironment('PAGE_SHOTS');
final _key = GlobalKey();

Future<void> _settle(WidgetTester t, [int n = 8]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 80));
  }
}

Future<void> _shot(WidgetTester t, String name) async {
  if (_out.isEmpty) return;
  await precacheAll(t);
  await t.pump(const Duration(milliseconds: 80));
  final ro = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await ro.toImage(pixelRatio: 2);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Widget _app(Widget home) => MaterialApp(
      theme: NwsbTheme.light,
      debugShowCheckedModeBanner: false,
      builder: (c, child) => RepaintBoundary(
        key: _key,
        child: child ?? const SizedBox(),
      ),
      home: home,
    );

Future<void> _seed() async {
  SharedPreferences.setMockInitialValues({'nwsb_terms_hub': '1'});
  await ContentStore.instance.start().timeout(const Duration(seconds: 5),
      onTimeout: () {});
  await Settings.instance.load();
  await Settings.instance.setTopPicksSkin(false);
  await RoutineStore.instance.debugReset();
  await RoutineStore.instance.start();
  await RoutineStore.instance.save(const Routine(
    id: 'r_morning',
    name: 'Morning Calm',
    items: [
      RoutineItem(wordKey: 'ananda', word: 'Ananda', minutes: 2),
      RoutineItem(wordKey: 'shakti', word: 'Shakti', minutes: 3),
      RoutineItem(wordKey: 'prana', word: 'Prana', minutes: 2),
    ],
    minuteOfDay: 18 * 60,
    days: {1, 2, 3, 4, 5, 6, 7},
    reminder: true,
  ));
}

void main() {
  setUpAll(() async {
    await setUpHomeRender();
    if (homeFontCache == null) await setUpOfflineGoogleFonts();
    await loadRoboto();
    await loadInter();
    await loadMaterialIcons();
    FakeVideoPlatform();
    final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    m.setMockMethodCallHandler(
        const MethodChannel('flutter_tts'), (c) async => 1);
  });

  Future<void> openHome(WidgetTester t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    t.view.padding = const FakeViewPadding(top: 47, bottom: 34);
    addTearDown(t.view.reset);
    await t.runAsync(_seed);
    await t.pumpWidget(_app(const MyRoutineScreen()));
    await _settle(t, 12);
    expect(find.text('My routine'), findsOneWidget);
    expect(find.text('Morning Calm'), findsOneWidget);
  }

  testWidgets('each Routine home button opens a distinct working page',
      (t) async {
    await openHome(t);
    await _shot(t, '00_routine_home');

    Future<void> back() async {
      await t.tap(find.byKey(const ValueKey('routine-page-back')));
      await _settle(t, 8);
      expect(find.byType(MyRoutineScreen), findsOneWidget);
    }

    // Routines pill → list page
    await t.tap(find.byKey(const ValueKey('routine-picker')));
    await _settle(t, 8);
    expect(find.byKey(const ValueKey('routine-list-page')), findsOneWidget);
    expect(find.byType(RoutineListPage), findsOneWidget);
    expect(find.text('Your routines'), findsOneWidget);
    expect(find.text('Create a routine'), findsOneWidget);
    expect(find.text('Sound Library'), findsOneWidget);
    await _shot(t, '01_routines_list');
    await back();

    // Active Words → insights
    await t.tap(find.byKey(const ValueKey('routine-insights-trigger')));
    await _settle(t, 8);
    expect(find.byType(RoutineInsightsScreen), findsOneWidget);
    expect(find.text('Practice Insights'), findsOneWidget);
    expect(find.text('Monthly Progress'), findsOneWidget);
    await _shot(t, '02_insights');
    await t.tap(find.byKey(const ValueKey('insights-back')));
    await _settle(t, 8);

    // Summary capsule → today's session
    await t.tap(find.byKey(const ValueKey('routine-summary-pill')));
    await _settle(t, 8);
    expect(find.byKey(const ValueKey('routine-session-page')), findsOneWidget);
    expect(find.byType(RoutineSessionPage), findsOneWidget);
    expect(find.text("Today's session"), findsOneWidget);
    expect(find.text('Start session'), findsOneWidget);
    expect(find.text('Ananda'), findsWidgets);
    await t.tap(find.byKey(const ValueKey('routine-session-done')));
    await _settle(t, 4);
    expect(find.text('Done today'), findsOneWidget);
    await _shot(t, '03_session');
    await back();

    // Count badge → words page
    await t.tap(find.byKey(const ValueKey('routine-next')));
    await _settle(t, 8);
    expect(find.byKey(const ValueKey('routine-words-page')), findsOneWidget);
    expect(find.byType(RoutineWordsPage), findsOneWidget);
    expect(find.text('Routine words'), findsOneWidget);
    expect(find.text('Shakti'), findsOneWidget);
    expect(find.text('Practise'), findsWidgets);
    await t.tap(find.bySemanticsLabel('More Minutes').first);
    await _settle(t, 4);
    expect(RoutineStore.instance.byId('r_morning')!.items.first.minutes, 3);
    await _shot(t, '04_words');
    await back();

    // Time tile → dedicated Time page
    await t.tap(find.byKey(const ValueKey('routine-time-tile')));
    await _settle(t, 8);
    expect(find.byType(RoutineTimePage), findsOneWidget);
    expect(find.text('Time'), findsOneWidget);
    expect(find.text('18:00'), findsOneWidget);
    await _shot(t, '05_time');
    await t.tap(find.byKey(const ValueKey('routine-time-save')));
    await _settle(t, 8);
    expect(find.byType(MyRoutineScreen), findsOneWidget);

    // Next day → day page
    await t.tap(find.byKey(const ValueKey('routine-next-day')));
    await _settle(t, 8);
    expect(find.byKey(const ValueKey('routine-day-page')), findsOneWidget);
    expect(find.byType(RoutineDayPage), findsOneWidget);
    expect(find.text('Start session'), findsWidgets);
    await _shot(t, '06_day');
    await back();

    // Adjust → controls page
    await t.tap(find.byKey(const ValueKey('routine-adjust')));
    await _settle(t, 8);
    expect(find.byKey(const ValueKey('routine-controls-page')), findsOneWidget);
    expect(find.byType(RoutineControlsPage), findsOneWidget);
    expect(find.text('Session controls'), findsOneWidget);
    expect(find.text('Turn off'), findsOneWidget);
    await t.tap(find.text('Turn off'));
    await _settle(t, 4);
    expect(RoutineStore.instance.byId('r_morning')!.reminder, isFalse);
    await _shot(t, '07_controls');
    await back();

    // Edit → editor
    await t.tap(find.byKey(const ValueKey('routine-edit')));
    await _settle(t, 8);
    expect(find.byType(RoutineEditorScreen), findsOneWidget);
    expect(find.text('Edit routine'), findsOneWidget);
    expect(find.byKey(const ValueKey('routine-name')), findsOneWidget);
    await _shot(t, '08_edit');
    await t.tap(find.byTooltip('Back'));
    await _settle(t, 8);

    // Add → new routine editor
    await t.tap(find.byKey(const ValueKey('routine-add')));
    await _settle(t, 8);
    expect(find.byType(RoutineEditorScreen), findsOneWidget);
    expect(find.text('New routine'), findsOneWidget);
    await _shot(t, '09_create');
    await t.tap(find.byTooltip('Back'));
    await _settle(t, 8);

    // Start → Player
    await t.tap(find.byKey(const ValueKey('routine-start')));
    await _settle(t, 16);
    expect(find.byType(PracticePlayerScreen), findsOneWidget);
    await _shot(t, '10_player');
  });

  testWidgets('empty Routine home buttons open distinct pages', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    t.view.padding = const FakeViewPadding(top: 47, bottom: 34);
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({'nwsb_terms_hub': '1'});
    await t.runAsync(() async {
      await Settings.instance.load();
      await Settings.instance.setTopPicksSkin(false);
      await RoutineStore.instance.debugReset();
      await RoutineStore.instance.start();
    });
    await t.pumpWidget(_app(const MyRoutineScreen()));
    await _settle(t, 10);
    await _shot(t, '11_empty_home');

    await t.tap(find.byKey(const ValueKey('routine-time-tile')));
    await _settle(t, 8);
    expect(find.byType(RoutineTimePage), findsOneWidget);
    Navigator.of(t.element(find.byType(RoutineTimePage))).pop();
    await _settle(t, 6);
    expect(find.byType(MyRoutineScreen), findsOneWidget);

    await t.tap(find.byKey(const ValueKey('routine-summary-pill')));
    await _settle(t, 8);
    expect(find.byType(RoutineSessionPage), findsOneWidget);
    expect(find.text('Create your routine'), findsWidgets);
    await t.tap(find.byKey(const ValueKey('routine-page-back')));
    await _settle(t, 6);

    await t.tap(find.byKey(const ValueKey('routine-next')));
    await _settle(t, 8);
    expect(find.byType(RoutineWordsPage), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('routine-page-back')));
    await _settle(t, 6);

    await t.tap(find.byKey(const ValueKey('routine-adjust')));
    await _settle(t, 8);
    expect(find.byType(RoutineControlsPage), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('routine-page-back')));
    await _settle(t, 6);

    await t.tap(find.byKey(const ValueKey('routine-edit')));
    await _settle(t, 8);
    expect(find.byType(SoundLibraryScreen), findsOneWidget);
    Navigator.of(t.element(find.byType(SoundLibraryScreen))).pop();
    await _settle(t, 6);

    await t.tap(find.byKey(const ValueKey('routine-empty-morning')));
    await _settle(t, 8);
    expect(find.text('New routine'), findsOneWidget);
    expect(find.text('Morning calm'), findsOneWidget);
    await t.tap(find.byTooltip('Back'));
    await _settle(t, 6);

    await t.tap(find.byKey(const ValueKey('routine-empty-flow')));
    await _settle(t, 8);
    expect(find.byType(RoutineSessionPage), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('routine-page-back')));
    await _settle(t, 6);

    await t.tap(find.byKey(const ValueKey('routine-empty-evening')));
    await _settle(t, 8);
    expect(find.text('New routine'), findsOneWidget);
    expect(find.text('Evening stillness'), findsOneWidget);
    await t.tap(find.byTooltip('Back'));
    await _settle(t, 6);

    await t.tap(find.byKey(const ValueKey('routine-create')));
    await _settle(t, 8);
    expect(find.text('New routine'), findsOneWidget);
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await t.pump();
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump();
  });
}
