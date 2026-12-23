// Admin Dashboard earnings card (reference: Instagram Dgel2_xH6kB slide 2).
// Shots: --dart-define=EARN_SHOTS=<dir>.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nowssb/admin/admin_kit.dart';
import 'package:nowssb/admin/earnings_admin.dart';
import 'package:nowssb/admin/earnings_calc.dart';

import 'support/fonts_settle.dart';
import 'support/offline_google_fonts.dart';
import 'support/test_fonts.dart';

const _out = String.fromEnvironment('EARN_SHOTS');
final _key = GlobalKey();
const _ist = 330 * 60000;
// Wednesday 23 Dec 2026, 13:30 India time.
final _now = DateTime.utc(2026, 12, 23, 8).millisecondsSinceEpoch;
int _at(int m, int d, int h) => DateTime.utc(2026, m, d, h).millisecondsSinceEpoch - _ist;
Map<String, dynamic> _sale(int at, num inr, [Map<String, dynamic> x = const {}]) => {'payINR': inr, 'status': 'cleared', 'test': false, 'kind': 'word', 'at': at, ...x};

final _rows = [
  _sale(_at(12, 23, 9), 199.5),
  _sale(_at(12, 23, 0) + 30 * 60000, 100, {'kind': 'subscription'}),
  _sale(_at(12, 21, 23), 50.25),
  _sale(_at(12, 22, 10), 999, {'status': 'reversed'}),
  _sale(_at(12, 22, 10), 500, {'test': true}),
  _sale(_at(12, 16, 12), 300),
  _sale(_at(12, 18, 12), 80),
  _sale(_at(11, 10, 12), 1000),
  _sale(_at(11, 28, 12), 40),
  _sale(_now + 3600000, 777),
];

Future<void> _mount(WidgetTester t, Widget child, {double w = 390, double h = 640, double scale = 1}) async {
  t.view.physicalSize = Size(w, h);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: adminTheme(),
    builder: (c, ch) => MediaQuery(
      data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale), disableAnimations: true),
      child: RepaintBoundary(key: _key, child: ch!),
    ),
    home: Scaffold(
      backgroundColor: kEarnPage,
      body: ListView(padding: EdgeInsets.zero, children: [child]),
    ),
  ));
  await t.pumpAndSettle();
  await _fonts(t);
}

/// google_fonts loads DM Sans from disk in real time; wait for it, then relayout.
Future<void> _fonts(WidgetTester t) async {
  await t.runAsync(() => GoogleFonts.pendingFonts().timeout(const Duration(seconds: 1), onTimeout: () => const []));
  await letFontsLand(t);
  await t.pumpAndSettle();
}

Future<void> _shot(WidgetTester t, String name) async {
  if (_out.isEmpty) return;
  // flutter_test draws shadows unblurred; show them as a phone would.
  debugDisableShadows = false;
  _key.currentContext!.findRenderObject()!.markNeedsPaint();
  await t.pump();
  final ro = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await ro.toImage(pixelRatio: 2);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
  debugDisableShadows = true;
  await t.pump();
}

/// Texts that hit maxLines (cut or ellipsised).
List<String> _cut(WidgetTester t) {
  final out = <String>[];
  void visit(RenderObject r) {
    if (r is RenderParagraph && r.didExceedMaxLines) out.add(r.text.toPlainText());
    r.visitChildren(visit);
  }

  visit(t.binding.rootElement!.renderObject!);
  return out;
}

String _plain(WidgetTester t) {
  final b = StringBuffer();
  void visit(RenderObject r) {
    if (r is RenderParagraph) b.writeln(r.text.toPlainText());
    r.visitChildren(visit);
  }

  visit(t.binding.rootElement!.renderObject!);
  return b.toString();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await loadRoboto();
    await loadDmSans();
    await loadMaterialIcons();
    await setUpOfflineGoogleFonts();
    // The faces google_fonts asks for (DMSans_regular, DMSans_500, …), from
    // the repo's variable DM Sans, so shots show real device typography.
    final bytes = File('test/fonts/DMSans.ttf').readAsBytesSync();
    for (final w in ['regular', '100', '200', '300', '500', '600', '700', '800', '900']) {
      await (FontLoader('DMSans_$w')..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }
  });

  final data = earningsFromSales(_rows, now: _now);
  final empty = earningsFromSales(const [], now: _now);

  test('in-app maths matches the server action (same fixture as tests/admin-earnings.test.mjs)', () {
    expect((data['today'] as Map)['inr'], 299.5);
    expect((data['today'] as Map)['orders'], 2);
    final week = data['week'] as Map;
    expect([for (final d in week['days'] as List) d['inr']], [50.25, 0, 299.5, 0, 0, 0, 0]);
    expect([for (final d in week['days'] as List) d['dow']], ['M', 'T', 'W', 'T', 'F', 'S', 'S']);
    expect(week['todayIndex'], 2);
    expect(week['start'], '2026-12-21');
    expect(week['inr'], 349.75);
    expect(week['refunds'], 1);
    expect(week['lastWeekInr'], 380);
    expect(week['lastWeekToDateInr'], 300);
    final month = data['month'] as Map;
    expect(month['name'], 'December');
    expect(month['inr'], 729.75);
    expect(month['orders'], 5);
    expect(month['prevInr'], 1040);
    expect(month['prevToDateInr'], 1000);
    expect(data['testOrders'], 1);
    expect((data['byKind30d'] as Map)['word'], 669.75);
    expect((data['daily'] as List).length, 30);
    expect((data['daily'] as List).last['day'], '2026-12-23');
    expect(earningsFrom(_now), _at(11, 1, 0));
  });

  test('inr formatting keeps paise and groups thousands', () {
    expect(inr(0), '₹0.00');
    expect(inr(2148.6), '₹2,148.60');
    expect(inr(1234567.05), '₹1,234,567.05');
    expect(inrParts(9283.12), ('9,283', '.12'));
  });

  for (final (w, scale) in [(390.0, 1.0), (390.0, 1.3), (360.0, 1.3)]) {
    final tag = '${w.toInt()}_${scale == 1 ? '1x' : '13x'}';
    testWidgets('real week renders without overflow at ${w.toInt()}px, ${scale}x text', (t) async {
      await _mount(t, EarningsPanel(data: data), w: w, scale: scale, h: scale == 1 ? 852 : 1000);
      expect(t.takeException(), isNull);
      final txt = _plain(t);
      expect(txt, contains('Earned in December'));
      expect(txt, contains('₹ 729.75'));
      expect(txt, contains('+₹299.50 today'));
      expect(txt, contains('Earned this week'));
      expect(txt, contains('₹349.75'));
      expect(txt, contains('92% of last week’s ₹380.00'));
      expect(txt, contains('₹30.25 to match'));
      expect(find.text('Insights'), findsOneWidget);
      expect(find.text('Payouts'), findsOneWidget);
      expect(find.text('Daily log'), findsOneWidget);
      expect(find.text('Daily sales'), findsOneWidget);
      expect(find.text('See all'), findsOneWidget);
      expect(txt, contains('+₹299.50'));
      expect(txt, contains('Mon 21 Dec'));
      expect(txt, isNot(contains('test purchase')));
      expect(find.byKey(const ValueKey('earn-avatar')), findsOneWidget);
      expect(find.byKey(const ValueKey('earn-inbox')), findsOneWidget);
      for (var i = 0; i < 7; i++) {
        expect(find.byKey(ValueKey('earn-bar-$i')), findsOneWidget);
      }
      expect(_cut(t), isEmpty, reason: 'clipped text at $tag');
      final card = t.getRect(find.byKey(const ValueKey('earn-week-card')));
      expect(card.right, lessThanOrEqualTo(w));
      await _shot(t, 'earnings_week_$tag');
    });
  }

  testWidgets('zero state: no sales reads plainly at 360px, 1.3x', (t) async {
    await _mount(t, EarningsPanel(data: empty), w: 360, scale: 1.3, h: 1000);
    expect(t.takeException(), isNull);
    final txt = _plain(t);
    expect(txt, contains('₹ 0.00'));
    expect(txt, contains('No sales yet today'));
    expect(txt, contains('No sales this week or last'));
    expect(txt, contains('0 orders'));
    expect(txt, contains('No sales in the last 30 days yet.'));
    expect(_cut(t), isEmpty);
    await _shot(t, 'earnings_zero_360_13x');
    await _mount(t, EarningsPanel(data: empty), w: 390, h: 852);
    await _shot(t, 'earnings_zero_390_1x');
  });

  testWidgets('tapping a day bar shows that day; tapping again goes back to the week', (t) async {
    await _mount(t, EarningsPanel(data: data), h: 852);
    await t.tap(find.byKey(const ValueKey('earn-bar-0')));
    await t.pumpAndSettle();
    expect(_plain(t), contains('Mon 21 Dec · 1 order'));
    expect(_plain(t), contains('₹50.25'));
    await t.tap(find.byKey(const ValueKey('earn-bar-1')));
    await t.pumpAndSettle();
    expect(_plain(t), contains('Tue 22 Dec · 0 orders · 1 refund'));
    await _shot(t, 'earnings_day_picked_390_1x');
    await t.tap(find.byKey(const ValueKey('earn-bar-1')));
    await t.pumpAndSettle();
    expect(_plain(t), contains('Earned this week'));
  });

  testWidgets('eye hides the amounts', (t) async {
    await _mount(t, EarningsPanel(data: data));
    await t.tap(find.byKey(const ValueKey('earn-eye')));
    await t.pumpAndSettle();
    final txt = _plain(t);
    expect(txt, isNot(contains('729.75')));
    expect(txt, isNot(contains('349.75')));
    expect(txt, contains('₹ ••••'));
  });

  testWidgets('Insights opens the 30-day log, newest first', (t) async {
    await _mount(t, EarningsPanel(data: data), h: 1100, scale: 1.3, w: 360);
    await t.tap(find.text('Insights'));
    await t.pumpAndSettle();
    await _fonts(t);
    expect(t.takeException(), isNull);
    final txt = _plain(t);
    expect(txt, contains('Last 30 days · ₹769.75 · 6 orders · 1 refund'));
    expect(txt, contains('Wed 23 Dec'));
    expect(txt, contains('word ₹669.75'));
    expect(txt, contains('subscription ₹100.00'));
    expect(_cut(t), isEmpty);
    await _shot(t, 'earnings_insights_360_13x');
    await t.scrollUntilVisible(find.textContaining('1 test purchase left out.'), 300, scrollable: find.byType(Scrollable).last);
    expect(find.textContaining('1 test purchase left out.'), findsOneWidget);
  });

  testWidgets('Insights with no sales says so', (t) async {
    await _mount(t, EarningsPanel(data: empty));
    await t.tap(find.byKey(const ValueKey('earn-daily')));
    await t.pumpAndSettle();
    expect(_plain(t), contains('No cleared sales in the last 30 days.'));
  });

  testWidgets('a failed load shows the error and a retry, never ₹0', (t) async {
    var calls = 0;
    await _mount(
        t,
        EarningsSection(load: () async {
          calls++;
          if (calls == 1) throw Exception('permission-denied');
          return data;
        }));
    expect(_plain(t), contains('Could not load earnings'));
    expect(_plain(t), isNot(contains('₹')));
    await t.tap(find.text('Try again'));
    await t.pumpAndSettle();
    expect(_plain(t), contains('Earned in December'));
  });
}
