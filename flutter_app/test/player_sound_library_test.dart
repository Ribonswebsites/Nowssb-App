// Player-sheet Sound Library: slide-10 and slide-8 layout mapped to real library words.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/content.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/aura_sound_library.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/home_render.dart';
import 'support/test_fonts.dart';

const _out = String.fromEnvironment('PAGE_SHOTS');
final _key = GlobalKey();

String _titled(String raw) {
  final shown = raw.trim();
  if (shown.isEmpty) return shown;
  return shown
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .map((p) => '${p[0].toUpperCase()}${p.substring(1).toLowerCase()}')
      .join(' ');
}

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({'nwsb_terms_hub': '1', 'nwsb_player_guide_seen': true});
    await setUpHomeRender();
    await loadInter();
    await loadTestFont('Outfit', [
      'assets/google_fonts/Outfit-ExtraLight.ttf',
      'assets/google_fonts/Outfit-Light.ttf',
    ]);
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('flutter_tts'),
      (c) async => 1,
    );
    await ContentStore.instance.start().timeout(const Duration(seconds: 5), onTimeout: () {});
  });

  Future<void> pumpLibrary(WidgetTester t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: Colors.black,
        body: RepaintBoundary(
          key: _key,
          child: const AuraSoundLibraryScreen(),
        ),
      ),
    ));
    for (var i = 0; i < 12; i++) {
      await t.pump(const Duration(milliseconds: 80));
    }
  }

  Future<void> saveShot(WidgetTester t, String name) async {
    if (_out.isEmpty) return;
    await t.runAsync(() async {
      final ctx = t.element(find.byType(AuraSoundLibraryScreen));
      for (final asset in const [
        'assets/store_bg/store-mood-01.jpg',
        'assets/store_bg/store-mood-02.jpg',
        'assets/store_bg/store-mood-03.jpg',
        'assets/store_bg/store-mood-04.jpg',
        'assets/store_bg/store-mood-05.jpg',
        'assets/store_bg/store-mood-06.jpg',
        'assets/store_bg/store-mood-07.jpg',
        'assets/store_bg/store-mood-08.jpg',
        'assets/store_bg/store-mood-09.jpg',
        'assets/store_bg/store-mood-10.jpg',
        'assets/store_bg/store-mood-11.jpg',
        'assets/store_bg/store-mood-12.jpg',
      ]) {
        await precacheImage(AssetImage(asset), ctx);
      }
    });
    await t.pump();
    final ro = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    await t.runAsync(() async {
      final img = await ro.toImage(pixelRatio: 2);
      final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$_out/$name')
        ..createSync(recursive: true)
        ..writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  }

  testWidgets('player library shows real words and keeps play, filter, and detail actions', (t) async {
    await pumpLibrary(t);
    final words = ContentStore.instance.library;
    expect(words, isNotEmpty);
    expect(find.text('Plaud'), findsNothing);
    expect(find.textContaining('You have'), findsOneWidget);
    final start = words.length > 2 ? 1 : 0;
    expect(find.textContaining(_titled(words[start].word)), findsWidgets);
    expect(find.textContaining('${words.length} word'), findsOneWidget);
    expect(find.textContaining('A Sanskrit'), findsNothing);
    expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
    expect(find.byIcon(Icons.mic_none_rounded), findsOneWidget);
    expect(find.byIcon(Icons.notifications_none_rounded), findsOneWidget);
    expect(find.byKey(const Key('player-lib-clock')), findsOneWidget);
    expect(find.byKey(const Key('player-lib-bell')), findsOneWidget);

    await saveShot(t, 'player_sound_library.png');

    await t.dragFrom(const Offset(196, 810), const Offset(0, -560));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('player-lib-nav-home')), findsOneWidget);
    expect(find.byKey(const Key('player-lib-nav-add')), findsOneWidget);
    await saveShot(t, 'player_sound_library_lower.png');

    await t.tap(find.byKey(const Key('player-lib-nav-home')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));

    await t.tap(find.byIcon(Icons.sell_outlined));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Library filter'), findsOneWidget);
    expect(find.text('My Words'), findsOneWidget);
    await t.tap(find.text('My Words'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
  });
}
