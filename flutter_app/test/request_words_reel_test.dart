// Rebuilt Request Words (DYCp1ScDMvB dark glass look) + prepaid checkout.
// flutter test test/request_words_reel_test.dart --dart-define=RW_SHOTS=/workspace/team-plan/shots/request_words
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/word_requests.dart';
import 'package:nowssb/features/economy/economy_api.dart';
import 'package:nowssb/screens/store/request_words.dart';
import 'package:nowssb/widgets/colored_split_promo_banner.dart';
import 'package:nowssb/screens/player_dycp_kit.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';
import 'support/test_fonts.dart';

const _out = String.fromEnvironment('RW_SHOTS');
final _capKey = GlobalKey();

void main() {
  setUpAll(() async {
    await setUpHomeRender();
    await loadRoboto();
    await setUpOfflineGoogleFonts();
    for (final name in const ['Outfit', 'DM Sans']) {
      final l = FontLoader(name);
      var any = false;
      for (final w in const ['Light', 'Regular', 'Medium', 'SemiBold', 'Bold']) {
        final file = File('assets/google_fonts/${name.replaceAll(' ', '')}-$w.ttf');
        if (file.existsSync()) {
          l.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
          any = true;
        }
      }
      if (any) await l.load();
    }
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    WordRequestStore.instance.debugReset();
    RequestWordsScreen.debugSignedIn = null;
    RequestWordsScreen.debugPay = null;
  });

  Future<void> snap(WidgetTester t, String name) async {
    if (_out.isEmpty) return;
    final ro = _capKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    await t.runAsync(() async {
      final img = await ro.toImage(pixelRatio: 2);
      final b = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$_out/$name.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(b!.buffer.asUint8List());
    });
  }

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 120));
      await t.runAsync(() => Future.delayed(const Duration(milliseconds: 30)));
    }
    await t.pump(const Duration(milliseconds: 200));
  }

  Widget app() => MaterialApp(
        debugShowCheckedModeBanner: false,
        builder: (c, ch) => RepaintBoundary(key: _capKey, child: ch ?? const SizedBox()),
        home: const RequestWordsScreen(),
      );

  Future<void> seed(List<Map<String, dynamic>> rows) async {
    SharedPreferences.setMockInitialValues({'nwsb_word_requests_v1': jsonEncode(rows)});
  }

  for (final spec in const [
    (name: '390x844', w: 390.0, h: 844.0),
    (name: '360x800', w: 360.0, h: 800.0),
  ]) {
    testWidgets('Request Words reel UI, no promo banner, no overflow at ${spec.name}', (t) async {
      t.view.physicalSize = Size(spec.w, spec.h);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(app());
      await settle(t);
      expect(t.takeException(), isNull);
      expect(find.byKey(const ValueKey('request-words-page')), findsOneWidget);
      expect(find.text('Request Words'), findsOneWidget);
      expect(find.byType(DycpBackdrop), findsOneWidget);
      expect(find.byType(DycpHeader), findsOneWidget);
      expect(find.byType(DycpHeroTitle), findsOneWidget);
      expect(find.byKey(const ValueKey('request-words-hero-visual')), findsOneWidget);
      await t.scrollUntilVisible(find.byType(DycpGlowButton), 200, scrollable: find.byType(Scrollable).first);
      await settle(t);
      expect(find.byType(DycpGlowCard), findsOneWidget);
      expect(find.byType(DycpGlowButton), findsOneWidget);
      await t.drag(find.byType(CustomScrollView), const Offset(0, 1200));
      await settle(t);
      final page = t.widget<Scaffold>(find.byKey(const ValueKey('request-words-page')));
      expect(page.backgroundColor, kDycpBg);
      expect(find.byKey(const ValueKey('request-words-type-word')), findsOneWidget);
      expect(find.byKey(const ValueKey('request-words-type-meaning')), findsOneWidget);
      expect(find.byKey(const ValueKey('request-words-checkout')), findsOneWidget);
      await t.scrollUntilVisible(find.text('Your recent requests'), 300, scrollable: find.byType(Scrollable).first);
      expect(find.text('Your recent requests'), findsOneWidget);
      await t.drag(find.byType(CustomScrollView), const Offset(0, 900));
      await settle(t);
      // Old screen pieces are gone.
      expect(find.text('BUY REQUEST'), findsNothing);
      expect(find.text('Submit Request'), findsNothing);
      expect(find.text('NowssB Store'), findsNothing);
      expect(find.textContaining('Practice your tones'), findsNothing);
      expect(find.byType(ColoredSplitPromoBanner), findsNothing);
      expect(find.textContaining('Google Play'), findsNothing);
      expect(find.textContaining('Apple'), findsNothing);
      await snap(t, 'request-words-${spec.name}');

      await t.tap(find.byKey(const ValueKey('request-words-type-meaning')));
      await settle(t);
      expect(find.text('Request a meaning'), findsOneWidget);
      expect(find.text('Prepaid meaning request'), findsOneWidget);
      expect(t.takeException(), isNull);
      await snap(t, 'request-words-meaning-${spec.name}');

      await t.drag(find.byType(CustomScrollView), const Offset(0, -600));
      await settle(t);
      expect(t.takeException(), isNull);
      await snap(t, 'request-words-meaning-scrolled-${spec.name}');
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('recent requests show real status at ${spec.name}', (t) async {
      t.view.physicalSize = Size(spec.w, spec.h);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await seed([
        {'id': 'wr_3', 'word': 'Ananda', 'notes': 'Sanskrit', 'createdAt': '2026-12-27T10:00:00', 'kind': 'meaning', 'paid': true, 'price': 99},
        {'id': 'wr_2', 'word': 'Serenity', 'notes': '', 'createdAt': '2026-12-26T10:00:00', 'kind': 'word', 'paid': true, 'price': 99, 'fulfilled': true},
        {'id': 'wr_1', 'word': 'Komorebi', 'notes': 'Japanese', 'createdAt': '2026-12-25T10:00:00', 'kind': 'word', 'paid': true, 'price': 99},
      ]);
      // Force reload of the singleton from prefs.
      await t.runAsync(() async {
        final p = await SharedPreferences.getInstance();
        await p.setString('nwsb_word_requests_v1', jsonEncode([
          {'id': 'wr_3', 'word': 'Ananda', 'notes': 'Sanskrit', 'createdAt': '2026-12-27T10:00:00', 'kind': 'meaning', 'paid': true, 'price': 99},
          {'id': 'wr_2', 'word': 'Serenity', 'notes': '', 'createdAt': '2026-12-26T10:00:00', 'kind': 'word', 'paid': true, 'price': 99, 'fulfilled': true},
          {'id': 'wr_1', 'word': 'Komorebi', 'notes': 'Japanese', 'createdAt': '2026-12-25T10:00:00', 'kind': 'word', 'paid': true, 'price': 99},
        ]));
      });
      await t.pumpWidget(app());
      await settle(t);
      await t.drag(find.byType(CustomScrollView), const Offset(0, -700));
      await settle(t);
      expect(t.takeException(), isNull);
      await snap(t, 'request-words-recent-${spec.name}');
      await t.pumpWidget(const SizedBox());
    });
  }

  testWidgets('empty word is refused before any payment', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    RequestWordsScreen.debugSignedIn = true;
    var paid = 0;
    RequestWordsScreen.debugPay = (_) async {
      paid++;
      return {};
    };
    await t.pumpWidget(app());
    await settle(t);
    await t.drag(find.byType(CustomScrollView), const Offset(0, -500));
    await settle(t);
    await t.tap(find.byKey(const ValueKey('request-words-pay')));
    await settle(t);
    expect(paid, 0);
    expect(find.byKey(const ValueKey('request-words-error')), findsOneWidget);
  });

  testWidgets('signed out sees Sign in to pay and nothing is charged', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    RequestWordsScreen.debugSignedIn = false;
    var paid = 0;
    RequestWordsScreen.debugPay = (_) async {
      paid++;
      return {};
    };
    await t.pumpWidget(app());
    await settle(t);
    expect(find.text('Sign in to pay'), findsOneWidget);
    expect(find.text('Pay now'), findsNothing);
    expect(paid, 0);
  });

  testWidgets('prepaid Pay now charges the request item, then sends it to admin', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    RequestWordsScreen.debugSignedIn = true;
    final calls = <Map<String, dynamic>>[];
    RequestWordsScreen.debugPay = (c) async {
      calls.add(c);
      return {'ok': true};
    };
    await t.pumpWidget(app());
    await settle(t);
    expect(find.text('Pay now'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('request-words-type-meaning')));
    await settle(t);
    await t.enterText(find.byKey(const ValueKey('request-words-word-field')), 'Ananda');
    await t.enterText(find.byKey(const ValueKey('request-words-notes-field')), 'Sanskrit');
    await t.drag(find.byType(CustomScrollView), const Offset(0, -500));
    await settle(t);
    await t.tap(find.byKey(const ValueKey('request-words-pay')));
    await settle(t);
    expect(calls, hasLength(1));
    final items = calls.single['items'] as List;
    expect((items.single as Map)['id'], 'request:meaning');
    expect(((items.single as Map)['price'] as num) > 0, isTrue);
    final mine = WordRequestStore.instance.items.where((r) => r.word == 'Ananda').toList();
    expect(mine, isNotEmpty);
    expect(mine.first.paid, isTrue);
    expect(mine.first.kind, 'meaning');
    expect(find.byKey(const ValueKey('request-words-done')), findsOneWidget);
    await t.drag(find.byType(CustomScrollView), const Offset(0, -700));
    await settle(t);
    expect(find.text('Paid · In review'), findsWidgets);
    expect(t.takeException(), isNull);
    await snap(t, 'request-words-paid-390x844');
  });

  testWidgets('a failed payment never files the request', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    RequestWordsScreen.debugSignedIn = true;
    RequestWordsScreen.debugPay = (_) async => throw EconomyException('Payment cancelled.');
    final before = WordRequestStore.instance.items.where((r) => r.word == 'Dharma').length;
    await t.pumpWidget(app());
    await settle(t);
    await t.enterText(find.byKey(const ValueKey('request-words-word-field')), 'Dharma');
    await t.drag(find.byType(CustomScrollView), const Offset(0, -500));
    await settle(t);
    await t.tap(find.byKey(const ValueKey('request-words-pay')));
    await settle(t);
    expect(find.text('Payment cancelled.'), findsOneWidget);
    expect(WordRequestStore.instance.items.where((r) => r.word == 'Dharma').length, before);
  });
}
