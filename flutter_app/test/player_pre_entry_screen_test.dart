import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/screens/player_pre_entry_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/offline_google_fonts.dart';

const _outDir = '/workspace/player-entry-v2';
final _shotKey = GlobalKey();

Future<void> _loadDmSans() async {
  final regular = File('assets/icons/DMSans-Regular.ttf').existsSync()
      ? File('assets/icons/DMSans-Regular.ttf')
      : File('test/fonts/DMSans.ttf');
  final medium = File('assets/icons/DMSans-Medium.ttf').existsSync()
      ? File('assets/icons/DMSans-Medium.ttf')
      : regular;
  final bold = File('assets/icons/DMSans-Bold.ttf').existsSync()
      ? File('assets/icons/DMSans-Bold.ttf')
      : regular;
  if (!regular.existsSync()) return;
  final regBytes = ByteData.sublistView(regular.readAsBytesSync());
  final medBytes = ByteData.sublistView(medium.readAsBytesSync());
  final boldBytes = ByteData.sublistView(bold.readAsBytesSync());
  final map = <String, ByteData>{
    'DM Sans': regBytes,
    'DMSans': regBytes,
    'DMSans_300': regBytes,
    'DMSans_regular': regBytes,
    'DMSans_500': medBytes,
    'DMSans_600': medBytes,
    'DMSans_700': boldBytes,
  };
  for (final e in map.entries) {
    await (FontLoader(e.key)..addFont(Future.value(e.value))).load();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await setUpOfflineGoogleFonts();
  });

  testWidgets('renders pre-entry screen, triggers Routine, Reminder, Enter Player & Focus Orbs',
      (tester) async {
    var enteredPlayer = 0;
    var openedRoutine = 0;
    var openedReminder = 0;
    var openedMenu = 0;
    final pickedFocuses = <PlayerEntryFocus>[];

    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: PlayerPreEntryScreen(
          userNameOverride: 'Ribon',
          completedTodayOverride: 1,
          dailyGoalOverride: 2,
          onEnterPlayer: () => enteredPlayer++,
          onOpenRoutine: () => openedRoutine++,
          onOpenReminder: () => openedReminder++,
          onOpenMenu: () => openedMenu++,
          onSelectFocus: pickedFocuses.add,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Hello'), findsOneWidget);
    expect(find.text('Ribon!'), findsOneWidget);
    expect(find.text('Calm'), findsOneWidget);
    expect(find.text('Clarity'), findsOneWidget);
    expect(find.text('Evening'), findsOneWidget);
    expect(find.text('Daily Goal'), findsOneWidget);
    expect(find.text('Enter Player'), findsOneWidget);
    expect(find.textContaining('Practice NowssB 2 times'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('pre_entry_routine_btn')));
    await tester.pump();
    expect(openedRoutine, 1);

    await tester.tap(find.byKey(const ValueKey('pre_entry_reminder_btn')));
    await tester.pump();
    expect(openedReminder, 1);

    await tester.tap(find.byKey(const ValueKey('pre_entry_enter_player_btn')));
    await tester.pump();
    expect(enteredPlayer, 1);

    await tester.tap(find.byKey(const ValueKey('pre_entry_menu_btn')));
    await tester.pump();
    expect(openedMenu, 1);

    await tester.tap(find.byKey(const ValueKey('pre_entry_orb_calm')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('pre_entry_orb_clarity')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('pre_entry_orb_evening')));
    await tester.pump();
    expect(pickedFocuses, [
      PlayerEntryFocus.calm,
      PlayerEntryFocus.clarity,
      PlayerEntryFocus.evening,
    ]);
  });

  for (final spec in [
    (name: '360x780', size: const Size(360, 780), textScale: 1.0),
    (name: '360x780@1.3x', size: const Size(360, 780), textScale: 1.3),
    (name: '390x844', size: const Size(390, 844), textScale: 1.0),
    (name: '1024x768 tablet', size: const Size(1024, 768), textScale: 1.0),
  ]) {
    testWidgets('zero overflow at ${spec.name}', (tester) async {
      tester.view.physicalSize = Size(spec.size.width * 2, spec.size.height * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);

      final errors = <FlutterErrorDetails>[];
      final prev = FlutterError.onError;
      FlutterError.onError = (d) {
        if (d.exception is TestFailure) { prev?.call(d); return; }
        errors.add(d);
      };
      addTearDown(() => FlutterError.onError = prev);

      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          home: MediaQuery(
            data: MediaQueryData(
              size: spec.size,
              devicePixelRatio: 2.0,
              textScaler: TextScaler.linear(spec.textScale),
            ),
            child: PlayerPreEntryScreen(
              userNameOverride: 'Ribon',
              completedTodayOverride: 1,
              dailyGoalOverride: 2,
              onEnterPlayer: () {},
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 120));

      expect(errors, isEmpty, reason: 'Unexpected layout/overflow errors at ${spec.name}: $errors');
    });
  }

  testWidgets('renders high-res preview PNG at 390x844 2x DPR', (tester) async {
    await tester.runAsync(_loadDmSans);

    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: RepaintBoundary(
          key: _shotKey,
          child: PlayerPreEntryScreen(
            userNameOverride: 'Ribon',
            completedTodayOverride: 1,
            dailyGoalOverride: 2,
            onEnterPlayer: () {},
          ),
        ),
      ),
    );

    await tester.runAsync(() async {
      final ctx = tester.element(find.byType(PlayerPreEntryScreen));
      for (final f in PlayerEntryFocus.values) {
        await precacheImage(AssetImage(f.asset), ctx);
      }
      await Future<void>.delayed(const Duration(milliseconds: 80));
    });
    await tester.pump(const Duration(milliseconds: 160));
    await tester.pump(const Duration(milliseconds: 80));

    final bytes = await tester.runAsync(() async {
      final boundary = _shotKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final img = await boundary.toImage(pixelRatio: 2.0);
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      return data!.buffer.asUint8List();
    });

    Directory(_outDir).createSync(recursive: true);
    File('$_outDir/built-player-entry.png').writeAsBytesSync(bytes!);
    expect(File('$_outDir/built-player-entry.png').lengthSync(), greaterThan(10000));
  });
}
