// NowssB Trending v2 (Fashion #2) — Ribon, Dec 23: a static editorial
// background picture (no background video) and a different layout for every
// section and every page. Checks persistence, the still backdrop, that no
// video plays outside the wave accents, that each page has its own sections
// (one Today's Trending centerpiece on Home only), no overflow at 390@1.0
// and 360@1.3, no platform store names, and (with FASHION_TREND_SHOTS set)
// writes screenshots.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/content.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/media/nwsb_video.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/fashion_v2/trend_v2_kit.dart';
import 'package:nowssb/screens/home_fashion.dart';
import 'package:nowssb/screens/practice.dart';
import 'package:nowssb/screens/profile.dart';
import 'package:nowssb/screens/sound_library.dart';
import 'package:nowssb/screens/store.dart';
import 'package:nowssb/shell/nav_shell.dart';
import 'package:nowssb/theme/fashion_trending.dart';
import 'package:nowssb/widgets/app_backdrop.dart';
import 'package:nowssb/widgets/faint_film.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/offline_google_fonts.dart';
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

/// No background or strip video anywhere: the only film allowed is the
/// wave framed inside Practice's ring (T2WaveCircle, natural 16:9 size).
/// ZERO random word_photos and ZERO word_posters anywhere in Fashion #2:
/// word cards / Store items use ONLY the approved NowssB Store
/// bag-with-headphones mark (`kTrendV2StoreMark`).
void _onlyWaveVideos(WidgetTester t) {
  final all = find.byType(NwsbVideo).evaluate().length;
  final framed = find
      .descendant(of: find.byType(T2WaveCircle), matching: find.byType(NwsbVideo))
      .evaluate()
      .length;
  expect(all, framed, reason: 'a video is playing outside the framed Practice ring');
  expect(all, lessThanOrEqualTo(1));
  for (final img in t.widgetList<Image>(find.byType(Image))) {
    final p = img.image;
    final name = p is AssetImage ? p.assetName : (p is ResizeImage && p.imageProvider is AssetImage ? (p.imageProvider as AssetImage).assetName : '');
    expect(name.contains('word_photos'), isFalse, reason: 'random word photo on screen: $name');
    expect(name.contains('word_posters'), isFalse, reason: 'text poster on screen: $name');
    expect(name.contains('nowssb-bag-headphones'), isFalse, reason: 'old white bag image on screen: $name');
  }
  for (final mark in t.widgetList<Image>(find.descendant(of: find.byType(T2StoreMark), matching: find.byType(Image)))) {
    final p = mark.image;
    final name = p is AssetImage ? p.assetName : (p is ResizeImage && p.imageProvider is AssetImage ? (p.imageProvider as AssetImage).assetName : '');
    expect(kTrendV2StoreMark, 'assets/store/nowssb-store-mark.png');
    expect(name, 'assets/store/nowssb-store-mark.png', reason: 'T2StoreMark must render only assets/store/nowssb-store-mark.png');
  }
}

void _noPlatformNames(WidgetTester t) {
  for (final w in t.widgetList<RichText>(find.byType(RichText))) {
    final s = w.text.toPlainText();
    for (final bad in const ['Google Play', 'Apple', 'App Store', 'Play Store']) {
      expect(s.contains(bad), isFalse, reason: 'platform store name on screen: "$s"');
    }
  }
}

/// Page → (hue, builder, the page's own signature section, screenshot name).
final _pages = <String, (TrendHue, Widget Function(), String, String)>{
  'home': (TrendHue.ember, () => const HomeFashion(name: 'Ribon'), 'f2-home-hero', '01_fashion2_home.png'),
  'library': (TrendHue.amber, () => const SoundLibraryScreen(embedded: true), 'f2-library-featured', '03_fashion2_library.png'),
  'store': (TrendHue.emerald, () => const StoreScreen(), 'f2-store-drop', '04_fashion2_store.png'),
  'profile': (TrendHue.platinum, () => const ProfileScreen(), 'f2-profile-header', '05_fashion2_profile.png'),
  'practice': (TrendHue.cobalt, () => const PracticeScreen(), 'f2-practice-deck', '06_fashion2_practice.png'),
};

const _homeSections = [
  'f2-home-status',
  'f2-home-stories',
  'f2-home-hero',
  'f2-home-bento',
  'trend-home-trending',
  'f2-home-store-rail',
  'f2-home-pills',
  'f2-home-spotlight',
  'f2-home-earn',
];

Widget _app(GlobalKey key, double scale, TrendHue hue, Widget page, {int? dockTab}) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: 'DM Sans'),
      builder: (c, child) => FashionTrendingHost(
        child: MediaQuery(
          data: MediaQuery.of(c).copyWith(
            disableAnimations: true,
            textScaler: TextScaler.linear(scale),
          ),
          child: RepaintBoundary(key: key, child: child!),
        ),
      ),
      home: NavScope(
        go: (_) {},
        child: TrendHueScope(
          hue: hue,
          child: dockTab == null
              ? page
              : Stack(
                  children: [
                    page,
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: TrendV2BottomDock(activeTab: dockTab, onSelectTab: (_) {}),
                    ),
                  ],
                ),
        ),
      ),
    );

void main() {
  setUpAll(() async {
    await setUpHomeRender();
    await setUpOfflineGoogleFonts();
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
    final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    m.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (c) async => '/tmp/pp');
    SharedPreferences.setMockInitialValues({'nwsb_terms_hub': '1'});
    // Real bundled words, so Library and Practice show their full layouts.
    await ContentStore.instance.start().timeout(const Duration(seconds: 8), onTimeout: () {});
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
    expect(Settings.instance.zenTrendingActive, isTrue);
    expect(Settings.instance.homeLook, 3);

    await Settings.instance.load();
    expect(Settings.instance.zenStyle, 1);

    await Settings.instance.setFashionHome(false);
    expect(Settings.instance.zenTrendingActive, isFalse);
    await Settings.instance.setFashionHome(true);
    await Settings.instance.setZenStyle(0);
    expect(Settings.instance.zenTrendingActive, isFalse);
  });

  testWidgets('the app background is a still picture, never a film, in Trending', (t) async {
    await t.pumpWidget(const MaterialApp(
      home: Stack(children: [
        Positioned.fill(child: FaintFilm()),
        Positioned.fill(child: AppBackdrop()),
      ]),
    ));
    await _settle(t, 3);
    expect(find.byType(NwsbVideo), findsNothing);
    // Light-mode Trending: a clean white canvas, no picture behind it.
    expect(find.byKey(const ValueKey('trend-v2-backdrop')), findsNWidgets(2));
    expect(find.byKey(const ValueKey('trend-v2-backdrop-image')), findsNothing);

    // Classic keeps its film.
    await Settings.instance.setZenStyle(0);
    await _settle(t, 3);
    expect(find.byKey(const ValueKey('trend-v2-backdrop')), findsNothing);
  });

  for (final size in const [(390.0, 1.0), (360.0, 1.3)]) {
    for (final e in _pages.entries) {
      testWidgets('Trending v2 ${e.key} at ${size.$1.toInt()}@${size.$2}: own layout, still bg, no overflow',
          (t) async {
        final key = GlobalKey();
        t.view.physicalSize = Size(size.$1 * 2.5, 844 * 2.5);
        t.view.devicePixelRatio = 2.5;
        addTearDown(t.view.reset);
        final dockTab = switch (e.key) {
          'home' => 0,
          'library' => 2,
          'store' => 3,
          _ => null,
        };
        await t.pumpWidget(_app(key, size.$2, e.value.$1, e.value.$2(), dockTab: dockTab));
        await _settle(t);
        expect(t.takeException(), isNull);

        // Still backdrop, only wave-accent videos, its own signature section.
        expect(find.byType(TrendV2Backdrop), findsWidgets);
        _onlyWaveVideos(t);
        expect(find.byKey(ValueKey(e.value.$3)), findsOneWidget);
        _noPlatformNames(t);
        if (e.key != 'home') {
          // No copy-paste Trending split cards on the other pages.
          expect(find.byType(TrendCard), findsNothing);
          expect(find.byType(TrendHero), findsNothing);
        }
        if (size.$2 == 1.0) await _shot(t, key, e.value.$4);
        if (size.$2 == 1.3) await _shot(t, key, 'x360_${e.value.$4}');

        final seen = <String>{};
        void collect() {
          for (final k in _homeSections) {
            if (find.byKey(ValueKey(k)).evaluate().isNotEmpty) seen.add(k);
          }
          // Only ever ONE Today's Trending split card.
          expect(find.byType(TrendHero).evaluate().length, lessThanOrEqualTo(1));
        }

        if (e.key == 'home') collect();
        final scrollable = find.byType(Scrollable);
        if (scrollable.evaluate().isNotEmpty) {
          final vertical = find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down);
          final target = vertical.evaluate().isNotEmpty ? vertical.first : scrollable.first;
          for (var i = 0; i < 9; i++) {
            await t.drag(target, const Offset(0, -420), warnIfMissed: false);
            await _settle(t, 4);
            expect(t.takeException(), isNull);
            _onlyWaveVideos(t);
            _noPlatformNames(t);
            if (e.key == 'home') collect();
            if (e.key == 'home' && size.$2 == 1.0 && i == 0) {
              await _shot(t, key, '02_fashion2_home_mid.png');
            }
            if (e.key == 'home' && size.$2 == 1.0 && i == 4) {
              await _shot(t, key, '07_fashion2_home_lower.png');
            }
          }
        }
        if (e.key == 'library' || e.key == 'store') {
          expect(find.byType(T2StoreMark), findsWidgets, reason: '${e.key} should render approved Store bag-with-headphones mark');
        }
        if (e.key == 'home') {
          expect(seen, _homeSections.toSet(), reason: 'every Home section is present');
        }
      });
    }
  }

  testWidgets('Classic style keeps the original home (no Trending v2 sections)', (t) async {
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
    expect(find.byKey(const ValueKey('f2-home-hero')), findsNothing);

    // Switching style live swaps the home without a relaunch.
    await Settings.instance.setZenStyle(1);
    await _settle(t);
    expect(find.byKey(const ValueKey('f2-home-hero')), findsOneWidget);
  });
}
