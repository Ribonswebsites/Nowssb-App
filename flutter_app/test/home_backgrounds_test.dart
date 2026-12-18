// Home background choices: the original purple waves plus the same waves in
// red and white (videos), and still pictures of the waves. Checks the picker
// shows every option, a tap applies it live behind the home, the choice is
// remembered, and Still holds the chosen film's own poster.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/media/nwsb_video.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/fashion_plus.dart';
import 'package:nowssb/screens/home_fashion.dart';
import 'package:nowssb/widgets/app_backdrop.dart';
import 'package:nowssb/widgets/home_background_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';
import 'support/shot_dir.dart';

final _out = shotDir('home_backgrounds');

Future<void> _write(WidgetTester t, Finder f, String name) async {
  await t.runAsync(() async {
    final b = t.renderObject<RenderRepaintBoundary>(f);
    final img = await b.toImage(pixelRatio: 2);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    final dir = Directory(_out)..createSync(recursive: true);
    File('${dir.path}/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

const _shot = ValueKey('home-bg-shot');

Future<void> _settle(WidgetTester t, [int n = 20]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _pump(
  WidgetTester t,
  Widget home, {
  double w = 390,
  double textScale = 1,
}) async {
  t.view.physicalSize = Size(w * 2, 844 * 2);
  t.view.devicePixelRatio = 2;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MediaQuery(
      data: MediaQueryData(
        size: Size(w, 844),
        devicePixelRatio: 2,
        textScaler: TextScaler.linear(textScale),
        padding: const EdgeInsets.only(top: 47, bottom: 34),
      ),
      child: RepaintBoundary(
        key: _shot,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            fontFamily: 'DM Sans',
            brightness: Brightness.dark,
            scaffoldBackgroundColor: Colors.black,
          ),
          home: home,
        ),
      ),
    ),
  );
  await _settle(t);
  await precacheAll(t);
  await t.pump();
}

List<String> _backdropVideos(WidgetTester t) => [
      for (final v in t.widgetList<NwsbVideo>(find.descendant(
          of: find.byType(AppBackdrop), matching: find.byType(NwsbVideo))))
        v.asset,
    ];

List<String> _backdropImages(WidgetTester t) => [
      for (final i in t.widgetList<Image>(find.descendant(
          of: find.byType(AppBackdrop), matching: find.byType(Image))))
        if (i.image is AssetImage) (i.image as AssetImage).assetName,
    ];

void main() {
  setUpAll(() async {
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
    await setUpHomeRender();
    await setUpOfflineGoogleFonts();
  });
  setUp(() async {
    SharedPreferences.setMockInitialValues({'nwsb_terms_hub': '1'});
    VideoPool.instance.debugDropAll();
    await Settings.instance.load();
    await Settings.instance.setFashionPlus(true);
    await Settings.instance.setHomeBgVideo(0);
  });
  tearDown(VideoPool.instance.debugDropAll);

  test('the original purple film is still there and is the default', () {
    expect(Settings.homeBgVideos.first, 'assets/video/subscription-bg.mp4');
    expect(File('assets/video/subscription-bg.mp4').existsSync(), isTrue);
    for (final a in [
      ...Settings.homeBgVideos,
      ...Settings.homeBgImages,
    ]) {
      expect(File(a).existsSync(), isTrue, reason: a);
    }
    expect(Settings.instance.homeBgVideoIndex, 0);
    expect(Settings.instance.homeBgImageIndex, -1);
  });

  testWidgets('picker lists every video and picture, tap applies and saves',
      (t) async {
    await _pump(
      t,
      const FashionPlusScreen(mode: FashionPlusMode.background),
    );
    expect(find.byType(HomeBackgroundPicker), findsOneWidget);
    for (var i = 0; i < 3; i++) {
      expect(find.byKey(ValueKey('home-bg-video-$i')), findsOneWidget);
    }
    for (var i = 0; i < 4; i++) {
      expect(find.byKey(ValueKey('home-bg-image-$i')), findsOneWidget);
    }
    // The old video/still chips that changed nothing are gone.
    for (final dead in [
      'Falling Diamonds',
      'Violet Silk',
      'Ember Silk',
      'Silver Thread',
      'Default black',
    ]) {
      expect(find.text(dead), findsNothing, reason: dead);
    }
    await t.ensureVisible(find.byKey(const ValueKey('home-bg-picker')));
    await _settle(t, 5);
    await _write(t, find.byKey(_shot), 'picker-default-purple');

    await t.tap(find.byKey(const ValueKey('home-bg-video-1')));
    await _settle(t, 5);
    expect(Settings.instance.homeBgVideoAsset, 'assets/video/home-bg-red.mp4');
    await _write(t, find.byKey(_shot), 'picker-red-video');

    await t.tap(find.byKey(const ValueKey('home-bg-image-3')));
    await _settle(t, 5);
    expect(Settings.instance.homeBgImageIndex, 3);
    await _write(t, find.byKey(_shot), 'picker-dark-picture');

    // Remembered across a reload.
    await Settings.instance.load();
    expect(Settings.instance.homeBgImageIndex, 3);

    await t.tap(find.byKey(const ValueKey('home-bg-video-2')));
    await _settle(t, 5);
    expect(Settings.instance.homeBgImageIndex, -1);
    await Settings.instance.load();
    expect(Settings.instance.homeBgVideoIndex, 2);
    expect(Settings.instance.homeBgImageIndex, -1);
    await _write(t, find.byKey(_shot), 'picker-white-video');
  });

  testWidgets('the home shows the chosen background live', (t) async {
    await _pump(t, const HomeFashion());
    expect(_backdropVideos(t), contains('assets/video/subscription-bg.mp4'));
    await _write(t, find.byKey(_shot), 'home-purple-video');

    await Settings.instance.setHomeBgVideo(1);
    await _settle(t);
    expect(_backdropVideos(t), contains('assets/video/home-bg-red.mp4'));
    expect(_backdropVideos(t),
        isNot(contains('assets/video/subscription-bg.mp4')));
    await _write(t, find.byKey(_shot), 'home-red-video');

    await Settings.instance.setHomeBgVideo(2);
    await _settle(t);
    expect(_backdropVideos(t), contains('assets/video/home-bg-white.mp4'));
    await _write(t, find.byKey(_shot), 'home-white-video');

    for (var i = 0; i < Settings.homeBgImages.length; i++) {
      await Settings.instance.setHomeBgImage(i);
      await _settle(t);
      await precacheAll(t);
      await t.pump();
      expect(_backdropImages(t), contains(Settings.homeBgImages[i]));
      expect(
        find.descendant(
            of: find.byType(AppBackdrop), matching: find.byType(NwsbVideo)),
        findsNothing,
      );
      final name = Settings.homeBgImageNames[i].split(' ').first.toLowerCase();
      await _write(t, find.byKey(_shot), 'home-picture-$name');
    }
  });

  testWidgets('Still holds the chosen film poster', (t) async {
    await Settings.instance.setHomeBgVideo(1);
    await Settings.instance.setFashionPlus(false);
    await _pump(t, const HomeFashion());
    final posters = [
      for (final i in t.widgetList<Image>(find.descendant(
          of: find.byType(AppBackdrop), matching: find.byType(Image))))
        if (i.image is AssetImage) (i.image as AssetImage).assetName,
    ];
    expect(posters, contains('assets/video/home-bg-red-poster.webp'));
    await _write(t, find.byKey(_shot), 'home-red-still');
  });

  for (final scale in [1.0, 1.3]) {
    testWidgets('picker fits 360 px at text $scale', (t) async {
      await _pump(
        t,
        const FashionPlusScreen(mode: FashionPlusMode.background),
        w: 360,
        textScale: scale,
      );
      await t.ensureVisible(find.byKey(const ValueKey('home-bg-picker')));
      await _settle(t, 5);
      expect(t.takeException(), isNull);
      for (final label in ['Purple waves', 'Red waves', 'White waves']) {
        for (final e in find.text(label).evaluate()) {
          final rp = e.renderObject! as RenderBox;
          expect(rp.size.width, lessThanOrEqualTo(360));
        }
      }
      await _write(
          t, find.byKey(_shot), 'picker-360-text-${scale.toStringAsFixed(1)}');
    });
  }
}
