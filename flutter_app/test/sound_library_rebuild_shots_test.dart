/// Screenshots of the rebuilt Sound library.
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:nowssb/data/content.dart';
import 'package:nowssb/features/sound_library/sound_library_preview.dart';
import 'package:nowssb/screens/sound_library.dart';
import 'package:nowssb/screens/sotto/sotto_home.dart';

import 'fake_video_platform.dart';
import 'support/home_render.dart';
import 'support/shot_dir.dart';
import 'support/test_fonts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    FakeVideoPlatform();
    SharedPreferences.setMockInitialValues({
      'nwsb_terms_hub': '1',
      'nwsb_player_guide_seen': true,
    });
    await setUpHomeRender();
    await loadInter();
    await loadMaterialIcons();
    await ContentStore.instance.start();
    debugSoundPreviewAutoplay = false;
  });

  Future<void> saveShot(WidgetTester tester, GlobalKey key, String name) async {
    await tester.runAsync(() async {
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final dir = Directory(shotDir('sound-library'))
        ..createSync(recursive: true);
      File('${dir.path}/$name.png')
          .writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  }

  testWidgets('Player home shows the peeking library card', (tester) async {
    tester.view.physicalSize = const Size(412 * 3, 900 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final key = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: const MaterialApp(
          debugShowCheckedModeBanner: false,
          home: Scaffold(body: SottoHome()),
        ),
      ),
    );
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pump();
    expect(find.byKey(const ValueKey('sound-library-peek')), findsOneWidget);
    await saveShot(tester, key, '00_player_peek');
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('Sound library screens render', (tester) async {
    tester.view.physicalSize = const Size(412 * 3, 900 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final key = GlobalKey();

    Future<void> save(String name) => saveShot(tester, key, name);

    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: const MaterialApp(
          debugShowCheckedModeBanner: false,
          home: SoundLibraryScreen(embedded: true),
        ),
      ),
    );
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await save('01_home');

    await tester.drag(find.byKey(const ValueKey('sound-library-scroll')), const Offset(0, -420));
    await tester.pump();
    await save('01b_home_scrolled');
    await tester.drag(find.byKey(const ValueKey('sound-library-scroll')), const Offset(0, 520));
    await tester.pump();

    await tester.tap(find.text('All sounds').first);
    await tester.pump();
    await save('02_all_sounds');

    final words = ContentStore.instance.library;
    if (words.isNotEmpty) {
      await tester.tap(find.text(words.first.word).first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      await save('03_preview');
      await tester.tap(find.byKey(const ValueKey('sound-preview-back')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }

    await tester.tap(find.byTooltip('Mix'));
    await tester.pump();
    await save('04_mix');

    await tester.tap(find.byTooltip('Settings'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await save('05_settings');
  });
}
