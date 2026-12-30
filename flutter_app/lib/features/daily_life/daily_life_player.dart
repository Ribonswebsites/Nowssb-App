/// Opens the existing NowssB player with words that match a Daily Life practice.
library;

import 'package:flutter/material.dart';

import '../../data/content.dart';
import '../../data/models.dart';
import '../../screens/practice_player.dart';
import 'daily_life_data.dart';

@visibleForTesting
void Function(BuildContext context, DailyLifePractice practice)?
    debugDailyLifeListen;

Word dailyLifeFallbackWord(DailyLifePractice practice) {
  return Word(
    key: 'daily-life-${practice.id}',
    word: practice.title,
    deva: '',
    translit: practice.title,
    phonetic: practice.title,
    parts: [
      WordPart(
        roman: practice.title,
        deva: '',
        hold: 2,
        say: 'Listen slowly and breathe with the sound.',
        audio: '',
      ),
    ],
    audioMale: '',
    audioFemale: '',
    organ: '',
    origin: 'Natural Origin',
    benefit: practice.subtitle.replaceAll('\n', ' '),
    meaning: practice.title,
    mouthPos: '',
    resonance: '',
    mistake: '',
    tip: 'Stay with the sound until the session ends.',
    categories: const ['Daily Life'],
    gender: 'both',
    time: 'any',
    price: 0,
    img: practice.art,
  );
}

List<Word> dailyLifeWordsFor(DailyLifePractice practice) {
  final library = ContentStore.instance.library;
  final picked = <Word>[];
  for (final key in practice.wordKeys) {
    for (final word in library) {
      if (word.key.toLowerCase() == key ||
          word.word.toLowerCase() == key.toLowerCase()) {
        if (!picked.any((w) => w.key == word.key)) picked.add(word);
        break;
      }
    }
  }
  if (picked.isEmpty) {
    picked.addAll(library.take(4));
  }
  if (picked.isEmpty) {
    picked.add(dailyLifeFallbackWord(practice));
  }
  return picked;
}

Future<void> openDailyLifeListen(
  BuildContext context,
  DailyLifePractice practice,
) async {
  final override = debugDailyLifeListen;
  if (override != null) {
    override(context, practice);
    return;
  }
  final words = dailyLifeWordsFor(practice);
  if (!context.mounted) return;
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => PracticePlayerScreen(
        words: words,
        title: practice.title,
        showIntro: false,
      ),
    ),
  );
}
