// Dec 11: (1) the Player writes the stage ("Stage 2 of 3", any number of
// stages); (2) the "Want to know the meaning?" card that comes in above the
// Practice scores: opens a meaning when one exists, otherwise files a real
// request (Firestore `requests`, kind 'meaning') and never pretends it was
// sent; (3) with no teacher recordings the screens show their empty states.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/content.dart';
import 'package:nowssb/data/entitlements.dart';
import 'package:nowssb/data/models.dart';
import 'package:nowssb/data/word_requests.dart';
import 'package:nowssb/data/word_voice.dart';
import 'package:nowssb/features/meaning/meaning_card.dart';
import 'package:nowssb/features/meaning/word_meaning.dart';
import 'package:nowssb/features/stage_practice/stage_progress.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/home_library_sections.dart';
import 'package:nowssb/screens/practice_player.dart';
import 'package:nowssb/screens/select_level.dart';
import 'package:nowssb/shell/nav_shell.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/client_words_fixture.dart';
import 'support/offline_google_fonts.dart';

/// The fixture words, plus a made-up word with [n] stages.
List<dynamic> _items({int extraStages = 0}) {
  final items = jsonDecode(jsonEncode(clientWordItems())) as List<dynamic>;
  if (extraStages > 0) {
    final src = jsonDecode(jsonEncode(items.firstWhere((e) => (e as Map)['key'] == 'konnichiwa'))) as Map<String, dynamic>;
    src['key'] = 'manystages';
    src['word'] = 'MANY STAGES';
    final stages = (src['practice'] as Map)['stages'] as List;
    final uiStages = src['stages'] as List;
    for (var n = 4; n <= 3 + extraStages; n++) {
      final s = Map<String, dynamic>.from(stages.first as Map)..['stage'] = n;
      stages.add(s);
      uiStages.add(Map<String, dynamic>.from(uiStages.first as Map)..['title'] = 'Stage $n');
    }
    items.add(src);
  }
  return items;
}

Word _word(String key) => ContentStore.instance.library.firstWhere((w) => w.key == key);

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await setUpOfflineGoogleFonts();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('flutter_tts'), (_) async => 1);
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
  });
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    StageProgressStore.debugAccount = 'stage-label';
    StageProgressStore.instance.debugReset();
    ContentStore.instance.debugSetClientWords(_items(extraStages: 3));
    WordVoice.debugPlayed.clear();
    WordVoice.debugPlay = (w, stopped) async {
      for (var i = 0; i < 30 && !stopped(); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      return true;
    };
    Entitlements.instance.debugSet(uid: 'stage-label', tier: 'resonance', until: DateTime.now().add(const Duration(days: 30)));
  });
  tearDown(() {
    VideoPool.instance.debugDropAll();
    WordVoice.debugPlay = null;
  });

  Future<void> run(WidgetTester t, int frames) async {
    for (var i = 0; i < frames; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> openPlayer(WidgetTester t, Word w, {Size size = const Size(412, 915)}) async {
    t.view.physicalSize = size * 2;
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      home: NavScope(
        go: (_) {},
        child: Builder(
          builder: (ctx) => Scaffold(
            body: TextButton(
              key: const ValueKey('open'),
              onPressed: () => Navigator.of(ctx).push(MaterialPageRoute<void>(
                  builder: (_) => PracticePlayerScreen(words: [w], title: 'Evening Practice', showIntro: false))),
              child: const Text('Home'),
            ),
          ),
        ),
      ),
    ));
    await t.tap(find.byKey(const ValueKey('open')));
    await run(t, 10);
  }

  Future<void> pickStage(WidgetTester t, int n) async {
    await t.tap(find.byKey(const ValueKey('player-stages-chip')).first, warnIfMissed: false);
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 150));
    }
    expect(find.byType(SelectLevelScreen), findsOneWidget);
    await t.tap(find.byKey(ValueKey('stages-row-$n')));
    await run(t, 4);
  }

  Future<void> close(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 2));
  }

  String label(WidgetTester t) => (t.widget(find.byKey(const ValueKey('player-stage-label'))) as Text).data!;

  group('Player writes the stage', () {
    test('label reads right for any number of stages', () {
      expect(stageLabel(1, 1), 'Stage 1');
      expect(stageLabel(1, 3), 'Stage 1 of 3');
      expect(stageLabel(2, 3), 'Stage 2 of 3');
      expect(stageLabel(4, 6), 'Stage 4 of 6');
      expect(stageLabel(12, 12), 'Stage 12 of 12');
    });

    testWidgets('three stages: Stage 1 of 3, then follows the stage picked', (t) async {
      await openPlayer(t, _word('konnichiwa'));
      expect(find.byKey(const ValueKey('player-stage-tag')), findsOneWidget);
      expect(label(t), 'Stage 1 of 3');
      await pickStage(t, 2);
      expect(label(t), 'Stage 2 of 3');
      await pickStage(t, 3);
      expect(label(t), 'Stage 3 of 3');
      await close(t);
    });

    testWidgets('two stages and six stages are written the same way', (t) async {
      await openPlayer(t, _word('abu_dhabi'));
      expect(label(t), 'Stage 1 of 2');
      await close(t);
      await openPlayer(t, _word('manystages'));
      expect(label(t), 'Stage 1 of 6');
      await pickStage(t, 6);
      expect(label(t), 'Stage 6 of 6');
      await close(t);
    });

    testWidgets('tablet player writes it too', (t) async {
      await openPlayer(t, _word('ohayo'), size: const Size(1280, 800));
      expect(label(t), 'Stage 1 of 3');
      await close(t);
    });

    testWidgets('a word with no recordings shows no stage tag', (t) async {
      ContentStore.instance.debugSetLibrary([Word.from({'key': 'plain', 'word': 'Plain'})!]);
      await openPlayer(t, _word('plain'));
      expect(find.byKey(const ValueKey('player-stage-tag')), findsNothing);
      await close(t);
    });
  });

  group('Want to know the meaning?', () {
    Widget host(Word w, {Future<void> Function(MeaningLookup)? onOpen}) => MaterialApp(
          home: Scaffold(
            backgroundColor: Colors.black,
            body: Padding(padding: const EdgeInsets.all(16), child: MeaningAskCard(word: w, onOpen: onOpen)),
          ),
        );

    Word plain(String key, String name, {String meaning = ''}) =>
        Word.from({'key': key, 'word': name, 'meaning': meaning})!;

    testWidgets('a word with a meaning page opens it, files nothing', (t) async {
      MeaningLookup? opened;
      await t.pumpWidget(host(plain('earth', 'Earth'), onOpen: (f) async => opened = f));
      await t.pump();
      expect(find.text('Want to know the meaning?'), findsOneWidget);
      expect(find.text('See meaning'), findsOneWidget);
      expect(find.text('Request the meaning'), findsNothing);
      await t.tap(find.byKey(const ValueKey('meaning-button')));
      await t.pump();
      expect(opened?.page?.key, 'earth');
      await WordRequestStore.instance.ensureLoaded();
      expect(WordRequestStore.instance.items.where((e) => e.kind == 'meaning'), isEmpty);
    });

    testWidgets('a word with its own written meaning also opens it', (t) async {
      MeaningLookup? opened;
      await t.pumpWidget(host(plain('zz1', 'Zzone', meaning: 'A quiet place'), onOpen: (f) async => opened = f));
      await t.pump();
      expect(find.text('See meaning'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('meaning-button')));
      await t.pump();
      expect(opened?.inWord, isTrue);
    });

    testWidgets('no meaning yet: Request the meaning; signed out it says so and records nothing', (t) async {
      await t.pumpWidget(host(plain('konnichiwa', 'KONNICHIWA')));
      await t.pump();
      await t.pump();
      expect(find.text('Want to know the meaning?'), findsOneWidget);
      expect(find.text('Request the meaning'), findsOneWidget);
      expect(find.textContaining('Konnichiwa'), findsOneWidget, reason: 'names the word in plain words');
      await t.tap(find.byKey(const ValueKey('meaning-button')));
      await t.pump();
      await t.pump(const Duration(milliseconds: 50));
      expect(find.text('Sign in to ask for a meaning.'), findsOneWidget);
      expect(find.text('Requested'), findsNothing, reason: 'never claims it was sent');
      expect(find.text('Request the meaning'), findsOneWidget, reason: 'can try again');
      final store = WordRequestStore.instance;
      await store.ensureLoaded();
      expect(store.items.where((e) => e.kind == 'meaning'), isEmpty, reason: 'nothing kept as if sent');
    });

    testWidgets('a request already made shows as Requested and cannot be made twice', (t) async {
      final store = WordRequestStore.instance;
      await t.runAsync(() => store.ensureLoaded());
      await t.runAsync(() => store.submit(word: 'Konnichiwa', notes: 'x', kind: 'meaning'));
      expect(store.hasOpen('KONNICHIWA', 'meaning'), isTrue);
      await t.pumpWidget(host(plain('konnichiwa', 'KONNICHIWA')));
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await t.pump();
      expect(find.text('Requested'), findsOneWidget);
      expect(find.text('Request the meaning'), findsNothing);
      expect(find.textContaining('You will get a notification'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('meaning-button')), warnIfMissed: false);
      await t.pump();
      expect(store.items.where((e) => e.kind == 'meaning').length, 1);
      final again = await t.runAsync(() => store.askMeaning(word: 'konnichiwa', wordKey: 'konnichiwa'));
      expect(again, MeaningAsk.alreadyAsked);
      expect(store.items.where((e) => e.kind == 'meaning').length, 1);
    });

    testWidgets('fits a small phone at large text', (t) async {
      t.view.physicalSize = const Size(320 * 2, 640 * 2);
      t.view.devicePixelRatio = 2;
      addTearDown(t.view.reset);
      await t.pumpWidget(MediaQuery(
        data: const MediaQueryData(size: Size(320, 640), textScaler: TextScaler.linear(1.3)),
        child: host(plain('konnichiwa', 'KONNICHIWA')),
      ));
      await t.pump();
      await t.pump();
      expect(t.takeException(), isNull);
    });
  });

  group('no recordings: clean empty states', () {
    setUp(() {
      ContentStore.recordedWordsOnly = true;
      ContentStore.instance.debugSetClientWords(const []);
    });
    tearDown(() {
      ContentStore.recordedWordsOnly = false;
      ContentStore.instance.debugSetClientWords(_items());
    });

    testWidgets('the library is empty, not the old full word list', (t) async {
      expect(ContentStore.instance.library, isEmpty);
      expect(ContentStore.instance.clientWords, isEmpty);
    });

    testWidgets('Home Trending / Browse panel shows its empty line', (t) async {
      t.view.physicalSize = const Size(390 * 2, 844 * 2);
      t.view.devicePixelRatio = 2;
      addTearDown(t.view.reset);
      await t.pumpWidget(const MaterialApp(home: Scaffold(body: SingleChildScrollView(child: HomeLibrarySections()))));
      await run(t, 3);
      expect(find.byKey(const ValueKey('home-library-empty')), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('the Player opened with no words does not crash', (t) async {
      t.view.physicalSize = const Size(412 * 2, 915 * 2);
      t.view.devicePixelRatio = 2;
      addTearDown(t.view.reset);
      await t.pumpWidget(MaterialApp(
        home: NavScope(go: (_) {}, child: const PracticePlayerScreen(words: [], title: 'Practice', showIntro: false)),
      ));
      await run(t, 5);
      expect(t.takeException(), isNull);
    });
  });
}
