// Playlist on the phone Normal home: horizontal cards, Recently Played,
// playlist page and player page. Checked at 360 px and 1.3x text.
//
// flutter test test/mobplaylist_shots_test.dart --dart-define=MOBPLAYLIST_SHOTS=/workspace/team-plan/shots/mobplaylist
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
import 'package:nowssb/theme/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';
import 'support/test_fonts.dart';

const _out = String.fromEnvironment(
  'MOBPLAYLIST_SHOTS',
  defaultValue: '/workspace/team-plan/shots/mobplaylist',
);
final _shotKey = GlobalKey();

Future<void> _settle(WidgetTester t, [int n = 10]) async {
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

Future<void> _home(
  WidgetTester t, {
  double w = 390,
  double h = 1180,
  double scale = 1,
}) async {
  t.view.physicalSize = Size(w, h);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      theme: NwsbTheme.light,
      debugShowCheckedModeBanner: false,
      builder: (c, child) => RepaintBoundary(
        key: _shotKey,
        child: MediaQuery(
          data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)),
          child: child ?? const SizedBox(),
        ),
      ),
      home: const HomeNormal(name: 'Ribon'),
    ),
  );
  await _settle(t, 12);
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

  setUp(() async {
    await RecentlyPlayed.instance.reload();
  });

  tearDown(() async {
    await PlaybackSession.instance.dismiss();
  });

  test(
    'recently played is stored under the account key and stays in order',
    () async {
      final lib = ContentStore.instance.library;
      expect(lib.length, greaterThanOrEqualTo(3));
      await RecentlyPlayed.instance.record(lib[1]);
      await RecentlyPlayed.instance.record(lib[2]);
      await RecentlyPlayed.instance.record(lib[0]);
      final got = RecentlyPlayed.instance.wordsFrom(lib, limit: 8);
      expect(got.take(3).map((w) => w.key).toList(), [
        lib[0].key,
        lib[2].key,
        lib[1].key,
      ]);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getStringList('nwsb_recently_played_v1'), isNotEmpty);
    },
  );

  testWidgets('phone home: horizontal playlists and recently played', (
    t,
  ) async {
    final lib = ContentStore.instance.library;
    await RecentlyPlayed.instance.record(lib[2]);
    await RecentlyPlayed.instance.record(lib[1]);
    await RecentlyPlayed.instance.record(lib[0]);
    final overflows = await _overflowsDuring(() async {
      await _home(t, w: 390, h: 1400);
      await _scrollToPlaylist(t);
      expect(find.byType(V4SoundLibrary), findsNothing);
      expect(find.byType(HomePlaylistSection), findsOneWidget);
      expect(find.text('Playlist'), findsWidgets);
      expect(find.text('Recently Played'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('home-playlist-scroll')),
        findsOneWidget,
      );
      expect(find.text(lib[0].word), findsWidgets);
      await _shot(t, 'phone-home');
    });
    expect(overflows, isEmpty, reason: overflows.join('\n'));
    await _end(t);
  });

  testWidgets('phone 360 and 1.3x text: playlist section has no cut-off', (t) async {
    final lib = ContentStore.instance.library;
    await RecentlyPlayed.instance.record(lib[0]);
    final overflows = await _overflowsDuring(() async {
      t.view.physicalSize = const Size(360, 800);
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
          backgroundColor: Colors.black,
          body: SingleChildScrollView(child: HomePlaylistSection()),
        ),
      ));
      await _settle(t, 8);
      expect(find.byType(HomePlaylistSection), findsOneWidget);
      await _shot(t, 'phone-360-1.3x');
    });
    expect(overflows, isEmpty, reason: overflows.join('\n'));
    await _end(t);
  });

  testWidgets('phone playlist page, player page, and three-dot sheet', (
    t,
  ) async {
    final lists = soundPlaylists(ContentStore.instance.library, limit: 4);
    t.view.physicalSize = const Size(390, 844);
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
    expect(find.byType(PlaylistTracksPage), findsOneWidget);
    await _shot(t, 'phone-playlist-page');

    final menu = find.byKey(
      ValueKey('playlist-track-menu-${lists.first.words.first.key}'),
    );
    expect(menu, findsOneWidget);
    await t.tap(menu);
    await _settle(t, 6);
    expect(find.text('Play'), findsOneWidget);
    await _shot(t, 'phone-track-menu');
    await t.tapAt(const Offset(8, 8));
    await _settle(t, 6);
    expect(find.text('Play'), findsNothing);

    await t.pumpWidget(
      MaterialApp(
        theme: NwsbTheme.light,
        debugShowCheckedModeBanner: false,
        builder: (c, child) => RepaintBoundary(key: _shotKey, child: child),
        home: const PlaylistPlayerPage(),
      ),
    );
    await _settle(t, 8);
    expect(find.byKey(const ValueKey('playlist-player-play')), findsOneWidget);
    await _shot(t, 'phone-player-page');
    await _end(t);
  });
}
