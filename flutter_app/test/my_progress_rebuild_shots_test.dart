/// Screenshots of the split My Progress pages.
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:nowssb/data/content.dart';
import 'package:nowssb/features/progress/my_progress_screen.dart';
import 'package:nowssb/features/progress/progress_goal.dart';

import 'support/shot_dir.dart';
import 'support/test_fonts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({
      'nwsb_progress_intro_v1': true,
    });
    await ProgressGoal.instance.load();
    await ProgressGoal.instance.markIntroSeen();
    await ContentStore.instance.start();
    await loadInter();
    await loadMaterialIcons();
    final figtree = FontLoader('Figtree')
      ..addFont(Future.value(ByteData.sublistView(
          File('assets/fonts/Figtree-Variable.ttf').readAsBytesSync())));
    await figtree.load();
  });

  testWidgets('My Progress screens render', (tester) async {
    tester.view.physicalSize = const Size(412 * 3, 900 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final key = GlobalKey();

    Future<void> save(String name) async {
      await tester.runAsync(() async {
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: 2);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        final dir = Directory(shotDir('my-progress'))
          ..createSync(recursive: true);
        File('${dir.path}/$name.png')
            .writeAsBytesSync(bytes!.buffer.asUint8List());
      });
    }

    Future<void> pump(Widget home) async {
      await tester.pumpWidget(RepaintBoundary(
        key: key,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          home: home,
        ),
      ));
      for (var i = 0; i < 20 && find.byType(Scaffold).evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.pump(const Duration(milliseconds: 200));
    }

    await pump(const MyProgressScreen());
    for (var i = 0; i < 20 && find.text('Minutes').evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await save('01_overview');

    await pump(const ProgressGoalScreen(percent: 0));
    await save('02_goal');

    await pump(const ProgressCollectionsScreen());
    final ctx = key.currentContext!;
    await tester.runAsync(() async {
      for (final asset in const [
        'assets/daily_life/breath.jpg',
        'assets/daily_life/calm.jpg',
        'assets/daily_life/orb.jpg',
        'assets/daily_life/silk.jpg',
      ]) {
        await precacheImage(AssetImage(asset), ctx);
      }
    });
    await tester.pump();
    await save('03_collections');

    await pump(const ProgressSessionsScreen());
    await save('04_sessions');
  });
}
