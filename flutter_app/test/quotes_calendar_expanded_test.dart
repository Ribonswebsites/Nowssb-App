// Expanded Quotes Calendar: opens from the Quotes page, shows the chosen day,
// switches day by tap and by swipe, opens the full quote on a row tap, likes
// and saves, filters All / Saved / Liked, closes on the X, an outside tap and
// back, with no overflow at 390x844 and 360x800.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/screens/quotes_live.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/offline_google_fonts.dart';
import 'support/test_fonts.dart';
import 'support/shot_dir.dart';

const _months = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];

String _key(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

Future<void> _settle(WidgetTester t, [int n = 12]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _open(WidgetTester t, Size size, {double text = 1}) async {
  SharedPreferences.setMockInitialValues({'nwsb_terms_hub': '1'});
  t.view.physicalSize = size * 2;
  t.view.devicePixelRatio = 2;
  addTearDown(t.view.reset);
  await t.runAsync(() => Settings.instance.load());
  await t.pumpWidget(
    MediaQuery(
      data: MediaQueryData(
        size: size,
        devicePixelRatio: 2,
        padding: const EdgeInsets.only(top: 47, bottom: 34),
        textScaler: TextScaler.linear(text),
      ),
      child: RepaintBoundary(
        key: const ValueKey('quotes-cal-shot'),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(fontFamily: 'Outfit', brightness: Brightness.light),
          home: const QuotesWeekScreen(),
        ),
      ),
    ),
  );
  await _settle(t);
  await t.tap(find.byIcon(Icons.edit_outlined));
  await _settle(t, 16);
  await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 80)));
  await _settle(t, 8);
}

Future<void> _shot(WidgetTester t, String name) async {
  await t.runAsync(() async {
    final b = t.renderObject<RenderRepaintBoundary>(
        find.byKey(const ValueKey('quotes-cal-shot')));
    final img = await b.toImage(pixelRatio: 2);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    final dir = Directory(shotDir('quotes_cal'))..createSync(recursive: true);
    File('${dir.path}/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

String _title(WidgetTester t) =>
    t.widget<Text>(find.byKey(const ValueKey('quotes-cal-title'))).data!;

void main() {
  setUpAll(() async {
    await setUpOfflineGoogleFonts();
    await loadDmSans();
    await loadTestFont('Outfit', [
      'assets/google_fonts/Outfit-Light.ttf',
      'assets/google_fonts/Outfit-Regular.ttf',
      'assets/google_fonts/Outfit-Medium.ttf',
    ]);
  });

  for (final size in const [Size(390, 844), Size(360, 800)]) {
    final tag = '${size.width.toInt()}';
    testWidgets('expanded quotes calendar at $tag', (t) async {
      await _open(t, size);
      expect(t.takeException(), isNull);
      final now = DateTime.now();
      expect(_title(t), '${_months[now.month - 1]} ${now.day}');
      expect(find.byKey(const ValueKey('quotes-cal-close')), findsOneWidget);
      expect(find.text('Quotes'), findsWidgets);
      expect(find.byKey(const ValueKey('quotes-cal-logo')), findsOneWidget);
      final logo = t.widget<Image>(find.byKey(const ValueKey('quotes-cal-logo')));
      expect((logo.image as AssetImage).assetName, 'assets/images/quotes_cal/nowssb-logo-mark.png');
      expect(find.text('NowssB'), findsNothing);
      expect(find.byKey(const ValueKey('quotes-cal-tab-all')), findsOneWidget);
      expect(find.byKey(const ValueKey('quotes-cal-tab-saved')), findsOneWidget);
      expect(find.byKey(const ValueKey('quotes-cal-tab-liked')), findsOneWidget);
      final today = DateTime(now.year, now.month, now.day);
      for (var i = -3; i <= 3; i++) {
        final d = DateTime(today.year, today.month, today.day + i);
        expect(find.byKey(ValueKey('quotes-cal-day-${_key(d)}')), findsOneWidget);
        expect(find.byKey(ValueKey('quotes-cal-row-${_key(d)}')), findsOneWidget);
      }
      await _shot(t, 'expanded-$tag');

      await t.tap(find.byKey(ValueKey('quotes-cal-row-${_key(today)}')));
      await _settle(t);
      expect(find.byKey(ValueKey('quotes-cal-quote-${_key(today)}')), findsOneWidget);
      final shown = t
          .widget<Text>(find.byKey(ValueKey('quotes-cal-quote-${_key(today)}')))
          .data!;
      expect(shown.trim(), isNotEmpty);
      await t.tap(find.byKey(const ValueKey('quotes-cal-like')));
      await _settle(t);
      await t.tap(find.byKey(const ValueKey('quotes-cal-save')));
      await _settle(t);
      expect(find.text('Liked'), findsWidgets);
      expect(find.text('Saved'), findsWidgets);
      await _shot(t, 'expanded-$tag-quote-open');
      await t.tap(find.byKey(const ValueKey('quotes-cal-quote-close')));
      await _settle(t);

      final next = DateTime(today.year, today.month, today.day + 2);
      await t.tap(find.byKey(ValueKey('quotes-cal-day-${_key(next)}')));
      await _settle(t);
      expect(t.takeException(), isNull);
      expect(_title(t), '${_months[next.month - 1]} ${next.day}');
      await t.tap(find.byKey(ValueKey('quotes-cal-row-${_key(next)}')));
      await _settle(t);
      expect(find.byKey(ValueKey('quotes-cal-quote-${_key(next)}')), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('quotes-cal-quote-close')));
      await _settle(t);
      await _shot(t, 'expanded-$tag-day-changed');

      await t.fling(find.byKey(const ValueKey('quotes-cal-title')), const Offset(-200, 0), 900);
      await _settle(t);
      final after = DateTime(next.year, next.month, next.day + 1);
      expect(_title(t), '${_months[after.month - 1]} ${after.day}');
      expect(t.takeException(), isNull);

      await t.tap(find.byKey(const ValueKey('quotes-cal-tab-saved')));
      await _settle(t);
      expect(find.byKey(ValueKey('quotes-cal-row-${_key(today)}')), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('quotes-cal-tab-liked')));
      await _settle(t);
      expect(find.byKey(ValueKey('quotes-cal-row-${_key(today)}')), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('quotes-cal-tab-all')));
      await _settle(t);

      await t.tap(find.byKey(const ValueKey('quotes-cal-close')));
      await _settle(t, 16);
      expect(find.byKey(const ValueKey('quotes-cal-title')), findsNothing);
    });
  }

  testWidgets('outside tap and back close the expanded calendar', (t) async {
    await _open(t, const Size(390, 844));
    expect(find.byKey(const ValueKey('quotes-cal-title')), findsOneWidget);
    await t.tapAt(const Offset(6, 420));
    await _settle(t, 16);
    expect(find.byKey(const ValueKey('quotes-cal-title')), findsNothing);

    await t.tap(find.byIcon(Icons.edit_outlined));
    await _settle(t, 16);
    expect(find.byKey(const ValueKey('quotes-cal-title')), findsOneWidget);
    await t.binding.handlePopRoute();
    await _settle(t, 16);
    expect(find.byKey(const ValueKey('quotes-cal-title')), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('large text at 360x800 does not overflow', (t) async {
    await _open(t, const Size(360, 800), text: 1.3);
    expect(t.takeException(), isNull);
    await _shot(t, 'expanded-360-text-1.3x');
  });

  testWidgets('header menu and more actions open real pages', (t) async {
    await _open(t, const Size(390, 844));
    await t.tap(find.byKey(const ValueKey('quotes-cal-pages')));
    await _settle(t, 16);
    expect(find.text('Pages inside NowssB'), findsOneWidget);
    expect(find.text('My Notes'), findsOneWidget);
    await t.tapAt(const Offset(20, 20));
    await _settle(t, 12);

    await t.tap(find.byKey(const ValueKey('quotes-cal-more')));
    await _settle(t, 16);
    expect(find.text('Like this quote'), findsOneWidget);
    expect(find.text('Save this quote'), findsOneWidget);
    expect(find.text('Copy quote'), findsOneWidget);
    await t.tap(find.text('Jump to today'));
    await _settle(t);
    expect(t.takeException(), isNull);
  });
}
