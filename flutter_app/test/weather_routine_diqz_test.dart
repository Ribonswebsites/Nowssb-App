// Profile Weather page from Instagram DIQzR8wgarb.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nowssb/data/content.dart';
import 'package:nowssb/data/entitlements.dart';
import 'package:nowssb/features/routine/routine_store.dart';
import 'package:nowssb/features/weather/weather_service.dart';
import 'package:nowssb/screens/practice_player.dart';
import 'package:nowssb/screens/profile.dart';
import 'package:nowssb/screens/ultra/ultra_kit.dart';
import 'package:nowssb/screens/weather/weather_screen.dart';
import 'package:nowssb/widgets/user_avatar.dart';
import 'package:nowssb/theme/theme.dart';
import 'package:nowssb/shell/nav_shell.dart';

import 'fake_video_platform.dart';
import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';
import 'support/test_fonts.dart';

const _out = String.fromEnvironment('PAGE_SHOTS');
final _key = GlobalKey();

Future<void> _settle(WidgetTester t, [int n = 12]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 80));
  }
}

Future<void> _shot(WidgetTester t, String name) async {
  if (_out.isEmpty) return;
  await precacheAll(t);
  await t.pump(const Duration(milliseconds: 80));
  final ro = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await ro.toImage(pixelRatio: 2);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Widget _app(Widget home, {Size size = const Size(390, 844), double text = 1}) {
  return MaterialApp(
    theme: NwsbTheme.light,
    debugShowCheckedModeBanner: false,
    builder: (c, child) => MediaQuery(
      data: MediaQuery.of(c).copyWith(
        size: size,
        textScaler: TextScaler.linear(text),
      ),
      child: RepaintBoundary(
        key: _key,
        child: child ?? const SizedBox(),
      ),
    ),
    home: home,
  );
}

WeatherNow _snap({
  required int code,
  required double wind,
  required bool day,
  String city = 'Nagpur',
}) =>
    WeatherNow(
      city: city,
      country: 'India',
      tempC: 14,
      code: code,
      windKmh: wind,
      uv: 2,
      isDay: day,
      hourlyTemps: const [12, 13, 14],
      hourlyHours: const [15, 18, 21],
    );

void main() {
  SharedPreferences.setMockInitialValues({'nwsb_terms_hub': '1'});

  setUpAll(() async {
    await setUpHomeRender();
    if (homeFontCache == null) await setUpOfflineGoogleFonts();
    await loadRoboto();
    FakeVideoPlatform();
    await ContentStore.instance.start().timeout(const Duration(seconds: 8), onTimeout: () {});
    final l = FontLoader('Inter');
    for (final f in [
      'assets/fonts/Inter-ExtraLight.ttf',
      'assets/fonts/Inter-Light.ttf',
      'assets/fonts/Inter-Regular.ttf',
      'assets/fonts/Inter-Medium.ttf',
    ]) {
      l.addFont(rootBundle.load(f));
    }
    await l.load();
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({'nwsb_terms_hub': '1'});
    WeatherService.debugNow = _snap(code: 95, wind: 22, day: true);
    await RoutineStore.instance.debugReset();
  });

  tearDown(() {
    WeatherService.debugNow = null;
  });

  testWidgets('Profile shows Weather and opens the Weather screen', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    await t.pumpWidget(_app(const NavScope(go: _noop, child: ProfileScreen())));
    await _settle(t, 20);
    final row = find.byKey(const ValueKey('profile-weather-row'));
    if (ultraSimpleOn) {
      expect(row, findsOneWidget);
      await t.ensureVisible(row);
      await _settle(t, 6);
      await _shot(t, 'profile_weather_row_390');
      await t.tap(row);
    } else {
      final alt = find.text('Weather');
      expect(alt, findsWidgets);
      await t.ensureVisible(alt.first);
      await _settle(t, 6);
      await _shot(t, 'profile_weather_row_390');
      await t.tap(alt.first);
    }
    await _settle(t, 16);
    expect(find.byType(WeatherScreen), findsOneWidget);
    expect(find.text('Weather'), findsWidgets);
  });

  testWidgets('Weather screen fits 390 and 360 at 1.3x', (t) async {
    for (final size in [const Size(390, 844), const Size(360, 800)]) {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      await t.pumpWidget(_app(const WeatherScreen(), size: size, text: size.width == 360 ? 1.3 : 1));
      await _settle(t, 16);
      expect(t.takeException(), isNull);
      expect(find.text('Weather'), findsOneWidget);
      expect(find.text('Personalized Weather Feed'), findsOneWidget);
      if (size.width == 390) {
        await _shot(t, 'weather_top_390');
      } else {
        await _shot(t, 'weather_360_1.3x');
      }
    }
    addTearDown(t.view.resetPhysicalSize);
  });

  testWidgets('Switching weather updates routine and owned words, apply persists', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    await t.pumpWidget(_app(const WeatherScreen()));
    await _settle(t, 16);

    await t.tap(find.byKey(const ValueKey('weather-dock-sliders')));
    await _settle(t, 12);
    expect(find.byKey(const ValueKey('weather-plan-sheet')), findsOneWidget);
    expect(find.textContaining('Storm practice'), findsOneWidget);

    final owned = [
      for (final w in ContentStore.instance.library)
        if (Entitlements.instance.canOpenWord(w)) w,
    ];
    final locked = [
      for (final w in ContentStore.instance.library)
        if (!Entitlements.instance.canOpenWord(w)) w,
    ];
    final shown = <String>[];
    for (final w in owned) {
      if (find.byKey(ValueKey('weather-word-${w.key}')).evaluate().isNotEmpty) {
        shown.add(w.key);
      }
    }
    for (final w in locked) {
      expect(find.byKey(ValueKey('weather-word-${w.key}')), findsNothing);
    }
    expect(shown, isNotEmpty);
    await _shot(t, 'weather_routine_words_390');

    await t.tap(find.byKey(const ValueKey('weather-mood-clear')));
    await _settle(t, 10);
    await t.tap(find.byKey(const ValueKey('weather-dock-sliders')));
    await _settle(t, 10);
    expect(find.textContaining('Clear-day practice'), findsOneWidget);

    await t.ensureVisible(find.byKey(const ValueKey('weather-apply')));
    await t.tap(find.byKey(const ValueKey('weather-apply')));
    await _settle(t, 12);
    await RoutineStore.instance.start();
    final saved = RoutineStore.instance.routines.where((r) => r.id == 'weather_routine').toList();
    expect(saved, isNotEmpty);
    expect(saved.first.name, 'Clear-day practice');
    expect(saved.first.minuteOfDay, 7 * 60);
    for (final item in saved.first.items) {
      expect(owned.any((w) => w.key == item.wordKey), isTrue);
    }

    // feed opens the recommended owned word in the player
    if (find.byKey(const ValueKey('weather-plan-sheet')).evaluate().isNotEmpty) {
      await t.tapAt(const Offset(20, 20));
      await _settle(t, 10);
    }
    expect(shown, isNotEmpty);
    await t.tap(find.byKey(const ValueKey('weather-feed')));
    await _settle(t, 16);
    expect(find.byType(PracticePlayerScreen), findsOneWidget);
  });

  testWidgets('Slider, day night, sheets and tall layout respond', (t) async {
    t.view.physicalSize = const Size(412, 915);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    WeatherService.debugNow = WeatherNow(
      city: 'Nagpur',
      country: 'India',
      tempC: 26,
      code: 0,
      windKmh: 2,
      uv: 0,
      isDay: false,
      hourlyTemps: [for (var i = 0; i < 24; i++) 26.0 - i * 0.4],
      hourlyHours: [for (var i = 0; i < 24; i++) (21 + i) % 24],
      hourlyCodes: [for (var i = 0; i < 24; i++) 0],
      hourlyWinds: [for (var i = 0; i < 24; i++) 2.0 + i],
      hourlyUv: [for (var i = 0; i < 24; i++) i < 8 ? 0.0 : 4.0],
      hourlyIsDay: [for (var i = 0; i < 24; i++) ((21 + i) % 24) >= 6 && ((21 + i) % 24) < 18],
    );
    await t.pumpWidget(_app(const WeatherScreen(), size: const Size(412, 915)));
    await _settle(t, 16);
    expect(t.takeException(), isNull);
    expect(find.byType(UserAvatar), findsOneWidget);
    expect(find.byKey(const ValueKey('weather-dock')), findsOneWidget);
    final card = t.getRect(find.text('Personalized Weather Feed'));
    final dock = t.getRect(find.byKey(const ValueKey('weather-dock')));
    expect(dock.top, greaterThan(card.bottom - 4));
    await _shot(t, 'weather_412x915');

    final before = t.widget<Text>(find.text('26')).data;
    expect(before, '26');
    final slider = find.byKey(const ValueKey('weather-level'));
    final box = t.getRect(slider);
    await t.tapAt(Offset(box.center.dx, box.bottom - 6));
    await _settle(t, 8);
    expect(find.text('26'), findsNothing);
    expect(find.textContaining(' at '), findsWidgets);

    await t.tap(find.byKey(const ValueKey('weather-dock-sun')));
    await _settle(t, 8);
    expect(find.textContaining('Clear'), findsWidgets);

    t.view.physicalSize = const Size(390, 844);
    await t.pumpWidget(_app(const WeatherScreen(), size: const Size(390, 844)));
    await _settle(t, 12);
    await t.tap(find.byKey(const ValueKey('weather-dock-sun')));
    await _settle(t, 8);
    await _shot(t, 'weather_day_390');

    await t.tap(find.byKey(const ValueKey('weather-dock-moon')));
    await _settle(t, 8);
    expect(find.textContaining('night'), findsWidgets);

    await t.tap(find.byKey(const ValueKey('weather-dock-sliders')));
    await _settle(t, 10);
    expect(find.byKey(const ValueKey('weather-plan-sheet')), findsOneWidget);
    expect(find.byKey(const ValueKey('weather-minutes')), findsOneWidget);
    await _shot(t, 'weather_routine_sheet_390');
    await t.tapAt(const Offset(20, 20));
    await _settle(t, 10);
    expect(find.byKey(const ValueKey('weather-plan-sheet')), findsNothing);

    await t.tap(find.byKey(const ValueKey('weather-dock-mic')));
    await _settle(t, 10);
    expect(find.byKey(const ValueKey('weather-city-sheet')), findsOneWidget);
    await t.tapAt(const Offset(20, 20));
    await _settle(t, 10);
    expect(find.byKey(const ValueKey('weather-city-sheet')), findsNothing);

    await t.tap(find.byKey(const ValueKey('weather-plus')));
    await _settle(t, 10);
    expect(find.byKey(const ValueKey('weather-city-sheet')), findsOneWidget);
    await t.tapAt(const Offset(20, 20));
    await _settle(t, 10);

    t.view.physicalSize = const Size(390, 844);
    await t.pumpWidget(_app(const WeatherScreen(), size: const Size(390, 844)));
    await _settle(t, 12);
    expect(t.takeException(), isNull);
    await _shot(t, 'weather_390');

    t.view.physicalSize = const Size(360, 800);
    await t.pumpWidget(_app(const WeatherScreen(), size: const Size(360, 800), text: 1.3));
    await _settle(t, 12);
    expect(t.takeException(), isNull);
    await _shot(t, 'weather_360_1.3x');
  });

}

void _noop(int _) {}
