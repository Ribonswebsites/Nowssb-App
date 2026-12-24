// Select country (Instagram DhIx9P6FAUU, slide 1): the light slider sheet.
// Picks, search, dismissal and fit at 390 and 360 × 1.3.
// Shots: --dart-define=COUNTRY_SHOTS=<dir>.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/features/account/account_kit.dart';
import 'package:nowssb/features/account/countries.dart';
import 'package:nowssb/features/account/country_currency.dart';

import 'support/test_fonts.dart';

const _out = String.fromEnvironment('COUNTRY_SHOTS');
final _key = GlobalKey();
NwsbCountry? _picked;
bool _closed = false;

Future<void> _mount(WidgetTester t, {double w = 390, double h = 844, double scale = 1, String? selected = 'BR', bool flags = true}) async {
  t.view.physicalSize = Size(w, h);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  _picked = null;
  _closed = false;
  await t.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(fontFamily: 'DM Sans'),
    builder: (c, child) => MediaQuery(
      data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale), padding: const EdgeInsets.only(top: 32, bottom: 16)),
      child: RepaintBoundary(key: _key, child: child!),
    ),
    home: Builder(
      builder: (ctx) => Scaffold(
        backgroundColor: const Color(0xFF15151B),
        body: Center(
          child: TextButton(
            key: const Key('open'),
            onPressed: () async {
              _picked = await pickCountry(ctx, selected: selected, flags: flags);
              _closed = true;
            },
            child: const Text('Country', style: TextStyle(color: Colors.white)),
          ),
        ),
      ),
    ),
  ));
  await t.tap(find.byKey(const Key('open')));
  await _settle(t);
}

Future<void> _settle(WidgetTester t, [int n = 10]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _shot(WidgetTester t, String name) async {
  if (_out.isEmpty) return;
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

String _pill(WidgetTester t) => find
    .descendant(of: find.byKey(const Key('country-currency-pill')), matching: find.byType(Text))
    .evaluate()
    .map((e) => (e.widget as Text).data ?? '')
    .join(' | ');

void main() {
  setUpAll(() async {
    await loadDmSans();
    await loadMaterialIcons();
    await loadTestFont('Noto Color Emoji', [
      '/usr/share/fonts/truetype/noto/NotoColorEmoji.ttf',
      '/home/box/flutter/engine/src/flutter/txt/third_party/fonts/NotoColorEmoji.ttf',
    ]);
  });

  test('every country has a currency', () {
    for (final c in kNwsbCountries) {
      expect(currencyOfCountryCode(c.code), isNotNull, reason: c.code);
    }
    expect(currencyOfCountryCode('BR')!.symbol, r'R$');
    expect(currencyOfCountryCode('IN')!.name, 'Indian rupee');
  });

  testWidgets('opens on the saved country with its currency pill', (t) async {
    await _mount(t);
    expect(find.byKey(const Key('country-sheet')), findsOneWidget);
    expect(find.text('Select country'), findsOneWidget);
    expect(find.byKey(const Key('country-arrow')), findsOneWidget);
    expect(_pill(t), contains('Brazilian real'));
    expect(_pill(t), contains('Currency · BRL'));
    expect(_pill(t), contains(r'R$'));
    expect(find.text('Select Brazil'), findsOneWidget);
    await _shot(t, '01_select_country_brazil_390');
  });

  testWidgets('sliding moves the middle row and the pill follows', (t) async {
    await _mount(t, selected: 'DK');
    expect(_pill(t), contains('Danish krone'));
    await t.drag(find.byKey(const Key('country-wheel')), const Offset(0, -62.0 * 3));
    await _settle(t, 14);
    expect(_pill(t), isNot(contains('Danish krone')));
    expect(_pill(t), contains('Currency ·'));
  });

  testWidgets('India opens on India', (t) async {
    await _mount(t, selected: 'IN');
    expect(_pill(t), contains('Indian rupee'));
    expect(_pill(t), contains('₹'));
    await _shot(t, '02_select_country_india_390');
  });

  testWidgets('the black bar picks the middle country', (t) async {
    await _mount(t, selected: 'IN');
    await t.tap(find.byKey(const Key('country-done')));
    await _settle(t);
    expect(_closed, isTrue);
    expect(_picked?.code, 'IN');
    expect(find.byKey(const Key('country-sheet')), findsNothing);
  });

  testWidgets('tapping a row slides to it and picks it', (t) async {
    await _mount(t, selected: 'BR');
    await t.tap(find.byKey(const Key('country-BW')));
    await _settle(t);
    expect(_picked?.code, 'BW');
  });

  testWidgets('••• opens search; it filters the slider', (t) async {
    await _mount(t, selected: 'BR');
    expect(find.byKey(const Key('country-search')), findsNothing);
    await t.tap(find.byKey(const Key('country-search-toggle')));
    await _settle(t);
    await t.enterText(find.descendant(of: find.byKey(const Key('country-search')), matching: find.byType(TextField)), 'germ');
    await _settle(t);
    expect(find.byKey(const Key('country-DE')), findsOneWidget);
    expect(_pill(t), contains('Euro'));
    await _shot(t, '03_search_germ_390');
    await t.enterText(find.descendant(of: find.byKey(const Key('country-search')), matching: find.byType(TextField)), 'zzzz');
    await _settle(t);
    expect(find.textContaining('No country called'), findsOneWidget);
    await t.tap(find.byKey(const Key('country-search-toggle')));
    await _settle(t);
    expect(find.byKey(const Key('country-search')), findsNothing);
    expect(_pill(t), contains('Brazilian real'));
  });

  testWidgets('back button, outside tap and system back all close it', (t) async {
    await _mount(t);
    await t.tap(find.byKey(const Key('country-back')));
    await _settle(t);
    expect(find.byKey(const Key('country-sheet')), findsNothing);
    expect(_picked, isNull);
    expect(_closed, isTrue);
  });

  testWidgets('an outside tap closes it', (t) async {
    await _mount(t);
    await t.tapAt(const Offset(20, 20));
    await _settle(t);
    expect(find.byKey(const Key('country-sheet')), findsNothing);
  });

  testWidgets('system back closes it', (t) async {
    await _mount(t);
    final nav = t.state<NavigatorState>(find.byType(Navigator).first);
    await nav.maybePop();
    await _settle(t);
    expect(find.byKey(const Key('country-sheet')), findsNothing);
  });

  testWidgets('calling-code list shows +codes', (t) async {
    await _mount(t, selected: 'IN', flags: false);
    expect(find.text('Select country code'), findsOneWidget);
    expect(_pill(t), contains('+91'));
    await _shot(t, '04_calling_code_390');
  });

  for (final w in [360.0, 390.0]) {
    testWidgets('fits at ${w.toInt()}px × 1.3 text', (t) async {
      final errors = <FlutterErrorDetails>[];
      final old = FlutterError.onError;
      FlutterError.onError = (d) {
        if (d.exception is TestFailure) { old?.call(d); return; }
        errors.add(d);
      };
      addTearDown(() => FlutterError.onError = old);
      await _mount(t, w: w, h: 740, scale: 1.3, selected: 'CD');
      FlutterError.onError = old;
      expect(errors, isEmpty, reason: errors.map((e) => e.exceptionAsString()).join('\n'));
      expect(_cut(t), isEmpty);
      await _shot(t, '05_fit_${w.toInt()}_x1_3_congo');
    });
  }
}
