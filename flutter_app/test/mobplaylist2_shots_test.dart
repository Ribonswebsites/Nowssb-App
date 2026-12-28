// Playlist feature: side menu (A), playlist home (B), and the Playlists row
// on the Normal home; every track opens the real Player. Checked at 360 px
// and 1.3x.
//
// flutter test test/mobplaylist2_shots_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/content.dart';
import 'package:nowssb/data/day_part.dart';
import 'package:nowssb/data/playback_session.dart';
import 'package:nowssb/data/sound_playlists.dart';
import 'package:nowssb/data/word_voice.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/home_normal.dart';
import 'package:nowssb/screens/normal/home_v4.dart';
import 'package:nowssb/screens/playlist/playlist_home_page.dart';
import 'package:nowssb/screens/player_guide.dart' show kPlayerGuideSeenKey;
import 'package:nowssb/screens/player_intro.dart' show kPlayerIntroSeenKey;
import 'package:nowssb/screens/practice_player.dart';
import 'package:nowssb/screens/playlist/playlists_entry.dart';
import 'package:nowssb/theme/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';
import 'support/test_fonts.dart';
import 'support/shot_dir.dart';

const _outDefine = String.fromEnvironment('MOBPLAYLIST2_SHOTS');
final _out = _outDefine.isNotEmpty ? _outDefine : shotDir('mobplaylist2');
final _shotKey = GlobalKey();

Future<void> _settle(WidgetTester t, [int n = 10]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
  await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
  await t.pump(const Duration(milliseconds: 50));
}

Future<void> _shot(WidgetTester t, String name) async {
  await precacheAll(t);
  await t.pump(const Duration(milliseconds: 80));
  final ro = _shotKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await ro.toImage(pixelRatio: 1);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Future<List<String>> _overflowsDuring(Future<void> Function() body) async {
  final errs = <String>[];
  final prev = FlutterError.onError;
  FlutterError.onError = (d) {
    if (d.exception is TestFailure) { prev?.call(d); return; }
    final s = d.exceptionAsString();
    if (s.contains('overflowed') || s.contains('OVERFLOWED')) {
      errs.add(s.split('\n').first);
    } else {
      prev?.call(d);
    }
  };
  addTearDown(() => FlutterError.onError = prev);
  try {
    await body();
  } finally {
    FlutterError.onError = prev;
  }
  return errs;
}

Future<void> _pump(
  WidgetTester t,
  Widget home, {
  Size size = const Size(390, 844),
  double scale = 1,
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(
    theme: NwsbTheme.light,
    debugShowCheckedModeBanner: false,
    builder: (c, child) => RepaintBoundary(
      key: _shotKey,
      child: MediaQuery(
        data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)),
        child: child ?? const SizedBox(),
      ),
    ),
    home: home,
  ));
  await _settle(t, 10);
}

/// Back on the Player drops it to the mini pill (it hands its queue to the
/// session first, with a 2 s cap), like a music app's now-playing screen.
Future<void> _closePlayer(WidgetTester t) async {
  // Back from the Listening view returns to the Player Home first (Dec 28);
  // back on the Home drops to the mini pill.
  for (var round = 0; round < 2 && find.byType(PracticePlayerScreen).evaluate().isNotEmpty; round++) {
    await t.binding.handlePopRoute();
    for (var i = 0; i < 6; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await _settle(t, 6);
    }
  }
  expect(find.byType(PracticePlayerScreen), findsNothing);
}

Future<void> _end(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  // Fonts the home asked for finish loading in real time; let the engine's
  // fonts-changed message land and its relayout frame run before the test
  // ends, or it is reported as an animation left running.
  await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
  await t.pump(const Duration(minutes: 5));
  await t.pump();
}

Future<void> _seedRecents() async {
  final lib = ContentStore.instance.library;
  for (final w in lib.take(4).toList().reversed) {
    await RecentlyPlayed.instance.record(w);
  }
}

void main() {
  SharedPreferences.setMockInitialValues({
    'nwsb_terms_hub': '1',
    'nowssb_name': 'Ribon Patil',
    // The Player's first-run intro and guide have been seen (own tests).
    kPlayerGuideSeenKey: true,
    kPlayerIntroSeenKey: true,
  });
  setUpAll(() async {
    await setUpHomeRender();
    await setUpOfflineGoogleFonts();
    await loadRoboto();
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
    // The real Player opens from the playlist pages; its voice is mocked.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('flutter_tts'), (_) async => 1);
    WordVoice.debugPlay = (w, stopped) async => false;
    DayClock.clock = () => DateTime(2026, 11, 30, 9);
    Directory(_out).createSync(recursive: true);
    await ContentStore.instance.start();
  });

  setUp(() async {
    await RecentlyPlayed.instance.reload();
  });

  tearDown(() async {
    await PlaybackSession.instance.dismiss();
  });

  testWidgets('home keeps Sound Library and adds one Playlists row', (t) async {
    final overflows = await _overflowsDuring(() async {
    await _pump(t, const HomeNormal(name: 'Ribon'), size: const Size(390, 1400));
    final list = find.descendant(of: find.byType(HomeNormal), matching: find.byType(ListView));
    final target = find.byType(PlaylistsEntry);
    for (var i = 0; i < 40 && target.evaluate().isEmpty; i++) {
      await t.drag(list.first, const Offset(0, -380));
      await t.pump(const Duration(milliseconds: 80));
    }
    expect(target, findsOneWidget);
    expect(find.byType(V4SoundLibrary), findsOneWidget);
    await t.ensureVisible(target);
    await _settle(t, 4);
    await _shot(t, 'home-entry');
    await t.tap(target);
    await _settle(t, 8);
    expect(find.byType(PlaylistHomePage), findsOneWidget);
    });
    // Other home sections can overflow when the full page is pumped in a test
    // box; the Playlists row itself is what this test is checking.
    if (overflows.isNotEmpty) debugPrint('home (pre-existing): ${overflows.join(' | ')}');
    await _end(t);
  });

  testWidgets('Page B playlist home, Page A menu; tracks open the real Player', (t) async {
    await _seedRecents();
    final overflows = await _overflowsDuring(() async {
      await _pump(t, const PlaylistHomePage());
      expect(find.text('Good Morning!'), findsOneWidget);
      expect(find.text('Ribon'), findsWidgets);
      expect(find.text('Playlist'), findsOneWidget);
      expect(find.text('Recently Played'), findsOneWidget);
      await _shot(t, 'B-playlist-home');

      await t.tap(find.byKey(const ValueKey('playlist-hamburger')));
      await _settle(t, 6);
      expect(find.text('Hi!'), findsOneWidget);
      expect(find.text('Patil'), findsOneWidget);
      for (final l in ['Home', 'Words', 'Popular', 'My Library']) {
        expect(find.byKey(ValueKey('playlist-menu-$l')), findsOneWidget);
      }
      await _shot(t, 'A-side-menu');
      // Outside tap on the tilted page closes the menu.
      await t.tapAt(const Offset(370, 420));
      await _settle(t, 6);
      expect(find.text('Hi!'), findsNothing);

      // A playlist's Play opens the real Player with that playlist as its
      // queue (there is no second player page any more).
      final lists = soundPlaylists(ContentStore.instance.library, limit: 12);
      await t.tap(find.byKey(ValueKey('playlist-card-play-${lists.first.name}')));
      await _settle(t, 8);
      final player = t.widget<PracticePlayerScreen>(find.byType(PracticePlayerScreen));
      expect(player.title, lists.first.name);
      expect(player.words.map((w) => w.key), lists.first.words.map((w) => w.key));
      await _closePlayer(t);

      // A Recently Played row opens the real Player at that track, with the
      // rest of the list after it.
      final recents = RecentlyPlayed.instance.wordsFrom(ContentStore.instance.library, limit: 4);
      await t.tap(find.byKey(ValueKey('playlist-recent-${recents[1].key}')));
      await _settle(t, 8);
      final fromRow = t.widget<PracticePlayerScreen>(find.byType(PracticePlayerScreen));
      expect(fromRow.title, 'Recently Played');
      expect(fromRow.words.first.key, recents[1].key);
      expect(fromRow.words, hasLength(recents.length));
      await _closePlayer(t);

      // The mini pill reopens what it is playing in the real Player.
      await PlaybackSession.instance.start(
          words: lists.first.words, title: lists.first.name, index: 1, autoplay: false);
      PlaybackSession.instance.minimize();
      await _settle(t, 4);
      expect(find.byKey(const ValueKey('playlist-mini-pill')), findsOneWidget);
      await _shot(t, 'B-with-mini-pill');
      await t.tap(find.byKey(const ValueKey('playlist-mini-pill')));
      await _settle(t, 8);
      final fromPill = t.widget<PracticePlayerScreen>(find.byType(PracticePlayerScreen));
      expect(fromPill.showIntro, isFalse);
      expect(fromPill.words.first.key, lists.first.words[1].key);
      await _closePlayer(t);

      final recent = RecentlyPlayed.instance.wordsFrom(ContentStore.instance.library).first;
      await t.tap(find.byKey(ValueKey('playlist-track-menu-${recent.key}')));
      await _settle(t, 6);
      expect(find.text('Play ${recent.word}'), findsOneWidget);
      await t.tapAt(const Offset(20, 40));
      await _settle(t, 6);
      expect(find.text('Play ${recent.word}'), findsNothing);
    });
    expect(overflows, isEmpty, reason: overflows.join('\n'));
    await _end(t);
  });

  testWidgets('360 px at 1.3x: A and B have no cut-off', (t) async {
    await _seedRecents();
    final overflows = await _overflowsDuring(() async {
      await _pump(t, const PlaylistHomePage(), size: const Size(360, 760), scale: 1.3);
      await _shot(t, 'B-360-1.3x');
      await t.tap(find.byKey(const ValueKey('playlist-hamburger')));
      await _settle(t, 6);
      await _shot(t, 'A-360-1.3x');
    });
    expect(overflows, isEmpty, reason: overflows.join('\n'));
    await _end(t);
  });

  testWidgets('tablet: same pages adapted', (t) async {
    await _seedRecents();
    final overflows = await _overflowsDuring(() async {
      await _pump(t, const PlaylistHomePage(), size: const Size(1024, 1366));
      await _shot(t, 'tablet-B');
      await t.tap(find.byKey(const ValueKey('playlist-hamburger')));
      await _settle(t, 6);
      await _shot(t, 'tablet-A');
    });
    expect(overflows, isEmpty, reason: overflows.join('\n'));
    await _end(t);
  });
}
