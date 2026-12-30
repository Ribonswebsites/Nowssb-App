import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/content.dart';
import 'package:nowssb/data/entitlements.dart';
import 'package:nowssb/data/playback_session.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/practice_player.dart';
import 'package:nowssb/shell/nav_shell.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/client_words_fixture.dart';
import 'support/offline_google_fonts.dart';
import 'support/shot_dir.dart';
import 'support/test_fonts.dart';

final _out = shotDir('quick_tab');
final _shotKey = GlobalKey();

Future<void> _shot(WidgetTester t, String name) async {
  await t.runAsync(() async {
    final b = _shotKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final img = await b.toImage(pixelRatio: 2.0);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    Directory(_out).createSync(recursive: true);
    File('$_out/$name').writeAsBytesSync(data!.buffer.asUint8List());
  });
}

Future<void> _frames(WidgetTester t, int n) async {
  for (var i = 0; i < n; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 80));
  }
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await setUpOfflineGoogleFonts();
    await loadDmSans();
    await loadMaterialIcons();
    await loadTestFont('Outfit', [
      'assets/google_fonts/Outfit-Light.ttf',
      'assets/google_fonts/Outfit-Regular.ttf',
      'assets/google_fonts/Outfit-Medium.ttf',
    ]);
    await loadTestFont('Noto Sans Devanagari', [
      'assets/fonts/NotoSansDevanagari-Regular.ttf',
    ]);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('flutter_tts'), (_) async => 1);
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
  });

  setUp(() {
    PracticePlayerScreen.initialSuiteTab = 1;
    SharedPreferences.setMockInitialValues({});
    PlaybackSession.instance.setLoop(false);
    ContentStore.instance.debugSetClientWords(clientWordItems());
    Entitlements.instance.debugSet(
      uid: 'quick-tab',
      tier: 'resonance',
      until: DateTime.now().add(const Duration(days: 30)),
    );
  });

  tearDown(() => VideoPool.instance.debugDropAll());

  Widget app(Widget child) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: Brightness.dark,
          fontFamily: 'DM Sans',
          fontFamilyFallback: const ['Noto Sans Devanagari'],
        ),
        builder: (context, w) => RepaintBoundary(key: _shotKey, child: w!),
        home: NavScope(go: (_) {}, child: child),
      );

  for (final spec in [
    (const Size(390, 844), '390'),
    (const Size(360, 800), '360'),
    (const Size(412, 915), '412'),
  ]) {
    testWidgets('Quick tab ${spec.$2}', (tester) async {
      tester.view.physicalSize = spec.$1;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.runAsync(() => ContentStore.instance.start());
      final lib = ContentStore.instance.library;
      await tester.pumpWidget(app(
        PracticePlayerScreen(words: lib, title: 'Daily Practice', showIntro: false),
      ));
      await _frames(tester, 10);
      expect(find.byKey(const ValueKey('player-home-quick')), findsOneWidget);
      expect(find.text('Quick'), findsOneWidget);
      await _shot(tester, 'player_${spec.$2}.png');

      await tester.tap(find.byKey(const ValueKey('player-home-quick')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await _frames(tester, 4);
      expect(find.byKey(const ValueKey('player-quick-tab')), findsOneWidget);
      expect(find.text('Starter'), findsOneWidget);
      expect(find.text('Resonance'), findsOneWidget);
      expect(find.text('Premium'), findsNothing);
      expect(find.byKey(const ValueKey('player-quick-headline')), findsOneWidget);
      expect(find.byKey(const ValueKey('player-quick-confirm')), findsOneWidget);
      for (final l in ['Loop', 'Shuffle', 'Sounds', 'Stage', 'Meaning', 'Routine']) {
        expect(find.text(l), findsOneWidget, reason: l);
      }
      await _shot(tester, 'quick_${spec.$2}.png');

      await tester.tap(find.byKey(const ValueKey('player-quick-petal-loop')));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.textContaining('On Loop'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('player-quick-confirm')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Turn Loop Off'), findsOneWidget);
      expect(PlaybackSession.instance.loop, isTrue);
      await _shot(tester, 'quick_loop_${spec.$2}.png');
      expect(tester.takeException(), isNull);

      await tester.tap(find.byKey(const ValueKey('player-quick-mode-starter')));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Play'), findsOneWidget);
      expect(find.text('Shuffle'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('player-quick-mode-resonance')));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Shuffle'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('player-quick-petal-sounds')));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.byKey(const ValueKey('player-quick-confirm')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await _frames(tester, 6);
      await _shot(tester, 'after_sounds_${spec.$2}.png');
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Quick tab closes on logo and back', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.runAsync(() => ContentStore.instance.start());
    await tester.pumpWidget(app(
      PracticePlayerScreen(words: ContentStore.instance.library, title: 'Daily Practice', showIntro: false),
    ));
    await _frames(tester, 10);
    await tester.tap(find.byKey(const ValueKey('player-home-quick')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const ValueKey('player-quick-tab')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('player-quick-back')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const ValueKey('player-quick-tab')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('player-home-quick')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const ValueKey('player-quick-tab')), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const ValueKey('player-quick-tab')), findsNothing);
    expect(find.byKey(const ValueKey('player-home-orb')), findsOneWidget);
  });
}
