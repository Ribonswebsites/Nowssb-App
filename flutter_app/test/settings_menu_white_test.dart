// Settings and the hamburger menu on a clean white background with no
// background video, and the Quick access shortcuts that went nowhere stay
// removed (Ribon, Dec 18).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/media/nwsb_video.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/app_settings.dart';
import 'package:nowssb/screens/fashion_plus.dart';
import 'package:nowssb/screens/notifications_settings.dart';
import 'package:nowssb/screens/player_settings.dart';
import 'package:nowssb/screens/quick_access.dart';
import 'package:nowssb/features/notifications/notif_preferences_screen.dart';
import 'package:nowssb/widgets/home_menu_drawer.dart';
import 'package:nowssb/widgets/glass_list_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/home_render.dart';
import 'support/shot_dir.dart';

final _out = shotDir('settings_menu_white');
final _key = GlobalKey();

Future<void> _shot(WidgetTester t, String name) async {
  await t.pump(const Duration(milliseconds: 80));
  final ro = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await ro.toImage(pixelRatio: 2);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    final dir = Directory(_out)..createSync(recursive: true);
    File('${dir.path}/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Future<void> _pump(WidgetTester t, Widget page,
    {Size size = const Size(390, 844), double textScale = 1}) async {
  t.view.physicalSize = Size(size.width * 2, size.height * 2);
  t.view.devicePixelRatio = 2;
  addTearDown(t.view.reset);
  await t.pumpWidget(RepaintBoundary(
    key: _key,
    child: MediaQuery(
      data: MediaQueryData(
          size: size,
          disableAnimations: true,
          textScaler: TextScaler.linear(textScale)),
      child: MaterialApp(
        theme: ThemeData(fontFamily: 'DM Sans'),
        debugShowCheckedModeBanner: false,
        home: page,
      ),
    ),
  ));
  await t.pump();
  await t.pump(const Duration(milliseconds: 300));
}

void _expectWhiteNoVideo(WidgetTester t) {
  expect(find.byType(NwsbVideo), findsNothing, reason: 'no background video');
  final scaffold = t.widget<Scaffold>(find.byType(Scaffold).first);
  expect(scaffold.backgroundColor, Colors.white);
}

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await setUpHomeRender();
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('Settings is white with no video, all three tabs', (t) async {
    await _pump(t, const AppSettingsScreen());
    _expectWhiteNoVideo(t);
    expect(find.text('Player Settings'), findsWidgets);
    await _shot(t, 'settings-look-and-sound');
    await t.tap(find.text('This phone'));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Keep Screen Awake'), findsWidgets);
    await _shot(t, 'settings-this-phone');
    await t.tap(find.text('Account'));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Sign Out'), findsWidgets);
    await _shot(t, 'settings-account');
    await t.pump(const Duration(seconds: 6));
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 3));
  });

  testWidgets('Settings picker sheet is light and closes on outside tap', (t) async {
    await _pump(t, const AppSettingsScreen());
    await t.drag(find.byType(CustomScrollView).first, const Offset(0, -400));
    await t.pump(const Duration(milliseconds: 400));
    await t.tap(find.text('Home').first);
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const ValueKey('settings-choice-sheet')), findsOneWidget);
    await _shot(t, 'settings-home-picker');
    await t.tapAt(const Offset(195, 20));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const ValueKey('settings-choice-sheet')), findsNothing);
    await t.pump(const Duration(seconds: 6));
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 3));
  });

  testWidgets('Hamburger menu is white with no video', (t) async {
    await _pump(
        t,
        Builder(
            builder: (c) => Scaffold(
                  backgroundColor: Colors.white,
                  body: Center(
                      child: TextButton(
                          onPressed: () => showHomeMenuDrawer(c, goTab: (_) {}),
                          child: const Text('open'))),
                )));
    await t.tap(find.text('open'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(find.byType(HomeMenuDrawer), findsOneWidget);
    expect(find.byType(NwsbVideo), findsNothing, reason: 'no background video');
    final m = t.widget<Material>(find
        .descendant(of: find.byType(HomeMenuDrawer), matching: find.byType(Material))
        .first);
    expect(m.color, Colors.white);
    expect(find.textContaining('Your Menu'), findsOneWidget);
    await _shot(t, 'hamburger-menu');
    await t.drag(find.byType(ListView).first, const Offset(0, -600));
    await t.pump(const Duration(milliseconds: 400));
    await _shot(t, 'hamburger-menu-scrolled');
    await t.pump(const Duration(seconds: 6));
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 3));
  });

  for (final (name, page) in <(String, Widget)>[  
    ('notifications', const NotificationsSettingsPage()),
    ('notification-preferences', const NotifPreferencesScreen()),
    ('player-settings', const PlayerSettingsScreen()),
    ('quick-access', const QuickAccessScreen()),
  ]) {
    testWidgets('$name settings page is white with no video', (t) async {
      await _pump(t, page);
      if (name == 'quick-access') {
        // The only video left is the TV preview of the nav bar itself.
        for (final v in t.widgetList<NwsbVideo>(find.byType(NwsbVideo))) {
          expect(v.asset, contains('tv-screen'));
        }
        expect(t.widget<Scaffold>(find.byType(Scaffold).first).backgroundColor, Colors.white);
      } else if (name == 'notifications' || name == 'notification-preferences') {
        expect(find.byType(NwsbVideo), findsNothing, reason: 'no background video');
        expect(t.widget<Scaffold>(find.byType(Scaffold).first).backgroundColor,
            const Color(0xFF070709));
        expect(find.text('Reminder'), findsWidgets);
      } else {
        _expectWhiteNoVideo(t);
      }
      await _shot(t, name);
      await t.pump(const Duration(seconds: 6));
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 3));
    });

    testWidgets('$name fits at 360 wide and 1.3x text', (t) async {
      await _pump(t, page, size: const Size(360, 800), textScale: 1.3);
      expect(t.takeException(), isNull);
      await _shot(t, '$name-360-1.3x');
      await t.pump(const Duration(seconds: 6));
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 3));
    });
  }

  testWidgets('Settings and menu fit at 360 wide and 1.3x text', (t) async {
    await _pump(t, const AppSettingsScreen(), size: const Size(360, 800), textScale: 1.3);
    expect(t.takeException(), isNull);
    await _shot(t, 'settings-360-1.3x');
    await t.pump(const Duration(seconds: 6));
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 3));
  });

  test('Quick access no longer offers shortcuts that went nowhere', () {
    final ids = quickAccessFeatures.map((f) => f['id']).toSet();
    for (final dead in ['wordscience', 'search', 'chat', 'ai', 'streak', 'everything']) {
      expect(ids, isNot(contains(dead)));
    }
    expect(ids, containsAll(['practice', 'library', 'store', 'profile', 'settings']));
  });

  test('saved bars drop the dead shortcuts', () async {
    SharedPreferences.setMockInitialValues({
      'nwsb_nav_slots': ['connect', 'chat', 'streak', 'store', 'ai'],
    });
    await Settings.instance.load();
    expect(Settings.instance.navSlots, isNot(contains('chat')));
    expect(Settings.instance.navSlots, isNot(contains('streak')));
    expect(Settings.instance.navSlots, isNot(contains('ai')));
  });

  testWidgets('Zen Plus page shell', (t) async {
    // Zen Plus went back to its previous dark glass look on solid black,
    // still with no background video (Ribon, Dec 18).
    await _pump(t, const FashionPlusScreen(mode: FashionPlusMode.background));
    expect(find.byType(NwsbVideo), findsNothing, reason: 'no background video');
    final scaffold = t.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, isNot(Colors.white));
    expect(find.byType(SettingsLightScope), findsNothing,
        reason: 'no white/sage Settings look on Zen Plus');
    await _shot(t, 'zen-plus-background');
    await t.pump(const Duration(seconds: 6));
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 3));
  });
}
