import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/app_update.dart';
import 'package:nowssb/widgets/nowssb_logo.dart';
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
      _phase == NwsbUpdatePhase.verifying ||
      _phase == NwsbUpdatePhase.installing;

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
  double textScale = 1.0,
  bool? requiredUpdate,
  VoidCallback? onDismiss,
}) async {
  t.view.physicalSize = Size(width, height);
  t.view.devicePixelRatio = 1.0;
  addTearDown(t.view.reset);

  await t.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      builder: (c, child) => RepaintBoundary(
        key: _capKey,
        child: MediaQuery(
          data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
      ),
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

Future<void> _settle(WidgetTester t, [int n = 6]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

const _sizes = [Size(360, 780), Size(390, 844), Size(1024, 768)];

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
        await (FontLoader(fam)..addFont(Future.value(ByteData.sublistView(bytes)))).load();
      }
    }
    await loadTestFont('InstrumentSerif', ['assets/fonts/InstrumentSerif-Regular.ttf']);
    await setUpOfflineGoogleFonts();
  });

  testWidgets('Available update renders the DYCp1ScDMvB layout on phone, small phone and tablet',
      (t) async {
    final source = _FakeUpdateSource()..notes = 'Smoother playback and new sound journeys.';

    await _pumpScreen(t, source, width: 390, height: 844);
    expect(find.text('New Update'), findsOneWidget);
    expect(find.byType(NowssBLogo), findsOneWidget);
    expect(find.text('1563'), findsOneWidget);
    expect(find.text('Sound'), findsOneWidget);
    expect(find.text('Speak'), findsOneWidget);
    expect(find.text('Meditate'), findsOneWidget);
    expect(find.text('Ready to Update'), findsOneWidget);
    expect(find.text('Smoother playback and new sound journeys.'), findsOneWidget);
    expect(find.byKey(const ValueKey('update-dual-dial')), findsOneWidget);
    expect(find.text('Update Now'), findsOneWidget);
    expect(find.byKey(const ValueKey('update-dismiss-button')), findsOneWidget);
    expect(find.byKey(const ValueKey('update-close-button')), findsOneWidget);
    expect(t.takeException(), isNull);
    await _capture(t, 'built-update-screen.png');

    for (final size in _sizes) {
      await _pumpScreen(t, source, width: size.width, height: size.height);
      expect(find.text('Update Now'), findsOneWidget);
      expect(t.takeException(), isNull, reason: '$size');
      await _capture(t, 'built-update-${size.width.toInt()}x${size.height.toInt()}.png');
    }
    await _pumpScreen(t, source, width: 360, height: 780, textScale: 1.3);
    expect(find.text('Update Now'), findsOneWidget);
    expect(t.takeException(), isNull, reason: '360x780 @1.3x');
  });

  testWidgets('Tapping Update Now downloads (0% -> 48% -> 100%) and moves to installing', (t) async {
    final source = _FakeUpdateSource();
    await _pumpScreen(t, source, width: 390, height: 844);

    await t.tap(find.byKey(const ValueKey('update-cta-button')));
    await _settle(t);
    expect(source.downloadCalls, 1);
    expect(find.byKey(const ValueKey('update-dual-dial')), findsOneWidget);
    expect(find.text('Downloading…'), findsOneWidget);
    expect(find.bySemanticsLabel('0%'), findsOneWidget);
    expect(find.text('Continue in Background'), findsOneWidget);

    source.setDownloading(
      progress: 0.48,
      receivedBytes: (23.0 * 1024 * 1024).round(),
      totalBytes: 48 * 1024 * 1024,
    );
    await _settle(t, 8);
    expect(find.bySemanticsLabel('48%'), findsOneWidget);
    expect(find.textContaining('23.0 MB of 48.0 MB'), findsOneWidget);
    expect(t.takeException(), isNull);
    await _capture(t, 'built-update-downloading.png');

    source.setDownloading(
      progress: 1.0,
      receivedBytes: 48 * 1024 * 1024,
      totalBytes: 48 * 1024 * 1024,
    );
    await _settle(t, 8);
    expect(find.bySemanticsLabel('100%'), findsOneWidget);

    source.setInstalling();
    await _settle(t, 8);
    expect(find.text('Installing…'), findsOneWidget);
    expect(find.text('Open Installer Again'), findsOneWidget);
    expect(t.takeException(), isNull);
    await _capture(t, 'built-update-installing.png');

    await t.tap(find.byKey(const ValueKey('update-reopen-installer-button')));
    await t.pump(const Duration(milliseconds: 100));
    expect(source.installCalls, 1);
  });

  testWidgets('Optional update can be dismissed with Later and with the close button', (t) async {
    var dismissed = 0;
    final source = _FakeUpdateSource();
    await _pumpScreen(t, source, onDismiss: () => dismissed++);

    await t.tap(find.byKey(const ValueKey('update-dismiss-button')));
    await t.pump(const Duration(milliseconds: 80));
    expect(dismissed, 1);

    await t.tap(find.byKey(const ValueKey('update-close-button')));
    await t.pump(const Duration(milliseconds: 80));
    expect(dismissed, 2);
  });

  testWidgets('Optional download: Continue in Background dismisses without losing the download',
      (t) async {
    var dismissed = false;
    final source = _FakeUpdateSource()
      ..setDownloading(progress: 0.3, receivedBytes: 10, totalBytes: 100);
    await _pumpScreen(t, source, onDismiss: () => dismissed = true);
    await t.tap(find.byKey(const ValueKey('update-background-button')));
    await t.pump(const Duration(milliseconds: 80));
    expect(dismissed, isTrue);
    expect(source.phase, NwsbUpdatePhase.downloading);
  });

  testWidgets('Paused download shows the reason and Try Again restarts it', (t) async {
    final source = _FakeUpdateSource()..setFailed('Download interrupted. Tap Try Again.');
    await _pumpScreen(t, source);
    expect(find.text('Download Paused'), findsOneWidget);
    expect(find.text('Download interrupted. Tap Try Again.'), findsOneWidget);
    expect(find.text('Try Again'), findsOneWidget);
    await _capture(t, 'built-update-paused.png');

    await t.tap(find.byKey(const ValueKey('update-retry-button')));
    await _settle(t);
    expect(source.downloadCalls, 1);

    source.setFailed();
    await _settle(t);
    await t.tap(find.byKey(const ValueKey('update-side-retry-button')));
    await _settle(t);
    expect(source.downloadCalls, 2);
  });

  testWidgets('Ready state offers Install Now and starts the install', (t) async {
    final source = _FakeUpdateSource()..setReady();
    await _pumpScreen(t, source);
    expect(find.text('Ready to Install'), findsOneWidget);
    expect(find.text('Install Now'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('update-install-button')));
    await t.pump(const Duration(milliseconds: 90));
    expect(source.installCalls, 1);
  });

  testWidgets("What's new button opens the release notes and update steps", (t) async {
    final source = _FakeUpdateSource()..notes = 'Smoother playback and new sound journeys.';
    await _pumpScreen(t, source);
    await t.tap(find.byKey(const ValueKey('update-details-button')));
    await _settle(t, 8);
    expect(find.byKey(const ValueKey('update-details-sheet')), findsOneWidget);
    expect(find.text("What's new"), findsOneWidget);
    expect(find.text('Update progress'), findsOneWidget);
    expect(find.text('Latest release found'), findsOneWidget);
    expect(find.byKey(const ValueKey('update-step-download')), findsOneWidget);
    expect(find.byKey(const ValueKey('update-step-install')), findsOneWidget);
    expect(t.takeException(), isNull);
    await _capture(t, 'built-update-details.png');
  });

  testWidgets('Required update hides every dismiss control', (t) async {
    final source = _FakeUpdateSource()..requiredUpdate = true;
    await _pumpScreen(t, source, requiredUpdate: true);
    expect(find.text('Required Update'), findsOneWidget);
    expect(find.text('Update Now'), findsOneWidget);
    expect(find.byKey(const ValueKey('update-dismiss-button')), findsNothing);
    expect(find.byKey(const ValueKey('update-close-button')), findsNothing);
    await _capture(t, 'built-update-required.png');

    source.setDownloading(progress: 0.3, receivedBytes: 10, totalBytes: 100);
    await _settle(t);
    expect(find.text('Continue in Background'), findsNothing);
    expect(find.text('Downloading…'), findsWidgets);
    expect(find.byKey(const ValueKey('update-dismiss-button')), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('Every state renders without overflow on all sizes and large text', (t) async {
    final setups = <void Function(_FakeUpdateSource)>[
      (s) {},
      (s) => s.setDownloading(
          progress: 0.48,
          receivedBytes: (23.0 * 1024 * 1024).round(),
          totalBytes: 48 * 1024 * 1024),
      (s) => s.setInstalling(),
      (s) => s.setReady(),
      (s) => s.setFailed(),
    ];
    for (final size in _sizes) {
      for (final required in [false, true]) {
        for (final setup in setups) {
          final source = _FakeUpdateSource()
            ..notes = 'Smoother playback, new sound journeys and a calmer listening screen.'
            ..requiredUpdate = required;
          setup(source);
          await _pumpScreen(t, source, width: size.width, height: size.height, requiredUpdate: required);
          expect(t.takeException(), isNull, reason: '$size required=$required ${source.phase}');
        }
      }
    }
    for (final setup in setups) {
      final source = _FakeUpdateSource()
        ..notes = 'Smoother playback, new sound journeys and a calmer listening screen.';
      setup(source);
      await _pumpScreen(t, source, width: 360, height: 780, textScale: 1.3);
      expect(t.takeException(), isNull, reason: '360x780 @1.3x ${source.phase}');
    }
  });
}
