// Player rebuild (Ribon, Dec 28): single-screen Player Home with four prism
// orbs and a Settings button (no dock, no scroll), prism Listening /
// Practising heroes, and the DYCp1ScDMvB-styled Settings, Library,
// Stage & Sound and Meaning views. Captures review PNGs.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/app_haptics.dart';
import 'package:nowssb/data/models.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/data/word_voice.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/player_dycp_sheets.dart';
import 'package:nowssb/screens/player_settings.dart';
import 'package:nowssb/screens/player_settings_view.dart';
import 'package:nowssb/screens/practice_player.dart';
import 'package:nowssb/screens/sotto/sotto_home.dart';
import 'package:nowssb/screens/sotto/sotto_kit.dart';
import 'package:nowssb/shell/nav_shell.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/offline_google_fonts.dart';

const _outDir = '/workspace/team-plan/shots/player_dycp';
final _shotKey = GlobalKey();

Word _word(String name, String deva, String meaning) => Word(
      key: name.toLowerCase(),
      word: name,
      deva: deva,
      translit: name,
      phonetic: name,
      meaning: meaning,
      origin: 'Sanskrit',
      benefit: '',
      tip: '',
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
  Future<void> family(String name, List<String> files) async {
    final l = FontLoader(name);
    var any = false;
    for (final f in files) {
      final file = File(f);
      if (file.existsSync()) {
        l.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
        any = true;
      }
    }
    if (any) await l.load();
  }

  await family('Outfit', [
    for (final w in ['Light', 'Regular', 'Medium', 'SemiBold', 'Bold'])
      'assets/google_fonts/Outfit-$w.ttf',
  ]);
  await family('DM Sans', [
    for (final w in ['Regular', 'Medium', 'Bold'])
      'assets/google_fonts/DMSans-$w.ttf',
  ]);
  await family('Roboto', [
    for (final w in ['Regular', 'Medium', 'Bold'])
      '/home/box/flutter/bin/cache/artifacts/material_fonts/Roboto-$w.ttf',
  ]);
  await family('MaterialIcons', [
    '/home/box/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf'
  ]);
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
      child: RepaintBoundary(key: _shotKey, child: w!),
    ),
    home: NavScope(go: (_) {}, child: child),
  );
}

Future<void> _shot(WidgetTester t, String name) async {
  await t.runAsync(() async {
    final b =
        _shotKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final img = await b.toImage(pixelRatio: 2.0);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    Directory(_outDir).createSync(recursive: true);
    File('$_outDir/$name').writeAsBytesSync(data!.buffer.asUint8List());
  });
}

Future<void> _frames(WidgetTester t, int n) async {
  for (var i = 0; i < n; i++) {
    await t
        .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 80));
  }
}

void _size(WidgetTester t, Size s) {
  t.view.physicalSize = s;
  t.view.devicePixelRatio = 1.0;
  addTearDown(t.view.reset);
}

void main() {
  final words = [
    _word('Pitta', 'पित्त', 'Fire, transformation — a Sanskrit word'),
    _word('Vata', 'वात', 'Air and space — a Sanskrit word'),
    _word('Kapha', 'कफ', 'Earth and water — a Sanskrit word'),
    _word('Manaat', 'मनात', 'In the mind'),
    _word('Shanti', 'शान्ति', 'Peace, quiet'),
  ];

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await setUpOfflineGoogleFonts();
    await _loadFonts();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('flutter_tts'), (_) async => 1);
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
  });

  setUp(() {
    PracticePlayerScreen.initialSuiteTab = 1;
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

  Widget home({
    VoidCallback? onSettings,
    VoidCallback? onHow,
    VoidCallback? onQueue,
  }) =>
      Scaffold(
        backgroundColor: kSottoBg,
        body: SottoHome(
          currentWord: words.first,
          playing: false,
          stageNumber: 1,
          stages: const [1, 2, 3],
          shuffle: false,
          loop: false,
          liked: false,
          volume: .8,
          learnedPercent: 0,
          onOpenSettings: onSettings,
          onOpenPlayer: onHow,
          onOpenQueue: onQueue,
          onSelectStage: (_) {},
          onVolumeChanged: (_) {},
        ),
      );

  for (final spec in [
    (const Size(390, 844), 1.0, 'player_home_390.png'),
    (const Size(360, 800), 1.3, 'player_home_360_1.3x.png'),
  ]) {
    testWidgets(
        'Player Home is one screen: no dock, no scroll, 4 orbs (' +
            spec.$3 +
            ')', (tester) async {
      _size(tester, spec.$1);
      var settings = 0, how = 0, queue = 0;
      await tester.pumpWidget(_wrap(
        home(
            onSettings: () => settings++,
            onHow: () => how++,
            onQueue: () => queue++),
        textScale: spec.$2,
      ));
      await _frames(tester, 10);
      expect(tester.takeException(), isNull);
      expect(find.byType(SingleChildScrollView), findsNothing);
      expect(find.text('NOW PLAYING'), findsNothing);
      expect(find.text('EXPLORE NOWSSB'), findsNothing);
      expect(find.byKey(const ValueKey('player-suite-dock')), findsNothing);
      for (final k in ['how', 'stage', 'library', 'meaning']) {
        expect(find.byKey(ValueKey('player-home-orb-$k')), findsOneWidget);
      }
      expect(
          find.byKey(const ValueKey('player-home-hero-video')), findsOneWidget);
      await _shot(tester, spec.$3);
      await tester.tap(find.byKey(const ValueKey('player-home-settings')));
      await tester.tap(find.byKey(const ValueKey('player-home-orb-how')));
      await tester.tap(find.byKey(const ValueKey('player-home-orb-library')));
      await tester.pump();
      expect([settings, how, queue], [1, 1, 1]);

      // Orb 2: Stage & Sound sheet.
      await tester.tap(find.byKey(const ValueKey('player-home-orb-stage')));
      await _frames(tester, 6);
      expect(find.byKey(const ValueKey('player-stage-sound-sheet')),
          findsOneWidget);
      expect(tester.takeException(), isNull);
      if (spec.$2 == 1.0) await _shot(tester, 'player_stage_sound_390.png');
      await tester.tap(find.byKey(const ValueKey('player-stage-sound-vol-up')));
      await tester.pump();
      expect(find.text('90%'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('player-stage-sound-handle')));
      await _frames(tester, 6);
      expect(
          find.byKey(const ValueKey('player-stage-sound-sheet')), findsNothing);

      // Orb 4: Meaning sheet.
      await tester.tap(find.byKey(const ValueKey('player-home-orb-meaning')));
      await _frames(tester, 6);
      expect(
          find.byKey(const ValueKey('player-meaning-sheet')), findsOneWidget);
      expect(find.text('Fire, transformation — a Sanskrit word'), findsNothing);
      expect(find.text('A word to listen to and say.'), findsNothing);
      expect(tester.takeException(), isNull);
      if (spec.$2 == 1.0) await _shot(tester, 'player_meaning_390.png');
      await tester.tapAt(const Offset(10, 10));
      await _frames(tester, 6);
      expect(find.byKey(const ValueKey('player-meaning-sheet')), findsNothing);
    });
  }

  for (final spec in [
    (const Size(390, 844), 1.0, 'player_library_390.png'),
    (const Size(360, 800), 1.3, 'player_library_360_1.3x.png'),
  ]) {
    testWidgets('DYCp Library sheet (' + spec.$3 + ')', (tester) async {
      _size(tester, spec.$1);
      Word? played;
      await tester.pumpWidget(_wrap(
        Builder(
          builder: (context) => Scaffold(
            backgroundColor: Colors.black,
            body: Center(
              child: TextButton(
                key: const ValueKey('open'),
                onPressed: () => showDycpSheet(
                  context,
                  PlayerDycpLibrarySheet(
                    label: 'Morning routine',
                    words: words,
                    minutes: const {'pitta': 4, 'vata': 3},
                    currentKey: 'vata',
                    playing: true,
                    subtitleFor: (w) => '3 stages  ·  0:24',
                    artFor: playerCoverArtFor,
                    onPlay: (w) => played = w,
                    onOpenSoundLibrary: () {},
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
        textScale: spec.$2,
      ));
      await tester.tap(find.byKey(const ValueKey('open')));
      await _frames(tester, 10);
      expect(
          find.byKey(const ValueKey('routine-upnext-sheet')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await _shot(tester, spec.$3);
      await tester
          .ensureVisible(find.byKey(const ValueKey('routine-upnext-row-0')));
      await tester.tap(find.byKey(const ValueKey('routine-upnext-row-0')));
      expect(played?.key, 'pitta');
    });
  }

  for (final spec in [
    (const Size(390, 844), 1.0, 'player_settings_390.png'),
    (const Size(360, 800), 1.3, 'player_settings_360_1.3x.png'),
  ]) {
    testWidgets('DYCp Settings (' + spec.$3 + ')', (tester) async {
      _size(tester, spec.$1);
      await Settings.instance.setSpeed(1.0);
      await Settings.instance.setVoiceBoost(0);
      await Settings.instance.setStageMusic(true);
      await Settings.instance.setPlayerCaptions(true);
      var loop = false, shuffle = false, stages = 0, back = 0;
      await tester.pumpWidget(_wrap(
        StatefulBuilder(
          builder: (context, setState) => Scaffold(
            backgroundColor: Colors.black,
            body: PlayerSettingsView(
              loop: loop,
              onLoop: (v) => setState(() => loop = v),
              shuffle: shuffle,
              onShuffle: (v) => setState(() => shuffle = v),
              onOpenStages: () => stages++,
              onBack: () => back++,
              bottomInset: 0,
              stageLabel: 'Stage 1',
            ),
          ),
        ),
        textScale: spec.$2,
      ));
      await _frames(tester, 6);
      expect(tester.takeException(), isNull);
      await _shot(tester, spec.$3);
      if (spec.$2 != 1.0) {
        await tester.drag(
            find.byType(SingleChildScrollView), const Offset(0, -2000));
        await _frames(tester, 4);
        expect(tester.takeException(), isNull);
        await _shot(tester, 'player_settings_360_1.3x_bottom.png');
        return;
      }
      await tester.drag(
          find.byType(SingleChildScrollView), const Offset(0, -2000));
      await _frames(tester, 4);
      await _shot(tester, 'player_settings_390_bottom.png');
      await tester.drag(
          find.byType(SingleChildScrollView), const Offset(0, 4000));
      await _frames(tester, 2);

      Future<void> tapKey(String k) async {
        await tester.ensureVisible(find.byKey(ValueKey(k)));
        await tester.pump();
        await tester.tap(find.byKey(ValueKey(k)));
        await tester.pump(const Duration(milliseconds: 50));
      }

      await tapKey('player-suite-settings-back');
      expect(back, 1);
      await tapKey('player-suite-speed-1.25');
      expect(Settings.instance.speed, 1.25);
      await tapKey('player-suite-pace-down');
      expect(Settings.instance.speed, 1.0);
      await tapKey('player-suite-pace-up');
      expect(Settings.instance.speed, 1.25);
      await tapKey('player-suite-boost-card');
      expect(Settings.instance.voiceBoost, 6);
      await tapKey('player-suite-boost-up');
      expect(Settings.instance.voiceBoost, 12);
      await tapKey('player-suite-boost-0');
      expect(Settings.instance.voiceBoost, 0);
      await tapKey('player-suite-repeat');
      expect(loop, isTrue);
      await tapKey('player-suite-shuffle');
      expect(shuffle, isTrue);
      await tapKey('player-suite-stage-music');
      expect(Settings.instance.stageMusic, isFalse);
      await tapKey('player-suite-captions');
      expect(Settings.instance.playerCaptions, isFalse);
      final h = AppHaptics.soundOn;
      await tapKey('player-suite-haptics');
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
      expect(AppHaptics.soundOn, !h);
      await tapKey('player-suite-stage');
      expect(stages, 1);
      await tapKey('player-suite-more');
      await _frames(tester, 4);
      expect(find.byType(PlayerSettingsScreen), findsOneWidget);
    });
  }

  testWidgets(
      'PracticePlayerScreen: opens on Home, no dock, Listening & Practising heroes',
      (tester) async {
    _size(tester, const Size(390, 844));
    await tester.pumpWidget(_wrap(
      PracticePlayerScreen(
          words: words, title: 'Daily Practice', showIntro: false),
    ));
    await _frames(tester, 8);
    expect(find.byKey(const ValueKey('player-suite-dock')), findsNothing);
    expect(find.byKey(const ValueKey('player-home-title')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('player-home-orb-how')));
    await _frames(tester, 10);
    expect(find.byKey(const ValueKey('hero-ear')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await _shot(tester, 'player_listening_390.png');
    await tester.tap(find.byKey(const ValueKey('player-mode-practising')));
    await _frames(tester, 10);
    expect(find.byKey(const ValueKey('hero-mouth')), findsOneWidget);
    await _shot(tester, 'player_practising_390.png');
    await tester.tap(find.byKey(const ValueKey('player-back')));
    await _frames(tester, 4);
    expect(find.byKey(const ValueKey('player-home-title')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('player-home-settings')));
    await _frames(tester, 4);
    expect(find.byKey(const ValueKey('player-suite-settings')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
