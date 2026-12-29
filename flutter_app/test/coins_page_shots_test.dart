// Coins page: layout at 360 px with 1.3x text (no overflow anywhere), and
// 390-wide renders of each part when COINS_PAGE_SHOTS=<dir> is set.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/features/coins/coins_screen.dart';

import 'support/home_render.dart';

final _summary = <String, dynamic>{
  'wallet': {'coins': 656},
  'today': {
    'freeCoins': 5, 'ceiling': 250, 'ceilingNow': 250, 'minutes': 23,
    'actions': [
      {'id': 'open', 'title': 'Open the app', 'coins': 5, 'per': 'day', 'limit': 1, 'done': 1},
      {'id': 'ring_listen', 'title': 'Practice Ring · listen', 'coins': 5, 'per': 'day', 'limit': 1, 'done': 0},
      {'id': 'ring_say', 'title': 'Practice Ring · say it aloud', 'coins': 8, 'per': 'day', 'limit': 1, 'done': 0},
      {'id': 'ring_reflect', 'title': 'Practice Ring · save or reflect', 'coins': 12, 'per': 'day', 'limit': 1, 'done': 0},
      {'id': 'word_of_day', 'title': 'Word of the day', 'coins': 10, 'per': 'day', 'limit': 1, 'done': 0},
      {'id': 'sound_bath', 'title': 'Sound Bath session', 'coins': 10, 'per': 'day', 'limit': 2, 'done': 0},
      {'id': 'pronounce80', 'title': 'Pronunciation 80+', 'coins': 5, 'per': 'day', 'limit': 5, 'done': 1},
      {'id': 'quote', 'title': 'Read or share the daily quote', 'coins': 3, 'per': 'day', 'limit': 1, 'done': 0},
      {'id': 'first_share', 'title': 'First share of a word', 'coins': 15, 'per': 'key', 'limit': 5, 'done': 0},
      {'id': 'profile_complete', 'title': 'Complete your profile', 'coins': 50, 'per': 'once', 'limit': 1, 'done': 0},
      {'id': 'reminders_on', 'title': 'Turn on reminders', 'coins': 50, 'per': 'once', 'limit': 1, 'done': 0},
      {'id': 'echo_first_post', 'title': 'First Echo Wall post', 'coins': 10, 'per': 'once', 'limit': 1, 'done': 0},
      {'id': 'feedback', 'title': 'In-app feedback', 'coins': 10, 'per': 'month', 'limit': 1, 'done': 0},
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
  'config': {'coinsPerRupee': 10, 'cart': {'noCouponCoinPct': 30, 'coinCapBands': [{'pct': 30}, {'pct': 40}]}},
};

Widget _page(GlobalKey key, double scale) => RepaintBoundary(
      key: key,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(fontFamily: 'DM Sans', brightness: Brightness.dark),
        home: Builder(
          builder: (c) => MediaQuery(
            data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale), disableAnimations: true),
            child: Scaffold(
              backgroundColor: const Color(0xFF07070A),
              body: SafeArea(
                child: Column(children: [
                  const Padding(padding: EdgeInsets.fromLTRB(14, 10, 12, 6), child: CoinsHeader()),
                  Expanded(child: CoinsBody(summary: _summary)),
                ]),
              ),
            ),
          ),
        ),
      ),
    );

void main() {
  setUpAll(setUpHomeRender);
  final dir = Platform.environment['COINS_PAGE_SHOTS'];

  Future<void> shot(WidgetTester t, GlobalKey key, String name) async {
    if (dir == null) return;
    await precacheAll(t);
    await t.pump(const Duration(milliseconds: 50));
    await t.runAsync(() async {
      final img = await (key.currentContext!.findRenderObject() as RenderRepaintBoundary).toImage(pixelRatio: 2);
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$dir/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
    });
  }

  Future<void> goTo(WidgetTester t, String k) async {
    final ctx = find.byKey(ValueKey(k)).evaluate().first;
    await Scrollable.ensureVisible(ctx, alignment: 0.0);
    await t.pumpAndSettle();
  }

  for (final (w, scale) in [(360.0, 1.3), (390.0, 1.0)]) {
    testWidgets('Coins page at ${w.round()} px, text x$scale: no overflow, every part shows', (t) async {
      t.view.physicalSize = Size(w, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final key = GlobalKey();
      await t.pumpWidget(_page(key, scale));
      await t.pumpAndSettle();
      final tag = scale == 1.0 ? '' : '-360-1.3x';
      await shot(t, key, '1-top$tag');
      await goTo(t, 'coins-how');
      await shot(t, key, '2-how-it-works$tag');
      expect(find.text('Earn'), findsOneWidget);
      expect(find.text('Collect'), findsWidgets);
      expect(find.text('Spend'), findsOneWidget);
      await t.ensureVisible(find.text('Spend'));
      await t.pumpAndSettle();
      expect(find.text('In the Store coins come off the price at checkout.'), findsOneWidget);
      await shot(t, key, '2b-how-it-works-step3$tag');
      await goTo(t, 'coins-spend-pane');
      await shot(t, key, '3-spend$tag');
      await goTo(t, 'coins-earn');
      await shot(t, key, '4-earn$tag');
      await goTo(t, 'coins-time');
      await shot(t, key, '4a-time-in-app$tag');
      await goTo(t, 'coins-once');
      await shot(t, key, '4b-bonus$tag');
      await goTo(t, 'coins-history');
      await t.drag(find.byType(Scrollable).first, const Offset(0, -2000));
      await t.pumpAndSettle();
      await shot(t, key, '5-history$tag');
      expect(find.text('Sound Bath session'), findsNothing);
      expect(find.text('In-app feedback'), findsNothing);
      expect(find.text('25 minutes in the app: bonus draw'), findsOneWidget);
      await t.tap(find.byKey(const Key('coins-help')));
      await t.pumpAndSettle();
      await shot(t, key, '6-how-to-popup$tag');
      expect(t.takeException(), isNull);
    });
  }
}
