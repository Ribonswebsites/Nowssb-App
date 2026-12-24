// Ribon's Dec 3 feedback: round avatars with no gap, Earn cards without the
// straight corner lines, Profile Progress without the inner wrapper, and "words"
// instead of "songs". Shots go to $NWSB_SHOTS/dec4 (default: system temp).
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/content.dart';
import 'package:nowssb/data/practice_progress.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/features/circle/circle_screen.dart';
import 'package:nowssb/features/earn/earn_start.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/home_fashion.dart';
import 'package:nowssb/screens/home_normal.dart';
import 'package:nowssb/screens/profile.dart';
import 'package:nowssb/shell/nav_shell.dart';
import 'package:nowssb/widgets/user_avatar.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';
import 'support/shot_dir.dart';
import 'support/client_words_fixture.dart';

final _out = shotDir('dec4');
final _key = GlobalKey();

Future<void> _settle(WidgetTester t, [int n = 12]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
  await t.runAsync(() => Future.delayed(const Duration(milliseconds: 40)));
  await t.pump(const Duration(milliseconds: 50));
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

bool _quiet(String s) =>
    s.contains('HttpException') || s.contains('statusCode') || s.contains('HTTP request') || s.contains('Failed to load font') || s.contains('google_fonts');

void _drain(WidgetTester t) {
  for (var i = 0; i < 40; i++) {
    if (t.takeException() == null) break;
  }
}

void main() {
  setUpAll(() async {
    await setUpHomeRender();
    await setUpOfflineGoogleFonts();
    // Real glyphs for the Profile shot (when the font is on this machine).
    final dm = File('/usr/share/fonts/truetype/sand-box/google/DM Sans/DMSans-VariableFont_opsz,wght.ttf');
    if (dm.existsSync()) {
      for (final fam in ['SF Pro Display', 'Roboto', 'DM Sans']) {
        await (FontLoader(fam)..addFont(Future.value(ByteData.sublistView(dm.readAsBytesSync())))).load();
      }
    }
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
    final prev = FlutterError.onError;
    FlutterError.onError = (d) {
      if (d.exception is TestFailure) { prev?.call(d); return; }
      final s = d.exceptionAsString();
      if (_quiet(s)) return;
      prev?.call(d);
    };
  });
  setUp(() {
    SharedPreferences.setMockInitialValues({'nwsb_terms_hub': '1'});
    ContentStore.instance.debugSetClientWords(
        clientWordItems());
  });

  testWidgets('avatar is a full circle: no ring, no rounded square, picture edge to edge', (t) async {
    _size(t, h: 300);
    await t.pumpWidget(_host(
      Center(
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          UserAvatar(size: 96, openProfile: false, overrideUrl: '', backgroundColor: Colors.white, border: Border.all(color: Colors.white, width: 2)),
          const SizedBox(width: 16),
          UserAvatar(size: 96, openProfile: false, overrideUrl: '', backgroundColor: Colors.white, borderRadius: BorderRadius.circular(27)),
        ]),
      ),
      bg: const Color(0xFF301858),
    ));
    await _settle(t, 4);
    final avatars = find.byType(UserAvatar).evaluate().toList();
    // First: caller asked for a 2px ring -> ring drawn outside, photo 96.
    final ringed = find.byWidget(avatars[0].widget);
    expect(t.getSize(ringed), const Size(100, 100), reason: 'ring outside adds 2px each side');
    final ringBoxes = find.descendant(of: ringed, matching: find.byType(Container)).evaluate().map((c) => c.widget as Container).toList();
    final photo = ringBoxes.firstWhere((c) => c.clipBehavior == Clip.antiAlias);
    expect(photo.constraints?.maxWidth ?? 96, 96);
    expect(ringBoxes.any((c) => (c.foregroundDecoration as BoxDecoration?)?.border != null), isTrue,
        reason: 'caller ring is kept');
    // Second: rounded-square radius is ignored -> circle, no ring.
    final plain = find.byWidget(avatars[1].widget);
    expect(t.getSize(plain), const Size(96, 96));
    for (final c in find.descendant(of: plain, matching: find.byType(Container)).evaluate().map((c) => c.widget as Container)) {
      for (final d in [c.decoration, c.foregroundDecoration]) {
        if (d is BoxDecoration) {
          expect(d.shape, BoxShape.circle);
          expect(d.border, isNull);
          expect(d.borderRadius, isNull);
        }
      }
    }
    await _shot(t, '1-avatars-round-no-gap');
  });

  testWidgets('Earn cards: no border line left to show as straight corner lines', (t) async {
    _size(t, h: 760);
    await t.pumpWidget(_host(ListView(children: [
      for (final s in kEarnSections.take(5)) EarnImageCard(section: s, onTap: () {}),
    ])));
    await _settle(t, 4);
    for (final e in find.byType(EarnImageCard).evaluate()) {
      final c = find.descendant(of: find.byWidget(e.widget), matching: find.byType(Container)).evaluate().map((x) => x.widget as Container).first;
      expect((c.decoration! as BoxDecoration).border, isNull);
    }
    await _shot(t, '2-earn-cards-no-corner-lines');
  });

  testWidgets('Profile Progress: circle photo fills its circle, no inner wrapper, content kept', (t) async {
    await Settings.instance.load();
    await Settings.instance.setFashionPlus(false);
    await PracticeProgress.instance.start();
    _size(t);
    await t.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: MediaQuery(data: const MediaQueryData(size: Size(390, 844)), child: RepaintBoundary(key: _key, child: const ProfileScreen())),
    ));
    await _settle(t, 16);
    await t.tap(find.text('Progress'));
    await _settle(t, 8);
    expect(find.byKey(const ValueKey('profile-progress-art')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const ValueKey('profile-progress-art')), matching: find.byType(ClipOval)), findsOneWidget);
    expect(find.textContaining('day streak'), findsOneWidget);
    expect(find.text('One sit a day keeps the circle.'), findsOneWidget);
    expect(find.text('Back'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
    await _shot(t, '3-profile-progress');
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 11));
  });

  // Ribon, Dec 18: the Library's "Trending words for you" + "Browse by
  // category" panel is removed from both homes.
  for (final fashion in [false, true]) {
    testWidgets('${fashion ? 'Fashion' : 'Normal'} home has no Trending words / Browse by category panel', (t) async {
      await Settings.instance.load();
      await Settings.instance.setFashionPlus(false);
      _size(t, w: 390, h: 26000);
      await t.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(fontFamily: 'DM Sans', brightness: Brightness.dark),
        home: MediaQuery(
          data: const MediaQueryData(size: Size(390, 26000), disableAnimations: true),
          child: RepaintBoundary(key: _key, child: NavScope(go: (_) {}, child: fashion ? const HomeFashion() : const HomeNormal())),
        ),
      ));
      await _settle(t, 8);
      _drain(t);
      expect(find.byKey(const ValueKey('home-library-panel'), skipOffstage: false), findsNothing);
      expect(find.byKey(const ValueKey('home-library-sections'), skipOffstage: false), findsNothing);
      expect(find.text('Trending words for you', skipOffstage: false), findsNothing);
      expect(find.text('Browse by category', skipOffstage: false), findsNothing);
      expect(find.text('Pick up where you left off', skipOffstage: false), findsNothing);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 11));
    });
  }

}
