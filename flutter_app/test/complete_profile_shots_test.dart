// Set up your profile (Ribon, Nov 30): black glass and white, a calm
// picture, the default profile photo with a camera button, only name and
// phone. Fit checks at 360/390 and tablets, text scale 1.0 and 1.3.
// Shots: --dart-define=CP_SHOTS=<dir>.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/profile_photo.dart';
import 'package:nowssb/features/account/complete_profile_page.dart';
import 'package:nowssb/features/account/earn_setup_page.dart';
import 'package:nowssb/features/account/payout_methods.dart';
import 'package:nowssb/features/account/profile_details.dart';
import 'package:nowssb/features/account/referral_capture.dart';
import 'package:nowssb/features/economy/coin_collect.dart';
import 'package:nowssb/features/economy/economy_api.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';
import 'support/test_fonts.dart';

const _out = String.fromEnvironment('CP_SHOTS');
final _key = GlobalKey();

Future<void> _mount(WidgetTester t, Widget home, {double w = 390, double h = 844, double scale = 1, double keyboard = 0}) async {
  t.view.physicalSize = Size(w, h);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(milliseconds: 300));
  await t.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(fontFamily: 'DM Sans', brightness: Brightness.dark),
    builder: (c, child) => MediaQuery(
      data: MediaQuery.of(c).copyWith(
        textScaler: TextScaler.linear(scale),
        padding: const EdgeInsets.only(top: 32, bottom: 16),
        viewInsets: EdgeInsets.only(bottom: keyboard),
        disableAnimations: true,
      ),
      child: RepaintBoundary(key: _key, child: child!),
    ),
    home: home,
  ));
  await _settle(t);
}

Future<void> _settle(WidgetTester t, [int n = 12]) async {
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

Widget _empty() => CompleteProfilePage(uid: 'u1', initial: const ProfileDetails(phoneCountry: 'IN'), onDone: () {}, onSkip: () {});
Widget _filled() => CompleteProfilePage(
      uid: 'u1',
      initial: const ProfileDetails(name: 'Ribon Patil', country: 'IN', phoneCountry: 'IN', phoneNational: '9876543210'),
      onDone: () {},
      onSkip: () {},
    );

const _india = EarnSetupNeeds(country: 'IN', methods: [PayoutMethod.upi], payout: true, friendCode: true);
const _abroad = EarnSetupNeeds(country: 'FR', methods: [PayoutMethod.paypal, PayoutMethod.wise], payout: true, friendCode: true);
Widget _earn(EarnSetupNeeds n, {VoidCallback? onFinish}) => EarnSetupFlow(uid: 'u1', needs: n, name: 'Ribon Patil', onFinish: onFinish ?? () {});
Widget _more({bool pan = true, bool code = true}) => EarnMorePage(
      uid: 'u1',
      askPan: pan,
      askCode: code,
      payout: const {'country': 'IN', 'method': 'upi', 'upi': 'ribon@okhdfcbank', 'legalName': 'Ribon Patil'},
      onDone: () {},
      onSkip: () {},
    );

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
  SharedPreferences.setMockInitialValues({});
  setUpAll(() async {
    await setUpHomeRender();
    await loadRoboto();
    await setUpOfflineGoogleFonts();
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
  });
  setUp(() async {
    ProfilePhoto.debugUrl = ''; // no chosen photo: the default NowssB face
    ProfilePhoto.debugPath = '';
    await ReferralCapture.instance.debugReset();
    await PendingCoins.instance.debugReset();
    PendingCoins.debugAutoShow = () => false;
    ReferralCapture.debugLinks = const Stream<Uri>.empty();
    ReferralCapture.debugInstallReferrer = () async => null;
    EconomyApi.debugHandler = (name, data) async => <String, dynamic>{};
  });
  tearDown(() {
    ProfilePhoto.instance.resetForTest();
    EconomyApi.debugHandler = null;
    ReferralCapture.debugLinks = null;
    ReferralCapture.debugInstallReferrer = null;
    PendingCoins.debugAutoShow = null;
    ProfileDetailsStore.debugSave = null;
  });

  for (final (w, h) in const [(360.0, 780.0), (390.0, 844.0), (1024.0, 768.0), (768.0, 1024.0)]) {
    for (final s in const [1.0, 1.3]) {
      testWidgets('fits at ${w.toInt()}x${h.toInt()}@$s', (t) async {
        for (final page in [_empty(), _filled(), _earn(_india), _earn(_abroad), _more(), _more(pan: false)]) {
          await _mount(t, page, w: w, h: h, scale: s);
          expect(t.takeException(), isNull);
          expect(_cut(t), isEmpty);
        }
        for (final (page, button) in [(_empty(), 'profile-save'), (_earn(_india), 'earn-payout-continue'), (_more(), 'earn-more-continue')]) {
          await _mount(t, page, w: w, h: h, scale: s);
          if (button == 'earn-more-continue') await t.enterText(find.byKey(const Key('earn-friend-code')), 'AB');
          await t.tap(find.byKey(Key(button)));
          await _settle(t);
          expect(t.takeException(), isNull, reason: 'errors shown on $button');
          expect(_cut(t), isEmpty, reason: 'errors shown on $button');
        }
      });
    }
  }

  testWidgets('editing keeps the saved birthday and country', (t) async {
    final saved = <Map<String, dynamic>>[];
    ProfileDetailsStore.debugSave = (uid, d) async => saved.add(d);
    var done = 0;
    await _mount(
      t,
      CompleteProfilePage(
        uid: 'u1',
        editing: true,
        initial: ProfileDetails(name: 'Ribon Patil', country: 'GB', phoneCountry: 'IN', phoneNational: '9876543210', dob: DateTime(1995, 4, 2)),
        onDone: () => done++,
      ),
    );
    expect(find.text('Your details'), findsOneWidget);
    expect(find.byKey(const Key('profile-skip')), findsNothing);
    await t.runAsync(() async {
      await t.tap(find.byKey(const Key('profile-save')));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await t.pump();
    expect(saved.single['dob'], '1995-04-02');
    expect(saved.single['country'], 'GB');
    expect(saved.single['phone'], '+919876543210');
    expect(done, 1);
  });

  testWidgets('a new account takes its country from the calling code', (t) async {
    final saved = <Map<String, dynamic>>[];
    ProfileDetailsStore.debugSave = (uid, d) async => saved.add(d);
    await _mount(t, CompleteProfilePage(uid: 'u1', initial: const ProfileDetails(phoneCountry: 'FR'), onDone: () {}));
    expect(find.text('+33'), findsOneWidget);
    await t.enterText(find.byKey(const Key('profile-name')), 'Ana Ray');
    await t.enterText(find.byKey(const Key('profile-phone')), '612345678');
    await t.runAsync(() async {
      await t.tap(find.byKey(const Key('profile-save')));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await t.pump();
    expect(saved.single['country'], 'FR');
    expect(saved.single['phoneCountry'], 'FR');
  });

  testWidgets('the camera button opens the photo chooser; it closes on an outside tap', (t) async {
    await _mount(t, _empty());
    await t.tap(find.byKey(const Key('profile-photo-edit')));
    await _settle(t);
    expect(find.byKey(const Key('photo-chooser')), findsOneWidget);
    expect(find.byKey(const Key('photo-gallery')), findsOneWidget);
    expect(find.byKey(const Key('photo-camera')), findsOneWidget);
    await t.tapAt(const Offset(20, 60));
    await _settle(t);
    expect(find.byKey(const Key('photo-chooser')), findsNothing);
    // The calling code opens the country list, with codes and no flags.
    await t.tap(find.byKey(const Key('profile-dial')));
    await _settle(t);
    expect(find.byKey(const Key('country-sheet')), findsOneWidget);
    await t.tapAt(const Offset(20, 20));
    await _settle(t);
    expect(find.byKey(const Key('country-sheet')), findsNothing);
  });

  testWidgets('the keyboard does not cover the phone field', (t) async {
    await _mount(t, _empty(), w: 360, h: 700, scale: 1.3, keyboard: 300);
    await t.showKeyboard(find.byKey(const Key('profile-phone')));
    await _settle(t);
    final phone = t.getRect(find.byKey(const Key('profile-phone')));
    expect(phone.bottom, lessThanOrEqualTo(700 - 300), reason: 'phone field above the keyboard');
  });

  group('Set up NowssB Earn', () {
    late List<(String, Map<String, dynamic>)> calls;
    setUp(() {
      calls = [];
      EconomyApi.debugHandler = (name, data) async {
        calls.add((name, Map<String, dynamic>.from(data)));
        if (name == 'attachReferral') return {'attached': true};
        return {'saved': true};
      };
    });

    testWidgets('India: UPI and name, then PAN and friend’s code, all saved on the account', (t) async {
      var done = 0;
      await _mount(t, _earn(_india, onFinish: () => done++));
      expect(find.text('Set up NowssB Earn'), findsOneWidget);
      expect(find.text('UPI ID'), findsOneWidget);
      expect(find.byKey(const Key('setup-choice-PayPal')), findsNothing);
      expect(find.text('Ribon Patil'), findsOneWidget, reason: 'name filled from the profile');
      await t.tap(find.byKey(const Key('earn-payout-continue')));
      await _settle(t);
      expect(find.text('UPI IDs look like name@okhdfcbank.'), findsOneWidget);
      expect(calls, isEmpty);
      await t.enterText(find.byKey(const Key('earn-account')), 'ribon@okhdfcbank');
      await t.runAsync(() async {
        await t.tap(find.byKey(const Key('earn-payout-continue')));
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await _settle(t);
      expect(calls.single.$1, 'savePayoutAccount');
      expect(calls.single.$2, {'country': 'IN', 'method': 'upi', 'legalName': 'Ribon Patil', 'upi': 'ribon@okhdfcbank'});
      expect(find.text('Almost done'), findsOneWidget);
      await t.enterText(find.byKey(const Key('earn-pan')), 'abcde1234f');
      await t.enterText(find.byKey(const Key('earn-friend-code')), 'AB12CD34');
      await t.runAsync(() async {
        await t.tap(find.byKey(const Key('earn-more-continue')));
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await _settle(t);
      expect(calls[1].$1, 'savePayoutAccount');
      expect(calls[1].$2['pan'], 'ABCDE1234F');
      expect(calls[1].$2['upi'], 'ribon@okhdfcbank');
      expect(calls.where((c) => c.$1 == 'attachReferral').single.$2['code'], 'AB12CD34');
      expect(done, 1);
      await t.pump(const Duration(seconds: 2));
    });

    testWidgets('outside India: PayPal or Wise email; with a friend’s link already, one page only', (t) async {
      var done = 0;
      await _mount(t, _earn(const EarnSetupNeeds(country: 'FR', methods: [PayoutMethod.paypal, PayoutMethod.wise], payout: true, friendCode: false), onFinish: () => done++));
      expect(find.text('PayPal email'), findsOneWidget);
      await t.tap(find.byKey(const Key('setup-choice-Wise')));
      await _settle(t, 3);
      expect(find.text('Wise email'), findsOneWidget);
      await t.enterText(find.byKey(const Key('earn-account')), 'Ana@Mail.com');
      await t.runAsync(() async {
        await t.tap(find.byKey(const Key('earn-payout-continue')));
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await _settle(t);
      expect(calls.single.$2, {'country': 'FR', 'method': 'wise', 'legalName': 'Ribon Patil', 'email': 'ana@mail.com'});
      expect(done, 1);
    });

    testWidgets('payout already set: only the friend’s code page; Skip for now is remembered per account', (t) async {
      var done = 0;
      await _mount(t, _earn(const EarnSetupNeeds(country: 'IN', methods: [PayoutMethod.upi], payout: false, friendCode: true), onFinish: () => done++));
      expect(find.text('Invited by a friend?'), findsOneWidget);
      expect(find.byKey(const Key('earn-pan')), findsNothing);
      await t.runAsync(() async {
        await t.tap(find.byKey(const Key('earn-more-skip')));
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await t.pump();
      expect(done, 1);
      expect(await t.runAsync(() => EarnSetupStore.snoozed('u1')), isTrue);
      expect(await t.runAsync(() => EarnSetupStore.snoozed('someone-else')), isFalse);
    });

    testWidgets('needs come from the account', (t) async {
      SharedPreferences.setMockInitialValues({});
      EconomyApi.debugHandler = (name, data) async => {
            'enabled': true,
            'payoutAccount': {'country': '', 'upi': '', 'legalName': '', 'kyc': false},
          };
      final n = await t.runAsync(() => EarnSetupNeeds.load('fresh', country: 'IN'));
      expect(n!.payout, isTrue);
      expect(n.methods, [PayoutMethod.upi]);
      expect(n.friendCode, isTrue);
      EconomyApi.debugHandler = (name, data) async => {
            'enabled': true,
            'payoutAccount': {'country': 'IN', 'upi': 'ri•••@okhdfcbank', 'legalName': 'Ribon', 'kyc': true},
          };
      EconomyMirror.instance.referredBy = 'X';
      expect(await t.runAsync(() => EarnSetupNeeds.load('fresh')), isNull, reason: 'nothing missing');
      EconomyMirror.instance.referredBy = '';
      EconomyApi.debugHandler = (name, data) async => {'enabled': false};
      expect(await t.runAsync(() => EarnSetupNeeds.load('fresh')), isNull, reason: 'Earn off');
    });

    testWidgets('the gate goes from the profile to Earn, then into the app', (t) async {
      ProfileSetupGate.enabled = true;
      ProfileDetailsStore.debugLoad = (uid) async => {'displayName': 'Ribon Patil'};
      ProfileDetailsStore.debugSave = (uid, d) async {};
      EconomyApi.debugHandler = (name, data) async => name == 'earnSummary'
          ? {'enabled': true, 'payoutAccount': {'country': '', 'kyc': false}}
          : {'saved': true};
      await t.pumpWidget(const MaterialApp(home: ProfileSetupGate(uid: 'g1', child: Text('HOME'))));
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await t.pump();
      expect(find.text('Set up your profile'), findsOneWidget);
      await t.runAsync(() async {
        await t.tap(find.byKey(const Key('profile-skip')));
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await t.pump();
      expect(find.text('Set up NowssB Earn'), findsOneWidget);
      await t.runAsync(() async {
        await t.tap(find.byKey(const Key('earn-payout-skip')));
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await t.pump();
      expect(find.text('HOME'), findsOneWidget);
      ProfileDetailsStore.debugLoad = null;
    });
  });

  testWidgets('shots', (t) async {
    if (_out.isEmpty) return;
    debugDisableShadows = false;
    await _mount(t, _empty());
    await _shot(t, '01_default');
    await _mount(t, _filled());
    await _shot(t, '02_filled');
    await _mount(t, _empty());
    await t.tap(find.byKey(const Key('profile-save')));
    await _settle(t);
    await _shot(t, '03_errors');
    await _mount(t, _empty(), w: 360, h: 800, scale: 1.3);
    await _shot(t, '04_default_360_x1.3');
    await _mount(t, _filled(), w: 360, h: 800, scale: 1.3);
    await _shot(t, '05_filled_360_x1.3');
    await _mount(t, _empty());
    await t.tap(find.byKey(const Key('profile-photo-edit')));
    await _settle(t);
    await _shot(t, '06_photo_chooser');
    await _mount(t, _empty());
    await t.tap(find.byKey(const Key('profile-dial')));
    await _settle(t);
    await _shot(t, '07_calling_code_list');
    await _mount(t, _empty(), w: 360, h: 700, scale: 1.3, keyboard: 300);
    await t.showKeyboard(find.byKey(const Key('profile-phone')));
    await _settle(t);
    await _shot(t, '08_keyboard_open_360_x1.3');
    await _mount(t, _filled(), w: 1024, h: 768);
    await _shot(t, '09_tablet_landscape');
    await _mount(t, _filled(), w: 768, h: 1024);
    await _shot(t, '10_tablet_portrait');
    await _mount(t, _earn(_india));
    await _shot(t, '11_earn_payout_india');
    await _mount(t, _earn(_abroad));
    await _shot(t, '12_earn_payout_paypal_wise');
    await _mount(t, _more());
    await _shot(t, '13_earn_pan_and_friend_code');
    await _mount(t, _more(pan: false));
    await _shot(t, '14_earn_friend_code_only');
    await _mount(t, _earn(_india));
    await t.tap(find.byKey(const Key('earn-payout-continue')));
    await _settle(t);
    await _shot(t, '15_earn_payout_errors');
    await _mount(t, _earn(_india), w: 360, h: 800, scale: 1.3);
    await _shot(t, '16_earn_payout_india_360_x1.3');
    await _mount(t, _earn(_abroad), w: 360, h: 800, scale: 1.3);
    await _shot(t, '17_earn_payout_paypal_360_x1.3');
    await _mount(t, _more(), w: 360, h: 800, scale: 1.3);
    await _shot(t, '18_earn_pan_and_code_360_x1.3');
    await _mount(t, _earn(_india), w: 1024, h: 768);
    await _shot(t, '19_earn_tablet_landscape');
    debugDisableShadows = true;
  });
}
