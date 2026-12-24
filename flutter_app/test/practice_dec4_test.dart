// Practice sheet countdown + instruction drop (Ribon, Nov 30): a perfect
// circle 3-2-1 with sweep, ripples, specks and a burst; a drop that opens
// into a glass bar of two instructions as wide as the buttons.
// (Helpers as in practice_card_test.)
// Practice tap card (Ribon, Nov 30): after the 3-2-1 the word card comes
// back above the PRACTICE sheet — no stage pills, no "recorded stages
// passed" line — with the Devanagari as the recording writes it, English
// under it, and the akshara being said lit in white as you speak. Small live
// bars sit to the right of LISTENING. Shots at 360 px and 1.3x text.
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

final _out = shotDir('practice-dec4');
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
  // These play and score a teacher's real recording. America is not bundled
  // right now, so they run on Ohayo (3 stages, bundled again). If neither is
  // bundled they are skipped, never passed without testing anything.
  final key = wordBundled('america') ? 'america' : 'ohayo';
  if (!wordBundled(key)) {
    test('teacher recording tests need America or Ohayo', () {},
        skip: 'Neither America nor Ohayo is bundled right now.');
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
    WordVoice.debugPlay = null;
  });
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    StageProgressStore.debugAccount = 'practice-card';
    StageProgressStore.instance.debugReset();
    ContentStore.instance.debugSetClientWords(
        clientWordItems());
    Entitlements.instance.debugSet(uid: 'practice-card', tier: 'resonance', until: DateTime.now().add(const Duration(days: 30)));
  });

  Future<_Mic> pumpSheet(WidgetTester t, {double width = 360, double scale = 1.3}) async {
    t.view.physicalSize = Size(width * 2, 800 * 2);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    final w = _lib(key);
    final mic = _Mic(readWordTake('assets/words/$key/${key}_stage1_ref.wav'));
    PracticeLabSheet.debugMic = () => mic;
    final pack = StagePack.forWord(w)!;
    final nav = RewardOverlay.navigatorKey;
    final photo = wordPhotoFor(key);
    await t.pumpWidget(RepaintBoundary(
      key: _shotKey,
      child: MaterialApp(
        navigatorKey: nav,
        debugShowCheckedModeBanner: false,
        theme: ThemeData(brightness: Brightness.dark, fontFamily: 'DM Sans', fontFamilyFallback: const ['NotoDeva']),
        builder: (c, child) => MediaQuery(
          data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: Scaffold(
          key: const ValueKey('player-host'),
          backgroundColor: Colors.black,
          body: photo == null ? const SizedBox.expand() : SizedBox.expand(child: Image.file(File(photo), fit: BoxFit.cover)),
        ),
      ),
    ));
    if (photo != null) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 400)));
    }
    await t.pump();
    showGeneralDialog<void>(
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
    return mic;
  }

  Future<void> toIdle(WidgetTester t) async {
    // The take starts by itself; Cancel during the 3-2-1 lands on the
    // Start / Replay screen.
    for (var ms = 0; ms < 6000; ms += 50) {
      await _tick(t);
      if (find.byKey(const ValueKey('practice-cancel')).evaluate().isNotEmpty) break;
    }
    await t.tap(find.byKey(const ValueKey('practice-cancel')));
    for (var i = 0; i < 40; i++) {
      await _tick(t, 30);
    }
  }

  testWidgets('idle: a plain white circle in the middle, no orb animation, Try again not Start', (t) async {
    await pumpSheet(t);
    await toIdle(t);
    // Ribon, Dec 16: no orb animation in the middle of the sheet.
    expect(find.byKey(const ValueKey('practice-idle-circle')), findsOneWidget);
    expect(find.byKey(const ValueKey('practice-idle-composing')), findsNothing);
    // The only orb animation is the one in the top word card.
    expect(find.byType(ThinkingOrb), findsOneWidget);
    expect(find.descendant(of: find.byKey(const ValueKey('practice-card-orb')), matching: find.byType(ThinkingOrb)), findsOneWidget);
    expect(find.byKey(const ValueKey('practice-live-orb')), findsNothing, reason: 'the glossy orb is for LISTENING only');
    await _shot(t, '1-idle-try-again-replay');
    expect(find.text('Start'), findsNothing);
    expect(find.textContaining('Tap Start'), findsNothing);
    expect(find.text('Try again'), findsOneWidget);
    expect(find.text('Replay'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('listening: the glossy orb, same 112 size as before, no black disc, no glow', (t) async {
    await pumpSheet(t);
    await toIdle(t);
    await t.tap(find.text('Try again'));
    var seen = false;
    for (var ms = 0; ms < 6000 && !seen; ms += 50) {
      await _tick(t);
      if (find.byKey(const ValueKey('practice-listening')).evaluate().isNotEmpty) {
        seen = true;
        for (var k = 0; k < 14; k++) {
          await _tick(t);
        }
      }
    }
    expect(seen, isTrue);
    final orb = find.byKey(const ValueKey('practice-live-orb')).first;
    final sz = t.getSize(orb);
    expect(sz.width, lessThanOrEqualTo(112 * 1.12));
    expect(sz.width, greaterThanOrEqualTo(112));
    // No glow: nothing in the listening box paints a BoxShadow.
    final shadowed = find.descendant(
      of: find.byKey(const ValueKey('practice-listening')),
      matching: find.byWidgetPredicate((w) => w is Container && w.decoration is BoxDecoration && (w.decoration! as BoxDecoration).boxShadow != null),
    );
    expect(shadowed, findsNothing);
    expect(find.byKey(const ValueKey('practice-idle-composing')), findsNothing);
    await _shot(t, '2-listening-orb');
    // The word card carries the orb animation and the stage, no silver waves.
    expect(find.byKey(const ValueKey('practice-card-silver-waves')), findsNothing);
    expect(find.descendant(of: find.byKey(const ValueKey('practice-card-orb')), matching: find.byType(ThinkingOrb)), findsOneWidget);
    expect(find.descendant(of: find.byKey(const ValueKey('practice-word-card')), matching: find.text('Stage 1')), findsOneWidget);
    // Listening: only the video, no orb animation, ticks or burst around it.
    expect(find.descendant(of: find.byKey(const ValueKey('practice-listening')), matching: find.byType(ThinkingOrb)), findsNothing);
    expect(find.descendant(of: find.byKey(const ValueKey('practice-listening')), matching: find.byType(CustomPaint)), findsNothing);
    expect(find.byKey(const ValueKey('practice-burst')), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('the +coins card waits while a recording take is running', (t) async {
    await pumpSheet(t);
    await toIdle(t);
    expect(PendingCoins.instance.popupHeld, isFalse, reason: 'idle: no take running');
    await t.tap(find.text('Try again'));
    var held = false;
    for (var ms = 0; ms < 6000 && !held; ms += 50) {
      await _tick(t);
      held = PendingCoins.instance.popupHeld;
    }
    expect(held, isTrue, reason: 'held from the 3-2-1 to the result');
    // Tear the sheet down: the hold is let go.
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(milliseconds: 100));
    expect(PendingCoins.instance.popupHeld, isFalse);
  });

  testWidgets('+5 Practice Ring · listen card shows only AFTER the take, never while Stop is showing', (t) async {
    RewardOverlay.debugPlayInTests = true;
    PendingCoins.debugIgnoreGates = true;
    addTearDown(() {
      RewardOverlay.debugPlayInTests = false;
      PendingCoins.debugIgnoreGates = false;
      EconomyApi.debugHandler = null;
    });
    await PendingCoins.instance.debugReset();
    EconomyApi.debugHandler = (name, data) async => <String, dynamic>{'coins': 5};
    await pumpSheet(t);
    final card = find.byKey(const Key('coin-collect-button'));
    final stop = find.byKey(const ValueKey('practice-stop'));
    // Into the take.
    for (var ms = 0; ms < 8000 && stop.evaluate().isEmpty; ms += 50) {
      await _tick(t);
    }
    expect(stop, findsOneWidget, reason: 'recording: Stop is showing');
    // The teacher recording finished and earned the coins right now.
    unawaited(PendingCoins.instance.offer('ring_listen'));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 80)));
    var cardWhileStop = false;
    for (var i = 0; i < 30 && stop.evaluate().isNotEmpty; i++) {
      await _tick(t, 100);
      if (card.evaluate().isNotEmpty) cardWhileStop = true;
    }
    // (The take may end by itself; what matters is the order.)
    expect(cardWhileStop, isFalse, reason: 'never a pop-up while Stop is on screen');
    if (stop.evaluate().isNotEmpty) {
      await t.tap(stop);
    }
    var shown = false;
    for (var i = 0; i < 80 && !shown; i++) {
      await _tick(t, 100);
      shown = card.evaluate().isNotEmpty;
    }
    expect(shown, isTrue, reason: 'the card comes once the take is finished');
    expect(stop, findsNothing);
    expect(find.textContaining('Practice Ring'), findsWidgets);
    await _shot(t, '3-coins-after-take');
    await t.tap(find.text('Later'));
    await t.pump(const Duration(seconds: 1));
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 15));
  });

  testWidgets('Try again/Replay: top word card has the orb and Stage 1, plain circle in the middle', (t) async {
    await pumpSheet(t);
    final stop = find.byKey(const ValueKey('practice-stop'));
    final tryAgain = find.byKey(const ValueKey('practice-try-again'));
    final cancel = find.byKey(const ValueKey('practice-cancel'));
    // One real take: 3-2-1, listening, Stop, result.
    for (var ms = 0; ms < 8000 && stop.evaluate().isEmpty; ms += 50) {
      await _tick(t);
    }
    expect(stop, findsOneWidget);
    await t.tap(stop);
    for (var ms = 0; ms < 20000 && tryAgain.evaluate().isEmpty; ms += 50) {
      await _tick(t);
    }
    expect(tryAgain, findsOneWidget);
    // Try again, then Cancel in the 3-2-1: back on Start / Replay with the word card up.
    await t.tap(tryAgain);
    for (var ms = 0; ms < 4000 && cancel.evaluate().isEmpty; ms += 50) {
      await _tick(t);
    }
    await t.tap(cancel);
    for (var i = 0; i < 40; i++) {
      await _tick(t, 30);
    }
    expect(find.text('Start'), findsNothing);
    expect(find.text('Try again'), findsOneWidget);
    expect(find.text('Replay'), findsOneWidget);
    expect(find.byKey(const ValueKey('practice-word-card')), findsOneWidget, reason: 'the top word card is there');
    expect(find.byKey(const ValueKey('practice-card-silver-waves')), findsNothing, reason: 'no waves in the top slot');
    expect(find.descendant(of: find.byKey(const ValueKey('practice-card-orb')), matching: find.byType(ThinkingOrb)), findsOneWidget,
        reason: 'the orb animation sits in the top card');
    expect(find.descendant(of: find.byKey(const ValueKey('practice-word-card')), matching: find.text('Stage 1')), findsOneWidget);
    expect(find.byKey(const ValueKey('practice-idle-circle')), findsOneWidget, reason: 'plain circle in the middle');
    expect(find.byType(ThinkingOrb), findsOneWidget, reason: 'only the top card has the orb');
    await _shot(t, '1b-try-again-replay-with-top-card');
  });
}
