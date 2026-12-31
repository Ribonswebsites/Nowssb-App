/// My Progress — short overview, with goal, collections, and each stat on
/// its own page. No second bottom navigation.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/app_haptics.dart';
import '../../data/content.dart';
import '../../data/practice_progress.dart';
import '../../screens/saved_words.dart';
import '../../screens/sound_library.dart';
import '../../screens/store/request_words.dart';
import '../../widgets/user_avatar.dart';
import '../routine/routine_store.dart';
import 'progress_goal.dart';
import 'progress_intro_screen.dart';
import 'progress_look.dart';
import 'progress_modes_screen.dart';
import 'progress_schedule.dart';
import 'progress_sources.dart';
import 'progress_stats_screen.dart';
import 'progress_words_grid.dart';
import 'today_schedule_screen.dart';

const _page = Color(0xFFDADADA);
const _yellow = Color(0xFFF4F43A);

const _collectionArt = <String>[
  'assets/images/earn_orb_amber.jpg',
  'assets/images/update_orb_teal.png',
  'assets/daily_life/orb.jpg',
  'assets/images/earn_orb_blue.jpg',
];

class MyProgressScreen extends StatefulWidget {
  const MyProgressScreen({super.key, this.forceIntro = false});

  /// Tests and the reopen control can force the guide.
  final bool forceIntro;

  @override
  State<MyProgressScreen> createState() => _MyProgressScreenState();
}

class _MyProgressScreenState extends State<MyProgressScreen> {
  bool _ready = false;
  bool _showIntro = false;

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    await ProgressGoal.instance.load();
    unawaited(RoutineStore.instance.start());
    unawaited(PracticeProgress.instance.start());
    unawaited(ContentStore.instance.start());
    ProgressSources.instance.start();
    if (!mounted) return;
    setState(() {
      _ready = true;
      _showIntro = widget.forceIntro || !ProgressGoal.instance.introSeen;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return const Scaffold(backgroundColor: _page, body: SizedBox.expand());
    }
    if (_showIntro) {
      return ProgressIntroScreen(onFinished: () {
        if (mounted) setState(() => _showIntro = false);
      });
    }
    return const MyProgressBody();
  }
}

class MyProgressBody extends StatefulWidget {
  const MyProgressBody({super.key});

  @override
  State<MyProgressBody> createState() => _MyProgressBodyState();
}

class _MyProgressBodyState extends State<MyProgressBody> {
  int _savedCount = 0;

  @override
  void initState() {
    super.initState();
    RoutineStore.instance.addListener(_tick);
    PracticeProgress.instance.addListener(_tick);
    ProgressGoal.instance.addListener(_tick);
    ContentStore.instance.addListener(_tick);
    unawaited(ContentStore.instance.start());
    _loadSaved();
  }

  @override
  void dispose() {
    RoutineStore.instance.removeListener(_tick);
    PracticeProgress.instance.removeListener(_tick);
    ProgressGoal.instance.removeListener(_tick);
    ContentStore.instance.removeListener(_tick);
    super.dispose();
  }

  Future<void> _loadSaved() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getStringList('nwsb_liked_words') ?? const <String>[];
      if (mounted) setState(() => _savedCount = raw.length);
    } catch (_) {}
  }

  void _tick() {
    if (mounted) setState(() {});
  }

  Future<void> _openSchedule() async {
    AppHaptics.selection();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const TodayScheduleScreen()),
    );
  }

  Future<void> _reopenGuide() async {
    AppHaptics.selection();
    await ProgressGoal.instance.reopenIntro();
    if (!mounted) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => ProgressIntroScreen(onFinished: () => Navigator.pop(context)),
    ));
  }

  void _push(Widget page) {
    AppHaptics.selection();
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page)).then((_) {
      if (mounted) _loadSaved();
    });
  }

  int get _goalPercent {
    final goal = ProgressGoal.instance.goal;
    if (goal <= 0) return 0;
    return ((PracticeProgress.instance.todaySessions / goal) * 100)
        .round()
        .clamp(0, 100);
  }

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    final practice = PracticeProgress.instance;

    return Scaffold(
      backgroundColor: _page,
      body: ListView(
        padding: EdgeInsets.fromLTRB(20, pad.top + 10, 20, pad.bottom + 24),
        children: [
          Row(
            children: [
              _Round(
                key: const ValueKey('progress-back'),
                fill: Colors.white,
                onTap: () => Navigator.of(context).maybePop(),
                child: const Icon(Icons.chevron_left_rounded,
                    color: ProgressLook.ink, size: 26),
              ),
              const Spacer(),
              const UserAvatar(size: 46),
              const SizedBox(width: 10),
              _Round(
                key: const ValueKey('progress-settings'),
                fill: Colors.white,
                onTap: () => _push(const ProgressModesScreen()),
                child: const Icon(Icons.tune_rounded,
                    color: ProgressLook.ink, size: 22),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text('My Progress',
              style:
                  ProgressLook.text(size: 40, weight: FontWeight.w700, height: 1)),
          const SizedBox(height: 8),
          GestureDetector(
            key: const ValueKey('progress-reopen-guide'),
            onTap: _reopenGuide,
            child: Text('How this page works',
                style: ProgressLook.text(
                    size: 13, weight: FontWeight.w600, color: ProgressLook.mute)),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: GestureDetector(
              key: const ValueKey('progress-connected'),
              onTap: _openSchedule,
              child: Container(
                padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      practice.streak == 1
                          ? '1 day streak'
                          : '${practice.streak} day streak',
                      style:
                          ProgressLook.text(size: 13, weight: FontWeight.w600),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      width: 28,
                      height: 28,
                      decoration: const BoxDecoration(
                          color: _yellow, shape: BoxShape.circle),
                      child: const Icon(Icons.local_fire_department_rounded,
                          size: 16, color: ProgressLook.ink),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _StatTile(
                  key: const ValueKey('progress-mode-card'),
                  yellow: true,
                  icon: Icons.graphic_eq_rounded,
                  value: '${practice.totalMinutes}',
                  label: 'Minutes',
                  onTap: () => _push(const ProgressStatsScreen()),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatTile(
                  key: const ValueKey('progress-next-card'),
                  yellow: false,
                  icon: Icons.menu_book_rounded,
                  value: '${practice.uniqueWords}',
                  label: 'Words learned',
                  onTap: () => _push(const ProgressWordsGrid()),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _StatTile(
                  key: const ValueKey('progress-saved'),
                  yellow: false,
                  icon: Icons.bookmark_rounded,
                  value: '$_savedCount',
                  label: 'Saved words',
                  onTap: () => _push(const SavedWordsScreen()),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatTile(
                  key: const ValueKey('progress-chart'),
                  yellow: true,
                  icon: Icons.flag_rounded,
                  value: '${practice.totalSessions}',
                  label: 'Sessions',
                  onTap: () => _push(const ProgressSessionsScreen()),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _OpenRow(
            key: const ValueKey('progress-goal-card'),
            label: 'Daily goal',
            onTap: () => _push(ProgressGoalScreen(percent: _goalPercent)),
          ),
          const SizedBox(height: 10),
          _OpenRow(
            key: const ValueKey('progress-collections-open'),
            label: 'Collections',
            onTap: () => _push(const ProgressCollectionsScreen()),
          ),
        ],
      ),
    );
  }
}

class ProgressGoalScreen extends StatelessWidget {
  const ProgressGoalScreen({super.key, required this.percent});
  final int percent;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        PracticeProgress.instance,
        ProgressGoal.instance,
      ]),
      builder: (context, _) {
        final practice = PracticeProgress.instance;
        final goal = ProgressGoal.instance.goal;
        final live = goal <= 0
            ? percent
            : ((practice.todaySessions / goal) * 100).round().clamp(0, 100);
        final slots = todaySchedule();
        final done = todayDoneCount(slots);
        return Scaffold(
          backgroundColor: _page,
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _Round(
                        fill: Colors.white,
                        onTap: () => Navigator.of(context).maybePop(),
                        child: const Icon(Icons.chevron_left_rounded,
                            color: ProgressLook.ink),
                      ),
                      const Spacer(),
                      Text('Daily goal',
                          style: ProgressLook.text(
                              size: 16, weight: FontWeight.w600)),
                      const Spacer(),
                      _Round(
                        fill: Colors.white,
                        onTap: () {
                          AppHaptics.selection();
                          Navigator.of(context).push(MaterialPageRoute<void>(
                              builder: (_) => const ProgressModesScreen()));
                        },
                        child: const Icon(Icons.tune_rounded,
                            color: ProgressLook.ink, size: 20),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text('Daily goal',
                      style: ProgressLook.text(
                          size: 40, weight: FontWeight.w700, height: 1)),
                  const Spacer(),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Daily practice',
                            style: ProgressLook.text(
                                size: 22, weight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        Text(
                          slots.isEmpty
                              ? '${practice.todaySessions} of $goal sessions · ${ProgressGoal.instance.modeName}'
                              : '$done of ${slots.length} words done today · ${ProgressGoal.instance.modeName}',
                          style: ProgressLook.text(
                              size: 14, color: ProgressLook.mute),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Flexible(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF3F3F3),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Text(
                                  '${ProgressGoal.instance.sessionMins} min sessions',
                                  overflow: TextOverflow.ellipsis,
                                  style: ProgressLook.text(
                                      size: 12, weight: FontWeight.w600),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            GestureDetector(
                              onTap: () {
                                AppHaptics.selection();
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                      builder: (_) =>
                                          const TodayScheduleScreen()),
                                );
                              },
                              child: Text('Open schedule',
                                  style: ProgressLook.text(
                                      size: 13, weight: FontWeight.w700)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _GoalBar(percent: live),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class ProgressCollectionsScreen extends StatefulWidget {
  const ProgressCollectionsScreen({super.key});

  @override
  State<ProgressCollectionsScreen> createState() =>
      _ProgressCollectionsScreenState();
}

class _ProgressCollectionsScreenState extends State<ProgressCollectionsScreen> {
  @override
  void initState() {
    super.initState();
    ContentStore.instance.addListener(_tick);
    RoutineStore.instance.addListener(_tick);
    unawaited(ContentStore.instance.start());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    for (final asset in _collectionArt) {
      unawaited(precacheImage(AssetImage(asset), context));
    }
  }

  @override
  void dispose() {
    ContentStore.instance.removeListener(_tick);
    RoutineStore.instance.removeListener(_tick);
    super.dispose();
  }

  void _tick() {
    if (mounted) setState(() {});
  }

  List<_Collection> _collections() {
    final counts = <String, int>{};
    for (final word in ContentStore.instance.library) {
      for (final raw in word.categories) {
        final name = raw.trim();
        if (name.isEmpty) continue;
        counts[name] = (counts[name] ?? 0) + 1;
      }
    }
    if (counts.isNotEmpty) {
      final names = counts.keys.toList()
        ..sort((a, b) => counts[b]!.compareTo(counts[a]!));
      return [
        for (var i = 0; i < names.length && i < 4; i++)
          _Collection(
            label: names[i],
            count: counts[names[i]]!,
            asset: _collectionArt[i % _collectionArt.length],
            onTap: () {
              AppHaptics.selection();
              Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => SoundCategoryScreen(category: names[i])));
            },
          ),
      ];
    }
    final routines = RoutineStore.instance.routines;
    return [
      for (var i = 0; i < routines.length && i < 4; i++)
        _Collection(
          label: routines[i].name,
          count: routines[i].items.length,
          asset: _collectionArt[i % _collectionArt.length],
          onTap: () {
            AppHaptics.selection();
            Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => const TodayScheduleScreen()));
          },
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    final collections = _collections();
    return Scaffold(
      backgroundColor: _page,
      body: Stack(
        children: [
          ListView(
            padding: EdgeInsets.fromLTRB(20, pad.top + 10, 20, pad.bottom + 96),
            children: [
              Row(
                children: [
                  _Round(
                    fill: Colors.white,
                    onTap: () => Navigator.of(context).maybePop(),
                    child: const Icon(Icons.chevron_left_rounded,
                        color: ProgressLook.ink, size: 26),
                  ),
                  const SizedBox(width: 12),
                  Text('Collections',
                      style: ProgressLook.text(
                          size: 28, weight: FontWeight.w700)),
                ],
              ),
              const SizedBox(height: 16),
              if (collections.isEmpty)
                GestureDetector(
                  onTap: () {
                    AppHaptics.selection();
                    Navigator.of(context).push(MaterialPageRoute<void>(
                        builder: (_) => const TodayScheduleScreen()));
                  },
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Text(
                      'Collections show up when the library or a routine has words.',
                      style: ProgressLook.text(color: ProgressLook.mute),
                    ),
                  ),
                )
              else
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.92,
                  children: [
                    for (var i = 0; i < collections.length; i++)
                      _CollectionCard(
                        key: ValueKey('progress-collection-$i'),
                        collection: collections[i],
                      ),
                  ],
                ),
            ],
          ),
          Positioned(
            left: 20,
            right: 20,
            bottom: pad.bottom + 16,
            child: GestureDetector(
              key: const ValueKey('progress-start'),
              onTap: () {
                AppHaptics.selection();
                Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => const RequestWordsScreen()));
              },
              child: Container(
                height: 56,
                padding: const EdgeInsets.only(left: 18, right: 6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: const [
                    BoxShadow(
                        color: Color(0x22000000),
                        blurRadius: 16,
                        offset: Offset(0, 6)),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text('Request a word',
                          style: ProgressLook.text(
                              size: 15, weight: FontWeight.w600)),
                    ),
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: ProgressLook.lime,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(Icons.add_rounded,
                          color: ProgressLook.ink),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ProgressSessionsScreen extends StatelessWidget {
  const ProgressSessionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    return Scaffold(
      backgroundColor: _page,
      body: ListenableBuilder(
        listenable: PracticeProgress.instance,
        builder: (context, _) {
          final sessions = PracticeProgress.instance.sessionsSnapshot;
          return ListView(
            padding: EdgeInsets.fromLTRB(20, pad.top + 10, 20, pad.bottom + 24),
            children: [
              Row(
                children: [
                  _Round(
                    fill: Colors.white,
                    onTap: () => Navigator.of(context).maybePop(),
                    child: const Icon(Icons.chevron_left_rounded,
                        color: ProgressLook.ink, size: 26),
                  ),
                  const SizedBox(width: 12),
                  Text('Sessions',
                      style: ProgressLook.text(
                          size: 28, weight: FontWeight.w700)),
                ],
              ),
              const SizedBox(height: 16),
              if (sessions.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Text('No sessions yet.',
                      style: ProgressLook.text(color: ProgressLook.mute)),
                )
              else
                for (final session in sessions)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${session['word'] ?? 'Session'}',
                            style: ProgressLook.text(
                                size: 16, weight: FontWeight.w700),
                          ),
                        ),
                        Text('${session['date'] ?? ''}',
                            style: ProgressLook.text(
                                size: 13, color: ProgressLook.mute)),
                      ],
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }
}

class _OpenRow extends StatelessWidget {
  const _OpenRow({super.key, required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 56,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(label,
                  style: ProgressLook.text(size: 16, weight: FontWeight.w700)),
            ),
            Container(
              width: 28,
              height: 28,
              decoration: const BoxDecoration(
                  color: Color(0xFFF1F1F1), shape: BoxShape.circle),
              child: const Icon(Icons.north_east_rounded,
                  size: 14, color: ProgressLook.ink),
            ),
          ],
        ),
      ),
    );
  }
}

class _GoalBar extends StatelessWidget {
  const _GoalBar({required this.percent});
  final int percent;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: (percent / 100).clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: const Color(0xFFE8E8E8),
              color: _yellow,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: _yellow,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text('$percent%',
              style: ProgressLook.text(size: 12, weight: FontWeight.w700)),
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    super.key,
    required this.yellow,
    required this.icon,
    required this.value,
    required this.label,
    required this.onTap,
  });

  final bool yellow;
  final IconData icon;
  final String value;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 132,
        padding: const EdgeInsets.fromLTRB(14, 12, 12, 14),
        decoration: BoxDecoration(
          color: yellow ? _yellow : Colors.white,
          borderRadius: BorderRadius.circular(28),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: ProgressLook.ink),
                const Spacer(),
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: yellow ? ProgressLook.ink : const Color(0xFFF1F1F1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.north_east_rounded,
                      size: 14,
                      color: yellow ? Colors.white : ProgressLook.ink),
                ),
              ],
            ),
            const Spacer(),
            Text(value,
                style: ProgressLook.text(
                    size: 32, weight: FontWeight.w700, height: 1)),
            Text(label,
                style: ProgressLook.text(size: 13, color: ProgressLook.mute)),
          ],
        ),
      ),
    );
  }
}

class _Collection {
  const _Collection({
    required this.label,
    required this.count,
    required this.asset,
    required this.onTap,
  });

  final String label;
  final int count;
  final String asset;
  final VoidCallback onTap;
}

class _CollectionCard extends StatelessWidget {
  const _CollectionCard({super.key, required this.collection});
  final _Collection collection;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: collection.onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              collection.asset,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              errorBuilder: (_, __, ___) =>
                  const ColoredBox(color: Color(0xFFF4F43A)),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x00000000), Color(0x99000000)],
                ),
              ),
            ),
            Positioned(
              left: 10,
              top: 10,
              child: Container(
                width: 28,
                height: 28,
                decoration: const BoxDecoration(
                    color: Color(0xFFE85A8C), shape: BoxShape.circle),
                child: Center(
                  child: Text('${collection.count}',
                      style: ProgressLook.text(
                          size: 11,
                          weight: FontWeight.w700,
                          color: Colors.white)),
                ),
              ),
            ),
            Positioned(
              left: 12,
              right: 12,
              bottom: 12,
              child: Text(collection.label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: ProgressLook.text(
                      size: 14, weight: FontWeight.w700, color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
}

class _Round extends StatelessWidget {
  const _Round({
    super.key,
    required this.onTap,
    required this.child,
    this.size = 46,
    this.fill = const Color(0xFFF3F3F3),
  });
  final VoidCallback onTap;
  final Widget child;
  final double size;
  final Color fill;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: fill,
          shape: BoxShape.circle,
          boxShadow: const [
            BoxShadow(
                color: Color(0x14000000), blurRadius: 8, offset: Offset(0, 2)),
          ],
        ),
        child: Center(child: child),
      ),
    );
  }
}

/// Opens My Progress from Profile, the menu, or a test.
Future<void> openMyProgress(BuildContext context) {
  return Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => const MyProgressScreen()));
}
