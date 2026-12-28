import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/content.dart';
import 'package:nowssb/data/playback_session.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/data/word_voice.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/mini_expand_page.dart';
import 'package:nowssb/screens/store/normal_store/normal_store_theme.dart';
import 'package:nowssb/shell/nav_shell.dart';
import 'package:nowssb/widgets/mini_player_pill.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';
import 'support/test_fonts.dart';

const _shotsDir = String.fromEnvironment('SHOTS');
final _capKey = GlobalKey();

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.pump(const Duration(milliseconds: 120));
  }
}

Future<void> _capture(WidgetTester t, String filename) async {
  if (_shotsDir.isEmpty) return;
  final boundary = _capKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await boundary.toImage(pixelRatio: 2);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    final dir = Directory(_shotsDir)..createSync(recursive: true);
    File(dir.path + '/' + filename).writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Future<void> _pumpShell(WidgetTester t, Size size, double scale) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      builder: (c, child) => MediaQuery(
        data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)),
        child: NormalStoreHost(
          child: RepaintBoundary(key: _capKey, child: child!),
        ),
      ),
      home: const NavShell(),
    ),
  );
  await _settle(t);
}

Future<void> _startSession() async {
  final lib = ContentStore.instance.clientWords.isNotEmpty
      ? ContentStore.instance.clientWords
      : ContentStore.instance.library;
  await PlaybackSession.instance.start(
    words: lib.take(8).toList(),
    title: 'NowssB Words',
    index: 0,
    autoplay: false,
  );
  PlaybackSession.instance.minimize();
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await setUpHomeRender();
    await loadRoboto();
    await setUpOfflineGoogleFonts();
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('flutter_tts'), (_) async => 1);
    WordVoice.debugPlay = (w, stopped) async => false;
    SharedPreferences.setMockInitialValues({});
    await ContentStore.instance.start();
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'nwsb_terms_word': '1',
      'nwsb_terms_meaning': '1',
      'nwsb_terms_hub': '1',
    });
    await Settings.instance.load();
    await Settings.instance.setHomeLook(1);
  });

  tearDown(() async {
    await PlaybackSession.instance.dismiss();
  });

  Future<void> openTile(WidgetTester t) async {
    await _startSession();
    await _settle(t);
    expect(find.byType(MiniPlayerPill), findsOneWidget);
    await t.tap(find.byIcon(Icons.open_in_full_rounded));
    await _settle(t);
    expect(find.byType(MiniExpandTile), findsOneWidget);
  }

  testWidgets('expand opens the compact tile and outside tap closes it', (t) async {
    await _pumpShell(t, const Size(390, 844), 1);
    await _startSession();
    await _settle(t);
    await t.runAsync(() async {
      final ctx = t.element(find.byType(NavShell));
      await precacheImage(const AssetImage('assets/images/mini_expand_tile.png'), ctx);
    });
    await _settle(t);
    await _capture(t, 'mini_player_390.png');
    await t.tap(find.byIcon(Icons.open_in_full_rounded));
    await _settle(t);
    expect(find.byType(MiniExpandTile), findsOneWidget);
    await t.runAsync(() async {
      final ctx = t.element(find.byType(MiniExpandTile));
      await precacheImage(const AssetImage('assets/images/mini_expand_tile.png'), ctx);
    });
    await _settle(t);
    await _capture(t, 'step1_tile_390.png');
    await t.tapAt(const Offset(12, 80));
    await _settle(t);
    expect(find.byType(MiniExpandTile), findsNothing);
  });

  testWidgets('back closes the compact tile', (t) async {
    await _pumpShell(t, const Size(390, 844), 1);
    await openTile(t);
    final nav = t.state<NavigatorState>(find.byType(Navigator).first);
    nav.pop();
    await _settle(t);
    expect(find.byType(MiniExpandTile), findsNothing);
  });

  testWidgets('tile opens the full page', (t) async {
    await _pumpShell(t, const Size(390, 844), 1);
    await openTile(t);
    await t.tap(find.byKey(const Key('mini-expand-listen')));
    await _settle(t);
    expect(find.byType(MiniExpandFullPage), findsOneWidget);
    expect(find.text('Volume'), findsOneWidget);
    expect(find.text('Theme'), findsOneWidget);
    await t.runAsync(() async {
      final ctx = t.element(find.byType(MiniExpandFullPage));
      await precacheImage(const AssetImage('assets/images/mini_expand_full.jpg'), ctx);
    });
    await _settle(t);
    await _capture(t, 'step2_full_390.png');
  });

  testWidgets('tile and full page fit 360px at 1.3x text', (t) async {
    final prev = FlutterError.onError;
    FlutterError.onError = (d) {
      // ignore: avoid_print
      print(d.toString());
      prev?.call(d);
    };
    addTearDown(() => FlutterError.onError = prev);
    await _pumpShell(t, const Size(360, 780), 1.3);
    await openTile(t);
    final ex = t.takeException();
    if (ex != null) {
      // ignore: avoid_print
      print('EX360 $ex');
    }
    expect(ex, isNull);
    await _settle(t);
    await _capture(t, 'step1_tile_360.png');
    await t.tap(find.byKey(const Key('mini-expand-listen')));
    await _settle(t);
    expect(find.byType(MiniExpandFullPage), findsOneWidget);
    expect(t.takeException(), isNull);
    await _settle(t);
    await _capture(t, 'step2_full_360.png');
  });
}
