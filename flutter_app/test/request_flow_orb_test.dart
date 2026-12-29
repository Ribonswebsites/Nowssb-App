import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/word_requests.dart';
import 'package:nowssb/screens/store/request_flow_orb.dart';
import 'package:nowssb/screens/store/request_words.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';
import 'support/test_fonts.dart';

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
    RequestFlowOrb.debugAnimateInTests = false;
    RequestFlowOrb.debugLastReaction = 'idle';
    RequestWordsScreen.debugSignedIn = null;
  });

  testWidgets('Request orb reacts to tap, typing, and Continue', (t) async {
    RequestFlowOrb.debugAnimateInTests = true;
    SharedPreferences.setMockInitialValues({});
    WordRequestStore.instance.debugReset();
    await WordRequestStore.instance.ensureLoaded();
    RequestWordsScreen.debugSignedIn = true;

    t.view.physicalSize = const Size(390, 844) * 2;
    t.view.devicePixelRatio = 2.0;
    addTearDown(t.view.reset);

    await t.pumpWidget(const MaterialApp(home: RequestWordsScreen()));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('request-words-card-word')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));

    expect(find.byKey(const ValueKey('request-flow-orb')), findsOneWidget);
    expect(
      find.image(const AssetImage(RequestFlowOrb.stillAsset)),
      findsOneWidget,
    );

    await t.tap(find.byKey(const ValueKey('request-flow-orb')));
    await t.pump();
    expect(RequestFlowOrb.debugLastReaction, 'tap');

    await t.enterText(
      find.byKey(const ValueKey('request-words-word-field')),
      'Ananda',
    );
    await t.pump();
    expect(RequestFlowOrb.debugLastReaction, 'type');

    await t.tap(find.byKey(const ValueKey('request-words-continue')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 80));
    expect(find.byKey(const ValueKey('request-words-step2')), findsOneWidget);
    expect(RequestFlowOrb.debugLastReaction, 'continue');
  });
}
