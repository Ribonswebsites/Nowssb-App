import 'dart:math' as math;
import 'dart:async';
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


/// Pump animation frames until the equalizer shows clearly tall, varied
/// bars, so the playing screenshot catches the motion mid-dance.
Future<void> _pumpUntilEqTall(WidgetTester t, Finder eq) async {
  for (var k = 0; k < 40; k++) {
    await t.pump(const Duration(milliseconds: 60));
    final hs = <double>[
      for (final e in find.descendant(of: eq, matching: find.byType(Container)).evaluate())
        (e.renderObject as RenderBox).size.height,
    ];
    if (hs.isEmpty) continue;
    final mx = hs.reduce(math.max);
    final mn = hs.reduce(math.min);
    if (mx >= 14 && mx - mn >= 4) return;
  }
}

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
        child: Stack(
          children: [
            NormalStoreHost(
              child: RepaintBoundary(key: _capKey, child: child!),
            ),
            const Positioned.fill(child: MiniExpandDock()),
          ],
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

  Future<void> precacheArt(WidgetTester t) async {
    await t.runAsync(() async {
      final ctx = t.element(find.byType(NavShell));
      await precacheImage(const AssetImage(kMiniExpandTileAsset), ctx);
    });
  }

  Future<Rect> openTile(WidgetTester t) async {
    await _startSession();
    await _settle(t);
    expect(find.byType(MiniPlayerPill), findsOneWidget);
    final pillRect = t.getRect(find.byType(MiniPlayerPill));
    await precacheArt(t);
    await t.tap(find.byKey(const ValueKey('mini-player-stack')));
    await _settle(t);
    expect(find.byType(MiniExpandTile), findsOneWidget);
    return pillRect;
  }

  /// The tile grows in place: its bar is the mini player's exact rect, it
  /// stays above the bottom nav, and the original pill is hidden.
  void expectInPlace(WidgetTester t, Rect pillRect) {
    final tile = t.getRect(find.byType(MiniExpandTile));
    expect(tile.bottom, closeTo(pillRect.bottom, 2));
    expect(tile.left, lessThan(pillRect.left + 1));
    expect(tile.right, greaterThan(pillRect.right - 2));
    expect(tile.top, greaterThan(60));
    // Nav labels sit below the tile: no overlap with the bottom nav.
    final navTop = t.getRect(find.text('Home').last).top;
    expect(tile.bottom, lessThan(navTop - 8));
    expect(miniExpandOpen.value, isTrue);
    final hidden = t.widget<Opacity>(find.ancestor(
        of: find.byType(MiniPlayerPill), matching: find.byType(Opacity)).first);
    expect(hidden.opacity, 0);
  }

  testWidgets('expand grows the tile in place and outside tap closes it', (t) async {
    await _pumpShell(t, const Size(390, 844), 1);
    await _startSession();
    await _settle(t);
    await precacheArt(t);
    await _settle(t);
    await _capture(t, 'mini_player_390.png');
    final pillRect = t.getRect(find.byType(MiniPlayerPill));
    await t.tap(find.byKey(const ValueKey('mini-player-stack')));
    await _settle(t);
    expect(find.byType(MiniExpandTile), findsOneWidget);
    expectInPlace(t, pillRect);
    await _capture(t, 'step1_tile_390.png');
    await t.tap(find.byKey(const Key('mini-expand-collapse')));
    await _settle(t);
    expect(find.byType(MiniExpandTile), findsNothing);
    expect(miniExpandOpen.value, isFalse);
  });

  testWidgets('back and swipe down close the tile', (t) async {
    await _pumpShell(t, const Size(390, 844), 1);
    await openTile(t);
    await t.tap(find.byKey(const Key('mini-expand-collapse')));
    await _settle(t);
    expect(find.byType(MiniExpandTile), findsNothing);
    await t.tap(find.byKey(const ValueKey('mini-player-stack')));
    await _settle(t);
    expect(find.byType(MiniExpandTile), findsOneWidget);
    await t.fling(find.byKey(const Key('mini-expand-title')), const Offset(0, 200), 1200);
    await _settle(t);
    expect(find.byType(MiniExpandTile), findsNothing);
  });

  testWidgets('tile does not open the deleted full page', (t) async {
    await _pumpShell(t, const Size(390, 844), 1);
    await openTile(t);
    await t.tap(find.byKey(const Key('mini-expand-listen')));
    await _settle(t);
    expect(find.byType(MiniExpandTile), findsOneWidget);
    expect(find.text('Volume'), findsNothing);
    expect(find.text('Theme'), findsNothing);
  });

  testWidgets('tile fits 360px at 1.3x text', (t) async {
    final prev = FlutterError.onError;
    FlutterError.onError = (d) {
      // ignore: avoid_print
      print(d.toString());
      prev?.call(d);
    };
    addTearDown(() => FlutterError.onError = prev);
    await _pumpShell(t, const Size(360, 800), 1.3);
    final pillRect = await openTile(t);
    expect(t.takeException(), isNull);
    expectInPlace(t, pillRect);
    await _settle(t);
    await _capture(t, 'step1_tile_360_1.3x.png');
    await t.tap(find.byKey(const Key('mini-expand-listen')));
    await _settle(t);
    expect(find.byType(MiniExpandTile), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('phone bar: expand, outside tap, full player returns to the bar',
      (t) async {
    await _pumpShell(t, const Size(390, 844), 1);
    await _startSession();
    await _settle(t);
    await precacheArt(t);
    // Collapsed state is the horizontal bar: no moss stack plus.
    expect(find.byKey(const ValueKey('mini-player-bar')), findsOneWidget);
    expect(find.byKey(const ValueKey('mini-player-plus')), findsNothing);
    final bar = t.getRect(find.byKey(const ValueKey('mini-player-bar')));
    expect(bar.width, greaterThan(bar.height * 2));

    // Play from the bar.
    final gate = Completer<bool>();
    WordVoice.debugPlay = (w, stopped) => gate.future;
    await t.tap(find.byKey(const ValueKey('mini-player-bar-play')));
    await t.pump(const Duration(milliseconds: 300));
    expect(PlaybackSession.instance.playing, isTrue);
    expect(find.text('Playing · NowssB'), findsOneWidget);
    await _pumpUntilEqTall(t, find.byKey(const ValueKey('mini-player-bar-eq')));
    await _capture(t, 'collapsed_bar_playing_390.png');

    // Expand button opens the ANANDA-style card.
    await t.tap(find.byKey(const ValueKey('mini-player-bar-expand')));
    await _settle(t);
    expect(find.byType(MiniExpandTile), findsOneWidget);
    expect(find.byKey(const Key('mini-expand-listen')), findsOneWidget);
    expect(find.byKey(const Key('mini-expand-collapse')), findsOneWidget);
    await _pumpUntilEqTall(t, find.byKey(const Key('mini-expand-bar-eq')));
    await _capture(t, 'expanded_card_playing_390.png');

    // Collapse button returns to the bar. The tile is not a route, so it
    // stays above whatever page is open until it is folded.
    await t.tap(find.byKey(const ValueKey('mini-player-stack')));
    await _settle(t);
    expect(find.byType(MiniExpandTile), findsOneWidget);
    await t.tap(find.byKey(const Key('mini-expand-collapse')));
    await _settle(t);
    expect(find.byType(MiniExpandTile), findsNothing);
    expect(find.byKey(const ValueKey('mini-player-bar')), findsOneWidget);

    // Listen no longer opens the deleted full page. The bar stays available.
    await t.tap(find.byKey(const ValueKey('mini-player-bar-expand')));
    await _settle(t);
    await t.tap(find.byKey(const Key('mini-expand-listen')));
    await _settle(t);
    expect(find.byType(MiniExpandTile), findsOneWidget);
    expect(find.text('Afternoon Session'), findsNothing);
    await t.tap(find.byKey(const Key('mini-expand-collapse')));
    await _settle(t);

    // And it can expand again.
    await t.tap(find.byKey(const ValueKey('mini-player-bar-expand')));
    await _settle(t);
    expect(find.byType(MiniExpandTile), findsOneWidget);
    await t.tap(find.byKey(const Key('mini-expand-collapse')));
    await _settle(t);

    // Close dismisses the mini player.
    await t.tap(find.byKey(const ValueKey('mini-player-bar-close')));
    await _settle(t);
    expect(PlaybackSession.instance.showPill, isFalse);
    gate.complete(false);
    WordVoice.debugPlay = (w, stopped) async => false;
    await PlaybackSession.instance.pause();
  });
}
