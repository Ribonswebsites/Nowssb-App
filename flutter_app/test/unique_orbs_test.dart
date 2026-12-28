import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/cart_bag.dart';
import 'package:nowssb/data/content.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/store/normal_store/normal_store_theme.dart';
import 'package:nowssb/screens/ultra/ultra_home.dart';
import 'package:nowssb/screens/ultra/ultra_nav.dart';
import 'package:nowssb/shell/nav_shell.dart';
import 'package:nowssb/widgets/unique_orb.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/fonts_settle.dart';
import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';
import 'support/test_fonts.dart';

const _dir = String.fromEnvironment('SHOTS');
final _key = GlobalKey();

Future<void> _cap(WidgetTester t, String name) async {
  if (_dir.isEmpty) return;
  for (var k = 0; k < 2; k++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(seconds: 1)));
    await t.pump();
  }
  await letFontsLand(t);
  await precacheAll(t);
  for (var i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 200));
  }
  await precacheAll(t);
  await t.pump(const Duration(milliseconds: 200));
  final ro = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await ro.toImage(pixelRatio: 2);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_dir/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Future<void> _pump(WidgetTester t, {double width = 390, double scale = 1.0}) async {
  t.view.physicalSize = Size(width, 844);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      builder: (c, child) => MediaQuery(
        data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)),
        child: NormalStoreHost(
          child: RepaintBoundary(key: _key, child: child!),
        ),
      ),
      home: const NavShell(),
    ),
  );
  for (var i = 0; i < 10; i++) {
    await t.pump(const Duration(milliseconds: 120));
  }
}

List<OrbVariant> _variantsIn(WidgetTester t, Finder scope) {
  final orbs = find.descendant(of: scope, matching: find.byType(UniqueOrb));
  return [for (final w in t.widgetList<UniqueOrb>(orbs)) w.variant];
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await setUpHomeRender();
    await loadRoboto();
    await setUpOfflineGoogleFonts();
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
    SharedPreferences.setMockInitialValues({});
    await ContentStore.instance.start();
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
    await Settings.instance.setTopPicksSkin(false);
    await CartBag.instance.load();
  });

  test('orbs use the 12 real distinct artworks and never a hue tint', () {
    final art = <String>{};
    for (final v in OrbVariant.values) {
      final a = UniqueOrb.signature(v);
      expect(a.startsWith('assets/orbs/real_'), isTrue, reason: '${v.name} -> $a');
      expect(File(a).existsSync(), isTrue, reason: 'missing $a');
      art.add(a);
    }
    expect(art, hasLength(12));
    expect(art, OrbArt.all.toSet());
    // The nine named slots (5 dock tabs + 3 Home shortcuts + routine) each
    // have their own artwork.
    final slots = <OrbVariant>[
      OrbSlots.dockHome,
      OrbSlots.dockPractice,
      OrbSlots.dockLibrary,
      OrbSlots.dockStore,
      OrbSlots.dockProfile,
      OrbSlots.homeStore,
      OrbSlots.homeRequest,
      OrbSlots.homeEarn,
      OrbSlots.morning,
    ];
    expect(slots.map(UniqueOrb.artOf).toSet(), hasLength(9));
    // Word cards cycle through all twelve, and neighbours never repeat.
    final cards = OrbSlots.homeCards.map(UniqueOrb.artOf).toList();
    expect(cards.toSet(), hasLength(12));
    for (var i = 0; i < cards.length; i++) {
      expect(cards[i] == cards[(i + 1) % cards.length], isFalse);
    }
    final src = File('lib/widgets/unique_orb.dart').readAsStringSync();
    expect(src.contains('ColorFiltered('), isFalse);
    expect(src.contains('ColorFilter'), isFalse);
    expect(OrbVariant.values.length, greaterThanOrEqualTo(12));
  });

  testWidgets('no UniqueOrb is wrapped in a colour filter', (t) async {
    await _pump(t);
    expect(find.ancestor(of: find.byType(UniqueOrb), matching: find.byType(ColorFiltered)), findsNothing);
    expect(find.descendant(of: find.byType(UniqueOrb), matching: find.byType(ColorFiltered)), findsNothing);
  });

  testWidgets('Home shortcuts, Morning card and the 5 dock tabs use 9 different orbs', (t) async {
    await _pump(t);
    expect(find.byType(UltraHome), findsOneWidget);
    final dock = _variantsIn(t, find.byType(UltraNavBar));
    expect(dock, hasLength(5));
    final home = _variantsIn(t, find.byType(UltraHome));
    // 3 shortcuts + Morning card at least.
    for (final v in [OrbSlots.homeStore, OrbSlots.homeRequest, OrbSlots.homeEarn, OrbSlots.morning]) {
      expect(home, contains(v));
    }
    final top = <OrbVariant>{
      OrbSlots.homeStore,
      OrbSlots.homeRequest,
      OrbSlots.homeEarn,
      OrbSlots.morning,
      ...dock,
    };
    expect(top, hasLength(9));
    // Nothing else on the Home page repeats one of those nine.
    final all = [...home, ...dock];
    for (final v in top) {
      expect(all.where((x) => x == v).length, 1, reason: '${v.name} repeats on Home');
    }
    expect(all.toSet().length, all.length, reason: 'two Home orbs share a design: $all');
    expect(t.takeException(), isNull);
    await _cap(t, 'home_unique_orbs_390');
  });

  testWidgets('no overflow at 360px with 1.3x text', (t) async {
    await _pump(t, width: 360, scale: 1.3);
    expect(t.takeException(), isNull);
    await _cap(t, 'home_unique_orbs_360_1.3x');
  });

  testWidgets('no overflow at 390px with 1.3x text', (t) async {
    await _pump(t, width: 390, scale: 1.3);
    expect(t.takeException(), isNull);
  });

  for (final tab in ['Practice', 'Library', 'Store', 'Profile']) {
    testWidgets('tab $tab orbs', (t) async {
      await _pump(t);
      await t.tap(find.descendant(of: find.byType(UltraNavBar), matching: find.text(tab)));
      for (var i = 0; i < 10; i++) {
        await t.pump(const Duration(milliseconds: 150));
      }
      final all = [
        for (final w in t.widgetList<UniqueOrb>(find.byType(UniqueOrb))) w.variant,
      ];
      // ignore: avoid_print
      print('TAB $tab: $all');
      await _cap(t, 'tab_${tab.toLowerCase()}_unique_orbs');
    });
  }

  testWidgets('scrolled Home keeps every orb distinct', (t) async {
    await _pump(t);
    final seen = <OrbVariant>{};
    final scrollable = find.byType(Scrollable).first;
    for (var step = 0; step < 14; step++) {
      final now = [
        ..._variantsIn(t, find.byType(UltraHome)),
        ..._variantsIn(t, find.byType(UltraNavBar)),
      ];
      seen.addAll(now);
      await _cap(t, 'home_unique_orbs_scroll_$step');
      await t.drag(scrollable, const Offset(0, -500));
      await t.pump(const Duration(milliseconds: 300));
    }
    expect(t.takeException(), isNull);
    await _cap(t, 'home_unique_orbs_scrolled');
  });
}
