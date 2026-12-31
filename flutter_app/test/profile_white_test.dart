// Clean white Profile rebuild: verifies white background, no video, no Recent
// Activity / Progress / Connect, working controls + persistence, 360px x1.3 fit,
// and captures top/middle/bottom screenshots when NWSB_PROFILE_SHOTS is set.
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
import 'package:nowssb/shell/nav_shell.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/home_render.dart';

const _g = '/usr/share/fonts/truetype/sand-box/google';
const _faces = {
  '$_g/DM Sans/DMSans-VariableFont_opsz,wght.ttf': ['SF Pro Display', 'Roboto'],
  '$_g/Roboto Mono/RobotoMono-VariableFont_wght.ttf': ['Roboto Mono'],
};

Future<void> _saveShot(WidgetTester t, GlobalKey key, String path) async {
  await t.runAsync(() async {
    final ro = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final img = await ro.toImage(pixelRatio: 3);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    final f = File(path);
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
    SharedPreferences.setMockInitialValues({'nwsb_terms_hub': '1'});
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
    await Settings.instance.load();
    await Settings.instance.setSleepTimer('Off');
  });

  testWidgets(
    'white background, zero video, no Recent Activity/Progress/Connect',
    (t) async {
      t.view.physicalSize = const Size(390 * 3, 4000 * 3);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);

      await t.pumpWidget(
        MaterialApp(
          home: NavScope(go: (_) {}, child: const ProfileScreen()),
        ),
      );
      await t.pump(const Duration(milliseconds: 500));

      final scaffold = t.widget<Scaffold>(
        find.byKey(const ValueKey('profile-white-scaffold')),
      );
      expect(scaffold.backgroundColor, const Color(0xFFFFFFFF));
      expect(find.byType(NwsbVideo), findsNothing);
      expect(VideoPool.instance.leaseCount, 0);

      // Removed sections must be completely gone.
      expect(find.text('Recent Activity'), findsNothing);
      expect(find.text('Coins, sales, and referrals show up here.'), findsNothing);
      expect(find.text('Your Progress'), findsNothing);
      expect(find.text('Progress'), findsNothing);
      expect(find.text('NowssB Connect'), findsNothing);
      expect(find.text('Connect'), findsNothing);

      // Kept sections present.
      expect(find.text('Profile'), findsOneWidget);
      expect(find.text('Your practice mind'), findsOneWidget);
      expect(find.text('Focus today'), findsOneWidget);
      expect(find.byKey(const ValueKey('profile-week-tracker')), findsOneWidget);
      expect(find.text('Quick Access'), findsOneWidget);
      expect(find.text('NowssB Earn'), findsOneWidget);
      expect(find.text('Shop & Orders'), findsOneWidget);
      expect(find.text('Preferences'), findsOneWidget);
      expect(find.text('Account'), findsOneWidget);
      expect(find.text('Sign Out'), findsOneWidget);

      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(minutes: 1));
    },
  );

  testWidgets('all interactive controls work and persist', (t) async {
    t.view.physicalSize = const Size(390 * 3, 4000 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);

    int? navTab;
    await t.pumpWidget(
      MaterialApp(
        home: NavScope(
          go: (i) => navTab = i,
          child: const ProfileScreen(),
        ),
      ),
    );
    await t.pump(const Duration(milliseconds: 500));

    // 1. Edit name persists to SharedPreferences.
    await t.tap(find.text('Edit name'));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byType(TextField), findsOneWidget);
    await t.enterText(find.byType(TextField), 'Ribon');
    await t.tap(find.text('Save'));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Ribon'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('nowssb_name'), 'Ribon');

    // 2. Photo chooser opens and closes cleanly.
    await t.tap(find.byKey(const ValueKey('profile-avatar-btn')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('Choose from gallery'), findsOneWidget);
    expect(find.text('Take a photo'), findsOneWidget);
    expect(find.text('Choose an avatar'), findsOneWidget);
    Navigator.of(t.element(find.text('Profile photo'))).pop();
    await t.pump(const Duration(milliseconds: 300));

    // 3. Sound Feedback toggle persists.
    expect(prefs.getString('nowssb_sound'), isNot('off'));
    await t.tap(find.byType(ToggleSwitch));
    await t.pump(const Duration(milliseconds: 300));
    expect(prefs.getString('nowssb_sound'), 'off');

    // 4. Practice Duration + / - steps and persists to Settings.
    expect(find.text('No limit'), findsOneWidget);
    await t.tap(find.byIcon(Icons.add_rounded));
    await t.pump(const Duration(milliseconds: 200));
    expect(find.text('15 min'), findsOneWidget);
    expect(Settings.instance.sleepTimer, '15 Min');
    await t.tap(find.byIcon(Icons.remove_rounded));
    await t.pump(const Duration(milliseconds: 200));
    expect(find.text('No limit'), findsOneWidget);
    expect(Settings.instance.sleepTimer, 'Off');

    // 5. Quick Access: Practice switches tab to 1.
    await t.tap(find.text('Practice'));
    await t.pump(const Duration(milliseconds: 200));
    expect(navTab, 1);

    // 6. Quick Access: Saved tile is present and tappable.
    expect(find.text('Saved'), findsOneWidget);

    // 7. Quick Access: Settings is present and the removed Inbox is gone.
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Inbox'), findsNothing);
    expect(find.byTooltip('Inbox'), findsNothing);

    // 8. Daily Reminder opens the reminder cards and closes cleanly.
    await t.tap(find.text('07:00'));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Reminders'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('reminder-back')));
    await t.pump(const Duration(milliseconds: 300));

    // 9. Shop & Account controls are present.
    expect(find.text('Cart'), findsOneWidget);
    expect(find.text('Wishlist'), findsOneWidget);
    expect(find.text('Orders'), findsOneWidget);
    expect(find.text('Upgrade'), findsOneWidget);

    // 10. Sign Out dialog opens and closes cleanly on Stay signed in.
    await t.tap(find.text('Sign Out'));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Sign out?'), findsOneWidget);
    await t.tap(find.text('Stay signed in'));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Sign out?'), findsNothing);

    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(minutes: 1));
  });

  testWidgets('no overflow at 360px with 1.3x text scale', (t) async {
    if (!haveFonts) return markTestSkipped('Profile fonts not installed');
    t.view.physicalSize = const Size(360 * 3, 4000 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);

    final errors = <String>[];
    final prev = FlutterError.onError;
    FlutterError.onError = (d) {
      if (d.exception is TestFailure) { prev?.call(d); return; }
      errors.add(d.exceptionAsString());
    };
    addTearDown(() => FlutterError.onError = prev);

    await t.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(360, 4000),
            textScaler: TextScaler.linear(1.3),
          ),
          child: NavScope(go: (_) {}, child: const ProfileScreen()),
        ),
      ),
    );
    await t.pump(const Duration(milliseconds: 500));
    FlutterError.onError = prev;

    expect(errors.where((e) => e.contains('overflowed')), isEmpty);

    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(minutes: 1));
  });

  testWidgets('captures white Profile top, middle, and bottom screenshots',
      (t) async {
    final outDir = Platform.environment['NWSB_PROFILE_SHOTS'];
    if (outDir == null || outDir.isEmpty) return;

    t.view.physicalSize = const Size(390 * 3, 844 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);

    final key = GlobalKey();
    await t.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: MediaQuery(
          data: const MediaQueryData(size: Size(390, 844)),
          child: RepaintBoundary(
            key: key,
            child: NavScope(go: (_) {}, child: const ProfileScreen()),
          ),
        ),
      ),
    );
    await t.pump(const Duration(milliseconds: 200));
    await t.pump(const Duration(milliseconds: 200));
    await t.pump(const Duration(milliseconds: 800));
    await t.pump(const Duration(milliseconds: 800));

    // Top screenshot
    await _saveShot(t, key, '$outDir/01_profile_top.png');

    // Middle screenshot
    final list = find.byType(Scrollable).first;
    final state = t.state<ScrollableState>(list);
    final max = state.position.maxScrollExtent;
    state.position.jumpTo(max * 0.48);
    await t.pump(const Duration(milliseconds: 300));
    await _saveShot(t, key, '$outDir/02_profile_middle.png');

    // Bottom screenshot (shows Preferences, Account, and Sign Out)
    state.position.jumpTo(max * 0.90);
    await t.pump(const Duration(milliseconds: 300));
    await _saveShot(t, key, '$outDir/03_profile_bottom.png');

    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(minutes: 1));
  });
}
