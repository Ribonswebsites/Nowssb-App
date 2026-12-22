// Normal-home Profile reel UI: verifies sage-gray neumorphic layout, zero
// NwsbVideo, 100% real NowssB controls (Current word, today's practice dial,
// Start Practice + Store, persisted audio volume slider, Your Words mastery,
// Daily Reminder toggle, Day Streak), zero non-NowssB placeholders, Dark/Zen
// Plus Profile untouched, 360px x 1.3x text scale with zero overflow, and
// captures verification screenshots when NWSB_PROFILE_REEL_SHOTS=1.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/content.dart';
import 'package:nowssb/data/practice_progress.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/features/notifications/notif_categories.dart';
import 'package:nowssb/features/notifications/notif_prefs.dart';
import 'package:nowssb/media/nwsb_video.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/profile.dart';
import 'package:nowssb/screens/profile_normal/normal_profile_neu.dart';
import 'package:nowssb/screens/profile_normal/normal_profile_reel.dart';
import 'package:nowssb/screens/store/normal_store/normal_store_theme.dart';
import 'package:nowssb/shell/nav_shell.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/home_render.dart';

const _g = '/usr/share/fonts/truetype/sand-box/google';
const _faces = {
  '$_g/DM Sans/DMSans-VariableFont_opsz,wght.ttf': ['SF Pro Display', 'Roboto'],
  '$_g/Roboto Mono/RobotoMono-VariableFont_wght.ttf': ['Roboto Mono'],
};

const _shotsDir = '/workspace/team-plan/shots/normal_profile_real';
final _capture = Platform.environment['NWSB_PROFILE_REEL_SHOTS'] == '1';

Future<void> _saveShot(WidgetTester t, GlobalKey key, String filename) async {
  if (!_capture) return;
  await t.runAsync(() async {
    final ro = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final img = await ro.toImage(pixelRatio: 3);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    final f = File('$_shotsDir/$filename');
    f.parent.createSync(recursive: true);
    f.writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

void main() {
  final haveFonts = _faces.keys.every((f) => File(f).existsSync());

  setUpAll(() async {
    await setUpHomeRender();
    if (!haveFonts) return;
    for (final e in _faces.entries) {
      final b = ByteData.sublistView(File(e.key).readAsBytesSync());
      for (final f in e.value) {
        await (FontLoader(f)..addFont(Future.value(b))).load();
      }
    }
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'nwsb_terms_hub': '1',
      'nowssb_name': 'Ribon',
      'nowssb_sound': 'on',
      'nowssb_reminder': '07:00',
      'nwsb_practice_volume': 0.80,
    });
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
    await Settings.instance.load();
    await Settings.instance.setFashionHome(false);
    await Settings.instance.setSleepTimer('Off');
    await Settings.instance.setPracticeVolume(0.80);
    await NotifPrefs.instance.load(fresh: true);
    await NotifPrefs.instance.setOn(NotifCategories.wordOfDay, true);
    PracticeProgress.instance.debugSetSessionsForTest({});
  });

  testWidgets(
    'Normal-home Profile renders real NowssB controls with zero placeholders and working interactions',
    (t) async {
      t.view.physicalSize = const Size(390 * 3, 844 * 3);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);

      final navigatedTabs = <int>[];
      final shotKey = GlobalKey();
      await t.pumpWidget(
        RepaintBoundary(
          key: shotKey,
          child: NormalStoreHost(
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              home: NavScope(
                go: navigatedTabs.add,
                child: const ProfileScreen(),
              ),
            ),
          ),
        ),
      );
      await t.pump(const Duration(milliseconds: 300));
      await t.pump(const Duration(milliseconds: 600));

      // Reel scaffold & zero background video
      final scaffold = t.widget<Scaffold>(
        find.byKey(const ValueKey('normal-profile-reel-scaffold')),
      );
      expect(scaffold.backgroundColor, kNeuBg);
      expect(find.byType(NwsbVideo), findsNothing);

      // All real NowssB widgets present
      expect(find.byKey(const ValueKey('normal-profile-hero-card')), findsOneWidget);
      expect(find.byKey(const ValueKey('normal-profile-current-word-well')), findsOneWidget);
      expect(find.byKey(const ValueKey('normal-profile-practice-capsule')), findsOneWidget);
      expect(find.byKey(const ValueKey('normal-profile-volume-pill')), findsOneWidget);
      expect(find.byKey(const ValueKey('normal-profile-mastery-pill')), findsOneWidget);
      expect(find.byKey(const ValueKey('normal-profile-reminder-card')), findsOneWidget);
      expect(find.byKey(const ValueKey('normal-profile-streak-card')), findsOneWidget);

      expect(find.text('Ribon'), findsOneWidget);
      expect(find.text('Current word'), findsOneWidget);
      expect(find.text('words today'), findsOneWidget);
      expect(find.text('Start Practice'), findsOneWidget);
      expect(find.text('80%'), findsOneWidget);
      expect(find.text('audio'), findsOneWidget);
      expect(find.text('Your Words'), findsOneWidget);
      expect(find.text('Reminder'), findsOneWidget);
      expect(find.text('daily 07:00'), findsOneWidget);
      expect(find.text('day streak'), findsOneWidget);

      // Zero non-NowssB reel placeholders anywhere
      expect(find.textContaining('Breathe'), findsNothing);
      expect(find.textContaining('ambience'), findsNothing);
      expect(find.textContaining('start focus'), findsNothing);
      expect(find.textContaining('Current block'), findsNothing);
      expect(find.textContaining('Practice / NowssB'), findsNothing);
      expect(find.textContaining('4 · 7 · 8'), findsNothing);

      await _saveShot(t, shotKey, '01_profile_top.png');

      // Word cycling via peanut control (if library has >1 word)
      if (ContentStore.instance.library.length > 1) {
        final beforeWord = t
            .widget<Text>(find.byKey(const ValueKey('normal-profile-active-word')))
            .data;
        await t.tap(find.byKey(const ValueKey('normal-profile-word-next')));
        await t.pump(const Duration(milliseconds: 100));
        final afterWord = t
            .widget<Text>(find.byKey(const ValueKey('normal-profile-active-word')))
            .data;
        expect(afterWord, isNot(equals(beforeWord)));
      }

      // '+' button opens Word Store (tab 3)
      await t.tap(find.byKey(const ValueKey('normal-profile-open-store')));
      await t.pump(const Duration(milliseconds: 100));
      expect(navigatedTabs, contains(3));

      // Tapping audio slider updates & persists Settings.instance.practiceVolume
      final sliderRect = t.getRect(
        find.byKey(const ValueKey('normal-profile-volume-slider')),
      );
      await t.tapAt(Offset(sliderRect.center.dx, sliderRect.top + sliderRect.height * 0.65));
      await t.pump(const Duration(milliseconds: 150));
      expect(Settings.instance.practiceVolume, lessThan(0.55));

      // Tapping Reminder switch updates & persists NotifPrefs
      expect(NotifPrefs.instance.isOn(NotifCategories.wordOfDay), isTrue);
      await t.tap(find.byKey(const ValueKey('normal-profile-reminder-switch')));
      await t.pump(const Duration(milliseconds: 250));
      expect(NotifPrefs.instance.isOn(NotifCategories.wordOfDay), isFalse);

      // Scroll down to below-the-fold real Profile sections
      await t.drag(
        find.byKey(const ValueKey('normal-profile-reel-scroll')),
        const Offset(0, -720),
      );
      await t.pump(const Duration(milliseconds: 400));

      expect(find.byKey(const ValueKey('normal-profile-week-card')), findsOneWidget);
      expect(find.byKey(const ValueKey('normal-profile-prefs-card')), findsOneWidget);
      expect(find.text('Saved Words'), findsOneWidget);
      expect(find.text('NowssB Earn'), findsOneWidget);
      expect(find.text('Cart & Orders'), findsOneWidget);
      expect(find.text('NowssB Plus'), findsOneWidget);

      await t.drag(
        find.byKey(const ValueKey('normal-profile-reel-scroll')),
        const Offset(0, -360),
      );
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text('Sign Out'), findsOneWidget);
      await _saveShot(t, shotKey, '02_profile_scrolled.png');

      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(milliseconds: 100));
    },
  );

  testWidgets(
    'Dark / Zen Plus Profile is untouched when fashionHome is true',
    (t) async {
      await Settings.instance.setFashionHome(true);
      t.view.physicalSize = const Size(390 * 3, 844 * 3);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);

      await t.pumpWidget(
        NormalStoreHost(
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            home: NavScope(go: (_) {}, child: const ProfileScreen()),
          ),
        ),
      );
      await t.pump(const Duration(milliseconds: 600));

      expect(find.byKey(const ValueKey('profile-white-scaffold')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('normal-profile-reel-scaffold')),
        findsNothing,
      );

      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(milliseconds: 100));
    },
  );

  testWidgets(
    'Normal-home Profile fits 360px width at 1.3x text scale with zero overflow',
    (t) async {
      t.view.physicalSize = const Size(360 * 3, 780 * 3);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);

      final shotKey = GlobalKey();
      await t.pumpWidget(
        RepaintBoundary(
          key: shotKey,
          child: NormalProfileScope(
            active: true,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: const TextScaler.linear(1.3),
                ),
                child: child!,
              ),
              home: NavScope(go: (_) {}, child: const ProfileScreen()),
            ),
          ),
        ),
      );
      await t.pump(const Duration(milliseconds: 300));
      await t.pump(const Duration(milliseconds: 600));

      expect(t.takeException(), isNull);
      await _saveShot(t, shotKey, '03_profile_360_1.3x.png');

      await t.drag(
        find.byKey(const ValueKey('normal-profile-reel-scroll')),
        const Offset(0, -600),
      );
      await t.pump(const Duration(milliseconds: 300));
      expect(t.takeException(), isNull);

      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(milliseconds: 100));
    },
  );
}
