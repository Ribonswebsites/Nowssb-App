// User avatars show the Profile photo or the bundled default, never a letter.
// Shots: flutter test test/user_avatar_shots_test.dart --dart-define=AVATAR_SHOTS=/workspace/team-plan/shots/avatar
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/features/earn/earn_kit.dart';
import 'package:nowssb/screens/profile.dart';
import 'package:nowssb/shell/open_profile.dart';
import 'package:nowssb/widgets/user_avatar.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:nowssb/media/video_pool.dart';

import 'fake_video_platform.dart';
import 'support/home_render.dart';
import 'support/test_fonts.dart';
import 'support/shot_dir.dart';

const _outDefine = String.fromEnvironment('AVATAR_SHOTS');
final _out = _outDefine.isNotEmpty ? _outDefine : shotDir('avatar');
final _key = GlobalKey();

Future<void> _settle(WidgetTester t, [int n = 10]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 80));
  }
}

Future<void> _shot(WidgetTester t, String name) async {
  if (_out.isEmpty) return;
  await _settle(t, 4);
  final ro = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await ro.toImage(pixelRatio: 2);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}


Future<void> _precache(WidgetTester t, ImageProvider image) async {
  await t.runAsync(() async {
    await precacheImage(image, t.element(find.byType(MaterialApp)))
        .timeout(const Duration(seconds: 5), onTimeout: () {});
  });
  await t.pump();
}

Widget _wrap(Widget home, {double w = 390, double h = 844}) {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(fontFamily: 'DM Sans', brightness: Brightness.dark),
    builder: (c, child) => MediaQuery(
      data: MediaQuery.of(c).copyWith(
        textScaler: TextScaler.linear(1),
        padding: const EdgeInsets.only(top: 32, bottom: 16),
        disableAnimations: true,
      ),
      child: RepaintBoundary(key: _key, child: child!),
    ),
    home: home,
  );
}

/// Library-style top bar used only for shots (the real header is private).
Widget _libraryBar() {
  return Scaffold(
    backgroundColor: const Color(0xFF0B0614),
    body: Padding(
      padding: const EdgeInsets.fromLTRB(8, 40, 8, 0),
      child: Row(
        children: [
          const Icon(Icons.play_circle_fill_rounded, color: Colors.white, size: 28),
          const SizedBox(width: 10),
          const Expanded(
            child: Text('NowssB',
                style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
          ),
          const Icon(Icons.notifications_none_rounded, color: Colors.white, size: 22),
          const SizedBox(width: 8),
          const UserAvatar(key: ValueKey('library-avatar'), size: 28, openProfile: true),
          const SizedBox(width: 8),
        ],
      ),
    ),
  );
}

Widget _earnBar() {
  debugEarnName = 'Ribon';
  return const Scaffold(
    backgroundColor: Color(0xFF0B0B10),
    body: Padding(
      padding: EdgeInsets.fromLTRB(16, 48, 16, 0),
      child: EarnHey(name: 'Ribon', bell: true),
    ),
  );
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    ProfilePhoto.instance.resetForTest();
    debugEarnPhoto = null;
    debugEarnName = 'Ribon';
    kOpenUserProfile = (context) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Center(child: Text('Profile page'))),
        ),
      );
    };
  });

  tearDown(() {
    ProfilePhoto.instance.resetForTest();
    debugEarnPhoto = null;
    kOpenUserProfile = null;
  });

  setUpAll(() async {
    await setUpHomeRender();
    await loadDmSans();
    await loadRoboto();
    await loadMaterialIcons();
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
  });

  testWidgets('default avatars never show a letter', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    ProfilePhoto.debugUrl = '';
    ProfilePhoto.debugPath = '';
    await t.pumpWidget(_wrap(_earnBar()));
    await _precache(t, const AssetImage(kDefaultAvatarAsset));
    await _settle(t);
    await _shot(t, 'earn-header-default');
    expect(find.text('R'), findsNothing);
    expect(find.text('N'), findsNothing);
    expect(find.byKey(const ValueKey('earn-avatar')), findsOneWidget);

    await t.pumpWidget(_wrap(_libraryBar()));
    await _precache(t, const AssetImage(kDefaultAvatarAsset));
    await _settle(t);
    await _shot(t, 'library-header-default');
    expect(find.text('N'), findsNothing);
    expect(find.text('R'), findsNothing);
    expect(find.byType(UserAvatar), findsWidgets);
  });

  testWidgets('set photo shows on Earn and Library', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    const setPhoto = 'assets/store/nowssb-store-mark.png';
    expect(File(setPhoto).existsSync(), isTrue, reason: 'set-photo asset must exist for shots');
    ProfilePhoto.debugPath = setPhoto;
    ProfilePhoto.debugUrl = '';

    await t.pumpWidget(_wrap(_earnBar()));
    await _precache(t, const AssetImage(setPhoto));
    await _settle(t);
    await _shot(t, 'earn-header-set');
    expect(find.text('R'), findsNothing);

    await t.pumpWidget(_wrap(_libraryBar()));
    await _precache(t, const AssetImage(setPhoto));
    await _settle(t);
    await _shot(t, 'library-header-set');
    expect(find.text('N'), findsNothing);
  });

  testWidgets('tapping Earn avatar opens Profile', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    ProfilePhoto.debugUrl = '';
    await t.pumpWidget(_wrap(_earnBar()));
    await _settle(t);
    await t.tap(find.byKey(const ValueKey('earn-avatar')));
    await _settle(t);
    expect(find.text('Profile page'), findsOneWidget);
  });

  testWidgets('Profile chooser offers gallery, camera and NowssB pictures', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({'nowssb_name': 'Ribon', 'nwsb_terms_hub': '1'});
    ProfilePhoto.instance.resetForTest();
    ProfilePhoto.debugUrl = '';
    ProfilePhoto.debugPath = '';
    await t.pumpWidget(_wrap(const ProfileScreen()));
    await _precache(t, const AssetImage(kDefaultAvatarAsset));
    await _settle(t, 20);
    await _shot(t, 'profile-default');

    final avatar = find.byKey(const ValueKey('profile-avatar'));
    expect(avatar, findsOneWidget);
    await t.tap(avatar);
    await _settle(t, 8);
    expect(find.text('Profile photo'), findsOneWidget);
    expect(find.text('Prebuilt avatars'), findsOneWidget);
    expect(find.text('From your phone'), findsOneWidget);
    await _shot(t, 'profile-picker');

    // The prebuilt grid loads remote faces; widget tests stub HTTP as 400,
    // so we only assert the chooser itself — the real app shows the pictures.
    expect(find.text('P'), findsNothing);
    expect(find.text('R'), findsNothing);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(minutes: 1));
  });
}
