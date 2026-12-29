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
import 'package:nowssb/data/content.dart';
import 'package:nowssb/data/entitlements.dart';
import 'package:nowssb/data/models.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/data/word_photos.dart';
import 'package:nowssb/data/word_voice.dart';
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

final _out = shotDir('practicecard');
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

int _stageAksharas(String key) {
  final it = clientWordItems().firstWhere((e) => (e as Map)['key'] == key) as Map;
  return (((it['practice'] as Map)['stages'] as List).first as Map)['akshara'].length as int;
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
  final name = key == 'america' ? 'America' : 'Ohayo';
  final aksharas = _stageAksharas(key);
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
    final nav = GlobalKey<NavigatorState>();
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
    await t.pump(const Duration(milliseconds: 300));
    return mic;
  }

  Finder inCard(Finder f) => find.descendant(of: find.byKey(const ValueKey('practice-word-card')), matching: f);

  testWidgets('card after the 3-2-1, live bars by LISTENING, word lit as you speak, ends by itself and scores', (t) async {
    final mic = await pumpSheet(t);
    for (var i = 0; i < 20 && find.byKey(const ValueKey('practice-countdown')).evaluate().isEmpty; i++) {
      await t.pump(const Duration(milliseconds: 50));
    }
    // Counting down: the word card is already up with the stage (Ribon, Dec 16).
    expect(find.byKey(const ValueKey('practice-countdown')), findsOneWidget);
    expect(find.byKey(const ValueKey('practice-word-card')), findsOneWidget);
    expect(inCard(find.text('Stage 1')), findsOneWidget);
    for (var i = 0; i < 40 && find.byKey(const ValueKey('practice-countdown')).evaluate().isNotEmpty; i++) {
      await _tick(t);
    }
    // After the 3-2-1: the card is in, without stages.
    for (var i = 0; i < 8; i++) {
      await _tick(t);
    }
    expect(find.byKey(const ValueKey('practice-word-card')), findsOneWidget);
    expect(find.textContaining('recorded stages passed'), findsNothing);
    expect(find.textContaining('Coming soon'), findsNothing);
    expect(find.byKey(const ValueKey('stage-chip-1')), findsNothing);
    expect(find.byKey(const ValueKey('stage-progress-label')), findsNothing);
    // Devanagari as recorded, English under it.
    expect(inCard(find.byKey(const ValueKey('akshara-karaoke'))), findsOneWidget);
    final deva = t.getRect(inCard(find.byWidgetPredicate(
        (w) => w.key is ValueKey<String> && RegExp(r'^akshara-(on-)?[0-9]+$').hasMatch((w.key! as ValueKey<String>).value)).first));
    final eng = t.getRect(inCard(find.text(name)));
    expect(eng.top, greaterThan(deva.bottom - 4));
    expect(mic.starts, 1);
    expect(find.text('LISTENING'), findsOneWidget);
    expect(find.byKey(const ValueKey('practice-listening')), findsOneWidget);
    expect(find.byKey(const ValueKey('practice-live-orb')), findsOneWidget);
    final label = t.getRect(find.text('LISTENING'));
    final orb = find.byKey(const ValueKey('practice-live-orb'));
    // The glossy orb sits centred under LISTENING at the idle orb's size
    // (112, Ribon Dec 3: smaller, no black disc), not a tiny copy beside the
    // word and not a mic in a blob.
    // The new Player-look page puts the orb inside the tick dial, and the
    // status line (LISTENING) sits under the dial.
    expect(t.getRect(orb).bottom, lessThan(label.top + 4));
    expect(find.byKey(const ValueKey('practice-tick-dial')), findsWidgets);
    expect(t.getSize(orb).shortestSide, greaterThanOrEqualTo(112));
    expect(t.getSize(orb).shortestSide, lessThan(280));
    expect(find.byIcon(Icons.mic_rounded), findsNothing);
    expect(find.descendant(of: orb, matching: find.byType(ClipOval)), findsOneWidget);
    final film = t.widget<NwsbVideo>(find.descendant(of: orb, matching: find.byType(NwsbVideo)));
    expect(film.asset, 'assets/practice/practice_orb_active_loop.mp4');
    expect(film.loop, isTrue);
    expect(find.text('Say it now. It stops by itself.'), findsOneWidget);
    // Listening: Stop only (Nov 30 — no Replay into an open mic).
    expect(find.byKey(const ValueKey('practice-stop')), findsOneWidget);
    expect(find.text('Replay'), findsNothing);
    await _shot(t, '1-card-after-countdown');

    // As the word is said the light travels across the aksharas.
    final seen = <int>{};
    var midShot = false;
    for (var i = 0; i < 60; i++) {
      await _tick(t);
      for (var k = 0; k < aksharas; k++) {
        if (inCard(find.byKey(ValueKey('akshara-on-$k'))).evaluate().isNotEmpty) {
          seen.add(k);
          if (k == 2 && !midShot) {
            midShot = true;
            await _shot(t, '3-karaoke-midway');
          }
        }
      }
      if (i == 14) await _shot(t, '2-listening-live-orb');
      if (seen.contains(3)) break;
    }
    expect(seen, containsAll([for (var k = 0; k < aksharas; k++) k]), reason: 'light walks through every akshara');
    expect(midShot, isTrue);

    // Once the light has passed the whole word the take ends by itself and
    // is scored — no Stop needed.
    for (var i = 0; i < 200 && find.byKey(const ValueKey('stage-result')).evaluate().isEmpty; i++) {
      await _tick(t);
    }
    expect(find.byKey(const ValueKey('stage-result')), findsOneWidget);
    expect(find.byKey(const ValueKey('practice-word-card')), findsOneWidget);
    for (var i = 0; i < 20; i++) {
      await _tick(t);
    }
    await _shot(t, '4-after-auto-stop-score');
    expect(find.byKey(const ValueKey('practice-try-again')), findsOneWidget);
    expect(find.byKey(const ValueKey('practice-done')), findsOneWidget);
    expect(find.byKey(const ValueKey('practice-stop')), findsNothing);
  });

  testWidgets('Still mode: the large listening orb still shows', (t) async {
    await t.runAsync(() => Settings.instance.setFashionPlus(false));
    addTearDown(() => Settings.instance.setFashionPlus(true));
    await pumpSheet(t);
    var saw = false;
    for (var i = 0; i < 80; i++) {
      await _tick(t);
      if (find.byKey(const ValueKey('practice-live-orb')).evaluate().isNotEmpty) {
        saw = true;
        if (i > 40) break;
      }
    }
    expect(saw, isTrue);
    expect(t.takeException(), isNull);
    await _shot(t, '5-listening-still-mode');
  });

  testWidgets('swipe down closes the pop-up', (t) async {
    await pumpSheet(t);
    for (var i = 0; i < 30; i++) {
      await _tick(t);
    }
    expect(find.byType(PracticeLabSheet), findsOneWidget);
    await t.drag(find.byKey(const ValueKey('practice-screen')), const Offset(0, 220));
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 60));
    }
    expect(find.byType(PracticeLabSheet), findsNothing);
  });

  testWidgets('outside tap and back close the pop-up', (t) async {
    await pumpSheet(t);
    await t.tapAt(const Offset(20, 20));
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byType(PracticeLabSheet), findsNothing);
    await pumpSheet(t);
    await t.binding.handlePopRoute();
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byType(PracticeLabSheet), findsNothing);
  });

  testWidgets('no cut-off at 360 px and 1.3x across the take', (t) async {
    await pumpSheet(t, scale: 1.3);
    for (var i = 0; i < 120; i++) {
      await _tick(t);
    }
    expect(t.takeException(), isNull);
  });
}
