// Profile Avatar page (Instagram DSXxM3TjB47 dark glass dashboard).
// Shots: flutter test test/profile_avatar_page_test.dart --dart-define=AVATAR_PAGE_SHOTS=/workspace/team-plan/shots/profile_avatar_dsxx/final
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/profile_photo.dart';
import 'package:nowssb/features/account/profile_avatar_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/test_fonts.dart';

const _outDefine = String.fromEnvironment('AVATAR_PAGE_SHOTS');
final _key = GlobalKey();

Future<void> _settle(WidgetTester t, [int n = 8]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 80));
  }
}

Future<void> _shot(WidgetTester t, String name) async {
  if (_outDefine.isEmpty) return;
  await _settle(t, 3);
  final ro = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await ro.toImage(pixelRatio: 2);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    Directory(_outDefine).createSync(recursive: true);
    File(_outDefine + '/' + name + '.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Widget _app({double scale = 1}) {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    builder: (c, child) => MediaQuery(
      data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)),
      child: RepaintBoundary(key: _key, child: child!),
    ),
    home: const ProfileAvatarPage(),
  );
}

void main() {
  setUpAll(() async {
    await loadTestFont('Outfit', ['assets/google_fonts/Outfit-Regular.ttf']);
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ProfilePhoto.instance.resetForTest();
    ProfilePhoto.debugPath = '';
    ProfilePhoto.debugUrl = '';
  });

  tearDown(() {
    ProfilePhoto.instance.resetForTest();
  });

  testWidgets('avatar page shows the glass cards, tiles, rows and dock', (t) async {
    await loadTestFont('Outfit', ['assets/google_fonts/Outfit-Regular.ttf']);
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);

    await t.pumpWidget(_app());
    await _settle(t);
    await t.runAsync(() async {
      final ctx = t.element(find.byKey(const Key('profile-avatar-page')));
      await precacheImage(const AssetImage('assets/store/nowssb-store-mark.png'), ctx);
    });
    await _settle(t);

    expect(find.byKey(const Key('profile-avatar-page')), findsOneWidget);
    expect(find.text('Avatar'), findsOneWidget);
    expect(find.text('Preview'), findsOneWidget);
    expect(find.byKey(const Key('avatar-tile-current')), findsOneWidget);
    expect(find.byKey(const Key('avatar-tile-face')), findsOneWidget);
    expect(find.byKey(const Key('avatar-tile-gallery')), findsOneWidget);
    expect(find.byKey(const Key('avatar-tile-camera')), findsOneWidget);
    expect(find.byKey(const Key('avatar-row-gallery')), findsOneWidget);
    expect(find.byKey(const Key('avatar-dock')), findsOneWidget);
    expect(find.textContaining('NOWSSB'), findsNothing);
    expect(t.takeException(), isNull);
    await _shot(t, 'avatar_page_390');

    await t.drag(find.byType(ListView), const Offset(0, -500));
    await _settle(t);
    await _shot(t, 'avatar_page_390_preview');
  });

  testWidgets('NowssB face clears a saved photo and persists', (t) async {
    SharedPreferences.setMockInitialValues({'nwsb_local_photo': 'https://example.com/me.jpg'});
    ProfilePhoto.debugUrl = null;
    ProfilePhoto.debugPath = null;
    await ProfilePhoto.instance.refresh();

    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);

    await t.pumpWidget(_app());
    await _settle(t);
    await t.tap(find.byKey(const Key('avatar-row-face')));
    await _settle(t);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('nwsb_local_photo'), isNull);
    expect(prefs.getString('nwsb_photo_path'), isNull);
    expect(find.text('NowssB face set'), findsOneWidget);
  });

  testWidgets('back and Done close the page', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);

    await t.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => openProfileAvatarPage(context),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ));
    await t.tap(find.text('open'));
    await _settle(t);
    expect(find.byKey(const Key('profile-avatar-page')), findsOneWidget);
    await t.tap(find.byKey(const Key('avatar-back')));
    await _settle(t);
    expect(find.byKey(const Key('profile-avatar-page')), findsNothing);

    await t.tap(find.text('open'));
    await _settle(t);
    await t.tap(find.byKey(const Key('avatar-done-pill')));
    await _settle(t);
    expect(find.byKey(const Key('profile-avatar-page')), findsNothing);

    await t.tap(find.text('open'));
    await _settle(t);
    await t.tap(find.byKey(const Key('avatar-dock-done')));
    await _settle(t);
    expect(find.byKey(const Key('profile-avatar-page')), findsNothing);
  });

  testWidgets('360 px at 1.3x text scale has no overflow', (t) async {
    t.view.physicalSize = const Size(360, 780);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);

    await t.pumpWidget(_app(scale: 1.3));
    await _settle(t);
    expect(t.takeException(), isNull);
    await _shot(t, 'avatar_page_360_1.3x');
    await t.drag(find.byType(ListView), const Offset(0, -600));
    await _settle(t);
    expect(t.takeException(), isNull);
    await _shot(t, 'avatar_page_360_1.3x_preview');
  });
}
