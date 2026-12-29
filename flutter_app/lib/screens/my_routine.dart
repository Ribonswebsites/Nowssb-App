/// My routine — the user's own practice routines (Flutter surface).
///
/// The main page shows one routine as a live session card: light page,
/// segmented word bar, segmented gradient minutes ring, stats pill and a
/// bottom control sheet (reminder tip, minutes / time steppers, edit · Start
/// · next word). The editor builds a routine from the words this account can
/// open, ordered by dragging, each with its own minutes, a time of day, days
/// and an optional reminder. Start plays it in order in the Player.
library;

import 'package:nowssb/widgets/nowssb_icon.dart';
import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/app_haptics.dart';
import '../data/settings.dart';
import '../theme/grove.dart';
import '../data/content.dart';
import '../data/entitlements.dart';
import '../data/models.dart';
import '../data/practice_progress.dart';
import '../data/word_voice.dart';
import '../features/routine/routine_store.dart';
import '../widgets/black_glass_banner.dart';
import '../widgets/nwsb_icon.dart';
import 'practice_player.dart';
import 'routine_insights.dart';
import 'routine_time_page.dart';
import 'sound_library.dart';
import 'store/word_atelier.dart';

/// The routine mark (lines with a small clock) used by the Player button.
const kRoutineMark =
    '<path d="M4 6.5h11M4 11.5h8M4 16.5h5"/><circle cx="16.5" cy="16" r="4"/><path d="M16.5 14.2v2l1.3.9"/>';

/// Words this account can put in a routine: the ones it can open (free,
/// bought or with a plan). Words with a recording come first.
List<Word> routineWords() {
  final e = Entitlements.instance;
  final open = [
    for (final w in ContentStore.instance.library)
      if (w.word.trim().isNotEmpty && e.canOpenWord(w)) w,
  ];
  return [
    ...open.where(WordVoice.hasVoice),
    ...open.where((w) => !WordVoice.hasVoice(w)),
  ];
}

/// Ten words for today. The window moves one step every day.
List<Word> _dailyTen(List<Word> pool) {
  if (pool.length <= 10) return pool;
  final n = DateTime.now();
  final shift = (n.year * 372 + n.month * 31 + n.day) % pool.length;
  return [for (var i = 0; i < 10; i++) pool[(shift + i) % pool.length]];
}

/// Opens the Player on [r]: its words in order, each for its minutes.
Future<void> startRoutine(BuildContext context, Routine r) async {
  final resolved = RoutineStore.resolve(r, ContentStore.instance.library);
  final lib = ContentStore.instance.library;
  if (resolved.isEmpty && ContentStore.recordedWordsOnly && lib.isNotEmpty) {
    // Its words are hidden until their recordings arrive: the routine plays
    // the teacher-recorded words instead, two minutes each, in the Player.
    AppHaptics.medium();
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => PracticePlayerScreen(
        words: lib,
        title: r.name,
        showIntro: false,
        routineName: r.name,
        routineMinutes: [for (final _ in lib) 2],
      ),
    ));
    return;
  }
  if (resolved.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text(
          'The words in this routine are not in your library any more. Edit it to add words.'),
      behavior: SnackBarBehavior.floating,
    ));
    return;
  }
  AppHaptics.medium();
  await Navigator.of(context).push(MaterialPageRoute<void>(
    builder: (_) => PracticePlayerScreen(
      words: [for (final (w, _) in resolved) w],
      title: r.name,
      showIntro: false,
      routineName: r.name,
      routineMinutes: [for (final (_, i) in resolved) i.minutes],
    ),
  ));
}

class MyRoutineScreen extends StatefulWidget {
  const MyRoutineScreen({super.key});

  @override
  State<MyRoutineScreen> createState() => _MyRoutineScreenState();
}

// ─── My routine: fluted-glass hero + frosted summary + aurora timeline ───────
//
// Dot-for-dot match to the reference routine screen:
//  1. Atmospheric monochrome fluted-glass hero with "My routine" + live date,
//     frosted "Routines [mark] >" switcher pill, and ultra-light active count.
//  2. Floating frosted summary capsule ([mark] routine name + solid white count
//     badge) beside a compact frosted time tile.
//  3. Dark midnight-navy to electric-cyan & magenta-rose aurora timeline card
//     with day header, tick ruler, frosted active window pane, white triangle +
//     vertical dashed "now" indicator, staggered frosted / diagonal-hatched /
//     rose / solid electric-violet word pills, and a 5-button frosted bottom
//     glass dock.

const _ink = Color(0xFF111114);
const _muted = Color(0xFF8A8A93);
const _soft = Color(0xFFF2F2F5);
const _auroraBg = Color(0xFF0A0D1C);
const _electricViolet = Color(0xFF7D4CFF);
const _kInter = 'Inter';

const _kWeekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _kMonths = [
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

String _todayHeaderDate(DateTime d) =>
    '${_kWeekdays[d.weekday - 1]} · ${d.day} ${_kMonths[d.month - 1]}';
String _shortMonthDay(DateTime d) => '${_kMonths[d.month - 1]} ${d.day}';
String _dayKey(DateTime d) =>
    'nwsb_routine_done_${d.year}_${d.month.toString().padLeft(2, '0')}_${d.day.toString().padLeft(2, '0')}';

class _MyRoutineScreenState extends State<MyRoutineScreen> {
  final _store = RoutineStore.instance;
  final _timelineScroll = ScrollController();
  String? _routineId;
  int _index = 0;
  int _dayOffset = 0;
  Set<String> _doneToday = <String>{};

  @override
  void initState() {
    super.initState();
    unawaited(_store.start());
    unawaited(ContentStore.instance.start());
    unawaited(_loadDoneToday());
    _store.addListener(_changed);
    ContentStore.instance.addListener(_changed);
    PracticeProgress.instance.addListener(_changed);
  }

  @override
  void dispose() {
    _timelineScroll.dispose();
    _store.removeListener(_changed);
    ContentStore.instance.removeListener(_changed);
    PracticeProgress.instance.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  Future<void> _loadDoneToday() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved =
          prefs.getStringList(_dayKey(DateTime.now())) ?? const <String>[];
      if (!mounted) return;
      setState(() => _doneToday = saved.toSet());
    } catch (_) {}
  }

  Future<void> _toggleDone(Routine r, RoutineItem item) async {
    AppHaptics.selection();
    final key = '${r.id}::${item.wordKey}';
    final next = Set<String>.from(_doneToday);
    if (!next.add(key)) next.remove(key);
    setState(() => _doneToday = next);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_dayKey(DateTime.now()), next.toList());
    } catch (_) {}
  }

  bool _isDone(Routine r, RoutineItem item) =>
      _doneToday.contains('${r.id}::${item.wordKey}');

  Routine? get _routine {
    final list = _store.routines;
    if (list.isEmpty) return null;
    return (_routineId == null ? null : _store.byId(_routineId!)) ?? list.first;
  }

  int get _totalActiveWords =>
      _store.routines.fold<int>(0, (s, r) => s + r.items.length);

  Future<void> _create() async {
    AppHaptics.selection();
    final before = {for (final r in _store.routines) r.id};
    await Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const RoutineEditorScreen()));
    if (!mounted) return;
    for (final r in _store.routines) {
      if (!before.contains(r.id)) {
        setState(() {
          _routineId = r.id;
          _index = 0;
        });
      }
    }
  }

  Future<void> _edit(Routine r) async {
    AppHaptics.selection();
    await Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => RoutineEditorScreen(routine: r)));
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

  void _stepMinutes(Routine r, int i, int d) {
    if (r.items.isEmpty) return;
    final item = r.items[i];
    final m = (item.minutes + d).clamp(1, 60);
    if (m == item.minutes) return;
    AppHaptics.selection();
    final items = [...r.items];
    items[i] = item.copyWith(minutes: m);
    unawaited(_store.save(r.copyWith(items: items)));
  }

  void _stepTime(Routine r, int d) {
    AppHaptics.selection();
    unawaited(_store
        .save(r.copyWith(minuteOfDay: (r.minuteOfDay + d * 15 + 1440) % 1440)));
  }

  Future<void> _pickTime(Routine r) async {
    AppHaptics.selection();
    final picked = await openRoutineTimePage(context, r.minuteOfDay);
    if (picked == null || !mounted) return;
    unawaited(_store.save(r.copyWith(minuteOfDay: picked)));
  }

  void _toggleReminder(Routine r) {
    AppHaptics.selection();
    final on = !r.reminder;
    unawaited(_store.save(r.copyWith(
        reminder: on,
        days: on && r.days.isEmpty ? const {1, 2, 3, 4, 5, 6, 7} : null)));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(on ? 'Reminder on · ${r.timeLabel}' : 'Reminder off'),
        behavior: SnackBarBehavior.floating,
      ));
  }

  void _next(Routine r) {
    if (r.items.length < 2) return;
    AppHaptics.selection();
    setState(() => _index = (_index + 1) % r.items.length);
  }

  void _push(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  Future<void> _openPicker() async {
    AppHaptics.selection();
    final current = _routine;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => _RoutinePickerSheet(
        routines: _store.routines,
        selectedId: current?.id,
        onSelect: (r) {
          Navigator.of(ctx).pop();
          setState(() {
            _routineId = r.id;
            _index = 0;
          });
        },
        onDelete: (r) {
          Navigator.of(ctx).pop();
          unawaited(_delete(r));
        },
        onCreate: () {
          Navigator.of(ctx).pop();
          unawaited(_create());
        },
        onSounds: () {
          Navigator.of(ctx).pop();
          _push(const SoundLibraryScreen());
        },
        onStore: () {
          Navigator.of(ctx).pop();
          _push(const WordAtelierScreen());
        },
      ),
    );
  }

  Future<void> _openQuickAdjust(Routine initial) async {
    AppHaptics.selection();
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AnimatedBuilder(
          animation: _store,
          builder: (ctx, _) {
            final r = _store.byId(initial.id) ?? _routine;
            if (r == null) return const SizedBox.shrink();
            final items = r.items;
            final idx = items.isEmpty ? 0 : _index.clamp(0, items.length - 1);
            final item = items.isEmpty ? null : items[idx];
            final done = item != null && _isDone(r, item);
            return _RoutineQuickControlsSheet(
              routine: r,
              item: item,
              wordIndex: idx,
              wordCount: items.length,
              doneToday: done,
              onStepMinutes: (d) => _stepMinutes(r, idx, d),
              onStepTime: (d) => _stepTime(r, d),
              onToggleReminder: () => _toggleReminder(r),
              onToggleDone: item == null
                  ? null
                  : () {
                      unawaited(_toggleDone(r, item));
                      setModalState(() {});
                    },
              onNextWord: items.length < 2
                  ? null
                  : () {
                      _next(r);
                      setModalState(() {});
                    },
              onEdit: () {
                Navigator.of(ctx).pop();
                unawaited(_edit(r));
              },
              onStart: () {
                Navigator.of(ctx).pop();
                unawaited(startRoutine(context, r));
              },
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Settings.instance,
      builder: (context, _) => _buildRoutine(context),
    );
  }

  Widget _buildRoutine(BuildContext context) {
    final now = DateTime.now();
    final viewedDay = now.add(Duration(days: _dayOffset));
    final nextDay = viewedDay.add(const Duration(days: 1));
    final r = _routine;
    final items = r?.items ?? const <RoutineItem>[];
    final idx = items.isEmpty ? 0 : _index.clamp(0, items.length - 1);
    final selectedItem = items.isEmpty ? null : items[idx];
    final activeWords = _totalActiveWords;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: groveOn ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: groveOn ? const Color(0xFFF7F6F2) : _auroraBg,
        body: LayoutBuilder(
          builder: (context, constraints) {
            final isTablet = constraints.maxWidth >= 600;
            final pad = MediaQuery.paddingOf(context);
            final totalH = constraints.maxHeight;
            final heroH = (totalH * 0.44).clamp(260.0, 410.0);

            Widget content = Stack(
              fit: StackFit.expand,
              children: [
                // Full-bleed high-key silver-white fluted-glass hero backdrop
                // Extends behind the floating summary capsule so vertical glass ribs
                // genuinely refract and blur through the liquid-glass cards (Slide 3).
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: heroH + 148,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (groveOn)
                        const ColoredBox(color: Color(0xFFF7F6F2))
                      else
                      Image.asset(
                        'assets/home/routine_hero_bg.jpg',
                        fit: BoxFit.cover,
                        alignment: const Alignment(0.0, -0.18),
                        errorBuilder: (_, __, ___) =>
                            const ColoredBox(color: Color(0xFF8A9195)),
                      ),
                      if (groveOn) const Positioned.fill(child: SculptTreeBackdrop()),
                      if (groveOn) ...[
                        const Positioned(
                          right: -18,
                          top: 54,
                          child: GrovePlant(asset: kGroveMonstera, size: 168),
                        ),
                        const Positioned(
                          right: 78,
                          top: 8,
                          child: GrovePlant(asset: kGroveEucalyptus, size: 92),
                        ),
                        const Positioned(
                          left: -36,
                          bottom: 8,
                          child: GrovePlant(asset: kGroveAloe, size: 118),
                        ),
                        const Positioned(
                          right: -10,
                          bottom: 18,
                          child: GrovePlant(asset: kGroveSilver, size: 104),
                        ),
                        const Positioned(
                          left: 96,
                          bottom: -8,
                          child: GrovePlant(asset: kGroveMaidenhair, size: 70),
                        ),
                      ],
                      // Gentle cool mist vignette at very top only; keep lower fluted glass luminous
                      if (!groveOn)
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            stops: [0.0, 0.26, 0.68, 0.88, 1.0],
                            colors: [
                              Color(0x441B2226),
                              Color(0x001B2226),
                              Color(0x000A0D1C),
                              Color(0xCC0A0D1C),
                              Color(0xFF0A0D1C),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Main vertical layout
                Column(
                  children: [
                    // 1. Fluted-glass hero content (header + big active count)
                    SizedBox(
                      height: heroH - 42,
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(20, pad.top + 10, 16, 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Top header row: My routine + date | frosted Routines pill
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        'My routine',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontFamily: _kInter,
                                          color: groveOn ? kSculptInk : Colors.white,
                                          fontSize: 25,
                                          fontWeight: FontWeight.w300,
                                          letterSpacing: -0.5,
                                          height: 1.1,
                                          shadows: [
                                            Shadow(
                                                color: Color(0x2E000000),
                                                blurRadius: 10)
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        _todayHeaderDate(viewedDay),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontFamily: _kInter,
                                          color: (groveOn ? kSculptInk : Colors.white)
                                              .withValues(alpha: 0.80),
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w300,
                                          letterSpacing: -0.1,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 10),
                                _FrostedSwitcherPill(
                                  key: const ValueKey('routine-picker'),
                                  label: 'Routines',
                                  onTap: _openPicker,
                                ),
                              ],
                            ),

                            const Spacer(),

                            // Lower-left ultra-light metric ("24 Active Tasks" -> "<N> Active Words")
                            GestureDetector(
                              key: const ValueKey('routine-insights-trigger'),
                              behavior: HitTestBehavior.opaque,
                              onTap: () => _push(RoutineInsightsScreen(
                                  initialRoutineId: r?.id)),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Text(
                                    '$activeWords',
                                    style: TextStyle(
                                      fontFamily: _kInter,
                                      color: groveOn ? kSculptInk : Colors.white,
                                      fontSize: 64,
                                      fontWeight: FontWeight.w200,
                                      height: 0.92,
                                      letterSpacing: -2.4,
                                      shadows: [
                                        Shadow(
                                            color: Color(0x30000000),
                                            blurRadius: 14)
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 11),
                                  Text(
                                    'Active\nWords',
                                    style: TextStyle(
                                      fontFamily: _kInter,
                                      color: (groveOn ? kSculptInk : Colors.white)
                                          .withValues(alpha: 0.92),
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w300,
                                      height: 1.24,
                                      shadows: const [
                                        Shadow(
                                            color: Color(0x28000000),
                                            blurRadius: 10)
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // 2. Floating frosted summary pill row ("Nike co. | 12 | $9.234")
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: _FloatingSummaryRow(
                        routine: r,
                        selectedWordCount: items.length,
                        onTapSummary:
                            r == null ? _create : () => _openQuickAdjust(r),
                        onTapBadge: r == null ? _create : () => _next(r),
                        onTapTime: r == null ? _create : () => _pickTime(r),
                      ),
                    ),

                    const SizedBox(height: 10),

                    // 3. Dark aurora glass timeline card + floating frosted bottom dock
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                            8, 0, 8, math.max(8.0, pad.bottom * 0.35 + 6)),
                        child: _AuroraTimelineCard(
                          routine: r,
                          allRoutines: _store.routines,
                          selectedIndex: idx,
                          selectedItem: selectedItem,
                          viewedDay: viewedDay,
                          nextDay: nextDay,
                          scrollController: _timelineScroll,
                          isDone:
                              r == null ? (_) => false : (it) => _isDone(r, it),
                          onNextDay: () {
                            AppHaptics.selection();
                            setState(() => _dayOffset = (_dayOffset + 1) % 7);
                          },
                          onSelectWord: (i) {
                            AppHaptics.selection();
                            setState(() => _index = i);
                          },
                          onToggleDone: r == null
                              ? null
                              : (it) => unawaited(_toggleDone(r, it)),
                          onBack: () => Navigator.of(context).maybePop(),
                          onPrimary: r == null
                              ? _create
                              : () => unawaited(startRoutine(context, r)),
                          onAdjust:
                              r == null ? _create : () => _openQuickAdjust(r),
                          onEdit: r == null
                              ? () => _push(const SoundLibraryScreen())
                              : () => _edit(r),
                          onCreate: _create,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            );

            if (isTablet) {
              content = Stack(
                fit: StackFit.expand,
                children: [
                  // Soft full-bleed ambient backdrop behind the centered card on tablet
                  Image.asset(
                    'assets/home/routine_hero_bg.jpg',
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) =>
                        const ColoredBox(color: _auroraBg),
                  ),
                  BackdropFilter(
                    filter: ui.ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                    child: Container(color: const Color(0x990A0D1C)),
                  ),
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(36),
                        child: content,
                      ),
                    ),
                  ),
                ],
              );
            }

            return content;
          },
        ),
      ),
    );
  }
}

/// Top-right frosted "Routines [mark] >" capsule matching "Brands [swoosh] >".
class _FrostedSwitcherPill extends StatelessWidget {
  const _FrostedSwitcherPill(
      {super.key, required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        child: GestureDetector(
          onTap: onTap,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 24, sigmaY: 24),
              child: CustomPaint(
                foregroundPainter: const _LiquidGlassRimPainter(
                    radius: 24, topAlpha: 0.30, bottomAlpha: 0.04),
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 15),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: groveOn
                          ? const [Color(0xFFFFFFFF), Color(0xFFF4F6F3)]
                          : const [Color(0x489EA4A8), Color(0x325C6268)],
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        label,
                        style: TextStyle(
                          fontFamily: _kInter,
                          color: groveOn ? kSculptInk : Colors.white.withValues(alpha: 0.76),
                          fontSize: 13.5,
                          fontWeight: FontWeight.w300,
                        ),
                      ),
                      const SizedBox(width: 9),
                      _NowssbMiniGlyph(size: 16, color: groveOn ? kSculptInk : Colors.white),
                      const SizedBox(width: 7),
                      Icon(Icons.chevron_right_rounded,
                          size: 18,
                          color: groveOn ? kSculptInk : Colors.white.withValues(alpha: 0.92)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

/// Floating frosted summary row: left capsule ([mark] name + solid white count circle)
/// + right rounded-square time tile. Exact match to slides #1, #2, #3, #12.
class _FloatingSummaryRow extends StatelessWidget {
  const _FloatingSummaryRow({
    required this.routine,
    required this.selectedWordCount,
    required this.onTapSummary,
    required this.onTapBadge,
    required this.onTapTime,
  });

  final Routine? routine;
  final int selectedWordCount;
  final VoidCallback onTapSummary;
  final VoidCallback onTapBadge;
  final VoidCallback onTapTime;

  @override
  Widget build(BuildContext context) {
    final r = routine;
    final title = r?.name ?? 'Create your routine';
    final rightLabel = r == null ? '+ Add' : r.timeLabel;

    final row = SizedBox(
      height: 78,
      child: Row(
        children: [
          // Left translucent liquid-glass capsule (fluted stripes blur right through)
          Expanded(
            child: GestureDetector(
              key: const ValueKey('routine-summary-pill'),
              onTap: onTapSummary,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(26),
                child: BackdropFilter(
                  filter: ui.ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                  child: CustomPaint(
                    foregroundPainter: const _LiquidGlassRimPainter(
                        radius: 26, topAlpha: 0.36, bottomAlpha: 0.05),
                    child: Container(
                      height: 78,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(26),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: groveOn
                              ? const [Color(0xFF5F8D6A), Color(0xFF4B7556)]
                              : const [Color(0x668C9196), Color(0x4C646970)],
                        ),
                      ),
                      child: Row(
                        children: [
                          // Soft frosted icon circle (no harsh outline)
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white.withValues(alpha: 0.14),
                            ),
                            child: const Center(
                                child: _NowssbMiniGlyph(
                                    size: 19, color: Colors.white)),
                          ),
                          const SizedBox(width: 14),
                          // Routine name
                          Expanded(
                            child: Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: _kInter,
                                color: Colors.white,
                                fontSize: 15.5,
                                fontWeight: FontWeight.w400,
                                letterSpacing: -0.2,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          // Solid pure white circle badge with crisp dark numeral
                          GestureDetector(
                            key: const ValueKey('routine-next'),
                            onTap: onTapBadge,
                            child: Container(
                              width: 50,
                              height: 50,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white,
                                boxShadow: [
                                  BoxShadow(
                                      color: Color(0x24000000),
                                      blurRadius: 12,
                                      offset: Offset(0, 3)),
                                ],
                              ),
                              child: Center(
                                child: Text(
                                  '$selectedWordCount',
                                  style: const TextStyle(
                                    fontFamily: _kInter,
                                    color: _ink,
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w500,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(width: 8),

          // Right compact translucent liquid-glass time tile
          GestureDetector(
            key: const ValueKey('routine-time-tile'),
            onTap: onTapTime,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                child: CustomPaint(
                  foregroundPainter: const _LiquidGlassRimPainter(
                      radius: 24, topAlpha: 0.34, bottomAlpha: 0.05),
                  child: Container(
                    width: 88,
                    height: 78,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: groveOn
                            ? const [Color(0xFF5F8D6A), Color(0xFF4B7556)]
                            : const [Color(0x60868B91), Color(0x4A5E636B)],
                      ),
                    ),
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          rightLabel,
                          maxLines: 1,
                          style: const TextStyle(
                            fontFamily: _kInter,
                            color: Colors.white,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w400,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
    if (!groveOn) return row;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        row,
        const Positioned(
          left: -28,
          bottom: -26,
          child: IgnorePointer(child: GrovePlant(asset: kGroveBush, size: 54)),
        ),
        const Positioned(
          right: -14,
          top: -16,
          child: IgnorePointer(child: GrovePlant(asset: kGroveRosette, size: 48)),
        ),
      ],
    );
  }
}

/// Bottom dark aurora glass timeline card with day header, tick ruler,
/// frosted active-window pane, white triangle + vertical dashed "now" line,
/// staggered word pills (frosted / diagonal-hatched / rose / electric-violet),
/// and the 5-button frosted bottom glass dock.
class _AuroraTimelineCard extends StatelessWidget {
  const _AuroraTimelineCard({
    required this.routine,
    required this.allRoutines,
    required this.selectedIndex,
    required this.selectedItem,
    required this.viewedDay,
    required this.nextDay,
    required this.scrollController,
    required this.isDone,
    required this.onNextDay,
    required this.onSelectWord,
    required this.onToggleDone,
    required this.onBack,
    required this.onPrimary,
    required this.onAdjust,
    required this.onEdit,
    required this.onCreate,
  });

  final Routine? routine;
  final List<Routine> allRoutines;
  final int selectedIndex;
  final RoutineItem? selectedItem;
  final DateTime viewedDay;
  final DateTime nextDay;
  final ScrollController scrollController;
  final bool Function(RoutineItem) isDone;
  final VoidCallback onNextDay;
  final ValueChanged<int> onSelectWord;
  final ValueChanged<RoutineItem>? onToggleDone;
  final VoidCallback onBack;
  final VoidCallback onPrimary;
  final VoidCallback onAdjust;
  final VoidCallback onEdit;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final r = routine;
    final items = r?.items ?? const <RoutineItem>[];

    return ClipRRect(
      borderRadius: BorderRadius.circular(34),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Deep-navy -> cyan -> magenta-rose aurora mesh backdrop
          if (groveOn)
            const Positioned.fill(child: ColoredBox(color: Color(0xFF3E684C)))
          else
          const Positioned.fill(
              child: CustomPaint(painter: _AuroraTimelinePainter())),
          if (groveOn) ...[
            const Positioned(
              right: -36,
              top: 118,
              child: GrovePlant(asset: kGroveMonstera, size: 92),
            ),
            const Positioned(
              left: -26,
              bottom: 54,
              child: GrovePlant(asset: kGroveAloe, size: 108),
            ),
            const Positioned(
              right: -16,
              bottom: 62,
              child: GrovePlant(asset: kGroveEucalyptus, size: 96),
            ),
            const Positioned(
              left: -34,
              top: 132,
              child: GrovePlant(asset: kGroveSilver, size: 70),
            ),
          ],

          // Luminous specular top-curve glass rim matching Slides 2 & 3
          const Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _LiquidGlassRimPainter(
                    radius: 34,
                    topAlpha: 0.34,
                    bottomAlpha: 0.05,
                    strokeWidth: 1.0),
              ),
            ),
          ),

          // Card content: Date row + interactive timeline + floating bottom dock
          Column(
            children: [
              // Date header ("Jun 26" ... "Jun")
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 18, 18, 6),
                child: Row(
                  children: [
                    Text(
                      _shortMonthDay(viewedDay),
                      style: const TextStyle(
                        fontFamily: _kInter,
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w300,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: onNextDay,
                      child: Text(
                        _shortMonthDay(nextDay),
                        style: TextStyle(
                          fontFamily: _kInter,
                          color: Colors.white.withValues(alpha: 0.66),
                          fontSize: 17,
                          fontWeight: FontWeight.w300,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Interactive horizontal timeline canvas
              Expanded(
                child: LayoutBuilder(
                  builder: (ctx, box) {
                    final canvasW = math.max(box.maxWidth, 380.0);
                    final canvasH = box.maxHeight;
                    return SingleChildScrollView(
                      controller: scrollController,
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      child: SizedBox(
                        width: canvasW,
                        height: canvasH,
                        child: _TimelineCanvas(
                          routine: r,
                          items: items,
                          selectedIndex: selectedIndex,
                          isDone: isDone,
                          onSelectWord: onSelectWord,
                          onToggleDone: onToggleDone,
                          onEmptyTap: onCreate,
                        ),
                      ),
                    );
                  },
                ),
              ),

              // Floating 5-button frosted bottom glass dock
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                child: _BottomGlassDock(
                  hasRoutine: r != null,
                  onBack: onBack,
                  onPrimary: onPrimary,
                  onAdjust: onAdjust,
                  onEdit: onEdit,
                  onCreate: onCreate,
                ),
              ),
            ],
          ),
          if (groveOn) ...[
            const Positioned(
              right: -28,
              top: 8,
              child: IgnorePointer(child: GrovePlant(asset: kGroveMonstera, size: 78)),
            ),
            const Positioned(
              left: -30,
              bottom: 78,
              child: IgnorePointer(child: GrovePlant(asset: kGroveAloe, size: 86)),
            ),
            const Positioned(
              right: -22,
              bottom: 86,
              child: IgnorePointer(child: GrovePlant(asset: kGroveEucalyptus, size: 74)),
            ),
            const Positioned(
              left: -28,
              top: 168,
              child: IgnorePointer(child: GrovePlant(asset: kGroveSilver, size: 46)),
            ),
          ],
        ],
      ),
    );
  }
}

class _TimelineCanvas extends StatelessWidget {
  const _TimelineCanvas({
    required this.routine,
    required this.items,
    required this.selectedIndex,
    required this.isDone,
    required this.onSelectWord,
    required this.onToggleDone,
    required this.onEmptyTap,
  });

  final Routine? routine;
  final List<RoutineItem> items;
  final int selectedIndex;
  final bool Function(RoutineItem) isDone;
  final ValueChanged<int> onSelectWord;
  final ValueChanged<RoutineItem>? onToggleDone;
  final VoidCallback onEmptyTap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        final h = box.maxHeight;
        // Frosted active window pane starts near 49% width (just before 6pm in ref)
        final paneLeft = w * 0.48;
        final nowX = w * 0.72;
        final laneTop0 = (h * 0.34).clamp(44.0, 96.0);
        final laneGap = ((h - laneTop0 - 44) / 2.25).clamp(34.0, 52.0);

        final pillWidgets = <Widget>[];
        if (items.isEmpty) {
          // Clean empty-state timeline pills matching the exact staggered rhythm
          pillWidgets.addAll([
            Positioned(
              left: 16,
              top: laneTop0,
              child: _TimelinePill(
                label: 'Morning breath',
                style: _PillStyle.frostedDark,
                onTap: onEmptyTap,
              ),
            ),
            Positioned(
              left: w * 0.25,
              top: laneTop0 + laneGap,
              child: _TimelinePill(
                label: 'Your daily flow',
                style: _PillStyle.frostedLight,
                onTap: onEmptyTap,
              ),
            ),
            Positioned(
              left: w * 0.56,
              top: laneTop0,
              child: _TimelinePill(
                label: 'Evening stillness',
                style: _PillStyle.hatched,
                onTap: onEmptyTap,
              ),
            ),
            Positioned(
              left: w * 0.48,
              top: laneTop0 + laneGap * 1.95,
              child: _TimelinePill(
                label: 'Tap + to create routine',
                style: _PillStyle.electricViolet,
                onTap: onEmptyTap,
              ),
            ),
          ]);
        } else {
          // Stagger real routine words across the 3 lanes so the active selected
          // word shines in electric violet right across the vertical dashed line!
          final placements =
              <(double leftFrac, int lane, _PillStyle baseStyle)>[
            (0.03, 0, _PillStyle.frostedDark),
            (0.24, 1, _PillStyle.frostedLight),
            (0.58, 0, _PillStyle.hatched),
            (0.09, 2, _PillStyle.frostedRose),
            (0.49, 2, _PillStyle.electricViolet),
          ];

          for (var i = 0; i < items.length; i++) {
            final item = items[i];
            final isSelected = i == selectedIndex;
            final done = isDone(item);

            // Place the selected word on the iconic bottom-right violet slot
            // if there are <= 5 words, or keep natural staggered slot with violet style.
            final slot = isSelected && items.length <= 5
                ? placements[4]
                : placements[i % 4];
            final style = isSelected ? _PillStyle.electricViolet : slot.$3;
            final top = (laneTop0 + laneGap * slot.$2 * 0.96)
                .clamp(40.0, math.max(40.0, h - 42.0))
                .toDouble();
            final left =
                (w * slot.$1).clamp(8.0, math.max(8.0, w - 140.0)).toDouble();

            pillWidgets.add(
              Positioned(
                left: left,
                top: top,
                child: _TimelinePill(
                  key: ValueKey('routine-seg-$i'),
                  label: '${item.word} · ${item.minutes}m',
                  style: style,
                  done: done,
                  onTap: () => onSelectWord(i),
                  onDoubleTap:
                      onToggleDone == null ? null : () => onToggleDone!(item),
                ),
              ),
            );
          }
        }

        return Stack(
          clipBehavior: Clip.none,
          children: [
            // Frosted active-window overlay pane with real BackdropFilter blur (Slides 1–3)
            Positioned(
              left: paneLeft,
              top: 4,
              right: 10,
              bottom: 4,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: BackdropFilter(
                  filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                  child: CustomPaint(
                    foregroundPainter: const _LiquidGlassRimPainter(
                        radius: 22, topAlpha: 0.22, bottomAlpha: 0.03),
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(22),
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.white.withValues(alpha: 0.11),
                            Colors.white.withValues(alpha: 0.03),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // Tick ruler + time labels + vertical white triangle & dashed "now" line
            Positioned.fill(
              child: CustomPaint(
                painter: _TimelineRulerPainter(
                  nowX: nowX,
                  labels: const [
                    (0.11, '10 am'),
                    (0.35, '2pm'),
                    (0.57, '6pm'),
                    (0.86, '9pm')
                  ],
                  fontFamily: _kInter,
                ),
              ),
            ),

            // Staggered routine word pills
            ...pillWidgets,
          ],
        );
      },
    );
  }
}

enum _PillStyle {
  frostedDark,
  frostedLight,
  hatched,
  frostedRose,
  electricViolet
}

class _TimelinePill extends StatelessWidget {
  const _TimelinePill({
    super.key,
    required this.label,
    required this.style,
    this.done = false,
    this.onTap,
    this.onDoubleTap,
  });

  final String label;
  final _PillStyle style;
  final bool done;
  final VoidCallback? onTap;
  final VoidCallback? onDoubleTap;

  @override
  Widget build(BuildContext context) {
    final groveViolet = groveOn && style == _PillStyle.electricViolet;
    final bg = switch (style) {
      _PillStyle.frostedDark => const Color(0x40324460),
      _PillStyle.frostedLight => Colors.white.withValues(alpha: 0.24),
      _PillStyle.hatched => const Color(0x2A1A223C),
      _PillStyle.frostedRose => const Color(0x8AF04E88),
      _PillStyle.electricViolet => groveOn ? kGroveCream : _electricViolet,
    };

    Widget inner = CustomPaint(
      painter:
          style == _PillStyle.hatched ? const _DiagonalHatchPainter() : null,
      foregroundPainter: style == _PillStyle.hatched
          ? null
          : _LiquidGlassRimPainter(
              radius: 20,
              topAlpha: style == _PillStyle.electricViolet ? 0.28 : 0.24,
              bottomAlpha: 0.04,
            ),
      child: Container(
        height: 36,
        constraints: const BoxConstraints(maxWidth: 164),
        padding: const EdgeInsets.symmetric(horizontal: 15),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(20),
          gradient: style == _PillStyle.electricViolet && !groveOn
              ? const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF8A5CFF), Color(0xFF7542FF)],
                )
              : null,
          boxShadow: style == _PillStyle.electricViolet
              ? [
                  BoxShadow(
                      color: groveOn
                          ? const Color(0x553E684C)
                          : const Color(0x6E7D4CFF),
                      blurRadius: 18,
                      offset: const Offset(0, 4))
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (done) ...[
              Icon(Icons.check_circle_rounded,
                  size: 14, color: groveViolet ? kGroveDeep : Colors.white),
              const SizedBox(width: 6),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: _kInter,
                  color: groveViolet
                      ? kGroveDeep
                      : Colors.white.withValues(
                          alpha: style == _PillStyle.electricViolet ? 0.99 : 0.92),
                  fontSize: 13,
                  fontWeight: style == _PillStyle.electricViolet
                      ? FontWeight.w400
                      : FontWeight.w300,
                  letterSpacing: -0.1,
                ),
              ),
            ),
          ],
        ),
      ),
    );

    if (style != _PillStyle.electricViolet) {
      inner = BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: inner,
      );
    }

    return GestureDetector(
      onTap: onTap,
      onDoubleTap: onDoubleTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: inner,
      ),
    );
  }
}

/// 5-button frosted bottom glass dock matching slides #2 & #3 dot-for-dot:
/// [dark charcoal ←] [solid white ▶/+] [tune] [edit] [add]
class _BottomGlassDock extends StatelessWidget {
  const _BottomGlassDock({
    required this.hasRoutine,
    required this.onBack,
    required this.onPrimary,
    required this.onAdjust,
    required this.onEdit,
    required this.onCreate,
  });

  final bool hasRoutine;
  final VoidCallback onBack;
  final VoidCallback onPrimary;
  final VoidCallback onAdjust;
  final VoidCallback onEdit;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(34),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 28, sigmaY: 28),
        child: CustomPaint(
          foregroundPainter: const _LiquidGlassRimPainter(
              radius: 34, topAlpha: 0.28, bottomAlpha: 0.05),
          child: Container(
            height: 66,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(34),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withValues(alpha: 0.19),
                  Colors.white.withValues(alpha: 0.11),
                ],
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // 1. Dark charcoal-plum back circle matching Slide 2 & Slide 3
                _DockButton(
                  key: const ValueKey('routine-back'),
                  tooltip: 'Back',
                  size: 50,
                  fill: const Color(0xDC331F2A),
                  icon: Icons.arrow_back_rounded,
                  iconColor: Colors.white,
                  iconSize: 19,
                  onTap: onBack,
                ),
                // 2. Solid pure white primary action circle (Start routine / Create routine)
                _DockButton(
                  key:
                      ValueKey(hasRoutine ? 'routine-start' : 'routine-create'),
                  tooltip: hasRoutine ? 'Start routine' : 'Create your routine',
                  size: 54,
                  fill: Colors.white,
                  icon:
                      hasRoutine ? Icons.play_arrow_rounded : Icons.add_rounded,
                  iconColor: _ink,
                  iconSize: 24,
                  shadow: true,
                  onTap: onPrimary,
                ),
                // 3. Quick controls (minutes, time, reminder, mark done)
                _DockButton(
                  key: const ValueKey('routine-adjust'),
                  tooltip: 'Session controls',
                  size: 46,
                  fill: Colors.transparent,
                  icon: Icons.tune_rounded,
                  iconColor: Colors.white.withValues(alpha: 0.88),
                  iconSize: 20,
                  onTap: onAdjust,
                ),
                // 4. Edit routine (or Sound Library when empty)
                _DockButton(
                  key: const ValueKey('routine-edit'),
                  tooltip: hasRoutine ? 'Edit routine' : 'Sound Library',
                  size: 46,
                  fill: Colors.transparent,
                  icon: hasRoutine
                      ? Icons.edit_outlined
                      : Icons.graphic_eq_rounded,
                  iconColor: Colors.white.withValues(alpha: 0.88),
                  iconSize: 20,
                  onTap: onEdit,
                ),
                // 5. Add new routine
                _DockButton(
                  key: const ValueKey('routine-add'),
                  tooltip: 'New routine',
                  size: 46,
                  fill: Colors.transparent,
                  icon: Icons.add_circle_outline_rounded,
                  iconColor: Colors.white.withValues(alpha: 0.88),
                  iconSize: 21,
                  onTap: onCreate,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DockButton extends StatelessWidget {
  const _DockButton({
    super.key,
    required this.tooltip,
    required this.size,
    required this.fill,
    required this.icon,
    required this.iconColor,
    required this.iconSize,
    required this.onTap,
    this.shadow = false,
  });

  final String tooltip;
  final double size;
  final Color fill;
  final IconData icon;
  final Color iconColor;
  final double iconSize;
  final VoidCallback onTap;
  final bool shadow;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: tooltip,
        child: Tooltip(
          message: tooltip,
          child: GestureDetector(
            onTap: onTap,
            behavior: HitTestBehavior.opaque,
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: fill,
                boxShadow: shadow
                    ? const [
                        BoxShadow(
                            color: Color(0x30000000),
                            blurRadius: 12,
                            offset: Offset(0, 4))
                      ]
                    : null,
              ),
              child:
                  Center(child: Icon(icon, size: iconSize, color: iconColor)),
            ),
          ),
        ),
      );
}

/// Dark frosted Quick Session Controls sheet for adjusting word minutes,
/// routine time, reminder on/off, marking today's word done, or starting.
class _RoutineQuickControlsSheet extends StatelessWidget {
  const _RoutineQuickControlsSheet({
    required this.routine,
    required this.item,
    required this.wordIndex,
    required this.wordCount,
    required this.doneToday,
    required this.onStepMinutes,
    required this.onStepTime,
    required this.onToggleReminder,
    required this.onToggleDone,
    required this.onNextWord,
    required this.onEdit,
    required this.onStart,
  });

  final Routine routine;
  final RoutineItem? item;
  final int wordIndex;
  final int wordCount;
  final bool doneToday;
  final ValueChanged<int> onStepMinutes;
  final ValueChanged<int> onStepTime;
  final VoidCallback onToggleReminder;
  final VoidCallback? onToggleDone;
  final VoidCallback? onNextWord;
  final VoidCallback onEdit;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Settings.instance,
      builder: (context, _) => _buildEditor(context),
    );
  }

  Widget _buildEditor(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    final timeParts = routine.timeLabel.split(' ');
    return Container(
      margin: const EdgeInsets.fromLTRB(10, 0, 10, 10),
      padding: EdgeInsets.fromLTRB(20, 12, 20, bottom + 18),
      decoration: BoxDecoration(
        color: const Color(0xF5111526),
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.24),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      routine.name,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item == null
                          ? 'No words yet'
                          : 'Word ${wordIndex + 1} of $wordCount · ${item!.word} · ${routine.daysLabel}',
                      style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.68),
                          fontSize: 13),
                    ),
                  ],
                ),
              ),
              if (onToggleDone != null)
                GestureDetector(
                  key: const ValueKey('routine-toggle-done'),
                  onTap: onToggleDone,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: doneToday
                          ? _electricViolet
                          : Colors.white.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                            doneToday
                                ? Icons.check_rounded
                                : Icons.circle_outlined,
                            size: 15,
                            color: Colors.white),
                        const SizedBox(width: 5),
                        Text(
                          doneToday ? 'Done today' : 'Mark done',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          // Reminder toggle pill
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Icon(Icons.notifications_none_rounded,
                    size: 18, color: Colors.white.withValues(alpha: 0.8)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    routine.reminder
                        ? 'Reminder on · ${routine.timeLabel}'
                        : 'Practise at ${routine.timeLabel}?',
                    style: const TextStyle(color: Colors.white, fontSize: 13.5),
                  ),
                ),
                GestureDetector(
                  onTap: onToggleReminder,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      routine.reminder ? 'Turn off' : 'Remind me',
                      style: const TextStyle(
                          color: _ink,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Minutes & Time steppers
          Row(
            children: [
              Expanded(
                child: _DarkStepper(
                  label: 'Minutes',
                  value: '${item?.minutes ?? 0}',
                  unit: 'min',
                  onLess: () => onStepMinutes(-1),
                  onMore: () => onStepMinutes(1),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _DarkStepper(
                  label: 'Time',
                  value: timeParts.first,
                  unit: timeParts.length > 1 ? timeParts.last : '',
                  onLess: () => onStepTime(-1),
                  onMore: () => onStepTime(1),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onEdit,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side:
                        BorderSide(color: Colors.white.withValues(alpha: 0.24)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24)),
                  ),
                  child: const Text('Edit routine'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: onStart,
                  style: FilledButton.styleFrom(
                    backgroundColor: _electricViolet,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24)),
                  ),
                  child: const Text('Start session'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DarkStepper extends StatelessWidget {
  const _DarkStepper({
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

/// Crisp minimal NowssB sound-swirl glyph used in the frosted pill & summary badge.
class _NowssbMiniGlyph extends StatelessWidget {
  const _NowssbMiniGlyph({required this.size, required this.color});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _NowssbGlyphPainter(color)),
      );
}

class _NowssbGlyphPainter extends CustomPainter {
  const _NowssbGlyphPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.12
      ..strokeCap = StrokeCap.round;
    final path = Path()
      ..moveTo(size.width * 0.12, size.height * 0.55)
      ..cubicTo(
        size.width * 0.30,
        size.height * 0.18,
        size.width * 0.48,
        size.height * 0.88,
        size.width * 0.68,
        size.height * 0.42,
      )
      ..quadraticBezierTo(size.width * 0.80, size.height * 0.18,
          size.width * 0.90, size.height * 0.50);
    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(_NowssbGlyphPainter old) => old.color != color;
}

/// Multi-blob aurora mesh gradient matching slides #1, #2, #3, #12:
/// deep midnight-navy top -> electric cyan/teal mid-right -> vibrant coral-magenta bottom.
/// Directional specular liquid-glass rim (bright top-left sheen fading softly
/// to bottom-right — never a flat opaque grey outline).
class _LiquidGlassRimPainter extends CustomPainter {
  const _LiquidGlassRimPainter({
    required this.radius,
    this.topAlpha = 0.32,
    this.bottomAlpha = 0.05,
    this.strokeWidth = 0.9,
  });

  final double radius;
  final double topAlpha;
  final double bottomAlpha;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
        rect.deflate(strokeWidth / 2), Radius.circular(radius));
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        stops: const [0.0, 0.45, 1.0],
        colors: [
          Colors.white.withValues(alpha: topAlpha),
          Colors.white.withValues(alpha: (topAlpha + bottomAlpha) * 0.32),
          Colors.white.withValues(alpha: bottomAlpha),
        ],
      ).createShader(rect);
    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(_LiquidGlassRimPainter old) =>
      old.radius != radius ||
      old.topAlpha != topAlpha ||
      old.bottomAlpha != bottomAlpha ||
      old.strokeWidth != strokeWidth;
}

class _AuroraTimelinePainter extends CustomPainter {
  const _AuroraTimelinePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    // Deep crisp midnight-obsidian top half (so Dec 24 & ticks have sharp contrast)
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: [0.0, 0.38, 0.72, 1.0],
          colors: [
            Color(0xFF060918),
            Color(0xFF0D132E),
            Color(0xFF1A1636),
            Color(0xFF281232),
          ],
        ).createShader(rect),
    );

    void blob(
        Offset center, double radius, List<Color> colors, List<double> stops) {
      final r = Rect.fromCircle(center: center, radius: radius);
      canvas.drawRect(
        rect,
        Paint()
          ..shader =
              RadialGradient(colors: colors, stops: stops).createShader(r)
          ..blendMode = BlendMode.screen,
      );
    }

    // Vivid electric cyan-turquoise bloom behind center-right (6pm / violet pill)
    blob(
      Offset(size.width * 0.80, size.height * 0.69),
      size.width * 0.72,
      const [Color(0xEC46E2FF), Color(0x981FA4DE), Color(0x001FA4DE)],
      const [0.0, 0.46, 1.0],
    );

    // Luminous sky-teal secondary bloom behind mid-left (TikTok Trend slot)
    blob(
      Offset(size.width * 0.36, size.height * 0.56),
      size.width * 0.48,
      const [Color(0x9836B6DC), Color(0x361A6E9E), Color(0x001A6E9E)],
      const [0.0, 0.52, 1.0],
    );

    // Intense electric hot-magenta & coral-pink bloom across bottom-left & behind dock
    blob(
      Offset(size.width * 0.24, size.height * 0.92),
      size.width * 0.88,
      const [Color(0xFFFF3688), Color(0xCEEB2872), Color(0x00EB2872)],
      const [0.0, 0.50, 1.0],
    );

    // Warm luminous coral-peach transition on bottom-center / bottom-right
    blob(
      Offset(size.width * 0.78, size.height * 0.95),
      size.width * 0.68,
      const [Color(0xEBFF5A88), Color(0x78C82476), Color(0x00C82476)],
      const [0.0, 0.54, 1.0],
    );

    // Subtle luminous light-catch along top edge curve of aurora card (Slides 2 & 3)
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, 28),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x22FFFFFF), Color(0x00FFFFFF)],
        ).createShader(Rect.fromLTWH(0, 0, size.width, 28)),
    );
  }

  @override
  bool shouldRepaint(_AuroraTimelinePainter old) => false;
}

/// Top tick marks, hour labels, white downward triangle, and vertical dashed "now" line.
class _TimelineRulerPainter extends CustomPainter {
  const _TimelineRulerPainter(
      {required this.nowX, required this.labels, this.fontFamily});
  final double nowX;
  final List<(double, String)> labels;
  final String? fontFamily;

  @override
  void paint(Canvas canvas, Size size) {
    final tickPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.34)
      ..strokeWidth = 1.0;

    const tickCount = 13;
    for (var i = 0; i < tickCount; i++) {
      final x = 18.0 + (size.width - 36.0) * (i / (tickCount - 1));
      canvas.drawLine(Offset(x, 12), Offset(x, 17), tickPaint);
    }

    // Hour labels
    for (final (frac, text) in labels) {
      final tp = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            fontFamily: fontFamily,
            color: Colors.white.withValues(alpha: 0.72),
            fontSize: 12,
            fontWeight: FontWeight.w300,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(size.width * frac - tp.width / 2, 24));
    }

    // Crisp white downward triangle at nowX
    final tri = Path()
      ..moveTo(nowX - 4.5, 12)
      ..lineTo(nowX + 4.5, 12)
      ..lineTo(nowX, 20)
      ..close();
    canvas.drawPath(tri, Paint()..color = Colors.white);

    // Vertical dashed white line from triangle down to bottom of timeline
    final dashPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.86)
      ..strokeWidth = 1.35
      ..strokeCap = StrokeCap.round;
    var y = 24.0;
    while (y < size.height - 2) {
      final nextY = math.min(y + 3.5, size.height - 2);
      canvas.drawLine(Offset(nowX, y), Offset(nowX, nextY), dashPaint);
      y += 8.5;
    }
  }

  @override
  bool shouldRepaint(_TimelineRulerPainter old) => old.nowX != nowX;
}

/// Subtle 45-degree diagonal hatch stripes inside the scheduled pill (slide #2).
class _DiagonalHatchPainter extends CustomPainter {
  const _DiagonalHatchPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = Colors.white.withValues(alpha: 0.085)
      ..strokeWidth = 4.0;
    for (var x = -size.height; x < size.width + size.height; x += 11) {
      canvas.drawLine(Offset(x, size.height), Offset(x + size.height, 0), p);
    }
  }

  @override
  bool shouldRepaint(_DiagonalHatchPainter old) => false;
}

class _RoutinePickerSheet extends StatelessWidget {
  const _RoutinePickerSheet({
    required this.routines,
    required this.selectedId,
    required this.onSelect,
    required this.onDelete,
    required this.onCreate,
    required this.onSounds,
    required this.onStore,
  });
  final List<Routine> routines;
  final String? selectedId;
  final ValueChanged<Routine> onSelect;
  final ValueChanged<Routine> onDelete;
  final VoidCallback onCreate;
  final VoidCallback onSounds;
  final VoidCallback onStore;

  Widget _row(IconData icon, String title, String sub, VoidCallback onTap,
          {Widget? trailing}) =>
      InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration:
                    const BoxDecoration(color: _soft, shape: BoxShape.circle),
                child: IconlyIcon(icon, size: 19, color: _ink),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: _ink,
                            fontSize: 15,
                            fontWeight: FontWeight.w600)),
                    Text(sub,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: _muted, fontSize: 12.5)),
                  ],
                ),
              ),
              if (trailing != null) trailing,
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Container(
          margin: const EdgeInsets.fromLTRB(10, 0, 10, 10),
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.8),
          decoration: BoxDecoration(
              color: Colors.white, borderRadius: BorderRadius.circular(30)),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                        color: const Color(0xFFDADAE0),
                        borderRadius: BorderRadius.circular(2)),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(8, 14, 8, 6),
                  child: Text('Your routines',
                      style: TextStyle(
                          color: _ink,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3)),
                ),
                for (final r in routines)
                  _row(
                    r.id == selectedId
                        ? Icons.check_rounded
                        : Icons.event_repeat_rounded,
                    r.name,
                    '${r.items.length} word${r.items.length == 1 ? '' : 's'} · ${r.timeLabel} · ${r.daysLabel}',
                    () => onSelect(r),
                    trailing: IconButton(
                      key: ValueKey('routine-delete-${r.id}'),
                      tooltip: 'Delete ${r.name}',
                      onPressed: () => onDelete(r),
                      icon: const IconlyIcon(Icons.delete_outline_rounded,
                          color: _muted, size: 21),
                    ),
                  ),
                const Divider(height: 18, color: Color(0x14000000)),
                _row(
                    Icons.add_rounded,
                    'Create a routine',
                    'Pick words, set the order, the time and the days',
                    onCreate),
                _row(Icons.graphic_eq_rounded, 'Sound Library',
                    'Listen to your words before you add them', onSounds),
                _row(Icons.shopping_bag_outlined, 'Get more words',
                    'Grow your library in the Store', onStore),
              ],
            ),
          ),
        ),
      );
}

Future<bool?> confirmDeleteRoutine(BuildContext context, Routine r) =>
    showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 28, sigmaY: 28),
              child: Container(
                padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
                decoration: BoxDecoration(
                  color: const Color(0xEFFFFFFF),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: const Color(0x59FFFFFF)),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withValues(alpha: 0.25),
                        blurRadius: 24,
                        offset: const Offset(0, 8)),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Delete ${r.name}?',
                        style: const TextStyle(
                            color: _edInk,
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3)),
                    const SizedBox(height: 6),
                    const Text(
                        'Its words stay in your library. Only this routine and its reminder are removed.',
                        style: TextStyle(
                            color: _edMuted, fontSize: 13.5, height: 1.4)),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                            child: RoutinePill(
                                label: 'Keep',
                                outline: true,
                                onTap: () => Navigator.of(ctx).pop(false))),
                        const SizedBox(width: 10),
                        Expanded(
                            child: RoutinePill(
                                label: 'Delete',
                                onTap: () => Navigator.of(ctx).pop(true))),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

// ─── Editor ─────────────────────────────────────────────────────────────────

class RoutineEditorScreen extends StatefulWidget {
  const RoutineEditorScreen({super.key, this.routine});
  final Routine? routine;

  @override
  State<RoutineEditorScreen> createState() => _RoutineEditorScreenState();
}

class _RoutineEditorScreenState extends State<RoutineEditorScreen> {
  late final TextEditingController _name;
  late List<RoutineItem> _items;
  late int _minute;
  late Set<int> _days;
  late bool _reminder;
  var _saving = false;
  var _libraryOpen = false;
  final _librarySearch = TextEditingController();

  static const _minuteSteps = [1, 2, 3, 5, 7, 10, 15, 20, 30];

  bool get _editing => widget.routine != null;

  @override
  void initState() {
    super.initState();
    final r = widget.routine;
    _name = TextEditingController(text: r?.name ?? '');
    _items = [...?r?.items];
    _minute = r?.minuteOfDay ?? 7 * 60;
    _days = Set.of(r?.days ?? const {1, 2, 3, 4, 5, 6, 7});
    _reminder = r?.reminder ?? false;
    unawaited(ContentStore.instance.start());
    ContentStore.instance.addListener(_changed);
    Entitlements.instance.addListener(_changed);
  }

  @override
  void dispose() {
    ContentStore.instance.removeListener(_changed);
    Entitlements.instance.removeListener(_changed);
    _name.dispose();
    _librarySearch.dispose();
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  bool _has(Word w) => _items.any((i) => i.wordKey == w.key);

  void _toggle(Word w) {
    AppHaptics.selection();
    setState(() {
      if (_has(w)) {
        _items.removeWhere((i) => i.wordKey == w.key);
      } else {
        _items.add(RoutineItem(wordKey: w.key, word: w.word));
      }
    });
  }

  void _step(int index, int dir) {
    final cur = _items[index].minutes;
    var pos = _minuteSteps.indexWhere((m) => m >= cur);
    if (pos < 0) pos = _minuteSteps.length - 1;
    if (_minuteSteps[pos] != cur && dir < 0) pos++;
    final next = _minuteSteps[(pos + dir).clamp(0, _minuteSteps.length - 1)];
    AppHaptics.selection();
    setState(() => _items[index] = _items[index].copyWith(minutes: next));
  }

  Future<void> _pickTime() async {
    final picked = await openRoutineTimePage(context, _minute);
    if (picked != null && mounted) setState(() => _minute = picked);
  }

  void _say(String msg) => ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating));

  Future<void> _save() async {
    if (_saving) return;
    if (_items.isEmpty) {
      _say('Add at least one word to your routine.');
      return;
    }
    if (_reminder && _days.isEmpty) {
      _say('Pick the days for your reminder.');
      return;
    }
    setState(() => _saving = true);
    final name = _name.text.trim().isEmpty ? 'My routine' : _name.text.trim();
    final r = (widget.routine ??
            Routine(id: RoutineStore.newId(), name: name, items: const []))
        .copyWith(
      name: name,
      items: List.of(_items),
      minuteOfDay: _minute,
      days: Set.of(_days),
      reminder: _reminder,
    );
    await RoutineStore.instance.save(r);
    if (!mounted) return;
    AppHaptics.medium();
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(_editing ? '$name saved' : '$name created'),
        behavior: SnackBarBehavior.floating,
      ));
  }

  Future<void> _delete() async {
    final r = widget.routine;
    if (r == null) return;
    final ok = await confirmDeleteRoutine(context, r);
    if (ok != true) return;
    await RoutineStore.instance.delete(r.id);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    final pool = routineWords();
    final q = _librarySearch.text.trim().toLowerCase();
    final filtered = [
      for (final w in pool)
        if (q.isEmpty || w.word.toLowerCase().contains(q)) w,
    ];
    final shown = _libraryOpen
        ? filtered
        : (q.isEmpty ? _dailyTen(pool) : filtered.take(10).toList());
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: _edCanvas,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: _edCanvas,
        body: Stack(
          fit: StackFit.expand,
          children: [
            if (groveOn) ...[
              const ColoredBox(color: Color(0xFFF7F6F2)),
              const Positioned.fill(child: SculptTreeBackdrop()),
              const Positioned.fill(child: GroveCornerFoliage()),
            ] else
              const _EditorAtmosphere(),
            SafeArea(
              bottom: false,
              child: Column(
                children: [
                  _EditorTopBar(
                    title: _editing ? 'Edit routine' : 'New routine',
                    onDelete: _editing ? _delete : null,
                    onSave: _save,
                  ),
                  Expanded(
                    child: ListView(
                      key: const ValueKey('routine-editor-list'),
                      padding: EdgeInsets.fromLTRB(20, 8, 20, 32 + bottom),
                      children: [
                        _WhitePillField(
                          child: TextField(
                            key: const ValueKey('routine-name'),
                            controller: _name,
                            maxLength: 40,
                            textCapitalization: TextCapitalization.words,
                            cursorColor: _edOnWhite,
                            style: const TextStyle(
                                color: Color(0xFF14201C),
                                fontSize: 16,
                                fontWeight: FontWeight.w600),
                            decoration: const InputDecoration(
                              border: InputBorder.none,
                              counterText: '',
                              hintText: 'Name your routine, e.g. Morning calm',
                              hintStyle: TextStyle(
                                  color: Color(0xFF8A9490),
                                  fontWeight: FontWeight.w500),
                            ),
                          ),
                        ),
                        const _Heading('Words in order'),
                        _items.isEmpty
                            ? _EditorCard(
                                child: Padding(
                                padding: EdgeInsets.symmetric(
                                    vertical: 12, horizontal: 4),
                                child: Text(
                                    'Tap words in your library below to add them. Drag to change the order.',
                                    style: TextStyle(
                                        color: groveOn ? const Color(0xFFEBE5B9) : _edMuted,
                                        fontSize: 14,
                                        height: 1.45)),
                              ))
                            : ReorderableListView.builder(
                                key: const ValueKey('routine-order'),
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                buildDefaultDragHandles: false,
                                itemCount: _items.length,
                                proxyDecorator: (child, _, __) => Material(
                                  color: Colors.transparent,
                                  elevation: 8,
                                  shadowColor:
                                      Colors.black.withValues(alpha: 0.35),
                                  borderRadius: BorderRadius.circular(18),
                                  child: child,
                                ),
                                onReorderItem: (from, to) {
                                  AppHaptics.selection();
                                  setState(() {
                                    final it = _items.removeAt(from);
                                    _items.insert(to, it);
                                  });
                                },
                                itemBuilder: (_, i) => _OrderRow(
                                  key: ValueKey('item-${_items[i].wordKey}'),
                                  index: i,
                                  item: _items[i],
                                  last: i == _items.length - 1,
                                  onLess: () => _step(i, -1),
                                  onMore: () => _step(i, 1),
                                  onRemove: () =>
                                      setState(() => _items.removeAt(i)),
                                ),
                              ),
                        const _Heading('When'),
                        _EditorCard(
                          glow: true,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(18),
                                  onTap: _pickTime,
                                  child: Padding(
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 4),
                                    child: RoutineActionRow(
                                      mark:
                                          '<circle cx="12" cy="12" r="8"/><path d="M12 8v4l2.6 1.8"/>',
                                      title: Routine.formatMinute(_minute),
                                      sub: 'Time of day',
                                    ),
                                  ),
                                ),
                              ),
                              Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(0, 14, 0, 14),
                                child: Row(
                                  children: [
                                    for (var d = 1; d <= 7; d++) ...[
                                      if (d > 1) const SizedBox(width: 6),
                                      Expanded(
                                        child: RoutineChip(
                                          label: Routine.dayShort[d - 1],
                                          selected: _days.contains(d),
                                          compact: true,
                                          onTap: () => setState(() =>
                                              _days.contains(d)
                                                  ? _days.remove(d)
                                                  : _days.add(d)),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              _ReminderBanner(
                                child: Row(
                                  children: [
                                    const RoutineIconBox(mark: NwsbMarks.bell),
                                    const SizedBox(width: 12),
                                    const Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text('Reminder',
                                              style: TextStyle(
                                                  color: _edInk,
                                                  fontSize: 14.5,
                                                  fontWeight: FontWeight.w700)),
                                          SizedBox(height: 2),
                                          Text(
                                              'A notification at this time on these days',
                                              style: TextStyle(
                                                  color: _edMuted,
                                                  fontSize: 12,
                                                  height: 1.35)),
                                        ],
                                      ),
                                    ),
                                    Switch.adaptive(
                                      key: const ValueKey('routine-reminder'),
                                      value: _reminder,
                                      activeThumbColor: Colors.white,
                                      activeTrackColor: const Color(0xFF1C1C1E),
                                      inactiveThumbColor: Colors.white,
                                      inactiveTrackColor: const Color(0x33000000),
                                      trackOutlineColor:
                                          const WidgetStatePropertyAll(
                                              Colors.transparent),
                                      onChanged: (v) =>
                                          setState(() => _reminder = v),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(4, 24, 4, 12),
                          child: Row(
                            children: [
                              groveOn
                                  ? const GroveOrbReplacement(size: 32, slot: 1)
                                  : const MarkOrb(
                                      mark: NwsbMarks.word, seed: 'library', size: 32),
                              const SizedBox(width: 10),
                              const Text('Your library',
                                  style: TextStyle(
                                      color: _edInk,
                                      fontSize: 22,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: -0.5)),
                            ],
                          ),
                        ),
                        _WhitePillField(
                          child: TextField(
                            key: const ValueKey('routine-library-search'),
                            controller: _librarySearch,
                            onChanged: (_) => setState(() => _libraryOpen = false),
                            cursorColor: _edOnWhite,
                            style: const TextStyle(
                                color: Color(0xFF14201C),
                                fontSize: 15,
                                fontWeight: FontWeight.w600),
                            decoration: const InputDecoration(
                              border: InputBorder.none,
                              hintText: 'Search words',
                              hintStyle: TextStyle(
                                  color: Color(0xFF8A9490),
                                  fontWeight: FontWeight.w500),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        pool.isEmpty
                            ? _EditorCard(
                                child: pool.isEmpty
                                    ? Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Padding(
                                            padding: EdgeInsets.fromLTRB(
                                                4, 4, 4, 14),
                                            child: Text(
                                                'There are no words in your library yet. Get words in the Store and they appear here.',
                                                style: TextStyle(
                                                    color: _edMuted,
                                                    fontSize: 14,
                                                    height: 1.45)),
                                          ),
                                          RoutinePill(
                                            label: 'Open the Store',
                                            outline: true,
                                            onTap: () => Navigator.of(context)
                                                .push(MaterialPageRoute<void>(
                                                    builder: (_) =>
                                                        const WordAtelierScreen())),
                                          ),
                                        ],
                                      )
                                    : Wrap(
                                        spacing: 8,
                                        runSpacing: 8,
                                        children: [
                                          for (final w in pool)
                                            RoutineChip(
                                              key: ValueKey('pick-${w.key}'),
                                              label: w.word,
                                              selected: _has(w),
                                              onTap: () => _toggle(w),
                                            ),
                                        ],
                                      ),
                              )
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (shown.isEmpty)
                                    const Padding(
                                      padding: EdgeInsets.fromLTRB(4, 4, 4, 8),
                                      child: Text('No words match that search.',
                                          style: TextStyle(
                                              color: _edMuted,
                                              fontSize: 14,
                                              height: 1.45)),
                                    )
                                  else
                                    GridView.builder(
                                      shrinkWrap: true,
                                      physics: const NeverScrollableScrollPhysics(),
                                      itemCount: shown.length,
                                      gridDelegate:
                                          const SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: 2,
                                        mainAxisSpacing: 12,
                                        crossAxisSpacing: 12,
                                        childAspectRatio: 0.82,
                                      ),
                                      itemBuilder: (_, i) {
                                        final w = shown[i];
                                        return _GlassWordTile(
                                          key: ValueKey('pick-${w.key}'),
                                          word: w.word,
                                          index: i,
                                          selected: _has(w),
                                          onTap: () => _toggle(w),
                                        );
                                      },
                                    ),
                                  if (filtered.length > 10) ...[
                                    const SizedBox(height: 12),
                                    RoutinePill(
                                      key: const ValueKey('routine-library-expand'),
                                      label: _libraryOpen
                                          ? 'Show less'
                                          : 'Show all ${filtered.length}',
                                      outline: true,
                                      onTap: () => setState(
                                          () => _libraryOpen = !_libraryOpen),
                                    ),
                                  ],
                                ],
                              ),
                        const SizedBox(height: 22),
                        RoutinePill(
                          key: const ValueKey('routine-save'),
                          label: _editing ? 'Save changes' : 'Save routine',
                          big: true,
                          onTap: _save,
                        ),
                        if (_editing) ...[
                          const SizedBox(height: 10),
                          RoutinePill(
                              label: 'Delete routine',
                              outline: true,
                              big: true,
                              onTap: _delete),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrderRow extends StatelessWidget {
  const _OrderRow({
    super.key,
    required this.index,
    required this.item,
    required this.onLess,
    required this.onMore,
    required this.onRemove,
    this.last = false,
  });
  final int index;
  final RoutineItem item;
  final VoidCallback onLess;
  final VoidCallback onMore;
  final VoidCallback onRemove;
  final bool last;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(bottom: last ? 0 : 8),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0xF2FFFFFF),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0x66FFFFFF)),
            boxShadow: [
              BoxShadow(
                  color: const Color(0x14000000),
                  blurRadius: 18,
                  offset: const Offset(0, 8)),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 9, 8, 9),
            child: Row(
              children: [
                ReorderableDragStartListener(
                  index: index,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                    child: IconlyIcon(Icons.drag_indicator_rounded,
                        color: Color(0xFF8A8A93), size: 20),
                  ),
                ),
                SizedBox(
                  width: 18,
                  child: Text('${index + 1}',
                      style: const TextStyle(
                          color: _edMuted,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700)),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(item.word,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: _edInk,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.2)),
                ),
                RoutineRoundButton(
                    icon: Icons.remove_rounded, size: 30, onTap: onLess),
                SizedBox(
                  width: 48,
                  child: Text('${item.minutes} min',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: _edInk,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700)),
                ),
                RoutineRoundButton(
                    icon: Icons.add_rounded, size: 30, onTap: onMore),
                const SizedBox(width: 6),
                Semantics(
                  button: true,
                  label: 'Remove ${item.word}',
                  child: RoutineRoundButton(
                      icon: Icons.close_rounded,
                      size: 30,
                      subtle: true,
                      onTap: onRemove),
                ),
              ],
            ),
          ),
        ),
      );
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 24, 4, 12),
        child: Text(text,
            style: const TextStyle(
                color: _edInk,
                fontSize: 22,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.5)),
      );
}

// ─── Editor atmospheric liquid-glass pieces ─────────────────────────────────

const _edCanvas = Color(0xFFE7EEF6);
const _edInk = Color(0xFF1C1C1E);
const _edMuted = Color(0xFF6E6E76);
const _edSoft = Color(0xB3FFFFFF);
const _edOnWhite = Color(0xFF1C1C1E);

List<BoxShadow> get _edCardShadow => [
      BoxShadow(
          color: const Color(0x14000000),
          blurRadius: 28,
          offset: const Offset(0, 12)),
    ];

/// Soft pastel wash from the reference: cream and blush into lavender,
/// sky and mint, so every glass control sits on light colour.
class _EditorAtmosphere extends StatelessWidget {
  const _EditorAtmosphere();

  @override
  Widget build(BuildContext context) => const Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0.0, 0.28, 0.55, 0.78, 1.0],
                colors: [
                  Color(0xFFF6E7DC),
                  Color(0xFFF3D6DE),
                  Color(0xFFE4D4F2),
                  Color(0xFFD5E4F6),
                  Color(0xFFD7EBDF),
                ],
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(-0.8, -0.9),
                radius: 0.9,
                colors: [Color(0xCCFFF6EE), Color(0x00FFF6EE)],
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0.9, -0.2),
                radius: 0.75,
                colors: [Color(0x99F7C9D4), Color(0x00F7C9D4)],
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(-0.6, 0.45),
                radius: 0.8,
                colors: [Color(0x66E7D4FA), Color(0x00E7D4FA)],
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0.8, 0.85),
                radius: 0.85,
                colors: [Color(0x88C9E4F8), Color(0x00C9E4F8)],
              ),
            ),
          ),
        ],
      );
}

/// Luminous 1px specular rim: bright at the top, softer at the bottom.
class _GlassRimPainter extends CustomPainter {
  const _GlassRimPainter(
      {required this.radius,
      this.top = 0.42,
      this.bottom = 0.14,
      this.circle = false});
  final double radius;
  final double top;
  final double bottom;
  final bool circle;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white.withValues(alpha: top),
          Colors.white.withValues(alpha: bottom)
        ],
      ).createShader(rect);
    if (circle) {
      canvas.drawCircle(rect.center, size.shortestSide / 2 - 0.5, paint);
    } else {
      canvas.drawRRect(
          RRect.fromRectAndRadius(rect.deflate(0.5), Radius.circular(radius)),
          paint);
    }
  }

  @override
  bool shouldRepaint(covariant _GlassRimPainter old) =>
      old.radius != radius ||
      old.top != top ||
      old.bottom != bottom ||
      old.circle != circle;
}

/// Real translucent frosted liquid-glass card.
class _EditorCard extends StatelessWidget {
  const _EditorCard({
    required this.child,
    this.radius = 28,
    this.padding = const EdgeInsets.all(14),
    this.glow = false,
  });
  final Widget child;
  final double radius;
  final EdgeInsets padding;

  /// Luminous 3D liquid glass with a bright inner-bevel aura (Daily Goal feel).
  final bool glow;

  @override
  Widget build(BuildContext context) {
    final br = BorderRadius.circular(radius);
    final card = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: br,
        boxShadow: _edCardShadow,
      ),
      child: ClipRRect(
        borderRadius: br,
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: CustomPaint(
            foregroundPainter:
                _GlassRimPainter(radius: radius, top: 0.95, bottom: 0.35),
            child: Container(
              padding: padding,
              decoration: BoxDecoration(
                borderRadius: br,
                color: groveOn
                    ? const Color(0xFF5F8D6A)
                    : (glow ? const Color(0xF5FFFFFF) : const Color(0xC7FFFFFF)),
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
    if (!groveOn) return card;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        card,
        const Positioned(
          left: -18,
          bottom: -16,
          child: IgnorePointer(child: GrovePlant(asset: kGroveBush, size: 58)),
        ),
        const Positioned(
          right: -16,
          top: -14,
          child: IgnorePointer(child: GrovePlant(asset: kGroveJade, size: 46)),
        ),
      ],
    );
  }
}

/// Pure solid white pill input, like My Notes' "What would you like to record?".
class _WhitePillField extends StatelessWidget {
  const _WhitePillField({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(22, 6, 18, 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(999),
          boxShadow: [
            BoxShadow(
                color: const Color(0x12000000),
                blurRadius: 18,
                offset: const Offset(0, 8)),
          ],
        ),
        child: child,
      );
}

/// Soft frosted reminder row inside the When card.
class _ReminderBanner extends StatelessWidget {
  const _ReminderBanner({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 6, 8),
        decoration: BoxDecoration(
          color: const Color(0xE6FFFFFF),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0x66FFFFFF)),
          boxShadow: [
            BoxShadow(
                color: const Color(0x10000000),
                blurRadius: 16,
                offset: const Offset(0, 6)),
          ],
        ),
        child: child,
      );
}

/// Vibrant blurred-photo word chip for the library, echoing the Store cards.
class _GlassWordTile extends StatelessWidget {
  const _GlassWordTile({
    super.key,
    required this.word,
    required this.index,
    required this.selected,
    required this.onTap,
  });
  final String word;
  final int index;
  final bool selected;
  final VoidCallback onTap;

  static const _washes = [
    [Color(0x66FFFFFF), Color(0xB3FF8AAB)],
    [Color(0xE6FF4E7A), Color(0xF2FF2F62)],
    [Color(0x80FFFFFF), Color(0xC2FF7A9C)],
    [Color(0xE6FF6B93), Color(0xF2E4346C)],
    [Color(0x70FFE4EC), Color(0xC2FF5C86)],
  ];

  @override
  Widget build(BuildContext context) {
    final wash = groveOn
        ? const [Color(0xFF5F8D6A), Color(0xFF3E684C)]
        : _washes[index % _washes.length];
    final tile = Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: onTap,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: wash,
                ),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: Colors.white.withValues(alpha: 0.45)),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            word,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              height: 1.15,
                              shadows: [Shadow(color: Color(0x33000000), blurRadius: 8)],
                            ),
                          ),
                        ),
                        Container(
                          width: 28,
                          height: 28,
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            selected ? Icons.check_rounded : Icons.add_rounded,
                            size: 16,
                            color: const Color(0xFF2A2A2E),
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Center(
                      child: index.isEven
                          ? (groveOn
                              ? GroveOrbReplacement(seedSlot: word, size: 54)
                              : MarkOrb(mark: NwsbMarks.word, seed: word, size: 54))
                          : const _TileRings(),
                    ),
                    const Spacer(),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        children: [
                          Text(
                            selected ? 'In routine' : 'Add word',
                            style: const TextStyle(
                              color: Color(0xFF1C1C1E),
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            selected ? 'Tap to remove' : '1 word',
                            style: const TextStyle(
                              color: Color(0xFF8A8A90),
                              fontSize: 10.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    if (!groveOn) return tile;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        tile,
        Positioned(
          left: -10,
          bottom: 36,
          child: IgnorePointer(
            child: GrovePlant(asset: sculptPlantAt(index), size: 54),
          ),
        ),
      ],
    );
  }
}

class _TileRings extends StatelessWidget {
  const _TileRings();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 64,
      height: 64,
      child: Stack(
        alignment: Alignment.center,
        children: [
          for (final s in [64.0, 44.0, 26.0])
            Container(
              width: s,
              height: s,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white.withValues(alpha: 0.85), width: 1.4),
              ),
            ),
          Container(
            width: 10,
            height: 10,
            decoration: const BoxDecoration(color: Color(0xFFFFD15C), shape: BoxShape.circle),
          ),
        ],
      ),
    );
  }
}

class _PhotoWordChip extends StatelessWidget {
  const _PhotoWordChip({
    super.key,
    required this.label,
    required this.mood,
    required this.selected,
    required this.onTap,
  });
  final String label;
  // Word index, kept so each chip stays tied to its library word.
  // ignore: unused_field
  final int mood;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: selected,
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            decoration: BoxDecoration(
              color: selected ? Colors.white : const Color(0xB8FFFFFF),
              borderRadius: BorderRadius.circular(999),
              boxShadow: [
                BoxShadow(
                  color: const Color(0x14000000),
                  blurRadius: selected ? 16 : 10,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 11, 16, 11),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  groveOn
                      ? GroveOrbReplacement(seedSlot: label, size: 22)
                      : MarkOrb(mark: NwsbMarks.word, seed: label, size: 22),
                  const SizedBox(width: 8),
                  if (selected) ...[
                    const Icon(Icons.check_rounded,
                        size: 16, color: _edInk),
                    const SizedBox(width: 6),
                  ],
                  Text(
                    label,
                    style: const TextStyle(
                      color: _edInk,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}

class _EditorCircleButton extends StatelessWidget {
  const _EditorCircleButton(
      {super.key,
      required this.icon,
      required this.tooltip,
      required this.onTap,
      this.orb = 'assets/player_entry/orb_clarity.png'});
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final String orb;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: tooltip,
        child: Tooltip(
          message: tooltip,
          child: Container(
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                    color: Color(0x24000000),
                    blurRadius: 16,
                    offset: Offset(0, 6)),
              ],
            ),
            child: ClipOval(
              child: Material(
                color: Colors.transparent,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onTap,
                  child: SizedBox(
                    width: 44,
                    height: 44,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (groveOn)
                          const GroveGlassDisc(size: 44)
                        else
                          Image.asset(orb, fit: BoxFit.cover),
                        Center(
                          child: IconlyIcon(icon, size: 20, color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

class _EditorTopBar extends StatelessWidget {
  const _EditorTopBar(
      {required this.title, required this.onSave, this.onDelete});
  final String title;
  final VoidCallback onSave;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _EditorCircleButton(
                  icon: Icons.chevron_left_rounded,
                  tooltip: 'Back',
                  orb: 'assets/player_entry/orb_calm.png',
                  onTap: () => Navigator.of(context).maybePop(),
                ),
                const Spacer(),
                if (onDelete != null) ...[
                  _EditorCircleButton(
                    key: const ValueKey('routine-editor-delete'),
                    icon: Icons.delete_outline_rounded,
                    tooltip: 'Delete routine',
                    orb: 'assets/player_entry/orb_evening.png',
                    onTap: onDelete!,
                  ),
                  const SizedBox(width: 8),
                ],
                DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black.withValues(alpha: 0.18),
                          blurRadius: 16,
                          offset: const Offset(0, 6)),
                    ],
                  ),
                  child: Material(
                    color: Colors.white,
                    shape: const StadiumBorder(),
                    child: InkWell(
                      customBorder: const StadiumBorder(),
                      onTap: () {
                        AppHaptics.selection();
                        onSave();
                      },
                      child: const SizedBox(
                        height: 40,
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 18),
                          child: Center(
                            child: Text('Save',
                                style: TextStyle(
                                    color: _edOnWhite,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700)),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text(title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: _edInk,
                    fontSize: 40,
                    fontWeight: FontWeight.w300,
                    letterSpacing: -0.8,
                    height: 1.05)),
            const SizedBox(height: 6),
          ],
        ),
      );
}

// ─── Shared pieces ──────────────────────────────────────────────────────────

class RoutinePageHeader extends StatelessWidget {
  const RoutinePageHeader({super.key, required this.title, this.trailing});
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 16, 8),
        child: Row(
          children: [
            Semantics(
              button: true,
              label: 'Back',
              child: Material(
                color: Colors.white,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => Navigator.of(context).maybePop(),
                  child: const SizedBox(
                    width: 44,
                    height: 44,
                    child: Center(
                      child: NwsbIcon('<path d="M15 6l-6 6 6 6"/>',
                          size: 18, color: Color(0xFF0A0A12), strokeWidth: 1.8),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(title,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3)),
            ),
            if (trailing != null) trailing!,
          ],
        ),
      );
}

class RoutineIconBox extends StatelessWidget {
  const RoutineIconBox({super.key, required this.mark});
  final String mark;
  @override
  Widget build(BuildContext context) => Container(
        width: 40,
        height: 40,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(color: Color(0x24000000), blurRadius: 10, offset: Offset(0, 4)),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (groveOn)
              const GroveGlassDisc(size: 40)
            else
              Image.asset('assets/player_entry/orb_evening.png', fit: BoxFit.cover),
            Center(child: NwsbIcon(mark, size: 16, color: Colors.white)),
          ],
        ),
      );
}

class RoutineActionRow extends StatelessWidget {
  const RoutineActionRow(
      {super.key, required this.mark, required this.title, required this.sub});
  final String mark;
  final String title;
  final String sub;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(color: Color(0x24000000), blurRadius: 10, offset: Offset(0, 4)),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (groveOn)
                  const GroveGlassDisc(size: 44)
                else
                  Image.asset('assets/player_entry/orb_clarity.png', fit: BoxFit.cover),
                Center(child: NwsbIcon(mark, size: 18, color: Colors.white)),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        color: _edInk,
                        fontSize: 16,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(sub,
                    style: const TextStyle(
                        color: _edMuted, fontSize: 12, height: 1.35)),
              ],
            ),
          ),
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xF2FFFFFF),
              border: Border.all(color: const Color(0x66FFFFFF)),
            ),
            alignment: Alignment.center,
            child: const IconlyIcon(Icons.chevron_right_rounded,
                size: 18, color: _edInk),
          ),
        ],
      );
}

class RoutineChip extends StatelessWidget {
  const RoutineChip(
      {super.key,
      required this.label,
      required this.selected,
      required this.onTap,
      this.compact = false});
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: selected,
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            alignment: compact ? Alignment.center : null,
            padding: EdgeInsets.symmetric(
                horizontal: compact ? 2 : 15, vertical: compact ? 11 : 10),
            decoration: BoxDecoration(
              color: selected ? Colors.white : const Color(0xB8FFFFFF),
              borderRadius: BorderRadius.circular(999),
              boxShadow: [
                BoxShadow(
                    color: const Color(0x14000000),
                    blurRadius: selected ? 14 : 8,
                    offset: const Offset(0, 4)),
              ],
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(label,
                  maxLines: 1,
                  style: const TextStyle(
                    color: _edInk,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  )),
            ),
          ),
        ),
      );
}

class RoutinePill extends StatelessWidget {
  const RoutinePill(
      {super.key,
      required this.label,
      required this.onTap,
      this.outline = false,
      this.icon,
      this.big = false});
  final String label;
  final VoidCallback onTap;
  final bool outline;
  final IconData? icon;
  final bool big;

  @override
  Widget build(BuildContext context) {
    final fg = _edInk;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        boxShadow: const [
          BoxShadow(
              color: Color(0x14000000),
              blurRadius: 16,
              offset: Offset(0, 6)),
        ],
      ),
      child: Material(
        color: outline ? const Color(0xB8FFFFFF) : Colors.white,
        shape: StadiumBorder(
            side: BorderSide(
                color: outline ? const Color(0x66FFFFFF) : Colors.white)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: () {
            AppHaptics.selection();
            onTap();
          },
          child: SizedBox(
            height: big ? 54 : 42,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  IconlyIcon(icon, size: 20, color: fg),
                  const SizedBox(width: 4)
                ],
                Flexible(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: fg,
                            fontSize: big ? 15.5 : 13.5,
                            fontWeight: FontWeight.w700)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class RoutineRoundButton extends StatelessWidget {
  const RoutineRoundButton(
      {super.key,
      required this.icon,
      required this.onTap,
      this.size = 40,
      this.subtle = false});
  final IconData icon;
  final VoidCallback onTap;
  final double size;
  final bool subtle;

  @override
  Widget build(BuildContext context) => Material(
        color: subtle ? const Color(0xCCFFFFFF) : Colors.white,
        shape: CircleBorder(
            side: BorderSide(
                color: subtle
                    ? const Color(0x33FFFFFF)
                    : const Color(0x66FFFFFF))),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: size,
            height: size,
            child: IconlyIcon(icon, color: _edInk, size: size * .52),
          ),
        ),
      );
}
