// Listening & Speaking visuals (DhDj3aHDZyu): the ear with our NowssB mark
// and the mouth with sound waves, added to the Practice sheet.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/widgets/listen_speak_visuals.dart';

import 'support/shot_dir.dart';
import 'support/test_fonts.dart';

final _shotKey = GlobalKey();

Future<void> _save(WidgetTester t, String name) async {
  final dir = Platform.environment['NWSB_SHOTS'];
  if (dir == null) return;
  await t.runAsync(() async {
    final b = _shotKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final img = await b.toImage(pixelRatio: 2);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    Directory(dir).createSync(recursive: true);
    File('$dir/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Widget _host(ListenSpeakMode mode, {double textScale = 1}) {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    home: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: RepaintBoundary(
          key: _shotKey,
          child: Scaffold(
            backgroundColor: const Color(0xFF1A1A1E),
            body: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 40),
                    ListenSpeakVisualCard(
                      mode: mode,
                      height: 300,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  setUpAll(() async {
    await loadTestFont('Roboto', [sdkMaterialFonts == null ? null : '$sdkMaterialFonts/Roboto-Regular.ttf']);
  });

  test('the ear artwork with our NowssB mark is bundled', () {
    expect(File(kListenSpeakEarAsset).existsSync(), isTrue);
    expect(File(kListenSpeakMouthAsset).existsSync(), isTrue);
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('assets/player/'));
  });

  test('the Practice sheet keeps its orb and adds the Listening & Speaking card',
      () {
    final src = File('lib/screens/practice_overlay.dart').readAsStringSync();
    expect(src, contains('ListenSpeakVisualCard('));
    expect(src, contains('_OrbFilm'));
    expect(src, contains("ValueKey('practice-live-orb')"));
  });

  const sizes = [
    Size(360, 780),
    Size(390, 844),
    Size(1024, 768),
  ];

  for (final size in sizes) {
    for (final scale in [1.0, 1.3]) {
      for (final mode in ListenSpeakMode.values) {
        testWidgets('${mode.name} visual fits ${size.width.toInt()}x${size.height.toInt()} @${scale}x',
            (t) async {
          t.view.physicalSize = size;
          t.view.devicePixelRatio = 1;
          addTearDown(t.view.reset);
          await t.pumpWidget(_host(mode, textScale: scale));
          await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
          await t.pump(const Duration(milliseconds: 400));
          expect(t.takeException(), isNull);
          final listening = mode == ListenSpeakMode.listening;
          expect(find.byKey(ValueKey('listen-speak-${listening ? 'ear' : 'mouth'}')), findsOneWidget);
          expect(find.text(listening ? 'Listening' : 'Speaking'), findsOneWidget);
          final imgs = t.widgetList<Image>(find.byType(Image)).toList();
          final names = imgs.map((i) => (i.image as AssetImage).assetName).toList();
          expect(names, contains(listening ? kListenSpeakEarAsset : kListenSpeakMouthAsset));
          if (size == const Size(390, 844) && scale == 1.0) {
            await _save(t, listening ? 'built-listening' : 'built-speaking');
          }
        });
      }
    }
  }

  testWidgets('card crossfades from Listening to Speaking', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(_host(ListenSpeakMode.listening));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Listening'), findsOneWidget);
    await t.pumpWidget(_host(ListenSpeakMode.speaking));
    await t.pump(const Duration(milliseconds: 600));
    expect(find.text('Speaking'), findsOneWidget);
    expect(find.byKey(const ValueKey('listen-speak-ear')), findsNothing);
    expect(t.takeException(), isNull);
  });
}

