/// Opening a playlist track: the real Player, the same way the rest of the
/// app opens it (Sound Library, Practice, Home).
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/app_haptics.dart';
import '../../data/models.dart';
import '../../data/playback_session.dart';
import '../../data/recently_played.dart';
import '../practice_player.dart';

/// Pushes [PracticePlayerScreen] with [words] as its queue, starting at
/// [start]. The Player always starts at the first word of its queue, so the
/// queue is rotated to begin at the chosen track and still holds the whole
/// playlist after it (the same thing the Progress page does).
///
/// [fromPill]: reopening what the mini pill is playing, like the shell's own
/// mini player, so no intro.
Future<void> openPlaylistInPlayer(
  BuildContext context, {
  required List<Word> words,
  required String title,
  int start = 0,
  bool fromPill = false,
}) async {
  if (words.isEmpty) return;
  AppHaptics.selection();
  final i = start.clamp(0, words.length - 1);
  final queue = [...words.skip(i), ...words.take(i)];
  final s = PlaybackSession.instance;
  if (s.active) {
    // The Player takes over the sound; the pill hides while it is open and
    // the Player hands back to it when it is minimized.
    if (s.playing) await s.pause();
    s.expand();
  }
  // Recently Played lists what was opened to play, as the pill did.
  unawaited(RecentlyPlayed.instance.record(queue.first));
  if (!context.mounted) return;
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => PracticePlayerScreen(
        words: queue,
        title: title,
        showIntro: !fromPill,
      ),
    ),
  );
}
