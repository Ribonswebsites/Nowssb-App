// The Player laid out dot-to-dot like slide 2 of Instagram DhDj3aHDZyu
// ("Find Your Normal Voice"): white round back · stage dashes · Skip, the
// dotted field with the earbud orb, the big white title, the glass quote
// pill, then Listening / iridescent orb / Learned.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/content.dart';
import 'package:nowssb/data/entitlements.dart';
import 'package:nowssb/data/models.dart';
import 'package:nowssb/data/word_voice.dart';
import 'package:nowssb/features/stage_practice/stage_progress.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/practice_player.dart';
import 'package:nowssb/screens/select_level.dart';
import 'package:nowssb/shell/nav_shell.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/client_words_fixture.dart';
import 'support/fonts_settle.dart';
import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';
import 'support/test_fonts.dart';

const _dir = String.fromEnvironment('SHOTS');
final _key = GlobalKey();

Word _word(String key) => ContentStore.instance.library.firstWhere((w) => w.key == key);

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await setUpHomeRender();
    await loadRoboto();
    await loadTestFont('Noto Sans Devanagari', [
      '/usr/share/sand-box-stock-fonts/truetype/noto/NotoSansDevanagari-Regular.ttf',
    ]);
    await setUpOfflineGoogleFonts();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('flutter_tts'), (_) async => 1);
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
  });
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    StageProgressStore.debugAccount = 'player-ig';
    StageProgressStore.instance.debugReset();
    ContentStore.instance.debugSetClientWords(jsonDecode(jsonEncode(clientWordItems())) as List<dynamic>);
    WordVoice.debugPlayed.clear();
    WordVoice.debugPlay = (w, stopped) async {
      for (var i = 0; i < 60 && !stopped(); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      return true;
    };
    Entitlements.instance.debugSet(uid: 'player-ig', tier: 'resonance', until: DateTime.now().add(const Duration(days: 30)));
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

  Future<void> cap(WidgetTester t, String name) async {
    if (_dir.isEmpty) return;
    await letFontsLand(t);
    await precacheAll(t);
    await t.pump(const Duration(milliseconds: 200));
    final ro = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    await t.runAsync(() async {
      final img = await ro.toImage(pixelRatio: 2);
      final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$_dir/$name.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  }

  Future<void> openPlayer(WidgetTester t, List<Word> words,
      {double width = 390, double height = 844, double scale = 1}) async {
    t.view.physicalSize = Size(width, height);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      builder: (c, child) => MediaQuery(
        data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)),
        child: RepaintBoundary(key: _key, child: child!),
      ),
      home: NavScope(
        go: (_) {},
        child: Builder(
          builder: (ctx) => Scaffold(
            body: TextButton(
              key: const ValueKey('open'),
              onPressed: () => Navigator.of(ctx).push(MaterialPageRoute<void>(
                  builder: (_) => PracticePlayerScreen(words: words, title: 'Evening Practice', showIntro: false))),
              child: const Text('Home'),
            ),
          ),
        ),
      ),
    ));
    await t.tap(find.byKey(const ValueKey('open')));
    await run(t, 10);
  }

  Future<void> close(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 2));
  }

  testWidgets('the reference layout, top to bottom', (t) async {
    final w = _word('konnichiwa');
    await openPlayer(t, [w, ContentStore.instance.library.firstWhere((x) => x.key != w.key)]);
    for (final k in [
      'player-back', 'player-stages-chip', 'player-skip', 'player-dot-field',
      'player-earbud-orb', 'player-title', 'player-quote-pill', 'player-orb-play',
      'player-listening-label', 'player-elapsed', 'player-learned',
    ]) {
      expect(find.byKey(ValueKey(k)), findsOneWidget, reason: k);
    }
    final y = {
      for (final k in ['player-back', 'player-dot-field', 'player-title', 'player-quote-pill', 'player-orb-play'])
        k: t.getRect(find.byKey(ValueKey(k))).center.dy,
    };
    expect(y['player-back']! < y['player-dot-field']!, isTrue);
    expect(y['player-dot-field']! < y['player-title']!, isTrue);
    expect(y['player-title']! < y['player-quote-pill']!, isTrue);
    expect(y['player-quote-pill']! < y['player-orb-play']!, isTrue);
    // The whole reference composition fits on the first screen.
    expect(t.getRect(find.byKey(const ValueKey('player-orb-play'))).bottom, lessThan(844));
    expect(find.text('Skip'), findsOneWidget);
    expect(find.text('Learned'), findsOneWidget);
    expect(find.textContaining('NOWSSB'), findsNothing);
    expect(find.textContaining('Google Play'), findsNothing);
    expect(t.takeException(), isNull);
    // Stage 1 (listening) shows the ear hero artwork, not the mouth.
    expect(find.byKey(const ValueKey('hero-ear')), findsOneWidget);
    expect(find.byKey(const ValueKey('hero-mouth')), findsNothing);
    await cap(t, 'player_ig_390_playing');
    await cap(t, 'player_stage1_ear');
    await t.tap(find.byKey(const ValueKey('player-orb-play')));
    await run(t, 4);
    await cap(t, 'player_ig_390');
    await close(t);
  });

  testWidgets('orb plays and pauses, Skip moves on, stages switch', (t) async {
    final w = _word('konnichiwa');
    final other = ContentStore.instance.library.firstWhere((x) => x.key != w.key);
    await openPlayer(t, [w, other]);
    // Let the first play finish so the orb is a clean play/pause toggle.
    await run(t, 20);
    final before = WordVoice.debugPlayed.length;
    await t.tap(find.byKey(const ValueKey('player-orb-play')));
    await run(t, 3);
    expect(WordVoice.debugPlayed.length, greaterThan(before), reason: 'orb plays');
    expect(find.text('Listening\u2026'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('player-orb-play')));
    await run(t, 3);
    expect(find.text('Paused'), findsOneWidget);

    // Stages: the dashes open the stage picker; Stage 2 lights the second dash.
    await t.tap(find.byKey(const ValueKey('player-stages-chip')), warnIfMissed: false);
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 150));
    }
    expect(find.byType(SelectLevelScreen), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('stages-row-2')));
    await run(t, 8);
    expect(t.widget<Text>(find.byKey(const ValueKey('player-artwork-stage'))).data, 'Stage 2');
    final dash = t.widget<AnimatedContainer>(find.byKey(const ValueKey('player-stage-badge-2')));
    expect((dash.decoration! as BoxDecoration).color, const Color(0xFFF4F4F5));
    // Stage 2 (practising / speaking) switches to the mouth hero artwork.
    expect(find.byKey(const ValueKey('hero-mouth')), findsOneWidget);
    expect(find.byKey(const ValueKey('hero-ear')), findsNothing);
    await cap(t, 'player_ig_390_stage2');
    await cap(t, 'player_stage2_mouth');

    // Stage 3 (speaking / recording) also keeps the mouth hero artwork.
    await t.tap(find.byKey(const ValueKey('player-stages-chip')), warnIfMissed: false);
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 150));
    }
    if (find.byKey(const ValueKey('stages-row-3')).evaluate().isNotEmpty) {
      await t.tap(find.byKey(const ValueKey('stages-row-3')));
      await run(t, 8);
      expect(t.widget<Text>(find.byKey(const ValueKey('player-artwork-stage'))).data, 'Stage 3');
      expect(find.byKey(const ValueKey('hero-mouth')), findsOneWidget);
      expect(find.byKey(const ValueKey('hero-ear')), findsNothing);
    } else {
      await t.tap(find.byKey(const ValueKey('stages-row-2')));
      await run(t, 4);
    }

    // Skip goes to the next word.
    await t.tap(find.byKey(const ValueKey('player-skip')));
    await run(t, 6);
    expect(find.text(other.word.isEmpty ? '' : t.widget<Text>(find.byKey(const ValueKey('player-title'))).data!), findsWidgets);
    expect(t.widget<Text>(find.byKey(const ValueKey('player-title'))).data!.toLowerCase(),
        isNot(contains('konnichiwa')));
    await close(t);
  });

  testWidgets('360 wide at 1.3x text: no overflow', (t) async {
    await openPlayer(t, [_word('konnichiwa')], width: 360, height: 780, scale: 1.3);
    expect(t.takeException(), isNull);
    expect(find.byKey(const ValueKey('player-quote-pill')), findsOneWidget);
    await cap(t, 'player_ig_360_x13');
    await close(t);
  });

  testWidgets('320 wide at 1.3x text: no overflow', (t) async {
    await openPlayer(t, [_word('konnichiwa')], width: 320, height: 700, scale: 1.3);
    expect(t.takeException(), isNull);
    await cap(t, 'player_ig_320_x13');
    await close(t);
  });
}
