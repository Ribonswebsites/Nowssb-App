// NowssB Earn bento restyle shots + checks (Ribon, Dec 18).
// Shots: --dart-define=EB_SHOTS=<dir>.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/features/circle/circle_screen.dart';
import 'package:nowssb/features/earn/earn_start.dart';
import 'package:nowssb/features/economy/economy_api.dart';
import 'package:nowssb/features/programs/program_kit.dart' show ServerViewCache;
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/profile_mind.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';
import 'support/test_fonts.dart';

const _out = String.fromEnvironment('EB_SHOTS');
final _key = GlobalKey();

Map<String, dynamic> summary(int words, {num avail = 0, num pending = 0, num life = 0, List<Map<String, dynamic>> ledger = const []}) => {
      'enabled': true,
      'words': words,
      'balances': {'pendingINR': pending, 'availableINR': avail, 'lifetimeINR': life, 'minPayoutINR': 1250},
      'payoutAccount': <String, dynamic>{},
      'ledger': ledger,
    };

void fake(Map<String, dynamic> s) {
  ServerViewCache.debugClear();
  EconomyApi.debugHandler = (n, d) async => n == 'earnSummary'
      ? s
      : n == 'linkHub'
          ? {
              'url': 'https://nowssb.com/w/app?r=SAAAU4938',
              'code': 'SAAAU4938',
              'links': [
                {'opens': 12, 'signups': 5, 'buyers': 3}
              ],
            }
          : <String, dynamic>{};
}

Future<void> _settle(WidgetTester t, [int n = 16]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _mount(WidgetTester t, Widget home, {double w = 390, double h = 844, double scale = 1}) async {
  t.view.physicalSize = Size(w, h);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(milliseconds: 300));
  await t.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(fontFamily: 'DM Sans'),
    builder: (c, child) => MediaQuery(
      data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale), disableAnimations: true),
      child: RepaintBoundary(key: _key, child: child!),
    ),
    home: home,
  ));
  await _settle(t);
}

Future<void> _shot(WidgetTester t, String name) async {
  if (_out.isEmpty) return;
  try {
    await precacheAll(t);
  } catch (_) {}
  await _settle(t, 4);
  final ro = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await ro.toImage(pixelRatio: 2);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

List<String> _cut(WidgetTester t) {
  final out = <String>[];
  void visit(RenderObject r) {
    if (r is RenderParagraph && r.didExceedMaxLines) out.add(r.text.toPlainText());
    r.visitChildren(visit);
  }
  visit(t.binding.rootElement!.renderObject!);
  return out;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await setUpHomeRender();
    await loadRoboto();
    await loadDmSans();
    await loadMaterialIcons();
    await setUpOfflineGoogleFonts();
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
  });
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    EarnIntro.debugShow = false;
    final m = EconomyMirror.instance;
    m.live = true;
    m.uid = 'seller';
    m.code = 'SAAAU4938';
  });

  final mid = summary(640, avail: 48.5, pending: 12, life: 96.25, ledger: [
    {'type': 'commission', 'note': 'Word sale commission', 'inr': 6.5, 'status': 'held', 'availableAt': 4102444800000},
    {'type': 'commission', 'note': 'Word sale commission', 'inr': 5, 'status': 'available', 'availableAt': 0},
    {'type': 'commission', 'note': 'Word sale commission', 'inr': 4.25, 'status': 'available', 'availableAt': 0},
    {'type': 'commission', 'note': 'Word sale commission', 'inr': 7, 'status': 'available', 'availableAt': 0},
  ]);

  testWidgets('zero words', (t) async {
    fake(summary(0));
    await _mount(t, const CircleScreen(), h: 1700);
    expect(find.text('0 of 100 words sold · 100 more to become Officer'), findsOneWidget);
    expect(find.text('0%'), findsOneWidget);
    expect(find.text('Assistant Officer'), findsWidgets);
    expect(find.text('15% commission'), findsOneWidget);
    expect(_cut(t), isEmpty);
    await _shot(t, 'earn_zero_words');
  });

  testWidgets('mid progress', (t) async {
    fake(mid);
    await _mount(t, const CircleScreen(), h: 1800);
    expect(find.text('640 of 1000 words sold · 360 more to become Executive Officer II'), findsOneWidget);
    expect(find.text('28%'), findsOneWidget);
    expect(_cut(t), isEmpty);
    await _shot(t, 'earn_mid_progress');
  });

  testWidgets('top level', (t) async {
    fake(summary(3200, avail: 410, pending: 20, life: 900));
    await _mount(t, const CircleScreen(), h: 1700);
    expect(find.text('3200 words sold · top level reached'), findsOneWidget);
    expect(find.text('100%'), findsOneWidget);
    expect(_cut(t), isEmpty);
    await _shot(t, 'earn_top_level');
  });

  for (final (name, s) in [('zero', summary(0)), ('mid', mid)]) {
    testWidgets('360 x1.3 $name', (t) async {
      fake(s);
      await _mount(t, const CircleScreen(), w: 360, h: 2300, scale: 1.3);
      expect(t.takeException(), isNull);
      expect(_cut(t), isEmpty);
      await _shot(t, name == 'zero' ? 'earn_360_x1.3' : 'earn_360_x1.3_mid');
    });
  }

  testWidgets('withdraw sheet + copy/share', (t) async {
    fake(summary(0));
    await _mount(t, const CircleScreen(), h: 1000);
    String? copied;
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (c) async {
      if (c.method == 'Clipboard.setData') copied = (c.arguments as Map)['text'] as String?;
      return null;
    });
    await t.scrollUntilVisible(find.byKey(const ValueKey('earn-copy-link')), 300, scrollable: find.byType(Scrollable).first);
    await t.tap(find.byKey(const ValueKey('earn-copy-link')));
    await _settle(t);
    expect(copied, 'https://nowssb.com/w/app?r=SAAAU4938');
    await t.scrollUntilVisible(find.byKey(const ValueKey('earn-share-tile')), 300, scrollable: find.byType(Scrollable).first);
    await t.tap(find.byKey(const ValueKey('earn-share-tile')));
    await _settle(t);
    expect(t.takeException(), isNull);
    await t.drag(find.byType(ListView).first, const Offset(0, 3000));
    await _settle(t);
    await t.tap(find.byKey(const ValueKey('earn-withdraw')));
    await _settle(t);
    expect(find.byKey(const ValueKey('earn-payout-sheet')), findsOneWidget);
    expect(_cut(t), isEmpty);
    await _shot(t, 'earn_withdraw_sheet');
    await t.tapAt(const Offset(195, 30));
    await _settle(t);
    expect(find.byKey(const ValueKey('earn-payout-sheet')), findsNothing);
  });

  testWidgets('reference: profile practice mind', (t) async {
    await _mount(
        t,
        const Scaffold(
            backgroundColor: Colors.white,
            body: SingleChildScrollView(padding: EdgeInsets.fromLTRB(16, 24, 16, 24), child: ProfileMind(paletteIndex: 4))),
        h: 1000);
    await _shot(t, 'ref_practice_mind');
  });
}
