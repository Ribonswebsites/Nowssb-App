// Ribon, Dec 16: the orb animation plays only in the Player and the Sound
// Library. Everywhere else a loader is a plain white ring, and the orb
// videos are gone from other pages.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_thinking_orbs/flutter_thinking_orbs.dart';
import 'package:nowssb/widgets/app_thinking_loader.dart';

void main() {
  testWidgets('a loader without orb: true is a plain white ring, no orb animation', (t) async {
    await t.pumpWidget(const MaterialApp(home: Scaffold(body: Center(child: AppThinkingLoader(label: 'Preparing…', state: OrbState.composing)))));
    await t.pump(const Duration(milliseconds: 100));
    expect(find.byType(ThinkingOrb), findsNothing);
    expect(find.byKey(const ValueKey('plain-loader')), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Preparing…'), findsOneWidget);
  });

  testWidgets('the Player and Sound Library pass orb: true and keep the orb', (t) async {
    await t.pumpWidget(const MaterialApp(home: Scaffold(body: Center(child: AppThinkingLoader(orb: true, size: 40, state: OrbState.composing)))));
    await t.pump(const Duration(milliseconds: 100));
    expect(find.byType(ThinkingOrb), findsOneWidget);
  });

  test('orb: true only in the Player, its Practice pop-up and the Sound Library', () {
    const allowed = {
      'lib/screens/practice_player.dart',
      'lib/screens/practice_overlay.dart',
      'lib/screens/sound_library.dart',
    };
    final offenders = <String>[];
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'))) {
      final src = f.readAsStringSync();
      if (src.contains('orb: true') && src.contains('AppThinkingLoader') && !allowed.contains(f.path)) offenders.add(f.path);
    }
    expect(offenders, isEmpty);
  });

  test('ThinkingOrb is drawn directly only by the loader and the admin animation pickers', () {
    const allowed = {
      'lib/widgets/app_thinking_loader.dart',
      'lib/admin/orb_picker.dart',
      'lib/admin/editor/tab_animation.dart',
      'lib/admin/layout/anims/anims_orbs.dart',
    };
    final offenders = <String>[];
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'))) {
      if (RegExp(r'ThinkingOrb\(').hasMatch(f.readAsStringSync()) && !allowed.contains(f.path)) offenders.add(f.path);
    }
    expect(offenders, isEmpty);
  });

  test('no orb videos on other pages', () {
    final store = File('lib/screens/store/store_home_sections.dart').readAsStringSync();
    expect(store, isNot(contains('store-orb-box.mp4')));
    final fashion = File('lib/screens/fashion/sections_bottom.dart').readAsStringSync();
    expect(fashion, isNot(contains("clip: 'assets/video/orb-loop.mp4'")));
    final practice = File('lib/screens/practice_overlay.dart').readAsStringSync();
    expect(practice, isNot(contains('silver-waves.mp4')));
    expect(practice, isNot(contains('_CountBurst')));
    expect(practice, isNot(contains('_ListeningOrb')));
  });
}
