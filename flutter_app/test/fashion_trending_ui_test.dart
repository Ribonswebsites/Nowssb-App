// NowssB style #2 "Trending": the Today's Trending card grammar on every
// page. Checks the switch persists, every main page renders it with no
// overflow at 390@1.0 and 360@1.3, Classic stays untouched, and (with
// FASHION_TREND_SHOTS set) writes screenshots.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/home_fashion.dart';
import 'package:nowssb/screens/practice.dart';
import 'package:nowssb/screens/profile.dart';
import 'package:nowssb/screens/sound_library.dart';
import 'package:nowssb/screens/store.dart';
import 'package:nowssb/screens/store/word_atelier.dart';
import 'package:nowssb/shell/nav_shell.dart';
import 'package:nowssb/theme/fashion_trending.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/home_render.dart';

const _shotsDir = String.fromEnvironment('FASHION_TREND_SHOTS');

Future<void> _settle(WidgetTester t, [int n = 12]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 60));
  }
}

Future<void> _shot(WidgetTester t, GlobalKey key, String name) async {
  if (_shotsDir.isEmpty) return;
  await precacheAll(t);
  await _settle(t, 4);
  await t.runAsync(() async {
    final ro = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final img = await ro.toImage(pixelRatio: 2.5);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    final f = File('$_shotsDir/$name');
    f.parent.createSync(recursive: true);
    f.writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

final _pages = <String, (TrendHue, Widget Function())>{
  'home': (TrendHue.ember, () => const HomeFashion(name: 'Ribon')),
  'practice': (TrendHue.cobalt, () => const PracticeScreen()),
  'store': (TrendHue.emerald, () => const StoreScreen()),
  'profile': (TrendHue.platinum, () => const ProfileScreen()),
  'library': (TrendHue.amber, () => const SoundLibraryScreen(embedded: true)),
  'atelier': (TrendHue.emerald, () => const WordAtelierScreen()),
};

void main() {
  setUpAll(() async {
    await setUpHomeRender();
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'nwsb_terms_hub': '1',
      'nwsb_home_mode': true,
      'nwsb_zen_style': 1,
      'nowssb_name': 'Ribon',
    });
    await Settings.instance.load();
    VideoPool.instance.debugDropAll();
  });
  tearDown(VideoPool.instance.debugDropAll);

  test('style is saved, survives a relaunch, and only applies on the NowssB home', () async {
    SharedPreferences.setMockInitialValues({'nwsb_home_mode': true});
    await Settings.instance.load();
    expect(Settings.instance.zenStyle, 0);
    expect(Settings.instance.zenTrendingActive, isFalse);

    await Settings.instance.setZenStyle(1);
    final p = await SharedPreferences.getInstance();
    expect(p.getInt('nwsb_zen_style'), 1);
    expect(Settings.instance.zenStyleName, 'Trending');
    expect(Settings.instance.zenTrendingActive, isTrue);

    // "Relaunch": a fresh load reads the saved value back.
    await Settings.instance.load();
    expect(Settings.instance.zenStyle, 1);

    await Settings.instance.setFashionHome(false);
    expect(Settings.instance.zenTrendingActive, isFalse,
        reason: 'the Normal home never wears the NowssB style');
    await Settings.instance.setFashionHome(true);
    await Settings.instance.setZenStyle(0);
    expect(Settings.instance.zenTrendingActive, isFalse);
  });

  test('titles split into a bright line and a soft line', () {
    expect(trendSplitTitle("Today's Trending"), ("Today's", 'Trending'));
    expect(trendSplitTitle('Inside the Store'), ('Inside the', 'Store'));
    expect(trendSplitTitle('Practice'), ('Practice', ''));
    expect(TrendHue.forTitle("Today's Trending"), TrendHue.violet);
    expect(TrendHue.forTitle('NowssB Store'), TrendHue.emerald);
  });

  for (final size in const [(390.0, 1.0), (360.0, 1.3)]) {
    for (final e in _pages.entries) {
      testWidgets('Trending ${e.key} at ${size.$1.toInt()}@${size.$2}: cards, no overflow',
          (t) async {
        final key = GlobalKey();
        t.view.physicalSize = Size(size.$1 * 2.5, 844 * 2.5);
        t.view.devicePixelRatio = 2.5;
        addTearDown(t.view.reset);
        await t.pumpWidget(MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(fontFamily: 'DM Sans'),
          builder: (c, child) => FashionTrendingHost(
            child: MediaQuery(
              data: MediaQuery.of(c).copyWith(
                disableAnimations: true,
                textScaler: TextScaler.linear(size.$2),
              ),
              child: RepaintBoundary(key: key, child: child!),
            ),
          ),
          home: NavScope(
            go: (_) {},
            child: TrendHueScope(hue: e.value.$1, child: e.value.$2()),
          ),
        ));
        await _settle(t);
        expect(t.takeException(), isNull);
        expect(find.byType(TrendHero), findsWidgets);
        expect(find.byType(TrendFrame), findsWidgets);
        if (size.$2 == 1.0) await _shot(t, key, 'fashion2_${e.key}.png');
        if (size.$2 == 1.3) await _shot(t, key, 'fashion2_${e.key}_360_1.3x.png');

        // Scroll the whole page: no card may overflow further down either.
        final scrollable = find.byType(Scrollable);
        if (scrollable.evaluate().isNotEmpty) {
          for (var i = 0; i < 6; i++) {
            await t.drag(scrollable.first, const Offset(0, -500), warnIfMissed: false);
            await _settle(t, 4);
            expect(t.takeException(), isNull);
          }
          if (size.$2 == 1.0 && e.key == 'home') {
            await t.drag(scrollable.first, const Offset(0, 2400), warnIfMissed: false);
            await _settle(t, 4);
            await t.drag(scrollable.first, const Offset(0, -1150), warnIfMissed: false);
            await _settle(t, 4);
            await _shot(t, key, 'fashion2_home_scrolled.png');
          }
        }
      });
    }
  }

  testWidgets('Classic style keeps the original home (no Trending cards)', (t) async {
    await Settings.instance.setZenStyle(0);
    t.view.physicalSize = const Size(390 * 2.5, 844 * 2.5);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      builder: (c, child) => FashionTrendingHost(child: child!),
      home: NavScope(go: (_) {}, child: const HomeFashion()),
    ));
    await _settle(t);
    expect(find.byType(TrendCard), findsNothing);
    expect(find.byKey(const ValueKey('trend-home-trending')), findsNothing);

    // Switching style live swaps the home without a relaunch.
    await Settings.instance.setZenStyle(1);
    await _settle(t);
    expect(find.byKey(const ValueKey('trend-home-practice')), findsOneWidget);
  });
}
