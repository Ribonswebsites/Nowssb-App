import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/features/circle/circle_screen.dart';
import 'package:nowssb/features/earn/earn_v2_page.dart';
import 'package:nowssb/features/earn/earn_v2_subpages.dart';
import 'package:nowssb/features/earn/earnings_screen.dart';
import 'package:nowssb/features/economy/economy_api.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/offline_google_fonts.dart';
import 'support/test_fonts.dart';

const _shotsDir = String.fromEnvironment('SHOTS');
final _shotKey = GlobalKey();

const _allAssets = [
  'assets/images/earn_hero_capsule.jpg',
  'assets/images/earn_amber_hero.jpg',
  'assets/images/earn_emerald_hero.jpg',
  'assets/images/earn_rose_hero.jpg',
  'assets/images/earn_records_stack.jpg',
  'assets/images/earn_orb_green.jpg',
  'assets/images/earn_orb_blue.jpg',
  'assets/images/earn_orb_amber.jpg',
  'assets/images/earn_orb_pearl.jpg',
  'assets/earn_rank/pearl_yellow.jpg',
  'assets/earn_rank/pearl_dark.jpg',
  'assets/earn_rank/bronze_dark.jpg',
  'assets/earn_rank/silver_dark.jpg',
  'assets/earn_rank/gold_dark.jpg',
  'assets/earn_rank/ice_dark.jpg',
  'assets/earn_rank/platinum_dark.jpg',
];

Future<void> _pumpAndCap(
  WidgetTester t,
  Widget page,
  String fileName,
) async {
  await t.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true, fontFamily: 'Inter'),
      home: RepaintBoundary(key: _shotKey, child: page),
    ),
  );
  await t.runAsync(() async {
    final ctx = _shotKey.currentContext!;
    for (final a in _allAssets) {
      await precacheImage(AssetImage(a), ctx);
    }
  });
  await t.pumpAndSettle(const Duration(milliseconds: 200));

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
    await loadTestFont('Outfit', [
      'assets/google_fonts/Outfit-Light.ttf',
      'assets/google_fonts/Outfit-Regular.ttf',
      'assets/google_fonts/Outfit-Medium.ttf',
      'assets/google_fonts/Outfit-SemiBold.ttf',
      'assets/google_fonts/Outfit-Bold.ttf',
    ]);
    await loadTestFont('MaterialIcons', [
      if (sdkMaterialFonts != null)
        '$sdkMaterialFonts/MaterialIcons-Regular.otf',
    ]);
    final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    m.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (c) async => '/tmp/pp',
    );
  });

  setUp(() {
    final w = EconomyMirror.instance;
    w.wordsSold = 70;
    w.nextSellerTarget = 100;
    w.unitsSold = 70;
    w.sellerTier = 'Silver';
    w.code = 'RIBON25';
    w.cash = 0;
    w.lifetimeCents = 14000;
    w.holds = 0;
    w.payoutRail = '';
    w.teamCount = 4;
    w.uid = null;
  });

  testWidgets('Captures Main Earn (Slide 3) + ALL 4 DgxiSmYCIRQ sub-pages',
      (t) async {
    t.view.physicalSize = const Size(390 * 2.5, 844 * 2.5);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);

    final errors = <FlutterErrorDetails>[];
    final prev = FlutterError.onError;
    FlutterError.onError = (d) {
      if (d.exception is TestFailure) { prev?.call(d); return; }
      errors.add(d);
    };
    addTearDown(() => FlutterError.onError = prev);

    // 1. Main Earn Hub (Slide 3 with overlapping glowing hero card)
    await _pumpAndCap(t, const NowssbEarnV2Page(), 'built-earn-page.png');
    expect(find.byKey(const ValueKey('nowssb-earn-v2')), findsOneWidget);

    // 2. Score / Word Sales Detail Page (Slides 1 & 2)
    await _pumpAndCap(t, const EarnSalesDetailPage(), 'sub_sales.png');
    expect(find.byKey(const ValueKey('earn-sales-detail')), findsOneWidget);

    // 3. Target & Promotion Detail Page (Slides 5 & 6)
    await _pumpAndCap(t, const EarnTargetsDetailPage(), 'sub_targets.png');
    expect(find.byKey(const ValueKey('earn-targets-detail')), findsOneWidget);

    // 4. Referral Link Detail Page (Slides 6 & 7)
    await _pumpAndCap(t, const EarnReferralDetailPage(), 'sub_referral.png');
    expect(find.byKey(const ValueKey('earn-referral-detail')), findsOneWidget);

    // 5. Payout Account Detail Page (Slide 4)
    await _pumpAndCap(t, const EarnPayoutDetailPage(), 'sub_payout.png');
    expect(find.byKey(const ValueKey('earn-payout-detail')), findsOneWidget);

    expect(errors, isEmpty);
  });

  testWidgets('Zero overflow across 360x780, 360x780@1.3x, 390x844, 1024x768',
      (t) async {
    final cases = <(String, Size, double)>[
      ('360x780', const Size(360, 780), 1.0),
      ('360x780@1.3x', const Size(360, 780), 1.3),
      ('390x844', const Size(390, 844), 1.0),
      ('1024x768', const Size(1024, 768), 1.0),
    ];

    final pages = <(String, Widget)>[
      ('Main', const NowssbEarnV2Page()),
      ('Sales', const EarnSalesDetailPage()),
      ('Targets', const EarnTargetsDetailPage()),
      ('Referral', const EarnReferralDetailPage()),
      ('Payout', const EarnPayoutDetailPage()),
    ];

    for (final (label, size, textScale) in cases) {
      t.view.physicalSize = Size(size.width * 2, size.height * 2);
      t.view.devicePixelRatio = 2.0;

      for (final (pName, page) in pages) {
        final errors = <FlutterErrorDetails>[];
        final prev = FlutterError.onError;
        FlutterError.onError = (d) {
          if (d.exception is TestFailure) { prev?.call(d); return; }
          errors.add(d);
        };
        addTearDown(() => FlutterError.onError = prev);

        await t.pumpWidget(
          MaterialApp(
            theme: ThemeData(useMaterial3: true, fontFamily: 'Inter'),
            home: MediaQuery(
              data: MediaQueryData(
                size: size,
                textScaler: TextScaler.linear(textScale),
              ),
              child: page,
            ),
          ),
        );
        await t.pump(const Duration(milliseconds: 120));
        FlutterError.onError = prev;

        expect(
          errors,
          isEmpty,
          reason: 'Overflow on $pName @ $label: $errors',
        );
      }
    }
    t.view.reset();
  });

  testWidgets('Tabs, filter sheet, sub-page nav, copy link, and back nav work',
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
        theme: ThemeData(useMaterial3: true, fontFamily: 'Inter'),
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

    // Tap Score tab (Slide 1 & 2)
    await t.tap(find.byKey(const ValueKey('earn-v2-tab-score')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('earn-score-hero')), findsOneWidget);

    // Tap Records tab
    await t.tap(find.byKey(const ValueKey('earn-v2-tab-records')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('earn-rec-lifetime')), findsOneWidget);

    // Back to Earn tab
    await t.tap(find.byKey(const ValueKey('earn-v2-tab-earn')));
    await t.pumpAndSettle();

    // No floating progress drawer any more; copy referral link
    expect(find.byKey(const ValueKey('earn-v2-hero-card')), findsNothing);
    await t.ensureVisible(find.byKey(const ValueKey('earn-v2-copy-link')));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('earn-v2-copy-link')));
    await t.pump();
    expect(copiedText, 'https://nowssb.com/?ref=RIBON25');


    // Scroll back to top, open Target & Promotion detail page, and close it
    await t.drag(find.byType(ListView), const Offset(0, 600));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('earn-card-target')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('earn-targets-detail')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('earn-sub-close')));
    await t.pumpAndSettle();

    // Close Earn back to parent (scroll back to the top header first)
    await t.drag(find.byType(ListView).first, const Offset(0, 3000));
    await t.pumpAndSettle();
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
