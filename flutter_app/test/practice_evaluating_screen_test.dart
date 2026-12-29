// Evaluating screen: Df-CjzkDJOr slide 1, waveform fill, 5 s hold, then score.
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
import 'package:nowssb/features/stage_practice/stage_mic.dart';
import 'package:nowssb/features/stage_practice/stage_pack.dart';
import 'package:nowssb/features/stage_practice/stage_progress.dart';
import 'package:nowssb/media/nwsb_video.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/practice_overlay.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/client_words_fixture.dart';
import 'support/offline_google_fonts.dart';
import 'support/test_fonts.dart';
import 'support/word_take_audio.dart';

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

final _shotKey = GlobalKey();

Future<void> _tick(WidgetTester t, [int ms = 50]) async {
  await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 3)));
  await t.pump(Duration(milliseconds: ms));
}

Future<void> _shot(WidgetTester t, String name) async {
  final dir = Platform.environment['EVAL_SHOTS'];
  if (dir == null) return;
  await t.runAsync(() async {
    final b = t.renderObject<RenderRepaintBoundary>(find.byKey(_shotKey));
    final img = await b.toImage(pixelRatio: 2);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    Directory(dir).createSync(recursive: true);
    File('$dir/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

void main() {
  final key = wordBundled('america') ? 'america' : 'ohayo';
  if (!wordBundled(key)) {
    test('evaluating screen needs a bundled teacher word', () {}, skip: 'No teacher word bundled.');
    return;
  }

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await setUpOfflineGoogleFonts();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('flutter_tts'), (_) async => 1);
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
    await loadDmSans();
    await loadMaterialIcons();
    await loadDevanagari();
    await loadTestFont('Outfit', [
      'assets/google_fonts/Outfit-ExtraLight.ttf',
      'assets/google_fonts/Outfit-Light.ttf',
      'assets/google_fonts/Outfit-Regular.ttf',
    ]);
  });

  tearDown(() {
    VideoPool.instance.debugDropAll();
    PracticeLabSheet.debugMic = null;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    StageProgressStore.debugAccount = 'eval-screen';
    StageProgressStore.instance.debugReset();
    ContentStore.instance.debugSetClientWords(clientWordItems());
    Entitlements.instance.debugSet(
      uid: 'eval-screen',
      tier: 'resonance',
      until: DateTime.now().add(const Duration(days: 30)),
    );
  });

  testWidgets('evaluating slide stays 5 s, then the score appears', (t) async {
    t.view.physicalSize = const Size(780, 1688);
    t.view.devicePixelRatio = 2;
    t.view.padding = const FakeViewPadding(top: 94, bottom: 68);
    addTearDown(t.view.reset);

    final w = ContentStore.instance.library.firstWhere((e) => e.key == key);
    final pack = StagePack.forWord(w)!;
    PracticeLabSheet.debugMic = () => _Mic(readWordTake('assets/words/$key/${key}_stage1_ref.wav'));

    await t.pumpWidget(RepaintBoundary(
      key: _shotKey,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(brightness: Brightness.dark, fontFamily: 'DM Sans'),
        home: PracticeLabSheet(
          word: w,
          pack: pack,
          stage: pack.stages.first,
          onSpeak: () async {},
          onClose: () {},
          video: '',
        ),
      ),
    ));
    await t.pump(const Duration(milliseconds: 300));

    for (var i = 0; i < 80 && find.byKey(const ValueKey('practice-listening')).evaluate().isEmpty; i++) {
      await _tick(t);
    }
    expect(find.byKey(const ValueKey('practice-listening')), findsOneWidget);

    final stop = find.byKey(const ValueKey('practice-stop'));
    if (stop.evaluate().isNotEmpty) await t.tap(stop);

    for (var i = 0; i < 80 && find.byKey(const ValueKey('practice-evaluating-screen')).evaluate().isEmpty; i++) {
      await _tick(t);
    }
    expect(find.byKey(const ValueKey('practice-evaluating-screen')), findsOneWidget);
    expect(find.byKey(const ValueKey('practice-evaluating-headline')), findsOneWidget);
    expect(find.byKey(const ValueKey('practice-evaluating-progress')), findsOneWidget);
    expect(find.byKey(const ValueKey('practice-evaluating-waveform')), findsOneWidget);
    expect(find.byKey(const ValueKey('practice-evaluating-transcript')), findsOneWidget);
    expect(find.byKey(const ValueKey('practice-evaluating-date')), findsOneWidget);
    final film = t.widget<NwsbVideo>(find.byKey(const ValueKey('practice-eval-waveform-video')));
    expect(film.asset, 'assets/practice/practice_eval_waveform.mp4');
    expect(film.poster, 'assets/practice/practice_eval_waveform_poster.png');
    expect(film.loop, isFalse);
    expect(find.byKey(const ValueKey('practice-eval-pendant')), findsNothing);
    expect(find.text('0:05'), findsOneWidget);
    await t.runAsync(() => precacheImage(
          const AssetImage('assets/practice/practice_eval_waveform_poster.png'),
          _shotKey.currentContext!,
        ));
    await t.pump(const Duration(milliseconds: 80));
    await _shot(t, 'evaluating-start');

    // Waveform is partway through the 5 s fill.
    for (var i = 0; i < 50; i++) {
      await _tick(t, 50);
    }
    expect(find.byKey(const ValueKey('practice-evaluating-screen')), findsOneWidget);
    await _shot(t, 'evaluating-2s');

    // Still evaluating after 4 s.
    for (var i = 0; i < 30; i++) {
      await _tick(t, 50);
    }
    expect(find.byKey(const ValueKey('practice-evaluating-screen')), findsOneWidget);
    expect(find.byKey(const ValueKey('practice-score-screen')), findsNothing);
    await _shot(t, 'evaluating-4s');

    // After the 5 s hold the score is shown.
    for (var i = 0; i < 80 &&
        find.byKey(const ValueKey('practice-score-screen')).evaluate().isEmpty &&
        find.byKey(const ValueKey('stage-result')).evaluate().isEmpty; i++) {
      await _tick(t, 50);
    }
    expect(
      find.byKey(const ValueKey('practice-score-screen')).evaluate().isNotEmpty ||
          find.byKey(const ValueKey('stage-result')).evaluate().isNotEmpty,
      isTrue,
    );
    expect(find.byKey(const ValueKey('practice-evaluating-screen')), findsNothing);
    await _shot(t, 'score-after-eval');
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 2));
  });
}
