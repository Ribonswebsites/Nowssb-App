// Normal-home Profile reel UI (Dg_zn6wgHAV): verifies sage-gray neumorphic
// layout, zero NwsbVideo, interactive focus sweep + breathe + ambience + coral
// toggle, Dark/Zen Plus Profile untouched, 360px x 1.3x text scale with zero
// overflow, and captures verification screenshots when NWSB_PROFILE_REEL_SHOTS=1.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/settings.dart';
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

const _shotsDir = '/workspace/team-plan/shots/normal_profile_reel';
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
    });
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
    await Settings.instance.load();
    await Settings.instance.setFashionHome(false);
    await Settings.instance.setSleepTimer('Off');
  });

  testWidgets(
    'Normal-home Profile renders reel UI cleanly with zero NwsbVideo and interactive focus/breathe/toggle',
    (t) async {
      t.view.physicalSize = const Size(390 * 3, 844 * 3);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);

      final shotKey = GlobalKey();
      await t.pumpWidget(
        RepaintBoundary(
          key: shotKey,
          child: NormalStoreHost(
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              home: NavScope(go: (_) {}, child: const ProfileScreen()),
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
      expect(find.byKey(const ValueKey('normal-profile-hero-card')), findsOneWidget);
      expect(find.byKey(const ValueKey('normal-profile-focus-capsule')), findsOneWidget);
      expect(find.byKey(const ValueKey('normal-profile-ambience-pill')), findsOneWidget);
      expect(find.byKey(const ValueKey('normal-profile-breathe-pill')), findsOneWidget);
      expect(find.byKey(const ValueKey('normal-profile-reminder-squircle')), findsOneWidget);
      expect(find.byKey(const ValueKey('normal-profile-streak-squircle')), findsOneWidget);
      expect(find.text('Ribon'), findsOneWidget);
      expect(find.text('start focus'), findsOneWidget);
      expect(find.text('Breathe'), findsOneWidget);
      expect(find.text('day streak'), findsOneWidget);

      await _saveShot(t, shotKey, '01_profile_top.png');

      // Tap focus capsule -> liquid coral fill & active focusing state
      await t.tap(find.byKey(const ValueKey('normal-profile-focus-toggle')));
      await t.pump();
      await t.pump(const Duration(milliseconds: 600));
      expect(find.text('focusing · deep practice'), findsOneWidget);

      await _saveShot(t, shotKey, '02_profile_focus_active.png');

      // Scroll down to below-the-fold real Profile sections
      await t.drag(
        find.byKey(const ValueKey('normal-profile-reel-scroll')),
        const Offset(0, -680),
      );
      await t.pump(const Duration(milliseconds: 400));

      expect(find.byKey(const ValueKey('normal-profile-week-card')), findsOneWidget);
      expect(find.byKey(const ValueKey('normal-profile-prefs-card')), findsOneWidget);
      expect(find.text('Saved Words'), findsOneWidget);
      expect(find.text('NowssB Earn'), findsOneWidget);
      expect(find.text('Cart & Orders'), findsOneWidget);
      expect(find.text('NowssB Plus'), findsOneWidget);
      await _saveShot(t, shotKey, '03_profile_scrolled.png');

      await t.drag(
        find.byKey(const ValueKey('normal-profile-reel-scroll')),
        const Offset(0, -320),
      );
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text('Sign Out'), findsOneWidget);

      // Cleanly dispose animations & timers
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(milliseconds: 100));
    },
  );

  testWidgets(
    'Dark/Zen Plus home (fashionHome == true) keeps existing ProfileScreen untouched',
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
      await _saveShot(t, shotKey, '04_profile_360_1.3x.png');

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
