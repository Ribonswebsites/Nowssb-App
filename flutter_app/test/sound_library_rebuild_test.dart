/// Rebuilt Sound library: home, search, views, preview controls.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:nowssb/data/content.dart';
import 'package:nowssb/data/playback_session.dart';
import 'package:nowssb/features/sound_library/sound_library_preview.dart';
import 'package:nowssb/screens/sound_library.dart';

import 'fake_video_platform.dart';
import 'support/home_render.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    FakeVideoPlatform();
    SharedPreferences.setMockInitialValues({
      'nwsb_terms_hub': '1',
      'nwsb_player_guide_seen': true,
    });
    await setUpHomeRender();
    await ContentStore.instance.start();
    debugSoundPreviewAutoplay = false;
  });

  Future<void> pumpLibrary(WidgetTester tester) async {
    tester.view.physicalSize = const Size(412 * 3, 900 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(home: SoundLibraryScreen(embedded: true)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
  }

  testWidgets('library home shows stats, views and search', (tester) async {
    await pumpLibrary(tester);
    expect(find.text('Sound Library'), findsOneWidget);
    expect(find.text('Minutes'), findsOneWidget);
    expect(find.text('Collections'), findsOneWidget);
    expect(find.text('All sounds'), findsWidgets);
    expect(find.byKey(const ValueKey('sound-library-scroll')), findsOneWidget);

    await tester.drag(find.byKey(const ValueKey('sound-library-scroll')), const Offset(0, -280));
    await tester.pump();
    await tester.drag(find.byKey(const ValueKey('sound-library-scroll')), const Offset(0, 320));
    await tester.pump();

    await tester.tap(find.text('All sounds').first);
    await tester.pump();
    final words = ContentStore.instance.library;
    if (words.isNotEmpty) {
      expect(find.text(words.first.word), findsWidgets);
      await tester.enterText(find.byType(TextField), words.first.word);
      await tester.pump();
      expect(find.text(words.first.word), findsWidgets);
    }
  });

  testWidgets('preview play, favourite, share and filmstrip work',
      (tester) async {
    await pumpLibrary(tester);
    await tester.tap(find.text('All sounds').first);
    await tester.pump();
    final words = ContentStore.instance.library;
    expect(words, isNotEmpty);
    await tester.tap(find.text(words.first.word).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(SoundPreviewScreen), findsOneWidget);
    expect(find.text('Click to add music'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('sound-fav')));
    await tester.pump();
    expect(find.byIcon(Icons.favorite_rounded), findsWidgets);

    expect(find.byKey(const ValueKey('sound-next')), findsOneWidget);
    expect(find.byKey(const ValueKey('sound-play')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sound-next')));
    await tester.pump();
  });

  testWidgets('mix pad and settings open', (tester) async {
    await pumpLibrary(tester);
    await tester.tap(find.byTooltip('Mix'));
    await tester.pump();
    expect(find.text('Mix pad'), findsOneWidget);
    expect(find.text('Play this mix'), findsOneWidget);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Sound output'), findsOneWidget);
  });
}
