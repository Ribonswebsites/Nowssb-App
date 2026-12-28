import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:nowssb/data/app_haptics.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/screens/player_settings.dart';
import 'package:nowssb/screens/player_settings_view.dart';
import 'package:nowssb/screens/player_suite.dart';
import 'package:nowssb/screens/sotto/sotto_kit.dart';

Widget _wrap(Widget child, {double textScale = 1.0}) {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData.dark(useMaterial3: true).copyWith(
      scaffoldBackgroundColor: kSottoBg,
    ),
    builder: (context, w) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: TextScaler.linear(textScale),
      ),
      child: w!,
    ),
    home: child,
  );
}

Future<void> _loadPreviewFonts() async {
  final fontDirs = <String>[
    '/home/box/flutter/bin/cache/artifacts/material_fonts',
    '/workspace/flutter/bin/cache/artifacts/material_fonts',
  ];
  String? dir;
  for (final d in fontDirs) {
    if (Directory(d).existsSync()) {
      dir = d;
      break;
    }
  }
  if (dir == null) return;
  Future<void> loadFamily(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final f in files) {
      final file = File('$dir/$f');
      if (file.existsSync()) {
        final bytes = file.readAsBytesSync();
        loader.addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
      }
    }
    await loader.load();
  }
  await loadFamily('Roboto', ['Roboto-Regular.ttf', 'Roboto-Medium.ttf', 'Roboto-Bold.ttf']);
  await loadFamily('MaterialIcons', ['MaterialIcons-Regular.otf']);
}

Future<void> _capturePng(WidgetTester tester, String outPath) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(const ValueKey('capture-root')),
  );
  final image = await boundary.toImage(pixelRatio: 2.0);
  final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
  final bytes = byteData!.buffer.asUint8List();
  final file = File(outPath);
  file.parent.createSync(recursive: true);
  file.writeAsBytesSync(bytes);
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.setSpeed(1.0);
    await Settings.instance.setVoiceBoost(0);
    await Settings.instance.setStageMusic(true);
    await Settings.instance.setPlayerCaptions(true);
  });

  testWidgets('PlayerSettingsView renders dot-for-dot preview at 390x844', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    if ((Platform.environment['PLAYER_SETTINGS_PREVIEW_PATH'] ?? '').isNotEmpty) {
      await tester.runAsync(_loadPreviewFonts);
    }
    await Settings.instance.setVoiceBoost(6);
    await Settings.instance.setSpeed(1.25);

    await tester.pumpWidget(_wrap(
      RepaintBoundary(
        key: const ValueKey('capture-root'),
        child: Scaffold(
          backgroundColor: kSottoBg,
          body: Stack(
            children: [
              Positioned.fill(
                child: PlayerSettingsView(
                  loop: true,
                  onLoop: (_) {},
                  shuffle: false,
                  onShuffle: (_) {},
                  onOpenStages: () {},
                  stageLabel: 'Stage 1',
                  bottomInset: kPlayerSuiteDockSpace,
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: PlayerSuiteDock(active: 3, onSelect: (_) {}),
              ),
            ],
          ),
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byKey(const ValueKey('player-suite-settings')), findsOneWidget);
    expect(tester.takeException(), isNull);

    final outPath = Platform.environment['PLAYER_SETTINGS_PREVIEW_PATH'];
    if (outPath != null && outPath.isNotEmpty) {
      await tester.runAsync(() => _capturePng(tester, outPath));
    }

    await Settings.instance.setVoiceBoost(0);
    await Settings.instance.setSpeed(1.0);
  });

  testWidgets('PlayerSettingsView wires and persists every real setting', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    var loop = false;
    var shuffle = false;
    var stagesOpened = 0;

    await tester.pumpWidget(_wrap(
      StatefulBuilder(
        builder: (context, setState) => Scaffold(
          backgroundColor: kSottoBg,
          body: PlayerSettingsView(
            loop: loop,
            onLoop: (v) => setState(() => loop = v),
            shuffle: shuffle,
            onShuffle: (v) => setState(() => shuffle = v),
            onOpenStages: () => stagesOpened++,
            stageLabel: 'Stage 2',
            bottomInset: kPlayerSuiteDockSpace,
          ),
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 250));

    // 1. Voice pace ticks
    await tester.tap(find.byKey(const ValueKey('player-suite-speed-1.25')));
    await tester.pump(const Duration(milliseconds: 250));
    expect(Settings.instance.speed, 1.25);

    await tester.tap(find.byKey(const ValueKey('player-suite-speed-0.75')));
    await tester.pump(const Duration(milliseconds: 250));
    expect(Settings.instance.speed, 0.75);

    // 2. Voice boost rose squircle card cycles 0 -> 6 -> 12 -> 0
    await tester.tap(find.byKey(const ValueKey('player-suite-boost-card')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(Settings.instance.voiceBoost, 6);

    await tester.tap(find.byKey(const ValueKey('player-suite-boost-card')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(Settings.instance.voiceBoost, 12);

    // 3. Stage card's Choose stage button
    await tester.ensureVisible(find.byKey(const ValueKey('player-suite-stage')));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byKey(const ValueKey('player-suite-stage')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(stagesOpened, 1);

    // 4. Repeat, Shuffle, Stage music in Amber Horizon card
    await tester.ensureVisible(find.byKey(const ValueKey('player-suite-repeat')));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byKey(const ValueKey('player-suite-repeat')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(loop, isTrue);

    await tester.tap(find.byKey(const ValueKey('player-suite-shuffle')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(shuffle, isTrue);

    await tester.ensureVisible(find.byKey(const ValueKey('player-suite-stage-music')));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byKey(const ValueKey('player-suite-stage-music')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(Settings.instance.stageMusic, isFalse);

    // 5. Voice boost direct segmented pills
    await tester.ensureVisible(find.byKey(const ValueKey('player-suite-boost-0')));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.byKey(const ValueKey('player-suite-boost-0')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(Settings.instance.voiceBoost, 0);

    // 6. Haptics & Captions
    await tester.ensureVisible(find.byKey(const ValueKey('player-suite-haptics')));
    await tester.pump(const Duration(milliseconds: 100));
    final initialHaptics = AppHaptics.soundOn;
    await tester.tap(find.byKey(const ValueKey('player-suite-haptics')));
    await tester.pump(const Duration(milliseconds: 150));
    expect(AppHaptics.soundOn, !initialHaptics);

    await tester.ensureVisible(find.byKey(const ValueKey('player-suite-captions')));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byKey(const ValueKey('player-suite-captions')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(Settings.instance.playerCaptions, isFalse);

    // 7. Sleep timer / More opens full PlayerSettingsScreen
    await tester.ensureVisible(find.byKey(const ValueKey('player-suite-more')));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byKey(const ValueKey('player-suite-more')));
    await tester.pumpAndSettle();
    expect(find.byType(PlayerSettingsScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final spec in const <(String, Size, double)>[
    ('360x780 @1.0x', Size(360, 780), 1.0),
    ('360x780 @1.3x', Size(360, 780), 1.3),
    ('390x844 @1.0x', Size(390, 844), 1.0),
    ('1024x768 tablet @1.0x', Size(1024, 768), 1.0),
  ]) {
    testWidgets('Zero overflow at ${spec.$1}', (tester) async {
      tester.view.physicalSize = spec.$2;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_wrap(
        Scaffold(
          backgroundColor: kSottoBg,
          body: Stack(
            children: [
              Positioned.fill(
                child: PlayerSettingsView(
                  loop: true,
                  onLoop: (_) {},
                  shuffle: false,
                  onShuffle: (_) {},
                  onOpenStages: () {},
                  stageLabel: 'Stage 1',
                  bottomInset: kPlayerSuiteDockSpace,
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: PlayerSuiteDock(active: 3, onSelect: (_) {}),
              ),
            ],
          ),
        ),
        textScale: spec.$3,
      ));
      await tester.pump(const Duration(milliseconds: 250));
      expect(tester.takeException(), isNull);

      // Scroll all the way to the bottom and verify zero overflow and bottom clearance.
      await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -600));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.byKey(const ValueKey('player-suite-more')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
