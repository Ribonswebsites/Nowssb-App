import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nowssb/data/content.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/splash.dart';
import 'package:nowssb/shell/nav_shell.dart';
import 'package:nowssb/shell/tablet_frame.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/test_fonts.dart';

const _renderShots = bool.fromEnvironment('TABLET_SHOTS');

Future<void> _settle(WidgetTester t, [int n = 10]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 80));
  }
}

Future<void> _capture(WidgetTester t, GlobalKey key, String path) async {
  if (!_renderShots) return;
  await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 250)));
  await _settle(t, 6);
  final ro = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await ro.toImage(pixelRatio: 1.5);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File(path)
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Future<GlobalKey> _pumpApp(WidgetTester t, Size size) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1.0;
  addTearDown(t.view.reset);

  SplashGate.done.value = true;
  await Settings.instance.setFashionHome(false);
  await Settings.instance.setLastTab(0);
  TabletShellGate.tab.value = 0;

  final nav = GlobalKey<NavigatorState>();
  final shotKey = GlobalKey();
  await t.pumpWidget(
    RepaintBoundary(
      key: shotKey,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          fontFamily: 'DM Sans',
          brightness: Brightness.dark,
        ),
        navigatorKey: nav,
        navigatorObservers: [TabletShellGate.observer],
        builder: (c, child) => TabletFrame(navigatorKey: nav, child: child!),
        home: const NavShell(),
      ),
    ),
  );
  await _settle(t, 15);
  // Dismiss any auto-opened quote / terms overlay so the dashboard is unobstructed
  for (var i = 0; i < 4 && (nav.currentState?.canPop() ?? false); i++) {
    nav.currentState!.pop();
    await _settle(t, 4);
  }
  return shotKey;
}

Future<void> _end(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 5));
}

void main() {
  SharedPreferences.setMockInitialValues({'nwsb_terms_hub': '1'});

  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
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

  testWidgets('1280x800 landscape renders DbLiqvgDL5F 4-card command center with zero overflows', (t) async {
    final shotKey = await _pumpApp(t, const Size(1280, 800));
    expect(find.byKey(const ValueKey('tablet-top-nav')), findsOneWidget);
    expect(find.byKey(const ValueKey('tablet-icon-rail')), findsOneWidget);
    expect(find.byKey(const ValueKey('tablet-card-magenta')), findsOneWidget);
    expect(find.byKey(const ValueKey('tablet-card-session')), findsOneWidget);
    expect(find.byKey(const ValueKey('tablet-card-obsidian')), findsOneWidget);
    expect(find.byKey(const ValueKey('tablet-card-cobalt')), findsOneWidget);
    expect(find.byKey(const ValueKey('tablet-bottom-timeline')), findsOneWidget);
    await _capture(t, shotKey, '/workspace/tablet-dbliqvgdl5f/tablet-1280x800-landscape.png');
    await _end(t);
  });

  testWidgets('834x1194 portrait renders responsive 2x2 DbLiqvgDL5F layout with zero overflows', (t) async {
    final shotKey = await _pumpApp(t, const Size(834, 1194));
    expect(find.byKey(const ValueKey('tablet-top-nav')), findsOneWidget);
    expect(find.byKey(const ValueKey('tablet-icon-rail')), findsOneWidget);
    expect(find.byKey(const ValueKey('tablet-card-magenta')), findsOneWidget);
    expect(find.byKey(const ValueKey('tablet-card-cobalt')), findsOneWidget);
    expect(find.byKey(const ValueKey('tablet-bottom-timeline')), findsOneWidget);
    await _capture(t, shotKey, '/workspace/tablet-dbliqvgdl5f/tablet-834x1194-portrait.png');
    await _end(t);
  });

  testWidgets('1024x768 iPad landscape renders cleanly with zero overflows', (t) async {
    await _pumpApp(t, const Size(1024, 768));
    expect(find.byKey(const ValueKey('tablet-card-magenta')), findsOneWidget);
    expect(find.byKey(const ValueKey('tablet-card-cobalt')), findsOneWidget);
    await _end(t);
  });

  testWidgets('390x844 phone keeps existing phone layout untouched', (t) async {
    await _pumpApp(t, const Size(390, 844));
    expect(find.byKey(const ValueKey('tablet-icon-rail')), findsNothing);
    expect(find.byKey(const ValueKey('tablet-top-nav')), findsNothing);
    expect(find.byKey(const ValueKey('ultra-nav')), findsOneWidget);
    await _end(t);
  });
}
