import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/cart_bag.dart';
import 'package:nowssb/data/content.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/store/normal_store/normal_store_theme.dart';
import 'package:nowssb/screens/ultra/ultra_home.dart';
import 'package:nowssb/widgets/nowssb_logo.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/fonts_settle.dart';
import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';
import 'support/test_fonts.dart';

const _shotPath = String.fromEnvironment('HEADER_SHOT');
final _shotKey = GlobalKey();

Future<void> _pumpHome(
  WidgetTester t, {
  required double width,
  required double height,
  bool disableAnimations = false,
}) async {
  t.view.physicalSize = Size(width, height);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);

  await t.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      builder: (c, child) => MediaQuery(
        data: MediaQuery.of(c).copyWith(
          disableAnimations: disableAnimations,
        ),
        child: NormalStoreHost(
          child: RepaintBoundary(key: _shotKey, child: child!),
        ),
      ),
      home: const UltraHome(),
    ),
  );
  for (var i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 120));
  }
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await setUpHomeRender();
    await loadRoboto();
    await setUpOfflineGoogleFonts();
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
    SharedPreferences.setMockInitialValues({});
    await ContentStore.instance.start();
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'nwsb_terms_word': '1',
      'nwsb_terms_meaning': '1',
      'nwsb_terms_hub': '1',
      'nwsb_terms_ebooks': '1',
      'nwsb_terms_subscription': '1',
    });
    await Settings.instance.load();
    await Settings.instance.setHomeLook(1);
    await CartBag.instance.load();
  });

  testWidgets('Simple home header renders animated NowssBLogo cleanly on phone', (t) async {
    await _pumpHome(t, width: 390, height: 844);
    expect(find.byType(NowssBLogo), findsOneWidget);
    expect(find.byKey(const ValueKey('nowssb-header-logo')), findsOneWidget);
    expect(find.byKey(const ValueKey('ultra-settings-menu')), findsOneWidget);
    expect(t.takeException(), isNull);

    // Advance through the animation loop (gaze + blink) with zero errors.
    for (var i = 0; i < 12; i++) {
      await t.pump(const Duration(milliseconds: 450));
      expect(t.takeException(), isNull);
    }

    if (_shotPath.isNotEmpty) {
      for (var k = 0; k < 2; k++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(seconds: 1)));
        await t.pump();
      }
      await letFontsLand(t);
      await precacheAll(t);
      await t.pump(const Duration(milliseconds: 100));
      final ro =
          _shotKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await t.runAsync(() async {
        final full = await ro.toImage(pixelRatio: 2.0);
        // Crop top 320 logical px (640 physical px) to showcase header + search + chips + top of hero
        final rec = ui.PictureRecorder();
        final c = Canvas(rec);
        const cropH = 640.0;
        final w = full.width.toDouble();
        c.drawImageRect(
          full,
          Rect.fromLTWH(0, 0, w, cropH),
          Rect.fromLTWH(0, 0, w, cropH),
          Paint(),
        );
        final cropped = await rec.endRecording().toImage(full.width, cropH.toInt());
        final bytes = await cropped.toByteData(format: ui.ImageByteFormat.png);
        File(_shotPath)
          ..createSync(recursive: true)
          ..writeAsBytesSync(bytes!.buffer.asUint8List());
      });
    }
  });

  testWidgets('Simple home header renders cleanly on tablet and with disableAnimations', (t) async {
    await _pumpHome(t, width: 1024, height: 768, disableAnimations: true);
    expect(find.byType(NowssBLogo), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.pump(const Duration(milliseconds: 600));
    expect(t.takeException(), isNull);
  });

  test('NowssBLogoPainter choreography: look left -> look right -> meditate -> wake-up jump -> loop', () {
    final start = NowssBLogoPainter.poseAt(0.0);
    expect(start.gazeX, closeTo(0.0, 0.01));
    expect(start.eyeOpen, closeTo(1.0, 0.01));
    expect(start.jumpY, closeTo(0.0, 0.01));

    final left = NowssBLogoPainter.poseAt(0.14);
    expect(left.gazeX, lessThan(-2.5));
    expect(left.eyeOpen, closeTo(1.0, 0.01));

    final right = NowssBLogoPainter.poseAt(0.28);
    expect(right.gazeX, greaterThan(2.5));
    expect(right.eyeOpen, closeTo(1.0, 0.01));

    final meditate = NowssBLogoPainter.poseAt(0.58);
    expect(meditate.eyeOpen, closeTo(0.0, 0.01));
    expect(meditate.gazeX, closeTo(0.0, 0.01));

    final jumpPeak = NowssBLogoPainter.poseAt(0.855);
    expect(jumpPeak.eyeOpen, closeTo(1.0, 0.01));
    expect(jumpPeak.jumpY, lessThan(-9.0));

    final end = NowssBLogoPainter.poseAt(0.99);
    expect(end.gazeX, closeTo(0.0, 0.01));
    expect(end.eyeOpen, closeTo(1.0, 0.01));
    expect(end.jumpY, closeTo(0.0, 0.01));
  });
}
