// Library screenshots with blur left on.
// NWSB_SHOTS=/tmp/library-shots flutter test test/saved_words_library_shots_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/content.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/screens/saved_words.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/home_render.dart';
import 'support/shot_dir.dart';

final _capKey = GlobalKey();

void main() {
  setUpAll(() async {
    await setUpHomeRender();
    final inter = FontLoader('Inter');
    for (final path in const [
      'assets/fonts/Inter-ExtraLight.ttf',
      'assets/fonts/Inter-Light.ttf',
      'assets/fonts/Inter-Regular.ttf',
      'assets/fonts/Inter-Medium.ttf',
    ]) {
      inter.addFont(Future.value(ByteData.sublistView(File(path).readAsBytesSync())));
    }
    await inter.load();
    SharedPreferences.setMockInitialValues({});
    await ContentStore.instance.start();
  });

  Future<void> snap(WidgetTester t, String name) async {
    final ro =
        _capKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    await t.runAsync(() async {
      final img = await ro.toImage(pixelRatio: 2);
      final b = await img.toByteData(format: ui.ImageByteFormat.png);
      final dir = shotDir('library');
      File('$dir/$name.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(b!.buffer.asUint8List());
    });
  }

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 80));
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    }
    await precacheAll(t);
    await t.pump(const Duration(milliseconds: 200));
  }

  Future<void> pumpLibrary(
    WidgetTester t, {
    required Size size,
    bool grove = false,
    List<String> saved = const [],
  }) async {
    SharedPreferences.setMockInitialValues({
      if (saved.isNotEmpty) 'nwsb_liked_words': saved,
      'nowssb_name': 'Ribon',
    });
    await Settings.instance.setTopPicksSkin(grove);
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: RepaintBoundary(
          key: _capKey,
          child: const SavedWordsScreen(),
        ),
      ),
    );
    await settle(t);
  }

  testWidgets('suggested library at 390', (t) async {
    await pumpLibrary(t, size: const Size(390, 844));
    expect(find.text('Library'), findsOneWidget);
    expect(find.text('SUGGESTED'), findsOneWidget);
    await snap(t, 'suggested-390');
  });

  testWidgets('saved library at 390', (t) async {
    await pumpLibrary(
      t,
      size: const Size(390, 844),
      saved: const ['AAROGYA', 'PRANA'],
    );
    expect(find.text('SAVED'), findsOneWidget);
    expect(find.text('Play AAROGYA'), findsOneWidget);
    await snap(t, 'saved-390');
  });

  testWidgets('grove library matches classic at 390', (t) async {
    await pumpLibrary(t, size: const Size(390, 844), grove: true);
    expect(find.text('Library'), findsOneWidget);
    await snap(t, 'grove-390');
  });

  testWidgets('suggested library at 360', (t) async {
    await pumpLibrary(t, size: const Size(360, 780));
    expect(find.text('Library'), findsOneWidget);
    await snap(t, 'suggested-360');
  });
}
