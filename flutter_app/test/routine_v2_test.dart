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
import 'package:nowssb/screens/routine_insights.dart';
import 'package:nowssb/theme/theme.dart';

import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';
import 'support/test_fonts.dart';

const _shotPath = String.fromEnvironment('ROUTINE_V2_SHOT');
final _key = GlobalKey();

Future<void> _settle(WidgetTester t, [int n = 8]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 80));
  }
}

Widget _app(Widget home) => MaterialApp(
      theme: ThemeData.dark(useMaterial3: true).copyWith(textTheme: ThemeData.dark().textTheme.apply(fontFamily: 'Roboto')),
      debugShowCheckedModeBanner: false,
      builder: (c, child) => RepaintBoundary(
        key: _key,
        child: child ?? const SizedBox(),
      ),
      home: home,
    );

void main() {
  setUpAll(() async {
    await setUpHomeRender();
    if (homeFontCache == null) await setUpOfflineGoogleFonts();
    await loadRoboto();
    await loadDmSans();
    await loadInter();
    await loadMaterialIcons();
    final dir = sdkMaterialFonts;
    if (dir != null) {
      for (final fam in ['SF Pro Display', 'SF Pro Text', '']) {
        final l = FontLoader(fam);
        for (final f in ['Roboto-Regular.ttf', 'Roboto-Medium.ttf', 'Roboto-Bold.ttf', 'Roboto-Light.ttf', 'Roboto-Thin.ttf']) {
          final file = File('$dir/$f');
          if (file.existsSync()) {
            final b = file.readAsBytesSync();
            l.addFont(Future.value(ByteData.sublistView(b)));
          }
        }
        await l.load();
      }
    }
    final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    m.setMockMethodCallHandler(const MethodChannel('flutter_tts'), (c) async => 1);
  });

  testWidgets('Routine v2 renders fluted hero, summary pills, aurora timeline, controls, persistence & shot', (t) async {
    SharedPreferences.setMockInitialValues({'nwsb_terms_hub': '1'});
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    t.view.padding = const FakeViewPadding(top: 47, bottom: 34);
    addTearDown(t.view.reset);

    await t.runAsync(() async {
      await ContentStore.instance.start().timeout(const Duration(seconds: 5), onTimeout: () {});
      await Settings.instance.load();
      await RoutineStore.instance.debugReset();
      await RoutineStore.instance.start();
      await RoutineStore.instance.save(const Routine(
        id: 'r_morning',
        name: 'Morning Calm',
        items: [
          RoutineItem(wordKey: 'ananda', word: 'Ananda', minutes: 2),
          RoutineItem(wordKey: 'shakti', word: 'Shakti', minutes: 3),
          RoutineItem(wordKey: 'prana', word: 'Prana', minutes: 2),
          RoutineItem(wordKey: 'soma', word: 'Soma', minutes: 2),
          RoutineItem(wordKey: 'chandra', word: 'Chandra', minutes: 3),
        ],
        minuteOfDay: 18 * 60,
        days: {1, 2, 3, 4, 5, 6, 7},
        reminder: true,
      ));
    });

    await t.pumpWidget(_app(const MyRoutineScreen()));
    await _settle(t, 12);

    expect(find.text('My routine'), findsOneWidget);
    expect(find.text('Morning Calm'), findsOneWidget);
    expect(find.text('6:00 PM'), findsOneWidget);
    expect(find.byKey(const ValueKey('routine-seg-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('routine-start')), findsOneWidget);
    expect(find.byKey(const ValueKey('routine-back')), findsOneWidget);

    if (_shotPath.isNotEmpty) {
      await precacheAll(t);
      await _settle(t, 6);
      final ro = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await t.runAsync(() async {
        final img = await ro.toImage(pixelRatio: 2);
        final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
        File(_shotPath)
          ..createSync(recursive: true)
          ..writeAsBytesSync(bytes!.buffer.asUint8List());
      });
    }

    // Tap timeline pill #1 to select Shakti
    await t.tap(find.byKey(const ValueKey('routine-seg-1')));
    await _settle(t, 4);

    // Open Session controls page, step minutes, toggle reminder, mark done today
    await t.tap(find.byKey(const ValueKey('routine-adjust')));
    await _settle(t, 6);
    expect(find.byKey(const ValueKey('routine-controls-page')), findsOneWidget);
    expect(find.text('Start session'), findsOneWidget);
    await t.tap(find.bySemanticsLabel('More Minutes'));
    await _settle(t, 4);
    expect(RoutineStore.instance.byId('r_morning')!.items[1].minutes, 4);

    await t.tap(find.byKey(const ValueKey('routine-toggle-done')));
    await _settle(t, 4);
    expect(find.text('Done today'), findsOneWidget);

    await t.tap(find.text('Turn off'));
    await _settle(t, 4);
    expect(RoutineStore.instance.byId('r_morning')!.reminder, isFalse);

    // Close sheet & verify back navigation pops cleanly
    Navigator.of(t.element(find.text('Start session'))).pop();
    await _settle(t, 4);

    // Verify completion persists across rebuild
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(_app(const MyRoutineScreen()));
    await _settle(t, 8);
    await t.tap(find.byKey(const ValueKey('routine-seg-1')));
    await _settle(t, 4);
    await t.tap(find.byKey(const ValueKey('routine-adjust')));
    await _settle(t, 6);
    expect(find.text('Done today'), findsOneWidget);
  });

  testWidgets('Routine v2 back navigation pops route cleanly', (t) async {
    SharedPreferences.setMockInitialValues({'nwsb_terms_hub': '1'});
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);

    await t.pumpWidget(MaterialApp(
      theme: NwsbTheme.light,
      home: Builder(
        builder: (ctx) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () => Navigator.of(ctx).push(MaterialPageRoute<void>(builder: (_) => const MyRoutineScreen())),
              child: const Text('Open Routine'),
            ),
          ),
        ),
      ),
    ));
    await t.tap(find.text('Open Routine'));
    await _settle(t, 8);
    expect(find.byType(MyRoutineScreen), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('routine-back')));
    await _settle(t, 8);
    expect(find.byType(MyRoutineScreen), findsNothing);
    expect(find.text('Open Routine'), findsOneWidget);
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await t.pump();
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump();
  });

  for (final (w, h, sc) in [
    (360.0, 780.0, 1.0),
    (360.0, 780.0, 1.3),
    (390.0, 844.0, 1.0),
    (1024.0, 768.0, 1.0),
  ]) {
    testWidgets('Routine v2 zero overflow at ${w.toInt()}x${h.toInt()}@${sc}x', (t) async {
      SharedPreferences.setMockInitialValues({'nwsb_terms_hub': '1'});
      t.view.physicalSize = Size(w, h);
      t.view.devicePixelRatio = 1;
      t.platformDispatcher.textScaleFactorTestValue = sc;
      t.view.padding = const FakeViewPadding(top: 44, bottom: 28);
      addTearDown(t.view.reset);
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);

      await t.runAsync(() async {
        await RoutineStore.instance.debugReset();
        await RoutineStore.instance.start();
        await RoutineStore.instance.save(const Routine(
          id: 'r_fit',
          name: 'Morning Calm',
          items: [
            RoutineItem(wordKey: 'ananda', word: 'Ananda', minutes: 2),
            RoutineItem(wordKey: 'shakti', word: 'Shakti', minutes: 3),
            RoutineItem(wordKey: 'prana', word: 'Prana', minutes: 2),
          ],
          minuteOfDay: 7 * 60,
          days: {1, 2, 3, 4, 5},
          reminder: true,
        ));
      });

      await t.pumpWidget(_app(const MyRoutineScreen()));
      await _settle(t, 8);
      expect(find.text('My routine'), findsOneWidget);
      expect(find.text('Morning Calm'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('Routine v2 Active Words opens Practice Insights and returns cleanly', (t) async {
    SharedPreferences.setMockInitialValues({'nwsb_terms_hub': '1'});
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    t.view.padding = const FakeViewPadding(top: 47, bottom: 34);
    addTearDown(t.view.reset);

    await t.runAsync(() async {
      await RoutineStore.instance.debugReset();
      await RoutineStore.instance.start();
      await RoutineStore.instance.save(const Routine(
        id: 'r_ins',
        name: 'Morning Calm',
        items: [
          RoutineItem(wordKey: 'ananda', word: 'Ananda', minutes: 2),
          RoutineItem(wordKey: 'shakti', word: 'Shakti', minutes: 3),
        ],
        minuteOfDay: 18 * 60,
        days: {1, 2, 3, 4, 5},
        reminder: true,
      ));
    });

    await t.pumpWidget(_app(const MyRoutineScreen()));
    await _settle(t, 8);
    await t.tap(find.byKey(const ValueKey('routine-insights-trigger')));
    await _settle(t, 8);
    expect(find.byType(RoutineInsightsScreen), findsOneWidget);
    expect(find.text('Practice Insights'), findsOneWidget);
    expect(find.text('Monthly Progress'), findsOneWidget);
    expect(t.takeException(), isNull);

    await t.tap(find.byKey(const ValueKey('insights-back')));
    await _settle(t, 8);
    expect(find.byType(RoutineInsightsScreen), findsNothing);
    expect(find.byType(MyRoutineScreen), findsOneWidget);
  });

  for (final (w, h, sc) in [
    (360.0, 780.0, 1.0),
    (360.0, 780.0, 1.3),
    (390.0, 844.0, 1.0),
    (1024.0, 768.0, 1.0),
  ]) {
    testWidgets('Practice Insights zero overflow at ${w.toInt()}x${h.toInt()}@${sc}x', (t) async {
      SharedPreferences.setMockInitialValues({'nwsb_terms_hub': '1'});
      t.view.physicalSize = Size(w, h);
      t.view.devicePixelRatio = 1;
      t.platformDispatcher.textScaleFactorTestValue = sc;
      t.view.padding = const FakeViewPadding(top: 44, bottom: 28);
      addTearDown(t.view.reset);
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);

      await t.pumpWidget(_app(const RoutineInsightsScreen()));
      await _settle(t, 6);
      expect(find.text('Practice Insights'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
}
