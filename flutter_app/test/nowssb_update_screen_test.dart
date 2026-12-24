import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/app_update.dart';
import 'package:nowssb/widgets/nowssb_update_screen.dart';

import 'support/fonts_settle.dart';
import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';
import 'support/test_fonts.dart';

const _shotsDir = String.fromEnvironment('SHOTS');
final _capKey = GlobalKey();

class _FakeUpdateSource extends ChangeNotifier implements NwsbUpdateSource {
  NwsbUpdatePhase _phase = NwsbUpdatePhase.idle;
  double? _progress;
  int _received = 0;
  int _total = 0;
  String _message = '';
  String _notes = '';
  bool _required = false;

  final int _build = 1563;

  int downloadCalls = 0;
  int installCalls = 0;

  @override
  NwsbUpdatePhase get phase => _phase;

  @override
  double? get progress => _progress;

  @override
  int get received => _received;

  @override
  int get total => _total;

  @override
  String get sizeLabel {
    String mb(int bytes) =>
        '${(bytes / (1024 * 1024)).toStringAsFixed(bytes >= 100 * 1024 * 1024 ? 0 : 1)} MB';
    return _total > 0 ? '${mb(_received)} of ${mb(_total)}' : mb(_received);
  }

  @override
  String get message => _message;

  @override
  String get notes => _notes;

  @override
  bool get requiredUpdate => _required;

  @override
  int? get build => _build;

  @override
  bool get busy =>
      _phase == NwsbUpdatePhase.downloading ||
      _phase == NwsbUpdatePhase.retrying ||
      _phase == NwsbUpdatePhase.verifying;

  set notes(String value) {
    _notes = value;
    notifyListeners();
  }

  set requiredUpdate(bool value) {
    _required = value;
    notifyListeners();
  }

  void setDownloading({
    required double progress,
    required int receivedBytes,
    required int totalBytes,
  }) {
    _phase = NwsbUpdatePhase.downloading;
    _progress = progress;
    _received = receivedBytes;
    _total = totalBytes;
    _message = '';
    notifyListeners();
  }

  void setInstalling() {
    _phase = NwsbUpdatePhase.installing;
    _progress = 1.0;
    _message = 'Opening installer…';
    notifyListeners();
  }

  void setReady([String msg = '']) {
    _phase = NwsbUpdatePhase.ready;
    _progress = 1.0;
    _message = msg;
    notifyListeners();
  }

  void setFailed([String msg = 'Connection dropped. Tap Try again to resume.']) {
    _phase = NwsbUpdatePhase.failed;
    _message = msg;
    notifyListeners();
  }

  @override
  void startDownload() {
    downloadCalls++;
    setDownloading(
      progress: 0.0,
      receivedBytes: 0,
      totalBytes: 48 * 1024 * 1024,
    );
  }

  @override
  void startInstall() {
    installCalls++;
    setInstalling();
  }
}

Future<void> _capture(WidgetTester t, String filename) async {
  if (_shotsDir.isEmpty) return;
  for (var k = 0; k < 2; k++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await t.pump();
  }
  await letFontsLand(t);
  await precacheAll(t);
  for (var i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 120));
  }
  final ro = _capKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await ro.toImage(pixelRatio: 2.0);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_shotsDir/$filename')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Future<void> _pumpScreen(
  WidgetTester t,
  _FakeUpdateSource source, {
  double width = 390,
  double height = 844,
  bool? requiredUpdate,
  VoidCallback? onDismiss,
}) async {
  t.view.physicalSize = Size(width, height);
  t.view.devicePixelRatio = 1.0;
  addTearDown(t.view.reset);

  await t.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      builder: (c, child) => RepaintBoundary(key: _capKey, child: child!),
      home: NowssBUpdateScreen(
        source: source,
        requiredUpdate: requiredUpdate,
        onDismiss: onDismiss,
      ),
    ),
  );
  for (var i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 80));
  }
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await setUpHomeRender();
    await loadRoboto();
    await loadDmSans();
    final dmFile = File('test/fonts/DMSans.ttf');
    if (dmFile.existsSync()) {
      final bytes = dmFile.readAsBytesSync();
      for (final fam in const [
        'DMSans_regular',
        'DMSans_300',
        'DMSans_400',
        'DMSans_500',
        'DMSans_600',
        'DMSans_700',
      ]) {
        await (FontLoader(fam)
              ..addFont(Future.value(ByteData.sublistView(bytes))))
            .load();
      }
    }
    await loadTestFont('InstrumentSerif', ['assets/fonts/InstrumentSerif-Regular.ttf']);
    await setUpOfflineGoogleFonts();
  });

  testWidgets('Idle state renders cleanly on phone (390x844), small phone (360x780), and tablet (1024x768)',
      (t) async {
    final source = _FakeUpdateSource();

    // Phone 390x844 + capture idle preview
    await _pumpScreen(t, source, width: 390, height: 844);
    expect(find.text('Update'), findsOneWidget);
    expect(find.text('Update progress'), findsOneWidget);
    expect(find.text('Latest release found'), findsOneWidget);
    expect(find.text('Build 1563'), findsWidgets);
    expect(find.text('Update now'), findsOneWidget);
    expect(find.text('Not now'), findsOneWidget);
    expect(t.takeException(), isNull);
    await _capture(t, 'built-gambarino-idle.png');

    // Small phone 360x780
    await _pumpScreen(t, source, width: 360, height: 780);
    expect(find.text('Update now'), findsOneWidget);
    expect(t.takeException(), isNull);

    // Tablet 1024x768
    await _pumpScreen(t, source, width: 1024, height: 768);
    expect(find.text('Update now'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('Tapping Update now transitions through Downloading (0% -> 48% -> 100%) to Installing',
      (t) async {
    final source = _FakeUpdateSource();
    await _pumpScreen(t, source, width: 390, height: 844);

    // Tap Update now -> Downloading 0%
    await t.tap(find.byKey(const ValueKey('update-cta-button')));
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 90));
    }
    expect(source.downloadCalls, 1);
    expect(find.byKey(const ValueKey('update-bar-visualizer')), findsOneWidget);
    expect(find.text('0%'), findsWidgets);
    expect(find.text('Continue in background'), findsOneWidget);

    // Progress -> 48% + capture downloading preview
    source.setDownloading(
      progress: 0.48,
      receivedBytes: (23.0 * 1024 * 1024).round(),
      totalBytes: 48 * 1024 * 1024,
    );
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('48%'), findsOneWidget);
    expect(find.text('23.0 MB of 48.0 MB'), findsWidgets);
    expect(t.takeException(), isNull);
    await _capture(t, 'built-gambarino-downloading.png');

    // Progress -> 100% then Installing + capture installing preview
    source.setDownloading(
      progress: 1.0,
      receivedBytes: 48 * 1024 * 1024,
      totalBytes: 48 * 1024 * 1024,
    );
    await t.pump(const Duration(milliseconds: 120));
    expect(find.text('100%'), findsWidgets);

    source.setInstalling();
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Installing'), findsWidgets);
    expect(find.text('Opening installer'), findsOneWidget);
    expect(find.text('Downloaded & verified'), findsOneWidget);
    expect(find.text('Open installer again'), findsOneWidget);
    expect(t.takeException(), isNull);
    await _capture(t, 'built-gambarino-installing.png');

    // Reopen installer fallback works
    await t.tap(find.byKey(const ValueKey('update-reopen-installer-button')));
    await t.pump(const Duration(milliseconds: 100));
    expect(source.installCalls, 1);
  });

  testWidgets('Error/retry, ready state, and optional Not now dismissal work cleanly',
      (t) async {
    final source = _FakeUpdateSource();
    var dismissed = false;

    await _pumpScreen(
      t,
      source,
      onDismiss: () => dismissed = true,
    );

    // Optional Not now dismissal
    await t.tap(find.byKey(const ValueKey('update-dismiss-button')));
    await t.pump(const Duration(milliseconds: 80));
    expect(dismissed, isTrue);

    // Failed state + Retry
    source.setFailed('Download interrupted. Tap Try again.');
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 90));
    }
    expect(find.text('Paused'), findsWidgets);
    expect(find.text('Download interrupted. Tap Try again.'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);

    await t.tap(find.byKey(const ValueKey('update-retry-button')));
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 90));
    }
    expect(source.downloadCalls, 1);
    expect(find.byKey(const ValueKey('update-bar-visualizer')), findsOneWidget);

    // Ready state (user cancelled system installer) -> Install now
    source.setReady();
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 90));
    }
    expect(find.text('Install now'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('update-install-button')));
    await t.pump(const Duration(milliseconds: 90));
    expect(source.installCalls, 1);
  });

  testWidgets('Required update hides Not now button', (t) async {
    final source = _FakeUpdateSource()..requiredUpdate = true;
    await _pumpScreen(t, source, requiredUpdate: true);
    expect(find.text('Update now'), findsOneWidget);
    expect(find.text('Not now'), findsNothing);
  });

  testWidgets('Downloading, installing, ready and failed render on small phone and tablet without overflow',
      (t) async {
    for (final size in const [Size(360, 780), Size(1024, 768), Size(390, 844)]) {
      for (final setup in <void Function(_FakeUpdateSource)>[
        (s) => s.setDownloading(
            progress: 0.48,
            receivedBytes: (23.0 * 1024 * 1024).round(),
            totalBytes: 48 * 1024 * 1024),
        (s) => s.setInstalling(),
        (s) => s.setReady(),
        (s) => s.setFailed(),
      ]) {
        final source = _FakeUpdateSource()..notes = 'Smoother playback and new sound journeys.';
        setup(source);
        await _pumpScreen(t, source, width: size.width, height: size.height);
        expect(t.takeException(), isNull, reason: '$size');
      }
      final idle = _FakeUpdateSource()..notes = 'Smoother playback and new sound journeys.';
      await _pumpScreen(t, idle, width: size.width, height: size.height);
      expect(find.text("What's new"), findsOneWidget);
      expect(t.takeException(), isNull, reason: '$size');
    }
  });

  testWidgets('Required download cannot be dismissed and shows no background button', (t) async {
    final source = _FakeUpdateSource()..requiredUpdate = true;
    source.setDownloading(progress: 0.3, receivedBytes: 10, totalBytes: 100);
    await _pumpScreen(t, source, requiredUpdate: true);
    expect(find.text('Continue in background'), findsNothing);
    expect(find.text('Not now'), findsNothing);
    expect(find.text('Downloading…'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
