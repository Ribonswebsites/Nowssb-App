// Today's Quote pop-up over the normal home, with real fonts, at phone and
// tablet sizes in both orientations. The film shows its first-frame poster
// (there is no video texture in a widget test), which is also what a phone
// shows for the first frames before the film fades in over it.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/media/quote_film.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/home_normal.dart';
import 'package:nowssb/screens/quotes_live.dart';
import 'package:nowssb/shell/nav_shell.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';
import 'support/shot_dir.dart';

final _out = shotDir('quotepop3');
const _key = ValueKey('quotepop-shot');
final _day = DateTime(2026, 11, 30, 9);

Future<void> _write(WidgetTester t, String name, double ratio) async {
  await t.runAsync(() async {
    final b = t.renderObject<RenderRepaintBoundary>(find.byKey(_key));
    final img = await b.toImage(pixelRatio: ratio);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    final dir = Directory(_out)..createSync(recursive: true);
    File('${dir.path}/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

void _noop(int _) {}

Map<String, Object> _prefs({bool thought = false}) => {
      'nwsb_terms_hub': '1',
      // Opened on four days this week, saved one.
      quoteSeenKey(): jsonEncode({
        '2026-11-24': 'Speak your words with care! One word can heal, One word can wound.',
        '2026-11-26': 'What you repeat becomes the path you walk.',
        '2026-11-27': 'Sit with the sound until the body answers.',
        '2026-11-29': 'Rest is a practice. Let the tone finish.',
      }),
      'nwsb_quote_marks': ['2026-11-26|save'],
      if (thought)
        quoteThoughtsKey(): jsonEncode({
          '2026-11-30': 'Kind words first, before every call today.',
        }),
    };

void main() {
  setUpAll(() async {
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
    await setUpHomeRender();
    await setUpOfflineGoogleFonts();
  });
  setUp(VideoPool.instance.debugDropAll);
  tearDown(() async {
    VideoPool.instance.debugDropAll();
    await QuoteFilm.debugReset();
  });

  Future<void> shoot(
    WidgetTester t,
    Size size,
    String name, {
    double text = 1,
    bool thought = false,
    bool thoughtsTab = false,
    EdgeInsets pad = const EdgeInsets.only(top: 47, bottom: 34),
  }) async {
    SharedPreferences.setMockInitialValues(_prefs(thought: thought));
    t.view.physicalSize = size * 2;
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.runAsync(() async {
      await Settings.instance.load();
    });
    late BuildContext ctx;
    await t.pumpWidget(
      MediaQuery(
        data: MediaQueryData(
          size: size,
          devicePixelRatio: 2,
          disableAnimations: true,
          padding: pad,
          textScaler: TextScaler.linear(text),
        ),
        child: RepaintBoundary(
          key: _key,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              fontFamily: 'DM Sans',
              brightness: Brightness.dark,
              scaffoldBackgroundColor: Colors.black,
            ),
            home: Builder(builder: (c) {
              ctx = c;
              return const NavScope(go: _noop, child: HomeNormal());
            }),
          ),
        ),
      ),
    );
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 50));
    }
    showTodayQuote(ctx, now: _day);
    for (var i = 0; i < 16; i++) {
      await t.pump(const Duration(milliseconds: 50));
    }
    await precacheAll(t);
    await t.pump(const Duration(milliseconds: 50));
    await t.pump(const Duration(milliseconds: 50));
    expect(find.byKey(const ValueKey('daily-quote-popup')), findsOneWidget);
    expect(t.takeException(), isNull);
    if (thoughtsTab) {
      await t.tap(find.byKey(const ValueKey('daily-quote-tab-thoughts')));
      for (var i = 0; i < 6; i++) {
        await t.pump(const Duration(milliseconds: 50));
      }
      if (thought) {
        expect(find.text('Kind words first, before every call today.'), findsOneWidget);
      }
    }
    await _write(t, name, size.width > 700 ? 1.5 : 2);
    await t.tap(find.byKey(const ValueKey('daily-quote-close')));
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 50));
    }
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(minutes: 2));
  }

  testWidgets('phone portrait', (t) => shoot(t, const Size(390, 844), '1-phone-portrait'));
  testWidgets('phone landscape', (t) => shoot(t, const Size(844, 390), '2-phone-landscape',
      pad: const EdgeInsets.only(left: 47, right: 47, bottom: 21)));
  testWidgets('360 at 1.3x text',
      (t) => shoot(t, const Size(360, 780), '3-phone-360-text-1.3x', text: 1.3));
  testWidgets('tablet portrait, This week', (t) => shoot(t, const Size(820, 1180), '4-tablet-portrait-week',
      pad: const EdgeInsets.only(top: 24, bottom: 20)));
  testWidgets('tablet portrait, Your thoughts', (t) => shoot(t, const Size(820, 1180), '5-tablet-portrait-thoughts',
      thought: true, thoughtsTab: true, pad: const EdgeInsets.only(top: 24, bottom: 20)));
  testWidgets('tablet landscape, This week', (t) => shoot(t, const Size(1180, 820), '6-tablet-landscape-week',
      pad: const EdgeInsets.only(top: 24, bottom: 20)));
  testWidgets('tablet landscape, Your thoughts', (t) => shoot(t, const Size(1180, 820), '7-tablet-landscape-thoughts',
      thoughtsTab: true, pad: const EdgeInsets.only(top: 24, bottom: 20)));
  testWidgets('tablet landscape 1.3x text', (t) => shoot(t, const Size(1180, 820), '8-tablet-landscape-text-1.3x',
      text: 1.3, thought: true, thoughtsTab: true, pad: const EdgeInsets.only(top: 24, bottom: 20)));
}
