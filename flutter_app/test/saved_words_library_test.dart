import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:nowssb/data/content.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/screens/player_settings.dart';
import 'package:nowssb/screens/practice_player.dart';
import 'package:nowssb/screens/saved_words.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await ContentStore.instance.start();
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Settings.instance.setTopPicksSkin(false);
  });

  Future<void> pumpLibrary(WidgetTester tester, {bool grove = false}) async {
    await Settings.instance.setTopPicksSkin(grove);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(home: SavedWordsScreen()),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Classic Library shows saved score, suggested words, and chrome',
      (tester) async {
    await pumpLibrary(tester);
    expect(find.text('Library'), findsOneWidget);
    expect(find.text('Personalized for you'), findsOneWidget);
    expect(find.text('0'), findsWidgets);
    expect(find.text('of your library'), findsOneWidget);
    expect(find.text('AAROGYA'), findsWidgets);
    expect(
      find.image(const AssetImage('assets/store/nowssb-store-mark.png')),
      findsNothing,
    );
    expect(
      find.byWidgetPredicate((widget) {
        if (widget is! Image) return false;
        final image = widget.image;
        final provider = image is ResizeImage ? image.imageProvider : image;
        return provider is AssetImage &&
            provider.assetName == 'assets/library/token-butter.jpg';
      }),
      findsWidgets,
    );
    expect(find.byTooltip('Back'), findsOneWidget);
    expect(find.byTooltip('Practice history'), findsOneWidget);
    expect(find.byTooltip('Player settings'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Grove Library keeps the same words and chrome', (tester) async {
    await pumpLibrary(tester, grove: true);
    expect(find.text('Library'), findsOneWidget);
    expect(find.text('Personalized for you'), findsOneWidget);
    expect(find.text('PRANA'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('saved words are counted and open the player', (tester) async {
    SharedPreferences.setMockInitialValues({
      'nwsb_liked_words': ['AAROGYA', 'PRANA'],
    });
    await pumpLibrary(tester);
    expect(find.text('2'), findsWidgets);
    expect(find.text('Play AAROGYA'), findsOneWidget);

    await tester.tap(find.text('Play AAROGYA'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(PracticePlayerScreen), findsOneWidget);
  });

  testWidgets('settings opens from the Library chrome', (tester) async {
    await pumpLibrary(tester);
    await tester.tap(find.byTooltip('Player settings'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(PlayerSettingsScreen), findsOneWidget);
  });

  testWidgets('history opens real practice sessions', (tester) async {
    await pumpLibrary(tester);
    await tester.tap(find.byTooltip('Practice history'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Practice history'), findsOneWidget);
    expect(find.text('No completed practice yet.'), findsOneWidget);
  });

  testWidgets('suggested play button opens the suggested queue', (tester) async {
    await pumpLibrary(tester);
    await tester.tap(find.byTooltip('Play suggested words'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(PracticePlayerScreen), findsOneWidget);
  });

  testWidgets('card play opens that word', (tester) async {
    await pumpLibrary(tester);
    await tester.tap(find.text('AAROGYA'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(PracticePlayerScreen), findsOneWidget);
  });

  testWidgets('long press removes a saved word', (tester) async {
    SharedPreferences.setMockInitialValues({
      'nwsb_liked_words': ['AAROGYA', 'PRANA'],
    });
    await pumpLibrary(tester);
    await tester.longPress(find.text('AAROGYA'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Remove AAROGYA?'), findsOneWidget);
    await tester.tap(find.text('Remove'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Play AAROGYA'), findsNothing);
    expect(find.text('Saved'), findsWidgets);
  });
}
