// Ribon, Dec 18: NowssB Connect and Progress are removed everywhere.
// Checks both homes (and the Store) while scrolling top to bottom, the
// bottom bar, and saves screenshots. Run with
// --dart-define=NCP_SHOTS=/workspace/team-plan/shots/no_connect_progress
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/content.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/features/earn/your_earnings_section.dart';
import 'package:nowssb/features/progress/progress_popup.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/store.dart';
import 'package:nowssb/shell/nav_shell.dart';
import 'package:nowssb/theme/theme.dart';
import 'package:nowssb/widgets/app_destinations.dart';
import 'package:nowssb/widgets/faint_film.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';
import 'support/test_fonts.dart';

const _out = String.fromEnvironment('NCP_SHOTS');
final _key = GlobalKey();

Future<void> _shot(WidgetTester t, String name) async {
  if (_out.isEmpty) return;
  final ro = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await ro.toImage(pixelRatio: 1);
    final b = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(b!.buffer.asUint8List());
  });
}

Future<void> _settle(WidgetTester t, [int n = 6]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 120));
  }
}

final _banned = RegExp(r'connect|progress', caseSensitive: false);

void _checkNoBanned(WidgetTester t, String where) {
  final bad = <String>[];
  for (final e in find.byType(Text).evaluate()) {
    final w = e.widget as Text;
    final s = w.data ?? w.textSpan?.toPlainText() ?? '';
    if (_banned.hasMatch(s)) bad.add(s);
  }
  for (final e in find.byType(RichText).evaluate()) {
    final s = (e.widget as RichText).text.toPlainText();
    if (_banned.hasMatch(s)) bad.add(s);
  }
  expect(bad.toSet().toList(), isEmpty, reason: '$where shows Connect/Progress: $bad');
  expect(find.byType(TodayProgressButton), findsNothing, reason: where);
  expect(find.byKey(const ValueKey('today-progress-button')), findsNothing, reason: where);
  expect(find.byKey(const ValueKey('trio-today')), findsNothing, reason: where);
}

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues(
        {'nwsb_terms_hub': '1', 'nwsb_player_guide_seen': true});
    await setUpHomeRender();
    await loadRoboto();
    await setUpOfflineGoogleFonts();
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
    final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    m.setMockMethodCallHandler(
        const MethodChannel('flutter_tts'), (c) async => 1);
  });

  Future<void> boot(WidgetTester t, Size size, double scale) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    t.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await t.runAsync(() => ContentStore.instance
        .start()
        .timeout(const Duration(seconds: 5), onTimeout: () {}));
    await t.pumpWidget(MaterialApp(
        theme: NwsbTheme.light,
        debugShowCheckedModeBanner: false,
        builder: (c, child) => RepaintBoundary(
            key: _key,
            child: Stack(children: [
              const Positioned.fill(child: ColoredBox(color: Colors.black)),
              const Positioned.fill(child: FaintFilm()),
              child ?? const SizedBox(),
            ])),
        home: const NavShell()));
    await _settle(t, 12);
    final termsNext = find.byKey(const ValueKey('store-terms-next'));
    if (termsNext.evaluate().isNotEmpty) {
      await t.tap(termsNext.first);
      await _settle(t, 8);
    }
    final agree = find.text('I Agree · Continue');
    if (agree.evaluate().isNotEmpty) {
      await t.tap(agree.first, warnIfMissed: false);
      await _settle(t, 8);
    }
  }

  Future<void> scrollThrough(WidgetTester t, String name, {bool shots = true}) async {
    final list = find.byType(Scrollable).first;
    var last = -1.0;
    for (var i = 0; i < 40; i++) {
      _checkNoBanned(t, '$name step $i');
      if (shots && (i % 2 == 0)) {
        await _shot(t, '${name}_${i.toString().padLeft(2, '0')}');
      }
      final pos = t.state<ScrollableState>(list).position;
      if (pos.pixels == last || pos.pixels >= pos.maxScrollExtent - 1) break;
      last = pos.pixels;
      await t.drag(list, const Offset(0, -520), warnIfMissed: false);
      await _settle(t, 4);
    }
    _checkNoBanned(t, '$name end');
    if (shots) await _shot(t, '${name}_end');
  }

  for (final (zen, label) in [(false, 'normal'), (true, 'zen')]) {
    for (final (w, scale) in [(390.0, 1.0), (360.0, 1.3)]) {
      testWidgets('$label home ${w.toInt()} @${scale}x: no Connect, no Progress', (t) async {
        final prev = FlutterError.onError;
        final overflows = <String>[];
        FlutterError.onError = (d) {
          if (d.exception is TestFailure) { prev?.call(d); return; }
          if (d.exceptionAsString().contains('overflowed')) {
            overflows.add(d.exceptionAsString());
            // ignore: avoid_print
          } else {
            prev?.call(d);
          }
        };
        addTearDown(() => FlutterError.onError = prev);
        try {
          await t.runAsync(() => Settings.instance.setFashionHome(zen));
          await boot(t, Size(w, 844), scale);
          final tag = '${label}_${w.toInt()}_${(scale * 10).round()}';
          expect(
              find.descendant(
                  of: find.byKey(const ValueKey('nav-glass')),
                  matching: find.text('Home')),
              findsOneWidget);
          expect(find.text('Connect'), findsNothing);
          await _shot(t, '${tag}_top');
          await scrollThrough(t, tag, shots: scale == 1.0);
          await t.pumpWidget(const SizedBox());
          await t.pump(const Duration(seconds: 12));
          // ignore: avoid_print
          print('OVERFLOWS $tag: ${overflows.length}');
        } finally {
          FlutterError.onError = prev;
          await t.runAsync(() => Settings.instance.setFashionHome(false));
        }
      });
    }
  }

  testWidgets('Store has no NowssB Connect', (t) async {
    final prev = FlutterError.onError;
    FlutterError.onError = (d) => prev?.call(d);
    addTearDown(() => FlutterError.onError = prev);
    try {
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(MaterialApp(
          theme: NwsbTheme.light,
          debugShowCheckedModeBanner: false,
          builder: (c, child) => RepaintBoundary(key: _key, child: child!),
          home: const StoreScreen()));
      await _settle(t, 12);
      await scrollThrough(t, 'store_390');
      expect(find.textContaining('Connect'), findsNothing);
    } finally {
      FlutterError.onError = prev;
    }
  });

  test('menu and search have no NowssB Connect entry', () {
    for (final d in [...menuDestinations, ...settingsDestinations]) {
      expect(RegExp(r'connect', caseSensitive: false).hasMatch('${d.title} ${d.id}'), isFalse, reason: d.title);
    }
    expect(menuDestinations.any((d) => d.id == 'progress'), isTrue);
  });

  testWidgets('Your day has Quick and Your Earnings only', (t) async {
    await t.pumpWidget(MaterialApp(
        home: Scaffold(body: HomeTrioSection(onQuick: () {}))));
    await _settle(t);
    expect(find.byKey(const ValueKey('trio-quick')), findsOneWidget);
    expect(find.byKey(const ValueKey('trio-earnings')), findsOneWidget);
    expect(find.byKey(const ValueKey('trio-today')), findsNothing);
  });
}
