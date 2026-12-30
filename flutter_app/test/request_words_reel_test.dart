// Request Words — two-reel design:
// - Request section (Hub + My requests): Dhf4kPTpNsW (HubSpot CRM)
// - Act of requesting (Step 1 -> Step 2 -> Confirmation): cinematic pendant flow
// flutter test test/request_words_reel_test.dart --dart-define=RW_SHOTS=/workspace/request-section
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
import 'package:shared_preferences/shared_preferences.dart';

import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';
import 'support/test_fonts.dart';

const _out = String.fromEnvironment('RW_SHOTS');
final _capKey = GlobalKey();

const _seedRows = [
  {
    'id': 'wr_3',
    'word': 'Ananda',
    'notes': 'Sanskrit · Joy & bliss',
    'createdAt': '2026-12-27T10:00:00',
    'kind': 'meaning',
    'paid': true,
    'price': 99,
  },
  {
    'id': 'wr_2',
    'word': 'Serenity',
    'notes': 'Calm morning practice',
    'createdAt': '2026-12-26T10:00:00',
    'kind': 'word',
    'paid': true,
    'price': 99,
    'fulfilled': true,
  },
  {
    'id': 'wr_1',
    'word': 'Komorebi',
    'notes': 'Japanese',
    'createdAt': '2026-12-25T10:00:00',
    'kind': 'word',
    'paid': true,
    'price': 99,
  },
];

void main() {
  setUpAll(() async {
    await setUpHomeRender();
    await loadRoboto();
    await setUpOfflineGoogleFonts();
    for (final name in const ['Outfit', 'DM Sans', 'Inter']) {
      final l = FontLoader(name);
      var any = false;
      for (final w in const [
        'Light',
        'Regular',
        'Medium',
        'SemiBold',
        'Bold',
      ]) {
        var file = File(
          'assets/google_fonts/${name.replaceAll(' ', '')}-$w.ttf',
        );
        if (!file.existsSync()) {
          file = File('assets/fonts/${name.replaceAll(' ', '')}-$w.ttf');
        }
        if (file.existsSync()) {
          l.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
          any = true;
        }
      }
      if (any) await l.load();
    }
  });

  tearDown(() {
    RequestWordsScreen.debugSignedIn = null;
    RequestWordsScreen.debugPay = null;
  });

  Future<void> seedStore() async {
    SharedPreferences.setMockInitialValues({
      'nwsb_word_requests_v1': jsonEncode(_seedRows),
    });
    WordRequestStore.instance.debugReset();
    await WordRequestStore.instance.ensureLoaded();
  }

  Future<void> pumpAt(WidgetTester t, Size size) async {
    t.view.physicalSize = size * 2;
    t.view.devicePixelRatio = 2.0;
    addTearDown(t.view.reset);

    final errors = <FlutterErrorDetails>[];
    final prev = FlutterError.onError;
    FlutterError.onError = errors.add;
    addTearDown(() {
      FlutterError.onError = prev;
      expect(
        errors,
        isEmpty,
        reason: errors.map((e) => e.exceptionAsString()).join('\n'),
      );
    });

    await t.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: RepaintBoundary(key: _capKey, child: const RequestWordsScreen()),
      ),
    );
    await t.pumpAndSettle();
  }

  Future<void> shot(WidgetTester t, String name) async {
    if (_out.isEmpty) return;
    await t.runAsync(() async {
      for (final asset in const [
        'assets/request/avatar_word_header.jpg',
        'assets/request/avatar_word_status.jpg',
        'assets/request/avatar_meaning_header.jpg',
        'assets/request/avatar_meaning_status.jpg',
        'assets/request/avatar_row_meaning.jpg',
        'assets/request/avatar_row_delivered.jpg',
        'assets/request/avatar_row_progress.jpg',
        'assets/request/avatar_profile_fallback.jpg',
        'assets/request/flow_word_scene.jpg',
        'assets/request/flow_meaning_scene.jpg',
      ]) {
        await precacheImage(AssetImage(asset), t.element(find.byType(MaterialApp)));
      }
    });
    await t.pumpAndSettle();
    final boundary =
        _capKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
    await t.runAsync(() async {
      final img = await boundary.toImage(pixelRatio: 2.0);
      final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
      final dir = Directory(_out)..createSync(recursive: true);
      File('${dir.path}/$name.png').writeAsBytesSync(
        bytes!.buffer.asUint8List(),
      );
    });
  }

  for (final size in const [Size(390, 844), Size(360, 800)]) {
    final tag = '${size.width.toInt()}x${size.height.toInt()}';

    testWidgets('Request Hub (Dhf4kPTpNsW) fits one screen at $tag', (
      t,
    ) async {
      await seedStore();
      await pumpAt(t, size);

      expect(find.byKey(const ValueKey('request-words-page')), findsOneWidget);
      expect(find.byKey(const ValueKey('request-words-hub')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('request-words-card-word')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('request-words-card-meaning')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('request-words-flow')), findsNothing);
      expect(find.byKey(const ValueKey('request-words-mine')), findsNothing);

      if (size.width == 390) {
        await shot(t, '01_request_hub_390x844');
      }
    });

    testWidgets('Act of requesting (Df7drROjDf6) Step 1 -> Step 2 fits at $tag', (
      t,
    ) async {
      await seedStore();
      RequestWordsScreen.debugSignedIn = true;
      await pumpAt(t, size);

      if (size.width == 390) {
        await t.tap(find.byKey(const ValueKey('request-words-card-word')));
        await t.pumpAndSettle();
        await shot(t, '02_flow_word_step1_390x844');
        await t.tap(find.byKey(const ValueKey('request-words-flow-back')));
        await t.pumpAndSettle();
      }

      // Tap Request Meaning card -> enters requesting flow at Step 1
      await t.tap(find.byKey(const ValueKey('request-words-card-meaning')));
      await t.pumpAndSettle();

      expect(find.byKey(const ValueKey('request-words-flow')), findsOneWidget);
      expect(find.byKey(const ValueKey('request-words-step1')), findsOneWidget);
      expect(find.byKey(const ValueKey('request-words-step2')), findsNothing);

      // Empty validation
      await t.tap(find.byKey(const ValueKey('request-words-continue')));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('request-words-error')), findsOneWidget);
      expect(find.byKey(const ValueKey('request-words-step1')), findsOneWidget);

      await t.enterText(
        find.byKey(const ValueKey('request-words-word-field')),
        'Ananda',
      );
      await t.tap(find.byKey(const ValueKey('request-words-notes-toggle')));
      await t.pumpAndSettle();
      await t.enterText(
        find.byKey(const ValueKey('request-words-notes-field')),
        'Sanskrit',
      );
      await t.pumpAndSettle();

      if (size.width == 390) {
        await shot(t, '02_flow_step1_390x844');
      }

      await t.tap(find.byKey(const ValueKey('request-words-continue')));
      await t.pumpAndSettle();

      expect(find.byKey(const ValueKey('request-words-step2')), findsOneWidget);
      expect(find.byKey(const ValueKey('request-words-step1')), findsNothing);
      expect(
        find.byKey(const ValueKey('request-words-checkout')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('request-words-edit')), findsOneWidget);
      expect(find.byKey(const ValueKey('request-words-pay')), findsOneWidget);

      if (size.width == 390) {
        await shot(t, '03_flow_step2_checkout_390x844');
      }

      // Edit returns to Step 1 with inputs preserved
      await t.tap(find.byKey(const ValueKey('request-words-edit')));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('request-words-step1')), findsOneWidget);
    });

    testWidgets('My requests tab (Dhf4kPTpNsW) lists & filters at $tag', (
      t,
    ) async {
      await seedStore();
      await pumpAt(t, size);

      await t.tap(find.byKey(const ValueKey('request-words-tab-1')));
      await t.pumpAndSettle();

      expect(find.byKey(const ValueKey('request-words-mine')), findsOneWidget);
      expect(find.byKey(const ValueKey('request-words-hub')), findsNothing);
      expect(
        find.byKey(const ValueKey('request-words-search-field')),
        findsOneWidget,
      );
      expect(find.text('Ananda'), findsOneWidget);
      expect(find.text('Serenity'), findsOneWidget);
      expect(find.text('Komorebi'), findsOneWidget);

      if (size.width == 390) {
        await shot(t, '05_my_requests_390x844');
      }

      await t.enterText(
        find.byKey(const ValueKey('request-words-search-field')),
        'komo',
      );
      await t.pumpAndSettle();
      expect(find.text('Komorebi'), findsOneWidget);
      expect(find.text('Ananda'), findsNothing);
    });
  }

  testWidgets('Signed out sees Sign in to pay and nothing is charged', (
    t,
  ) async {
    await seedStore();
    RequestWordsScreen.debugSignedIn = false;
    var charged = false;
    RequestWordsScreen.debugPay = (_) async {
      charged = true;
      return {'ok': true};
    };
    await pumpAt(t, const Size(390, 844));

    await t.tap(find.byKey(const ValueKey('request-words-card-word')));
    await t.pumpAndSettle();
    await t.enterText(
      find.byKey(const ValueKey('request-words-word-field')),
      'Dharma',
    );
    await t.tap(find.byKey(const ValueKey('request-words-continue')));
    await t.pumpAndSettle();

    expect(find.textContaining('Sign in to pay'), findsOneWidget);
    expect(charged, isFalse);
  });

  testWidgets('Pay charges, confirms, and lists the new request in My requests', (
    t,
  ) async {
    await seedStore();
    RequestWordsScreen.debugSignedIn = true;
    Map<String, dynamic>? sentCheckout;
    RequestWordsScreen.debugPay = (c) async {
      sentCheckout = c;
      return {'ok': true};
    };
    await pumpAt(t, const Size(390, 844));

    await t.tap(find.byKey(const ValueKey('request-words-card-meaning')));
    await t.pumpAndSettle();
    await t.enterText(
      find.byKey(const ValueKey('request-words-word-field')),
      'Prana',
    );
    await t.tap(find.byKey(const ValueKey('request-words-notes-toggle')));
    await t.pumpAndSettle();
    await t.enterText(
      find.byKey(const ValueKey('request-words-notes-field')),
      'Sanskrit vital energy',
    );
    await t.tap(find.byKey(const ValueKey('request-words-continue')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('request-words-pay')));
    await t.pumpAndSettle();

    expect(sentCheckout, isNotNull);
    expect(
      find.byKey(const ValueKey('request-words-confirmation')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('request-words-done')), findsOneWidget);

    await shot(t, '04_flow_step3_confirmation_390x844');

    await t.tap(find.byKey(const ValueKey('request-words-view-mine')));
    await t.pumpAndSettle();

    expect(find.byKey(const ValueKey('request-words-mine')), findsOneWidget);
    expect(find.text('Prana'), findsOneWidget);
  });

  testWidgets('A failed payment never files the request', (t) async {
    await seedStore();
    final before = WordRequestStore.instance.items.length;
    RequestWordsScreen.debugSignedIn = true;
    RequestWordsScreen.debugPay = (_) async =>
        throw EconomyException('Payment cancelled.');
    await pumpAt(t, const Size(390, 844));

    await t.tap(find.byKey(const ValueKey('request-words-card-word')));
    await t.pumpAndSettle();
    await t.enterText(
      find.byKey(const ValueKey('request-words-word-field')),
      'Dharma',
    );
    await t.tap(find.byKey(const ValueKey('request-words-continue')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('request-words-pay')));
    await t.pumpAndSettle();

    expect(find.byKey(const ValueKey('request-words-error')), findsOneWidget);
    expect(find.text('Payment cancelled.'), findsOneWidget);
    expect(WordRequestStore.instance.items.length, before);
  });
}
