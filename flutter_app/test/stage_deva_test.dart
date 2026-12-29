// The client's own Devanagari for each stage, shown in the Player and Practice
// directly below the English word and lit akshara by akshara with the audio.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/content.dart';
import 'package:nowssb/data/entitlements.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/data/word_voice.dart';
import 'package:nowssb/features/stage_practice/akshara_karaoke.dart';
import 'package:nowssb/features/stage_practice/stage_mic.dart';
import 'package:nowssb/features/stage_practice/stage_pack.dart';
import 'package:nowssb/features/stage_practice/stage_progress.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/practice_overlay.dart';
import 'package:nowssb/screens/practice_player.dart';
import 'package:nowssb/screens/sotto/sotto_home.dart';
import 'package:nowssb/shell/nav_shell.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/client_words_fixture.dart';
import 'support/offline_google_fonts.dart';
import 'support/test_fonts.dart';

class _Mic implements StageMic {
  void Function(double)? emit;
  @override
  String? get lastPath => null;
  @override
  Future<bool> hasPermission() async => true;
  @override
  Future<void> prepare() async {}
  @override
  Future<void> start(String name, void Function(double dbfs) level) async {
    emit = level;
  }

  void say(double db) => emit?.call(db);
  @override
  Future<Uint8List?> stop() async => Uint8List(0);
  @override
  Future<void> cancel() async {}
  @override
  void dispose() {}
}

final _key = GlobalKey();

Future<void> _frames(WidgetTester t, [int n = 5]) async {
  for (var i = 0; i < n; i++) {
    await t
        .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
    await t.pump(const Duration(milliseconds: 60));
  }
}

Future<void> _shot(WidgetTester t, String name) async {
  final dir = Platform.environment['STAGE_DEVA_SHOTS'];
  if (dir == null) return;
  await _frames(t, 2);
  await t.runAsync(() async {
    final b = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final img = await b.toImage(pixelRatio: 2);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    Directory(dir).createSync(recursive: true);
    File('$dir/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
  });
}

Finder _k(String k) => find.byKey(ValueKey(k));

String _text(WidgetTester t, String k) {
  final f = _k(k);
  expect(f, findsOneWidget, reason: k);
  return t
      .widgetList<Text>(find.descendant(of: f, matching: find.byType(Text)))
      .map((e) => e.data ?? e.textSpan?.toPlainText() ?? '')
      .join();
}

int _lit(WidgetTester t, String k) {
  for (var i = 0; i < 30; i++) {
    if (find
        .descendant(of: _k(k), matching: find.byKey(ValueKey('akshara-on-$i')))
        .evaluate()
        .isNotEmpty) {
      return i;
    }
  }
  return -1;
}

void _below(WidgetTester t, String english, String k) {
  final a = t.getRect(_k(english));
  final b = t.getRect(_k(k));
  expect(b.top, greaterThanOrEqualTo(a.bottom - 1),
      reason: '$k must be directly below $english');
  expect(b.top - a.bottom, lessThan(16),
      reason: '$k must be close to $english');
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await setUpOfflineGoogleFonts();
    await loadDmSans();
    await loadInter();
    await loadRoboto();
    await loadMaterialIcons();
    await loadDevanagari();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('flutter_tts'), (_) async => 1);
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
  });

  setUp(() {
    PracticePlayerScreen.initialSuiteTab = 1;
    SharedPreferences.setMockInitialValues({});
    StageProgressStore.debugAccount = 'stage-deva';
    StageProgressStore.instance.debugReset();
    ContentStore.instance.debugSetClientWords(clientWordItems());
    Entitlements.instance.debugSet(
      uid: 'stage-deva',
      tier: 'resonance',
      until: DateTime.now().add(const Duration(days: 30)),
    );
    WordVoice.instance.position.value = null;
    WordVoice.debugPlay = (w, stopped) async {
      WordVoice.instance.position.value = Duration.zero;
      while (!stopped()) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
      return true;
    };
  });

  tearDown(() {
    VideoPool.instance.debugDropAll();
    WordVoice.debugPlay = null;
    WordVoice.instance.position.value = null;
    PracticeLabSheet.debugMic = null;
    PracticePlayerScreen.initialSuiteTab = 0;
  });

  Widget app(Widget child) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(brightness: Brightness.dark, fontFamily: 'DM Sans'),
        builder: (context, w) => RepaintBoundary(key: _key, child: w!),
        home: NavScope(go: (_) {}, child: child),
      );

  void phone(WidgetTester t, [Size size = const Size(390, 844)]) {
    t.view.physicalSize = size * 2;
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
  }

  void at(PackStage st, int i) {
    final v = WordVoice.instance;
    final mid = (st.akshara[i][0] + st.akshara[i][1]) / 2 +
        voiceOffsetFor(v.currentAsset);
    v.position.value = Duration(milliseconds: (mid * 1000).round());
  }

  Future<void> lightAll(WidgetTester t, String k, PackStage st) async {
    final v = WordVoice.instance;
    expect(v.currentAsset, isNotNull);
    final offset = voiceOffsetFor(v.currentAsset);
    if (offset > 0) {
      v.position.value = Duration(
          milliseconds: ((st.akshara.first[0] + offset / 2) * 1000).round());
      await t.pump();
      expect(_lit(t, k), -1, reason: 'music lead-in lights nothing');
    }
    for (var i = 0; i < st.akshara.length; i++) {
      at(st, i);
      await t.pump(const Duration(milliseconds: 160));
      expect(_lit(t, k), i, reason: '$k stage ${st.number}');
    }
  }

  Future<void> close(WidgetTester t) async {
    unawaited(WordVoice.instance.stop());
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 12));
  }

  test('every shipped stage keeps the client spelling exactly', () {
    final raw =
        jsonDecode(File('assets/content/client_words.json').readAsStringSync())
            as Map;
    var count = 0;
    for (final item in raw['items'] as List) {
      final m = Map<String, dynamic>.from(item as Map);
      final pack = StagePack.fromRaw(m);
      if (pack == null) continue;
      for (final s in ((m['practice'] as Map)['stages'] as List).cast<Map>()) {
        final st = pack.stages.where((p) => p.number == s['stage']);
        if (st.isEmpty) continue;
        if (s['deva'] != null) {
          expect(
              st.first.deva.codeUnits, (s['deva'] as String).trim().codeUnits);
        }
        count++;
      }
    }
    expect(count, greaterThan(0));
  });

  testWidgets(
      'Player: each stage shows its own spelling and lights up with its recording',
      (t) async {
    phone(t);
    await t.runAsync(() => ContentStore.instance.start());
    await t.runAsync(() => Settings.instance.setStageMusic(true));
    final america =
        ContentStore.instance.library.firstWhere((w) => w.key == 'america');
    final pack = StagePack.forWord(america)!;
    await t.pumpWidget(app(PracticePlayerScreen(
        words: [america], title: america.word, showIntro: false)));
    await _frames(t, 8);

    for (final st in pack.stages) {
      final home = t.widget<SottoHome>(find.byType(SottoHome));
      home.onSelectStage!(st.number);
      await _frames(t, 5);
      expect(
          t.widget<SottoHome>(find.byType(SottoHome)).stageNumber, st.number);
      expect(
        t
            .widget<Text>(find.byKey(const ValueKey('player-home-status-line')))
            .data,
        contains('Stage ${st.number}'),
      );
      expect(find.byKey(const ValueKey('player-home-deva')), findsNothing);
    }

    t.widget<SottoHome>(find.byType(SottoHome)).onSelectStage!(1);
    await _frames(t, 4);
    t.widget<SottoHome>(find.byType(SottoHome)).onOpenPlayer!();
    await _frames(t, 8);
    expect(_text(t, 'player-stage-deva'), pack.stages.first.deva);
    _below(t, 'player-title', 'player-stage-deva');
    final kara = t.widget<AksharaKaraoke>(find.descendant(
        of: _k('player-stage-deva'), matching: find.byType(AksharaKaraoke)));
    expect(kara.times, pack.stages.first.akshara);
    await lightAll(t, 'player-stage-deva', pack.stages.first);
    at(pack.stages.first, 1);
    await t.pump(const Duration(milliseconds: 200));
    expect(_lit(t, 'player-stage-deva'), 1);
    await _shot(t, 'player-stage-1');
    await t.tap(find.byKey(const ValueKey('player-back')));
    await _frames(t, 4);

    // Voice only has no music lead-in.
    await t.runAsync(() => Settings.instance.setStageMusic(false));
    t.widget<SottoHome>(find.byType(SottoHome)).onSelectStage!(2);
    await _frames(t, 5);
    expect(WordVoice.instance.currentAsset, pack.stages[1].audio);
    await t.tap(find.byKey(const ValueKey('player-home-orb-how')));
    await _frames(t, 6);
    await lightAll(t, 'player-stage-deva', pack.stages[1]);
    await t.runAsync(() => Settings.instance.setStageMusic(true));
    WordVoice.instance.position.value = null;
    await t.pump(const Duration(milliseconds: 200));
    expect(_lit(t, 'player-stage-deva'), -1);
    await t.tap(find.byKey(const ValueKey('player-back')));
    await _frames(t, 4);

    t.widget<SottoHome>(find.byType(SottoHome)).onOpenLive!();
    await _frames(t, 5);
    expect(_text(t, 'sotto-live-stage-deva'), pack.stages[1].deva);
    expect(t.takeException(), isNull);
    await close(t);
  });

  for (final tablet in [false, true]) {
    testWidgets(
        '${tablet ? "Tablet" : "Listening"} Player shows the stage spelling below the English word',
        (t) async {
      phone(t, tablet ? const Size(1024, 1366) : const Size(390, 844));
      PracticePlayerScreen.initialSuiteTab = 0;
      await t.runAsync(() => ContentStore.instance.start());
      final america =
          ContentStore.instance.library.firstWhere((w) => w.key == 'america');
      final pack = StagePack.forWord(america)!;
      await t.pumpWidget(app(PracticePlayerScreen(
          words: [america], title: america.word, showIntro: false)));
      await _frames(t, 8);
      final k = tablet ? 'player-tablet-stage-deva' : 'player-stage-deva';
      expect(_text(t, k), pack.stages.first.deva);
      if (tablet) {
        final a = t.getRect(find.text('America').first);
        expect(t.getRect(_k(k)).top, greaterThanOrEqualTo(a.bottom - 1));
      } else {
        _below(t, 'player-title', k);
      }
      if (WordVoice.instance.position.value == null) {
        WordVoice.instance.currentAsset = pack.stages.first.audio;
      }
      await lightAll(t, k, pack.stages.first);
      await _shot(t, tablet ? 'player-tablet' : 'player-listening-view');
      expect(t.takeException(), isNull);
      await close(t);
    });
  }

  testWidgets(
      'Practice: idle, replay, listening and evaluating show the stage spelling',
      (t) async {
    phone(t);
    await t.runAsync(() => ContentStore.instance.start());
    final america =
        ContentStore.instance.library.firstWhere((w) => w.key == 'america');
    final pack = StagePack.forWord(america)!;
    final st = pack.stages[1];
    final mic = _Mic();
    PracticeLabSheet.debugMic = () => mic;
    await t.pumpWidget(app(PracticeLabSheet(
      word: america,
      pack: pack,
      stage: st,
      video: '',
      onClose: () {},
      onSpeak: () async {
        await WordVoice.instance.play(america, asset: st.audio);
      },
    )));
    await _frames(t, 4);
    expect(_text(t, 'practice-deva'), st.deva);
    _below(t, 'practice-headline', 'practice-deva');
    await _shot(t, 'practice-idle');

    if (_k('practice-cancel').evaluate().isNotEmpty) {
      await t.tap(_k('practice-cancel'));
      await _frames(t, 4);
    }
    expect(_k('practice-replay'), findsOneWidget);
    await t.tap(_k('practice-replay'));
    await _frames(t, 4);
    expect(WordVoice.instance.currentAsset, st.audio);
    await lightAll(t, 'practice-deva', st);
    at(st, 1);
    await t.pump(const Duration(milliseconds: 200));
    await _shot(t, 'practice-replay');
    unawaited(WordVoice.instance.stop());
    await _frames(t, 6);

    if (_k('practice-try-again').evaluate().isNotEmpty) {
      await t.tap(_k('practice-try-again'));
      await _frames(t, 2);
    }
    for (var i = 0; i < 120 && _k('practice-stop').evaluate().isEmpty; i++) {
      await _frames(t, 1);
    }
    expect(_k('practice-stop'), findsOneWidget);
    await _frames(t, 3);
    expect(_text(t, 'practice-deva'), st.deva);
    _below(t, 'practice-headline', 'practice-deva');
    final seen = <int>{};
    for (var i = 0; i < 60; i++) {
      mic.say(-12);
      await t.pump(const Duration(milliseconds: 50));
      final on = _lit(t, 'practice-deva');
      if (on >= 0) seen.add(on);
      if (on == 1) break;
    }
    expect(seen, contains(0));
    expect(seen, contains(1));
    await t.pump(const Duration(milliseconds: 160));
    await _shot(t, 'practice-listening');

    await t.tap(_k('practice-stop'));
    var evaluated = false;
    for (var i = 0; i < 30; i++) {
      await t.pump(const Duration(milliseconds: 20));
      if (_k('practice-evaluating-screen').evaluate().isNotEmpty) {
        evaluated = true;
        expect(_text(t, 'practice-evaluating-deva'), st.deva);
        _below(t, 'practice-evaluating-headline', 'practice-evaluating-deva');
        await _shot(t, 'practice-evaluating');
        break;
      }
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 5)));
    }
    expect(evaluated, isTrue);
    await close(t);
  });

  testWidgets(
      'Spaces are kept, missing stage spelling falls back, other recordings light nothing',
      (t) async {
    phone(t, const Size(360, 640));
    final items = jsonDecode(jsonEncode(clientWordItems())) as List;
    final liefde = items.cast<Map>().firstWhere((w) => w['key'] == 'liefde');
    ((liefde['practice'] as Map)['stages'] as List)[2]['deva'] = '';
    ContentStore.instance.debugSetClientWords(items);
    final word =
        ContentStore.instance.library.firstWhere((w) => w.key == 'liefde');
    final pack = StagePack.forWord(word)!;
    for (final st in pack.stages) {
      PracticePlayerScreen.initialSuiteTab = 1;
      await t.pumpWidget(const SizedBox.shrink());
      await t.pumpWidget(app(PracticePlayerScreen(
          key: ValueKey('deva-stage-${st.number}'),
          words: [word],
          title: word.word,
          showIntro: false)));
      await _frames(t, 6);
      t.widget<SottoHome>(find.byType(SottoHome)).onSelectStage!(st.number);
      await _frames(t, 4);
      t.widget<SottoHome>(find.byType(SottoHome)).onOpenPlayer!();
      await _frames(t, 6);
      final expected = st.deva.isNotEmpty ? st.deva : wordDevanagari(word)!;
      if (st.number == 3) expect(st.deva, isEmpty);
      expect(_text(t, 'player-stage-deva'), expected);
    }
    final st = pack.stages.first;
    final america =
        ContentStore.instance.library.firstWhere((w) => w.key == 'america');
    WordVoice.instance.currentAsset =
        StagePack.forWord(america)!.stages.first.audio;
    at(st, 0);
    await t.pump();
    expect(_lit(t, 'player-stage-deva'), -1);
    expect(t.takeException(), isNull);
    await close(t);
  });

  testWidgets('hyphenated spellings keep the hyphen and light up every akshara',
      (t) async {
    phone(t);
    final word =
        ContentStore.instance.library.firstWhere((w) => w.key == 'xie_xie');
    final st = StagePack.forWord(word)!.stages.first;
    PracticePlayerScreen.initialSuiteTab = 0;
    await t.pumpWidget(app(PracticePlayerScreen(
        words: [word], title: word.word, showIntro: false)));
    await _frames(t, 6);
    expect(_text(t, 'player-stage-deva'), st.deva);
    WordVoice.instance.currentAsset = st.audio;
    await lightAll(t, 'player-stage-deva', st);
    await close(t);
  });

  testWidgets('The bundled Devanagari font is packaged with the app',
      (t) async {
    final manifest =
        await t.runAsync(() => rootBundle.loadString('FontManifest.json'));
    final fonts = jsonDecode(manifest!) as List;
    final f = fonts
        .cast<Map>()
        .firstWhere((e) => e['family'] == 'Noto Sans Devanagari');
    for (final e in (f['fonts'] as List).cast<Map>()) {
      final data =
          await t.runAsync(() => rootBundle.load(e['asset'] as String));
      expect(data!.lengthInBytes, greaterThan(100000));
    }
    expect(File('assets/CREDITS.md').readAsStringSync(),
        contains('Noto Sans Devanagari'));
  });
}
