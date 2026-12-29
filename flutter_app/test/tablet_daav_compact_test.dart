import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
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
import 'package:nowssb/widgets/nowssb_logo.dart';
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

Future<GlobalKey<NavigatorState>> _pump(WidgetTester t, Size size,
    {double textScale = 1}) async {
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
  return nav;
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

  testWidgets('phone 390 playback bar sits above the nav',
      (t) async {
    await _pump(t, const Size(390, 844));
    await _startSession();
    await _settle(t);
    // Phones show the horizontal playback bar above the nav (Ribon, Dec 28).
    final stack = t.getRect(find.byKey(const ValueKey('mini-player-bar')));
    expect(stack.width, greaterThan(200));
    expect(stack.height, closeTo(kMiniPlayerBarHeight, 0.5));
    expect(stack.right, closeTo(370, 1));
    expect(find.byKey(const ValueKey('mini-player-bar-play')), findsOneWidget);
    expect(find.byKey(const ValueKey('mini-player-plus')), findsNothing);
    expect(t.takeException(), isNull);
    await _capture(t, 'phone_compact_mini_390.png');
    await PlaybackSession.instance.dismiss();
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 6));
  });

  testWidgets('phone 360 at 1.3x playback bar does not overflow',
      (t) async {
    await _pump(t, const Size(360, 800), textScale: 1.3);
    await _startSession();
    await _settle(t);
    final stack = t.getRect(find.byKey(const ValueKey('mini-player-bar')));
    expect(stack.width, greaterThan(180));
    expect(stack.height, closeTo(kMiniPlayerBarHeight, 0.5));
    expect(stack.right, lessThanOrEqualTo(360 - 12));
    expect(t.takeException(), isNull);
    await _capture(t, 'phone_compact_mini_360_1.3x.png');
    await PlaybackSession.instance.dismiss();
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 6));
  });

  for (final size in const [Size(1024, 768), Size(1280, 800)]) {
    final tag = '${size.width.toInt()}';
    testWidgets('tablet $tag uses the DaAvTqiDEq5 dashboard on each tab',
        (t) async {
      final nav = await _pump(t, size);
      final details = <String>[];
      final prev = FlutterError.onError;
      FlutterError.onError = (d) { details.add(d.toString()); prev?.call(d); };
      await _startSession();
      await _settle(t);
      debugPrint('DETAILCOUNT \${details.length}'); for (final d in details) { debugPrint('DETAIL '+d); }
      FlutterError.onError = prev;
      expect(find.byKey(const ValueKey('tablet-daav-home')), findsOneWidget);
      expect(find.byKey(const ValueKey('tablet-icon-rail')), findsOneWidget);
      expect(find.byKey(const ValueKey('tablet-top-nav')), findsOneWidget);
      expect(find.byType(NowssBLogo), findsWidgets);
      expect(find.byKey(const ValueKey('tablet-side-explore')), findsNothing);
      expect(find.byKey(const ValueKey('tablet-side-weather')), findsNothing);
      expect(find.byType(MiniPlayerPill), findsOneWidget);
      final mini = t.getRect(find.byKey(const ValueKey('mini-player-stack')));
      expect(mini.width, lessThanOrEqualTo(62));
      expect(mini.height, lessThanOrEqualTo(82));
      expect(t.takeException(), isNull);
      if (size.width == 1280) {
        await _capture(t, 'tablet_home_1280.png');
      } else {
        await _capture(t, 'tablet_home_1024.png');
      }

      await t.tap(find.byKey(const ValueKey('tablet-side-practice')));
      await _settle(t, 8);
      expect(find.byKey(const ValueKey('tablet-daav-practice')), findsOneWidget);
      expect(find.text('Your Practice Plan'), findsOneWidget);
      expect(t.takeException(), isNull);

      await t.tap(find.byKey(const ValueKey('tablet-side-library')));
      await _settle(t, 8);
      expect(find.byKey(const ValueKey('tablet-daav-library')), findsOneWidget);
      expect(t.takeException(), isNull);
      if (size.width == 1280) {
        await _capture(t, 'tablet_library_1280.png');
      }

      await t.tap(find.byKey(const ValueKey('tablet-side-store')));
      await _settle(t, 8);
      expect(find.byKey(const ValueKey('tablet-daav-store')), findsOneWidget);
      expect(find.text('Buy'), findsWidgets);
      expect(t.takeException(), isNull);
      if (size.width == 1280) {
        await _capture(t, 'tablet_store_1280.png');
      }

      await t.tap(find.byKey(const ValueKey('tablet-side-profile')));
      await _settle(t, 8);
      expect(find.byKey(const ValueKey('tablet-daav-profile')), findsOneWidget);
      expect(t.takeException(), isNull);

      await t.tap(find.byKey(const ValueKey('tablet-side-home')));
      await _settle(t, 6);
      expect(nav.currentState, isNotNull);
      await PlaybackSession.instance.dismiss();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 6));
    });
  }
}
