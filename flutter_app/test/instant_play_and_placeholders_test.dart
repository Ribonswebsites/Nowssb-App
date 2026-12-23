import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nowssb/data/models.dart';
import 'package:nowssb/data/word_voice.dart';
import 'package:nowssb/media/video_pool.dart';
import 'package:nowssb/screens/practice_overlay.dart';
import 'package:nowssb/screens/practice_player.dart';
import 'package:nowssb/shell/nav_shell.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video_platform.dart';

final _testWord = Word.from({
  'word': 'AMERICA',
  'meaning': 'Resonance word',
  'origin': 'NowssB',
  'voice': 'asset:assets/words/america/america_stage1_clean.m4a',
  'audio': 'asset:assets/words/america/america_stage1_clean.m4a',
  'price': 0,
})!;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    FakeVideoPlatform();
    VideoPool.debugDeadlines = false;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({
      'nwsb_player_guide_seen': true,
      'nwsb_player_intro_seen': true,
      'hasSeenPronunciationSurvey': true,
    });
    WordVoice.debugPlay = null;
    WordVoice.debugPlayed.clear();
  });

  tearDown(() {
    VideoPool.instance.debugDropAll();
    WordVoice.debugPlay = null;
    WordVoice.debugPlayed.clear();
  });

  testWidgets('Play button starts immediately on frame 1 of entering Player', (t) async {
    final playStarted = Completer<void>();
    final holdPlay = Completer<void>();
    WordVoice.debugPlay = (w, stopped) async {
      if (!playStarted.isCompleted) playStarted.complete();
      await holdPlay.future;
      return true;
    };

    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.resetPhysicalSize);

    await t.pumpWidget(MaterialApp(
      home: NavScope(
        go: (_) {},
        child: PracticePlayerScreen(
          words: [_testWord],
          title: 'AMERICA',
          showIntro: false,
        ),
      ),
    ));

    // Frame 1: Play icon is visible and responds on the very first tap.
    final playBtn = find.byIcon(Icons.play_arrow_rounded);
    expect(playBtn, findsOneWidget);

    await t.ensureVisible(playBtn);
    await t.tap(playBtn);
    await t.pump();

    // Immediately transitions to playing state (pause icon) and starts audio.
    expect(find.byIcon(Icons.pause_rounded), findsOneWidget);
    expect(playStarted.isCompleted, isTrue);

    holdPlay.complete();
    await t.pump(const Duration(milliseconds: 50));
  });

  testWidgets('Practice button opens PracticeLabSheet immediately on frame 1 of entering Player', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.resetPhysicalSize);

    await t.pumpWidget(MaterialApp(
      home: NavScope(
        go: (_) {},
        child: PracticePlayerScreen(
          words: [_testWord],
          title: 'AMERICA',
          showIntro: false,
        ),
      ),
    ));

    final practiceBtn = find.byType(PracticeDockOrb);
    expect(practiceBtn, findsOneWidget);

    // Frame 1 tap must open PracticeLabSheet right away without swallowing the tap.
    await t.ensureVisible(practiceBtn);
    await t.tap(practiceBtn);
    await t.pump(const Duration(milliseconds: 100));

    expect(find.byType(PracticeLabSheet), findsOneWidget);
  });

  test('No placeholder or developer strings remain in user-facing lib/ files', () {
    final banned = <RegExp>[
      RegExp(r"section:\$\{config\.type\}"),
      RegExp(r'Personal Coach needs Firebase'),
      RegExp(r"'Coming soon'"),
      RegExp(r'Teacher recorded'),
      RegExp(r'Teacher-recorded'),
      RegExp(r'your teacher'),
      RegExp(r'the teacher'),
      RegExp(r'Reference not added yet'),
      RegExp(r'Reference recording not added yet'),
      RegExp(r"'Sample this'"),
    ];

    final libDir = Directory('lib');
    expect(libDir.existsSync(), isTrue);

    final violations = <String>[];
    for (final entity in libDir.listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final norm = entity.path.replaceAll('\\', '/');
      if (norm.contains('lib/admin/')) continue;
      final lines = entity.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final trimmed = lines[i].trim();
        if (trimmed.startsWith('//') || trimmed.startsWith('///') || trimmed.startsWith('*')) continue;
        if (trimmed.startsWith('debugPrint(') || trimmed.startsWith('print(')) continue;
        for (final rx in banned) {
          if (rx.hasMatch(trimmed)) {
            violations.add('$norm:${i + 1}: $trimmed');
          }
        }
      }
    }

    expect(violations, isEmpty, reason: 'Found placeholder/developer strings:\n${violations.join('\n')}');
  });
}
