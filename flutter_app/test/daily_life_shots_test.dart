/// Renders Daily Life screens to PNG so the new pages can be reviewed.
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:nowssb/features/daily_life/daily_life_assets.dart';
import 'package:nowssb/features/daily_life/daily_life_entry.dart';
import 'package:nowssb/features/daily_life/daily_life_guide.dart';
import 'package:nowssb/features/daily_life/daily_life_shell.dart';
import 'package:nowssb/features/daily_life/daily_life_store.dart';

import 'support/shot_dir.dart';
import 'support/test_fonts.dart';

Future<void> _loadFonts() async {
  await loadInter();
  await loadMaterialIcons();
}

Widget _shotApp(GlobalKey key, Widget home) {
  return RepaintBoundary(
    key: key,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: true),
        child: child!,
      ),
      home: home,
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(_loadFonts);

  testWidgets('Daily Life screens render', (tester) async {
    SharedPreferences.setMockInitialValues({kDailyLifeGuideSeenKey: true});
    await DailyLifeStore.instance.load();
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final key = GlobalKey();
    await tester.pumpWidget(_shotApp(key, const DailyLifeShell()));
    await tester.runAsync(() async {
      final ctx = key.currentContext!;
      for (final asset in DailyLifeAssets.all) {
        await precacheImage(AssetImage(asset), ctx);
      }
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));

    Future<void> save(String name) async {
      await tester.runAsync(() async {
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: 2);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        final dir = Directory(shotDir('daily-life'))..createSync(recursive: true);
        File('${dir.path}/$name.png')
            .writeAsBytesSync(bytes!.buffer.asUint8List());
      });
    }

    await save('01_home');
    await tester.tap(find.byTooltip('Meditations'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    await save('02_meditations');
    await tester.tap(find.byTooltip('Back'));
    await tester.pump();
    await tester.tap(find.byTooltip('Breath'));
    await tester.pump();
    await save('03_breath');
    await tester.tap(find.byTooltip('Saved'));
    await tester.pump();
    await save('04_saved');
    await tester.tap(find.byTooltip('Profile'));
    await tester.pump();
    await save('05_profile');
    await tester.tap(find.byTooltip('Home'));
    await tester.pump();
    await tester.tap(find.byTooltip('Menu').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Back to NowssB'), findsOneWidget);
    await save('06_menu');
  });

  testWidgets('Daily Life guide and home card render', (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final key = GlobalKey();

    Future<void> save(String name) async {
      await tester.runAsync(() async {
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: 2);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        final dir = Directory(shotDir('daily-life'))..createSync(recursive: true);
        File('${dir.path}/$name.png')
            .writeAsBytesSync(bytes!.buffer.asUint8List());
      });
    }

    await tester.pumpWidget(
      _shotApp(key, DailyLifeGuideScreen(onDone: () {})),
    );
    await tester.runAsync(() async {
      await precacheImage(
          const AssetImage(DailyLifeAssets.blinds), key.currentContext!);
    });
    await tester.pump();
    await save('07_guide');

    await tester.pumpWidget(
      _shotApp(
        key,
        const Scaffold(
          backgroundColor: Color(0xFFFBFBFC),
          body: Padding(
            padding: EdgeInsets.only(top: 24),
            child: DailyLifeHomeCard(),
          ),
        ),
      ),
    );
    await tester.runAsync(() async {
      await precacheImage(
          const AssetImage(DailyLifeAssets.blinds), key.currentContext!);
    });
    await tester.pump();
    await save('08_home_section');
  });
}
