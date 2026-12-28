// Request Words, Df7drROjDf6 look, step by step: New request (Step 1 details
// -> Step 2 checkout -> confirmation) and a separate My requests tab.
// flutter test test/request_words_reel_test.dart --dart-define=RW_SHOTS=/workspace/team-plan/shots/request_words_steps
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/word_requests.dart';
import 'package:nowssb/features/economy/economy_api.dart';
import 'package:nowssb/screens/store/request_words.dart';
import 'package:nowssb/widgets/colored_split_promo_banner.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';
import 'support/test_fonts.dart';

const _out = String.fromEnvironment('RW_SHOTS');
final _capKey = GlobalKey();

const _seedRows = [
  {'id': 'wr_3', 'word': 'Ananda', 'notes': 'Sanskrit', 'createdAt': '2026-12-27T10:00:00', 'kind': 'meaning', 'paid': true, 'price': 99},
  {'id': 'wr_2', 'word': 'Serenity', 'notes': '', 'createdAt': '2026-12-26T10:00:00', 'kind': 'word', 'paid': true, 'price': 99, 'fulfilled': true},
  {'id': 'wr_1', 'word': 'Komorebi', 'notes': 'Japanese', 'createdAt': '2026-12-25T10:00:00', 'kind': 'word', 'paid': true, 'price': 99},
];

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

  Future<void> seed() async {
    SharedPreferences.setMockInitialValues({'nwsb_word_requests_v1': jsonEncode(_seedRows)});
    WordRequestStore.instance.debugReset();
  }

  /// Nothing on the step needs scrolling: the scroll view cannot move.
  void expectNoScrollNeeded(WidgetTester t) {
    for (final s in t.stateList<ScrollableState>(find.byType(Scrollable))) {
      expect(s.position.maxScrollExtent, 0, reason: 'step should fit on one screen');
    }
  }

  void expectNoOldPieces() {
    expect(find.text('BUY REQUEST'), findsNothing);
    expect(find.text('Submit Request'), findsNothing);
    expect(find.textContaining('Practice your tones'), findsNothing);
    expect(find.byType(ColoredSplitPromoBanner), findsNothing);
    expect(find.textContaining('Google Play'), findsNothing);
    expect(find.textContaining('Apple'), findsNothing);
  }

  for (final spec in const [
    (name: '390x844', w: 390.0, h: 844.0),
    (name: '360x800', w: 360.0, h: 800.0),
  ]) {
    testWidgets('Step 1 shows only details, fits one screen at ${spec.name}', (t) async {
      t.view.physicalSize = Size(spec.w, spec.h);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await seed();
      await t.pumpWidget(app());
      await settle(t);
      expect(t.takeException(), isNull);
      expect(find.byKey(const ValueKey('request-words-page')), findsOneWidget);
      expect(find.byKey(const ValueKey('request-words-brand')), findsOneWidget);
      expect(find.text('NowssB'), findsOneWidget);
      expect(find.byKey(const ValueKey('request-words-tab-0')), findsOneWidget);
      expect(find.byKey(const ValueKey('request-words-tab-1')), findsOneWidget);
      expect(find.text('New request'), findsOneWidget);
      expect(find.text('My requests'), findsOneWidget);
      expect(find.text('3'), findsOneWidget); // My requests count badge
      expect(find.byKey(const ValueKey('request-words-step1')), findsOneWidget);
      expect(find.text('Step 1 of 2'), findsOneWidget);
      expect(find.byKey(const ValueKey('request-words-type-word')), findsOneWidget);
      expect(find.byKey(const ValueKey('request-words-type-meaning')), findsOneWidget);
      expect(find.byKey(const ValueKey('request-words-word-field')), findsOneWidget);
      expect(find.byKey(const ValueKey('request-words-notes-field')), findsOneWidget);
      expect(find.byKey(const ValueKey('request-words-continue')), findsOneWidget);
      // Not stacked with checkout or history.
      expect(find.byKey(const ValueKey('request-words-checkout')), findsNothing);
      expect(find.byKey(const ValueKey('request-words-pay')), findsNothing);
      expect(find.text('Your recent requests'), findsNothing);
      expect(find.byKey(const ValueKey('request-words-mine')), findsNothing);
      expect(find.text('Ananda'), findsNothing);
      expectNoOldPieces();
      expectNoScrollNeeded(t);
      await snap(t, 'step1-${spec.name}');

      await t.tap(find.byKey(const ValueKey('request-words-type-meaning')));
      await settle(t);
      expect(find.textContaining('adds its meaning'), findsOneWidget);
      expect(t.takeException(), isNull);
      await snap(t, 'step1-meaning-${spec.name}');
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('Step 1 -> Continue -> Step 2 checkout fits one screen at ${spec.name}', (t) async {
      t.view.physicalSize = Size(spec.w, spec.h);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      RequestWordsScreen.debugSignedIn = true;
      await t.pumpWidget(app());
      await settle(t);
      // Empty word: Continue validates and stays on Step 1.
      await t.tap(find.byKey(const ValueKey('request-words-continue')));
      await settle(t);
      expect(find.byKey(const ValueKey('request-words-step1')), findsOneWidget);
      expect(find.byKey(const ValueKey('request-words-error')), findsOneWidget);

      await t.tap(find.byKey(const ValueKey('request-words-type-meaning')));
      await t.enterText(find.byKey(const ValueKey('request-words-word-field')), 'Ananda');
      await t.enterText(find.byKey(const ValueKey('request-words-notes-field')), 'Sanskrit');
      await settle(t);
      await t.tap(find.byKey(const ValueKey('request-words-continue')));
      await settle(t);
      expect(t.takeException(), isNull);
      expect(find.byKey(const ValueKey('request-words-step2')), findsOneWidget);
      expect(find.byKey(const ValueKey('request-words-step1')), findsNothing);
      expect(find.text('Step 2 of 2'), findsOneWidget);
      expect(find.byKey(const ValueKey('request-words-word-field')), findsNothing);
      expect(find.text('Ananda'), findsOneWidget);
      expect(find.text('Meaning request'), findsOneWidget);
      expect(find.text('Sanskrit'), findsOneWidget);
      expect(find.byKey(const ValueKey('request-words-edit')), findsOneWidget);
      expect(find.text('Order type'), findsOneWidget);
      expect(find.text('Prepaid'), findsOneWidget);
      expect(find.text('You pay'), findsOneWidget);
      expect(find.text('Pay now'), findsOneWidget);
      expect(find.byKey(const ValueKey('request-words-mine')), findsNothing);
      expectNoOldPieces();
      expectNoScrollNeeded(t);
      await snap(t, 'step2-checkout-${spec.name}');

      // Edit goes back to Step 1 with the details kept.
      await t.tap(find.byKey(const ValueKey('request-words-edit')));
      await settle(t);
      expect(find.byKey(const ValueKey('request-words-step1')), findsOneWidget);
      expect(find.text('Ananda'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('My requests tab lists statuses and filters, at ${spec.name}', (t) async {
      t.view.physicalSize = Size(spec.w, spec.h);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await seed();
      await t.pumpWidget(app());
      await settle(t);
      await t.tap(find.byKey(const ValueKey('request-words-tab-1')));
      await settle(t);
      expect(t.takeException(), isNull);
      expect(find.byKey(const ValueKey('request-words-mine')), findsOneWidget);
      expect(find.byKey(const ValueKey('request-words-step1')), findsNothing);
      expect(find.byKey(const ValueKey('request-words-word-field')), findsNothing);
      expect(find.byKey(const ValueKey('request-words-checkout')), findsNothing);
      expect(find.byKey(const ValueKey('request-words-search-field')), findsOneWidget);
      expect(find.text('Ananda'), findsOneWidget);
      expect(find.text('Paid · In review'), findsNWidgets(2));
      expect(find.text('Fulfilled'), findsOneWidget);
      expectNoOldPieces();
      await snap(t, 'my-requests-${spec.name}');

      await t.enterText(find.byKey(const ValueKey('request-words-search-field')), 'komo');
      await settle(t);
      expect(find.text('Komorebi'), findsOneWidget);
      expect(find.text('Ananda'), findsNothing);
      await snap(t, 'my-requests-search-${spec.name}');
      await t.pumpWidget(const SizedBox());
    });
  }

  testWidgets('signed out sees Sign in to pay on Step 2 and nothing is charged', (t) async {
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
    await t.enterText(find.byKey(const ValueKey('request-words-word-field')), 'Dharma');
    await settle(t);
    await t.tap(find.byKey(const ValueKey('request-words-continue')));
    await settle(t);
    expect(find.text('Sign in to pay'), findsOneWidget);
    expect(find.text('Pay now'), findsNothing);
    expect(paid, 0);
  });

  testWidgets('Pay now charges the request item, confirms, and lists it in My requests', (t) async {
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
    await t.tap(find.byKey(const ValueKey('request-words-type-meaning')));
    await t.enterText(find.byKey(const ValueKey('request-words-word-field')), 'Ananda');
    await t.enterText(find.byKey(const ValueKey('request-words-notes-field')), 'Sanskrit');
    await settle(t);
    await t.tap(find.byKey(const ValueKey('request-words-continue')));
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
    expect(find.byKey(const ValueKey('request-words-confirmation')), findsOneWidget);
    expect(find.byKey(const ValueKey('request-words-done')), findsOneWidget);
    expect(t.takeException(), isNull);
    expectNoScrollNeeded(t);
    await snap(t, 'confirmation-390x844');

    await t.tap(find.byKey(const ValueKey('request-words-view-mine')));
    await settle(t);
    expect(find.byKey(const ValueKey('request-words-mine')), findsOneWidget);
    expect(find.text('Ananda'), findsOneWidget);
    expect(find.text('Paid · In review'), findsOneWidget);
    await snap(t, 'my-requests-after-pay-390x844');

    // Back to New request starts again at Step 1.
    await t.tap(find.byKey(const ValueKey('request-words-tab-0')));
    await settle(t);
    expect(find.byKey(const ValueKey('request-words-step1')), findsOneWidget);
  });

  testWidgets('a failed payment never files the request', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    RequestWordsScreen.debugSignedIn = true;
    RequestWordsScreen.debugPay = (_) async => throw EconomyException('Payment cancelled.');
    await t.pumpWidget(app());
    await settle(t);
    await t.enterText(find.byKey(const ValueKey('request-words-word-field')), 'Dharma');
    await settle(t);
    await t.tap(find.byKey(const ValueKey('request-words-continue')));
    await settle(t);
    await t.tap(find.byKey(const ValueKey('request-words-pay')));
    await settle(t);
    expect(find.text('Payment cancelled.'), findsOneWidget);
    expect(WordRequestStore.instance.items.where((r) => r.word == 'Dharma'), isEmpty);
    expect(find.byKey(const ValueKey('request-words-step2')), findsOneWidget);
  });
}
