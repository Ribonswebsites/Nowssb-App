import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/models.dart';
import 'package:nowssb/features/stage_practice/stage_mic.dart';
import 'package:nowssb/features/stage_practice/stage_pack.dart';
import 'package:nowssb/features/stage_practice/stage_scoring.dart';
import 'package:nowssb/features/stage_practice/stage_take_panel.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/pronunciation/shabda/shabda_practice.dart';
import 'package:nowssb/pronunciation/shabda/shabda_scorer.dart';
import 'package:nowssb/screens/practice_overlay.dart';
import 'package:nowssb/screens/sotto/sotto_kit.dart';
import 'package:nowssb/screens/sotto/sotto_live_practice.dart' show SottoBottomBlueGlow;
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/test_fonts.dart';

class _QuietMic implements StageMic {
  Timer? _t;
  @override
  String? get lastPath => null;
  @override
  Future<bool> hasPermission() async => true;
  @override
  Future<void> prepare() async {}
  @override
  Future<void> start(String name, void Function(double dbfs) level) async {
    _t = Timer.periodic(const Duration(milliseconds: 80), (_) => level(-22.0));
  }
  @override
  Future<Uint8List?> stop() async {
    _t?.cancel();
    return Uint8List(0);
  }
  @override
  Future<void> cancel() async => _t?.cancel();
  @override
  void dispose() => _t?.cancel();
}

Future<void> _saveShot(WidgetTester t, GlobalKey key, String path) async {
  await t.runAsync(() async {
    final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final img = await boundary.toImage(pixelRatio: 2.0);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File(path).parent.createSync(recursive: true);
    File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

void main() {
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
  });

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  const word = Word(
    key: 'ananda',
    word: 'Ananda',
    deva: 'आनन्द',
    translit: 'ānanda',
    phonetic: 'aa · nan · da',
    parts: [],
    audioMale: '',
    audioFemale: '',
    organ: '',
    origin: 'Sanskrit',
    benefit: '',
    meaning: 'Inner bliss and steady calm',
    mouthPos: '',
    resonance: '',
    mistake: '',
    tip: '',
    categories: ['Calm'],
    gender: 'all',
    time: 'morning',
    price: 0,
    img: '',
  );

  const stage1 = PackStage(
    number: 1,
    title: 'Stage 1',
    text: 'Ananda',
    audio: '',
    music: '',
    reference: '',
    seconds: 2.0,
    deva: 'आनन्द',
  );

  const pack = StagePack(
    wordKey: 'ananda',
    word: 'Ananda',
    deva: 'आनन्द',
    stages: [stage1],
    comingSoon: [2, 3],
  );

  testWidgets('Render 390x844 Practice idle, recording, and Score screen PNGs', (t) async {
    t.view.physicalSize = const Size(390 * 2, 844 * 2);
    t.view.devicePixelRatio = 2.0;
    addTearDown(t.view.reset);

    PracticeLabSheet.debugMic = () => _QuietMic();

    // 1. Practice page — non-staged idle state (exact Slide 1/2/3/6 idle orb view)
    final keyIdle = GlobalKey();
    await t.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(textTheme: ThemeData.dark().textTheme.apply(fontFamily: 'DM Sans')),
      home: RepaintBoundary(
        key: keyIdle,
        child: PracticeLabSheet(
          word: word,
          video: '',
          onClose: () {},
          onSpeak: () async {},
        ),
      ),
    ));
    await t.runAsync(() => precacheImage(const AssetImage('assets/practice/practice_orb_still.jpg'), keyIdle.currentContext!));
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const ValueKey('practice-screen')), findsOneWidget);
    expect(find.byKey(const ValueKey('practice-tick-dial')), findsOneWidget);
    await _saveShot(t, keyIdle, '/workspace/practice-reel/v2/practice-idle-390x844.png');

    // 2. Practice page — staged recording / listening state (after 3-2-1 countdown)
    final keyRec = GlobalKey();
    await t.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(textTheme: ThemeData.dark().textTheme.apply(fontFamily: 'DM Sans')),
      home: RepaintBoundary(
        key: keyRec,
        child: PracticeLabSheet(
          word: word,
          video: '',
          onClose: () {},
          onSpeak: () async {},
          stage: stage1,
          pack: pack,
        ),
      ),
    ));
    for (var i = 0; i < 42; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    await _saveShot(t, keyRec, '/workspace/practice-reel/v2/practice-recording-390x844.png');

    // 3. Practice Score screen — exact Slide 7 bento cards on pure black
    final take = StageTake(
      AttemptResult(
        status: AttemptStatus.scored,
        headline: 'Great',
        overall: 92,
        passed: true,
        subs: const [
          SubScore('sounds', 'Sounds', 94),
          SubScore('rhythm', 'Rhythm', 89),
          SubScore('pitch', 'Pitch', 91),
          SubScore('completeness', 'Completeness', 96),
        ],
        score: ShabdaScore(
          overall: 92,
          sounds: 94,
          rhythm: 89,
          pitch: 91,
          vowel: 93,
          completeness: 96,
        ),
      ),
      const [],
      const [],
    );

    final keyScore = GlobalKey();
    await t.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(textTheme: ThemeData.dark().textTheme.apply(fontFamily: 'DM Sans')),
      home: RepaintBoundary(
        key: keyScore,
        child: Material(
          key: const ValueKey('practice-score-screen'),
          color: const Color(0xFF000000),
          child: Stack(
            children: [
              const Positioned.fill(child: SottoBottomBlueGlow()),
              SafeArea(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                      child: SizedBox(
                        height: 46,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Align(
                              alignment: Alignment.centerLeft,
                              child: LiquidGlassSurface(
                                radius: 999,
                                blur: 24,
                                tint: const Color(0x8814151A),
                                topLeftRim: const Color(0x73E8B078),
                                bottomRightRim: const Color(0x40D6955A),
                                child: const SizedBox(
                                  width: 44,
                                  height: 44,
                                  child: Icon(Icons.arrow_back_rounded, color: kSottoWhite, size: 19),
                                ),
                              ),
                            ),
                            const Text(
                              'Practice Score',
                              style: TextStyle(
                                color: kSottoWhite,
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                                letterSpacing: -0.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'Ananda // Stage 1',
                              style: TextStyle(color: kSottoMuted, fontSize: 12.5, letterSpacing: 0.2),
                            ),
                            const SizedBox(height: 16),
                            Expanded(
                              child: StageResultPanel(take: take, stage: 1, title: 'Ananda'),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 6, 20, 18),
                      child: Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: 48,
                              child: LiquidGlassSurface(
                                radius: 999,
                                blur: 24,
                                tint: const Color(0x73121418),
                                elevated: false,
                                child: const Center(
                                  child: Text('Done', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w500)),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: SizedBox(
                              height: 48,
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(999),
                                  gradient: const LinearGradient(
                                    colors: [Color(0xCC2C131C), Color(0xCC18161C), Color(0xCC15171F)],
                                  ),
                                  border: Border.all(color: const Color(0x66FF9BA8), width: 1.1),
                                ),
                                child: const Center(
                                  child: Text('Try again', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ));
    await t.pump(const Duration(milliseconds: 1100));
    expect(find.byKey(const ValueKey('stage-result')), findsOneWidget);
    expect(find.byKey(const ValueKey('stage-score')), findsOneWidget);
    await _saveShot(t, keyScore, '/workspace/practice-reel/v2/practice-score-390x844.png');
  });
}
