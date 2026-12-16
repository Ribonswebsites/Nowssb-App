// Dec 16 (Ribon): things that didn't work, plus the Player's How it works
// pop-up and its word info sheet, are removed completely. This keeps them gone.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/content.dart';
import 'package:nowssb/data/entitlements.dart';
import 'package:nowssb/data/models.dart';
import 'package:nowssb/widgets/app_destinations.dart';
import 'package:nowssb/data/word_voice.dart';
import 'package:nowssb/features/stage_practice/stage_progress.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/practice_player.dart';
import 'package:nowssb/shell/nav_shell.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';
import 'support/client_words_fixture.dart';
import 'support/offline_google_fonts.dart';

Word _word(String key) => ContentStore.instance.library.firstWhere((w) => w.key == key);

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await setUpOfflineGoogleFonts();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('flutter_tts'), (_) async => 1);
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
  });
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    StageProgressStore.debugAccount = 'removed-items';
    StageProgressStore.instance.debugReset();
    ContentStore.instance.debugSetClientWords(clientWordItems());
    WordVoice.debugPlay = (w, stopped) async {
      for (var i = 0; i < 30 && !stopped(); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      return true;
    };
    Entitlements.instance.debugSet(uid: 'removed-items', tier: 'resonance', until: DateTime.now().add(const Duration(days: 30)));
  });
  tearDown(() {
    VideoPool.instance.debugDropAll();
    WordVoice.debugPlay = null;
  });

  Future<void> run(WidgetTester t, int frames) async {
    for (var i = 0; i < frames; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> openPlayer(WidgetTester t, Word w, Size size) async {
    t.view.physicalSize = size * 2;
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      home: NavScope(
        go: (_) {},
        child: Builder(
          builder: (ctx) => Scaffold(
            body: TextButton(
              key: const ValueKey('open'),
              onPressed: () => Navigator.of(ctx).push(MaterialPageRoute<void>(
                  builder: (_) => PracticePlayerScreen(words: [w], title: 'Evening Practice', showIntro: false))),
              child: const Text('Home'),
            ),
          ),
        ),
      ),
    ));
    await t.tap(find.byKey(const ValueKey('open')));
    await run(t, 10);
  }

  for (final (name, size) in [('phone', const Size(412, 915)), ('tablet', const Size(1280, 800))]) {
    testWidgets('$name: the Player has no How it works or word info button, and no Sounds Equalizer', (t) async {
      final key = ContentStore.instance.library.first.key;
      await openPlayer(t, _word(key), size);
      expect(find.byType(PracticePlayerScreen), findsOneWidget);
      expect(find.byKey(const ValueKey('player-how-it-works-btn')), findsNothing);
      expect(find.byIcon(Icons.info_outline_rounded), findsNothing);
      expect(find.byIcon(Icons.help_outline_rounded), findsNothing);
      expect(find.bySemanticsLabel('How it works'), findsNothing);
      expect(find.bySemanticsLabel('Word info'), findsNothing);
      // The Player's own controls are still there.
      expect(find.byIcon(Icons.settings_rounded), findsWidgets);
      final tools = find.byIcon(Icons.dashboard_customize_outlined);
      if (tools.evaluate().isNotEmpty) {
        await t.tap(tools.first, warnIfMissed: false);
        await run(t, 4);
        if (find.text('Quick tools').evaluate().isNotEmpty) {
          expect(find.text('Know the meaning'), findsOneWidget);
          expect(find.text('Sounds Equalizer'), findsNothing);
        }
      }
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 2));
    });
  }

  test('menu and Settings search have no How it works entry', () {
    for (final d in [...menuDestinations, ...settingsDestinations]) {
      expect(d.id, isNot('howitworks'));
      expect(d.title, isNot('How it works'));
    }
  });

  test('removed pieces stay removed from the code', () {
    expect(File('lib/widgets/how_it_works_card.dart').existsSync(), isFalse);
    expect(File('lib/screens/sound_settings_sheet.dart').existsSync(), isFalse);
    final player = File('lib/screens/practice_player.dart').readAsStringSync();
    for (final gone in ['_PlayerInfoSheet', 'showHowItWorks', 'Sounds Equalizer', "'Word info'", '_RadialOption', 'Syllable recordings']) {
      expect(player.contains(gone), isFalse, reason: gone);
    }
    final settings = File('lib/screens/app_settings.dart').readAsStringSync();
    expect(settings.contains("title: 'How it works'"), isFalse);
    final store = File('lib/screens/store/store_home_sections.dart').readAsStringSync();
    expect(store.contains("_toast('Liked"), isFalse, reason: 'Like button that saved nothing');
    final sound = File('lib/screens/sound_library.dart').readAsStringSync();
    expect(sound.contains('Icons.share_outlined'), isFalse, reason: 'Share icon that opened the Store');
  });
}
