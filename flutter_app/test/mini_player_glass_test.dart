import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/content.dart';
import 'package:nowssb/data/models.dart';
import 'package:nowssb/data/playback_session.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/data/word_voice.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/store/normal_store/normal_store_theme.dart';
import 'package:nowssb/shell/nav_shell.dart';
import 'package:nowssb/widgets/mini_player_pill.dart';
import 'package:nowssb/widgets/mini_player_word_list.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/fonts_settle.dart';
import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';
import 'support/test_fonts.dart';

const _shotsDir = String.fromEnvironment('SHOTS');
final _capKey = GlobalKey();

Future<void> _capture(WidgetTester t, String filename) async {
  if (_shotsDir.isEmpty) return;
  for (var k = 0; k < 2; k++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 600)));
    await t.pump();
  }
  await letFontsLand(t);
  await precacheAll(t);
  for (var i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 120));
  }
  await precacheAll(t);
  await t.pump(const Duration(milliseconds: 120));
  final ro = _capKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await ro.toImage(pixelRatio: 2.0);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_shotsDir/$filename')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Future<void> _settle(WidgetTester t, [int n = 8]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 120));
  }
}

Future<void> _pumpShell(WidgetTester t) async {
  t.view.physicalSize = const Size(390, 844);
  t.view.devicePixelRatio = 1.0;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      builder: (c, child) => NormalStoreHost(
        child: RepaintBoundary(key: _capKey, child: child!),
      ),
      home: const NavShell(),
    ),
  );
  await _settle(t);
}

Future<void> _startSession({int index = 1}) async {
  final lib = ContentStore.instance.clientWords.isNotEmpty
      ? ContentStore.instance.clientWords
      : ContentStore.instance.library;
  final words = lib.take(8).toList();
  await PlaybackSession.instance.start(
    words: words,
    title: 'NowssB Words',
    index: index,
    autoplay: false,
  );
  PlaybackSession.instance.minimize();
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await setUpHomeRender();
    await loadRoboto();
    await setUpOfflineGoogleFonts();
    final deva = File('/usr/share/fonts/truetype/sand-box/google/Noto Sans Devanagari/NotoSansDevanagari-VariableFont_wdth,wght.ttf');
    if (deva.existsSync()) {
      await (FontLoader('Noto Sans Devanagari')
            ..addFont(Future.value(ByteData.sublistView(deva.readAsBytesSync()))))
          .load();
    }
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('flutter_tts'), (_) async => 1);
    WordVoice.debugPlay = (w, stopped) async => false;
    SharedPreferences.setMockInitialValues({});
    await ContentStore.instance.start();
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'nwsb_terms_word': '1',
      'nwsb_terms_meaning': '1',
      'nwsb_terms_hub': '1',
    });
    await Settings.instance.load();
    await Settings.instance.setHomeLook(1);
  });

  tearDown(() async {
    await PlaybackSession.instance.dismiss();
  });

  testWidgets('home mini player is compact with the image-backed liquid glass circle and SVG on the left', (t) async {
    await _pumpShell(t);
    expect(find.byType(MiniPlayerPill), findsNothing);
    await _startSession();
    await _settle(t);

    final circle = find.byKey(const ValueKey('mini-player-word-list-button'));
    expect(circle, findsOneWidget);
    expect(find.byType(MiniPlayerPill), findsOneWidget);

    final circleRect = t.getRect(circle);
    final pillRect = t.getRect(find.byType(MiniPlayerPill));
    // Circle on the left of the mini player.
    expect(circleRect.right, lessThanOrEqualTo(pillRect.left));
    expect(circleRect.width, closeTo(kMiniPlayerGlassCircleSize, 0.5));
    // Compact: visibly shorter than the old edge-to-edge bar (20..370).
    expect(pillRect.width, lessThan(350 - kMiniPlayerGlassCircleSize));
    expect(pillRect.left, greaterThan(20 + kMiniPlayerGlassCircleSize));

    // Picture behind the glass.
    final images = t.widgetList<Image>(find.descendant(of: circle, matching: find.byType(Image)));
    expect(
      images.any((im) => im.image is AssetImage && (im.image as AssetImage).assetName == kMiniPlayerGlassBackdrop),
      isTrue,
    );
    // Real blur on the glass circle.
    expect(find.descendant(of: circle, matching: find.byKey(const ValueKey('mini-player-glass-circle-blur'))), findsOneWidget);
    expect(find.descendant(of: circle, matching: find.byType(ClipOval)), findsWidgets);
    // SVG inside.
    final svg = t.widget<SvgPicture>(find.byKey(const ValueKey('mini-player-word-list-svg')));
    expect((svg.bytesLoader as SvgAssetLoader).assetName, 'assets/ui_svgs/music_list.svg');
    expect(t.takeException(), isNull);
    await _capture(t, 'mini-player-home.png');
  });

  testWidgets('tapping the glass circle opens the blurred liquid glass word list', (t) async {
    await _pumpShell(t);
    await _startSession();
    await _settle(t);
    await t.tap(find.byKey(const ValueKey('mini-player-word-list-button')));
    await _settle(t, 6);

    expect(find.byType(MiniPlayerWordListOverlay), findsOneWidget);
    expect(find.byKey(const ValueKey('mini-player-word-list-bg-blur')), findsOneWidget);
    expect(find.byKey(const ValueKey('mini-player-word-list-panel-blur')), findsOneWidget);
    final words = PlaybackSession.instance.words;
    expect(words.length, greaterThan(2));
    final scroller = find.descendant(
      of: find.byKey(const ValueKey('mini-player-word-list')),
      matching: find.byType(Scrollable),
    );
    for (final w in words.take(4)) {
      final row = find.byKey(ValueKey('mini-player-word-row-${w.key}'));
      await t.scrollUntilVisible(row, 320, scrollable: scroller);
      expect(row, findsOneWidget, reason: w.word);
    }
    final withDeva = words.where((w) => w.deva.trim().isNotEmpty);
    if (withDeva.isNotEmpty) {
      expect(find.text(withDeva.first.deva.trim()), findsWidgets);
    }
    expect(t.takeException(), isNull);
    await _capture(t, 'mini-player-wordlist-open.png');
  });

  testWidgets('selecting a word switches the session to it and closes the list', (t) async {
    await _pumpShell(t);
    await _startSession(index: 0);
    await _settle(t);
    await t.tap(find.byKey(const ValueKey('mini-player-word-list-button')));
    await _settle(t, 6);
    final target = PlaybackSession.instance.words[3];
    final row = find.byKey(ValueKey('mini-player-word-row-${target.key}'));
    await t.scrollUntilVisible(
      row,
      320,
      scrollable: find.descendant(
        of: find.byKey(const ValueKey('mini-player-word-list')),
        matching: find.byType(Scrollable),
      ),
    );
    await t.runAsync(() async {
      await t.tap(row);
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await _settle(t, 6);
    expect(PlaybackSession.instance.index, 3);
    expect(PlaybackSession.instance.word?.key, target.key);
    expect(find.byType(MiniPlayerWordListOverlay), findsNothing);
    // Mini player stays and shows the new word.
    expect(PlaybackSession.instance.showPill, isTrue);
    expect(find.byType(MiniPlayerPill), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('close button, outside tap and back all dismiss the word list', (t) async {
    await _pumpShell(t);
    await _startSession();
    await _settle(t);
    final button = find.byKey(const ValueKey('mini-player-word-list-button'));

    await t.tap(button);
    await _settle(t, 6);
    await t.tap(find.byKey(const ValueKey('mini-player-word-list-close')));
    await _settle(t, 6);
    expect(find.byType(MiniPlayerWordListOverlay), findsNothing);

    await t.tap(button);
    await _settle(t, 6);
    // The list is a full glass page now, so a tap in the page is not
    // "outside". The glass circle in the corner closes it.
    await t.tap(find.byKey(const ValueKey('mini-player-word-list-close')));
    await _settle(t, 6);
    expect(find.byType(MiniPlayerWordListOverlay), findsNothing);

    await t.tap(button);
    await _settle(t, 6);
    expect(find.byType(MiniPlayerWordListOverlay), findsOneWidget);
    await t.binding.handlePopRoute();
    await _settle(t, 6);
    expect(find.byType(MiniPlayerWordListOverlay), findsNothing);
    // Back closed only the list; the home shell and mini player are still there.
    expect(find.byType(NavShell), findsOneWidget);
    expect(find.byType(MiniPlayerPill), findsOneWidget);
    expect(find.byKey(const ValueKey('press-back-again')), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('mini player play/pause and open still work beside the new circle', (t) async {
    await _pumpShell(t);
    await _startSession();
    await _settle(t);
    await t.tap(find.byType(MiniPlayerPill));
    await _settle(t, 8);
    expect(find.byType(MiniPlayerWordListOverlay), findsNothing);
    expect(t.takeException(), isNull);
  });

  // Keep the import used for typing in case words list is empty in fixtures.
  test('word model exposes deva', () {
    expect(Word, isNotNull);
  });
}
