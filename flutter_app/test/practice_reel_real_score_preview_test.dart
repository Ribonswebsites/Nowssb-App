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
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/practice_overlay.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/test_fonts.dart';
import 'support/client_words_fixture.dart';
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
Future<void> _save(WidgetTester t, String path) async {
  await t.runAsync(() async {
    final b = _shotKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final img = await b.toImage(pixelRatio: 2.0);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File(path).parent.createSync(recursive: true);
    File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

void main() {
  final key = wordBundled('america') ? 'america' : 'ohayo';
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
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    StageProgressStore.debugAccount = 'practice-reel';
    StageProgressStore.instance.debugReset();
    ContentStore.instance.debugSetClientWords(clientWordItems());
    Entitlements.instance.debugSet(uid: 'practice-reel', tier: 'resonance', until: DateTime.now().add(const Duration(days: 30)));
  });

  Future<void> pump(WidgetTester t, {required bool staged}) async {
    t.view.physicalSize = const Size(390 * 2, 844 * 2);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    final w = ContentStore.instance.library.firstWhere((w) => w.key == key);
    PracticeLabSheet.debugMic = () => _Mic(readWordTake('assets/words/$key/${key}_stage1_ref.wav'));
    final pack = StagePack.forWord(w)!;
    await t.pumpWidget(RepaintBoundary(
      key: _shotKey,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(brightness: Brightness.dark, fontFamily: 'DM Sans', fontFamilyFallback: const ['NotoDeva']),
        home: PracticeLabSheet(
          word: w,
          pack: staged ? pack : null,
          stage: staged ? pack.stages.first : null,
          onSpeak: () async {},
          onClose: () {},
          video: '',
        ),
      ),
    ));
    await t.pump(const Duration(milliseconds: 300));
  }

  testWidgets('real 390x844 staged practice and score', (t) async {
    await pump(t, staged: false);
    await t.runAsync(() => precacheImage(const AssetImage('assets/practice/practice_orb_still.jpg'), _shotKey.currentContext!));
    await t.runAsync(() => precacheImage(const AssetImage('assets/practice/practice_score_lens_orb_still.jpg'), _shotKey.currentContext!));
    await t.pump(const Duration(milliseconds: 400));
    await _save(t, '/workspace/practice-reel/v5/after-real-idle-390x844.png');

    await pump(t, staged: true);
    if (find.byKey(const ValueKey('practice-try-again')).evaluate().isNotEmpty) {
      await t.tap(find.byKey(const ValueKey('practice-try-again')));
      await t.pump(const Duration(milliseconds: 200));
    }
    for (var i = 0; i < 60 && find.byKey(const ValueKey('practice-live-orb')).evaluate().isEmpty; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 3)));
      await t.pump(const Duration(milliseconds: 100));
    }
    await _save(t, '/workspace/practice-reel/v5/after-real-recording-390x844.png');
    for (var i = 0; i < 250 && find.byKey(const ValueKey('practice-evaluating-screen')).evaluate().isEmpty; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 3)));
      await t.pump(const Duration(milliseconds: 50));
    }
    await t.runAsync(() => precacheImage(const AssetImage('assets/practice/practice_eval_pendant_still.jpg'), _shotKey.currentContext!));
    await t.pump(const Duration(milliseconds: 100));
    await _save(t, '/workspace/practice-reel/v5/after-real-evaluating-1.png');
    await t.pump(const Duration(milliseconds: 600));
    await _save(t, '/workspace/practice-reel/v5/after-real-evaluating-2.png');
    await t.pump(const Duration(milliseconds: 600));
    await _save(t, '/workspace/practice-reel/v5/after-real-evaluating-3.png');
    for (var i = 0; i < 250 && find.byKey(const ValueKey('stage-result')).evaluate().isEmpty; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 3)));
      await t.pump(const Duration(milliseconds: 100));
    }
    for (var i = 0; i < 20; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    await _save(t, '/workspace/practice-reel/v5/after-real-score-390x844.png');
  });
}
