import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/content.dart';
import 'package:nowssb/data/playback_session.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/splash.dart';
import 'package:nowssb/shell/nav_shell.dart';
import 'package:nowssb/shell/tablet_frame.dart';
import 'package:nowssb/widgets/mini_player_pill.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/test_fonts.dart';

const _shots = String.fromEnvironment('SHOTS');
final _capKey = GlobalKey();

Future<void> _settle(WidgetTester t, [int n = 10]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _capture(WidgetTester t, String name) async {
  if (_shots.isEmpty) return;
  await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 400)));
  await _settle(t, 4);
  final ro = _capKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await ro.toImage(pixelRatio: 2);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_shots/$name')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Future<void> _pump(WidgetTester t, Size size, {double textScale = 1}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  t.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  SplashGate.done.value = true;
  await Settings.instance.setFashionHome(false);
  await Settings.instance.setLastTab(0);
  TabletShellGate.tab.value = 0;
  final nav = GlobalKey<NavigatorState>();
  await t.pumpWidget(
    RepaintBoundary(
      key: _capKey,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        navigatorKey: nav,
        navigatorObservers: [TabletShellGate.observer],
        builder: (c, child) => TabletFrame(navigatorKey: nav, child: child!),
        home: const NavShell(),
      ),
    ),
  );
  await _settle(t, 16);
  for (var i = 0; i < 4 && (nav.currentState?.canPop() ?? false); i++) {
    nav.currentState!.pop();
    await _settle(t, 4);
  }
}

Future<void> _startSession() async {
  final lib = ContentStore.instance.clientWords.isNotEmpty
      ? ContentStore.instance.clientWords
      : ContentStore.instance.library;
  await PlaybackSession.instance.start(
    words: lib.take(8).toList(),
    title: 'NowssB Words',
    index: 1,
    autoplay: false,
  );
  PlaybackSession.instance.minimize();
}

void main() {
  SharedPreferences.setMockInitialValues({'nwsb_terms_hub': '1'});

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadDmSans();
    await loadMaterialIcons();
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
    final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    m.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (c) async => '/tmp/pp');
    m.setMockMethodCallHandler(
        const MethodChannel('flutter_tts'), (c) async => 1);
    await ContentStore.instance.start();
  });

  tearDown(() async {
    await PlaybackSession.instance.dismiss();
  });

  testWidgets('phone 390 mini player is the horizontal playback bar',
      (t) async {
    await _pump(t, const Size(390, 844));
    await _startSession();
    await _settle(t);
    expect(find.byType(MiniPlayerPill), findsOneWidget);
    // Phones: the horizontal orange playback bar replaced the moss stack
    // and its floating plus (Ribon, Dec 28).
    expect(find.byKey(const ValueKey('mini-player-bar')), findsOneWidget);
    expect(find.byKey(const ValueKey('mini-player-bar-play')), findsOneWidget);
    expect(find.byKey(const ValueKey('mini-player-bar-expand')), findsOneWidget);
    expect(find.byKey(const ValueKey('mini-player-bar-close')), findsOneWidget);
    expect(find.byKey(const ValueKey('mini-player-bar-eq')), findsOneWidget);
    expect(find.byKey(const ValueKey('mini-player-plus')), findsNothing);
    expect(find.byKey(const ValueKey('tablet-icon-rail')), findsNothing);
    final stack = t.getRect(find.byKey(const ValueKey('mini-player-bar')));
    expect(stack.width, greaterThan(stack.height * 2));
    expect(stack.height, closeTo(kMiniPlayerBarHeight, 0.5));
    expect(stack.right, greaterThan(280));
    expect(t.takeException(), isNull);
    await _capture(t, 'phone_mini_player_390.png');
    await PlaybackSession.instance.dismiss();
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 6));
  });

  testWidgets('phone 360 at 1.3x text keeps the playback bar unclipped',
      (t) async {
    await _pump(t, const Size(360, 800), textScale: 1.3);
    await _startSession();
    await _settle(t);
    expect(find.byType(MiniPlayerPill), findsOneWidget);
    expect(t.takeException(), isNull);
    final orb = find.byKey(const ValueKey('mini-player-bar-play'));
    expect(find.byKey(const ValueKey('mini-player-plus')), findsNothing);
    final before = PlaybackSession.instance.playing;
    await t.tap(orb);
    await _settle(t, 4);
    expect(PlaybackSession.instance.playing, isNot(before));
    await _capture(t, 'phone_mini_player_360_1.3x.png');
    await PlaybackSession.instance.dismiss();
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 6));
  });

  testWidgets('tablet 1024 shows DWmR left rail and moss mini player',
      (t) async {
    await _pump(t, const Size(1024, 768));
    await _startSession();
    await _settle(t);
    expect(find.byKey(const ValueKey('tablet-icon-rail')), findsOneWidget);
    expect(find.byKey(const ValueKey('tablet-mini-player')), findsOneWidget);
    expect(find.byType(MiniPlayerPill), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.tap(find.text('Practice').first);
    await _settle(t, 8);
    expect(TabletShellGate.tab.value, 1);
    await _capture(t, 'tablet_sidebar_mini.png');
    await PlaybackSession.instance.dismiss();
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 6));
  });

  testWidgets('tablet 840x1180 rail and mini player fit',
      (t) async {
    await _pump(t, const Size(840, 1180));
    await _startSession();
    await _settle(t);
    expect(find.byKey(const ValueKey('tablet-icon-rail')), findsOneWidget);
    expect(find.byType(MiniPlayerPill), findsOneWidget);
    expect(t.takeException(), isNull);
    await PlaybackSession.instance.dismiss();
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 6));
  });
}
