// Iconly-style outline swap (Ribon, Dec 23: Instagram DgFmNWaitX9 slide 2,
// "the Earn one remains everything else each emojis changed it").
//
// * every assets/ui_svgs/*.svg parses and matches the bundled copy;
// * Material Icon(...) calls paint the Iconly outline (find.byIcon still works);
// * Earn's own SVGs are byte-for-byte unchanged;
// * no pictographic emoji is used as a UI icon in the user app;
// * key screens render at 360 wide x 1.3 text with no overflow.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/cart_bag.dart';
import 'package:nowssb/data/content.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/app_settings.dart';
import 'package:nowssb/screens/store/normal_store/normal_store_theme.dart';
import 'package:nowssb/shell/nav_shell.dart';
import 'package:nowssb/widgets/glass_sidebar.dart';
import 'package:nowssb/widgets/nowssb_icon.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/fonts_settle.dart';
import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';
import 'support/shot_dir.dart';
import 'support/test_fonts.dart';

const _earnSvgs = <String, int>{
  'badge_1_assistant_officer.svg': 0x22fe9c87,
  'badge_2_officer.svg': 0xbf926faa,
  'badge_3_executive_officer_1.svg': 0x8e5c75f5,
  'badge_4_executive_officer_2.svg': 0x3a6c3580,
  'badge_5_diamond_1.svg': 0x51ed1d88,
  'badge_6_diamond_2.svg': 0xd2456746,
  'coins_minimal.svg': 0x0790ee0f,
  'tier_1_assistant_officer.svg': 0x480f6ce0,
  'tier_2_officer.svg': 0x4d8e2eb5,
  'tier_3_executive_officer_1.svg': 0x1f99ce0c,
  'tier_4_executive_officer_2.svg': 0xc5dfe3b1,
  'tier_5_diamond_1.svg': 0xb1b647fe,
  'tier_6_diamond_2.svg': 0x5afbdeed,
};

int _fnv(List<int> bytes) {
  var h = 0x811c9dc5;
  for (final b in bytes) {
    h = ((h ^ b) * 0x01000193) & 0xffffffff;
  }
  return h;
}

final _key = GlobalKey();

Future<void> _settle(WidgetTester t, [int n = 8]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 120));
  }
}

Future<void> _shot(WidgetTester t, String name) async {
  for (var k = 0; k < 3; k++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 400)));
    await t.pump();
  }
  await letFontsLand(t);
  await precacheAll(t);
  await _settle(t, 3);
  final ro = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await ro.toImage(pixelRatio: 2);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File('${shotDir('icons_ig_dgfmn')}/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Future<void> _phone(WidgetTester t, Widget home,
    {double width = 360, double height = 780, double scale = 1.3}) async {
  t.view.physicalSize = Size(width, height);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    builder: (c, child) => MediaQuery(
      data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)),
      child: NormalStoreHost(child: RepaintBoundary(key: _key, child: child!)),
    ),
    home: home,
  ));
  await _settle(t);
}

int _outlines(WidgetTester t) => t
    .widgetList<IconlyIcon>(find.byType(IconlyIcon))
    .where((w) => nowssbIconNameFor(w.icon) != null)
    .length;

void main() {
  group('outline set', () {
    test('every assets/ui_svgs/*.svg is registered, parses and matches', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final files = Directory('assets/ui_svgs')
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.svg'))
          .toList();
      expect(files.length, greaterThanOrEqualTo(120));
      expect(File('pubspec.yaml').readAsStringSync(), contains('- assets/ui_svgs/'));
      final names = <String>{};
      for (final f in files) {
        final name = f.uri.pathSegments.last.replaceAll('.svg', '');
        names.add(name);
        final src = f.readAsStringSync();
        expect(kNowssbIconSvgs[name], src.trimRight(), reason: '$name out of sync');
        expect(src, contains('viewBox="0 0 24 24"'));
        expect(src, contains('stroke="currentColor"'));
        expect(src, contains('stroke-linecap="round"'));
        expect(src, contains('stroke-linejoin="round"'));
        expect(src, isNot(contains('#')), reason: '$name must stay tintable');
        final info = await vg.loadPicture(SvgStringLoader(src), null);
        expect(info.size, const Size(24, 24), reason: name);
        info.picture.dispose();
      }
      expect(names, kNowssbIconSvgs.keys.toSet());
    });

    test('Earn SVGs are untouched', () {
      final dir = Directory('assets/earn_svgs');
      final got = <String, int>{
        for (final f in dir.listSync().whereType<File>())
          f.uri.pathSegments.last: _fnv(f.readAsBytesSync()),
      };
      expect(got, _earnSvgs);
    });

    test('no pictographic emoji is used as a UI icon in the user app', () {
      final emoji = RegExp(
          '[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}\u{2B50}\u{2B55}]',
          unicode: true);
      final bad = <String>[];
      for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
        final p = f.path.replaceAll(r'\\', '/');
        if (!p.endsWith('.dart')) continue;
        if (p.contains('lib/admin/') || RegExp(r'(^|/|_)earn').hasMatch(p)) continue;
        if (p.contains('countr')) continue; // real country flags are data
        var n = 0;
        for (final line in f.readAsLinesSync()) {
          n++;
          final s = line.trimLeft();
          if (s.startsWith('//') || s.startsWith('*')) continue;
          if (emoji.hasMatch(line)) bad.add('$p:$n  ${s.length > 80 ? s.substring(0, 80) : s}');
        }
      }
      expect(bad, isEmpty);
    });

    test('Material icons map onto the outline set', () {
      for (final (icon, name) in [
        (Icons.home_rounded, 'home'),
        (Icons.search, 'search'),
        (Icons.shopping_bag_outlined, 'bag'),
        (Icons.favorite_border, 'heart'),
        (Icons.favorite, 'heart_bold'),
        (Icons.notifications_none_rounded, 'bell'),
        (Icons.settings_outlined, 'settings'),
        (Icons.play_arrow_rounded, 'play_bold'),
        (Icons.local_fire_department_rounded, 'fire'),
        (Icons.auto_awesome, 'sparkle'),
        (Icons.dark_mode_outlined, 'moon'),
        (Icons.self_improvement, 'meditate'),
        (Icons.chevron_right_rounded, 'chevron_right'),
      ]) {
        expect(nowssbIconNameFor(icon), name, reason: '$icon');
      }
    });
  });

  testWidgets('IconlyIcon paints the outline and keeps the Icon API', (t) async {
    await t.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: IconTheme(
          data: IconThemeData(color: Color(0xFF111111), size: 20),
          child: Row(children: [
            IconlyIcon(Icons.home_rounded),
            IconlyIcon(Icons.circle, size: 8),
            NowssbIcon('sparkle', size: 18),
          ]),
        ),
      ),
    ));
    expect(find.byIcon(Icons.home_rounded), findsOneWidget);
    expect(find.byType(SvgPicture), findsNWidgets(2));
    final svg = t.widget<SvgPicture>(find.byType(SvgPicture).first);
    expect(svg.width, 20);
    expect(t.takeException(), isNull);
  });

  group('screens at 360 x 1.3', () {
    setUpAll(() async {
      TestWidgetsFlutterBinding.ensureInitialized();
      await setUpHomeRender();
      await loadRoboto();
      await setUpOfflineGoogleFonts();
      FakeVideoPlatform();
      VideoPool.debugDeadlines = false;
      SharedPreferences.setMockInitialValues({});
      await ContentStore.instance.start();
      final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      m.setMockMethodCallHandler(const MethodChannel('flutter_tts'), (c) async => 1);
    });

    setUp(() async {
      SharedPreferences.setMockInitialValues({
        'nwsb_terms_word': '1',
        'nwsb_terms_meaning': '1',
        'nwsb_terms_hub': '1',
        'nwsb_terms_ebooks': '1',
        'nwsb_terms_subscription': '1',
      });
      await Settings.instance.load();
      await Settings.instance.setHomeLook(1);
      await CartBag.instance.load();
      await GlassSidebarPrefs.instance.load();
      await GlassSidebarPrefs.instance.setNight(false);
      await GlassSidebarPrefs.instance.setCollapsed(false);
    });

    testWidgets('Settings: outline icons, no overflow', (t) async {
      await _phone(t, const AppSettingsScreen());
      expect(_outlines(t), greaterThan(3));
      expect(t.takeException(), isNull);
      await _shot(t, '01_settings_360_1_3x');
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 6));
    });

    testWidgets('App shell: home, sidebar and each tab use the outline set',
        (t) async {
      await _phone(t, const NavShell());
      expect(t.takeException(), isNull);
      await _shot(t, '02_home_360_1_3x');
      final ctx = t.element(find.byType(NavShell));
      showGlassSidebar(ctx, goTab: (i) => NavScope.goTo(ctx, i));
      await _settle(t);
      expect(_outlines(t), greaterThan(8));
      expect(t.takeException(), isNull);
      await _shot(t, '03_sidebar_360_1_3x');
      await t.binding.handlePopRoute();
      await _settle(t);
      for (final (i, name) in [
        (1, '04_tab1_360_1_3x'),
        (2, '05_tab2_360_1_3x'),
        (3, '06_tab3_360_1_3x'),
        (4, '07_tab4_360_1_3x'),
      ]) {
        NavScope.goTo(t.element(find.byType(NavShell)), i);
        await _settle(t);
        expect(t.takeException(), isNull, reason: name);
        await _shot(t, name);
      }
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 6));
    });
  });
}
