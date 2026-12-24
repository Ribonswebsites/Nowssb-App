// Practice pop-up rebuilt (Ribon, Dec 16): no Start button (Try again), no
// orb animation in the middle (a plain white circle, the score after the
// take), the 3-2-1 in a plain white circle, only the orb video while
// listening, the top word card with the orb animation and "Stage N".
// Played end to end the way a user does on a phone and a tablet: open,
// 3-2-1, listen, Stop, score, Try again, Cancel, close with X, and the
// Android back gesture. Each phase is photographed.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_thinking_orbs/flutter_thinking_orbs.dart';
import 'package:nowssb/data/content.dart';
import 'package:nowssb/data/entitlements.dart';
import 'package:nowssb/data/models.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/data/word_photos.dart';
import 'package:nowssb/data/word_voice.dart';
import 'package:nowssb/features/economy/coin_collect.dart' show PendingCoins;
import 'package:nowssb/features/economy/economy_api.dart';
import 'package:nowssb/features/economy/reward_overlay.dart';
import 'package:nowssb/features/stage_practice/stage_mic.dart';
import 'package:nowssb/features/stage_practice/stage_pack.dart';
import 'package:nowssb/features/stage_practice/stage_progress.dart';
import 'package:nowssb/media/nwsb_video.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/practice_overlay.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/test_fonts.dart';
import 'support/shot_dir.dart';
import 'support/client_words_fixture.dart';
import 'support/word_take_audio.dart';

final _out = shotDir('practice-dec16');
final _shotKey = GlobalKey();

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
  int starts = 0;
  Timer? _feed;
  @override
  String? get lastPath => null;
  @override
  Future<bool> hasPermission() async => true;

  @override
  Future<void> prepare() async {}
  @override
  Future<void> start(String name, void Function(double dbfs) level) async {
    starts++;
    // Room quiet first, then the word, then quiet.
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

Word _lib(String key) => ContentStore.instance.library.firstWhere((w) => w.key == key);

Future<void> _shot(WidgetTester t, String name) async {
  await t.runAsync(() async {
    final b = t.renderObject<RenderRepaintBoundary>(find.byKey(_shotKey));
    final img = await b.toImage(pixelRatio: 2);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    Directory(_out).createSync(recursive: true);
    File('$_out/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Future<void> _tick(WidgetTester t, [int ms = 50]) async {
  await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 3)));
  await t.pump(Duration(milliseconds: ms));
}

void main() {
  // Plays and scores a real recording: America if bundled, else Ohayo.
  final key = wordBundled('america') ? 'america' : 'ohayo';
  if (!wordBundled(key)) {
    test('practice flow needs America or Ohayo', () {}, skip: 'Neither America nor Ohayo is bundled right now.');
    return;
  }
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('flutter_tts'), (_) async => 1);
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
    await loadDmSans();
    await loadMaterialIcons();
    await loadTestFont('NotoDeva', [
      '/usr/share/fonts/truetype/sand-box/google/Noto Sans Devanagari/NotoSansDevanagari-VariableFont_wdth,wght.ttf',
    ]);
  });
  tearDown(() {
    VideoPool.instance.debugDropAll();
    PracticeLabSheet.debugMic = null;
    PracticeLabSheet.debugOnPhase = null;
    WordVoice.debugPlay = null;
  });
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    StageProgressStore.debugAccount = 'practice-dec16';
    StageProgressStore.instance.debugReset();
    ContentStore.instance.debugSetClientWords(clientWordItems());
    Entitlements.instance.debugSet(uid: 'practice-dec16', tier: 'resonance', until: DateTime.now().add(const Duration(days: 30)));
  });

  final sheet = find.byType(PracticeLabSheet);
  Finder inSheet(Finder f) => find.descendant(of: sheet, matching: f);

  /// The only orb animation in the pop-up is the one in the top word card.
  void onlyCardOrb(WidgetTester t, String when) {
    final orbs = inSheet(find.byType(ThinkingOrb)).evaluate().length;
    final inCard = find.descendant(of: find.byKey(const ValueKey('practice-card-orb')), matching: find.byType(ThinkingOrb)).evaluate().length;
    expect(orbs, inCard, reason: '$when: no orb animation outside the top card');
    expect(inSheet(find.text('Start')), findsNothing, reason: '$when: no Start button');
    expect(inSheet(find.textContaining('Tap Start')), findsNothing, reason: '$when: no Start in the copy');
    expect(find.byKey(const ValueKey('practice-card-silver-waves')), findsNothing, reason: '$when: no waves');
    expect(find.byKey(const ValueKey('practice-burst')), findsNothing, reason: '$when: no burst');
  }

  for (final size in const [('phone', Size(412, 915), 1.0), ('small-phone', Size(360, 800), 1.3), ('tablet', Size(800, 1280), 1.0)]) {
    testWidgets('${size.$1}: open, 3-2-1, listen, Stop, score, Try again, Cancel, close, back gesture', (t) async {
      t.view.physicalSize = size.$2 * 2;
      t.view.devicePixelRatio = 2;
      addTearDown(t.view.reset);
      final w = _lib(key);
      final mic = _Mic(readWordTake('assets/words/$key/${key}_stage1_ref.wav'));
      PracticeLabSheet.debugMic = () => mic;
      final phases = <PracticeSheetPhase>[];
      PracticeLabSheet.debugOnPhase = phases.add;
      final pack = StagePack.forWord(w)!;
      final nav = GlobalKey<NavigatorState>();
      await t.pumpWidget(RepaintBoundary(
        key: _shotKey,
        child: MaterialApp(
          navigatorKey: nav,
          debugShowCheckedModeBanner: false,
          theme: ThemeData(brightness: Brightness.dark, fontFamily: 'DM Sans', fontFamilyFallback: const ['NotoDeva']),
          builder: (c, child) => MediaQuery(
            data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(size.$3)),
            child: child!,
          ),
          home: const Scaffold(key: ValueKey('app-home'), backgroundColor: Colors.black),
        ),
      ));
      // Hosted the way the Player hosts it: the Player page (which never
      // pops on back) with the practice pop-up as a dialog route on top.
      nav.currentState!.push(MaterialPageRoute<void>(
        builder: (_) => const PopScope(
          canPop: false,
          child: Scaffold(key: ValueKey('player-host'), backgroundColor: Color(0xFF15151A), body: SizedBox.expand()),
        ),
      ));
      await t.pumpAndSettle();
      void open() => showGeneralDialog<void>(
            context: nav.currentContext!,
            barrierDismissible: true,
            barrierLabel: 'Practice',
            barrierColor: Colors.transparent,
            pageBuilder: (ctx, _, __) => PracticeLabSheet(
              word: w,
              pack: pack,
              stage: pack.stages.first,
              onSpeak: () async {},
              onClose: () => Navigator.of(ctx).pop(),
              video: '',
            ),
          );
      final shot = '${size.$1}-';
      Future<void> until(Finder f, {int ms = 8000}) async {
        for (var i = 0; i < ms ~/ 50 && f.evaluate().isEmpty; i++) {
          await _tick(t);
        }
        expect(f, findsWidgets, reason: 'waited for $f');
      }

      // 1. Open: the 3-2-1 starts by itself in a plain white circle.
      open();
      await t.pump(const Duration(milliseconds: 300));
      // The very first countdown frame: the bar already says what to do and
      // the top card already shows the orb and the stage.
      await until(find.byKey(const ValueKey('practice-countdown')));
      expect(inSheet(find.text('Get ready, say it when the circle ends')), findsOneWidget, reason: 'the bar is never blank');
      expect(find.descendant(of: find.byKey(const ValueKey('practice-word-card')), matching: find.text('Stage 1')), findsOneWidget,
          reason: 'stage written at the top during the 3-2-1');
      expect(find.descendant(of: find.byKey(const ValueKey('practice-card-orb')), matching: find.byType(ThinkingOrb)), findsOneWidget);
      await _shot(t, '${shot}0-countdown-first-frame');
      await until(find.byKey(const ValueKey('cd-2')));
      expect(inSheet(find.text('Get ready, say it when the circle ends')), findsOneWidget);
      await _tick(t, 100);
      onlyCardOrb(t, 'countdown');
      final cd = find.byKey(const ValueKey('practice-countdown'));
      expect(find.descendant(of: cd, matching: find.byType(CustomPaint)), findsNothing, reason: 'just a circle and the number');
      expect(find.descendant(of: cd, matching: find.text('2')), findsOneWidget);
      await _shot(t, '${shot}1-countdown');

      // 2. Listening: only the orb video; the top card has the orb and Stage 1.
      await until(find.byKey(const ValueKey('practice-listening')));
      for (var k = 0; k < 4; k++) {
        await _tick(t);
      }
      onlyCardOrb(t, 'listening');
      expect(find.descendant(of: find.byKey(const ValueKey('practice-listening')), matching: find.byType(ThinkingOrb)), findsNothing);
      expect(find.descendant(of: find.byKey(const ValueKey('practice-listening')), matching: find.byType(CustomPaint)), findsNothing);
      expect(find.byKey(const ValueKey('practice-live-orb')), findsOneWidget);
      expect(find.descendant(of: find.byKey(const ValueKey('practice-word-card')), matching: find.text('Stage 1')), findsOneWidget);
      expect(find.descendant(of: find.byKey(const ValueKey('practice-card-orb')), matching: find.byType(ThinkingOrb)), findsOneWidget);
      expect(inSheet(find.text('Say it now, it stops by itself')), findsOneWidget);
      await _shot(t, '${shot}2-listening');

      // 3. Stop (unless the take already ended by itself), then the score.
      final stop = find.byKey(const ValueKey('practice-stop'));
      if (stop.evaluate().isNotEmpty) await t.tap(stop);
      var shotScoring = false;
      final result = find.byKey(const ValueKey('stage-result'));
      for (var i = 0; i < 400 && result.evaluate().isEmpty; i++) {
        await _tick(t);
        if (!shotScoring && find.byKey(const ValueKey('practice-scoring-circle')).evaluate().isNotEmpty) {
          shotScoring = true;
          onlyCardOrb(t, 'scoring');
          expect(inSheet(find.text('Checking your voice')), findsOneWidget, reason: 'the bar says what is happening');
          expect(inSheet(find.text('Say it now, it stops by itself')), findsNothing);
          await _shot(t, '${shot}3-scoring');
        }
      }
      expect(result, findsOneWidget);
      for (var k = 0; k < 30; k++) {
        await _tick(t);
      }
      expect(find.byKey(const ValueKey('stage-score')), findsOneWidget, reason: 'the score shows after the take');
      expect(find.byKey(const ValueKey('meaning-card')), findsOneWidget, reason: 'the meaning card comes in on top');
      expect(find.byKey(const ValueKey('practice-idle-circle')), findsNothing);
      onlyCardOrb(t, 'score');
      expect(inSheet(find.text('Try again')), findsOneWidget);
      await _shot(t, '${shot}4-score');

      // 4. Try again: a new 3-2-1, then Cancel back to Try again / Replay.
      await t.tap(find.byKey(const ValueKey('practice-try-again')));
      await until(find.byKey(const ValueKey('practice-countdown')));
      expect(mic.starts, 1);
      await _shot(t, '${shot}5-try-again-countdown');
      await t.tap(find.byKey(const ValueKey('practice-cancel')));
      for (var k = 0; k < 20; k++) {
        await _tick(t, 30);
      }
      expect(find.byKey(const ValueKey('practice-idle-circle')), findsOneWidget, reason: 'plain circle, no orb animation');
      expect(inSheet(find.text('Try again')), findsOneWidget);
      expect(inSheet(find.text('Replay')), findsOneWidget);
      expect(inSheet(find.text('Tap Try again when you are ready')), findsOneWidget);
      onlyCardOrb(t, 'idle');
      await _shot(t, '${shot}6-idle-try-again');

      // 5. Close with X: back on the Player.
      await t.tap(inSheet(find.byWidgetPredicate((w) => w is Icon && (w.icon == Icons.close || w.icon == Icons.close_rounded))).last);
      for (var k = 0; k < 20; k++) {
        await _tick(t, 30);
      }
      expect(sheet, findsNothing);
      expect(find.byKey(const ValueKey('player-host')), findsOneWidget);

      // 6. Open again and use the Android back gesture: the pop-up closes,
      // the Player stays.
      open();
      await t.pump(const Duration(milliseconds: 300));
      await until(find.byKey(const ValueKey('practice-countdown')));
      await t.binding.handlePopRoute();
      for (var k = 0; k < 20; k++) {
        await _tick(t, 30);
      }
      expect(sheet, findsNothing);
      expect(find.byKey(const ValueKey('player-host')), findsOneWidget);
      await _shot(t, '${shot}7-back-on-player');

      expect(phases, containsAllInOrder([
        PracticeSheetPhase.countdown,
        PracticeSheetPhase.listening,
        PracticeSheetPhase.scoring,
        PracticeSheetPhase.result,
        PracticeSheetPhase.countdown,
        PracticeSheetPhase.idle,
      ]));
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 15));
    });
  }
}
