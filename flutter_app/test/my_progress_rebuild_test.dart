/// Rebuilt My Progress: one copy of each stat, working tiles and goal card.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:nowssb/data/content.dart';
import 'package:nowssb/features/progress/my_progress_screen.dart';
import 'package:nowssb/features/progress/progress_goal.dart';
import 'package:nowssb/features/progress/progress_words_grid.dart';
import 'package:nowssb/screens/saved_words.dart';

Future<void> _openHome(WidgetTester tester) async {
  tester.view.physicalSize = const Size(412 * 3, 1100 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const MaterialApp(home: MyProgressScreen()));
  for (var i = 0; i < 20 && find.text('Minutes').evaluate().isEmpty; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'nwsb_progress_intro_v1': true,
      'nwsb_liked_words': ['aarogya', 'shanti'],
    });
    await ProgressGoal.instance.load();
    await ProgressGoal.instance.markIntroSeen();
    await ContentStore.instance.start();
  });

  testWidgets('progress home shows each stat once', (tester) async {
    await _openHome(tester);
    expect(find.text('My Progress'), findsOneWidget);
    expect(find.text('Minutes'), findsOneWidget);
    expect(find.text('Words learned'), findsOneWidget);
    expect(find.text('Saved words'), findsOneWidget);
    expect(find.text('Sessions'), findsOneWidget);
    for (var i = 0; i < 12 && find.text('2').evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('2'), findsWidgets);
    expect(find.text('Collections'), findsOneWidget);
    expect(find.byKey(const ValueKey('progress-collection-0')), findsNothing);
    expect(find.text('Request a word'), findsNothing);
    expect(find.byIcon(Icons.home_rounded), findsNothing);
  });

  testWidgets('stat tiles and goal card open real screens', (tester) async {
    await _openHome(tester);

    await tester.tap(find.byKey(const ValueKey('progress-next-card')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(ProgressWordsGrid), findsOneWidget);
  });

  testWidgets('saved words tile opens the saved library', (tester) async {
    await _openHome(tester);
    await tester.tap(find.byKey(const ValueKey('progress-saved')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(SavedWordsScreen), findsOneWidget);
  });

  testWidgets('goal opener opens the daily goal screen', (tester) async {
    await _openHome(tester);
    await tester.tap(find.byKey(const ValueKey('progress-goal-card')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(ProgressGoalScreen), findsOneWidget);
    expect(find.text('Daily practice'), findsOneWidget);
  });

  testWidgets('collections opener opens the collections page', (tester) async {
    await _openHome(tester);
    await tester.tap(find.byKey(const ValueKey('progress-collections-open')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(ProgressCollectionsScreen), findsOneWidget);
    expect(find.text('Request a word'), findsOneWidget);
  });
}
