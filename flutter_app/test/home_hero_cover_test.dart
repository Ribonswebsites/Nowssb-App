// Normal Home hero: every photo and video fills its card edge to edge
// (BoxFit.cover), so no pillarbox sidebars or seam lines on any slide.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/media/nwsb_video.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/normal/calm_hero.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'fake_video_platform.dart';
import 'support/home_render.dart';

const _out = String.fromEnvironment('HERO_SHOTS');
final _key = GlobalKey();

Future<void> _shot(WidgetTester t, String name) async {
  if (_out.isEmpty) return;
  await precacheAll(t);
  await t.pump(const Duration(milliseconds: 100));
  final ro = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await ro.toImage(pixelRatio: 2);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

void _expectCover(WidgetTester t) {
  final hero = find.byKey(const ValueKey('hero-mixed'));
  for (final w in t.widgetList<Image>(find.descendant(of: hero, matching: find.byType(Image)))) {
    expect(w.fit, isNot(BoxFit.contain), reason: 'hero image letterboxed: ${w.image}');
  }
  for (final v in t.widgetList<NwsbVideo>(find.descendant(of: hero, matching: find.byType(NwsbVideo)))) {
    expect(v.fit, BoxFit.cover, reason: 'hero video not cover: ${v.asset}');
  }
}

void main() {
  SharedPreferences.setMockInitialValues({});
  setUpAll(() async {
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
    if (_out.isNotEmpty) await setUpHomeRender();
  });

  testWidgets('every hero slide uses cover framing, no overflow at 360 x1.3', (t) async {
    t.view.physicalSize = const Size(360, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      home: MediaQuery(
        data: const MediaQueryData(size: Size(360, 800), textScaler: TextScaler.linear(1.3)),
        child: Scaffold(
          backgroundColor: const Color(0xFFEFF0F3),
          body: RepaintBoundary(
            key: _key,
            child: SingleChildScrollView(
              child: MixedHero(
                data: HeroData(title: 'Afternoon', partLabel: 'Afternoon', words: const [], done: 2, total: 6, onBegin: () {}),
              ),
            ),
          ),
        ),
      ),
    ));
    for (var i = 0; i < 5; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    final s = t.state<HeroCarouselState>(find.byKey(const ValueKey('hero-mixed')));
    final seen = <int>{};
    for (var step = 0; step < 12; step++) {
      seen.add(s.index);
      _expectCover(t);
      final ex = t.takeException(); expect(ex, isNull, reason: "slide ${s.index}");
      if (step == 0) await _shot(t, '01_home_hero_today_word');
      if (step == 1) await _shot(t, '02_home_hero_other_slides');
      if (step == 2) await _shot(t, '03_home_hero_soma');
      await t.fling(find.byKey(const ValueKey('hero-mixed')), const Offset(-250, 0), 1200);
      for (var i = 0; i < 12; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
    }
    expect(seen.length, greaterThanOrEqualTo(5));
    await t.pumpWidget(const SizedBox());
  });

  test('calm_hero has no BoxFit.contain media', () {
    final src = File('lib/screens/normal/calm_hero.dart').readAsStringSync();
    expect(src.contains('BoxFit.contain'), isFalse);
  });
}
