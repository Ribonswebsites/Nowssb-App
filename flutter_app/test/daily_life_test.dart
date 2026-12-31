/// Daily Life: home card, first-run guide, chips, filters, carousel, Listen.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:nowssb/features/daily_life/daily_life_data.dart';
import 'package:nowssb/features/daily_life/daily_life_entry.dart';
import 'package:nowssb/features/daily_life/daily_life_player.dart';
import 'package:nowssb/features/daily_life/daily_life_shell.dart';
import 'package:nowssb/features/daily_life/daily_life_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    debugDailyLifeListen = null;
    await DailyLifeStore.instance.load();
  });

  tearDown(() {
    debugDailyLifeListen = null;
  });

  Future<void> pumpShell(WidgetTester tester, {bool seen = true}) async {
    SharedPreferences.setMockInitialValues({
      if (seen) kDailyLifeGuideSeenKey: true,
    });
    await DailyLifeStore.instance.load();
    tester.view.physicalSize = const Size(412 * 3, 900 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: DailyLifeShell()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
  }

  test('filters keep matching practices', () {
    expect(dailyLifeFiltered(), hasLength(kDailyLifePractices.length));
    expect(
      dailyLifeFiltered(filter: 'Self-control').map((p) => p.id),
      containsAll(['breath', 'focus']),
    );
    expect(
      dailyLifeFiltered(category: 'Sleep').single.id,
      'sleep',
    );
  });

  test('Listen falls back to a local word when the library is empty', () {
    final words = dailyLifeWordsFor(dailyLifePracticeById('relief'));
    expect(words, isNotEmpty);
    expect(words.first.word, isNotEmpty);
  });

  testWidgets('first open shows the guide, then remembers it', (tester) async {
    await pumpShell(tester, seen: false);
    expect(find.text('Welcome to Daily Life'), findsOneWidget);
    await tester.tap(find.text('Skip'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Relief\nMeditation'), findsOneWidget);
    expect(DailyLifeStore.instance.guideSeen, isTrue);
  });

  testWidgets('home chips, menu, tabs and Listen all go somewhere',
      (tester) async {
    DailyLifePractice? heard;
    debugDailyLifeListen = (_, practice) => heard = practice;

    await pumpShell(tester);
    expect(find.text('Hi, friend!'), findsOneWidget);
    expect(find.text('Recommended'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('daily-life-listen-home')));
    await tester.pump();
    expect(heard?.id, 'relief');

    await tester.ensureVisible(find.byKey(const ValueKey('daily-life-cat-Breath')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('daily-life-cat-Breath')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.textContaining('Breath practices'), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('daily-life-recommended')));
    await tester.pump();
    expect(find.textContaining('Which meditation'), findsOneWidget);

    await tester.tap(find.text('Beginner'));
    await tester.pump();
    expect(find.textContaining('Breath'), findsWidgets);

    await tester.tap(find.byTooltip('Back'));
    await tester.pump();
    await tester.tap(find.byTooltip('Breath'));
    await tester.pump();
    expect(find.text('Breathe in'), findsOneWidget);

    await tester.tap(find.byTooltip('Saved'));
    await tester.pump();
    expect(find.text('Nothing saved yet.'), findsOneWidget);

    await tester.tap(find.byTooltip('Profile'));
    await tester.pump();
    expect(find.text('Open Daily Life guide'), findsOneWidget);

    await tester.tap(find.byTooltip('Home'));
    await tester.pump();
    await tester.tap(find.byTooltip('Menu'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Guide'), findsOneWidget);
    await tester.tap(find.text('Guide'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Welcome to Daily Life'), findsOneWidget);
  });

  testWidgets('the home card opens Daily Life', (tester) async {
    SharedPreferences.setMockInitialValues({kDailyLifeGuideSeenKey: true});
    await DailyLifeStore.instance.load();
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: DailyLifeHomeCard())),
    );
    await tester.tap(find.byKey(const ValueKey('daily-life-home-card')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(DailyLifeShell), findsOneWidget);
  });
}
