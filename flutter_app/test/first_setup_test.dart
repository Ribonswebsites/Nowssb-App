// First-install setup flow tests. Shots: --dart-define=SETUP_SHOTS=<dir>.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/features/notifications/notif_categories.dart';
import 'package:nowssb/features/notifications/notif_prefs.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/first_setup.dart';
import 'package:nowssb/screens/first_setup_minis.dart';
import 'package:nowssb/features/account/referral_capture.dart';
import 'package:nowssb/theme/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/services.dart';

import 'fake_video_platform.dart';
import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';

const _out = String.fromEnvironment('SETUP_SHOTS');
final _key = GlobalKey();

Future<void> _settle(WidgetTester t, [int n = 10]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _mount(WidgetTester t, {double w = 390, double h = 844, double scale = 1}) async {
  t.view.physicalSize = Size(w, h);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(milliseconds: 300));
  await t.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: NwsbTheme.light,
    builder: (c, child) => MediaQuery(
      data: MediaQuery.of(c).copyWith(
        textScaler: TextScaler.linear(scale),
        padding: const EdgeInsets.only(top: 32, bottom: 16),
        disableAnimations: true,
      ),
      child: RepaintBoundary(key: _key, child: child!),
    ),
    home: const FirstSetupGate(child: Scaffold(body: Center(child: Text('APP HOME')))),
  ));
  await _settle(t);
  // Let google_fonts finish loading before the first shot.
  await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 800)));
  await _settle(t, 4);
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

Future<void> _tap(WidgetTester t, String key) async {
  await t.tap(find.byKey(ValueKey(key)));
  await _settle(t, 16);
}

Future<SharedPreferences> _reload() async {
  final p = await SharedPreferences.getInstance();
  await p.reload();
  return p;
}

void main() {
  setUp(() async {
    await ReferralCapture.instance.debugReset();
  });

  setUpAll(() async {
    await setUpHomeRender();
    await setUpOfflineGoogleFonts();
    // Real DM Sans under the plain family names too, so shots show text.
    final f = ByteData.sublistView(File('test/fonts/DMSans.ttf').readAsBytesSync());
    for (final fam in ['DM Sans', 'DMSans', 'Roboto']) {
      await (FontLoader(fam)..addFont(Future.value(f))).load();
    }
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
  });

  test('fresh install needs setup; an existing install does not', () async {
    SharedPreferences.setMockInitialValues({});
    await Settings.instance.load();
    expect(Settings.instance.needsFirstSetup, isTrue);
    await Settings.instance.load();
    expect(Settings.instance.needsFirstSetup, isTrue);

    SharedPreferences.setMockInitialValues({'nwsb_has_launched': true});
    await Settings.instance.load();
    expect(Settings.instance.needsFirstSetup, isFalse);
    expect((await _reload()).getBool('nwsb_first_setup_done'), isTrue);
  });

  testWidgets('shows on first launch, Next and Back move, finish applies NowssB home', (t) async {
    SharedPreferences.setMockInitialValues({});
    await Settings.instance.load();
    await _mount(t);
    await _settle(t, 4);
    expect(find.text('Choose your look'), findsOneWidget);
    expect(find.text('APP HOME'), findsNothing);
    expect(find.byKey(const ValueKey('setup-back')), findsNothing);

    await _tap(t, 'setup-look-sculpt');
    expect(Settings.instance.topPicksSkin, isTrue);

    await _tap(t, 'setup-next');
    expect(find.text('What should we call you?'), findsOneWidget);
    await t.enterText(find.byKey(const ValueKey('setup-name')), 'Ribon');
    await _tap(t, 'setup-next');
    expect(find.text('Have a reference link?'), findsOneWidget);
    await t.enterText(find.byKey(const ValueKey('setup-reference')), 'https://nowssb.com/w/app?r=AB12CD34');
    await _tap(t, 'setup-next');
    expect(find.text('Listen, then speak'), findsOneWidget);
    expect(find.byKey(const ValueKey('setup-back')), findsOneWidget);
    await _shot(t, 'setup-4-listen-then-speak-390');

    await _tap(t, 'setup-back');
    expect(find.text('Have a reference link?'), findsOneWidget);

    await _tap(t, 'setup-next');
    await _tap(t, 'setup-next');
    expect(find.text('Your daily routine'), findsOneWidget);
    await _shot(t, 'setup-5-your-daily-routine-390');

    await t.tap(find.byKey(const ValueKey('setup-reminder')));
    await _settle(t, 4);
    await _shot(t, 'setup-5-reminder-off-390');

    await _tap(t, 'setup-next');
    expect(find.text('APP HOME'), findsOneWidget);
    expect(Settings.instance.needsFirstSetup, isFalse);
    final p = await _reload();
    expect(p.getBool('nwsb_first_setup_done'), isTrue);
    expect(p.getBool('nwsb_home_mode') ?? false, isFalse);
    expect(Settings.instance.topPicksSkin, isTrue);
    await NotifPrefs.instance.load(fresh: true);
    expect(NotifPrefs.instance.isOn(NotifCategories.wordOfDay), isFalse);
    expect(p.getString('nowssb_name'), 'Ribon');
    expect(p.getString('nwsb_ref_pending_code'), 'AB12CD34');
    expect(p.getString('nwsb_ref_pending_source'), 'typed');

    await Settings.instance.load();
    expect(Settings.instance.needsFirstSetup, isFalse);
    await _mount(t);
    expect(find.text('APP HOME'), findsOneWidget);
  });

  testWidgets('page 1 shots once fonts are ready', (t) async {
    SharedPreferences.setMockInitialValues({});
    await Settings.instance.load();
    await _mount(t);
    await _shot(t, 'setup-1-choose-your-look-390');
    await _tap(t, 'setup-look-sculpt');
    await _shot(t, 'setup-1-nowssb-home-picked-390');
  });

  testWidgets('picking Simple home persists it', (t) async {
    SharedPreferences.setMockInitialValues({});
    await Settings.instance.load();
    await _mount(t);
    await _tap(t, 'setup-look-sculpt');
    await _tap(t, 'setup-look-simple');
    expect(Settings.instance.fashionHome, isFalse);
    for (var i = 0; i < 5; i++) {
      await _tap(t, 'setup-next');
    }
    expect(find.text('APP HOME'), findsOneWidget);
    final p = await _reload();
    expect(p.getBool('nwsb_home_mode') ?? false, isFalse);
    expect(p.getBool('nwsb_first_setup_done'), isTrue);
    await NotifPrefs.instance.load(fresh: true);
    expect(NotifPrefs.instance.isOn(NotifCategories.wordOfDay), isTrue);
  });

  testWidgets('Skip finishes with the default Simple home', (t) async {
    SharedPreferences.setMockInitialValues({});
    await Settings.instance.load();
    await _mount(t);
    await _tap(t, 'setup-look-sculpt');
    expect(Settings.instance.topPicksSkin, isTrue);
    await _tap(t, 'setup-skip');
    expect(find.text('APP HOME'), findsOneWidget);
    final p = await _reload();
    expect(p.getBool('nwsb_first_setup_done'), isTrue);
    expect(p.getBool('nwsb_home_mode') ?? false, isFalse);
    expect(Settings.instance.fashionHome, isFalse);
  });

  testWidgets('swiping between pages works', (t) async {
    SharedPreferences.setMockInitialValues({});
    await Settings.instance.load();
    await _mount(t);
    await t.fling(find.byType(PageView), const Offset(-320, 0), 1200);
    await _settle(t, 16);
    expect(find.text('What should we call you?'), findsOneWidget);
  });

  testWidgets('invalid reference link shows an error and stays; a bare code is kept', (t) async {
    SharedPreferences.setMockInitialValues({});
    await Settings.instance.load();
    await _mount(t);
    await _tap(t, 'setup-next');
    await _tap(t, 'setup-next');
    expect(find.text('Have a reference link?'), findsOneWidget);
    await t.enterText(find.byKey(const ValueKey('setup-reference')), 'https://example.com/nothing');
    await _tap(t, 'setup-next');
    expect(find.text('Have a reference link?'), findsOneWidget);
    expect(find.byKey(const ValueKey('setup-reference-error')), findsOneWidget);
    await _shot(t, 'setup-3-reference-invalid-390');
    await t.enterText(find.byKey(const ValueKey('setup-reference')), 'zz99yy88');
    await _shot(t, 'setup-3-reference-code-390');
    await _tap(t, 'setup-next');
    expect(find.text('Listen, then speak'), findsOneWidget);
    final p = await _reload();
    expect(p.getString('nwsb_ref_pending_code'), 'ZZ99YY88');
  });

  testWidgets('reference link caught from install is shown; empty is fine', (t) async {
    SharedPreferences.setMockInitialValues({'nwsb_ref_pending_code': 'INST1234', 'nwsb_ref_pending_source': 'install'});
    await Settings.instance.load();
    await _mount(t);
    await _tap(t, 'setup-next');
    await _tap(t, 'setup-next');
    await _settle(t, 4);
    expect(find.text('INST1234'), findsOneWidget);
    expect(find.text('Found from the link you installed with.'), findsOneWidget);
    await _shot(t, 'setup-3-reference-caught-390');
  });

  testWidgets('reminder time can be changed and is saved', (t) async {
    SharedPreferences.setMockInitialValues({});
    await Settings.instance.load();
    await _mount(t);
    for (var i = 0; i < 4; i++) {
      await _tap(t, 'setup-next');
    }
    expect(find.text('Your daily routine'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('setup-reminder-time')));
    await _settle(t, 16);
    expect(find.byType(TimePickerDialog), findsOneWidget);
    await _shot(t, 'setup-5-time-picker-390');
    await t.tap(find.text('OK'));
    await _settle(t, 16);
    await _tap(t, 'setup-next');
    expect(find.text('APP HOME'), findsOneWidget);
    await NotifPrefs.instance.load(fresh: true);
    expect(NotifPrefs.instance.reminder, NotifPrefs.defaultReminder);
  });

  testWidgets('Skip still keeps a valid reference code typed earlier', (t) async {
    SharedPreferences.setMockInitialValues({});
    await Settings.instance.load();
    await _mount(t);
    await _tap(t, 'setup-next');
    await _tap(t, 'setup-next');
    await t.enterText(find.byKey(const ValueKey('setup-reference')), 'SKIP1234');
    await _tap(t, 'setup-skip');
    expect(find.text('APP HOME'), findsOneWidget);
    final p = await _reload();
    expect(p.getString('nwsb_ref_pending_code'), 'SKIP1234');
    expect(p.getBool('nwsb_first_setup_done'), isTrue);
  });

  test('reference text parsing', () {
    expect(referralFromText('ab12cd34'), 'AB12CD34');
    expect(referralFromText('https://nowssb.com/w/app?r=AB12CD34'), 'AB12CD34');
    expect(referralFromText('Join me: https://www.nowssb.com/w/ohayo?ref=QQ11WW22'), 'QQ11WW22');
    expect(referralFromText('nowssb://ref?r=KK22LL33'), 'KK22LL33');
    expect(referralFromText('utm_source=nowssb_ref&nwsb_ref=PP44OO55'), 'PP44OO55');
    expect(referralFromText('https://example.com/?r=AB12CD34'), isNull);
    expect(referralFromText('x'), isNull);
    expect(referralFromText(''), isNull);
  });

  for (final (w, h, scale) in [(390.0, 844.0, 1.0), (360.0, 800.0, 1.3), (320.0, 640.0, 1.3)]) {
    testWidgets('reference step empty and filled shots ${w.toInt()} ${scale}x', (t) async {
      SharedPreferences.setMockInitialValues({});
      await Settings.instance.load();
      await _mount(t, w: w, h: h, scale: scale);
      await _tap(t, 'setup-next');
      await t.enterText(find.byKey(const ValueKey('setup-name')), 'Ribon');
      await _shot(t, 'setup-2-name-filled-${w.toInt()}-${scale}x');
      await _tap(t, 'setup-next');
      expect(find.text('Have a reference link?'), findsOneWidget);
      await _shot(t, 'setup-3-reference-empty-${w.toInt()}-${scale}x');
      await t.enterText(find.byKey(const ValueKey('setup-reference')), 'https://nowssb.com/w/app?r=AB12CD34');
      await _settle(t, 3);
      expect(t.takeException(), isNull);
      expect(_cut(t), isEmpty);
      await _shot(t, 'setup-3-reference-link-filled-${w.toInt()}-${scale}x');
      FocusManager.instance.primaryFocus?.unfocus();
    });
  }

  for (final (w, h, scale) in [(360.0, 800.0, 1.0), (360.0, 800.0, 1.3), (320.0, 640.0, 1.3), (800.0, 1280.0, 1.0), (390.0, 844.0, 1.0)]) {
    testWidgets('fits ${w.toInt()}px at ${scale}x text', (t) async {
      SharedPreferences.setMockInitialValues({});
      await Settings.instance.load();
      await _mount(t, w: w, h: h, scale: scale);
      final tag = '${w.toInt()}-${scale}x';
      for (var i = 0; i < 5; i++) {
        expect(t.takeException(), isNull, reason: 'page ${i + 1} at $tag');
        expect(_cut(t), isEmpty, reason: 'cut text on page ${i + 1} at $tag');
        await _shot(t, 'setup-${i + 1}-$tag');
        if (i < 4) await _tap(t, 'setup-next');
      }
    });
  }

  bool _usesStoreBag(WidgetTester t) {
    bool bag(Object? p) {
      if (p is ResizeImage) return bag(p.imageProvider);
      return p is AssetImage && p.assetName.contains('nowssb-store-mark');
    }
    for (final e in find.byType(Image).evaluate()) {
      if (bag((e.widget as Image).image)) return true;
    }
    for (final e in find.byType(DecoratedBox).evaluate()) {
      final d = (e.widget as DecoratedBox).decoration;
      if (d is BoxDecoration && d.image != null && bag(d.image!.image)) {
        return true;
      }
    }
    return false;
  }

  for (final (w, h, scale) in [(390.0, 844.0, 1.0), (360.0, 800.0, 1.3)]) {
    testWidgets(
        'every setup slide shows a NowssB layout, no Store bag ${w.toInt()} ${scale}x',
        (t) async {
      SharedPreferences.setMockInitialValues({});
      await Settings.instance.load();
      await _mount(t, w: w, h: h, scale: scale);
      final tag = '${w.toInt()}-${scale}x';
      for (var i = 0; i < 5; i++) {
        expect(t.takeException(), isNull, reason: 'page ${i + 1} at $tag');
        expect(_cut(t), isEmpty, reason: 'cut text on page ${i + 1} at $tag');
        expect(_usesStoreBag(t), isFalse,
            reason: 'Store bag image on page ${i + 1} at $tag');
        if (i == 0) {
          expect(find.byType(MiniHomeScreen), findsNWidgets(2));
        }
        if (i == 3) {
          expect(find.byType(MiniPlayerScreen), findsOneWidget);
          expect(find.text('Listening'), findsOneWidget);
          expect(find.text('Practising'), findsOneWidget);
        }
        if (i == 4) {
          expect(find.byType(MiniRoutineScreen), findsOneWidget);
          expect(find.text('My routine'), findsOneWidget);
          for (final ritual in ['Morning', 'Afternoon', 'Evening', 'Night']) {
            expect(find.text(ritual), findsOneWidget);
          }
        }
        if (i < 4) await _tap(t, 'setup-next');
      }
    });
  }
}
