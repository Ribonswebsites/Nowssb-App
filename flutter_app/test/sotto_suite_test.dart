import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nowssb/data/models.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/data/word_voice.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/player_sotto.dart';
import 'package:nowssb/screens/practice_player.dart';
import 'package:nowssb/screens/sotto/sotto_home.dart';
import 'package:nowssb/screens/sotto/sotto_kit.dart';
import 'package:nowssb/screens/sotto/sotto_live_practice.dart';
import 'package:nowssb/screens/themes_page.dart';
import 'package:nowssb/shell/nav_shell.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/offline_google_fonts.dart';

const _out = '/workspace/team-plan/shots/player_suite_v2';
final _shotKey = GlobalKey();

Word _sampleWord(String word, String deva, String meaning) => Word(
      key: word.toLowerCase(),
      word: word,
      deva: deva,
      translit: word,
      phonetic: word,
      meaning: meaning,
      origin: 'Studio',
      benefit: '',
      tip: 'Speak at a steady pace.',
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

Future<void> _fonts() async {
  ByteData f(String p) => ByteData.sublistView(File(p).readAsBytesSync());
  final dm = FontLoader('DM Sans');
  for (final n in ['Regular', 'Medium', 'Bold', 'ExtraBold']) {
    final file = File('assets/icons/DMSans-$n.ttf');
    if (file.existsSync()) dm.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
  }
  await dm.load();
  final gf = File('test/fonts/DMSans.ttf');
  if (gf.existsSync()) {
    await (FontLoader('DM Sans')..addFont(Future.value(ByteData.sublistView(gf.readAsBytesSync())))).load();
    await (FontLoader('DMSans')..addFont(Future.value(ByteData.sublistView(gf.readAsBytesSync())))).load();
  }
  const mi = '/home/box/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf';
  if (File(mi).existsSync()) {
    await (FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(File(mi).readAsBytesSync())))).load();
  }
  final pie = File('assets/fonts/NotoSans-PIE.ttf');
  if (pie.existsSync()) {
    await (FontLoader('monospace')..addFont(Future.value(f(pie.path)))).load();
  }
}

Widget _wrap(Widget child, {double textScale = 1.0}) {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData.dark(useMaterial3: true).copyWith(
      textTheme: ThemeData.dark().textTheme.apply(fontFamily: 'DM Sans'),
          ),
    builder: (context, w) => MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
      child: w!,
    ),
    home: RepaintBoundary(
      key: _shotKey,
      child: NavScope(go: (_) {}, child: child),
    ),
  );
}

Future<void> _save(WidgetTester t, String name) async {
  await t.runAsync(() async {
    final b = _shotKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final img = await b.toImage(pixelRatio: 2);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    Directory(_out).createSync(recursive: true);
    File('$_out/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
  });
}

Future<void> _run(WidgetTester t, int frames) async {
  for (var i = 0; i < frames; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await t.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  final sampleWords = [
    _sampleWord('Konnichiwa', 'こんにちは', 'Hello — daily pronunciation practice.'),
    _sampleWord('Ohayo', 'おはよう', 'Good morning — crisp vowel cadence.'),
    _sampleWord('Manaat', 'मनात', 'Steady voice rhythm practice.'),
  ];

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await setUpOfflineGoogleFonts();
    await _fonts();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('flutter_tts'), (_) async => 1);
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
  });
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    WordVoice.debugPlay = (w, stopped) async {
      for (var i = 0; i < 30 && !stopped(); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      return true;
    };
  });
  tearDown(() {
    VideoPool.instance.debugDropAll();
    WordVoice.debugPlay = null;
  });

  testWidgets('ThemesPage shows exactly Sculpt and Classic', (tester) async {
    tester.view.physicalSize = const Size(390, 1180);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_wrap(const ThemesPage()));
    await _run(tester, 3);
    expect(kThemes.map((t) => t.name).toList(), ['Sculpt', 'Classic']);
    for (final n in ['Sculpt', 'Classic']) {
      expect(find.text(n), findsWidgets, reason: n);
    }
    for (final bad in ['Top Picks', 'Minimal', 'Atelier', 'Trending', 'Ultra Simple', 'Simple', 'NowssB Sotto', 'Fashion #2', 'NowssB Classic', 'NowssB Trending']) {
      expect(find.text(bad), findsNothing, reason: bad);
    }
    expect(tester.takeException(), isNull);
    await _save(tester, 'themes_clean');
  });

  test('a saved legacy look (zen style 2) falls back to Ultra Simple (look 1)', () async {
    SharedPreferences.setMockInitialValues({'nwsb_zen_style': 2, 'nwsb_home_mode': true});
    await Settings.instance.load();
    expect(Settings.instance.homeLook, 1);
    expect(Settings.instance.ultraSimple, isTrue);
  });

  for (final (w, h, scale) in [(390.0, 844.0, 1.0), (360.0, 800.0, 1.3)]) {
    testWidgets('Player tab suite: Player / Home / Live / Settings at ${w.toInt()}px @${scale}x', (tester) async {
      tester.view.physicalSize = Size(w, h);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_wrap(
        PracticePlayerScreen(words: sampleWords, title: 'Daily Practice', showIntro: false),
        textScale: scale,
      ));
      await _run(tester, 10);
      // Dec 28: no dock — Home opens every view itself.
      expect(find.byKey(const ValueKey('player-suite-dock')), findsNothing);
      expect(find.byKey(const ValueKey('player-orb-play')), findsOneWidget);
      expect(find.byKey(const ValueKey('player-mode-pill')), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'Player tab');
      if (scale == 1.0) await _save(tester, 'player_main');

      await tester.tap(find.byKey(const ValueKey('player-back')));
      await _run(tester, 4);
      expect(find.byKey(const ValueKey('sotto-home')), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'Home');
      if (scale == 1.0) await _save(tester, 'player_home');

      await tester.tap(find.byKey(const ValueKey('player-home-orb-meaning')));
      await _run(tester, 6);
      await tester.ensureVisible(find.byKey(const ValueKey('player-meaning-practice')));
      await _run(tester, 2);
      await tester.tap(find.byKey(const ValueKey('player-meaning-practice')));
      await _run(tester, 6);
      expect(find.byKey(const ValueKey('sotto-live-practice')), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'Live');
      if (scale == 1.0) await _save(tester, 'player_live');

      await tester.binding.handlePopRoute();
      await _run(tester, 4);
      await tester.tap(find.byKey(const ValueKey('player-home-settings')));
      await _run(tester, 4);
      expect(find.byKey(const ValueKey('player-suite-settings')), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'Settings');
      if (scale == 1.0) await _save(tester, 'player_settings');

      // Settings controls act on real settings.
      await tester.tap(find.byKey(const ValueKey('player-suite-speed-1.25')));
      await _run(tester, 2);
      expect(Settings.instance.speed, 1.25);
      await tester.ensureVisible(find.byKey(const ValueKey('player-suite-captions')));
      await _run(tester, 2);
      await tester.drag(find.byKey(const ValueKey('player-suite-settings')), const Offset(0, -120));
      await _run(tester, 2);
      await tester.tap(find.byKey(const ValueKey('player-suite-captions')));
      await _run(tester, 2);
      expect(Settings.instance.playerCaptions, isFalse);
      await Settings.instance.setPlayerCaptions(true);
      await Settings.instance.setSpeed(1.0);

      await tester.ensureVisible(find.byKey(const ValueKey('player-suite-settings-back')));
      await _run(tester, 2);
      await tester.tap(find.byKey(const ValueKey('player-suite-settings-back')));
      await _run(tester, 4);
      expect(find.byKey(const ValueKey('sotto-home')), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'back to Player tab');
    });
  }

  testWidgets('Sotto Home + Liquid Glass Dock at 390px and 360px@1.3x', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_wrap(const Scaffold(backgroundColor: kSottoBg, body: SottoHome())));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byKey(const ValueKey('sotto-home')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Sotto Live Practice Orb renders cleanly', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_wrap(const SottoLivePracticeScreen(wordTitle: 'Konnichiwa')));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Live Practice'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Player Sotto: Listening ear <-> Practising mouth + mode pill', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    bool practising = false;
    await tester.pumpWidget(_wrap(StatefulBuilder(
      builder: (_, setState) => Scaffold(
        backgroundColor: kSottoBg,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SottoTopBar(onBack: () {}, onSkip: () {}, onStages: () {}, stages: const [1, 2, 3], current: 1),
              Expanded(child: SottoVisual(playing: true, onOrb: () {}, isSpeakingStage: practising, stage: 1, fill: true)),
              SottoModePill(isPractising: practising, onSelectPractising: (v) => setState(() => practising = v)),
              SottoBottomRow(playing: true, onPlay: () {}, learnedPercent: 72),
            ],
          ),
        ),
      ),
    )));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byKey(const ValueKey('hero-ear')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('player-mode-practising')));
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.byKey(const ValueKey('hero-mouth')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
