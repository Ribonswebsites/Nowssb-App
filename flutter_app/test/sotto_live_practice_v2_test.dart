import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nowssb/features/stage_practice/stage_mic.dart';
import 'package:nowssb/screens/sotto/sotto_live_practice.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/offline_google_fonts.dart';

class _FakeLiveMic implements StageMic {
  bool permitted = true;
  int starts = 0;
  int cancels = 0;
  void Function(double dbfs)? _onLevel;

  void emit(double dbfs) => _onLevel?.call(dbfs);

  @override
  Future<bool> hasPermission() async => permitted;

  @override
  Future<void> start(String name, void Function(double dbfs) level) async {
    starts++;
    _onLevel = level;
  }

  @override
  Future<Uint8List?> stop() async {
    _onLevel = null;
    return null;
  }

  @override
  Future<void> cancel() async {
    cancels++;
    _onLevel = null;
  }

  @override
  String? get lastPath => null;

  @override
  Future<void> prepare() async {}

  @override
  void dispose() {}
}

Future<void> _loadFonts() async {
  final gf = File('test/fonts/DMSans.ttf');
  if (gf.existsSync()) {
    final bytes = ByteData.sublistView(gf.readAsBytesSync());
    await (FontLoader('DM Sans')..addFont(Future.value(bytes))).load();
    await (FontLoader('DMSans')..addFont(Future.value(bytes))).load();
  }
  const mi =
      '/home/box/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf';
  if (File(mi).existsSync()) {
    await (FontLoader('MaterialIcons')
          ..addFont(Future.value(ByteData.sublistView(File(mi).readAsBytesSync()))))
        .load();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  FakeVideoPlatform();
  SharedPreferences.setMockInitialValues({});
  GoogleFonts.config.allowRuntimeFetching = false;
  setUpAll(() async {
    await setUpOfflineGoogleFonts();
    await _loadFonts();
  });

  testWidgets('SottoLivePracticeScreen: real mic telemetry, zero fake numbers, stop/back & PNG preview', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final mic = _FakeLiveMic();
    var backed = false;
    final shotKey = GlobalKey();

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData.dark().copyWith(textTheme: ThemeData.dark().textTheme.apply(fontFamily: 'DM Sans')),
        home: RepaintBoundary(
          key: shotKey,
          child: SottoLivePracticeScreen(
            wordTitle: 'Ananda',
            stageLabel: 'Stage 1',
            mic: mic,
            onBack: () => backed = true,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    // Idle state must NEVER display hardcoded fake 78 or 62 dB values.
    expect(find.bySemanticsLabel('--'), findsOneWidget);
    expect(find.bySemanticsLabel('78'), findsNothing);
    expect(find.bySemanticsLabel('62'), findsNothing);
    expect(tester.takeException(), isNull);

    // Tap the orb to start real mic listening.
    await tester.tap(find.byKey(const ValueKey('sotto-live-orb')));
    await tester.pump(const Duration(milliseconds: 150));
    expect(mic.starts, 1);

    // Feed real mic amplitude frames (-24 dBFS -> 72 dB SPL) and advance 2s.
    mic.emit(-24.0);
    await tester.pump(const Duration(seconds: 2));
    mic.emit(-22.0);
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.bySemanticsLabel('74'), findsOneWidget);
    expect(find.bySemanticsLabel('0:02'), findsOneWidget);
    expect(find.text('Stop'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Precache orb still asset and capture active listening screenshot at 390x844 (2x DPR).
    await tester.runAsync(() async {
      await precacheImage(const AssetImage(kSottoListeningOrbStillAsset), shotKey.currentContext!);
    });
    await tester.pump();
    await tester.runAsync(() async {
      final boundary = shotKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final img = await boundary.toImage(pixelRatio: 2.0);
      final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
      const outDir = '/workspace/player-listen-v2';
      Directory(outDir).createSync(recursive: true);
      File('$outDir/built-player-listening.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });

    // Tap Stop pill -> stops mic cleanly.
    await tester.tap(find.byKey(const ValueKey('sotto-live-pause-pill')));
    await tester.pump(const Duration(milliseconds: 150));
    expect(mic.cancels, greaterThanOrEqualTo(1));
    expect(find.text('Stop'), findsNothing);

    // Back button invokes onBack cleanly.
    await tester.tap(find.byKey(const ValueKey('sotto-live-back')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(backed, isTrue);
  });

  for (final cfg in [
    (const Size(360, 780), 1.0, '360x780'),
    (const Size(360, 780), 1.3, '360x780@1.3x'),
    (const Size(390, 844), 1.0, '390x844'),
    (const Size(1024, 768), 1.0, '1024x768 tablet'),
  ]) {
    testWidgets('SottoLivePracticeScreen zero overflow at ${cfg.$3}', (tester) async {
      tester.view.physicalSize = cfg.$1;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final mic = _FakeLiveMic();
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          home: MediaQuery(
            data: MediaQueryData(size: cfg.$1, textScaler: TextScaler.linear(cfg.$2)),
            child: SottoLivePracticeScreen(
              wordTitle: 'Ananda',
              stageLabel: 'Stage 1',
              deva: 'आनन्द',
              mic: mic,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.takeException(), isNull, reason: 'overflow at ${cfg.$3}');
    });
  }
}
