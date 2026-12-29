// Grove ↔ Classic must restyle every main screen on the next frame, both
// ways, without leaving the page or waiting for a later rebuild.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/cart_bag.dart';
import 'package:nowssb/data/content.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/themes_page.dart';
import 'package:nowssb/screens/ultra/ultra_library.dart';
import 'package:nowssb/shell/nav_shell.dart';
import 'package:nowssb/theme/grove.dart';
import 'package:nowssb/widgets/unique_orb.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/fonts_settle.dart';
import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';

Object? _real(Object? e) =>
    e != null && '$e'.contains('nowssb-logo-mark') ? null : e;

Future<void> _pump(WidgetTester t, Widget page,
    {double w = 390, double h = 844}) async {
  t.view.physicalSize = Size(w, h);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(fontFamily: 'DM Sans'),
    home: page,
  ));
  for (var i = 0; i < 8; i++) {
    await t.pump(const Duration(milliseconds: 120));
  }
}

Future<void> _openTab(WidgetTester t, String tab) async {
  await t.tap(find.text(tab).last, warnIfMissed: false);
  for (var i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 120));
  }
}

void _expectGroveShell() {
  expect(find.byKey(const ValueKey('sculpt-hello-fit')), findsOneWidget);
  expect(find.byType(GrovePlant), findsWidgets);
  final nav = find.byKey(const ValueKey('ultra-nav'));
  expect(nav, findsOneWidget);
  expect(find.descendant(of: nav, matching: find.byType(UniqueOrb)), findsNothing);
}

void _expectClassicShell() {
  expect(find.byKey(const ValueKey('sculpt-hello-fit')), findsNothing);
  final nav = find.byKey(const ValueKey('ultra-nav'));
  expect(nav, findsOneWidget);
  expect(find.descendant(of: nav, matching: find.byType(UniqueOrb)), findsWidgets);
}

void _expectGroveLibrary() {
  expect(find.byType(SculptTreeBackdrop), findsOneWidget);
  expect(find.byKey(const ValueKey('library-bg-orb-silver')), findsNothing);
  expect(find.byType(GrovePlant), findsWidgets);
}

void _expectClassicLibrary() {
  expect(find.byType(SculptTreeBackdrop), findsNothing);
  expect(find.byKey(const ValueKey('library-bg-orb-silver')), findsOneWidget);
}

void _expectGrovePractice() {
  expect(find.byKey(const ValueKey('practice-sculpt-plant')), findsWidgets);
}

void _expectClassicPractice() {
  expect(find.byKey(const ValueKey('practice-sculpt-plant')), findsNothing);
}

void _expectGroveStore() {
  expect(find.byType(SculptStoreCard), findsWidgets);
}

void _expectClassicStore() {
  expect(find.byType(SculptStoreCard), findsNothing);
}

void _expectGroveProfile() {
  expect(find.byType(SculptRowCard), findsWidgets);
}

void _expectClassicProfile() {
  expect(find.byType(SculptRowCard), findsNothing);
}

/// A const leaf that reads the global theme getter and never listens.
class _ThemeProbe extends StatelessWidget {
  const _ThemeProbe();

  @override
  Widget build(BuildContext context) {
    return Text(groveOn ? 'theme-grove' : 'theme-classic');
  }
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await setUpHomeRender();
    await setUpOfflineGoogleFonts();
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
    SharedPreferences.setMockInitialValues({});
    await ContentStore.instance.start();
    final prev = FlutterError.onError;
    FlutterError.onError = (d) {
      if ('${d.exception}'.contains('nowssb-logo-mark')) return;
      prev?.call(d);
    };
  });

  testWidgets('const groveOn reader switches on the next frame', (t) async {
    SharedPreferences.setMockInitialValues({});
    await Settings.instance.load();
    await Settings.instance.setTopPicksSkin(true);
    await _pump(t, const _ThemeProbe());
    expect(find.text('theme-grove'), findsOneWidget);

    await Settings.instance.setTopPicksSkin(false);
    await t.pump();
    expect(find.text('theme-classic'), findsOneWidget);
    expect(find.text('theme-grove'), findsNothing);

    await Settings.instance.setTopPicksSkin(true);
    await t.pump();
    expect(find.text('theme-grove'), findsOneWidget);
    expect(find.text('theme-classic'), findsNothing);
    await letFontsLand(t);
  });

  test('saved Classic survives reload and is not replaced by the Grove default',
      () async {
    SharedPreferences.setMockInitialValues({'nwsb_top_picks_skin': true});
    await Settings.instance.load();
    expect(Settings.instance.topPicksSkin, isTrue);
    await Settings.instance.setTopPicksSkin(false);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('nwsb_top_picks_skin'), isFalse);
    await Settings.instance.load();
    expect(Settings.instance.topPicksSkin, isFalse);

    await Settings.instance.setTopPicksSkin(true);
    expect(prefs.getBool('nwsb_top_picks_skin'), isTrue);
    await Settings.instance.load();
    expect(Settings.instance.topPicksSkin, isTrue);
  });

  test('a load that overlaps a theme tap keeps the tap', () async {
    SharedPreferences.setMockInitialValues({'nwsb_top_picks_skin': true});
    await Settings.instance.load();
    expect(Settings.instance.topPicksSkin, isTrue);
    final loading = Settings.instance.load();
    await Settings.instance.setTopPicksSkin(false);
    await loading;
    expect(Settings.instance.topPicksSkin, isFalse);
    await Settings.instance.load();
    expect(Settings.instance.topPicksSkin, isFalse);
  });

  testWidgets('Themes page tap restyles Home, nav and every tab both ways',
      (t) async {
    SharedPreferences.setMockInitialValues({'nwsb_first_setup_done': true});
    await Settings.instance.load();
    await Settings.instance.setTopPicksSkin(true);
    await CartBag.instance.load();
    await _pump(t, const NavShell());
    expect(_real(t.takeException()), isNull);
    _expectGroveShell();

    await _openTab(t, 'Practice');
    _expectGrovePractice();
    await _openTab(t, 'Library');
    _expectGroveLibrary();
    await _openTab(t, 'Store');
    _expectGroveStore();
    await _openTab(t, 'Profile');
    _expectGroveProfile();
    await _openTab(t, 'Home');
    _expectGroveShell();

    await Settings.instance.setTopPicksSkin(false);
    await t.pump();
    await t.pump(const Duration(milliseconds: 50));

    _expectClassicShell();
    await _openTab(t, 'Practice');
    _expectClassicPractice();
    await _openTab(t, 'Library');
    _expectClassicLibrary();
    await _openTab(t, 'Store');
    _expectClassicStore();
    await _openTab(t, 'Profile');
    _expectClassicProfile();
    await _openTab(t, 'Home');
    _expectClassicShell();
    expect(_real(t.takeException()), isNull);

    await Settings.instance.setTopPicksSkin(true);
    await t.pump();
    await t.pump(const Duration(milliseconds: 50));

    _expectGroveShell();
    await _openTab(t, 'Practice');
    _expectGrovePractice();
    await _openTab(t, 'Library');
    _expectGroveLibrary();
    await _openTab(t, 'Store');
    _expectGroveStore();
    await _openTab(t, 'Profile');
    _expectGroveProfile();
    await letFontsLand(t);
    expect(_real(t.takeException()), isNull);
  });

  testWidgets('picking Classic on the Themes page updates the shell underneath',
      (t) async {
    SharedPreferences.setMockInitialValues({'nwsb_first_setup_done': true});
    await Settings.instance.load();
    await Settings.instance.setTopPicksSkin(true);
    await CartBag.instance.load();
    await _pump(t, const NavShell());
    _expectGroveShell();

    final nav = t.state<NavigatorState>(find.byType(Navigator).first);
    nav.push(MaterialPageRoute<void>(builder: (_) => const ThemesPage()));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.byKey(const ValueKey('theme-simple')));
    await t.pump();
    expect(Settings.instance.topPicksSkin, isFalse);

    nav.pop();
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    _expectClassicShell();

    nav.push(MaterialPageRoute<void>(builder: (_) => const ThemesPage()));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.byKey(const ValueKey('theme-top_picks')));
    await t.pump();
    expect(Settings.instance.topPicksSkin, isTrue);
    nav.pop();
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    _expectGroveShell();
    await letFontsLand(t);
    expect(_real(t.takeException()), isNull);
  });

  testWidgets('a pushed Library page switches with the theme both ways',
      (t) async {
    SharedPreferences.setMockInitialValues({'nwsb_first_setup_done': true});
    await Settings.instance.load();
    await Settings.instance.setTopPicksSkin(true);
    await _pump(t, const UltraLibrary(embedded: false));
    _expectGroveLibrary();

    await Settings.instance.setTopPicksSkin(false);
    await t.pump();
    await t.pump(const Duration(milliseconds: 50));
    _expectClassicLibrary();

    await Settings.instance.setTopPicksSkin(true);
    await t.pump();
    await t.pump(const Duration(milliseconds: 50));
    _expectGroveLibrary();
    await letFontsLand(t);
    expect(_real(t.takeException()), isNull);
  });
}
