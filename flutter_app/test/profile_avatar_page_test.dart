// Profile Avatar page, white Liquid Glass rebuild with 3D figurines.
// Shots: flutter test test/profile_avatar_page_test.dart --dart-define=AVATAR_PAGE_SHOTS=/workspace/team-plan/shots/profile_avatar_dsxx/v2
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

Future<void> _precacheFigurines(WidgetTester t) async {
  await t.runAsync(() async {
    final ctx = t.element(find.byKey(const Key('profile-avatar-page')));
    for (final f in kNowssbFigurines) {
      await precacheImage(AssetImage(f.asset), ctx);
    }
  });
  await _settle(t);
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

  test('default avatar is a 3D figurine, not the Store bag', () {
    expect(kDefaultAvatarAsset, 'assets/avatars/figurine_glasses.webp');
    expect(kDefaultAvatarAsset.contains('store'), isFalse);
    expect(kNowssbFigurines.length, 7);
  });

  testWidgets('white liquid glass page shows preview, tabs and figurines', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);

    await t.pumpWidget(_app());
    await _settle(t);
    await _precacheFigurines(t);

    expect(find.byKey(const Key('profile-avatar-page')), findsOneWidget);
    expect(find.text('Profile avatar'), findsOneWidget);
    expect(find.text('Preview'), findsOneWidget);
    expect(find.text('On your profile'), findsOneWidget);
    expect(find.text('3D Avatars'), findsOneWidget);
    expect(find.text('Your Photo'), findsOneWidget);
    expect(find.byKey(const Key('avatar-figurine-glasses')), findsOneWidget);
    expect(find.byKey(const Key('avatar-figurine-headphones')), findsNothing);
    expect(find.byKey(const Key('avatar-figurine-braids')), findsOneWidget);
    expect(find.byKey(const Key('avatar-tile-add')), findsOneWidget);
    expect(find.byKey(const Key('avatar-dock')), findsOneWidget);
    expect(find.text('Save avatar'), findsOneWidget);
    expect(find.textContaining('NOWSSB'), findsNothing);
    expect(find.text('NowssB face'), findsNothing);

    final images = t.widgetList<Image>(find.byType(Image));
    for (final image in images) {
      final provider = image.image;
      if (provider is AssetImage) {
        expect(provider.assetName.contains('nowssb-store-mark'), isFalse);
      }
    }
    expect(t.takeException(), isNull);
    await _shot(t, 'avatar_v2_390');
  });

  testWidgets('selecting a 3D figurine updates preview and persists', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);

    await t.pumpWidget(_app());
    await _settle(t);
    await _precacheFigurines(t);

    final curls = find.byKey(const Key('avatar-figurine-curls'));
    await t.ensureVisible(curls);
    await _settle(t, 2);
    await t.tap(curls, warnIfMissed: true);
    await _settle(t, 12);
    await t.runAsync(() async {
      await Future<void>.delayed(const Duration(seconds: 2));
    });
    await _settle(t, 8);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(kAvatarChoiceKey), 'curls');
    final path = prefs.getString('nwsb_photo_path');
    expect(path, isNotNull);
    expect(path, 'assets/avatars/figurine_curls.webp');
    expect(find.text('Curls avatar saved'), findsOneWidget);
    expect(find.text('Curls'), findsWidgets);
    expect(t.takeException(), isNull);
    await _shot(t, 'avatar_v2_selected_390');
  });

  testWidgets('Your Photo tab shows gallery and camera', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);

    await t.pumpWidget(_app());
    await _settle(t);
    await t.tap(find.byKey(const Key('avatar-tab-photo')));
    await _settle(t);

    expect(find.byKey(const Key('avatar-photo-card')), findsOneWidget);
    expect(find.byKey(const Key('avatar-row-gallery')), findsOneWidget);
    expect(find.byKey(const Key('avatar-row-camera')), findsOneWidget);
    expect(find.text('Gallery'), findsOneWidget);
    expect(find.text('Take a photo'), findsOneWidget);
    expect(find.byKey(const Key('avatar-figurine-headphones')), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('back, Done and Save avatar close the page', (t) async {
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
    await _precacheFigurines(t);
    expect(t.takeException(), isNull);
    await _shot(t, 'avatar_v2_360_1.3x');
    await t.drag(find.byType(ListView), const Offset(0, -500));
    await _settle(t);
    expect(t.takeException(), isNull);

    await t.tap(find.byKey(const Key('avatar-tab-photo')));
    await _settle(t);
    expect(t.takeException(), isNull);
  });
}
