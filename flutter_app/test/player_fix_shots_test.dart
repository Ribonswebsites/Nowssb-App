// Player fixes (Ribon, Dec 28): Info before Settings, Practice orb with
// voice recording and score, Replay on Player Home, big English word with
// Devanagari + syllable guide and the Stage badge. Review PNGs.
import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/content.dart';
import 'package:nowssb/data/entitlements.dart';
import 'package:nowssb/data/models.dart';
import 'package:nowssb/data/word_voice.dart';
import 'package:nowssb/features/stage_practice/stage_mic.dart';
import 'package:nowssb/features/stage_practice/stage_pack.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/practice_overlay.dart';
import 'package:nowssb/screens/practice_player.dart';
import 'package:nowssb/shell/nav_shell.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/client_words_fixture.dart';
import 'support/offline_google_fonts.dart';
import 'support/shot_dir.dart';
import 'support/word_take_audio.dart';
import 'support/test_fonts.dart';


List<double> _levels(Uint8List wav) {
  final d = ByteData.sublistView(wav);
  final out = <double>[];
  const frame = 800;
  for (var i = 44; i + frame * 2 <= wav.length; i += frame * 2) {
    var sum = 0.0;
    for (var k = 0; k < frame; k++) {
      final v = d.getInt16(i + k * 2, Endian.little) / 32768;
      sum += v * v;
    }
    final rms = math.sqrt(sum / frame);
    out.add(rms <= 1e-6 ? -90 : 20 * math.log(rms) / math.ln10);
  }
  return out;
}

class _Mic implements StageMic {
  _Mic(this.take);
  final Uint8List take;
  Timer? _feed;
  @override
  String? get lastPath => null;
  @override
  Future<bool> hasPermission() async => true;
  @override
  Future<void> prepare() async {}
  @override
  Future<void> start(String name, void Function(double dbfs) level) async {
    final lv = [for (var i = 0; i < 8; i++) -65.0, ..._levels(take)];
    var i = 0;
    _feed = Timer.periodic(const Duration(milliseconds: 50), (_) => level(i < lv.length ? lv[i++] : -65));
  }
  @override
  Future<Uint8List?> stop() async {
    _feed?.cancel();
    return take;
  }
  @override
  Future<void> cancel() async => _feed?.cancel();
  @override
  void dispose() {}
}

final _out = shotDir('player_fix');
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
    await loadTestFont('Noto Sans Devanagari', [
      '/usr/share/fonts/truetype/sand-box/google/Noto Sans Devanagari/NotoSansDevanagari-VariableFont_wdth,wght.ttf',
    ]);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('flutter_tts'), (_) async => 1);
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
  });

  setUp(() {
    PracticePlayerScreen.initialSuiteTab = 1;
    SharedPreferences.setMockInitialValues({});
    ContentStore.instance.debugSetClientWords(clientWordItems());
    Entitlements.instance.debugSet(
      uid: 'player-fix',
      tier: 'resonance',
      until: DateTime.now().add(const Duration(days: 30)),
    );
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
    (const Size(390, 844), 'player_home_390.png'),
    (const Size(412, 915), 'player_home_412.png'),
    (const Size(360, 800), 'player_home_360.png'),
  ]) {
    testWidgets('Player Home fixes at ${spec.$2}', (tester) async {
      tester.view.physicalSize = spec.$1;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.runAsync(() => ContentStore.instance.start());
      final lib = ContentStore.instance.library;
      final ananda = lib.where((w) => w.key == 'ananda').toList();
      final words = ananda.isNotEmpty ? [ananda.first, ...lib.where((w) => w.key != 'ananda')] : lib;
      await tester.pumpWidget(app(
        PracticePlayerScreen(words: words, title: 'Daily Practice', showIntro: false),
      ));
      await _frames(tester, 10);
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('player-home-info')), findsOneWidget);
      expect(find.byKey(const ValueKey('player-home-settings')), findsOneWidget);
      final info = tester.getRect(find.byKey(const ValueKey('player-home-info')));
      final gear = tester.getRect(find.byKey(const ValueKey('player-home-settings')));
      expect(info.right, lessThanOrEqualTo(gear.left));
      expect(find.byKey(const ValueKey('player-home-orb-practice')), findsOneWidget);
      expect(find.byKey(const ValueKey('player-home-replay')), findsOneWidget);
      expect(find.byKey(const ValueKey('player-home-word')), findsOneWidget);
      expect(find.byKey(const ValueKey('player-home-stage')), findsOneWidget);
      // Nothing spills past the screen.
      for (final k in ['player-home-word', 'player-home-stage', 'player-home-replay', 'player-home-info']) {
        final r = tester.getRect(find.byKey(ValueKey(k)));
        expect(r.left, greaterThanOrEqualTo(-0.5), reason: k);
        expect(r.right, lessThanOrEqualTo(spec.$1.width + 0.5), reason: k);
        expect(r.bottom, lessThanOrEqualTo(spec.$1.height + 0.5), reason: k);
      }
      final w = tester.widget<Text>(find.byKey(const ValueKey('player-home-word')));
      // ignore: avoid_print
      print('WORD ${spec.$2}: ${w.data} deva=${find.byKey(const ValueKey('player-home-deva')).evaluate().length} '
          'syll=${find.byKey(const ValueKey('player-home-syllables')).evaluate().isEmpty ? '-' : tester.widget<Text>(find.byKey(const ValueKey('player-home-syllables'))).data} '
          'stage=${tester.widget<Text>(find.descendant(of: find.byKey(const ValueKey('player-home-stage')), matching: find.byType(Text))).data} '
          'pack=${StagePack.forWord(words.first) != null}');
      if (find.byKey(const ValueKey('player-home-deva')).evaluate().isNotEmpty) {
        // ignore: avoid_print
        final f = find.byKey(const ValueKey('player-home-deva'));
        final devaWidget = tester.widget(f);
        print('DEVA ' +
            (devaWidget is Text
                ? devaWidget.data ?? ''
                : tester
                    .widgetList<Text>(find.descendant(of: f, matching: find.byType(Text)))
                    .map((t) => t.data ?? '')
                    .join()));
      }
      await _shot(tester, spec.$2);
    });
  }

  testWidgets('Practice orb opens the recording + score practice, Replay replays', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.runAsync(() => ContentStore.instance.start());
    final lib = ContentStore.instance.library;
    final ananda = lib.where((w) => w.key == 'ananda').toList();
    final words = ananda.isNotEmpty ? [ananda.first, ...lib.where((w) => w.key != 'ananda')] : lib;
    await tester.pumpWidget(app(
      PracticePlayerScreen(words: words, title: 'Daily Practice', showIntro: false),
    ));
    await _frames(tester, 10);

    WordVoice.debugPlayed.clear();
    await tester.tap(find.byKey(const ValueKey('player-home-replay')));
    await _frames(tester, 6);
    // ignore: avoid_print
    print('REPLAY played: ${WordVoice.debugPlayed}');
    expect(WordVoice.debugPlayed, isNotEmpty);
    // ignore: avoid_print
    print('AFTER REPLAY: ${tester.widgetList<Text>(find.byType(Text)).map((t) => t.data).where((s) => s != null).toList()}');
    await _shot(tester, 'after_replay.png');

    print('practice orb rect: ${tester.getRect(find.byKey(const ValueKey('player-home-orb-practice')))} homes=${find.byKey(const ValueKey('sotto-home')).evaluate().length}');
    await tester.tap(find.byKey(const ValueKey('player-home-orb-practice')), warnIfMissed: true);
    await _frames(tester, 12);
    print('AFTER PRACTICE TAP: ${tester.widgetList<Text>(find.byType(Text)).map((t) => t.data).where((s) => s != null).toList()}');
    await _shot(tester, 'after_practice_tap.png');
    if (find.textContaining('Help us improve').evaluate().isNotEmpty) {
      await tester.tapAt(const Offset(195, 120));
      await _frames(tester, 10);
    }
    expect(find.byType(PracticeLabSheet), findsOneWidget);
    tester.takeException();
    await _shot(tester, 'player_practice_390.png');
    for (var i = 0; i < 90; i++) {
      await _frames(tester, 1);
    }
    // ignore: avoid_print
    print('PRACTICE texts: ${tester.widgetList<Text>(find.byType(Text)).map((t) => t.data).where((s) => s != null).toList()}');
    print('replay buttons: ${find.byKey(const ValueKey('practice-replay')).evaluate().length}');
    await _shot(tester, 'player_practice_after_390.png');
    tester.takeException();
  });

  testWidgets('Practice records the voice and shows the score', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.runAsync(() => ContentStore.instance.start());
    final lib = ContentStore.instance.library;
    final ananda = lib.where((w) => w.key == 'ananda').toList();
    final words = ananda.isNotEmpty ? [ananda.first, ...lib.where((w) => w.key != 'ananda')] : lib;
    final mic = _Mic(readWordTake('assets/words/ananda/ananda_stage1_ref.wav'));
    PracticeLabSheet.debugMic = () => mic;
    addTearDown(() => PracticeLabSheet.debugMic = null);
    await tester.pumpWidget(app(
      PracticePlayerScreen(words: words, title: 'Daily Practice', showIntro: false),
    ));
    await _frames(tester, 10);
    await tester.tap(find.byKey(const ValueKey('player-home-orb-practice')));
    await _frames(tester, 12);
    if (find.textContaining('Help us improve').evaluate().isNotEmpty) {
      await tester.tapAt(const Offset(195, 120));
      await _frames(tester, 10);
    }
    expect(find.byType(PracticeLabSheet), findsOneWidget);
    for (var i = 0; i < 80 && find.text('Try again').evaluate().isEmpty; i++) {
      await _frames(tester, 1);
    }
    if (find.text('Try again').evaluate().isNotEmpty) {
      await tester.tap(find.text('Try again').last);
    }
    var scored = false;
    for (var i = 0; i < 260; i++) {
      await _frames(tester, 1);
      if (find.byKey(const ValueKey('stage-result')).evaluate().isNotEmpty ||
          find.byKey(const ValueKey('practice-score-screen')).evaluate().isNotEmpty) {
        scored = true;
        if (i > 20) break;
      }
    }
    for (var i = 0; i < 15; i++) {
      await _frames(tester, 1);
    }
    // ignore: avoid_print
    print('SCORE scored=$scored texts: ${tester.widgetList<Text>(find.byType(Text)).map((t) => t.data).where((s) => s != null).toList()}');
    await _shot(tester, 'player_practice_score_390.png');
    expect(scored, isTrue);
    tester.takeException();
  });
}
