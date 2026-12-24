// My progress as the CliniQ profile screen (Nov 30): shots with the
// prebuilt-avatar default, a custom photo cut out, the soft-fade fallback,
// 360 wide at 1.3x text, and the Details sheet.
// flutter test test/myprogress_shots_test.dart --dart-define=MYPROGRESS_SHOTS=<dir>
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/content.dart';
import 'package:nowssb/data/photo_cutout.dart';
import 'package:nowssb/data/practice_progress.dart';
import 'package:nowssb/data/profile_photo.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/features/economy/economy_api.dart';
import 'package:nowssb/features/progress/my_progress_kit.dart' show dayKey;
import 'package:nowssb/features/progress/progress_center.dart';
import 'package:nowssb/features/progress/progress_sources.dart';
import 'package:nowssb/features/progress/today_progress_screen.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/daily_tasks.dart';
import 'package:nowssb/theme/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';
import 'support/test_fonts.dart';

const _out = String.fromEnvironment('MYPROGRESS_SHOTS');
final _key = GlobalKey();
var _sessions = <String, Map<String, dynamic>>{};

Future<void> _settle(WidgetTester t, [int n = 10]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
  await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 80)));
  await t.pump(const Duration(milliseconds: 50));
}

Future<void> _shot(WidgetTester t, String name) async {
  await precacheAll(t);
  await t.pump(const Duration(milliseconds: 100));
  final ro = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await ro.toImage(pixelRatio: 2);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Future<void> _app(WidgetTester t, {double w = 390, double h = 1240, double scale = 1, ProgressLook look = ProgressLook.clinic}) async {
  t.view.physicalSize = Size(w, h);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(const SizedBox());
  await t.pumpWidget(MaterialApp(
    theme: NwsbTheme.light,
    debugShowCheckedModeBanner: false,
    builder: (c, child) => RepaintBoundary(
      key: _key,
      child: MediaQuery(
        data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)),
        child: child ?? const SizedBox(),
      ),
    ),
    home: TodayProgressScreen(look: look),
  ));
  await _settle(t);
  // The page re-reads practice from disk on open; put the test days back.
  PracticeProgress.instance.debugSetSessionsForTest(_sessions);
  ProgressSources.instance.sync();
  await _settle(t, 3);
  // Let file / asset images decode, then draw again.
  await precacheAll(t);
  await _settle(t, 4);
}

void main() {
  SharedPreferences.setMockInitialValues({'nwsb_terms_hub': '1', 'nowssb_name': 'Ribon Patil'});
  setUpAll(() async {
    await setUpHomeRender();
    await loadRoboto();
    await setUpOfflineGoogleFonts();
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
    final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    m.setMockMethodCallHandler(const MethodChannel('flutter_tts'), (c) async => 1);
  });

  tearDown(() {
    PhotoCutout.debugCut = null;
    ProfilePhoto.instance.resetForTest();
  });

  testWidgets('my progress shots', (t) async {
    if (_out.isEmpty) return;
    await t.runAsync(() async {
      await ContentStore.instance.start().timeout(const Duration(seconds: 5), onTimeout: () {});
      await Settings.instance.load();
      await DailyTasks.publish();
      await DailyCheckIn.instance.load();
    });
    ProgressCenter.instance.reset();
    ProgressRoutes.goTab = (_, __) {};
    EconomyMirror.instance.summary = const {};

    // Some practice so the boxes show numbers (test data on real words).
    final lib = ContentStore.instance.library;
    final now = DateTime.now();
    final s = <String, Map<String, dynamic>>{};
    final names = [for (final w in lib) w.word, 'Prana', 'Ocean', 'Serenity', 'Calm'];
    void add(int daysAgo, int i, int secs) {
      final d = DateTime(now.year, now.month, now.day - daysAgo, 8, 10 + i);
      final k = dayKey(d);
      s['${k}_${names[i]}'] = {'date': k, 'word': names[i], 'completedAt': d.toIso8601String(), 'durationSec': secs};
    }
    add(0, 0, 240);
    add(0, 1, 300);
    add(1, 2, 300);
    add(2, 3, 260);
    _sessions = s;
    EconomyMirror.instance.uid = 'shot';
    EconomyMirror.instance.coins = 240;
    PracticeProgress.instance.debugSetSessionsForTest(s);
    ProgressSources.instance.sync();

    // File pictures must start loading outside the fake clock, before any
    // widget asks for them, or they never finish in a test.
    final sample = File('test/fixtures/cutout_sample.webp').absolute.path;
    final mine = File('assets/store/nowssb-store-mark.png').absolute.path;
    await t.runAsync(() async {
      for (final f in [sample, mine]) {
        final done = Completer<void>();
        FileImage(File(f)).resolve(ImageConfiguration.empty).addListener(ImageStreamListener((_, __) {
          if (!done.isCompleted) done.complete();
        }, onError: (_, __) {
          if (!done.isCompleted) done.complete();
        }));
        await done.future.timeout(const Duration(seconds: 10), onTimeout: () {});
      }
    });

    final warm = FlutterError.onError;
    FlutterError.onError = (d) {
      if (d.exception is TestFailure) { warm?.call(d); return; }
      if (!d.exceptionAsString().contains('overflowed')) warm?.call(d);
    };
    addTearDown(() => FlutterError.onError = warm);
    ProfilePhoto.debugUrl = '';
    ProfilePhoto.debugPath = '';
    await _app(t);
    await _shot(t, '00_warmup');
    FlutterError.onError = warm;
    File('$_out/00_warmup.png').deleteSync();

    // 1. Default photo (already cut).
    await _app(t);
    expect(find.byKey(const ValueKey('progress-cutout-default')), findsOneWidget);
    expect(t.takeException(), isNull);
    await _shot(t, 'clinic_01_default_portrait_390');

    // 2. A custom photo: the phone's cut-out (here the same cut made ahead).
    PhotoCutout.debugCut = ({String? filePath, String? url}) async => sample;
    ProfilePhoto.debugUrl = '';
    ProfilePhoto.debugPath = mine;
    ProfilePhoto.instance.bind(path: mine);
    await _app(t);
    expect(find.byKey(const ValueKey('progress-cutout-photo')), findsOneWidget);
    expect(t.takeException(), isNull);
    await _shot(t, 'clinic_02_custom_photo_cutout_390');

    // 3. When a photo cannot be cut: soft round fade.
    PhotoCutout.debugCut = ({String? filePath, String? url}) async => null;
    ProfilePhoto.debugUrl = '';
    ProfilePhoto.debugPath = 'assets/store/nowssb-store-mark.png';
    ProfilePhoto.instance.bind(path: 'assets/store/nowssb-store-mark.png');
    await _app(t);
    expect(find.byKey(const ValueKey('progress-cutout-fade')), findsOneWidget);
    await _shot(t, 'clinic_03_fallback_soft_fade_390');

    // 4. 360 wide, text at 1.3x, with the custom cut-out.
    PhotoCutout.debugCut = ({String? filePath, String? url}) async => sample;
    ProfilePhoto.debugPath = mine;
    ProfilePhoto.instance.bind(path: mine);
    await _app(t, w: 360, h: 1500, scale: 1.3);
    expect(t.takeException(), isNull);
    await _shot(t, 'clinic_04_360_text_1_3x');

    // 5. How this page works.
    await _app(t, h: 844);
    await t.tap(find.byKey(const ValueKey('progress-details')));
    await _settle(t, 6);
    await _shot(t, 'clinic_05_details_sheet');

    // NowssB Fashion home: the same layout in NowssB glass.
    t.state<NavigatorState>(find.byType(Navigator).first).pop();
    await _settle(t, 4);
    PhotoCutout.debugCut = null;
    ProfilePhoto.debugPath = '';
    ProfilePhoto.debugUrl = '';
    ProfilePhoto.instance.resetForTest();
    ProfilePhoto.debugPath = '';
    ProfilePhoto.debugUrl = '';
    await _app(t, look: ProgressLook.glass);
    expect(t.takeException(), isNull);
    await _shot(t, 'glass_01_default_portrait_390');
    PhotoCutout.debugCut = ({String? filePath, String? url}) async => sample;
    ProfilePhoto.debugPath = mine;
    ProfilePhoto.instance.bind(path: mine);
    await _app(t, look: ProgressLook.glass);
    await _shot(t, 'glass_02_custom_photo_cutout_390');
    await _app(t, w: 360, h: 1500, scale: 1.3, look: ProgressLook.glass);
    expect(t.takeException(), isNull);
    await _shot(t, 'glass_03_360_text_1_3x');
    await _app(t, h: 844, look: ProgressLook.glass);
    await t.tap(find.byKey(const ValueKey('progress-details')));
    await _settle(t, 6);
    await _shot(t, 'glass_04_details_sheet');
  });
}
