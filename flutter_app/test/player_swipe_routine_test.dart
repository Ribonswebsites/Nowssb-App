// Player swipe-up (Ribon, Dec 18): the old slide-up with "Playing from",
// "+ Save" and the filter chips is gone; swiping up on the Up next card
// raises today's routine words, styled like the Up next card.
// flutter test test/player_swipe_routine_test.dart --dart-define=PLAYER_SWIPE_SHOTS=<dir>
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nowssb/data/content.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/features/routine/routine_store.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/practice_player.dart';
import 'fake_video_platform.dart';
import 'support/home_render.dart';
import 'support/test_fonts.dart';

String _pretty(String s) => s.trim().split(' ').map((p) => p.isEmpty ? p : p[0].toUpperCase() + p.substring(1).toLowerCase()).join(' ');

const _out = String.fromEnvironment('PLAYER_SWIPE_SHOTS');
final _key = GlobalKey();

Future<void> _pumps(WidgetTester t, [int n = 10]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _shot(WidgetTester t, String name) async {
  if (_out.isEmpty) return;
  await precacheAll(t);
  await t.pump(const Duration(milliseconds: 100));
  final ro = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await ro.toImage(pixelRatio: 2);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Future<void> _open(WidgetTester t, {double w = 390, double scale = 1}) async {
  t.view.physicalSize = Size(w, 844);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.runAsync(() async {
    await ContentStore.instance.start().timeout(const Duration(seconds: 5), onTimeout: () {});
    await Settings.instance.load();
    await RoutineStore.instance.debugReset();
    await RoutineStore.instance.start();
  });
  final words = ContentStore.instance.library.take(6).toList();
  await t.pumpWidget(RepaintBoundary(
    key: _key,
    child: MaterialApp(
      builder: (c, child) => MediaQuery(
        data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: PracticePlayerScreen(words: words, title: 'Afternoon Session', showIntro: false),
    ),
  ));
  await _pumps(t, 20);
}

Future<void> _showUpNext(WidgetTester t) async {
  await t.ensureVisible(find.byType(PageView).last);
  await t.pump();
  for (var k = 0; k < 3 && find.text('UP NEXT').hitTestable().evaluate().isEmpty; k++) {
    final pv = find.byType(PageView).last;
    await t.drag(pv, const Offset(-400, 0));
    await _pumps(t, 6);
  }
}

Future<void> _swipeUp(WidgetTester t) async {
  await _showUpNext(t);
  await t.fling(find.text('UP NEXT').first, const Offset(0, -300), 1500, warnIfMissed: false);
  await _pumps(t, 4);
  await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 400)));
  await _pumps(t, 12);
}

void _expectOldGone() {
  expect(find.text('Playing from'), findsNothing);
  expect(find.text('+ Save'), findsNothing);
  expect(find.text('Save'), findsNothing);
  for (final c in ['All', 'Familiar', 'Popular', 'Discover', 'Deep cuts']) {
    expect(find.text(c), findsNothing, reason: c);
  }
}

Finder _rows() => find.byWidgetPredicate((w) =>
    w.key is ValueKey &&
    '${(w.key as ValueKey).value}'.startsWith('routine-upnext-row-'));

void main() {
  SharedPreferences.setMockInitialValues({'nwsb_terms_hub': '1'});
  setUpAll(() async {
    await loadDmSans();
    await loadMaterialIcons();
    await loadRoboto();
    GoogleFonts.config.allowRuntimeFetching = false;
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
    final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    m.setMockMethodCallHandler(const MethodChannel('flutter_tts'), (c) async => 1);
    m.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (c) async => '/tmp/pp');
  });

  testWidgets('swipe up opens today\'s routine words, old slide-up is gone', (t) async {
    await _open(t);
    await _showUpNext(t);
    expect(find.text('UP NEXT'), findsOneWidget);
    _expectOldGone();
    await _shot(t, 'collapsed-up-next-390');
    await _swipeUp(t);
    final sheet = find.byKey(const ValueKey('routine-upnext-sheet'));
    expect(sheet, findsOneWidget);
    _expectOldGone();
    expect(find.descendant(of: sheet, matching: find.text('Library')), findsOneWidget);
    expect(_rows(), findsWidgets);
    await _shot(t, 'expanded-routine-words-390');
    await t.pumpWidget(const SizedBox());
    await _pumps(t, 30);
  });

  testWidgets('closes on swipe down, outside tap and back', (t) async {
    await _open(t);
    await _showUpNext(t);
    final sheet = find.byKey(const ValueKey('routine-upnext-sheet'));
    final handle = find.byKey(const ValueKey('queue-grab-handle'));

    // Handle drag down.
    await _swipeUp(t);
    expect(sheet, findsOneWidget);
    await t.drag(handle, const Offset(0, 120));
    await _pumps(t, 12);
    expect(sheet, findsNothing);

    // Outside tap (on the dimmed Player above the panel).
    await _swipeUp(t);
    expect(sheet, findsOneWidget);
    await t.tapAt(const Offset(195, 60));
    await _pumps(t, 12);
    expect(sheet, findsNothing);

    // Back.
    await _swipeUp(t);
    expect(sheet, findsOneWidget);
    await t.binding.handlePopRoute();
    await _pumps(t, 12);
    expect(sheet, findsNothing);

    // Pull the list down.
    await _swipeUp(t);
    expect(sheet, findsOneWidget);
    await t.drag(find.byKey(const ValueKey('routine-upnext-list')), const Offset(0, 300));
    await _pumps(t, 12);
    expect(sheet, findsNothing);

    await t.pumpWidget(const SizedBox());
    await _pumps(t, 30);
  });

  testWidgets('tapping a word plays it', (t) async {
    await _open(t);
    await _showUpNext(t);
    await _swipeUp(t);
    final sheet = find.byKey(const ValueKey('routine-upnext-sheet'));
    expect(sheet, findsOneWidget);
    expect(_rows().evaluate().length, greaterThan(1));
    // The row's lens shows its number ("02"); the word is the next text.
    final name = find
        .descendant(of: find.byKey(const ValueKey('routine-upnext-row-1')), matching: find.byType(Text))
        .evaluate()
        .map((e) => (e.widget as Text).data ?? '')
        .firstWhere((d) => int.tryParse(d) == null);
    await t.tap(find.byKey(const ValueKey('routine-upnext-row-1')));
    await _pumps(t, 16);
    expect(sheet, findsNothing);
    expect(find.text(_pretty(name)), findsWidgets, reason: name);
    await t.pumpWidget(const SizedBox());
    await _pumps(t, 30);
  });

  testWidgets('360 wide at 1.3x text: nothing cut off', (t) async {
    final errs = <String>[];
    final prev = FlutterError.onError;
    FlutterError.onError = (d) {
      if (d.exception is TestFailure) { prev?.call(d); return; }
      errs.add(d.toString());
      prev?.call(d);
    };
    addTearDown(() => FlutterError.onError = prev);
    await _open(t, w: 360, scale: 1.3);
    await _showUpNext(t);
    await _swipeUp(t);
    expect(find.byKey(const ValueKey('routine-upnext-sheet')), findsOneWidget);
    _expectOldGone();
    await _shot(t, 'expanded-routine-words-360-1.3x');
    expect(errs.where((e) => e.contains('overflowed')), isEmpty, reason: errs.join('\n'));
    await t.pumpWidget(const SizedBox());
    await _pumps(t, 30);
  });
}


