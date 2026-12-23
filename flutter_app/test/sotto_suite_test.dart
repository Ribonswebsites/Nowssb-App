import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/models.dart';
import 'package:nowssb/screens/player_sotto.dart';
import 'package:nowssb/screens/sotto/sotto_home.dart';
import 'package:nowssb/screens/sotto/sotto_kit.dart';
import 'package:nowssb/screens/sotto/sotto_library.dart';
import 'package:nowssb/screens/sotto/sotto_live_practice.dart';
import 'package:nowssb/screens/sotto/sotto_practice.dart';
import 'package:nowssb/screens/sotto/sotto_store.dart';
import 'package:nowssb/screens/themes_page.dart';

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

Widget _wrap(Widget child, {double textScale = 1.0}) {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData.dark(useMaterial3: true),
    builder: (context, w) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: TextScaler.linear(textScale),
      ),
      child: w!,
    ),
    home: child,
  );
}

void main() {
  final sampleWords = [
    _sampleWord('Konnichiwa', 'こんにちは', 'Hello — daily pronunciation practice.'),
    _sampleWord('Ohayo', 'おはよう', 'Good morning — crisp vowel cadence.'),
    _sampleWord('Manaat', 'मनात', 'Steady voice rhythm practice.'),
  ];

  testWidgets('Sotto Home + Liquid Glass Dock at 390px and 360px@1.3x', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_wrap(
      Scaffold(
        backgroundColor: kSottoBg,
        body: Stack(
          children: [
            const Positioned.fill(child: SottoHome()),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: SottoBottomDock(
                activeTab: 0,
                onSelectTab: (_) {},
                onQuickAction: () {},
              ),
            ),
          ],
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byKey(const ValueKey('sotto-home')), findsOneWidget);
    expect(find.byKey(const ValueKey('sotto-card-words')), findsOneWidget);
    expect(find.byKey(const ValueKey('sotto-card-score')), findsOneWidget);
    expect(find.byKey(const ValueKey('sotto-card-latest')), findsOneWidget);
    expect(find.byKey(const ValueKey('sotto-bottom-dock')), findsOneWidget);
    expect(find.byKey(const ValueKey('sotto-quick-plus')), findsOneWidget);
    expect(tester.takeException(), isNull);

    tester.view.physicalSize = const Size(360, 800);
    await tester.pumpWidget(_wrap(
      Scaffold(
        backgroundColor: kSottoBg,
        body: Stack(
          children: [
            const Positioned.fill(child: SottoHome()),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: SottoBottomDock(
                activeTab: 0,
                onSelectTab: (_) {},
                onQuickAction: () {},
              ),
            ),
          ],
        ),
      ),
      textScale: 1.3,
    ));
    await tester.pump(const Duration(milliseconds: 150));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Sotto Live Practice Orb (Slide 7) renders cleanly at 390px and 360px@1.3x', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_wrap(const SottoLivePracticeScreen(wordTitle: 'Konnichiwa')));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Live Practice'), findsOneWidget);
    expect(find.text('Speak Clearly...'), findsOneWidget);
    expect(find.byKey(const ValueKey('sotto-live-orb')), findsOneWidget);
    expect(tester.takeException(), isNull);

    tester.view.physicalSize = const Size(360, 800);
    await tester.pumpWidget(_wrap(const SottoLivePracticeScreen(wordTitle: 'Konnichiwa'), textScale: 1.3));
    await tester.pump(const Duration(milliseconds: 150));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Sotto Practice, Library & Store render cleanly', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_wrap(SottoPractice(
      title: 'Morning Practice',
      words: sampleWords,
      also: const [],
      onPlayFrom: (_, __) {},
      onOpenWord: (_) {},
    )));
    await tester.pump(const Duration(milliseconds: 150));
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(_wrap(SottoLibrary(
      words: sampleWords,
      chips: const ['All', 'Daily'],
      chip: 'All',
      onChip: (_) {},
      onPlayWord: (_) {},
      onOpenWord: (_) {},
      embedded: true,
      onBack: () {},
    )));
    await tester.pump(const Duration(milliseconds: 150));
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(_wrap(const SottoStore()));
    await tester.pump(const Duration(milliseconds: 150));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Player Sotto: Listening ear <-> Practising monochrome mouth + iOS 26 Liquid Glass Mode Pill',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    bool practising = false;
    await tester.pumpWidget(_wrap(StatefulBuilder(
      builder: (_, setState) => Scaffold(
        backgroundColor: kSottoBg,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 6, 18, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SottoTopBar(
                  onBack: () {},
                  onSkip: () {},
                  onStages: () {},
                  stages: const [1, 2, 3],
                  current: practising ? 2 : 1,
                ),
                Expanded(
                  child: SottoVisual(
                    playing: true,
                    onOrb: () {},
                    isSpeakingStage: practising,
                    stage: practising ? 2 : 1,
                    fill: true,
                  ),
                ),
                const SottoQuotePill(lead: 'Konnichiwa', rest: 'Hello.'),
                const SizedBox(height: 12),
                SottoModePill(
                  isPractising: practising,
                  onSelectPractising: (v) => setState(() => practising = v),
                ),
                const SizedBox(height: 12),
                SottoBottomRow(playing: true, onPlay: () {}, learnedPercent: 72),
              ],
            ),
          ),
        ),
      ),
    )));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byKey(const ValueKey('hero-ear')), findsOneWidget);
    expect(find.byKey(const ValueKey('player-mode-pill')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('player-mode-practising')));
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.byKey(const ValueKey('hero-mouth')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ThemesPage lists NowssB Sotto (look 4)', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_wrap(const ThemesPage()));
    await tester.pump(const Duration(milliseconds: 150));
    expect(kThemes.length, 5);
    await tester.scrollUntilVisible(
      find.text('NowssB Sotto'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('NowssB Sotto'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
