// Routine Time page: clock, minute pills, hour steppers, dial, save/cancel.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/screens/routine_time_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/home_render.dart';
import 'support/test_fonts.dart';

const _out = String.fromEnvironment('PAGE_SHOTS');
final _key = GlobalKey();

Future<void> _shot(WidgetTester t, String name) async {
  if (_out.isEmpty) return;
  await precacheAll(t);
  await t.pump(const Duration(milliseconds: 100));
  final ro = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await ro.toImage(pixelRatio: 2);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Widget _app(Widget home) => MaterialApp(
      theme: ThemeData(fontFamily: 'Inter', brightness: Brightness.dark),
      debugShowCheckedModeBanner: false,
      builder: (c, child) => RepaintBoundary(
        key: _key,
        child: child ?? const SizedBox(),
      ),
      home: home,
    );

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    if (_out.isNotEmpty) {
      await setUpHomeRender();
      await loadInter();
    }
  });

  testWidgets('shows the routine clock and keeps minute controls working',
      (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);

    int? picked = -1;
    await t.pumpWidget(_app(Builder(builder: (context) {
      return TextButton(
        onPressed: () async {
          picked = await openRoutineTimePage(context, 7 * 60);
        },
        child: const Text('open'),
      );
    })));
    await t.tap(find.text('open'));
    await t.pumpAndSettle();

    expect(find.text('Time'), findsOneWidget);
    expect(find.text('07:00'), findsOneWidget);
    expect(find.text('-1 min'), findsOneWidget);
    expect(find.text('+1 min'), findsOneWidget);
    expect(find.text('Hour'), findsOneWidget);
    expect(find.text('7'), findsWidgets);
    expect(find.text('6'), findsOneWidget);
    expect(find.text('8'), findsOneWidget);
    expect(find.text('«'), findsOneWidget);
    expect(find.text('»'), findsOneWidget);

    await _shot(t, 'routine_time_0700');

    await t.tap(find.byKey(const ValueKey('routine-time-plus')));
    await t.pump();
    expect(find.text('07:01'), findsOneWidget);

    await t.tap(find.byKey(const ValueKey('routine-time-minus')));
    await t.pump();
    expect(find.text('07:00'), findsOneWidget);

    await t.tap(find.byKey(const ValueKey('routine-time-hour-up')));
    await t.pump();
    expect(find.text('08:00'), findsOneWidget);

    await t.tap(find.byKey(const ValueKey('routine-time-minus-5')));
    await t.pump();
    expect(find.text('07:55'), findsOneWidget);

    await t.tap(find.byKey(const ValueKey('routine-time-plus-5')));
    await t.pump();
    expect(find.text('08:00'), findsOneWidget);

    await _shot(t, 'routine_time_0800');

    t.view.physicalSize = const Size(360, 640);
    await t.pump();
    expect(t.takeException(), isNull);
    t.view.physicalSize = const Size(390, 844);
    await t.pump();

    await t.tap(find.byKey(const ValueKey('routine-time-save')));
    await t.pumpAndSettle();
    expect(picked, 8 * 60);

    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    await t.tap(find.byIcon(Icons.close_rounded));
    await t.pumpAndSettle();
    expect(picked, isNull);
  });
}
