/// Screenshots of the restyled reminder screens.
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:nowssb/features/notifications/notif_preferences_screen.dart';
import 'package:nowssb/features/reminders/reminders_screen.dart';
import 'package:nowssb/screens/notifications_settings.dart';

import 'support/shot_dir.dart';
import 'support/test_fonts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({
      'nowssb_reminder': '07:00',
    });
    await loadMaterialIcons();
    await loadInter();
    final figtree = FontLoader('Figtree')
      ..addFont(Future.value(ByteData.sublistView(
          File('assets/fonts/Figtree-Variable.ttf').readAsBytesSync())));
    await figtree.load();
  });

  testWidgets('reminder screens render', (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final key = GlobalKey();

    Future<void> save(String name) async {
      await tester.runAsync(() async {
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: 2);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        final dir = Directory(shotDir('reminders'))..createSync(recursive: true);
        File('${dir.path}/$name.png')
            .writeAsBytesSync(bytes!.buffer.asUint8List());
      });
    }

    Future<void> pump(Widget home) async {
      await tester.pumpWidget(RepaintBoundary(
        key: key,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          home: home,
        ),
      ));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }

    await pump(const RemindersScreen(title: 'Complete setup'));
    expect(find.text('Complete setup'), findsOneWidget);
    expect(find.text('Reminder'), findsWidgets);
    expect(find.text('On'), findsWidgets);
    await save('01_complete_setup');

    await pump(const RemindersScreen());
    expect(find.text('Reminders'), findsOneWidget);
    await save('02_reminders');

    await pump(const NotificationsSettingsPage());
    expect(find.text('Reminders'), findsOneWidget);
    await save('03_settings_reminders');

    await pump(const NotifPreferencesScreen());
    expect(find.byKey(const ValueKey('prefs-reminder-toggle')), findsOneWidget);
    await save('04_preferences');
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('daily reminder toggle and drag change stored settings',
      (tester) async {
    SharedPreferences.setMockInitialValues({'nowssb_reminder': '07:00'});
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: RemindersScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    await tester.drag(
        find.byKey(const ValueKey('reminder-daily-time')), const Offset(80, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('nowssb_reminder'), isNot('07:00'));

    await tester.tap(find.byKey(const ValueKey('reminder-daily-toggle')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(prefs.getString('nwsb_notif_cat_off') ?? '', contains('word_of_day'));
    await tester.pump(const Duration(seconds: 1));
  });
}
