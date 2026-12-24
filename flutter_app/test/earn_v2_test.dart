import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/features/circle/circle_screen.dart';
import 'package:nowssb/features/earn/earn_v2_page.dart';
import 'package:nowssb/features/earn/earnings_screen.dart';
import 'package:nowssb/features/economy/economy_api.dart';
import 'package:nowssb/screens/ultra/ultra_kit.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/offline_google_fonts.dart';
import 'support/test_fonts.dart';

const _shotsDir = String.fromEnvironment('SHOTS');
final _shotKey = GlobalKey();

Future<void> _capturePng(WidgetTester t, String fileName) async {
  if (_shotsDir.isEmpty) return;
  await t.runAsync(() async {
    final boundary =
        _shotKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final img = await boundary.toImage(pixelRatio: 2.5);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    final out = File('$_shotsDir/$fileName');
    await out.parent.create(recursive: true);
    await out.writeAsBytes(bytes!.buffer.asUint8List());
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({'nwsb_terms_hub': '1'});
    await setUpOfflineGoogleFonts();
    await loadTestFont('Inter', ['test/fonts/DMSans.ttf']);
    await loadTestFont('MaterialIcons', [if (sdkMaterialFonts != null) '$sdkMaterialFonts/MaterialIcons-Regular.otf']);
    final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    m.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (c) async => '/tmp/pp',
    );
  });

  setUp(() {
    final w = EconomyMirror.instance;
    w.wordsSold = 24;
    w.nextSellerTarget = 100;
    w.unitsSold = 24;
    w.sellerTier = 'Silver';
    w.code = 'RIBON25';
    w.cash = 0;
    w.lifetimeCents = 4800;
    w.holds = 0;
    w.payoutRail = '';
    w.teamCount = 3;
    w.uid = null;
  });

  testWidgets('Renders slide-3 NowssB Earn v2 at 390x844 and captures preview',
      (t) async {
    t.view.physicalSize = const Size(390 * 2.5, 844 * 2.5);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);

    final errors = <FlutterErrorDetails>[];
    final prev = FlutterError.onError;
    FlutterError.onError = errors.add;
    addTearDown(() => FlutterError.onError = prev);

    await t.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          fontFamily: 'Inter',
        ),
        home: RepaintBoundary(
          key: _shotKey,
          child: const NowssbEarnV2Page(),
        ),
      ),
    );
    // Let asset image decode cleanly
    await t.runAsync(() async {
      final ctx = t.element(find.byType(NowssbEarnV2Page));
      await precacheImage(
        const AssetImage('assets/images/earn_hero_capsule.jpg'),
        ctx,
      );
    });
    await t.pumpAndSettle(const Duration(milliseconds: 250));

    expect(find.byKey(const ValueKey('nowssb-earn-v2')), findsOneWidget);
    expect(find.text('Earn'), findsOneWidget);
    expect(find.text('Records'), findsOneWidget);
    expect(find.text('All Earnings'), findsOneWidget);
    expect(find.byKey(const ValueKey('earn-card-sales')), findsOneWidget);
    expect(find.byKey(const ValueKey('earn-card-target')), findsOneWidget);
    expect(find.byKey(const ValueKey('earn-card-referral')), findsOneWidget);
    expect(find.byKey(const ValueKey('earn-card-payout')), findsOneWidget);
    expect(find.byKey(const ValueKey('earn-v2-hero-card')), findsOneWidget);
    expect(errors, isEmpty);

    await _capturePng(t, 'built-earn-page.png');
  });

  testWidgets('Zero overflow across 360x780, 360x780@1.3x, 390x844, 1024x768',
      (t) async {
    final cases = <(String, Size, double)>[
      ('360x780', const Size(360, 780), 1.0),
      ('360x780@1.3x', const Size(360, 780), 1.3),
      ('390x844', const Size(390, 844), 1.0),
      ('1024x768', const Size(1024, 768), 1.0),
    ];

    for (final (label, size, textScale) in cases) {
      t.view.physicalSize = Size(size.width * 2, size.height * 2);
      t.view.devicePixelRatio = 2.0;

      final errors = <FlutterErrorDetails>[];
      final prev = FlutterError.onError;
      FlutterError.onError = errors.add;

      await t.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: true, fontFamily: 'Inter'),
          home: MediaQuery(
            data: MediaQueryData(
              size: size,
              textScaler: TextScaler.linear(textScale),
            ),
            child: const NowssbEarnV2Page(),
          ),
        ),
      );
      await t.pump(const Duration(milliseconds: 200));
      FlutterError.onError = prev;

      expect(
        errors,
        isEmpty,
        reason: 'Overflow or layout error on $label: $errors',
      );
    }
    t.view.reset();
  });

  testWidgets('Tabs, filter sheet, hero dismiss/restore, copy link, and back nav work',
      (t) async {
    t.view.physicalSize = const Size(390 * 2, 844 * 2);
    t.view.devicePixelRatio = 2.0;
    addTearDown(t.view.reset);

    String? copiedText;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copiedText = (call.arguments as Map)['text'] as String?;
      }
      return null;
    });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    await t.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (ctx) => Scaffold(
            body: Center(
              child: ElevatedButton(
                key: const ValueKey('open-earn'),
                onPressed: () => Navigator.of(ctx).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const NowssbEarnV2Page(),
                  ),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.byKey(const ValueKey('open-earn')));
    await t.pumpAndSettle();

    // Dismiss & restore hero card
    await t.tap(find.byKey(const ValueKey('earn-v2-hero-dismiss')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('earn-v2-hero-card')), findsNothing);
    expect(find.byKey(const ValueKey('earn-v2-hero-restore')), findsOneWidget);

    // Copy referral link
    await t.ensureVisible(find.byKey(const ValueKey('earn-v2-copy-link')));
    await t.tap(find.byKey(const ValueKey('earn-v2-copy-link')));
    await t.pump();
    expect(copiedText, 'https://nowssb.com/?ref=RIBON25');

    // Restore hero card
    await t.tap(find.byKey(const ValueKey('earn-v2-hero-restore')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('earn-v2-hero-card')), findsOneWidget);

    // Scroll back to top and open filter sheet
    await t.drag(find.byType(ListView), const Offset(0, 600));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('earn-v2-filter-pill')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('earn-v2-filter-opt-sales')));
    await t.pumpAndSettle();
    expect(find.text('Word Sales'), findsOneWidget);

    // Switch to Records tab
    await t.tap(find.byKey(const ValueKey('earn-v2-tab-records')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('earn-rec-lifetime')), findsOneWidget);
    expect(find.byKey(const ValueKey('earn-rec-available')), findsOneWidget);

    // Close button pops back
    await t.tap(find.byKey(const ValueKey('earn-v2-close-btn')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('open-earn')), findsOneWidget);
  });

  testWidgets('Both EarningsScreen (ultraSimpleOn) and CircleScreen route to NowssbEarnV2Page',
      (t) async {
    await Settings.instance.setHomeLook(1);
    addTearDown(() => Settings.instance.setHomeLook(0));

    await t.pumpWidget(const MaterialApp(home: EarningsScreen()));
    await t.pump(const Duration(milliseconds: 200));
    expect(find.byKey(const ValueKey('nowssb-earn-v2')), findsOneWidget);

    await t.pumpWidget(const MaterialApp(home: CircleScreen()));
    await t.pump(const Duration(milliseconds: 200));
    expect(find.byKey(const ValueKey('nowssb-earn-v2')), findsOneWidget);
  });
}
