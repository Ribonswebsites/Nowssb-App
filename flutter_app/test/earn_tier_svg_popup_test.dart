// Verifies animated SVGs for NowssB Earn Member/Tier and Coins/Earnings,
// 6 distinct per-tier SVGs & verification badges, interactive Tier Progress
// popup, 360px x1.3 fit, and captures screenshots when EARN_TIER_SHOTS is set.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/features/circle/circle_screen.dart';
import 'package:nowssb/features/economy/economy_api.dart';
import 'package:nowssb/features/programs/program_kit.dart' show ServerViewCache;
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/profile.dart';
import 'package:nowssb/screens/profile_normal/normal_profile_reel.dart';
import 'package:nowssb/widgets/earn_tier_svg.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';

const _shotsDir = String.fromEnvironment('EARN_TIER_SHOTS');
const _g = '/usr/share/fonts/truetype/sand-box/google';
const _faces = {
  '$_g/DM Sans/DMSans-VariableFont_opsz,wght.ttf': ['SF Pro Display', 'Roboto', 'DM Sans'],
  '$_g/Roboto Mono/RobotoMono-VariableFont_wght.ttf': ['Roboto Mono'],
};

Future<void> _saveShot(WidgetTester t, GlobalKey key, String name) async {
  if (_shotsDir.isEmpty) return;
  await t.runAsync(() async {
    final ro = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final img = await ro.toImage(pixelRatio: 2.5);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    final f = File('$_shotsDir/$name');
    f.parent.createSync(recursive: true);
    f.writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Future<void> _settle(WidgetTester t, [int n = 10]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 60));
  }
}

void main() {
  final haveFonts = _faces.keys.every((f) => File(f).existsSync());

  setUpAll(() async {
    await setUpHomeRender();
    setUpOfflineGoogleFonts();
    if (!haveFonts) return;
    for (final e in _faces.entries) {
      final b = ByteData.sublistView(File(e.key).readAsBytesSync());
      for (final f in e.value) {
        await (FontLoader(f)..addFont(Future.value(b))).load();
      }
    }
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({'nwsb_terms_hub': '1'});
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
    ServerViewCache.debugClear();
    EconomyApi.debugHandler = (name, data) async {
      if (name == 'earnSummary') {
        return {
          'enabled': true,
          'words': 640,
          'balances': {'pendingINR': 120, 'availableINR': 480, 'lifetimeINR': 960, 'minPayoutINR': 1250},
          'payoutAccount': <String, dynamic>{},
          'ledger': <Map<String, dynamic>>[],
        };
      }
      if (name == 'linkHub') {
        return {
          'url': 'https://nowssb.com/w/app?r=SAAAU4938',
          'code': 'SAAAU4938',
          'links': [
            {'opens': 12, 'signups': 5, 'buyers': 3},
          ],
        };
      }
      return <String, dynamic>{};
    };
    final m = EconomyMirror.instance;
    m.live = true;
    m.uid = 'seller-test';
    m.code = 'SAAAU4938';
    m.wordsSold = 640;
    m.paidReferrals = 14;
    m.coins = 320;
    m.lifetimeCents = 96000;
    m.sellerTier = 'Executive Officer I';
  });

  tearDown(() {
    EconomyApi.debugHandler = null;
  });

  test('all 6 Earn tiers have distinct SVG emblems and distinct verification badges', () {
    expect(kEarnTierSpecs.length, 6);
    final emblems = kEarnTierSpecs.map((t) => t.emblemAsset).toSet();
    final badges = kEarnTierSpecs.map((t) => t.verificationBadgeAsset).toSet();
    final titles = kEarnTierSpecs.map((t) => t.title).toSet();
    expect(emblems.length, 6);
    expect(badges.length, 6);
    expect(titles.length, 6);
    expect(File(kEarnCoinsSvgAsset).existsSync(), isTrue);
    for (final spec in kEarnTierSpecs) {
      expect(File(spec.emblemAsset).existsSync(), isTrue, reason: spec.emblemAsset);
      expect(File(spec.verificationBadgeAsset).existsSync(), isTrue, reason: spec.verificationBadgeAsset);
    }

    expect(earnTierSpecFor(wordsSold: 0).title, 'Assistant Officer');
    expect(earnTierSpecFor(wordsSold: 100).title, 'Officer');
    expect(earnTierSpecFor(wordsSold: 500).title, 'Executive Officer I');
    expect(earnTierSpecFor(wordsSold: 1000).title, 'Executive Officer II');
    expect(earnTierSpecFor(wordsSold: 2000).title, 'Diamond I');
    expect(earnTierSpecFor(wordsSold: 3000).title, 'Diamond II');
  });

  testWidgets('Profile Earn section uses animated SVGs (no bitmap images) and opens Tier Progress popup', (t) async {
    final shotKey = GlobalKey();
    t.view.physicalSize = const Size(390 * 2.5, 844 * 2.5);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);

    await t.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: 'DM Sans'),
      builder: (c, child) => MediaQuery(
        data: MediaQuery.of(c).copyWith(disableAnimations: true),
        child: RepaintBoundary(key: shotKey, child: child!),
      ),
      home: const NormalProfileScope(active: false, child: ProfileScreen()),
    ));
    await _settle(t, 12);

    final earnPane = find.byKey(const ValueKey('profile-earn-pane'));
    await t.scrollUntilVisible(earnPane, 300, scrollable: find.byType(Scrollable).first);
    await _settle(t, 6);

    expect(earnPane, findsOneWidget);
    expect(find.descendant(of: earnPane, matching: find.byType(AnimatedEarnTierSvg)), findsOneWidget);
    expect(find.descendant(of: earnPane, matching: find.byType(AnimatedEarnCoinsSvg)), findsOneWidget);
    expect(find.descendant(of: earnPane, matching: find.byType(EarnVerificationBadgeSvg)), findsOneWidget);
    expect(find.descendant(of: earnPane, matching: find.byType(Image)), findsNothing);

    await _saveShot(t, shotKey, '01_profile_earn_svgs.png');

    // Tap Member/Tier tile -> opens Tier Progress popup
    await t.tap(find.byKey(const ValueKey('profile-earn-member-tile')));
    await _settle(t, 8);

    expect(find.byKey(const ValueKey('earn-tier-progress-sheet')), findsOneWidget);
    expect(find.text('Rank & Promotion Progress'), findsOneWidget);
    expect(find.textContaining('360 more words sold to unlock Executive Officer II'), findsOneWidget);
    for (var i = 0; i < 6; i++) {
      expect(find.byKey(ValueKey('earn-ladder-tier-$i')), findsOneWidget);
    }

    await _saveShot(t, shotKey, '03_tier_progress_popup.png');

    // Dismiss via outside tap at top scrim
    await t.tapAt(const Offset(195, 24));
    await _settle(t, 8);
    expect(find.byKey(const ValueKey('earn-tier-progress-sheet')), findsNothing);

    // Re-open via Rank button and dismiss via Close X
    await t.tap(find.byKey(const ValueKey('profile-earn-rank-progress-btn')));
    await _settle(t, 8);
    expect(find.byKey(const ValueKey('earn-tier-progress-sheet')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('earn-tier-progress-close')));
    await _settle(t, 8);
    expect(find.byKey(const ValueKey('earn-tier-progress-sheet')), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('NowssB Earn screen renders animated SVGs, per-tier verification badges, and popup', (t) async {
    final shotKey = GlobalKey();
    t.view.physicalSize = const Size(390 * 2.5, 1180 * 2.5);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);

    await t.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: 'DM Sans'),
      builder: (c, child) => MediaQuery(
        data: MediaQuery.of(c).copyWith(disableAnimations: true),
        child: RepaintBoundary(key: shotKey, child: child!),
      ),
      home: const CircleScreen(),
    ));
    await _settle(t, 14);

    expect(find.byType(AnimatedEarnCoinsSvg), findsOneWidget);
    expect(find.byType(AnimatedEarnTierSvg), findsWidgets);
    expect(find.byType(EarnVerificationBadgeSvg), findsWidgets);
    expect(find.byType(SvgPicture), findsWidgets);

    await _saveShot(t, shotKey, '02_earn_screen_tiers.png');

    await t.tap(find.byKey(const ValueKey('earn-rank-progress-btn')));
    await _settle(t, 8);
    expect(find.byKey(const ValueKey('earn-tier-progress-sheet')), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('Tier Progress popup fits cleanly at 360px and 1.3x text scale', (t) async {
    final shotKey = GlobalKey();
    t.view.physicalSize = const Size(360 * 2.5, 800 * 2.5);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);

    final errors = <String>[];
    final prev = FlutterError.onError;
    FlutterError.onError = (d) {
      if (d.exception is TestFailure) { prev?.call(d); return; }
      errors.add(d.exceptionAsString());
    };
    addTearDown(() => FlutterError.onError = prev);

    await t.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: 'DM Sans'),
      builder: (c, child) => MediaQuery(
        data: MediaQuery.of(c).copyWith(
          textScaler: const TextScaler.linear(1.3),
          disableAnimations: true,
        ),
        child: RepaintBoundary(key: shotKey, child: child!),
      ),
      home: Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: Builder(
            builder: (ctx) => ElevatedButton(
              onPressed: () => showEarnTierProgressSheet(
                ctx,
                wordsSold: 640,
                paidReferrals: 14,
                coins: 320,
                currentTierTitle: 'Executive Officer I',
              ),
              child: const Text('Open Progress'),
            ),
          ),
        ),
      ),
    ));
    await _settle(t, 4);

    await t.tap(find.text('Open Progress'));
    await _settle(t, 8);

    expect(find.byKey(const ValueKey('earn-tier-progress-sheet')), findsOneWidget);
    

    expect(errors.where((e) => e.contains('overflowed')), isEmpty);
    expect(t.takeException(), isNull);
  });

  testWidgets('All 6 Earn tiers + Coins designer SVG showcase renders cleanly', (t) async {
    final shotKey = GlobalKey();
    t.view.physicalSize = const Size(420 * 2.5, 760 * 2.5);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);

    await t.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: 'DM Sans'),
      builder: (c, child) => MediaQuery(
        data: MediaQuery.of(c).copyWith(disableAnimations: true),
        child: RepaintBoundary(key: shotKey, child: child!),
      ),
      home: Scaffold(
        backgroundColor: const Color(0xFF000000),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const AnimatedEarnCoinsSvg(size: 56, borderRadius: 16),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'NowssB Earn · Minimal line tiers',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '6 distinct promotion emblems, verification seals & coins',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.65),
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: ListView.separated(
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: kEarnTierSpecs.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final spec = kEarnTierSpecs[i];
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                        decoration: BoxDecoration(
                          color: const Color(0xFF050505),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: const Color(0x24FFFFFF),
                          ),
                        ),
                        child: Row(
                          children: [
                            AnimatedEarnTierSvg(tier: spec, size: 54, borderRadius: 15),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          spec.title,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      EarnVerificationBadgeSvg(tier: spec, size: 18),
                                    ],
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${spec.metalLabel} · ${spec.promotionSummary}',
                                    style: TextStyle(
                                      color: Colors.white.withValues(alpha: 0.62),
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    spec.perkSummary,
                                    style: TextStyle(
                                      color: const Color(0xFF8E8E93),
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                              decoration: BoxDecoration(
                                color: const Color(0xFF0A0A0A),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                'T${spec.rankNumber}',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ));
    await _settle(t, 8);

    expect(find.byType(AnimatedEarnCoinsSvg), findsOneWidget);
    expect(find.byType(AnimatedEarnTierSvg), findsNWidgets(6));
    expect(find.byType(EarnVerificationBadgeSvg), findsNWidgets(6));
    expect(t.takeException(), isNull);

    await _saveShot(t, shotKey, '04_all_6_tiers_showcase.png');
  });
}
