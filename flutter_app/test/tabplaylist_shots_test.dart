// Playlist on the tablet Normal home (four equal cards, frosted strip,
// track count, round play button) and the playlist / player pages.
//
// flutter test test/tabplaylist_shots_test.dart --dart-define=TABPLAYLIST_SHOTS=/workspace/team-plan/shots/tabplaylist
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/content.dart';
import 'package:nowssb/data/playback_session.dart';
import 'package:nowssb/data/sound_playlists.dart';
import 'package:nowssb/data/word_voice.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/home_normal.dart';
import 'package:nowssb/screens/normal/home_v4.dart';
import 'package:nowssb/screens/normal/playlist_section.dart';
import 'package:nowssb/screens/playlist_player_page.dart';
import 'package:nowssb/screens/playlist_tracks_page.dart';
import 'package:nowssb/screens/splash.dart';
import 'package:nowssb/shell/nav_shell.dart';
import 'package:nowssb/shell/tablet_frame.dart';
import 'package:nowssb/theme/theme.dart';
import 'package:nowssb/widgets/faint_film.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';
import 'support/test_fonts.dart';

const _out = String.fromEnvironment(
  'TABPLAYLIST_SHOTS',
  defaultValue: '/workspace/team-plan/shots/tabplaylist',
);
final _shotKey = GlobalKey();

Future<void> _settle(WidgetTester t, [int n = 12]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
  await t.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 20)),
  );
  await t.pump(const Duration(milliseconds: 50));
}

Future<void> _shot(WidgetTester t, String name) async {
  await precacheAll(t);
  await t.pump(const Duration(milliseconds: 80));
  final ro =
      _shotKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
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
    final s = d.exceptionAsString();
    if (s.contains('RenderFlex overflowed') || s.contains('OVERFLOWED')) {
      errs.add(s.split('\n').first);
    }
  };
  try {
    await body();
  } finally {
    FlutterError.onError = prev;
  }
  return errs;
}

Future<GlobalKey<NavigatorState>> _app(
  WidgetTester t,
  Size size, {
  double scale = 1,
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final nav = GlobalKey<NavigatorState>();
  SplashGate.done.value = true;
  await t.pumpWidget(
    MaterialApp(
      navigatorKey: nav,
      navigatorObservers: [TabletShellGate.observer],
      theme: NwsbTheme.light,
      debugShowCheckedModeBanner: false,
      builder: (c, child) => RepaintBoundary(
        key: _shotKey,
        child: MediaQuery(
          data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)),
          child: Stack(
            children: [
              const Positioned.fill(child: ColoredBox(color: Colors.black)),
              const Positioned.fill(child: FaintFilm()),
              TabletFrame(navigatorKey: nav, child: child ?? const SizedBox()),
            ],
          ),
        ),
      ),
      home: const NavShell(),
    ),
  );
  await _settle(t, 15);
  final agree = find.text('I Agree · Continue');
  if (agree.evaluate().isNotEmpty) {
    await t.tap(agree.first, warnIfMissed: false);
    await _settle(t, 12);
  }
  for (var i = 0; i < 3 && nav.currentState!.canPop(); i++) {
    nav.currentState!.pop();
    await _settle(t, 4);
  }
  return nav;
}


Future<void> _scrollToPlaylist(WidgetTester t) async {
  final list = find.descendant(
    of: find.byType(HomeNormal),
    matching: find.byType(ListView),
  );
  expect(list, findsWidgets, reason: 'HomeNormal list not found');
  final target = find.byKey(const ValueKey('home-playlist'));
  for (var i = 0; i < 40; i++) {
    if (target.evaluate().isNotEmpty) {
      await t.ensureVisible(target);
      await _settle(t, 4);
      return;
    }
    await t.drag(list.first, const Offset(0, -380));
    await t.pump(const Duration(milliseconds: 80));
  }
  fail('Playlist section was not reached after scrolling the home');
}

Future<void> _end(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(minutes: 5));
}

void main() {
  SharedPreferences.setMockInitialValues({
    'nwsb_terms_hub': '1',
    'nowssb_name': 'Ribon',
  });
  setUpAll(() async {
    await setUpHomeRender();
    await setUpOfflineGoogleFonts();
    await loadRoboto();
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
    WordVoice.debugPlay = (w, stopped) async => false;
    Directory(_out).createSync(recursive: true);
    await ContentStore.instance.start();
  });

  tearDown(() async {
    await PlaybackSession.instance.dismiss();
  });

  test('four playlists have unique covers and real track counts', () {
    final lists = soundPlaylists(ContentStore.instance.library, limit: 4);
    expect(lists.length, 4);
    final covers = lists.map((p) => p.cover).toSet();
    expect(
      covers.length,
      4,
      reason:
          'covers were ${lists.map((p) => '${p.name}:${p.cover}').join(', ')}',
    );
    for (final p in lists) {
      expect(p.trackCount, greaterThan(0));
      expect(p.tracksLabel, contains('Track'));
    }
    // Print for the hand-off report.
    // ignore: avoid_print
    print(
      'PLAYLISTS ${[for (final p in lists) '${p.name} (${p.tracksLabel}) ${p.cover}']}',
    );
  });

  testWidgets('tablet landscape: four playlist cards on the Normal home', (
    t,
  ) async {
    final overflows = await _overflowsDuring(() async {
      await _app(t, const Size(1280, 800));
      expect(find.byType(HomeNormal), findsOneWidget);
      await _scrollToPlaylist(t);
      expect(find.byType(V4SoundLibrary), findsNothing);
      expect(find.byType(HomePlaylistSection), findsOneWidget);
      expect(find.text('Playlist'), findsWidgets);
      expect(find.text('See More'), findsWidgets);
      final lists = soundPlaylists(ContentStore.instance.library, limit: 4);
      for (final p in lists) {
        expect(find.byKey(ValueKey('playlist-card-${p.name}')), findsOneWidget);
        expect(find.text(p.tracksLabel), findsWidgets);
      }
      await _shot(t, 'tablet-landscape-home');
    });
    expect(overflows, isEmpty, reason: overflows.join('\n'));
    await _end(t);
  });

  testWidgets('tablet portrait: four playlist cards', (t) async {
    final overflows = await _overflowsDuring(() async {
      await _app(t, const Size(800, 1280));
      await _scrollToPlaylist(t);
      expect(find.byType(HomePlaylistSection), findsOneWidget);
      expect(find.byKey(const ValueKey('home-playlist-scroll')), findsNothing);
      await _shot(t, 'tablet-portrait-home');
    });
    expect(overflows, isEmpty, reason: overflows.join('\n'));
    await _end(t);
  });

  testWidgets('tablet 1.3x text: playlist row has no cut-off', (t) async {
    final overflows = await _overflowsDuring(() async {
      t.view.physicalSize = const Size(1280, 800);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(MaterialApp(
        theme: NwsbTheme.light,
        debugShowCheckedModeBanner: false,
        builder: (c, child) => RepaintBoundary(
          key: _shotKey,
          child: MediaQuery(
            data: MediaQuery.of(c).copyWith(textScaler: const TextScaler.linear(1.3)),
            child: child ?? const SizedBox(),
          ),
        ),
        home: const Scaffold(
          backgroundColor: Color(0xFF07080C),
          body: Center(
            child: SizedBox(width: 720, child: SingleChildScrollView(child: HomePlaylistSection())),
          ),
        ),
      ));
      await _settle(t, 8);
      expect(find.byType(HomePlaylistSection), findsOneWidget);
      await _shot(t, 'tablet-landscape-1.3x');
    });
    expect(overflows, isEmpty, reason: overflows.join('\n'));
    await _end(t);
  });

  testWidgets('playlist page and player page on a tablet', (t) async {
    final lists = soundPlaylists(ContentStore.instance.library, limit: 4);
    expect(lists, isNotEmpty);
    t.view.physicalSize = const Size(1280, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await PlaybackSession.instance.start(
      words: lists.first.words,
      title: lists.first.name,
      autoplay: false,
    );
    await t.pumpWidget(
      MaterialApp(
        theme: NwsbTheme.light,
        debugShowCheckedModeBanner: false,
        builder: (c, child) => RepaintBoundary(key: _shotKey, child: child),
        home: PlaylistTracksPage.fromPlaylist(lists.first),
      ),
    );
    await _settle(t, 8);
    expect(find.text(lists.first.name), findsWidgets);
    expect(find.text(lists.first.words.first.word), findsWidgets);
    await _shot(t, 'tablet-playlist-page');

    await t.pumpWidget(
      MaterialApp(
        theme: NwsbTheme.light,
        debugShowCheckedModeBanner: false,
        builder: (c, child) => RepaintBoundary(key: _shotKey, child: child),
        home: const PlaylistPlayerPage(),
      ),
    );
    await _settle(t, 8);
    expect(find.byKey(const ValueKey('playlist-player-page')), findsOneWidget);
    expect(find.byKey(const ValueKey('playlist-player-play')), findsOneWidget);
    await _shot(t, 'tablet-player-page');
    await _end(t);
  });
}
