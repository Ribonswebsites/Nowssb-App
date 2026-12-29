// Player-sheet Sound Library: slide-10 layout mapped to real library words.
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

  testWidgets('player library shows real words and keeps play, filter, and detail actions', (t) async {
    await pumpLibrary(t);
    final words = ContentStore.instance.library;
    expect(words, isNotEmpty);
    expect(find.text('Plaud'), findsNothing);
    expect(find.textContaining('You have'), findsOneWidget);
    final shown = words[words.length > 2 ? 1 : 0].word.trim();
    final titled = shown.isEmpty ? shown : '${shown[0].toUpperCase()}${shown.substring(1).toLowerCase()}';
    expect(find.textContaining(titled), findsWidgets);
    expect(find.text('00:00'), findsNothing);
    expect(find.text('63 words'), findsNothing);
    expect(find.textContaining('A Sanskrit'), findsNothing);
    expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
    expect(find.byIcon(Icons.mic_none_rounded), findsOneWidget);
    expect(find.byIcon(Icons.notifications_none_rounded), findsOneWidget);

    if (_out.isNotEmpty) {
      await t.runAsync(() async {
        final ctx = t.element(find.byType(AuraSoundLibraryScreen));
        for (final asset in const [
          'assets/images/player_lib_card_teal_pink.jpg',
          'assets/images/player_lib_card_teal_rose.jpg',
          'assets/images/player_lib_card_teal_magenta.jpg',
          'assets/images/player_lib_bg_navy.jpg',
          'assets/images/player_lib_wave_glow.png',
        ]) {
          await precacheImage(AssetImage(asset), ctx);
        }
      });
      await t.pump();
      final ro = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await t.runAsync(() async {
        final img = await ro.toImage(pixelRatio: 2);
        final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
        File('$_out/player_sound_library.png')
          ..createSync(recursive: true)
          ..writeAsBytesSync(bytes!.buffer.asUint8List());
      });
    }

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
