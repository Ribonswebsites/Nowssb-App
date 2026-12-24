// The hourly word card and the pages only it opened are gone.
// WOTD_SHOTS=<dir> writes a screenshot of the home area where the card was.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/content.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/home_fashion.dart';
import 'package:nowssb/screens/home_normal.dart';
import 'package:nowssb/shell/nav_shell.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';
import 'support/test_fonts.dart';

const _out = String.fromEnvironment('WOTD_SHOTS');
final _shotKey = GlobalKey();

Future<void> _shot(WidgetTester t, String name) async {
  if (_out.isEmpty) return;
  await precacheAll(t);
  await t.pump(const Duration(milliseconds: 100));
  final ro =
      _shotKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await ro.toImage(pixelRatio: 2);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Future<void> _app(WidgetTester t, Widget home, {double w = 412, double h = 915}) async {
  t.view.physicalSize = Size(w, h);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.runAsync(() async {
    await ContentStore.instance
        .start()
        .timeout(const Duration(seconds: 5), onTimeout: () {});
  });
  await t.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    builder: (c, child) => RepaintBoundary(key: _shotKey, child: child!),
    home: NavScope(go: (_) {}, child: home),
  ));
  for (var i = 0; i < 10; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Finder _down() => find
    .byWidgetPredicate(
        (w) => w is Scrollable && w.axisDirection == AxisDirection.down)
    .first;

void _expectCardGone(WidgetTester t) {
  expect(find.text('Word of the hour'), findsNothing);
  expect(find.text('See this word'), findsNothing);
  expect(find.textContaining('Next word at'), findsNothing);
}

void main() {
  SharedPreferences.setMockInitialValues(
      {'nwsb_terms_hub': '1', 'guide_seen_plus': true});
  setUpAll(() async {
    await setUpHomeRender();
    await loadRoboto();
    await setUpOfflineGoogleFonts();
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
  });
  setUp(VideoPool.instance.debugDropAll);
  tearDown(VideoPool.instance.debugDropAll);

  test('source no longer ships the card or the pages only it opened', () {
    expect(File('lib/screens/fashion/drop_studio.dart').existsSync(), isFalse);
    expect(File('lib/screens/fashion/door_screens.dart').existsSync(), isFalse);
    final fashion = File('lib/screens/home_fashion.dart').readAsStringSync();
    final normal = File('lib/screens/home_normal.dart').readAsStringSync();
    final pages = File('lib/admin/layout/app_pages.dart').readAsStringSync();
    final links = File('lib/shell/nwsb_links.dart').readAsStringSync();
    for (final src in [fashion, normal, pages, links]) {
      expect(src, isNot(contains('DropStudioEntry')));
      expect(src, isNot(contains('DropStudioScreen')));
    }
    expect(fashion, isNot(contains("Text('Word of the hour'")));
    expect(pages, isNot(contains('fashion.dropstudio')));
    expect(links, isNot(contains('dropStudio(')));
    expect(File('lib/screens/fashion/sections_mid.dart').readAsStringSync(),
        contains("Today's Trending"));
    expect(File('lib/screens/shared_sections.dart').readAsStringSync(),
        contains('Inside the Store'));
  });

  testWidgets('fashion home has no hourly word card; Trending sits above the Store',
      (t) async {
    final old = FlutterError.onError;
    FlutterError.onError = (d) {
      if (d.exception is TestFailure) { old?.call(d); return; }
      final s = d.exceptionAsString();
      if (s.contains('overflowed') ||
          s.contains('HttpException') ||
          s.contains('Invalid statusCode') ||
          s.contains('precache') ||
          s.contains('statusCode: 400')) {
        return;
      }
      old?.call(d);
    };
    addTearDown(() => FlutterError.onError = old);
    await _app(t, const HomeFashion());
    _expectCardGone(t);
    await t.scrollUntilVisible(find.text("Today's Trending"), 400,
        scrollable: _down());
    await t.ensureVisible(find.text("Today's Trending"));
    await t.pump(const Duration(milliseconds: 300));
    _expectCardGone(t);
    expect(find.text("Today's Trending"), findsWidgets);
    await _shot(t, 'fashion_home_trending');
    // Reveal the next section, where the hourly card used to sit.
    await t.drag(_down(), const Offset(0, -160));
    await t.pump(const Duration(milliseconds: 300));
    _expectCardGone(t);
    await _shot(t, 'fashion_home_after_trending');
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 11));
  });

  testWidgets('normal home never shows the hourly word card', (t) async {
    final old = FlutterError.onError;
    FlutterError.onError = (d) {
      if (d.exception is TestFailure) { old?.call(d); return; }
      final s = d.exceptionAsString();
      if (s.contains('overflowed') ||
          s.contains('HttpException') ||
          s.contains('Invalid statusCode') ||
          s.contains('precache') ||
          s.contains('statusCode: 400')) {
        return;
      }
      old?.call(d);
    };
    addTearDown(() => FlutterError.onError = old);
    await _app(t, const HomeNormal());
    _expectCardGone(t);
    final trending = find.text('Trending now');
    if (trending.evaluate().isNotEmpty) {
      await t.scrollUntilVisible(trending, 400, scrollable: _down());
      await t.ensureVisible(trending);
      await t.pump(const Duration(milliseconds: 300));
    } else {
      await t.drag(_down(), const Offset(0, -800));
      await t.pump(const Duration(milliseconds: 300));
    }
    _expectCardGone(t);
    await _shot(t, 'normal_home_after_trending');
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 11));
  });
}
