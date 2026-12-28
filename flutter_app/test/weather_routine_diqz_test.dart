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

    await t.tap(find.byKey(const ValueKey('weather-feed')));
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
    await t.tap(find.byKey(const ValueKey('weather-feed')));
    await _settle(t, 10);
    expect(find.textContaining('Clear-day practice'), findsOneWidget);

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

    // reopen and tap a word
    await t.tap(find.byKey(const ValueKey('weather-feed')));
    await _settle(t, 10);
    final first = shown.first;
    final wordFinder = find.byKey(ValueKey('weather-word-$first'));
    if (wordFinder.evaluate().isEmpty) {
      final any = find.byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('weather-word-'));
      expect(any, findsWidgets);
      await t.tap(any.first);
    } else {
      await t.tap(wordFinder);
    }
    await _settle(t, 16);
    expect(find.byType(PracticePlayerScreen), findsOneWidget);
  });
}

void _noop(int _) {}
