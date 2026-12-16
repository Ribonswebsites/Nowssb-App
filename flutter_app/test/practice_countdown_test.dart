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

final _out = shotDir('practicecard2');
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
    final mic = _Mic(File('assets/words/$key/${key}_stage1_ref.wav').readAsBytesSync());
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
    return mic;
  }

  testWidgets('drop frames, countdown frames, square ring, bar as wide as the buttons', (t) async {
    await pumpSheet(t);
    var ms = 0;
    final dropShots = {60: 'drop-1-falling', 160: 'drop-2-falling', 300: 'drop-3-splash', 440: 'drop-4-opening', 600: 'drop-5-glass-bar', 1100: 'drop-6-instruction-1'};
    final cdShots = <String>{};
    var squareChecked = false;
    var sawBurst = false;
    while (ms < 2600) {
      await t.pump(const Duration(milliseconds: 20));
      ms += 20;
      if (ms % 100 == 0) await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 2)));
      final name = dropShots.remove(ms);
      if (name != null) await _shot(t, name);
      final cd = find.byKey(const ValueKey('practice-countdown'));
      if (cd.evaluate().isNotEmpty) {
        final sz = t.getSize(cd.first);
        expect(sz.width, sz.height, reason: 'the countdown ring is a circle');
        // Ribon, Dec 16: just a plain white circle and the number. No
        // sweep, ripples, specks or glow painted in it.
        expect(find.descendant(of: cd.first, matching: find.byType(CustomPaint)), findsNothing);
        final box = t.widget<Container>(find.descendant(of: cd.first, matching: find.byType(Container)).first);
        final deco = box.decoration! as BoxDecoration;
        expect(deco.shape, BoxShape.circle);
        expect(deco.border!.top.color, Colors.white);
        expect(deco.boxShadow, isNull);
        squareChecked = true;
        for (final n in [3, 2, 1]) {
          if (find.byKey(ValueKey('cd-$n')).evaluate().isNotEmpty && !cdShots.contains('cd-$n') && ms > 340) {
            // a beat into the count: arc part-way, ripple out
            for (var k = 0; k < 9; k++) {
              await t.pump(const Duration(milliseconds: 20));
              ms += 20;
            }
            cdShots.add('cd-$n');
            await _shot(t, 'countdown-$n');
          }
        }
      }
      sawBurst |= find.byKey(const ValueKey('practice-burst')).evaluate().isNotEmpty;
    }
    expect(squareChecked, isTrue);
    expect(cdShots, containsAll(['cd-3', 'cd-2', 'cd-1']));
    expect(sawBurst, isFalse, reason: 'no burst when the countdown ends');
    // The glass bar spans exactly the button row (while listening that row
    // is the one Stop button).
    final bar = t.getRect(find.byKey(const ValueKey('practice-drop-intro')));
    final replay = t.getRect(find.byKey(const ValueKey('practice-stop')));
    final main = replay;
    expect((bar.left - replay.left).abs(), lessThan(1));
    expect((bar.right - main.right).abs(), lessThan(1));
    expect(find.text('Say it now, it stops by itself'), findsOneWidget);
    expect(find.text('Listen to the word first'), findsNothing);
    await _shot(t, 'listening-with-instructions');
    expect(t.takeException(), isNull);
  });

  testWidgets('Still mode: plain round ring and the finished bar, no exceptions', (t) async {
    await t.runAsync(() => Settings.instance.setFashionPlus(false));
    addTearDown(() => Settings.instance.setFashionPlus(true));
    await pumpSheet(t);
    var saw = false;
    for (var i = 0; i < 30; i++) {
      await t.pump(const Duration(milliseconds: 50));
      final cd = find.byKey(const ValueKey('practice-countdown'));
      if (cd.evaluate().isNotEmpty && !saw) {
        saw = true;
        final sz = t.getSize(cd.first);
        expect(sz.width, sz.height);
        expect(find.byKey(const ValueKey('practice-drop-bar')), findsOneWidget, reason: 'bar shown at once');
        await _shot(t, 'still-mode-countdown');
      }
    }
    expect(saw, isTrue);
    expect(t.takeException(), isNull);
  });
}
