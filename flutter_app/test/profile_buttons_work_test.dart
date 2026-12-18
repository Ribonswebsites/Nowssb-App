// Profile: clean white layout, week tiles and Sign Out work; removed Progress, Recent Activity, Connect, and old banners.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/profile.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/home_render.dart';

Future<void> _open(WidgetTester t) async {
  FakeVideoPlatform();
  VideoPool.debugDeadlines = false;
  t.view.physicalSize = const Size(390 * 3, 6000 * 3);
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
  await t.pumpWidget(const MaterialApp(home: ProfileScreen()));
  await t.pump(const Duration(milliseconds: 500));
}

Future<void> _close(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(minutes: 1));
}

void main() {
  SharedPreferences.setMockInitialValues({'nwsb_terms_hub': '1'});
  setUpAll(setUpHomeRender);

  testWidgets('removed Profile sections are gone; week and sign out remain',
      (t) async {
    await _open(t);
    expect(find.text('MY MOTTO'), findsNothing);
    expect(find.text('About NowssB'), findsNothing);
    expect(find.text('Recent Activity'), findsNothing);
    expect(find.text('Your Progress'), findsNothing);
    expect(find.text('Progress'), findsNothing);
    expect(find.text('NowssB Connect'), findsNothing);
    expect(find.text('Connect'), findsNothing);
    expect(find.byKey(const ValueKey('profile-practice-card')), findsNothing);
    expect(find.byKey(const ValueKey('profile-week-tracker')), findsOneWidget);
    expect(find.text('Practice Duration'), findsOneWidget);
    expect(find.text('Daily Reminder'), findsOneWidget);
    expect(find.text('Sign Out'), findsOneWidget);
    await t.tap(find.text('Sign Out'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Sign out?'), findsOneWidget);
    await t.tap(find.text('Stay signed in'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Sign out?'), findsNothing);
    await _close(t);
  });
}
