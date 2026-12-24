// Word Print (an old public-profile page) and Quick Access (an old bottom
// nav customiser that no longer changes the nav bar) are removed from
// Settings & Menu and from every menu / search list (Ribon, Dec 24).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/app_settings.dart';
import 'package:nowssb/screens/fashion/header.dart' show kNwsbSearchDestinations;
import 'package:nowssb/widgets/app_destinations.dart';
import 'package:nowssb/widgets/home_menu_drawer.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';

const _goneNames = {'word print', 'quick access'};

final _gone = find.byWidgetPredicate((w) =>
    w is Text &&
    _goneNames.contains(
        (w.data ?? w.textSpan?.toPlainText() ?? '').trim().toLowerCase()));

Future<void> _pump(WidgetTester t, Widget home,
    {Size size = const Size(390, 844)}) async {
  t.view.physicalSize = Size(size.width * 2, size.height * 2);
  t.view.devicePixelRatio = 2;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    home: home,
  ));
  await t.pump();
  await t.pump(const Duration(milliseconds: 400));
}

/// Scrolls every scrollable from top to bottom, checking on the way.
Future<void> _scrollThrough(WidgetTester t) async {
  final lists = find.byType(Scrollable);
  final n = lists.evaluate().length;
  for (var k = 0; k < n; k++) {
    final list = lists.at(k);
    for (var i = 0; i < 14; i++) {
      expect(_gone, findsNothing);
      await t.drag(list, const Offset(0, 600), warnIfMissed: false);
      await t.pump(const Duration(milliseconds: 150));
    }
    for (var i = 0; i < 16; i++) {
      expect(_gone, findsNothing);
      await t.drag(list, const Offset(0, -450), warnIfMissed: false);
      await t.pump(const Duration(milliseconds: 150));
    }
  }
  expect(_gone, findsNothing);
}

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await setUpHomeRender();
    await setUpOfflineGoogleFonts();
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('menu, settings and search destination lists have neither entry', () {
    final all = [...menuDestinations, ...settingsDestinations];
    for (final d in all) {
      expect(d.id, isNot(anyOf('wordprint', 'quickaccess')));
      expect(d.title.toLowerCase(), isNot(anyOf('word print', 'quick access')));
    }
    for (final (label, _) in kNwsbSearchDestinations) {
      expect(label.toLowerCase(), isNot(anyOf('word print', 'quick access')));
    }
  });

  testWidgets('Settings & Menu (Ultra Simple) shows neither Word Print nor Quick Access',
      (t) async {
    await Settings.instance.setHomeLook(1);
    expect(Settings.instance.ultraSimple, isTrue);
    await _pump(t, const AppSettingsScreen());
    expect(find.byKey(const ValueKey('ultra-settings-menu-page')), findsOneWidget);
    expect(find.text('Plans'), findsOneWidget);
    await _scrollThrough(t);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 3));
  });

  testWidgets('Settings & Menu fits on a tablet with neither entry', (t) async {
    await Settings.instance.setHomeLook(1);
    await _pump(t, const AppSettingsScreen(), size: const Size(834, 1194));
    await _scrollThrough(t);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 3));
  });

  for (final (name, look) in [('Minimal', 0), ('Atelier', 3)]) {
    testWidgets('Settings in $name look shows no Quick Access or Word Print',
        (t) async {
      await Settings.instance.setHomeLook(look);
      expect(Settings.instance.ultraSimple, isFalse);
      await _pump(t, const AppSettingsScreen());
      for (final tab in ['Look and sound', 'This phone', 'Account']) {
        final f = find.text(tab);
        if (f.evaluate().isNotEmpty) {
          await t.ensureVisible(f.first);
          await t.pump(const Duration(milliseconds: 200));
          await t.tap(f.first, warnIfMissed: false);
          await t.pump(const Duration(milliseconds: 300));
        }
        await _scrollThrough(t);
      }
      // Settings search can also surface menu destinations.
      final search = find.byType(EditableText);
      if (search.evaluate().isNotEmpty) {
        for (final q in ['word', 'quick', 'nav', 'profile']) {
          await t.enterText(search.first, q);
          await t.pump(const Duration(milliseconds: 300));
          await _scrollThrough(t);
        }
      }
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 3));
    });
  }

  testWidgets('hamburger menu lists neither entry', (t) async {
    await Settings.instance.setHomeLook(1);
    await _pump(
      t,
      Scaffold(
        body: Builder(
          builder: (c) => Center(
            child: TextButton(
              onPressed: () => showHomeMenuDrawer(c, goTab: (_) {}),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('open'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    await _scrollThrough(t);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 3));
  });
}
