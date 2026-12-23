// My progress as the CliniQ profile screen (Ribon, Nov 30): the person cut
// out on the hero (a neutral portrait by default), streak chip, name, Details
// pill and three round buttons, three real stats, Select Date with this
// week's days, a tick ruler of when you practised, Start practice. No fake
// numbers, sheets close on an outside tap / swipe / back, nothing is cut
// off at 360 wide with 1.3x text.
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
import 'package:nowssb/screens/saved_words.dart';
import 'package:nowssb/shell/open_profile.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/offline_google_fonts.dart';
import 'support/test_fonts.dart';

final _tabs = <int>[];
var _profileOpened = 0;

Future<void> _mount(WidgetTester t, {double w = 390, double h = 1400, double scale = 1, bool shell = false, ProgressLook look = ProgressLook.clinic}) async {
  t.view.physicalSize = Size(w, h);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(
    theme: ThemeData(fontFamily: 'DM Sans'),
    builder: (c, child) => MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)), child: child!),
    home: shell
        ? TodayProgressScreen(look: look)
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
    await setUpOfflineGoogleFonts();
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

  testWidgets('new account: default portrait, real zeros, CliniQ parts', (t) async {
    await _mount(t);
    expect(find.byKey(const ValueKey('progress-cutout-default')), findsOneWidget);
    final img = t.widget<Image>(find.byKey(const ValueKey('progress-cutout-default')));
    expect((img.image as AssetImage).assetName, kDefaultAvatarCutAsset);
    expect(_text(t, 'progress-name'), 'Practitioner');
    expect(_text(t, 'progress-status'), contains('0 of 5 done today'));
    expect(_tileText(t, 'progress-streak-chip'), '0');
    expect(_tileText(t, 'progress-stat-streak'), '0 Days Streak');
    expect(_tileText(t, 'progress-stat-words'), '0 Words Learnt');
    expect(_tileText(t, 'progress-stat-coins'), '0 Coins');
    expect(_text(t, 'progress-day-summary'), 'Today \u00b7 no practice yet');
    expect(find.text('Select Date'), findsOneWidget);
    expect(find.text('Select Time'), findsOneWidget);
    expect(find.byKey(const ValueKey('progress-ruler-bar')), findsNothing);
    // Next is off on today's window.
    final next = t.widget<GestureDetector>(find.descendant(of: find.byKey(const ValueKey('progress-days-next')), matching: find.byType(GestureDetector)));
    expect(next.onTap, isNull);
  });

  testWidgets('practice and coins show their real values; days switch', (t) async {
    await practise(t);
    EconomyMirror.instance.uid = 'u1';
    EconomyMirror.instance.coins = 125;
    await _mount(t);
    expect(_tileText(t, 'progress-stat-streak'), '2 Days Streak');
    expect(_tileText(t, 'progress-stat-words'), '3 Words Learnt');
    expect(_tileText(t, 'progress-stat-coins'), '125 Coins Balance');
    expect(_text(t, 'progress-day-summary'), 'Today \u00b7 2 words \u00b7 7 min');
    expect(find.byKey(const ValueKey('progress-ruler-bar')), findsOneWidget);
    final now = DateTime.now();
    final y = DateTime(now.year, now.month, now.day - 1);
    await t.tap(find.byKey(ValueKey('progress-day-${dayKey(y)}')));
    await _settle(t);
    expect(_text(t, 'progress-day-summary'), endsWith('1 word \u00b7 5 min'));
    // Back four days, then forward again.
    await t.tap(find.byKey(const ValueKey('progress-days-prev')));
    await _settle(t);
    expect(find.byKey(ValueKey('progress-day-${dayKey(now)}')), findsNothing);
    await t.tap(find.byKey(const ValueKey('progress-days-next')));
    await _settle(t);
    expect(find.byKey(ValueKey('progress-day-${dayKey(now)}')), findsOneWidget);
  });

  testWidgets('saved name shows in two lines on the hero', (t) async {
    SharedPreferences.setMockInitialValues({'nowssb_name': 'Ribon Patil'});
    await _mount(t);
    await _settle(t);
    expect(_text(t, 'progress-name'), 'Ribon\nPatil');
  });

  testWidgets('a custom photo is cut out; when it cannot be, it fades softly', (t) async {
    final asked = <String?>[];
    PhotoCutout.debugCut = ({String? filePath, String? url}) async {
      asked.add(url);
      return null;
    };
    ProfilePhoto.debugUrl = 'https://nowssb.com/assets/store/nowssb-store-mark.png';
    ProfilePhoto.instance.bind(url: 'https://nowssb.com/assets/store/nowssb-store-mark.png');
    await _mount(t);
    await _settle(t);
    expect(asked, ['https://nowssb.com/assets/store/nowssb-store-mark.png']);
    expect(find.byKey(const ValueKey('progress-cutout-fade')), findsOneWidget);
  });

  testWidgets('each button and stat goes to its page', (t) async {
    await _mount(t);
    await t.tap(find.byKey(const ValueKey('progress-stat-streak')));
    await _settle(t);
    await t.tap(find.byKey(const ValueKey('progress-practice')));
    await _settle(t);
    await t.tap(find.byKey(const ValueKey('progress-listen')));
    await _settle(t);
    expect(_tabs, [1, 1, 2]);
    await t.tap(find.byKey(const ValueKey('progress-tasks')));
    await _settle(t);
    expect(find.byType(DailyTasksPage), findsOneWidget);
    t.state<NavigatorState>(find.byType(Navigator).first).pop();
    await _settle(t);
    await t.tap(find.byKey(const ValueKey('progress-heart')));
    await _settle(t);
    expect(find.byType(SavedWordsScreen), findsOneWidget);
    t.state<NavigatorState>(find.byType(Navigator).first).pop();
    await _settle(t);
    await t.tap(find.byKey(const ValueKey('progress-stat-coins')));
    await _settle(t);
    expect(find.byType(CoinsScreen), findsOneWidget);
  });

  testWidgets('How this page works closes on an outside tap, a swipe and back', (t) async {
    await _mount(t, h: 900, shell: true);
    Future<void> open() async {
      await t.tap(find.byKey(const ValueKey('progress-details')));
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

  testWidgets('glass look: black page, white button, no teal or navy', (t) async {
    await practise(t);
    await _mount(t, shell: true, look: ProgressLook.glass);
    final ctx = t.element(find.byKey(const ValueKey('progress-hero')));
    final p = CqPalette.of(ctx);
    expect(p.look, ProgressLook.glass);
    expect(p.button, Colors.white);
    expect(p.pageBottom, const Color(0xFF000000));
    for (final c in [p.navy, p.teal, p.lit, p.selFg, p.aqua, p.button]) {
      expect(c, isNot(CqPalette.clinic.teal));
      expect(c, isNot(CqPalette.clinic.navy));
      expect(c, isNot(CqPalette.clinic.button));
    }
    // The Details sheet wears the same look.
    await t.tap(find.byKey(const ValueKey('progress-details')));
    await _settle(t);
    expect(CqPalette.of(t.element(find.byKey(const ValueKey('progress-how-sheet')))).look, ProgressLook.glass);
  });

  for (final look in ProgressLook.values) {
    for (final (w, scale) in [(360.0, 1.0), (360.0, 1.3), (390.0, 1.3)]) {
      testWidgets('${look.name}: fits at $w wide with ${scale}x text (no overflow)', (t) async {
        await practise(t);
        EconomyMirror.instance.uid = 'u1';
        EconomyMirror.instance.coins = 123456;
        await _mount(t, w: w, h: 1600, scale: scale, shell: true, look: look);
        expect(t.takeException(), isNull);
      });
    }
  }
}
