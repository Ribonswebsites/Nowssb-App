/// Flutter widget tests for the actual navigation shell.
///
/// `flutter create` writes a default test/widget_test.dart when there is not
/// one, and the one it writes builds `MyApp`. This app's root is `NowssbApp`,
/// so every CI run generated a file that could not compile and `flutter
/// analyze` failed before it ever reached the build. The APK job had never
/// once produced an APK.
///
/// flutter create leaves files that already exist alone, so claiming the name
/// with a real test fixes it permanently rather than by deleting a generated
/// file after the fact.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/home_fashion.dart';
import 'package:nowssb/shell/nav_shell.dart';
import 'package:nowssb/widgets/home_parts.dart';
import 'package:nowssb/widgets/concept/ritual_card.dart';
import 'package:nowssb/data/settings.dart';

import 'fake_video_platform.dart';

/// Widget tests exercise layout and navigation, rather than the native image
/// decoder. APK builds still package the actual visual files via
/// tools/flutter-assets.mjs; this bundle keeps tests deterministic when the
/// generated, ignored asset directories are unavailable to the test runner.
class _TestAssetBundle extends CachingAssetBundle {
  static final Uint8List _transparentPixel = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVQIHWP4z8DwHwAFgAI/ScLqTwAAAABJRU5ErkJggg==',
  );
  static final Uint8List _emptySvg = Uint8List.fromList(
    '<svg xmlns="http://www.w3.org/2000/svg" width="1" height="1" viewBox="0 0 1 1"><path d="M0 0h1v1H0z" fill="none"/></svg>'
        .codeUnits,
  );

  @override
  Future<ByteData> load(String key) async {
    if (key.startsWith('assets/')) {
      if (key.toLowerCase().endsWith('.svg')) {
        return ByteData.sublistView(_emptySvg);
      }
      return ByteData.sublistView(_transparentPixel);
    }
    return rootBundle.load(key);
  }
}

Widget _testShell() => DefaultAssetBundle(
      bundle: _TestAssetBundle(),
      child: const MaterialApp(home: NavShell()),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Settings persist through SharedPreferences, which has no platform in a
  // test — getInstance() never completes and the whole file hangs rather
  // than failing. An in-memory store is the sanctioned stand-in.
  SharedPreferences.setMockInitialValues({});

  setUpAll(() {
    FakeVideoPlatform();
    // Deadlines own real Timers; this file runs on a fake clock. See
    // VideoPool.debugDeadlines.
    VideoPool.debugDeadlines = false;
  });
  setUp(() async {
    await Settings.instance.setLastTab(0);
    await Settings.instance.setFashionHome(false);
    await Settings.instance.setFashionPlus(false);
    VideoPool.instance.debugDropAll();
  });
  tearDown(VideoPool.instance.debugDropAll);

  testWidgets('the shell builds and every destination is reachable',
      (tester) async {
    tester.view.physicalSize = const Size(412 * 3, 900 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_testShell());
    await tester.pump(const Duration(milliseconds: 50));
    expect(tester.takeException(), isNull);

    // The five destinations of #ig-bottomnav. Every one is a real screen now,
    // and every one must build and lay out at phone size without throwing or
    // overflowing.
    for (final label in [
      'Connect',
      'Practice',
      'Library',
      'Store',
      'Profile'
    ]) {
      // Some destinations (notably Store) also render the same word as a
      // screen heading. The bottom-nav copy is the final matching widget.
      await tester.tap(find.text(label).last);
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.takeException(), isNull, reason: '$label threw');
      if (label == 'Store') {
        // The Store asks once, on first visit, for its research terms
        // (store_terms_sheet.dart). It is a deliberate modal over the whole
        // shell, nav included; a real user agrees (or taps Not Now) first.
        await tester.pump(const Duration(milliseconds: 400));
        final sheet = find.ancestor(
            of: find.text('RESEARCH PROPOSAL'),
            matching: find.byType(Scrollable));
        expect(sheet, findsOneWidget, reason: 'Store terms sheet');
        final agree = find.text('I Agree · Continue');
        await tester.dragUntilVisible(
            agree, sheet.first, const Offset(0, -200));
        await tester.pump(const Duration(milliseconds: 50));
        await tester.tap(agree);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(agree, findsNothing);
      }
    }
    // Let any Collect-card debounce (PendingCoins) fire before teardown.
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('a section on the home actually goes somewhere', (tester) async {
    tester.view.physicalSize = const Size(412 * 3, 900 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_testShell());
    await tester.pump(const Duration(milliseconds: 50));

    // Every black bar on the home must DO something. Invoked directly rather
    // than tapped: the bar sits under the bottom nav at rest, and fighting
    // hit-testing would be testing the scroll position rather than the
    // wiring. What matters is that the callback exists and moves the shell.
    //
    // Both homes are checked section by section in their own files; this is
    // the shell's own check, that whichever home it puts up is wired to it.
    final bars = tester.widgetList<SecBanner>(find.byType(SecBanner));
    if (bars.isNotEmpty) {
      for (final b in bars) {
        expect(b.onTap, isNotNull,
            reason: '"${b.title}" is a button that goes nowhere');
      }

      // And one of them really does move the shell.
      bars.first.onTap!();
    } else {
      // The Normal Home can intentionally omit its black-banner sections.
      // In that layout, the supplied dashboard's primary action is the
      // visible home section that must remain wired into the shell.
      final today = find.byKey(const ValueKey('cv3-today'));
      // The home list is lazy: today's ritual card sits below the greeting
      // and only builds once it is scrolled near.
      final homeList = find.byType(Scrollable).first;
      for (var i = 0; i < 30 && today.evaluate().isEmpty; i++) {
        await tester.drag(homeList, const Offset(0, -300));
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(today, findsOneWidget,
          reason: 'the home needs a reachable primary section action');
      // Built is not the same as on screen: Get Started sits above it, so
      // bring the card into view before tapping it.
      await tester.ensureVisible(today);
      await tester.pump(const Duration(milliseconds: 16));
      // Begin on a fresh account has no routine yet, so the shell must send
      // the user to Practice with a hint instead of an empty player.
      await tester.tap(find
          .descendant(
              of: today,
              matching: find.bySemanticsLabel("Begin today's session"))
          .hitTestable()
          .first);
      await tester.pump();
      expect(find.text('Pick a few words for your routine first.'),
          findsOneWidget);
    }
    await tester.pump(const Duration(milliseconds: 80));
    expect(tester.takeException(), isNull);
  });

  testWidgets('the home switch moves between the two homes', (tester) async {
    tester.view.physicalSize = const Size(412 * 3, 900 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_testShell());
    await tester.pump(const Duration(milliseconds: 50));

    // The Normal/NowssB switch sits on the left above the nav bar (restored
    // Nov 17, 0e59bb8). Tapping it moves the shell to the other home, and
    // Settings.fashionHome follows it.
    final pill = find.byKey(const ValueKey('home-mode-pill'));
    expect(pill, findsOneWidget);
    expect(find.descendant(of: pill, matching: find.text('NowssB')),
        findsOneWidget);
    await tester.tap(pill);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));

    expect(tester.takeException(), isNull);
    expect(Settings.instance.fashionHome, isTrue);
    expect(find.byType(HomeFashion), findsOneWidget);
    expect(find.descendant(of: pill, matching: find.text('Normal')),
        findsOneWidget);
  });
}
