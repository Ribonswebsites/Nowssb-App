// Player (Ribon, Dec 18): the Devanagari pill over the girl keeps its text
// dead-centre (upper matras and lower matras never pushed up or clipped), and
// the duplicate "Stage 1 of 3" pill under the word title is gone — the stage
// is written as plain "Stage 1" / "Stage 2" / "Stage 3" inside the artwork box
// where the girl is, right above the Devanagari pill (no icon, no "of 3", no
// pill around it).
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
import 'package:nowssb/features/stage_practice/akshara_karaoke.dart';
import 'package:nowssb/features/stage_practice/stage_progress.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/practice_player.dart';
import 'package:nowssb/shell/nav_shell.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/client_words_fixture.dart';
import 'support/offline_google_fonts.dart';
import 'support/test_fonts.dart';

const _ratio = 2.0;
final _boundary = GlobalKey();

Word _lib(String key) => ContentStore.instance.library.firstWhere((w) => w.key == key);

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await setUpOfflineGoogleFonts();
    await loadDmSans();
    await loadRoboto();
    await loadMaterialIcons();
    await loadTestFont('Noto Sans Devanagari', [
      '/usr/share/sand-box-stock-fonts/truetype/noto/NotoSansDevanagari-Regular.ttf',
      '/usr/share/fonts/truetype/noto/NotoSansDevanagari-Regular.ttf',
    ]);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('flutter_tts'), (_) async => 1);
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
  });
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    StageProgressStore.debugAccount = 'pill-stage';
    StageProgressStore.instance.debugReset();
    ContentStore.instance.debugSetClientWords(clientWordItems());
    Entitlements.instance.debugSet(
        uid: 'pill-stage', tier: 'resonance', until: DateTime.now().add(const Duration(days: 30)));
    WordVoice.debugPlay = (w, stopped) async {
      for (var ms = 0; ms <= 600000 && !stopped(); ms += 50) {
        WordVoice.instance.position.value = Duration(milliseconds: ms);
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
      return true;
    };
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

  Future<void> openPlaying(WidgetTester t, String key, int stage,
      {Size size = const Size(412, 915), double scale = 1}) async {
    t.view.physicalSize = size * _ratio;
    t.view.devicePixelRatio = _ratio;
    addTearDown(t.view.reset);
    final w = _lib(key);
    await t.pumpWidget(RepaintBoundary(
      key: _boundary,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(fontFamily: 'DM Sans', fontFamilyFallback: const ['Noto Sans Devanagari']),
        builder: (c, child) => MediaQuery(
          data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: NavScope(
          go: (_) {},
          child: Builder(
            builder: (ctx) => Scaffold(
              body: Center(
                child: TextButton(
                  key: const ValueKey('home-open-player'),
                  onPressed: () => Navigator.of(ctx).push(MaterialPageRoute<void>(
                      builder: (_) => PracticePlayerScreen(words: [w], title: 'Test', showIntro: false))),
                  child: const Text('Home'),
                ),
              ),
            ),
          ),
        ),
      ),
    ));
    await t.tap(find.byKey(const ValueKey('home-open-player')));
    await run(t, 10);
    await t.tap(find.byKey(const ValueKey('player-stages-chip')).first, warnIfMissed: false);
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 150));
    }
    await t.tap(find.byKey(ValueKey('stages-row-$stage')));
    for (var i = 0; i < 60 && WordVoice.instance.position.value == null; i++) {
      await run(t, 1);
    }
    await run(t, 6);
  }

  Future<void> close(WidgetTester t) async {
    WordVoice.instance.stop();
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 3));
  }

  /// The dark rounded pill drawn around the Devanagari.
  Finder pillBox() => find.ancestor(of: find.byType(AksharaKaraoke), matching: find.byType(Container)).first;

  Future<ByteData> capture(WidgetTester t, List<int> size) async {
    final ro = _boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    late ByteData data;
    await t.runAsync(() async {
      final img = await ro.toImage(pixelRatio: _ratio);
      size
        ..add(img.width)
        ..add(img.height);
      data = (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    });
    return data;
  }

  Future<void> expectInkCentred(WidgetTester t, String reason) async {
    expect(find.byKey(const ValueKey('player-karaoke-pill')), findsOneWidget, reason: reason);
    final pill = t.getRect(pillBox());
    // ignore: avoid_print
    print('$reason RECT $pill');
    final size = <int>[];
    final px = await capture(t, size);
    final w = size[0];
    int at(int x, int y, int c) => px.getUint8((y * w + x) * 4 + c);
    int mx(int x, int y) => [at(x, y, 0), at(x, y, 1), at(x, y, 2)].reduce((a, b) => a > b ? a : b);
    int mn(int x, int y) => [at(x, y, 0), at(x, y, 1), at(x, y, 2)].reduce((a, b) => a < b ? a : b);
    bool darkNeutral(int x, int y) => mx(x, y) < 52 && mx(x, y) - mn(x, y) < 14;
    bool inkPx(int x, int y) =>
        (at(x, y, 0) + at(x, y, 1) + at(x, y, 2)) / 3 > 85 && mx(x, y) - mn(x, y) < 30;

    final l = (pill.left * _ratio).round(), r = (pill.right * _ratio).round();
    final top = (pill.top * _ratio).round(), bot = (pill.bottom * _ratio).round();
    expect(darkNeutral(l + 6, (top + bot) ~/ 2), isTrue, reason: '$reason: pill rect');
    int? inkTop, inkBot, inkLeft, inkRight;
    for (var y = top + 2; y < bot - 1; y++) {
      // Skip the rounded ends: the pill is see-through enough that bright art
      // beside it can show there.
      for (var x = l + 30; x < r - 30; x++) {
        if (!inkPx(x, y)) continue;
        inkTop ??= y;
        inkBot = y;
        if (inkLeft == null || x < inkLeft) inkLeft = x;
        if (inkRight == null || x > inkRight) inkRight = x;
      }
    }
    expect(inkTop, isNotNull, reason: '$reason: Devanagari drawn');
    final gapTop = inkTop! - top, gapBottom = bot - inkBot!;
    final gapLeft = inkLeft! - l, gapRight = r - inkRight!;
    // ignore: avoid_print
    print('$reason: pill ${pill.size}, gap top $gapTop bottom $gapBottom left $gapLeft right $gapRight (px @2x)');
    expect(gapTop, greaterThanOrEqualTo(4), reason: '$reason: room above the upper matras');
    expect(gapBottom, greaterThanOrEqualTo(4), reason: '$reason: room below the lower matras');
    // Within ~6 logical px: words whose lowest stroke is the baseline sit a
    // touch higher than words with a lower matra; the old pill had ~1 px above.
    expect((gapTop - gapBottom).abs(), lessThanOrEqualTo(12),
        reason: '$reason: ink vertically centred (top $gapTop vs bottom $gapBottom)');
    expect((gapLeft - gapRight).abs(), lessThanOrEqualTo(4),
        reason: '$reason: ink horizontally centred (left $gapLeft vs right $gapRight)');
  }

  void expectNoStagePillUnderTitle(WidgetTester t) {
    expect(find.byKey(const ValueKey('player-stage-tag')), findsNothing);
    expect(find.textContaining(RegExp(r'^Stage \d+ of \d+$')), findsNothing);
    expect(find.byKey(const ValueKey('player-stages-chip')), findsOneWidget,
        reason: 'stage selector chip stays in the artwork');
  }

  /// Plain "Stage n" inside the artwork box, centred right above the
  /// Devanagari pill; nothing under the title.
  void expectPlainStageInArtwork(WidgetTester t, int n, String reason) {
    final label = find.byKey(const ValueKey('player-artwork-stage'));
    expect(label, findsOneWidget, reason: '$reason: "Stage $n" written in the artwork');
    expect(t.widget<Text>(label).data, 'Stage $n', reason: reason);
    expect(find.text('Stage $n'), findsOneWidget, reason: '$reason: plain text only');
    final lr = t.getRect(label);
    final art = t.getRect(find.byType(AspectRatio).first);
    expect(art.contains(lr.topLeft) && art.contains(lr.bottomRight - const Offset(0.1, 0.1)), isTrue,
        reason: '$reason: inside the artwork box ($lr vs $art)');
    if (find.byKey(const ValueKey('player-karaoke-pill')).evaluate().isNotEmpty) {
      final pill = t.getRect(pillBox());
      expect(lr.bottom, lessThanOrEqualTo(pill.top + 0.5), reason: '$reason: above the Devanagari pill');
      expect(pill.top - lr.bottom, lessThan(24), reason: '$reason: right above the Devanagari pill');
      expect((lr.center.dx - pill.center.dx).abs(), lessThan(2), reason: '$reason: centred over the pill');
    }
    // Below the artwork (under the word title) nothing says Stage.
    for (final e in find.textContaining('Stage').evaluate()) {
      final rr = (e.renderObject! as RenderBox).localToGlobal(Offset.zero);
      expect(rr.dy >= art.bottom, isFalse, reason: '$reason: no stage text below the artwork');
    }
  }

  Future<void> saveShot(WidgetTester t, String name) async {
    final dir = Platform.environment['STAGE_SHOTS'];
    if (dir == null || dir.isEmpty) return;
    final ro = _boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    await t.runAsync(() async {
      final img = await ro.toImage(pixelRatio: _ratio);
      final bytes = (await img.toByteData(format: ui.ImageByteFormat.png))!;
      Directory(dir).createSync(recursive: true);
      File('$dir/$name.png').writeAsBytesSync(bytes.buffer.asUint8List());
    });
  }

  for (final c in [
    ('ohayo', 1),
    ('ohayo', 2),
    ('ohayo', 3),
    ('kudasai', 1),
    ('kudasai', 2),
    ('konnichiwa', 3),
    ('abu_dhabi', 1),
  ]) {
    testWidgets('${c.$1} stage ${c.$2}: Devanagari ink centred in its pill', (t) async {
      await openPlaying(t, c.$1, c.$2);
      expectNoStagePillUnderTitle(t);
      expectPlainStageInArtwork(t, c.$2, '${c.$1} stage ${c.$2}');
      await expectInkCentred(t, '${c.$1} stage ${c.$2}');
      await saveShot(t, '${c.$1}_stage${c.$2}');
      expect(t.takeException(), isNull);
      await close(t);
    });
  }

  testWidgets('360 px at 1.3x text: ink centred, no stage pill under the title, no overflow', (t) async {
    for (final c in [('ohayo', 1), ('kudasai', 2)]) {
      await openPlaying(t, c.$1, c.$2, size: const Size(360, 780), scale: 1.3);
      expectNoStagePillUnderTitle(t);
      expectPlainStageInArtwork(t, c.$2, '${c.$1} stage ${c.$2} 360px 1.3x');
      await expectInkCentred(t, '${c.$1} stage ${c.$2} 360px 1.3x');
      await saveShot(t, '${c.$1}_stage${c.$2}_360_1.3x');
      expect(t.takeException(), isNull);
      await close(t);
    }
  });
}
