// NowssB Earn setup: the payout country step is the Dec 23 "Select country"
// light slider sheet (8849b533), and global payout methods (Ribon, Dec 28). Shots:
// --dart-define=ECG_SHOTS=<dir>.
import 'dart:io';

import 'package:flutter/services.dart';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/features/account/earn_register_page.dart';
import 'package:nowssb/features/account/profile_details.dart';
import 'package:nowssb/features/earn/earnings_screen.dart';
import 'package:nowssb/features/economy/economy_api.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';
import 'support/test_fonts.dart';

const _out = String.fromEnvironment('ECG_SHOTS');
final _key = GlobalKey();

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
      data: MediaQuery.of(c).copyWith(
        textScaler: TextScaler.linear(scale),
        padding: const EdgeInsets.only(top: 32, bottom: 16),
        disableAnimations: true,
      ),
      child: RepaintBoundary(key: _key, child: child!),
    ),
    home: home,
  ));
  await _settle(t);
}

Future<void> _settle(WidgetTester t, [int n = 14]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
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

void _noOverflow(WidgetTester t) {
  final e = t.takeException();
  expect(e, isNull, reason: '$e');
}

Future<void> _tapKey(WidgetTester t, Key k) async {
  await t.runAsync(() async {
    await t.tap(find.byKey(k));
    await Future<void>.delayed(const Duration(milliseconds: 150));
  });
  await _settle(t);
}

Future<void> _searchAndPick(WidgetTester t, String query, String code) async {
  await t.tap(find.byKey(const Key('country-search-toggle')));
  await _settle(t, 4);
  await t.enterText(find.descendant(of: find.byKey(const Key('country-search')), matching: find.byType(TextField)), query);
  await _settle(t, 6);
  await t.tap(find.byKey(Key('country-$code')));
  await _settle(t, 8);
}

const _saved = ProfileDetails(name: 'Ribon Patil', phoneNational: '9876543210', country: 'IN');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await setUpHomeRender();
    await loadRoboto();
    await setUpOfflineGoogleFonts();
    final emoji = File('/usr/share/fonts/truetype/noto/NotoColorEmoji.ttf');
    if (emoji.existsSync()) {
      await (FontLoader('Noto Color Emoji')..addFont(Future.value(ByteData.sublistView(emoji.readAsBytesSync())))).load();
    }
  });

  late Map<String, Map<String, dynamic>> docs;
  late List<(String, Map<String, dynamic>)> calls;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    docs = {'u1': {'displayName': 'Ribon Patil', 'phone': '+919876543210', 'country': 'IN'}};
    calls = [];
    EarnRegisterGate.enabled = true;
    EarnRegisterState.debugUid = () => 'u1';
    EarnRegisterState.instance
      ..loaded = false
      ..needs = null
      ..openedBefore = false;
    ProfileDetailsStore.debugLoad = (uid) async => docs[uid] ?? <String, dynamic>{};
    ProfileDetailsStore.debugSave = (uid, data) async {
      docs[uid] = {...(docs[uid] ?? {}), ...data, 'profileCompletedAt': 1};
    };
    EconomyApi.debugHandler = (name, data) async {
      calls.add((name, data));
      if (name == 'earnSummary') return {'enabled': true, 'payoutAccount': {'country': '', 'upi': '', 'legalName': '', 'kyc': false}};
      if (name == 'savePayoutAccount') return {'saved': true};
      return <String, dynamic>{};
    };
  });

  tearDown(() {
    ProfileDetailsStore.debugLoad = null;
    ProfileDetailsStore.debugSave = null;
    EarnRegisterState.debugUid = null;
    EconomyApi.debugHandler = null;
  });

  testWidgets('country step renders at 390x844', (t) async {
    await _mount(t, const EarnRegisterPage(needs: EarnRegisterNeeds(uid: 'u1', details: _saved, localName: '')));
    expect(find.byKey(const Key('earn-country-page')), findsOneWidget);
    expect(find.byKey(const Key('country-sheet')), findsOneWidget);
    expect(find.text('Select country'), findsOneWidget);
    expect(find.byKey(const Key('country-wheel')), findsOneWidget);
    expect(find.byKey(const Key('country-currency-pill')), findsOneWidget);
    expect(find.byKey(const Key('country-done')), findsOneWidget);
    expect(find.byKey(const Key('earn-country-bar')), findsNothing, reason: 'the dotted-paper picker is gone');
    _noOverflow(t);
    await _shot(t, 'country_chooser_390');
  });

  testWidgets('country step renders at 360x800 with 1.3x text', (t) async {
    await _mount(t, const EarnRegisterPage(needs: EarnRegisterNeeds(uid: 'u1', details: _saved, localName: '')), w: 360, h: 800, scale: 1.3);
    expect(find.byKey(const Key('earn-country-page')), findsOneWidget);
    _noOverflow(t);
    await _shot(t, 'country_chooser_360_1.3x');
    await t.tap(find.byKey(const Key('country-search-toggle')));
    await _settle(t, 4);
    _noOverflow(t);
    await _shot(t, 'country_picker_360_1.3x_search');
  });

  testWidgets('United States shows PayPal, Wise and bank, no UPI and no PAN', (t) async {
    await _mount(t, const EarnRegisterPage(needs: EarnRegisterNeeds(uid: 'u1', details: _saved, localName: '')));
    await _searchAndPick(t, 'United States', 'US');
    expect(find.byKey(const Key('earn-register-method-paypal')), findsOneWidget);
    expect(find.byKey(const Key('earn-register-method-wise')), findsOneWidget);
    expect(find.byKey(const Key('earn-register-method-us_ach')), findsOneWidget);
    expect(find.byKey(const Key('earn-register-method-upi')), findsNothing);
    expect(find.text('United States'), findsOneWidget);
    _noOverflow(t);
    await _shot(t, 'payout_global_390');
    await t.tap(find.byKey(const Key('earn-register-method-paypal')));
    await _settle(t, 3);
    await t.enterText(find.byKey(const Key('earn-register-account')), 'ribon@example.com');
    await _tapKey(t, const ValueKey('earn-register-next'));
    final save = calls.where((c) => c.$1 == 'savePayoutAccount').toList();
    expect(save, isNotEmpty);
    expect(save.first.$2['country'], 'US');
    expect(save.first.$2['method'], 'paypal');
    expect(save.first.$2['email'], 'ribon@example.com');
    expect(find.byKey(const Key('earn-register-pan')), findsNothing, reason: 'PAN is India only');
  });

  testWidgets('Finland shows IBAN bank, PayPal and Wise; Japan shows SWIFT bank transfer', (t) async {
    await _mount(t, const EarnRegisterPage(needs: EarnRegisterNeeds(uid: 'u1', details: _saved, localName: '')));
    await _searchAndPick(t, 'Finland', 'FI');
    expect(find.byKey(const Key('earn-register-method-iban')), findsOneWidget);
    expect(find.byKey(const Key('earn-register-method-paypal')), findsOneWidget);
    expect(find.byKey(const Key('earn-register-method-wise')), findsOneWidget);
    expect(find.byKey(const Key('earn-register-method-upi')), findsNothing);

    await _mount(t, const EarnRegisterPage(needs: EarnRegisterNeeds(uid: 'u1', details: _saved, localName: '')));
    await _searchAndPick(t, 'Japan', 'JP');
    expect(find.byKey(const Key('earn-register-method-swift')), findsOneWidget);
    expect(find.byKey(const Key('earn-register-method-upi')), findsNothing);
    await t.tap(find.byKey(const Key('earn-register-method-swift')));
    await _settle(t, 3);
    expect(find.text('SWIFT / BIC'), findsOneWidget);
    await t.enterText(find.byKey(const Key('earn-register-account')), '1234567890');
    await t.enterText(find.byKey(const Key('earn-register-bank-code')), 'BOTKJPJT');
    await _tapKey(t, const ValueKey('earn-register-next'));
    final save = calls.where((c) => c.$1 == 'savePayoutAccount').toList();
    expect(save.last.$2['country'], 'JP');
    expect(save.last.$2['method'], 'swift');
    expect(save.last.$2['bic'], 'BOTKJPJT');
  });

  testWidgets('India shows UPI with bank, PayPal and Wise, then the PAN step', (t) async {
    await _mount(t, const EarnRegisterPage(needs: EarnRegisterNeeds(uid: 'u1', details: _saved, localName: '')));
    await _tapKey(t, const Key('country-done'));
    expect(find.byKey(const Key('earn-register-method-upi')), findsOneWidget);
    expect(find.byKey(const Key('earn-register-method-bank_in')), findsOneWidget);
    expect(find.byKey(const Key('earn-register-method-paypal')), findsOneWidget);
    expect(find.byKey(const Key('earn-register-method-wise')), findsOneWidget);
    _noOverflow(t);
    await _shot(t, 'payout_india_390');
    await t.enterText(find.byKey(const Key('earn-register-account')), 'ribon@okhdfcbank');
    await _tapKey(t, const ValueKey('earn-register-next'));
    final save = calls.where((c) => c.$1 == 'savePayoutAccount').toList();
    expect(save.first.$2['country'], 'IN');
    expect(save.first.$2['method'], 'upi');
    expect(find.byKey(const Key('earn-register-pan')), findsOneWidget);
  });

  testWidgets('closing the sheet on the first step leaves registration (skip)', (t) async {
    await _mount(t, const EarningsScreen());
    expect(find.byKey(const Key('country-sheet')), findsOneWidget);
    await t.tap(find.byKey(const Key('country-back')));
    await _settle(t);
    expect(find.byKey(const Key('country-sheet')), findsNothing);
    expect(find.byKey(const Key('earn-country-page')), findsNothing);
    _noOverflow(t);
  });

  testWidgets('first NowssB Earn open starts on the global country step', (t) async {
    await _mount(t, const EarningsScreen());
    expect(find.byKey(const Key('earn-country-page')), findsOneWidget);
    _noOverflow(t);
  });
}
