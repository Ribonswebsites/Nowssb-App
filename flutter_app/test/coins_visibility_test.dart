import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/features/coins/coins_screen.dart';
import 'package:nowssb/features/economy/economy_api.dart';
import 'package:nowssb/screens/nwsb_sign_in_sheet.dart';
import 'package:nowssb/screens/ultra/ultra_kit.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/home_render.dart';
import 'support/offline_google_fonts.dart';

final _summary = <String, dynamic>{
  'wallet': {'coins': 656},
  'today': {
    'freeCoins': 5,
    'ceiling': 250,
    'ceilingNow': 250,
    'minutes': 23,
    'actions': [
      {
        'id': 'open',
        'title': 'Open the app',
        'coins': 5,
        'per': 'day',
        'limit': 1,
        'done': 1
      },
      {
        'id': 'ring_listen',
        'title': 'Practice Ring · listen',
        'coins': 5,
        'per': 'day',
        'limit': 1,
        'done': 0
      },
      {
        'id': 'ring_say',
        'title': 'Practice Ring · say it aloud',
        'coins': 8,
        'per': 'day',
        'limit': 1,
        'done': 0
      },
      {
        'id': 'ring_reflect',
        'title': 'Practice Ring · save or reflect',
        'coins': 12,
        'per': 'day',
        'limit': 1,
        'done': 0
      },
      {
        'id': 'word_of_day',
        'title': 'Word of the day',
        'coins': 10,
        'per': 'day',
        'limit': 1,
        'done': 0
      },
      {
        'id': 'sound_bath',
        'title': 'Sound Bath session',
        'coins': 10,
        'per': 'day',
        'limit': 2,
        'done': 0
      },
      {
        'id': 'pronounce80',
        'title': 'Pronunciation 80+',
        'coins': 5,
        'per': 'day',
        'limit': 5,
        'done': 1
      },
      {
        'id': 'quote',
        'title': 'Read or share the daily quote',
        'coins': 3,
        'per': 'day',
        'limit': 1,
        'done': 0
      },
      {
        'id': 'first_share',
        'title': 'First share of a word',
        'coins': 15,
        'per': 'key',
        'limit': 5,
        'done': 0
      },
      {
        'id': 'profile_complete',
        'title': 'Complete your profile',
        'coins': 50,
        'per': 'once',
        'limit': 1,
        'done': 0
      },
      {
        'id': 'reminders_on',
        'title': 'Turn on reminders',
        'coins': 50,
        'per': 'once',
        'limit': 1,
        'done': 0
      },
      {
        'id': 'echo_first_post',
        'title': 'First Echo Wall post',
        'coins': 10,
        'per': 'once',
        'limit': 1,
        'done': 0
      },
      {
        'id': 'feedback',
        'title': 'In-app feedback',
        'coins': 10,
        'per': 'month',
        'limit': 1,
        'done': 0
      },
    ],
    'ladder': [
      {'minutes': 10, 'coins': 10, 'reached': true, 'claimed': true},
      {'minutes': 20, 'coins': 20, 'reached': true, 'claimed': false},
      {'minutes': 40, 'coins': 40, 'reached': false, 'claimed': false},
      {'minutes': 60, 'coins': 70, 'reached': false, 'claimed': false},
    ],
  },
  'recentCoins': [
    {'delta': 40, 'reason': 'act:open', 'at': 1764496800000},
    {'delta': 5, 'reason': 'act:ring_listen', 'at': 1764493200000},
    {'delta': 5, 'reason': 'fragment25', 'at': 1764489600000},
    {'delta': 4, 'reason': 'act:explore', 'at': 1764486000000},
    {'delta': -60, 'reason': 'checkout-hold', 'at': 1764400000000},
  ],
  'config': {
    'coinsPerRupee': 10,
    'cart': {
      'noCouponCoinPct': 30,
      'coinCapBands': [
        {'pct': 30},
        {'pct': 40}
      ]
    }
  },
};

void main() {
  final dir = Platform.environment['COINS_RENDER'];
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await setUpHomeRender();
    await setUpOfflineGoogleFonts();
    for (final family in ['DM Sans', 'Roboto']) {
      final l = FontLoader(family);
      for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
        l.addFont(Future.value(ByteData.sublistView(
            File('assets/google_fonts/DMSans-$w.ttf').readAsBytesSync())));
      }
      await l.load();
    }
  });

  for (final grove in [false, true]) {
    for (final state in ['signed-out', 'signed-in', 'loading']) {
      final theme = grove ? 'grove' : 'classic';
      testWidgets('Coins $theme $state', (t) async {
        t.view.physicalSize = const Size(390, 844);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        SharedPreferences.setMockInitialValues({});
        await Settings.instance.setTopPicksSkin(grove);
        EconomyApi.debugHandler = (name, data) async => <String, dynamic>{};
        EconomyMirror.instance.uid =
            state == 'signed-out' ? null : 'coins-viewer';
        EconomyMirror.instance.summary =
            state == 'signed-in' ? _summary : <String, dynamic>{};
        final key = GlobalKey();
        await t.pumpWidget(RepaintBoundary(
          key: key,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: ThemeData(fontFamily: 'DM Sans'),
            home: Builder(
                builder: (c) => MediaQuery(
                      data: MediaQuery.of(c).copyWith(disableAnimations: true),
                      child: Scaffold(
                          body: Center(
                              child: TextButton(
                        onPressed: () => Navigator.of(c).push(
                            MaterialPageRoute<void>(
                                builder: (_) => const CoinsScreen())),
                        child: const Text('Open Coins'),
                      ))),
                    )),
          ),
        ));
        await t.tap(find.text('Open Coins'));
        for (var i = 0; i < 6; i++) {
          await t.pump(const Duration(milliseconds: 120));
        }

        Future<void> shot(String part) async {
          if (dir == null) return;
          await precacheAll(t);
          await t.pump(const Duration(milliseconds: 100));
          await precacheAll(t);
          await t.pump(const Duration(milliseconds: 50));
          await t.runAsync(() async {
            final img = await (key.currentContext!.findRenderObject()
                    as RenderRepaintBoundary)
                .toImage(pixelRatio: 2);
            final png = await img.toByteData(format: ui.ImageByteFormat.png);
            Directory(dir).createSync(recursive: true);
            File('$dir/$state-$part-$theme.png')
                .writeAsBytesSync(png!.buffer.asUint8List());
            img.dispose();
          });
        }

        // Both themes use the plain Settings layout, without orbs or photos.
        expect(
            find.byWidgetPredicate(
                (w) => w.runtimeType.toString().contains('Orb')),
            findsNothing);
        expect(t.widget<Scaffold>(find.byType(Scaffold).last).backgroundColor,
            Colors.white);
        await shot('top');
        if (state == 'signed-in') {
          for (final (k, name) in [
            ('coins-how', 'steps'),
            ('coins-spend-pane', 'spend'),
            ('coins-earn', 'earn'),
            ('coins-time', 'time'),
            ('coins-history', 'history'),
          ]) {
            final f = find.byKey(ValueKey(k));
            await Scrollable.ensureVisible(t.element(f), alignment: 0);
            for (var i = 0; i < 4; i++) {
              await t.pump(const Duration(milliseconds: 120));
            }
            await shot(name);
          }
        }
        if (state != 'loading') {
          await t.tap(find.byKey(const Key('coins-help')));
          for (var i = 0; i < 6; i++) {
            await t.pump(const Duration(milliseconds: 120));
          }
          expect(find.byKey(const Key('coins-howto-sheet')), findsOneWidget);
          await shot('help');
          await t.tap(find.byKey(const Key('coins-howto-close')));
          for (var i = 0; i < 6; i++) {
            await t.pump(const Duration(milliseconds: 120));
          }
        }
        if (state == 'signed-out' &&
            find.byKey(const Key('coins-sign-in')).evaluate().isNotEmpty) {
          await t.ensureVisible(find.byKey(const Key('coins-sign-in')));
          await t.tap(find.byKey(const Key('coins-sign-in')));
          for (var i = 0; i < 6; i++) {
            await t.pump(const Duration(milliseconds: 120));
          }
          expect(find.byType(NwsbSignInPage), findsOneWidget);
          Navigator.of(t.element(find.byType(NwsbSignInPage))).pop(false);
          for (var i = 0; i < 6; i++) {
            await t.pump(const Duration(milliseconds: 120));
          }
          expect(find.text('Sign in to see your coins'), findsOneWidget);
        }
        await t.tap(find.byTooltip('Back').last);
        for (var i = 0; i < 6; i++) {
          await t.pump(const Duration(milliseconds: 120));
        }
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox.shrink());
        await t.pump(const Duration(seconds: 1));
        EconomyMirror.instance.uid = null;
        EconomyMirror.instance.summary = <String, dynamic>{};
        await Settings.instance.setTopPicksSkin(false);
      });
    }
  }
  for (final grove in [false, true]) {
    testWidgets(
        'Coins signed-out fits a small phone with large text, grove: $grove',
        (t) async {
      t.view.physicalSize = const Size(360, 640);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      SharedPreferences.setMockInitialValues({});
      await Settings.instance.setTopPicksSkin(grove);
      EconomyMirror.instance.uid = null;
      await t.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(fontFamily: 'DM Sans'),
        builder: (c, child) => MediaQuery(
          data: MediaQuery.of(c).copyWith(
              textScaler: const TextScaler.linear(1.3),
              disableAnimations: true),
          child: child!,
        ),
        home: const CoinsScreen(),
      ));
      await t.pump(const Duration(milliseconds: 300));
      expect(find.byType(BackdropFilter), findsNothing);
      expect(t.widget<UTopBar>(find.byType(UTopBar)).title, 'Coins');
      final title = t.widget<Text>(find.text('Sign in to see your coins'));
      expect(title.style!.color,
          grove ? const Color(0xFFF4F1DC) : const Color(0xFF17171C));
      await t.ensureVisible(find.byKey(const Key('coins-sign-in')));
      await t.pump(const Duration(milliseconds: 100));
      await t.tap(find.byKey(const Key('coins-sign-in')));
      for (var i = 0; i < 5; i++) {
        await t.pump(const Duration(milliseconds: 120));
      }
      expect(find.byType(NwsbSignInPage), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump(const Duration(seconds: 1));
      await Settings.instance.setTopPicksSkin(false);
    });
  }
}
