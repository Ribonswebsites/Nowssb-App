/// Daily Life practices. Each Listen action maps onto existing NowssB words.
library;

import 'daily_life_assets.dart';

class DailyLifePractice {
  const DailyLifePractice({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.minutes,
    required this.art,
    required this.artFallback,
    required this.category,
    required this.filters,
    required this.wordKeys,
    this.progress = 0.35,
  });

  final String id;
  final String title;
  final String subtitle;
  final int minutes;
  final String art;
  final int artFallback;
  final String category;
  final List<String> filters;
  final List<String> wordKeys;
  final double progress;
}

const kDailyLifeFilters = <String>[
  'All Practices',
  'Beginner',
  'Reduces Stress',
  'Self-control',
];

const kDailyLifeCategories = <String>[
  'Music',
  'Mix',
  'Sleep',
  'Ambient',
  'Breath',
];

const kDailyLifePractices = <DailyLifePractice>[
  DailyLifePractice(
    id: 'breath',
    title: 'Breath Awareness',
    subtitle: 'Follow the breath until the mind is quiet.',
    minutes: 25,
    art: DailyLifeAssets.breath,
    artFallback: DailyLifeAssets.breathFallback,
    category: 'Breath',
    filters: ['Beginner', 'Reduces Stress', 'Self-control'],
    wordKeys: ['prana', 'vata', 'ojas'],
    progress: 0.58,
  ),
  DailyLifePractice(
    id: 'calming',
    title: 'Calming Meditation',
    subtitle: 'A slow sit in warm mist and soft sound.',
    minutes: 20,
    art: DailyLifeAssets.calm,
    artFallback: DailyLifeAssets.calmFallback,
    category: 'Ambient',
    filters: ['Beginner', 'Reduces Stress'],
    wordKeys: ['soma', 'kapha', 'chandra'],
    progress: 0.22,
  ),
  DailyLifePractice(
    id: 'relief',
    title: 'Relief Meditation',
    subtitle: 'Release tension and savor\ncalmness with NowssB.',
    minutes: 18,
    art: DailyLifeAssets.silk,
    artFallback: DailyLifeAssets.silkFallback,
    category: 'Mix',
    filters: ['Beginner', 'Reduces Stress'],
    wordKeys: ['prana', 'ananda', 'soma'],
    progress: 0.42,
  ),
  DailyLifePractice(
    id: 'sleep',
    title: 'Sleep Drift',
    subtitle: 'Liquid light for the last hour of the day.',
    minutes: 30,
    art: DailyLifeAssets.orb,
    artFallback: DailyLifeAssets.orbFallback,
    category: 'Sleep',
    filters: ['Reduces Stress'],
    wordKeys: ['chandra', 'soma', 'ojas'],
    progress: 0.12,
  ),
  DailyLifePractice(
    id: 'music',
    title: 'Sound Music',
    subtitle: 'Natural-origin tones under a steady pulse.',
    minutes: 16,
    art: DailyLifeAssets.silk,
    artFallback: DailyLifeAssets.silkFallback,
    category: 'Music',
    filters: ['Beginner'],
    wordKeys: ['surya', 'tejas', 'shakti'],
    progress: 0.3,
  ),
  DailyLifePractice(
    id: 'focus',
    title: 'Steady Focus',
    subtitle: 'Hold one sound until attention stays put.',
    minutes: 12,
    art: DailyLifeAssets.breath,
    artFallback: DailyLifeAssets.breathFallback,
    category: 'Mix',
    filters: ['Self-control'],
    wordKeys: ['tejas', 'shakti', 'aarogya'],
    progress: 0.48,
  ),
];

DailyLifePractice dailyLifePracticeById(String id) {
  for (final p in kDailyLifePractices) {
    if (p.id == id) return p;
  }
  return kDailyLifePractices.first;
}

List<DailyLifePractice> dailyLifeFiltered({
  String filter = 'All Practices',
  String? category,
}) {
  return [
    for (final p in kDailyLifePractices)
      if ((filter == 'All Practices' || p.filters.contains(filter)) &&
          (category == null || category.isEmpty || p.category == category))
        p,
  ];
}
