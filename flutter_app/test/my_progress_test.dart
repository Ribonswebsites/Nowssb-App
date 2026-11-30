// My progress, kept simple (Ribon, Nov 30): a photo card (you, background
// taken out), "Your progress today" and four real boxes, each going to its
// page. No fake numbers, sheets close on an outside tap / back, and nothing
// is cut off at 360 wide with 1.3x text.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/content.dart';
import 'package:nowssb/data/photo_cutout.dart';
import 'package:nowssb/data/practice_progress.dart';
import 'package:nowssb/data/profile_photo.dart';
import 'package:nowssb/features/coins/coins_screen.dart';
import 'package:nowssb/features/economy/economy_api.dart';
import 'package:nowssb/features/progress/my_progress_kit.dart' show dayKey;
import 'package:nowssb/features/progress/progress_center.dart';
import 'package:nowssb/features/progress/progress_sources.dart';
import 'package:nowssb/features/progress/today_progress_screen.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/daily_tasks.dart';
import 'package:nowssb/shell/open_profile.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/test_fonts.dart';

final _tabs = <int>[];
var _profileOpened = 0;

Future<void> _mount(WidgetTester t, {double w = 390, double h = 1400, double scale = 1, bool shell = false}) async {
  t.view.physicalSize = Size(w, h);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(
    theme: ThemeData(fontFamily: 'DM Sans'),
    builder: (c, child) => MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)), child: child!),
    home: shell
        ? const TodayProgressScreen()
        : const Scaffold(backgroundColor: Colors.black, body: SingleChildScrollView(child: TodayProgressBody())),
  ));
  await t.pump();
  await t.pump(const Duration(milliseconds: 300));
}

Future<void> _settle(WidgetTester t) async {
  await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
  for (var i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

String _text(WidgetTester t, String key) => t.widget<Text>(find.byKey(ValueKey(key))).data!;

String _tileText(WidgetTester t, String key) => [
      for (final e in find.descendant(of: find.byKey(ValueKey(key)), matching: find.byType(Text)).evaluate()) (e.widget as Text).data,
    ].join(' ');

void main() {
  setUpAll(() async {
    await loadDmSans();
    await loadMaterialIcons();
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
    final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    m.setMockMethodCallHandler(const MethodChannel('flutter_tts'), (c) async => 1);
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    ProgressCenter.instance.reset();
    DailyCheckIn.instance.debugReset();
    DailyCheckIn.debugClaim = null;
    EconomyMirror.instance.summary = const {};
    EconomyMirror.instance.coins = 0;
    EconomyMirror.instance.uid = null;
    _tabs.clear();
    ProgressRoutes.goTab = (_, tab) => _tabs.add(tab);
    _profileOpened = 0;
    kOpenUserProfile = (_) => _profileOpened++;
    ProfilePhoto.instance.resetForTest();
    ProfilePhoto.debugUrl = '';
    ProfilePhoto.debugPath = '';
    PhotoCutout.debugCut = null;
    await DailyTasks.publish();
    PracticeProgress.instance.debugSetSessionsForTest({});
    ProgressSources.instance.sync();
  });

  Future<void> practise(WidgetTester t) async {
    await t.runAsync(() => ContentStore.instance.start().timeout(const Duration(seconds: 5), onTimeout: () {}));
    final lib = ContentStore.instance.library;
    final now = DateTime.now();
    final s = <String, Map<String, dynamic>>{};
    void add(int daysAgo, int i, int secs) {
      final d = DateTime(now.year, now.month, now.day - daysAgo, 8, 10 + i);
      final k = dayKey(d);
      s['${k}_${lib[i].word}'] = {'date': k, 'word': lib[i].word, 'completedAt': d.toIso8601String(), 'durationSec': secs};
    }
    add(0, 0, 240);
    add(0, 1, 180);
    add(1, 2, 300);
    PracticeProgress.instance.debugSetSessionsForTest(s);
    ProgressSources.instance.sync();
  }

  testWidgets('new account: default photo, real zeros, only the simple parts', (t) async {
    await _mount(t);
    expect(find.byKey(const ValueKey('progress-cutout-default')), findsOneWidget);
    expect(_text(t, 'progress-name'), 'Practitioner');
    expect(_text(t, 'progress-status'), '0 of 5 done today');
    expect(find.text('Your progress today'), findsOneWidget);
    expect(_tileText(t, 'progress-tile-streak'), contains('0 days in a row'));
    expect(_tileText(t, 'progress-tile-time'), contains('0m'));
    expect(_tileText(t, 'progress-tile-words'), contains('0/3'));
    expect(_tileText(t, 'progress-tile-coins'), contains('0 sign in to collect'));
    // The old busy parts are gone.
    expect(find.byKey(const ValueKey('progress-mind-rows')), findsNothing);
    expect(find.byKey(const ValueKey('mp-month-prev')), findsNothing);
    expect(find.byKey(const ValueKey('today-tick-scale')), findsNothing);
  });

  testWidgets('practice and coins show their real values', (t) async {
    await practise(t);
    EconomyMirror.instance.uid = 'u1';
    EconomyMirror.instance.coins = 125;
    await _mount(t);
    expect(_tileText(t, 'progress-tile-streak'), contains('2 days in a row'));
    expect(_tileText(t, 'progress-tile-time'), contains('7m'));
    expect(_tileText(t, 'progress-tile-words'), contains('2/3'));
    expect(_tileText(t, 'progress-tile-coins'), contains('125 your balance'));
  });

  testWidgets('saved name shows on the photo card; arrow opens Profile', (t) async {
    SharedPreferences.setMockInitialValues({'nowssb_name': 'Ribon'});
    await _mount(t);
    await _settle(t);
    expect(_text(t, 'progress-name'), 'Ribon');
    await t.tap(find.byKey(const ValueKey('progress-open-profile')));
    await _settle(t);
    expect(_profileOpened, 1);
  });

  testWidgets('a custom photo is cut out; when it cannot be, it fades softly', (t) async {
    final asked = <String?>[];
    PhotoCutout.debugCut = ({String? filePath, String? url}) async {
      asked.add(url);
      return null;
    };
    ProfilePhoto.debugUrl = 'https://nowssb.com/me.jpg';
    ProfilePhoto.instance.bind(url: 'https://nowssb.com/me.jpg');
    await _mount(t);
    await _settle(t);
    expect(asked, ['https://nowssb.com/me.jpg']);
    expect(find.byKey(const ValueKey('progress-cutout-fade')), findsOneWidget);
  });

  testWidgets('each box goes to its page', (t) async {
    await _mount(t);
    await t.tap(find.byKey(const ValueKey('progress-tile-streak')));
    await _settle(t);
    await t.tap(find.byKey(const ValueKey('progress-tile-words')));
    await _settle(t);
    expect(_tabs, [1, 1]);
    await t.tap(find.byKey(const ValueKey('progress-tasks')));
    await _settle(t);
    expect(find.byType(DailyTasksPage), findsOneWidget);
    t.state<NavigatorState>(find.byType(Navigator).first).pop();
    await _settle(t);
    await t.tap(find.byKey(const ValueKey('progress-tile-coins')));
    await _settle(t);
    expect(find.byType(CoinsScreen), findsOneWidget);
  });

  testWidgets('How this page works closes on an outside tap, a swipe and back', (t) async {
    await _mount(t, h: 900, shell: true);
    Future<void> open() async {
      await t.tap(find.byKey(const ValueKey('progress-how')));
      await _settle(t);
      expect(find.byKey(const ValueKey('progress-how-sheet')), findsOneWidget);
    }

    await open();
    await t.tapAt(const Offset(195, 20));
    await _settle(t);
    expect(find.byKey(const ValueKey('progress-how-sheet')), findsNothing);
    await open();
    await t.drag(find.byKey(const ValueKey('progress-how-sheet')), const Offset(0, 600));
    await _settle(t);
    expect(find.byKey(const ValueKey('progress-how-sheet')), findsNothing);
    await open();
    await t.binding.handlePopRoute();
    await _settle(t);
    expect(find.byKey(const ValueKey('progress-how-sheet')), findsNothing);
  });

  for (final (w, scale) in [(360.0, 1.0), (360.0, 1.3), (390.0, 1.3)]) {
    testWidgets('fits at $w wide with ${scale}x text (no overflow)', (t) async {
      await practise(t);
      EconomyMirror.instance.uid = 'u1';
      EconomyMirror.instance.coins = 123456;
      await _mount(t, w: w, h: 1600, scale: scale, shell: true);
      expect(t.takeException(), isNull);
    });
  }
}
