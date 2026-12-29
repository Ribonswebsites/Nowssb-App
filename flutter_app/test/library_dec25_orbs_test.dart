// Library tab row and background orbs restored from 40963744.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/content.dart';
import 'package:nowssb/screens/ultra/ultra_library.dart';
import 'package:nowssb/widgets/unique_orb.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';

const _shot = String.fromEnvironment('LIBRARY_ORB_SHOT');
final _capKey = GlobalKey();

void main() {
  SharedPreferences.setMockInitialValues({
    'nwsb_terms_hub': '1',
    'nwsb_player_guide_seen': true,
  });

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await setUpHomeRender();
    await setUpOfflineGoogleFonts();
  });

  testWidgets('Library tab uses the 25 Dec still orbs', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);

    await t.runAsync(() => ContentStore.instance
        .start()
        .timeout(const Duration(seconds: 8), onTimeout: () {}));

    await t.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      home: RepaintBoundary(
        key: _capKey,
        child: const UltraLibrary(embedded: true),
      ),
    ));
    for (var i = 0; i < 12; i++) {
      await t.pump(const Duration(milliseconds: 120));
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    }
    await t.runAsync(() async {
      final ctx = t.element(find.byType(UltraLibrary));
      for (final asset in {...libraryDec25Orbs, ...libraryDec25BgOrbs}) {
        await precacheImage(AssetImage(asset), ctx);
      }
    });
    await t.pump();

    expect(find.byType(UniqueOrb), findsNothing);
    expect(find.byKey(const ValueKey('library-bg-orb-silver')), findsOneWidget);
    expect(find.byKey(const ValueKey('library-bg-orb-rose')), findsOneWidget);
    expect(find.byKey(const ValueKey('library-bg-orb-indigo')), findsOneWidget);

    final assets = t
        .widgetList<Image>(find.byType(Image))
        .map((img) => img.image)
        .whereType<AssetImage>()
        .map((img) => img.assetName)
        .toSet();
    expect(assets, containsAll(libraryDec25BgOrbs));
    expect(assets.contains('assets/images/player_home_orb.png'), isFalse);
    expect(assets.any((a) => a.startsWith('assets/orbs/real_')), isFalse);

    final words = ContentStore.instance.library;
    expect(words, isNotEmpty);
    for (var i = 0; i < words.length && i < 6; i++) {
      final row = t.widget<Image>(find.byKey(ValueKey('library-row-orb-$i')));
      expect((row.image as AssetImage).assetName, libraryDec25Orbs[i]);
    }

    if (_shot.isNotEmpty) {
      final ro =
          _capKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await t.runAsync(() async {
        final img = await ro.toImage(pixelRatio: 2);
        final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
        File(_shot)
          ..createSync(recursive: true)
          ..writeAsBytesSync(bytes!.buffer.asUint8List());
      });
    }

    expect(t.takeException(), isNull);
  });
}
