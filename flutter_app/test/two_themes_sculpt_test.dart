// Only two themes (Classic and Sculpt), the Setup picker shows the same two,
// and Sculpt draws the Top Picks 3D sage cards across the tabs.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/cart_bag.dart';
import 'package:nowssb/data/content.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/app_settings.dart';
import 'package:nowssb/screens/first_setup.dart';
import 'package:nowssb/screens/themes_page.dart';
import 'package:nowssb/shell/nav_shell.dart';
import 'package:nowssb/theme/grove.dart';
import 'package:nowssb/widgets/unique_orb.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';

/// The repo no longer ships assets/icons/nowssb-logo-mark.png (removed before
/// this change), so that missing-asset error is ignored here.
Object? _real(Object? e) =>
    e != null && '$e'.contains('nowssb-logo-mark') ? null : e;

Future<void> _pump(WidgetTester t, Widget page,
    {double w = 390, double h = 844, double s = 1}) async {
  t.view.physicalSize = Size(w, h);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(fontFamily: 'DM Sans'),
    builder: (c, child) => MediaQuery(
      data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(s)),
      child: child!,
    ),
    home: page,
  ));
  for (var i = 0; i < 10; i++) {
    await t.pump(const Duration(milliseconds: 120));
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
    // Upstream logo (a4375626) loads assets/icons/nowssb-logo-mark*.png, which
    // the repo does not ship; ignore only that missing-asset report.
    final prev = FlutterError.onError;
    FlutterError.onError = (d) {
      if ('${d.exception}'.contains('nowssb-logo-mark')) return;
      prev?.call(d);
    };
  });

  test('theme list is exactly Sculpt and Classic', () {
    expect(kThemes.map((t) => t.name).toList(), ['Sculpt', 'Classic']);
    expect(kSculptThemeName, 'Sculpt');
  });

  test('saved theme choice survives reload; missing choice defaults to Sculpt', () async {
    SharedPreferences.setMockInitialValues({});
    await Settings.instance.load();
    expect(Settings.instance.topPicksSkin, isTrue);
    await Settings.instance.setTopPicksSkin(false);
    await Settings.instance.load();
    expect(Settings.instance.topPicksSkin, isFalse);
    // Old look indices from the retired four-look picker never break loading.
    for (final legacy in [-1, 0, 2, 3, 9]) {
      SharedPreferences.setMockInitialValues({
        'nwsb_home_look': legacy,
        'nwsb_zen_style': legacy,
        'nwsb_normal_look': legacy,
      });
      await Settings.instance.load();
      expect(Settings.instance.homeLook, 1);
      expect(Settings.instance.ultraSimple, isTrue);
    }
  });

  for (final (w, h, s) in [(390.0, 844.0, 1.0), (360.0, 800.0, 1.3)]) {
    testWidgets('Themes and Setup show only two themes at ${w.toInt()} @ $s', (t) async {
      SharedPreferences.setMockInitialValues({});
      await Settings.instance.load();
      await _pump(t, const ThemesPage(), w: w, h: h, s: s);
      expect(find.text('Sculpt'), findsOneWidget);
      expect(find.text('Classic'), findsOneWidget);
      for (final bad in ['Grove', 'Minimal', 'Atelier', 'Trending', 'Ultra Simple']) {
        expect(find.text(bad), findsNothing, reason: bad);
      }
      expect(find.byType(ThemePreview), findsNWidgets(2));
      expect(_real(t.takeException()), isNull);

      await _pump(t, const FirstSetupScreen(), w: w, h: h, s: s);
      expect(find.text('Sculpt'), findsOneWidget);
      expect(find.text('Classic'), findsOneWidget);
      for (final bad in ['Grove', 'Minimal', 'Atelier', 'Trending']) {
        expect(find.text(bad), findsNothing, reason: bad);
      }
      await t.tap(find.byKey(const ValueKey('setup-look-simple')));
      await t.pump(const Duration(milliseconds: 200));
      expect(Settings.instance.topPicksSkin, isFalse);
      await t.tap(find.byKey(const ValueKey('setup-look-sculpt')));
      await t.pump(const Duration(milliseconds: 200));
      expect(Settings.instance.topPicksSkin, isTrue);
      expect(_real(t.takeException()), isNull);
    });

    testWidgets('Sculpt renders Top Picks cards on every tab at ${w.toInt()} @ $s', (t) async {
      SharedPreferences.setMockInitialValues({'nwsb_first_setup_done': true});
      await Settings.instance.load();
      await Settings.instance.setTopPicksSkin(true);
      await CartBag.instance.load();
      await _pump(t, const NavShell(), w: w, h: h, s: s);
      expect(find.byType(GrovePlant), findsWidgets);
      expect(_real(t.takeException()), isNull);
      for (final tab in ['Practice', 'Library', 'Store', 'Profile']) {
        await t.tap(find.text(tab).last, warnIfMissed: false);
        for (var i = 0; i < 8; i++) {
          await t.pump(const Duration(milliseconds: 150));
        }
        expect(_real(t.takeException()), isNull, reason: tab);
        if (tab == 'Library' || tab == 'Store') {
          expect(find.byType(GrovePlant), findsWidgets, reason: tab);
        }
      }
      expect(find.byType(SculptRowCard), findsWidgets);
      await _pump(t, const AppSettingsScreen(), w: w, h: h, s: s);
      expect(find.byType(SculptRowCard), findsWidgets);
      await t.scrollUntilVisible(find.text('Sculpt is on'), 200, scrollable: find.byType(Scrollable).first);
      expect(find.text('Sculpt is on'), findsOneWidget);
      expect(_real(t.takeException()), isNull);
    });
  }

  test('Sculpt has 14+ distinct 3D plants and neighbours never repeat', () {
    expect(kGrovePlants.toSet().length, greaterThanOrEqualTo(14));
    for (var i = 0; i < 64; i++) {
      expect(sculptPlantAt(i), isNot(sculptPlantAt(i + 1)));
      expect(sculptPlantAt(i, offset: 6), isNot(sculptPlantAt(i + 1, offset: 6)));
    }
    final rows = [for (var i = 0; i < 12; i++) sculptPlantFor('sculpt-test-row-$i')];
    expect(rows.toSet().length, rows.length);
    expect(sculptPlantFor('sculpt-test-row-3'), rows[3]);
  });

  testWidgets('Sculpt nav has no orbs; Library has the tree backdrop and white search', (t) async {
    SharedPreferences.setMockInitialValues({'nwsb_first_setup_done': true});
    await Settings.instance.load();
    await Settings.instance.setTopPicksSkin(true);
    await CartBag.instance.load();
    await _pump(t, const NavShell());
    final nav = find.byKey(const ValueKey('ultra-nav'));
    expect(nav, findsOneWidget);
    expect(find.descendant(of: nav, matching: find.byType(UniqueOrb)), findsNothing);
    expect(find.byKey(const ValueKey('sculpt-hello-fit')), findsOneWidget);
    await t.tap(find.text('Library').last, warnIfMissed: false);
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 150));
    }
    expect(find.byType(SculptTreeBackdrop), findsOneWidget);
    expect(find.byKey(const ValueKey('library-bg-orb-silver')), findsNothing);
    expect(_real(t.takeException()), isNull);
  });
}
