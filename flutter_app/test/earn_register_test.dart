// Earn registration moved off login (Ribon, Dec 28): login goes straight
// into the app; the first NowssB Earn open asks only the missing Earn
// account details, in the first-install setup styling; a skip leaves a
// Register card on NowssB Earn. Fit at 390 and 360 @ 1.3x text.
// Shots: --dart-define=ER_SHOTS=<dir>.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/features/account/earn_register_page.dart';
import 'package:nowssb/features/account/profile_details.dart';
import 'package:nowssb/features/earn/earnings_screen.dart';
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await setUpHomeRender();
    await loadRoboto();
    await setUpOfflineGoogleFonts();
  });

  late Map<String, Map<String, dynamic>> docs;
  late List<Map<String, dynamic>> saved;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    docs = {};
    saved = [];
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
  });

  tearDown(() {
    ProfileDetailsStore.debugLoad = null;
    ProfileDetailsStore.debugSave = null;
    EarnRegisterState.debugUid = null;
    EarnRegisterGate.enabled = true;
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
    expect(find.text('your profile'), findsNothing);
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

  testWidgets('nothing saved: asks name and phone, saves, and Earn opens', (t) async {
    await _mount(t, const EarningsScreen());
    expect(find.byKey(const Key('earn-register-name')), findsOneWidget);
    expect(find.byKey(const Key('earn-register-phone')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('earn-register-next')));
    await _settle(t, 3);
    expect(find.text('Enter your name (at least 2 letters).'), findsOneWidget);
    await t.enterText(find.byKey(const Key('earn-register-name')), 'Ana Ray');
    await t.enterText(find.byKey(const Key('earn-register-phone')), '9876543210');
    await t.runAsync(() async {
      await t.tap(find.byKey(const ValueKey('earn-register-next')));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await _settle(t);
    expect(saved.single['displayName'], 'Ana Ray');
    expect(saved.single['phone'], '+19876543210');
    expect(find.byKey(const Key('earn-register-page')), findsNothing);
    expect(find.byKey(const Key('earn-register-card')), findsNothing);
  });

  testWidgets('already filled: NowssB Earn opens straight away', (t) async {
    docs['u1'] = {'displayName': 'Ribon Patil', 'phone': '+919876543210', 'country': 'IN'};
    await _mount(t, const EarningsScreen());
    expect(find.byKey(const Key('earn-register-page')), findsNothing);
    expect(find.byKey(const Key('earn-register-card')), findsNothing);
    expect(find.byKey(const ValueKey('nowssb-earn-v2')), findsOneWidget);
  });

  testWidgets('skip leaves a Register card on NowssB Earn that reopens registration', (t) async {
    docs['u1'] = {'displayName': 'Ribon Patil'};
    await _mount(t, const EarningsScreen());
    expect(find.byKey(const Key('earn-register-page')), findsOneWidget);
    await t.tap(find.byKey(const Key('earn-register-skip')));
    await _settle(t);
    expect(find.byKey(const Key('earn-register-page')), findsNothing);
    expect(find.byKey(const Key('earn-register-card')), findsOneWidget);
    expect(find.text('Register'), findsOneWidget);
    await _shot(t, 'earn_register_card_390');

    // Opening Earn again does not pop registration up by itself.
    await _mount(t, const EarningsScreen());
    expect(find.byKey(const Key('earn-register-page')), findsNothing);
    expect(find.byKey(const Key('earn-register-card')), findsOneWidget);

    await t.tap(find.byKey(const Key('earn-register-button')));
    await _settle(t);
    expect(find.byKey(const Key('earn-register-page')), findsOneWidget);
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
    });
  }
}
