// Liquid-glass orb shots for Meaning Store and Sound Library.
// flutter test test/liquid_glass_orbs_shots_test.dart --dart-define=LGO_SHOTS=/out
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/content.dart';
import 'package:nowssb/screens/sound_library.dart';
import 'package:nowssb/screens/store/meaning_store.dart';
import 'package:nowssb/widgets/liquid_glass_orb.dart';
import 'package:nowssb/widgets/top_picks_3d_pages.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';
import 'support/test_fonts.dart';

const _out = String.fromEnvironment('LGO_SHOTS');
final _capKey = GlobalKey();

void main() {
  SharedPreferences.setMockInitialValues(
      {'nwsb_terms_hub': '1', 'nwsb_player_guide_seen': true});
  setUpAll(() async {
    await setUpHomeRender();
    await loadRoboto();
    await setUpOfflineGoogleFonts();
  });

  Future<void> snap(WidgetTester t, String name) async {
    if (_out.isEmpty) return;
    final ro = _capKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    await t.runAsync(() async {
      final img = await ro.toImage(pixelRatio: 2);
      final b = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$_out/$name.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(b!.buffer.asUint8List());
    });
  }

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 120));
      await t.runAsync(() => Future.delayed(const Duration(milliseconds: 30)));
    }
    await t.pump(const Duration(milliseconds: 200));
  }

  Widget app(Widget home, double scale) => MaterialApp(
        debugShowCheckedModeBanner: false,
        builder: (c, ch) => MediaQuery(
          data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)),
          child: RepaintBoundary(key: _capKey, child: ch ?? const SizedBox()),
        ),
        home: home,
      );

  for (final spec in const [
    (name: '390', w: 390.0, h: 844.0, scale: 1.0),
    (name: '360', w: 360.0, h: 780.0, scale: 1.0),
    (name: '360x1.3', w: 360.0, h: 780.0, scale: 1.3),
  ]) {
    testWidgets('Meaning Store liquid orbs at ${spec.name}', (t) async {
      t.view.physicalSize = Size(spec.w, spec.h);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.runAsync(() => ContentStore.instance
          .start()
          .timeout(const Duration(seconds: 5), onTimeout: () {}));
      await t.pumpWidget(app(const MeaningStoreScreen(), spec.scale));
      await settle(t);
      expect(t.takeException(), isNull);
      expect(find.byKey(const ValueKey('meaning-store-liquid-page')), findsOneWidget);
      expect(find.byKey(const ValueKey('meaning-store-hero-orb')), findsOneWidget);
      final orbs = t.widgetList<LiquidGlassOrb>(find.byType(LiquidGlassOrb)).toList();
      expect(orbs.length, greaterThan(2));
      for (final o in orbs) {
        expect(o.look.still, startsWith('assets/orbs/liquid_'));
      }
      // Neighbouring card orbs differ.
      final cards = orbs.where((o) => o.key.toString().contains('meaning-store-orb-')).toList();
      for (var i = 1; i < cards.length; i++) {
        expect(cards[i].look.name, isNot(cards[i - 1].look.name));
      }
      // No plant assets and no sage green on the Meaning Store.
      final imgs = t.widgetList<Image>(find.byType(Image)).map((i) => i.image).whereType<AssetImage>();
      expect(imgs.any((a) => a.assetName.contains('top_picks_3d')), isFalse);
      final sage = t.widgetList<Container>(find.byType(Container)).any((c) {
        final d = c.decoration;
        return d is BoxDecoration && d.color == TopPicks3dPalette.sage;
      });
      expect(sage, isFalse);
      await snap(t, 'meaning-store-${spec.name}');

      // Open the first card -> detail page keeps the liquid orb and non-green canvas.
      final card = find.byWidgetPredicate((w) =>
          w.key is ValueKey<String> &&
          (w.key! as ValueKey<String>).value.startsWith('top-picks-3d-card-'));
      if (card.evaluate().isNotEmpty) {
        await t.tap(card.first, warnIfMissed: false);
        await settle(t);
        expect(t.takeException(), isNull);
        final detail = find.byKey(const ValueKey('meaning-store-liquid-detail'));
        if (detail.evaluate().isNotEmpty) {
          final sc = t.widget<Scaffold>(detail);
          expect(sc.backgroundColor, isNot(TopPicks3dPalette.sage));
          await snap(t, 'meaning-store-detail-${spec.name}');
        }
      }
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('Sound Library liquid background orbs at ${spec.name}', (t) async {
      t.view.physicalSize = Size(spec.w, spec.h);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.runAsync(() => ContentStore.instance
          .start()
          .timeout(const Duration(seconds: 5), onTimeout: () {}));
      await t.pumpWidget(app(const SoundLibraryScreen(embedded: true), spec.scale));
      await settle(t);
      expect(t.takeException(), isNull);
      expect(find.byKey(const ValueKey('library-bg-orb-silver')), findsOneWidget);
      expect(find.byKey(const ValueKey('library-bg-orb-rose')), findsOneWidget);
      expect(find.byKey(const ValueKey('library-bg-orb-indigo')), findsOneWidget);
      final imgs = t.widgetList<Image>(find.byType(Image)).map((i) => i.image).whereType<AssetImage>();
      // Row thumbnails keep their own orbs; only the background changed.
      await snap(t, 'sound-library-${spec.name}');
      await t.pumpWidget(const SizedBox());
    });
  }

  testWidgets('Meaning Store items cycle four distinct orb stills', (t) async {
    final items = buildMeaningStore3dItems();
    expect(items, isNotEmpty);
    for (var i = 0; i < items.length; i++) {
      expect(items[i].assetPath, liquidGlassOrbAt(i).still);
    }
  });
}
