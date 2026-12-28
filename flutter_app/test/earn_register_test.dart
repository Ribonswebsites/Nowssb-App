// Earn registration moved off login (Ribon, Dec 28): login goes straight
// into the app; the first NowssB Earn open asks only the missing Earn
// account details, in the first-install setup styling; a skip leaves a
// Register card BELOW the NowssB Earn content. Someone already signed up
// for NowssB Earn (payout account saved) never sees either. The flow asks
// name/phone (only if missing), then payout (country, method, legal name),
// then India PAN + optional friend's code. Fit at 390 and 360 @ 1.3x text.
// Shots: --dart-define=ER_SHOTS=<dir>.
import 'dart:io';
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

const _out = String.fromEnvironment('ER_SHOTS');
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

/// The payout country step (reel DXzxKD9qUVt) comes before the payout details.
Future<void> _passCountry(WidgetTester t) async {
  if (find.byKey(const Key('earn-country-page')).evaluate().isEmpty) return;
  await t.tap(find.byKey(const ValueKey('earn-register-next')));
  await _settle(t);
}

Future<void> _tapNext(WidgetTester t) async {
  await t.runAsync(() async {
    await t.tap(find.byKey(const ValueKey('earn-register-next')));
    await Future<void>.delayed(const Duration(milliseconds: 150));
  });
  await _settle(t);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await setUpHomeRender();
    await loadRoboto();
    await setUpOfflineGoogleFonts();
  });

  late Map<String, Map<String, dynamic>> docs;
  late List<Map<String, dynamic>> saved;
  late Map<String, dynamic> payoutAccount;
  late List<(String, Map<String, dynamic>)> calls;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    docs = {};
    saved = [];
    calls = [];
    payoutAccount = {'country': '', 'upi': '', 'legalName': '', 'kyc': false};
    EarnRegisterGate.enabled = true;
    EarnRegisterState.debugUid = () => 'u1';
    EarnRegisterState.instance
      ..loaded = false
      ..needs = null
      ..openedBefore = false;
    ProfileDetailsStore.debugLoad = (uid) async => docs[uid] ?? <String, dynamic>{};
    ProfileDetailsStore.debugSave = (uid, data) async {
      saved.add(data);
      docs[uid] = {...(docs[uid] ?? {}), ...data, 'profileCompletedAt': 1};
    };
    EconomyApi.debugHandler = (name, data) async {
      calls.add((name, data));
      if (name == 'earnSummary') return {'enabled': true, 'payoutAccount': payoutAccount};
      if (name == 'savePayoutAccount') {
        payoutAccount = {...payoutAccount, 'country': data['country'], 'legalName': data['legalName'], 'upi': data['upi'] ?? '', 'kyc': data['pan'] != null};
        return {'saved': true};
      }
      return <String, dynamic>{};
    };
  });

  tearDown(() {
    ProfileDetailsStore.debugLoad = null;
    ProfileDetailsStore.debugSave = null;
    EarnRegisterState.debugUid = null;
    EarnRegisterGate.enabled = true;
    EconomyApi.debugHandler = null;
  });

  test('login no longer routes to Set up your profile', () {
    final src = File('lib/screens/auth_gate.dart').readAsStringSync();
    expect(src.contains('ProfileSetupGate('), isFalse);
    expect(src.contains('CompleteProfilePage('), isFalse);
  });

  testWidgets('first NowssB Earn open asks only the missing phone when the name is saved', (t) async {
    docs['u1'] = {'displayName': 'Ribon Patil'};
    await _mount(t, const EarningsScreen());
    expect(find.byKey(const Key('earn-register-page')), findsOneWidget);
    expect(find.text('Set up your profile'), findsNothing);
    expect(find.byKey(const Key('earn-register-name')), findsNothing, reason: 'name already filled');
    expect(find.byKey(const Key('earn-register-saved-name')), findsOneWidget);
    expect(find.text('Ribon Patil'), findsOneWidget);
    expect(find.byKey(const Key('earn-register-phone')), findsOneWidget);
    expect(find.byKey(const Key('profile-photo')), findsNothing, reason: 'no avatar / letter circle');
    _noOverflow(t);
    await _shot(t, 'earn_register_390');
  });

  testWidgets('name from the first-install setup counts as filled', (t) async {
    SharedPreferences.setMockInitialValues({'nowssb_name': 'Ribon Patil'});
    await _mount(t, const EarningsScreen());
    expect(find.byKey(const Key('earn-register-page')), findsOneWidget);
    expect(find.byKey(const Key('earn-register-name')), findsNothing);
    expect(find.text('Ribon Patil'), findsOneWidget);
  });

  testWidgets('nothing saved: asks name and phone, then moves on to the payout step', (t) async {
    await _mount(t, const EarningsScreen());
    expect(find.byKey(const Key('earn-register-name')), findsOneWidget);
    expect(find.byKey(const Key('earn-register-phone')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('earn-register-next')));
    await _settle(t, 3);
    expect(find.text('Enter your name (at least 2 letters).'), findsOneWidget);
    await t.enterText(find.byKey(const Key('earn-register-name')), 'Ana Ray');
    await t.enterText(find.byKey(const Key('earn-register-phone')), '9876543210');
    await _tapNext(t);
    expect(saved.single['displayName'], 'Ana Ray');
    expect(saved.single['phone'], '+19876543210');
    expect(find.byKey(const Key('earn-country-page')), findsOneWidget, reason: 'country step follows');
    await _passCountry(t);
    expect(find.byKey(const Key('earn-register-account')), findsOneWidget, reason: 'payout step follows');
    expect(find.byKey(const Key('earn-register-card')), findsNothing);
  });

  testWidgets('name + phone saved but no payout account: still asks where to send the money', (t) async {
    docs['u1'] = {'displayName': 'Ribon Patil', 'phone': '+919876543210', 'country': 'IN'};
    await _mount(t, const EarningsScreen());
    expect(find.byKey(const Key('earn-country-page')), findsOneWidget);
    await _passCountry(t);
    expect(find.byKey(const Key('earn-register-page')), findsOneWidget);
    expect(find.byKey(const Key('earn-register-name')), findsNothing);
    expect(find.byKey(const Key('earn-register-phone')), findsNothing);
    expect(find.byKey(const Key('earn-register-country')), findsOneWidget);
    expect(find.byKey(const Key('earn-register-holder')), findsOneWidget);
  });

  testWidgets('skip leaves a Register card BELOW the Earn header and content', (t) async {
    docs['u1'] = {'displayName': 'Ribon Patil'};
    await _mount(t, const EarningsScreen());
    expect(find.byKey(const Key('earn-register-page')), findsOneWidget);
    await t.tap(find.byKey(const Key('earn-register-skip')));
    await _settle(t);
    expect(find.byKey(const Key('earn-register-page')), findsNothing);
    final card = find.byKey(const Key('earn-register-card'));
    final header = find.byKey(const ValueKey('earn-v2-tab-earn'));
    // At the top of NowssB Earn the header shows and the Register card is
    // not above it (it is further down the list, below the Earn content).
    expect(header, findsOneWidget);
    expect(card, findsNothing, reason: 'Register card must not sit at the top');
    await t.scrollUntilVisible(card, 300, scrollable: find.byType(Scrollable).first);
    await t.drag(find.byType(ListView).first, const Offset(0, -600));
    await _settle(t, 4);
    expect(card, findsOneWidget);
    expect(find.text('Register'), findsOneWidget);
    final disclaimer = find.byKey(const ValueKey('earn-disclaimer'));
    expect(disclaimer, findsOneWidget);
    expect(t.getTopLeft(card).dy, greaterThan(t.getBottomLeft(disclaimer).dy - 1), reason: 'below the main Earn cards');
    // Tall capture so the Earn / Score / Records header and the Register
    // card below the Earn content show together.
    final prefs = await SharedPreferences.getInstance();
    final kept = <String, Object>{for (final k in prefs.getKeys()) if (prefs.get(k) != null) k: prefs.get(k)!};
    SharedPreferences.setMockInitialValues(kept);
    EarnRegisterState.instance
      ..loaded = false
      ..needs = null
      ..openedBefore = false;
    await _mount(t, const EarningsScreen(), h: 1700);
    expect(find.byKey(const Key('earn-register-page')), findsNothing);
    expect(header, findsOneWidget);
    expect(card, findsOneWidget);
    expect(t.getTopLeft(card).dy, greaterThan(t.getBottomLeft(header).dy));
    await _shot(t, 'earn_page_register_below_390');

    // Opening Earn again does not pop registration up by itself.
    await _mount(t, const EarningsScreen());
    expect(find.byKey(const Key('earn-register-page')), findsNothing);
    expect(header, findsOneWidget);
    expect(card, findsNothing, reason: 'not at the top');
    await t.scrollUntilVisible(card, 300, scrollable: find.byType(Scrollable).first);
    await _settle(t, 4);
    expect(card, findsOneWidget);

    await t.ensureVisible(find.byKey(const Key('earn-register-button')));
    await _settle(t, 3);
    await t.tap(find.byKey(const Key('earn-register-button')));
    await _settle(t);
    expect(find.byKey(const Key('earn-register-page')), findsOneWidget);
  });

  testWidgets('already signed up on the server (KYC): no popup and no Register card', (t) async {
    SharedPreferences.setMockInitialValues({'nwsb_earn_register_opened_u1': true});
    payoutAccount = {'country': 'IN', 'upi': 'ri•••@okhdfc', 'legalName': 'Ribon Patil', 'kyc': true};
    docs['u1'] = {'displayName': 'Ribon Patil'};
    await _mount(t, const EarningsScreen());
    expect(find.byKey(const Key('earn-register-page')), findsNothing);
    expect(find.byKey(const Key('earn-register-card')), findsNothing);
    expect(find.byKey(const ValueKey('nowssb-earn-v2')), findsOneWidget);
    await _shot(t, 'earn_page_signed_up_390');
  });

  testWidgets('payout account already saved (UPI, PAN pending): counts as signed up', (t) async {
    SharedPreferences.setMockInitialValues({'nwsb_earn_register_opened_u1': true});
    payoutAccount = {'country': 'IN', 'upi': 'ri•••@okhdfc', 'legalName': 'Ribon Patil', 'kyc': false};
    await _mount(t, const EarningsScreen());
    expect(find.byKey(const Key('earn-register-page')), findsNothing);
    expect(find.byKey(const Key('earn-register-card')), findsNothing);
  });

  testWidgets('full flow: payout, PAN and optional friend code; finishes and hides the card', (t) async {
    docs['u1'] = {'displayName': 'Ribon Patil', 'phone': '+919876543210', 'country': 'IN'};
    await _mount(t, const EarningsScreen());
    await _passCountry(t);
    expect(find.byKey(const Key('earn-register-account')), findsOneWidget);
    expect(find.text('Ribon Patil'), findsOneWidget, reason: 'legal name prefilled');
    await _shot(t, 'earn_register_payout_390');
    await t.enterText(find.byKey(const Key('earn-register-account')), 'ribon@okhdfcbank');
    await _tapNext(t);
    final save = calls.where((c) => c.$1 == 'savePayoutAccount').toList();
    expect(save, isNotEmpty);
    expect(save.first.$2['upi'], 'ribon@okhdfcbank');
    expect(save.first.$2['legalName'], 'Ribon Patil');
    expect(find.byKey(const Key('earn-register-pan')), findsOneWidget);
    expect(find.byKey(const Key('earn-register-friend-code')), findsOneWidget);
    await t.enterText(find.byKey(const Key('earn-register-pan')), 'ABCDE1234F');
    await _tapNext(t);
    expect(find.byKey(const Key('earn-register-page')), findsNothing);
    final panSave = calls.where((c) => c.$1 == 'savePayoutAccount').last;
    expect(panSave.$2['pan'], 'ABCDE1234F');
    expect(find.byKey(const Key('earn-register-card')), findsNothing);

    await _mount(t, const EarningsScreen());
    expect(find.byKey(const Key('earn-register-page')), findsNothing);
    expect(find.byKey(const Key('earn-register-card')), findsNothing);
  });

  testWidgets('bank account in India asks account number + IFSC', (t) async {
    payoutAccount = {'country': 'IN', 'kyc': false, 'methods': ['upi', 'bank_in']};
    docs['u1'] = {'displayName': 'Ribon Patil', 'phone': '+919876543210', 'country': 'IN'};
    await _mount(t, const EarningsScreen());
    await _passCountry(t);
    await t.tap(find.byKey(const Key('earn-register-method-bank_in')));
    await _settle(t, 3);
    expect(find.byKey(const Key('earn-register-account2')), findsOneWidget);
    expect(find.byKey(const Key('earn-register-bank-code')), findsOneWidget);
    expect(find.text('IFSC'), findsOneWidget);
    _noOverflow(t);
  });

  for (final (w, h, s) in [(390.0, 844.0, 1.0), (360.0, 780.0, 1.3), (360.0, 640.0, 1.3)]) {
    testWidgets('clean layout at ${w.toInt()}px, text ${s}x', (t) async {
      await _mount(
        t,
        const EarnRegisterPage(needs: EarnRegisterNeeds(uid: 'u1', details: ProfileDetails(), localName: '')),
        w: w,
        h: h,
        scale: s,
      );
      _noOverflow(t);
      expect(find.byKey(const Key('earn-register-name')), findsOneWidget);
      expect(find.byKey(const Key('earn-register-phone')), findsOneWidget);
      await _shot(t, 'earn_register_empty_${w.toInt()}x${h.toInt()}_${s}x');

      await _mount(
        t,
        const EarnRegisterPage(needs: EarnRegisterNeeds(uid: 'u1', details: ProfileDetails(name: 'Ribon Patil'), localName: '')),
        w: w,
        h: h,
        scale: s,
      );
      _noOverflow(t);
      await _shot(t, 'earn_register_phone_only_${w.toInt()}x${h.toInt()}_${s}x');

      await _mount(
        t,
        const EarnRegisterPage(
          needs: EarnRegisterNeeds(
            uid: 'u1',
            details: ProfileDetails(name: 'Ribon Patil', phoneNational: '9876543210', country: 'IN'),
            localName: '',
            serverMethods: ['upi', 'bank_in'],
          ),
        ),
        w: w,
        h: h,
        scale: s,
      );
      _noOverflow(t);
      expect(find.byKey(const Key('earn-country-page')), findsOneWidget);
      await _passCountry(t);
      _noOverflow(t);
      expect(find.byKey(const Key('earn-register-country')), findsOneWidget);
      expect(find.byKey(const Key('earn-register-holder')), findsOneWidget);
      await _shot(t, 'earn_register_payout_${w.toInt()}x${h.toInt()}_${s}x');
    });
  }
}
