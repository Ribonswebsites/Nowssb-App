// Coins page + wallet pill. Set COINS_SHOTS=<dir> to write coins-v2-*.png renders.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/app_control.dart';
import 'package:nowssb/features/coins/coins_screen.dart';
import 'package:nowssb/features/economy/economy_api.dart';
import 'package:nowssb/widgets/nwsb_coin_fly.dart';

Future<void> _font(String family, String path) async {
  final f = File(path);
  if (!f.existsSync()) return;
  await (FontLoader(family)..addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())))).load();
}

// Shape of the server `summary` (functions/_lib/economy/summary.js).
final summary = <String, dynamic>{
  'wallet': {'coins': 1240},
  'today': {
    'freeCoins': 63, 'ceiling': 250, 'ceilingNow': 250, 'minutes': 22,
    'actions': [
      {'id': 'open', 'title': 'Open the app', 'coins': 5, 'per': 'day', 'limit': 1, 'done': 1},
      {'id': 'ring_say', 'title': 'Practice Ring · say it aloud', 'coins': 8, 'per': 'day', 'limit': 1, 'done': 0},
      {'id': 'sound_bath', 'title': 'Sound Bath session', 'coins': 10, 'per': 'day', 'limit': 2, 'done': 1},
      {'id': 'read_meaning', 'title': 'Read one meaning to the end', 'coins': 8, 'per': 'day', 'limit': 3, 'done': 2},
      {'id': 'profile_complete', 'title': 'Complete your profile', 'coins': 50, 'per': 'once', 'limit': 1, 'done': 0},
    ],
    'timeLadder': [{'minutes': 10, 'coins': 10}, {'minutes': 20, 'coins': 20}, {'minutes': 40, 'coins': 40}],
  },
  'recentCoins': [
    {'delta': 20, 'reason': 'ladder', 'at': 1764497400000}, {'delta': 5, 'reason': 'act:open', 'at': 1764490000000}, {'delta': 5, 'reason': 'fragment25', 'at': 1764480000000}, {'delta': -40, 'reason': 'checkout-hold', 'at': 1764470000000},
  ],
  'config': {'coinsPerRupee': 10, 'cart': {'noCouponCoinPct': 30, 'coinCapBands': [{'pct': 30}, {'pct': 35}, {'pct': 40}]}},
};

void main() {
  final shots = Platform.environment['COINS_SHOTS'];
  Future<void> shot(WidgetTester t, GlobalKey key, String name) async {
    if (shots == null) return;
    await t.pump(const Duration(milliseconds: 100));
    await t.runAsync(() async {
      final img = await (key.currentContext!.findRenderObject() as RenderRepaintBoundary).toImage(pixelRatio: 1);
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$shots/coins-v2-$name.png').writeAsBytesSync(png!.buffer.asUint8List());
    });
  }

  // CI has no Roboto: run the same layout with the test font (COINS_NO_FONT=1) too.
  if (Platform.environment['COINS_NO_FONT'] == null) setUpAll(() => _font('Roboto', '/usr/share/fonts/truetype/sand-box/google/Roboto/Roboto-VariableFont_wdth,wght.ttf'));

  Widget frame(GlobalKey key, Widget child) => RepaintBoundary(
        key: key,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(fontFamily: 'Roboto', brightness: Brightness.dark),
          home: Scaffold(backgroundColor: const Color(0xFF0B0A12), body: SafeArea(child: child)),
        ),
      );

  testWidgets('Coins page: wallet, buttons, steps, spend, earn and plain history', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final key = GlobalKey();
    await t.pumpWidget(frame(key, CoinsBody(summary: summary)));
    expect(find.text('1240'), findsOneWidget);
    expect(find.textContaining('off in the Store'), findsOneWidget);
    expect(find.text('Spend coins'), findsOneWidget);
    expect(find.text('Earn more'), findsOneWidget);
    expect(find.text('Earned today 63 of 250'), findsOneWidget);
    expect(find.text('You can still earn 187 coins today'), findsOneWidget);
    await shot(t, key, '1-top');
    // Earn more scrolls to the earn list.
    await t.tap(find.text('Earn more'));
    await t.pumpAndSettle();
    expect(find.text('Say a word aloud'), findsOneWidget);
    // Activities the app cannot report are not offered.
    expect(find.text('Sound Bath session'), findsNothing);
    expect(find.textContaining('meaning to the end'), findsNothing);
    await t.scrollUntilVisible(find.text('Where your coins came from'), 300, scrollable: find.byType(Scrollable).first);
    await t.pumpAndSettle();
    expect(find.text('Time in the app'), findsWidgets);
    expect(find.text('Daily check-in'), findsWidgets);
    await shot(t, key, '2-history');
  });

  test('Ledger reasons read as plain words', () {
    expect(CoinsBody.reasonLabel('act:open'), 'Daily check-in');
    expect(CoinsBody.reasonLabel('act:ring_listen'), 'Listened to a word to the end');
    expect(CoinsBody.reasonLabel('act:explore'), 'Visited a program page');
    expect(CoinsBody.reasonLabel('fragment25'), '25 minutes in the app: bonus draw');
    expect(CoinsBody.reasonLabel('time-20'), '20 minutes in the app');
    expect(CoinsBody.reasonLabel('daily-login'), 'Daily check-in');
    expect(CoinsBody.reasonLabel('checkout-hold'), 'Used at Store checkout');
    expect(CoinsBody.reasonLabel('quest:w_bath'), 'Finished a quest');
    expect(CoinsBody.reasonLabel('mastery:prana'), 'Word mastery: Prana');
  });

  testWidgets('The ? pop-up opens and closes on an outside tap, a swipe and Back', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(home: Scaffold(backgroundColor: Colors.black, body: SafeArea(child: Column(children: const [Padding(padding: EdgeInsets.all(12), child: CoinsHeader())])))));
    Future<void> open() async {
      await t.tap(find.byKey(const Key('coins-help')));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('coins-howto-sheet')), findsOneWidget);
    }
    await open();
    await t.tapAt(const Offset(195, 20));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('coins-howto-sheet')), findsNothing);
    await open();
    await t.fling(find.byKey(const Key('coins-howto-sheet')), const Offset(0, 600), 2000);
    await t.pumpAndSettle();
    expect(find.byKey(const Key('coins-howto-sheet')), findsNothing);
    await open();
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.byKey(const Key('coins-howto-sheet')), findsNothing);
    await open();
    // With large text the steps scroll; Got it sits at the end of them.
    await t.ensureVisible(find.byKey(const Key('coins-howto-close')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('coins-howto-close')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('coins-howto-sheet')), findsNothing);
  });

  testWidgets('Wallet pill: total, progress bar and glass wallet circle', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final key = GlobalKey();
    EconomyMirror.instance.summary = summary;
    await t.pumpWidget(frame(key, const Align(alignment: Alignment.topCenter, child: Padding(padding: EdgeInsets.only(top: 10), child: CoinWalletPill(total: 1250, width: 358)))));
    expect(find.text('1250'), findsOneWidget);
    expect(find.byIcon(Icons.account_balance_wallet_rounded), findsOneWidget);
    expect(find.text('today 63 · 26 left'), findsOneWidget);
    await shot(t, key, '3-pill');
  });
}
