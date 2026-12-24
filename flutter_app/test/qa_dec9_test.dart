// QA watcher follow-ups (Dec 9): Trending uses the Sound Library's Trending
// order. (The home Trending / Browse panel itself was removed on Dec 18.) Shots go to $NWSB_SHOTS/qa9.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/content.dart';
import 'package:nowssb/data/models.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/data/trending_words.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/home_fashion.dart';
import 'package:nowssb/screens/home_normal.dart';
import 'package:nowssb/shell/nav_shell.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';
import 'support/shot_dir.dart';
import 'support/client_words_fixture.dart';

final _out = shotDir('qa9');
final _key = GlobalKey();

Future<void> _settle(WidgetTester t, [int n = 12]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
  await t.runAsync(() => Future.delayed(const Duration(milliseconds: 40)));
  await t.pump(const Duration(milliseconds: 50));
}

void _drain(WidgetTester t) {
  for (var i = 0; i < 40; i++) {
    if (t.takeException() == null) break;
  }
}

Future<void> _shot(WidgetTester t, String name) async {
  try {
    await precacheAll(t);
  } catch (_) {}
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

Widget _host(Widget home, {Color bg = Colors.black}) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: 'DM Sans', brightness: Brightness.dark),
      home: MediaQuery(
        data: const MediaQueryData(size: Size(390, 844)),
        child: RepaintBoundary(key: _key, child: Scaffold(backgroundColor: bg, body: home)),
      ),
    );

void _size(WidgetTester t, {double w = 390, double h = 844}) {
  t.view.physicalSize = Size(w * 2, h * 2);
  t.view.devicePixelRatio = 2;
  addTearDown(t.view.reset);
}

void main() {
  setUpAll(() async {
    await setUpHomeRender();
    await setUpOfflineGoogleFonts();
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
    final prev = FlutterError.onError;
    FlutterError.onError = (d) {
      if (d.exception is TestFailure) { prev?.call(d); return; }
      final s = d.exceptionAsString();
      if (s.contains('HttpException') || s.contains('statusCode')) return;
      prev?.call(d);
    };
  });
  setUp(() {
    SharedPreferences.setMockInitialValues({'nwsb_terms_hub': '1'});
    ContentStore.instance.debugSetClientWords(
        clientWordItems());
  });

  test('Trending order: practised words first (most practised), else library back to front', () {
    final all = [for (var i = 0; i < 5; i++) Word.from({'key': 'w$i', 'word': 'W$i'})!];
    expect(trendingWords(all, <String, int>{}).map((w) => w.word), ['W4', 'W3', 'W2', 'W1', 'W0']);
    expect(trendingWords(all, {'W1': 1, 'W3': 5}).map((w) => w.word).take(2), ['W4', 'W3'],
        reason: 'fewer than three practised: back to front');
    expect(trendingWords(all, {'W1': 1, 'W3': 5, 'W0': 2}).map((w) => w.word), ['W3', 'W0', 'W1']);
  });

  for (final fashion in [false, true]) {
    testWidgets('${fashion ? 'Fashion' : 'Normal'} home without the Library panel', (t) async {
      await Settings.instance.load();
      await Settings.instance.setFashionPlus(false);
      _size(t, h: 844);
      await t.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(fontFamily: 'DM Sans', brightness: Brightness.dark),
        home: RepaintBoundary(key: _key, child: NavScope(go: (_) {}, child: fashion ? const HomeFashion() : const HomeNormal())),
      ));
      await _settle(t, 8);
      _drain(t);
      final target = find.text(fashion ? "Today's Trending" : 'Trending now');
      await t.scrollUntilVisible(target, 600, scrollable: find.byType(Scrollable).first, maxScrolls: 80);
      await _settle(t, 4);
      _drain(t);
      expect(find.byKey(const ValueKey('home-library-panel')), findsNothing);
      expect(find.text('Trending words for you'), findsNothing);
      expect(find.text('Browse by category'), findsNothing);
      await _shot(t, fashion ? 'home-fashion' : 'home-normal');
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 11));
      _drain(t);
    });
  }
}
