import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/models.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/data/word_voice.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/music_picker_sheet.dart';
import 'package:nowssb/screens/practice_player.dart';
import 'package:nowssb/screens/sotto/sotto_home.dart';
import 'package:nowssb/screens/sotto/sotto_kit.dart';
import 'package:nowssb/shell/nav_shell.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/offline_google_fonts.dart';

const _outDir = '/workspace/player-home-v2';
final _shotKey = GlobalKey();

Word _word(String name, String deva) => Word(
      key: name.toLowerCase(),
      word: name,
      deva: deva,
      translit: name,
      phonetic: name,
      meaning: 'Daily sound practice word.',
      origin: 'Studio',
      benefit: '',
      tip: 'Speak clearly.',
      mistake: '',
      mouthPos: '',
      organ: '',
      resonance: '',
      parts: const [],
      categories: const ['Daily'],
      time: 'morning',
      gender: 'all',
      img: '',
      audioMale: '',
      audioFemale: '',
      price: 0,
    );

Future<void> _loadFonts() async {
  final gf = File('test/fonts/DMSans.ttf');
  if (gf.existsSync()) {
    final bytes = ByteData.sublistView(gf.readAsBytesSync());
    await (FontLoader('DM Sans')..addFont(Future.value(bytes))).load();
    await (FontLoader('DMSans')..addFont(Future.value(bytes))).load();
  }
  final dm = FontLoader('DM Sans');
  for (final n in ['Regular', 'Medium', 'Bold', 'ExtraBold']) {
    final file = File('assets/icons/DMSans-$n.ttf');
    if (file.existsSync()) {
      dm.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
    }
  }
  await dm.load();
  for (final mi in [
    '/workspace/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    '/workspace/flutter-sdk/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    '/home/box/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  ]) {
    if (File(mi).existsSync()) {
      await (FontLoader('MaterialIcons')
            ..addFont(
              Future.value(ByteData.sublistView(File(mi).readAsBytesSync())),
            ))
          .load();
      break;
    }
  }
}

Widget _wrap(Widget child, {double textScale = 1.0}) {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData.dark(useMaterial3: true).copyWith(
      textTheme: ThemeData.dark().textTheme.apply(fontFamily: 'DM Sans'),
    ),
    builder: (context, w) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(textScale)),
      child: w!,
    ),
    home: RepaintBoundary(
      key: _shotKey,
      child: NavScope(go: (_) {}, child: child),
    ),
  );
}

Future<void> _saveShot(WidgetTester t, String fileName) async {
  await t.runAsync(() async {
    final boundary =
        _shotKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final img = await boundary.toImage(pixelRatio: 2.0);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    Directory(_outDir).createSync(recursive: true);
    File('$_outDir/$fileName').writeAsBytesSync(data!.buffer.asUint8List());
  });
}

Future<void> _pumpFrames(WidgetTester t, int n) async {
  for (var i = 0; i < n; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 25)));
    await t.pump(const Duration(milliseconds: 80));
  }
}

void main() {
  final sampleWord = _word('Konnichiwa', 'こんにちは');
  final sampleWords = [
    sampleWord,
    _word('Ohayo', 'おはよう'),
    _word('Manaat', 'मनात'),
  ];

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await setUpOfflineGoogleFonts();
    await _loadFonts();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('flutter_tts'),
      (_) async => 1,
    );
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    WordVoice.debugPlay = (w, stopped) async {
      for (var i = 0; i < 12 && !stopped(); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      return true;
    };
  });

  tearDown(() {
    VideoPool.instance.debugDropAll();
    WordVoice.debugPlay = null;
  });

  testWidgets('Player Home v2 renders Slide 4 hero and full options deck + captures PNGs', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    bool playing = false;
    bool shuffle = false;
    bool loop = false;
    bool liked = false;
    int stage = 1;
    double vol = 0.85;

    await tester.pumpWidget(
      _wrap(
        StatefulBuilder(
          builder: (context, setState) => Scaffold(
            backgroundColor: kSottoBg,
            body: SottoHome(
              currentWord: sampleWord,
              playing: playing,
              stageNumber: stage,
              stages: const [1, 2, 3],
              shuffle: shuffle,
              loop: loop,
              liked: liked,
              volume: vol,
              learnedPercent: 78,
              onTogglePlay: () => setState(() => playing = !playing),
              onToggleShuffle: () => setState(() => shuffle = !shuffle),
              onToggleLoop: () => setState(() => loop = !loop),
              onToggleLike: () => setState(() => liked = !liked),
              onSelectStage: (n) => setState(() => stage = n),
              onVolumeChanged: (v) => setState(() => vol = v),
            ),
          ),
        ),
      ),
    );
    await _pumpFrames(tester, 8);

    // Core Slide 4 elements present
    expect(find.byKey(const ValueKey('player-home-dropdown')), findsOneWidget);
    expect(find.byKey(const ValueKey('player-home-title')), findsOneWidget);
    expect(find.byKey(const ValueKey('player-home-pct')), findsOneWidget);
    expect(find.byKey(const ValueKey('player-home-orb')), findsOneWidget);
    expect(find.byKey(const ValueKey('player-home-btn-stages')), findsOneWidget);
    expect(find.byKey(const ValueKey('player-home-btn-live')), findsOneWidget);
    expect(find.byKey(const ValueKey('player-home-btn-music')), findsOneWidget);
    expect(find.byKey(const ValueKey('player-home-btn-options')), findsOneWidget);
    expect(find.byKey(const ValueKey('player-home-more-bar')), findsOneWidget);
    expect(find.byKey(const ValueKey('player-home-status')), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Capture first viewport PNG (dot-for-dot Slide 4)
    await _saveShot(tester, 'built-player-home.png');

    // Tap orb -> toggles playing state
    await tester.tap(find.byKey(const ValueKey('player-home-orb')));
    await _pumpFrames(tester, 2);
    expect(playing, isTrue);

    // Scroll down to Options Deck & capture PNG
    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -760));
    await _pumpFrames(tester, 6);
    expect(tester.takeException(), isNull);
    await _saveShot(tester, 'built-player-home-options.png');

    // Verify transport + stage + all 7 music beds + Fashion/Player options exist
    expect(find.byKey(const ValueKey('player-home-opt-shuffle')), findsOneWidget);
    expect(find.byKey(const ValueKey('player-home-opt-loop')), findsOneWidget);
    expect(find.byKey(const ValueKey('player-home-opt-like')), findsOneWidget);
    for (final s in [1, 2, 3]) {
      expect(find.byKey(ValueKey('player-home-stage-$s')), findsOneWidget);
    }
    for (final b in kMusicBeds) {
      expect(find.byKey(ValueKey('player-home-bed-${b.id}')), findsOneWidget);
    }

    // Interact with Stage 2 and Bansuri music bed
    await tester.tap(find.byKey(const ValueKey('player-home-stage-2')));
    await _pumpFrames(tester, 2);
    expect(stage, 2);

    await tester.tap(find.byKey(const ValueKey('player-home-bed-bansuri')));
    await _pumpFrames(tester, 2);
    expect(Settings.instance.stageBed, 'bansuri');

    // Scroll further to check Explore NowssB shortcuts
    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -520));
    await _pumpFrames(tester, 4);
    for (final k in [
      'opt-live-practice',
      'opt-meaning',
      'opt-sound-library',
      'opt-queue',
      'opt-routine',
      'opt-request-word',
      'opt-player-settings',
      'opt-store',
      'opt-quotes',
      'opt-daily-tasks',
      'opt-trending',
      'opt-coach',
      'opt-ebooks',
      'opt-app-settings',
      'opt-home-menu',
    ]) {
      expect(find.byKey(ValueKey(k)), findsOneWidget, reason: k);
    }
    expect(tester.takeException(), isNull);
  });

  for (final (w, h, scale) in [
    (360.0, 780.0, 1.0),
    (360.0, 780.0, 1.3),
    (390.0, 844.0, 1.0),
    (1024.0, 768.0, 1.0),
  ]) {
    testWidgets('Player Home v2 zero overflow at ${w.toInt()}x${h.toInt()} @${scale}x', (tester) async {
      tester.view.physicalSize = Size(w, h);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _wrap(
          Scaffold(
            backgroundColor: kSottoBg,
            body: SottoHome(
              currentWord: sampleWord,
              learnedPercent: 78,
              bottomInset: 78,
            ),
          ),
          textScale: scale,
        ),
      );
      await _pumpFrames(tester, 4);
      expect(find.byKey(const ValueKey('sotto-home')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('PracticePlayerScreen wires live state into SottoHome tab', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _wrap(
        PracticePlayerScreen(
          words: sampleWords,
          title: 'Daily Practice',
          showIntro: false,
        ),
      ),
    );
    await _pumpFrames(tester, 8);
    await tester.tap(find.byKey(const ValueKey('player-suite-tab-home')));
    await _pumpFrames(tester, 5);
    expect(find.byKey(const ValueKey('player-home-orb')), findsOneWidget);
    expect(find.byKey(const ValueKey('player-home-title')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
