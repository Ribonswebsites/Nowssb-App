/// Distinct pages opened from My routine. Each one uses the home look
/// (navy, violet, Inter, glass cards) and its own photo.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../data/app_haptics.dart';
import '../data/content.dart';
import '../data/models.dart';
import '../features/reminders/reminder_look.dart';
import '../features/routine/routine_store.dart';
import '../theme/grove.dart';
import 'my_routine.dart';
import 'practice_player.dart';
import 'routine_look.dart';
import 'routine_time_page.dart';
import 'sound_library.dart';
import 'store/word_atelier.dart';
import 'word_detail.dart';

Routine? routineByIdOrFirst(String? id) {
  final list = RoutineStore.instance.routines;
  if (list.isEmpty) return null;
  if (id != null) {
    final found = RoutineStore.instance.byId(id);
    if (found != null) return found;
  }
  return list.first;
}

Future<void> openRoutineEditor(
  BuildContext context, {
  Routine? routine,
  int? initialMinute,
  String? suggestedName,
  String? heroAsset,
}) {
  return Navigator.of(context).push(MaterialPageRoute<void>(
    builder: (_) => RoutineEditorScreen(
      routine: routine,
      initialMinute: initialMinute,
      suggestedName: suggestedName,
      heroAsset: heroAsset,
    ),
  ));
}

Future<void> playRoutineWord(
    BuildContext context, Routine r, RoutineItem item) async {
  final resolved = RoutineStore.resolve(r, ContentStore.instance.library);
  Word? word;
  for (final (w, i) in resolved) {
    if (i.wordKey == item.wordKey) {
      word = w;
      break;
    }
  }
  if (word == null) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('This word is not in your library any more.'),
      behavior: SnackBarBehavior.floating,
    ));
    return;
  }
  AppHaptics.medium();
  await Navigator.of(context).push(MaterialPageRoute<void>(
    builder: (_) => PracticePlayerScreen(
      words: [word!],
      title: item.word,
      showIntro: false,
      routineName: r.name,
      routineMinutes: [item.minutes],
    ),
  ));
}

void _stepMinutes(Routine r, int i, int d) {
  if (r.items.isEmpty) return;
  final item = r.items[i];
  final m = (item.minutes + d).clamp(1, 60);
  if (m == item.minutes) return;
  AppHaptics.selection();
  final items = [...r.items];
  items[i] = item.copyWith(minutes: m);
  unawaited(RoutineStore.instance.save(r.copyWith(items: items)));
}

void _stepTime(Routine r, int d) {
  AppHaptics.selection();
  unawaited(RoutineStore.instance
      .save(r.copyWith(minuteOfDay: (r.minuteOfDay + d * 15 + 1440) % 1440)));
}

void _toggleReminder(BuildContext context, Routine r) {
  AppHaptics.selection();
  final on = !r.reminder;
  unawaited(RoutineStore.instance.save(r.copyWith(
      reminder: on,
      days: on && r.days.isEmpty ? const {1, 2, 3, 4, 5, 6, 7} : null)));
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(on ? 'Reminder on · ${r.timeLabel}' : 'Reminder off'),
      behavior: SnackBarBehavior.floating,
    ));
}

/// Your routines: switch, delete, create, Sound Library, Store.
class RoutineListPage extends StatefulWidget {
  const RoutineListPage({super.key, this.selectedId});

  final String? selectedId;

  @override
  State<RoutineListPage> createState() => _RoutineListPageState();
}

class _RoutineListPageState extends State<RoutineListPage> {
  final _store = RoutineStore.instance;

  @override
  void initState() {
    super.initState();
    unawaited(_store.start());
    _store.addListener(_changed);
  }

  @override
  void dispose() {
    _store.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  Future<void> _delete(Routine r) async {
    final ok = await confirmDeleteRoutine(context, r);
    if (ok != true) return;
    await _store.delete(r.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text('${r.name} deleted'),
        behavior: SnackBarBehavior.floating,
        action: SnackBarAction(
            label: 'Undo',
            textColor: Colors.white,
            onPressed: () => unawaited(_store.save(r))),
      ));
  }

  @override
  Widget build(BuildContext context) {
    final routines = _store.routines;
    final ink = groveOn ? kGroveCream : Colors.white;
    return RoutinePageScaffold(
      pageKey: const ValueKey('routine-list-page'),
      heroAsset: kRoutineListHero,
      title: 'Your routines',
      subtitle: routines.isEmpty
          ? 'None saved yet'
          : '${routines.length} saved on this phone',
      body: ListView(
        children: [
          if (routines.isEmpty)
            RoutineGlassCard(
              child: Text(
                'Create a routine to practise your words in order, at a time you choose.',
                style: TextStyle(
                    fontFamily: kRoutineInter,
                    color: ink,
                    fontSize: 14.5,
                    height: 1.4),
              ),
            ),
          for (final r in routines) ...[
            RoutineGlassCard(
              padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      key: ValueKey('routine-list-${r.id}'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        AppHaptics.selection();
                        Navigator.of(context).pop(r.id);
                      },
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            r.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: kRoutineInter,
                              color: ink,
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${r.items.length} word${r.items.length == 1 ? '' : 's'} · ${r.timeLabel} · ${r.daysLabel}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: kRoutineInter,
                              color: ink.withValues(alpha: 0.72),
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (r.id == widget.selectedId)
                    const Padding(
                      padding: EdgeInsets.only(right: 4),
                      child: Icon(Icons.check_rounded,
                          color: Colors.white, size: 18),
                    ),
                  IconButton(
                    key: ValueKey('routine-delete-${r.id}'),
                    tooltip: 'Delete ${r.name}',
                    onPressed: () => unawaited(_delete(r)),
                    icon: const Icon(Icons.delete_outline_rounded,
                        color: Colors.white, size: 21),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 6),
          RoutinePrimaryButton(
            key: const ValueKey('routine-list-create'),
            label: 'Create a routine',
            onTap: () => unawaited(
                openRoutineEditor(context, heroAsset: kRoutineCreateHero)),
          ),
          const SizedBox(height: 10),
          RoutineGhostButton(
            key: const ValueKey('routine-list-sounds'),
            label: 'Sound Library',
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => const SoundLibraryScreen())),
          ),
          const SizedBox(height: 10),
          RoutineGhostButton(
            key: const ValueKey('routine-list-store'),
            label: 'Get more words',
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => const WordAtelierScreen())),
          ),
        ],
      ),
    );
  }
}

/// Today's session for the selected routine.
class RoutineSessionPage extends StatefulWidget {
  const RoutineSessionPage({
    super.key,
    this.routineId,
    this.wordIndex = 0,
    this.heroAsset = kRoutineSessionHero,
    this.title = "Today's session",
  });

  final String? routineId;
  final int wordIndex;
  final String heroAsset;
  final String title;

  @override
  State<RoutineSessionPage> createState() => _RoutineSessionPageState();
}

class _RoutineSessionPageState extends State<RoutineSessionPage> {
  final _store = RoutineStore.instance;
  late int _index;

  @override
  void initState() {
    super.initState();
    _index = widget.wordIndex;
    unawaited(_store.start());
    unawaited(ContentStore.instance.start());
    _store.addListener(_changed);
  }

  @override
  void dispose() {
    _store.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  Future<void> _toggleDone(Routine r, RoutineItem item) async {
    AppHaptics.selection();
    await _store.toggleDoneToday(r.id, item.wordKey);
  }

  @override
  Widget build(BuildContext context) {
    final r = routineByIdOrFirst(widget.routineId);
    final items = r?.items ?? const <RoutineItem>[];
    final idx = items.isEmpty ? 0 : _index.clamp(0, items.length - 1);
    final item = items.isEmpty ? null : items[idx];
    final done = r != null && item != null && _store.isDoneToday(r.id, item.wordKey);
    final ink = groveOn ? kGroveCream : Colors.white;

    return RoutinePageScaffold(
      pageKey: const ValueKey('routine-session-page'),
      heroAsset: widget.heroAsset,
      title: widget.title,
      subtitle: r == null ? 'Create a routine to begin' : r.name,
      body: ListView(
        children: [
          RoutineGlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item?.word ?? 'No words yet',
                  style: TextStyle(
                    fontFamily: kRoutineInter,
                    color: ink,
                    fontSize: 32,
                    fontWeight: FontWeight.w200,
                    letterSpacing: -0.8,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  r == null
                      ? 'Save the words you want to practise, then start them from here.'
                      : item == null
                          ? 'Add words to this routine.'
                          : 'Word ${idx + 1} of ${items.length} · ${item.minutes} min · ${r.timeLabel} · ${r.daysLabel}',
                  style: TextStyle(
                    fontFamily: kRoutineInter,
                    color: ink.withValues(alpha: 0.78),
                    fontSize: 13.5,
                    height: 1.35,
                  ),
                ),
                if (r != null && item != null) ...[
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      _RoundIcon(
                        icon: Icons.remove_rounded,
                        label: 'Less Minutes',
                        onTap: () => _stepMinutes(r, idx, -1),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          '${item.minutes} min',
                          style: TextStyle(
                              fontFamily: kRoutineInter,
                              color: ink,
                              fontSize: 16),
                        ),
                      ),
                      _RoundIcon(
                        icon: Icons.add_rounded,
                        label: 'More Minutes',
                        onTap: () => _stepMinutes(r, idx, 1),
                      ),
                      const Spacer(),
                      GestureDetector(
                        key: const ValueKey('routine-session-done'),
                        onTap: () => unawaited(_toggleDone(r, item)),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 7),
                          decoration: BoxDecoration(
                            color: done
                                ? kRoutineViolet
                                : Colors.white.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Text(
                            done ? 'Done today' : 'Mark done',
                            style: const TextStyle(
                                color: Colors.white, fontSize: 12.5),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (r != null)
            for (var i = 0; i < items.length; i++) ...[
              GestureDetector(
                onTap: () {
                  AppHaptics.selection();
                  setState(() => _index = i);
                },
                child: RoutineGlassCard(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(
                    children: [
                      Text(
                        '${i + 1}',
                        style: TextStyle(
                            fontFamily: kRoutineInter,
                            color: ink.withValues(alpha: 0.6),
                            fontSize: 13),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          items[i].word,
                          style: TextStyle(
                            fontFamily: kRoutineInter,
                            color: ink,
                            fontSize: 15.5,
                            fontWeight:
                                i == idx ? FontWeight.w500 : FontWeight.w300,
                          ),
                        ),
                      ),
                      Text(
                        '${items[i].minutes} min',
                        style: TextStyle(
                            fontFamily: kRoutineInter,
                            color: ink.withValues(alpha: 0.7),
                            fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
          const SizedBox(height: 8),
          if (r == null)
            RoutinePrimaryButton(
              key: const ValueKey('routine-session-create'),
              label: 'Create your routine',
              onTap: () => unawaited(
                  openRoutineEditor(context, heroAsset: kRoutineCreateHero)),
            )
          else ...[
            RoutinePrimaryButton(
              key: const ValueKey('routine-session-start'),
              label: 'Start session',
              onTap: () => unawaited(startRoutine(context, r)),
            ),
            const SizedBox(height: 10),
            if (item != null)
              RoutineGhostButton(
                key: const ValueKey('routine-session-play-word'),
                label: 'Practise ${item.word}',
                onTap: () => unawaited(playRoutineWord(context, r, item)),
              ),
          ],
        ],
      ),
    );
  }
}

/// Every word in the selected routine.
class RoutineWordsPage extends StatefulWidget {
  const RoutineWordsPage({super.key, this.routineId, this.selectedIndex = 0});

  final String? routineId;
  final int selectedIndex;

  @override
  State<RoutineWordsPage> createState() => _RoutineWordsPageState();
}

class _RoutineWordsPageState extends State<RoutineWordsPage> {
  final _store = RoutineStore.instance;

  @override
  void initState() {
    super.initState();
    unawaited(_store.start());
    unawaited(ContentStore.instance.start());
    _store.addListener(_changed);
    ContentStore.instance.addListener(_changed);
  }

  @override
  void dispose() {
    _store.removeListener(_changed);
    ContentStore.instance.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  Word? _wordFor(RoutineItem item) {
    for (final w in ContentStore.instance.library) {
      if (w.key == item.wordKey ||
          w.word.toLowerCase() == item.word.toLowerCase()) {
        return w;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final r = routineByIdOrFirst(widget.routineId);
    final items = r?.items ?? const <RoutineItem>[];
    final ink = groveOn ? kGroveCream : Colors.white;
    return RoutinePageScaffold(
      pageKey: const ValueKey('routine-words-page'),
      heroAsset: kRoutineWordsHero,
      title: 'Routine words',
      subtitle: r == null
          ? 'No routine yet'
          : '${r.name} · ${items.length} word${items.length == 1 ? '' : 's'}',
      body: ListView(
        children: [
          if (r == null || items.isEmpty)
            RoutineGlassCard(
              child: Text(
                r == null
                    ? 'Create a routine to see its words here.'
                    : 'This routine has no words yet. Edit it to add some.',
                style: TextStyle(
                    fontFamily: kRoutineInter,
                    color: ink,
                    fontSize: 14.5,
                    height: 1.4),
              ),
            ),
          if (r != null)
            for (var i = 0; i < items.length; i++) ...[
              RoutineGlassCard(
                padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            items[i].word,
                            style: TextStyle(
                              fontFamily: kRoutineInter,
                              color: ink,
                              fontSize: 17,
                              fontWeight: i == widget.selectedIndex
                                  ? FontWeight.w500
                                  : FontWeight.w300,
                            ),
                          ),
                        ),
                        _RoundIcon(
                          icon: Icons.remove_rounded,
                          label: 'Less Minutes',
                          onTap: () => _stepMinutes(r, i, -1),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Text(
                            '${items[i].minutes} min',
                            style: TextStyle(
                                fontFamily: kRoutineInter,
                                color: ink,
                                fontSize: 13.5),
                          ),
                        ),
                        _RoundIcon(
                          icon: Icons.add_rounded,
                          label: 'More Minutes',
                          onTap: () => _stepMinutes(r, i, 1),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: RoutineGhostButton(
                            key: ValueKey('routine-word-open-${items[i].wordKey}'),
                            label: 'Open word',
                            onTap: () {
                              final w = _wordFor(items[i]);
                              if (w == null) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                  content: Text(
                                      'This word is not in your library any more.'),
                                  behavior: SnackBarBehavior.floating,
                                ));
                                return;
                              }
                              Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                      builder: (_) => WordDetail(word: w)));
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: RoutinePrimaryButton(
                            key: ValueKey(
                                'routine-word-play-${items[i].wordKey}'),
                            label: 'Practise',
                            onTap: () => unawaited(
                                playRoutineWord(context, r, items[i])),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
          if (r == null)
            RoutinePrimaryButton(
              label: 'Create your routine',
              onTap: () => unawaited(
                  openRoutineEditor(context, heroAsset: kRoutineCreateHero)),
            )
          else
            RoutineGhostButton(
              key: const ValueKey('routine-words-edit'),
              label: 'Edit routine',
              onTap: () => unawaited(openRoutineEditor(context,
                  routine: r, heroAsset: kRoutineEditHero)),
            ),
        ],
      ),
    );
  }
}

/// Minutes, time, reminder, and start — the session controls page.
class RoutineControlsPage extends StatefulWidget {
  const RoutineControlsPage({
    super.key,
    this.routineId,
    this.wordIndex = 0,
  });

  final String? routineId;
  final int wordIndex;

  @override
  State<RoutineControlsPage> createState() => _RoutineControlsPageState();
}

class _RoutineControlsPageState extends State<RoutineControlsPage> {
  final _store = RoutineStore.instance;
  late int _index;

  @override
  void initState() {
    super.initState();
    _index = widget.wordIndex;
    unawaited(_store.start());
    _store.addListener(_changed);
  }

  @override
  void dispose() {
    _store.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  Future<void> _toggleDone(Routine r, RoutineItem item) async {
    AppHaptics.selection();
    await _store.toggleDoneToday(r.id, item.wordKey);
  }

  Future<void> _pickTime(Routine r) async {
    final picked = await openRoutineTimePage(context, r.minuteOfDay);
    if (picked == null || !mounted) return;
    unawaited(_store.save(r.copyWith(minuteOfDay: picked)));
  }

  @override
  Widget build(BuildContext context) {
    final r = routineByIdOrFirst(widget.routineId);
    final items = r?.items ?? const <RoutineItem>[];
    final idx = items.isEmpty ? 0 : _index.clamp(0, items.length - 1);
    final item = items.isEmpty ? null : items[idx];
    final done =
        r != null && item != null && _store.isDoneToday(r.id, item.wordKey);
    final ink = groveOn ? kGroveCream : Colors.white;
    final timeParts = r?.timeLabel.split(' ') ?? const ['7:00', 'AM'];

    return RoutinePageScaffold(
      pageKey: const ValueKey('routine-controls-page'),
      heroAsset: kRoutineControlsHero,
      title: 'Session controls',
      subtitle: r == null ? 'Create a routine first' : r.name,
      body: ListView(
        children: [
          if (r == null)
            RoutineGlassCard(
              child: Text(
                'Create a routine to set minutes, time, and a reminder.',
                style: TextStyle(
                    fontFamily: kRoutineInter,
                    color: ink,
                    fontSize: 14.5,
                    height: 1.4),
              ),
            )
          else ...[
            RoutineGlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item == null
                              ? 'No words yet'
                              : 'Word ${idx + 1} of ${items.length} · ${item.word}',
                          style: TextStyle(
                              fontFamily: kRoutineInter,
                              color: ink,
                              fontSize: 15),
                        ),
                      ),
                      if (item != null)
                        GestureDetector(
                          key: const ValueKey('routine-toggle-done'),
                          onTap: () => unawaited(_toggleDone(r, item)),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 7),
                            decoration: BoxDecoration(
                              color: done
                                  ? kRoutineViolet
                                  : Colors.white.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Text(
                              done ? 'Done today' : 'Mark done',
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 12.5),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.notifications_none_rounded,
                            size: 18, color: ink.withValues(alpha: 0.8)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            r.reminder
                                ? 'Reminder on · ${r.timeLabel}'
                                : 'Practise at ${r.timeLabel}?',
                            style: TextStyle(
                                fontFamily: kRoutineInter,
                                color: ink,
                                fontSize: 13.5),
                          ),
                        ),
                        GestureDetector(
                          onTap: () => _toggleReminder(context, r),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                r.reminder ? 'Turn off' : 'Remind me',
                                style: const TextStyle(
                                    color: kRoutineInk,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(width: 8),
                              ReminderGlassToggle(
                                on: r.reminder,
                                onChanged: (_) => _toggleReminder(context, r),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _StepperCard(
                          label: 'Minutes',
                          value: '${item?.minutes ?? 0}',
                          unit: 'min',
                          onLess: () => _stepMinutes(r, idx, -1),
                          onMore: () => _stepMinutes(r, idx, 1),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _StepperCard(
                          label: 'Time',
                          value: timeParts.first,
                          unit: timeParts.length > 1 ? timeParts.last : '',
                          onLess: () => _stepTime(r, -1),
                          onMore: () => _stepTime(r, 1),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            RoutineGhostButton(
              key: const ValueKey('routine-controls-time'),
              label: 'Open Time',
              onTap: () => unawaited(_pickTime(r)),
            ),
            const SizedBox(height: 10),
            RoutineGhostButton(
              label: 'Edit routine',
              onTap: () => unawaited(openRoutineEditor(context,
                  routine: r, heroAsset: kRoutineEditHero)),
            ),
            const SizedBox(height: 10),
            RoutinePrimaryButton(
              label: 'Start session',
              onTap: () => unawaited(startRoutine(context, r)),
            ),
            if (items.length > 1) ...[
              const SizedBox(height: 10),
              RoutineGhostButton(
                key: const ValueKey('routine-controls-next'),
                label: 'Next word',
                onTap: () {
                  AppHaptics.selection();
                  setState(() => _index = (_index + 1) % items.length);
                },
              ),
            ],
          ],
          if (r == null) ...[
            const SizedBox(height: 12),
            RoutinePrimaryButton(
              label: 'Create your routine',
              onTap: () => unawaited(
                  openRoutineEditor(context, heroAsset: kRoutineCreateHero)),
            ),
          ],
        ],
      ),
    );
  }
}

/// Routines that run on a given weekday.
class RoutineDayPage extends StatefulWidget {
  const RoutineDayPage({super.key, required this.day});

  final DateTime day;

  @override
  State<RoutineDayPage> createState() => _RoutineDayPageState();
}

class _RoutineDayPageState extends State<RoutineDayPage> {
  final _store = RoutineStore.instance;

  @override
  void initState() {
    super.initState();
    unawaited(_store.start());
    _store.addListener(_changed);
  }

  @override
  void dispose() {
    _store.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final d = widget.day;
    final due = [
      for (final r in _store.routines)
        if (r.days.contains(d.weekday)) r,
    ];
    final ink = groveOn ? kGroveCream : Colors.white;
    return RoutinePageScaffold(
      pageKey: const ValueKey('routine-day-page'),
      heroAsset: kRoutineDayHero,
      title: '${days[d.weekday - 1]} · ${d.day} ${months[d.month - 1]}',
      subtitle: due.isEmpty
          ? 'No routine on this day'
          : '${due.length} routine${due.length == 1 ? '' : 's'}',
      body: ListView(
        children: [
          if (due.isEmpty)
            RoutineGlassCard(
              child: Text(
                'Nothing is scheduled for this day. Create a routine or turn on more days in Edit.',
                style: TextStyle(
                    fontFamily: kRoutineInter,
                    color: ink,
                    fontSize: 14.5,
                    height: 1.4),
              ),
            ),
          for (final r in due) ...[
            RoutineGlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    r.name,
                    style: TextStyle(
                        fontFamily: kRoutineInter,
                        color: ink,
                        fontSize: 18,
                        fontWeight: FontWeight.w400),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${r.timeLabel} · ${r.items.length} words · ${r.totalMinutes} min · ${r.reminder ? 'Reminder on' : 'Reminder off'}',
                    style: TextStyle(
                        fontFamily: kRoutineInter,
                        color: ink.withValues(alpha: 0.74),
                        fontSize: 13),
                  ),
                  const SizedBox(height: 12),
                  RoutinePrimaryButton(
                    key: ValueKey('routine-day-start-${r.id}'),
                    label: 'Start session',
                    onTap: () => unawaited(startRoutine(context, r)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
          RoutineGhostButton(
            label: 'Create a routine',
            onTap: () => unawaited(
                openRoutineEditor(context, heroAsset: kRoutineCreateHero)),
          ),
        ],
      ),
    );
  }
}

class _RoundIcon extends StatelessWidget {
  const _RoundIcon(
      {required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.16),
            ),
            child: Icon(icon, size: 16, color: Colors.white),
          ),
        ),
      );
}

class _StepperCard extends StatelessWidget {
  const _StepperCard({
    required this.label,
    required this.value,
    required this.unit,
    required this.onLess,
    required this.onMore,
  });

  final String label;
  final String value;
  final String unit;
  final VoidCallback onLess;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          children: [
            Text(label,
                style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.65), fontSize: 12)),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Semantics(
                  button: true,
                  label: 'Less $label',
                  child: GestureDetector(
                    onTap: onLess,
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.14)),
                      child: const Icon(Icons.remove_rounded,
                          size: 16, color: Colors.white),
                    ),
                  ),
                ),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      unit.isEmpty ? value : '$value $unit',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                Semantics(
                  button: true,
                  label: 'More $label',
                  child: GestureDetector(
                    onTap: onMore,
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.14)),
                      child: const Icon(Icons.add_rounded,
                          size: 16, color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
}
