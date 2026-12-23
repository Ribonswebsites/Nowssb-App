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

import '../data/app_haptics.dart';
import '../data/content.dart';
import '../data/entitlements.dart';
import '../data/models.dart';
import '../data/practice_progress.dart';
import '../data/word_voice.dart';
import '../features/routine/routine_store.dart';
import '../widgets/black_glass_banner.dart';
import '../widgets/nwsb_icon.dart';
import 'practice_player.dart';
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
      content: Text('The words in this routine are not in your library any more. Edit it to add words.'),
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

// ─── My routine: one routine as a live session card ─────────────────────────
//
// Light page in the shape of the reference session screen: round back
// button, routine title with "Word 1 of N" and a time pill; a segmented word
// bar ("Next …"); a segmented gradient ring with the minutes; the word name;
// a stats pill; and a bottom sheet with a tip pill, two steppers (minutes of
// this word, time of day) and edit / Start / next word.

const _ink = Color(0xFF111114);
const _muted = Color(0xFF8A8A93);
const _soft = Color(0xFFF2F2F5);
const _go = Color(0xFF2FA36B);
const _ringColors = [Color(0xFFF2C94C), Color(0xFFB6DA62), Color(0xFF5ECB7E), Color(0xFF33BFA7)];

String _clock24(int m) => '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';

class _MyRoutineScreenState extends State<MyRoutineScreen> {
  final _store = RoutineStore.instance;
  String? _routineId;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_store.start());
    unawaited(ContentStore.instance.start());
    _store.addListener(_changed);
    ContentStore.instance.addListener(_changed);
    PracticeProgress.instance.addListener(_changed);
  }

  @override
  void dispose() {
    _store.removeListener(_changed);
    ContentStore.instance.removeListener(_changed);
    PracticeProgress.instance.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  Routine? get _routine {
    final list = _store.routines;
    if (list.isEmpty) return null;
    return (_routineId == null ? null : _store.byId(_routineId!)) ?? list.first;
  }

  Future<void> _create() async {
    AppHaptics.selection();
    final before = {for (final r in _store.routines) r.id};
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const RoutineEditorScreen()));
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
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => RoutineEditorScreen(routine: r)));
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
        action: SnackBarAction(label: 'Undo', textColor: Colors.white, onPressed: () => unawaited(_store.save(r))),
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
    unawaited(_store.save(r.copyWith(minuteOfDay: (r.minuteOfDay + d * 15 + 1440) % 1440)));
  }

  Future<void> _pickTime(Routine r) async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: r.minuteOfDay ~/ 60, minute: r.minuteOfDay % 60),
    );
    if (t == null || !mounted) return;
    unawaited(_store.save(r.copyWith(minuteOfDay: t.hour * 60 + t.minute)));
  }

  void _toggleReminder(Routine r) {
    AppHaptics.selection();
    final on = !r.reminder;
    unawaited(_store.save(r.copyWith(reminder: on, days: on && r.days.isEmpty ? const {1, 2, 3, 4, 5, 6, 7} : null)));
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

  void _push(Widget page) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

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

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    final r = _routine;
    final items = r?.items ?? const <RoutineItem>[];
    final idx = items.isEmpty ? 0 : _index.clamp(0, items.length - 1);
    final item = items.isEmpty ? null : items[idx];
    final total = r?.totalMinutes ?? 0;
    var through = 0;
    for (var i = 0; i <= idx && i < items.length; i++) {
      through += items[i].minutes;
    }
    final progress = total == 0 ? 0.0 : through / total;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: const Color(0xFFF4F5F7),
        // The control sheet is the bottom bar, so snack bars float above it
        // and never cover Start; the page runs on under its round corners.
        extendBody: true,
        bottomNavigationBar: r == null
            ? _ControlSheet(
                bottom: bottom,
                children: [
                  _TipPill(
                    text: 'Your words, in your order, at your time.',
                    action: 'Store',
                    onAction: () => _push(const WordAtelierScreen()),
                  ),
                  const SizedBox(height: 16),
                  _ActionRow(
                    leftIcon: Icons.graphic_eq_rounded,
                    leftLabel: 'Sound Library',
                    onLeft: () => _push(const SoundLibraryScreen()),
                    mainKey: const ValueKey('routine-create'),
                    mainIcon: Icons.add_rounded,
                    mainLabel: 'Create your routine',
                    onMain: _create,
                    rightIcon: Icons.shopping_bag_outlined,
                    rightLabel: 'Get more words',
                    onRight: () => _push(const WordAtelierScreen()),
                  ),
                ],
              )
            : _ControlSheet(
                bottom: bottom,
                children: [
                  _TipPill(
                    key: const ValueKey('routine-reminder-tip'),
                    text: r.reminder
                        ? 'Reminder on · ${r.timeLabel}'
                        : 'Practise at ${r.timeLabel}?',
                    action: r.reminder ? 'Turn off' : 'Remind me',
                    onAction: () => _toggleReminder(r),
                  ),
                  const SizedBox(height: 15),
                  Row(
                    children: [
                      Expanded(
                        child: _Stepper(
                          key: const ValueKey('routine-minutes'),
                          value: '${item?.minutes ?? 0}',
                          label: 'Minutes',
                          onLess: () => _stepMinutes(r, idx, -1),
                          onMore: () => _stepMinutes(r, idx, 1),
                        ),
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: _Stepper(
                          key: const ValueKey('routine-time-step'),
                          value: r.timeLabel.split(' ').first,
                          unit: r.timeLabel.split(' ').last,
                          label: 'Time',
                          onLess: () => _stepTime(r, -1),
                          onMore: () => _stepTime(r, 1),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _ActionRow(
                    leftKey: const ValueKey('routine-edit'),
                    leftIcon: Icons.edit_outlined,
                    leftLabel: 'Edit routine',
                    onLeft: () => _edit(r),
                    mainKey: const ValueKey('routine-start'),
                    mainIcon: Icons.check_rounded,
                    mainLabel: 'Start routine',
                    onMain: () => startRoutine(context, r),
                    rightKey: const ValueKey('routine-next'),
                    rightIcon: Icons.skip_next_outlined,
                    rightLabel: 'Next word',
                    onRight: items.length < 2 ? null : () => _next(r),
                  ),
                ],
              ),
        body: _AmbientCanvas(
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                _SessionHeader(
                  title: r?.name ?? 'My routine',
                  sub: r == null
                      ? 'No routine yet'
                      : items.isEmpty
                          ? 'No words yet'
                          : 'Word ${idx + 1} of ${items.length}',
                  time: _clock24(r?.minuteOfDay ?? 7 * 60),
                  onTitle: r == null ? null : _openPicker,
                  onTime: r == null ? null : () => _pickTime(r),
                ),
                if (items.isNotEmpty)
                  _WordBar(
                    items: items,
                    index: idx,
                    onSelect: (i) {
                      AppHaptics.selection();
                      setState(() => _index = i);
                    },
                  ),
                Expanded(
                  child: SingleChildScrollView(
                    key: const ValueKey('my-routine-list'),
                    padding: EdgeInsets.fromLTRB(20, 14, 20, 20 + MediaQuery.paddingOf(context).bottom),
                    child: Column(
                      children: [
                        _MinutesRing(
                          progress: progress,
                          segments: total == 0 ? 12 : total,
                          value: item?.minutes ?? 0,
                          total: total,
                          toGo: total - through,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          item?.word ?? (r == null ? 'Create your routine' : 'Add your words'),
                          key: const ValueKey('routine-word'),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: _ink,
                              fontSize: 31,
                              fontWeight: FontWeight.w500,
                              letterSpacing: -0.7,
                              height: 1.15),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          r == null
                              ? 'Pick words, set the order, the time and the days'
                              : '${item == null ? '' : '${item.minutes} min · '}${r.timeLabel} · ${r.daysLabel}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: _muted, fontSize: 14.5, height: 1.35, letterSpacing: 0.1),
                        ),
                        const SizedBox(height: 18),
                        _StatsPill(
                          words: items.length,
                          streak: PracticeProgress.instance.streak,
                          minutes: total,
                        ),
                      ],
                    ),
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

class _SessionHeader extends StatelessWidget {
  const _SessionHeader({required this.title, required this.sub, required this.time, this.onTitle, this.onTime});
  final String title;
  final String sub;
  final String time;
  final VoidCallback? onTitle;
  final VoidCallback? onTime;

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.1,
        child: SizedBox(
          height: 74,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned(
                left: 16,
                child: Semantics(
                  button: true,
                  label: 'Back',
                  child: _Glass(
                    radius: BorderRadius.circular(24),
                    fill: const Color(0xD9FFFFFF),
                    child: _RoundButton(
                      size: 48,
                      color: Colors.transparent,
                      onTap: () => Navigator.of(context).maybePop(),
                      child: const IconlyIcon(Icons.chevron_left_rounded, color: _ink, size: 24),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 104),
                child: Semantics(
                  button: onTitle != null,
                  label: onTitle == null ? null : 'Switch routine',
                  child: GestureDetector(
                    key: const ValueKey('routine-picker'),
                    behavior: HitTestBehavior.opaque,
                    onTap: onTitle,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      color: _ink, fontSize: 19.5, fontWeight: FontWeight.w500, letterSpacing: -0.35)),
                            ),
                            if (onTitle != null) const IconlyIcon(Icons.keyboard_arrow_down_rounded, size: 18, color: _muted),
                          ],
                        ),
                        const SizedBox(height: 1),
                        Text(sub,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: _muted, fontSize: 13.5)),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 16,
                child: Semantics(
                  button: onTime != null,
                  label: 'Routine time $time',
                  child: GestureDetector(
                    key: const ValueKey('routine-time'),
                    onTap: onTime,
                    child: _Glass(
                      radius: BorderRadius.circular(20),
                      fill: const Color(0xD1FFFFFF),
                      height: 40,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const IconlyIcon(Icons.schedule_rounded, size: 15, color: _ink),
                          const SizedBox(width: 6),
                          Text(time,
                              textScaler: TextScaler.noScaling,
                              style: const TextStyle(
                                  color: _ink, fontSize: 14.5, fontWeight: FontWeight.w600, letterSpacing: 0.2)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}

class _WordBar extends StatelessWidget {
  const _WordBar({required this.items, required this.index, required this.onSelect});
  final List<RoutineItem> items;
  final int index;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final next = index + 1 < items.length ? items[index + 1].word : null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 2),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(items[index].word,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: _ink, fontSize: 12, fontWeight: FontWeight.w500)),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Text.rich(
                  TextSpan(children: [
                    TextSpan(text: next == null ? 'Last word' : 'Next ', style: const TextStyle(color: _muted)),
                    if (next != null)
                      TextSpan(text: next, style: const TextStyle(color: _ink, fontWeight: FontWeight.w600)),
                  ]),
                  key: const ValueKey('routine-next-label'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0) const SizedBox(width: 5),
                Expanded(
                  child: GestureDetector(
                    key: ValueKey('routine-seg-$i'),
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onSelect(i),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Container(
                        height: 3,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(1.5),
                          color: i < index ? _ink : (i > index ? const Color(0xFFE2E2E8) : null),
                          gradient: i == index
                              ? const LinearGradient(colors: [
                                  Color(0xFFF08DB5),
                                  Color(0xFFF2C94C),
                                  Color(0xFF5ECB7E),
                                  Color(0xFF33BFA7),
                                  _ink,
                                  _ink,
                                  Color(0xFFE2E2E8),
                                  Color(0xFFE2E2E8),
                                ], stops: [
                                  0,
                                  0.22,
                                  0.4,
                                  0.52,
                                  0.54,
                                  0.66,
                                  0.67,
                                  1
                                ])
                              : null,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _MinutesRing extends StatelessWidget {
  const _MinutesRing(
      {required this.progress, required this.segments, required this.value, required this.total, required this.toGo});
  final double progress;
  final int segments;
  final int value;
  final int total;
  final int toGo;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, c) {
          final size = math.min(c.maxWidth - 40, 238.0);
          final inner = size - 70;
          return SizedBox(
            width: size,
            height: size,
            child: CustomPaint(
              painter: _RingPainter(progress: progress, segments: segments),
              child: Stack(
               alignment: Alignment.center,
               children: [
                // The inner disc is frosted glass over the soft canvas glow.
                ClipOval(
                  child: BackdropFilter(
                    filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                    child: Container(
                      width: inner,
                      height: inner,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0x80FFFFFF), Color(0x40FFFFFF)],
                        ),
                        border: Border.all(color: const Color(0x14000000), width: 1),
                      ),
                    ),
                  ),
                ),
                Padding(
                padding: EdgeInsets.all(size * 0.19),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('MINUTES',
                          style:
                              TextStyle(color: _muted, fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 2.6)),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text('$value',
                              key: const ValueKey('routine-ring-value'),
                              style: const TextStyle(
                                  color: _ink,
                                  fontSize: 98,
                                  fontWeight: FontWeight.w200,
                                  height: 1.02,
                                  letterSpacing: -3)),
                          const SizedBox(width: 3),
                          Text('/$total', style: const TextStyle(color: _muted, fontSize: 21, fontWeight: FontWeight.w300)),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(total == 0 ? 'No words yet' : (toGo == 0 ? 'Last word' : '$toGo to go'),
                          style: const TextStyle(color: _go, fontSize: 13.5, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              ),
               ],
              ),
            ),
          );
        },
      );
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.progress, required this.segments});
  final double progress;
  final int segments;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    // Outer hairline halo.
    canvas.drawCircle(
        c,
        r - 1,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = const Color(0x12000000));
    final ringR = r - 17;
    final rect = Rect.fromCircle(center: c, radius: ringR);
    final n = segments.clamp(8, 24);
    final seg = 2 * math.pi / n;
    final gap = math.min(0.23, seg * 0.4);
    final p = progress.clamp(0.0, 1.0);
    var done = (p * n).round();
    if (p > 0 && done == 0) done = 1;
    final doneSweep = math.max(done * seg, 0.6);
    final shader = SweepGradient(
      endAngle: doneSweep,
      colors: _ringColors,
      transform: const GradientRotation(-math.pi / 2),
    ).createShader(rect);
    // What is left runs from a deeper grey next to the marker to a pale grey.
    final rest = SweepGradient(
      startAngle: done * seg,
      endAngle: 2 * math.pi,
      colors: const [Color(0xFFB3B3BA), Color(0xFFD4D4DA), Color(0xFFE4E4E9)],
      stops: const [0, 0.35, 1],
      transform: const GradientRotation(-math.pi / 2),
    ).createShader(rect);
    for (var i = 0; i < n; i++) {
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8.5
        ..strokeCap = StrokeCap.round
        ..shader = i < done ? shader : rest;
      canvas.drawArc(rect, -math.pi / 2 + i * seg + gap / 2, seg - gap, false, paint);
    }
    if (done > 0 && done < n) {
      final a = -math.pi / 2 + done * seg;
      final dot = c + Offset(math.cos(a), math.sin(a)) * ringR;
      canvas.drawCircle(dot, 6.5, Paint()..color = Colors.white);
      canvas.drawCircle(dot, 5, Paint()..color = _ink);
    }
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) => oldDelegate.progress != progress || oldDelegate.segments != segments;
}

class _StatsPill extends StatelessWidget {
  const _StatsPill({required this.words, required this.streak, required this.minutes});
  final int words;
  final int streak;
  final int minutes;

  @override
  Widget build(BuildContext context) => _Glass(
        radius: BorderRadius.circular(34),
        fill: const Color(0xC7FFFFFF),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
        child: IntrinsicHeight(
          child: Row(
            children: [
              Expanded(
                  child: _Stat(
                      icon: Icons.favorite_border_rounded,
                      tint: const Color(0xFFE0559B),
                      value: '$words',
                      label: words == 1 ? 'word' : 'words')),
              const VerticalDivider(width: 1, thickness: 1, indent: 4, endIndent: 4, color: Color(0x14000000)),
              Expanded(
                  child: _Stat(
                      icon: Icons.local_fire_department_outlined,
                      tint: const Color(0xFFE59A1A),
                      value: '$streak',
                      label: 'day streak')),
              const VerticalDivider(width: 1, thickness: 1, indent: 4, endIndent: 4, color: Color(0x14000000)),
              Expanded(
                  child: _Stat(
                      icon: Icons.timer_outlined,
                      tint: const Color(0xFF3D7BE0),
                      value: '$minutes:00',
                      label: 'routine time')),
            ],
          ),
        ),
      );
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.tint, required this.value, required this.label});
  final IconData icon;
  final Color tint;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconlyIcon(icon, color: tint, size: 22),
              const SizedBox(width: 8),
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(value,
                      style: const TextStyle(
                          color: _ink, fontSize: 18.5, fontWeight: FontWeight.w600, height: 1.1, letterSpacing: -0.2)),
                  const SizedBox(height: 1),
                  Text(label, style: const TextStyle(color: _muted, fontSize: 12)),
                ],
              ),
            ],
          ),
        ),
      );
}

class _ControlSheet extends StatelessWidget {
  const _ControlSheet({required this.bottom, required this.children});
  final double bottom;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => _Glass(
        radius: const BorderRadius.vertical(top: Radius.circular(30)),
        fill: const Color(0xDBFFFFFF),
        shadow: const [BoxShadow(color: Color(0x0A000000), blurRadius: 24, offset: Offset(0, -2))],
        padding: EdgeInsets.fromLTRB(22, 12, 22, math.max(14.0, bottom - 12)),
        child: SizedBox(
          width: double.infinity,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(color: const Color(0xFFD9D9DF), borderRadius: BorderRadius.circular(2)),
              ),
              const SizedBox(height: 17),
              ...children,
            ],
          ),
        ),
      );
}

class _TipPill extends StatelessWidget {
  const _TipPill({super.key, required this.text, required this.action, required this.onAction});
  final String text;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) => _Glass(
        radius: BorderRadius.circular(26),
        fill: Colors.transparent,
        border: null,
        shadow: const [BoxShadow(color: Color(0x08000000), blurRadius: 12, offset: Offset(0, 2))],
        child: Container(
        padding: const EdgeInsets.all(2.2),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          gradient: const LinearGradient(
            colors: [Color(0xE6FBE2D6), Color(0xE6F4D6E2), Color(0xE6C9D4F0), Color(0xFF8FDECB)],
            stops: [0, 0.4, 0.78, 1],
          ),
        ),
        child: Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: const LinearGradient(
              colors: [Color(0xD9FDE6DA), Color(0xD9F8DAE6), Color(0xD9D8D6F1), Color(0xD9B8E4E4)],
              stops: [0, 0.38, 0.75, 1],
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: const BoxDecoration(color: Color(0xF2FFFFFF), shape: BoxShape.circle),
                child: const IconlyIcon(Icons.auto_awesome_outlined, size: 16, color: _ink),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(text,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: _ink, fontSize: 14, fontWeight: FontWeight.w400, height: 1.25)),
              ),
              const SizedBox(width: 8),
              Material(
                color: _ink,
                shape: const StadiumBorder(),
                child: InkWell(
                  customBorder: const StadiumBorder(),
                  onTap: onAction,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
                    child: Text(action,
                        style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500)),
                  ),
                ),
              ),
            ],
          ),
        ),
        ),
      );
}

class _Stepper extends StatelessWidget {
  const _Stepper(
      {super.key, required this.value, this.unit, required this.label, required this.onLess, required this.onMore});
  final String value;
  final String? unit;
  final String label;
  final VoidCallback onLess;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) => _Glass(
        radius: BorderRadius.circular(22),
        fill: const Color(0xB8EFEFF3),
        shadow: const [],
        height: 63,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          children: [
            Semantics(
              button: true,
              label: 'Less $label',
              child: _RoundButton(
                size: 40,
                color: Colors.white,
                onTap: onLess,
                child: const IconlyIcon(Icons.remove_rounded, size: 18, color: _ink),
              ),
            ),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(value,
                            style:
                                const TextStyle(color: _ink, fontSize: 21, fontWeight: FontWeight.w700, height: 1.1)),
                        if (unit != null) ...[
                          const SizedBox(width: 2),
                          Text(unit!, style: const TextStyle(color: _muted, fontSize: 11)),
                        ],
                      ],
                    ),
                    Text(label, style: const TextStyle(color: _muted, fontSize: 12)),
                  ],
                ),
              ),
            ),
            Semantics(
              button: true,
              label: 'More $label',
              child: _RoundButton(
                size: 40,
                color: _ink,
                onTap: onMore,
                child: const IconlyIcon(Icons.add_rounded, size: 18, color: Colors.white),
              ),
            ),
          ],
        ),
      );
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    this.leftKey,
    required this.leftIcon,
    required this.leftLabel,
    required this.onLeft,
    required this.mainKey,
    required this.mainIcon,
    required this.mainLabel,
    required this.onMain,
    this.rightKey,
    required this.rightIcon,
    required this.rightLabel,
    required this.onRight,
  });
  final Key? leftKey;
  final IconData leftIcon;
  final String leftLabel;
  final VoidCallback? onLeft;
  final Key mainKey;
  final IconData mainIcon;
  final String mainLabel;
  final VoidCallback onMain;
  final Key? rightKey;
  final IconData rightIcon;
  final String rightLabel;
  final VoidCallback? onRight;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Semantics(
            button: true,
            label: leftLabel,
            child: _RoundButton(
              key: leftKey,
              size: 54,
              color: const Color(0xD9EFEFF3),
              onTap: onLeft,
              child: IconlyIcon(leftIcon, size: 21, color: _ink),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Material(
              key: mainKey,
              color: _ink,
              shape: const StadiumBorder(),
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: onMain,
                child: SizedBox(
                  height: 54,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconlyIcon(mainIcon, size: 20, color: Colors.white),
                          const SizedBox(width: 10),
                          Text(mainLabel,
                              style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w500)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Semantics(
            button: true,
            label: rightLabel,
            child: Opacity(
              opacity: onRight == null ? 0.4 : 1,
              child: _RoundButton(
                key: rightKey,
                size: 54,
                color: const Color(0xD9EFEFF3),
                onTap: onRight,
                child: IconlyIcon(rightIcon, size: 23, color: _ink),
              ),
            ),
          ),
        ],
      );
}

/// Frosted glass: a soft blur of what is behind, a translucent fill, a crisp
/// white hairline and a light shadow.
class _Glass extends StatelessWidget {
  const _Glass({
    required this.radius,
    required this.child,
    this.fill = const Color(0xC7FFFFFF),
    this.border = const Color(0xE6FFFFFF),
    this.shadow = const [BoxShadow(color: Color(0x0A000000), blurRadius: 16, offset: Offset(0, 2))],
    this.padding,
    this.height,
  });
  final BorderRadius radius;
  final Widget child;
  final Color fill;
  final Color? border;
  final List<BoxShadow> shadow;
  final EdgeInsetsGeometry? padding;
  final double? height;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(borderRadius: radius, boxShadow: shadow),
        child: ClipRRect(
          borderRadius: radius,
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: Container(
              height: height,
              padding: padding,
              decoration: BoxDecoration(
                color: fill,
                borderRadius: radius,
                border: border == null ? null : Border.all(color: border!, width: 1),
              ),
              child: child,
            ),
          ),
        ),
      );
}

/// The page canvas: a pale mist with soft warm, lilac and mint glows behind
/// the ring and the sheet, so the glass surfaces read as frosted glass.
class _AmbientCanvas extends StatelessWidget {
  const _AmbientCanvas({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFF5EBF1), Color(0xFFF6F4F8), Color(0xFFF5F6F8)],
            stops: [0, 0.42, 1],
          ),
        ),
        child: CustomPaint(painter: const _GlowPainter(), child: child),
      );
}

class _GlowPainter extends CustomPainter {
  const _GlowPainter();

  @override
  void paint(Canvas canvas, Size size) {
    void glow(double x, double y, double r, Color color) {
      final c = Offset(size.width * x, size.height * y);
      final rad = size.width * r;
      canvas.drawCircle(
        c,
        rad,
        Paint()
          ..shader = RadialGradient(colors: [color, color.withValues(alpha: 0)])
              .createShader(Rect.fromCircle(center: c, radius: rad)),
      );
    }

    glow(0.92, 0.0, 0.8, const Color(0xB3F6D6E4)); // warm blush, top right
    glow(0.04, 0.1, 0.6, const Color(0x80E7E2F7)); // lilac, top left
    glow(0.12, 0.47, 0.55, const Color(0x59D3F1E6)); // mint, behind the ring
    glow(0.95, 0.5, 0.5, const Color(0x59FBE3D3)); // peach, right of the ring
    glow(0.3, 0.88, 0.75, const Color(0x80DDEFF0)); // mist mint, behind the sheet
    glow(0.9, 0.95, 0.6, const Color(0x73E6E0F6)); // lilac, behind the sheet
  }

  @override
  bool shouldRepaint(_GlowPainter oldDelegate) => false;
}

class _RoundButton extends StatelessWidget {
  const _RoundButton(
      {super.key, required this.size, required this.color, required this.child, this.onTap, this.shadow = false});
  final double size;
  final Color color;
  final Widget child;
  final VoidCallback? onTap;
  final bool shadow;

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: shadow ? const [BoxShadow(color: Color(0x12000000), blurRadius: 12, offset: Offset(0, 3))] : null,
        ),
        child: Material(
          color: color,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(width: size, height: size, child: Center(child: child)),
          ),
        ),
      );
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

  Widget _row(IconData icon, String title, String sub, VoidCallback onTap, {Widget? trailing}) => InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(color: _soft, shape: BoxShape.circle),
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
                        style: const TextStyle(color: _ink, fontSize: 15, fontWeight: FontWeight.w600)),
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
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.8),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(30)),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(color: const Color(0xFFDADAE0), borderRadius: BorderRadius.circular(2)),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(8, 14, 8, 6),
                  child: Text('Your routines',
                      style: TextStyle(color: _ink, fontSize: 18, fontWeight: FontWeight.w700, letterSpacing: -0.3)),
                ),
                for (final r in routines)
                  _row(
                    r.id == selectedId ? Icons.check_rounded : Icons.event_repeat_rounded,
                    r.name,
                    '${r.items.length} word${r.items.length == 1 ? '' : 's'} · ${r.timeLabel} · ${r.daysLabel}',
                    () => onSelect(r),
                    trailing: IconButton(
                      key: ValueKey('routine-delete-${r.id}'),
                      tooltip: 'Delete ${r.name}',
                      onPressed: () => onDelete(r),
                      icon: const IconlyIcon(Icons.delete_outline_rounded, color: _muted, size: 21),
                    ),
                  ),
                const Divider(height: 18, color: Color(0x14000000)),
                _row(Icons.add_rounded, 'Create a routine', 'Pick words, set the order, the time and the days',
                    onCreate),
                _row(Icons.graphic_eq_rounded, 'Sound Library', 'Listen to your words before you add them', onSounds),
                _row(Icons.shopping_bag_outlined, 'Get more words', 'Grow your library in the Store', onStore),
              ],
            ),
          ),
        ),
      );
}

Future<bool?> confirmDeleteRoutine(BuildContext context, Routine r) => showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: NestedDarkWrap(
            radius: 24,
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Delete ${r.name}?',
                    style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                const Text('Its words stay in your library. Only this routine and its reminder are removed.',
                    style: TextStyle(color: Color(0x99FFFFFF), fontSize: 13, height: 1.4)),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                        child: RoutinePill(label: 'Keep', outline: true, onTap: () => Navigator.of(ctx).pop(false))),
                    const SizedBox(width: 10),
                    Expanded(child: RoutinePill(label: 'Delete', onTap: () => Navigator.of(ctx).pop(true))),
                  ],
                ),
              ],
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
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _minute ~/ 60, minute: _minute % 60),
      builder: (ctx, child) => Theme(
        data: ThemeData.dark().copyWith(
          colorScheme: const ColorScheme.dark(
              primary: Colors.white, onPrimary: Colors.black, surface: Color(0xFF111114), onSurface: Colors.white),
          timePickerTheme: const TimePickerThemeData(backgroundColor: Color(0xFF0B0B0D)),
        ),
        child: child!,
      ),
    );
    if (t != null && mounted) setState(() => _minute = t.hour * 60 + t.minute);
  }

  void _say(String msg) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating));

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
    final r = (widget.routine ?? Routine(id: RoutineStore.newId(), name: name, items: const [])).copyWith(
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
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            RoutinePageHeader(title: _editing ? 'Edit routine' : 'New routine'),
            Expanded(
              child: ListView(
                key: const ValueKey('routine-editor-list'),
                padding: EdgeInsets.fromLTRB(16, 4, 16, 28 + bottom),
                children: [
                  NestedDarkWrap(
                    padding: const EdgeInsets.fromLTRB(14, 6, 14, 6),
                    child: TextField(
                      key: const ValueKey('routine-name'),
                      controller: _name,
                      maxLength: 40,
                      textCapitalization: TextCapitalization.words,
                      cursorColor: Colors.white,
                      style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700),
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        counterText: '',
                        hintText: 'Name your routine, e.g. Morning calm',
                        hintStyle: TextStyle(color: Color(0x66FFFFFF), fontWeight: FontWeight.w500),
                      ),
                    ),
                  ),
                  const _Heading('Words in order'),
                  HeavyGlassPanel(
                    child: _items.isEmpty
                        ? const Padding(
                            padding: EdgeInsets.symmetric(vertical: 14, horizontal: 6),
                            child: Text('Tap words in your library below to add them. Drag to change the order.',
                                style: TextStyle(color: Color(0x99FFFFFF), fontSize: 12.5, height: 1.45)),
                          )
                        : ReorderableListView.builder(
                            key: const ValueKey('routine-order'),
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            buildDefaultDragHandles: false,
                            itemCount: _items.length,
                            proxyDecorator: (child, _, __) => Material(type: MaterialType.transparency, child: child),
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
                              onLess: () => _step(i, -1),
                              onMore: () => _step(i, 1),
                              onRemove: () => setState(() => _items.removeAt(i)),
                            ),
                          ),
                  ),
                  const _Heading('When'),
                  HeavyGlassPanel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        NestedDarkWrap(
                          onTap: _pickTime,
                          child: RoutineActionRow(
                            mark: '<circle cx="12" cy="12" r="8"/><path d="M12 8v4l2.6 1.8"/>',
                            title: Routine.formatMinute(_minute),
                            sub: 'Time of day',
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(2, 2, 2, 12),
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 8,
                            children: [
                              for (var d = 1; d <= 7; d++)
                                RoutineChip(
                                  label: Routine.dayShort[d - 1],
                                  selected: _days.contains(d),
                                  onTap: () => setState(() => _days.contains(d) ? _days.remove(d) : _days.add(d)),
                                ),
                            ],
                          ),
                        ),
                        NestedDarkWrap(
                          margin: EdgeInsets.zero,
                          padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
                          child: Row(
                            children: [
                              const RoutineIconBox(mark: NwsbMarks.bell),
                              const SizedBox(width: 12),
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Reminder',
                                        style: TextStyle(
                                            color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w700)),
                                    SizedBox(height: 2),
                                    Text('A notification at this time on these days',
                                        style: TextStyle(color: Color(0x73FFFFFF), fontSize: 11, height: 1.35)),
                                  ],
                                ),
                              ),
                              Switch(
                                key: const ValueKey('routine-reminder'),
                                value: _reminder,
                                activeThumbColor: Colors.black,
                                activeTrackColor: Colors.white,
                                inactiveThumbColor: const Color(0xB8FFFFFF),
                                inactiveTrackColor: const Color(0x22FFFFFF),
                                onChanged: (v) => setState(() => _reminder = v),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const _Heading('Your library'),
                  HeavyGlassPanel(
                    child: pool.isEmpty
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Padding(
                                padding: EdgeInsets.fromLTRB(6, 6, 6, 12),
                                child: Text(
                                    'There are no words in your library yet. Get words in the Store and they appear here.',
                                    style: TextStyle(color: Color(0x99FFFFFF), fontSize: 12.5, height: 1.45)),
                              ),
                              RoutinePill(
                                label: 'Open the Store',
                                outline: true,
                                onTap: () => Navigator.of(context)
                                    .push(MaterialPageRoute<void>(builder: (_) => const WordAtelierScreen())),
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
                  ),
                  const SizedBox(height: 18),
                  RoutinePill(
                    key: const ValueKey('routine-save'),
                    label: _editing ? 'Save changes' : 'Save routine',
                    big: true,
                    onTap: _save,
                  ),
                  if (_editing) ...[
                    const SizedBox(height: 10),
                    RoutinePill(label: 'Delete routine', outline: true, big: true, onTap: _delete),
                  ],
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
  });
  final int index;
  final RoutineItem item;
  final VoidCallback onLess;
  final VoidCallback onMore;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) => NestedDarkWrap(
        padding: const EdgeInsets.fromLTRB(6, 8, 8, 8),
        child: Row(
          children: [
            ReorderableDragStartListener(
              index: index,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                child: IconlyIcon(Icons.drag_indicator_rounded, color: Color(0x99FFFFFF), size: 20),
              ),
            ),
            SizedBox(
              width: 22,
              child: Text('${index + 1}',
                  style: const TextStyle(color: Color(0x73FFFFFF), fontSize: 12, fontWeight: FontWeight.w800)),
            ),
            Expanded(
              child: Text(item.word,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700)),
            ),
            RoutineRoundButton(icon: Icons.remove_rounded, size: 30, onTap: onLess),
            SizedBox(
              width: 50,
              child: Text('${item.minutes} min',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
            ),
            RoutineRoundButton(icon: Icons.add_rounded, size: 30, onTap: onMore),
            const SizedBox(width: 6),
            Semantics(
              button: true,
              label: 'Remove ${item.word}',
              child: RoutineRoundButton(icon: Icons.close_rounded, size: 30, onTap: onRemove),
            ),
          ],
        ),
      );
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 18, 4, 10),
        child: Text(text,
            style:
                const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: -0.3)),
      );
}

// ─── Shared pieces (same shapes as the Player's pages) ──────────────────────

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
                      child:
                          NwsbIcon('<path d="M15 6l-6 6 6 6"/>', size: 18, color: Color(0xFF0A0A12), strokeWidth: 1.8),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(title,
                  style: const TextStyle(
                      color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: -0.3)),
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
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: const Color(0xFF0A0A12),
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: const Color(0x38FFFFFF)),
        ),
        alignment: Alignment.center,
        child: NwsbIcon(mark, size: 18, color: Colors.white),
      );
}

class RoutineActionRow extends StatelessWidget {
  const RoutineActionRow({super.key, required this.mark, required this.title, required this.sub});
  final String mark;
  final String title;
  final String sub;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          RoutineIconBox(mark: mark),
          Container(
              width: 1, height: 34, margin: const EdgeInsets.symmetric(horizontal: 12), color: const Color(0x33FFFFFF)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(sub, style: const TextStyle(color: Color(0x73FFFFFF), fontSize: 11, height: 1.35)),
              ],
            ),
          ),
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0x33FFFFFF)),
              color: const Color(0x14FFFFFF),
            ),
            alignment: Alignment.center,
            child: const IconlyIcon(Icons.chevron_right_rounded, size: 18, color: Colors.white70),
          ),
        ],
      );
}

class RoutineChip extends StatelessWidget {
  const RoutineChip({super.key, required this.label, required this.selected, required this.onTap});
  final String label;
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
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: selected ? Colors.white : const Color(0x1AFFFFFF),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: selected ? Colors.white : const Color(0x33FFFFFF)),
            ),
            child: Text(label,
                style: TextStyle(
                  color: selected ? const Color(0xFF0A0A12) : Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                )),
          ),
        ),
      );
}

class RoutinePill extends StatelessWidget {
  const RoutinePill(
      {super.key, required this.label, required this.onTap, this.outline = false, this.icon, this.big = false});
  final String label;
  final VoidCallback onTap;
  final bool outline;
  final IconData? icon;
  final bool big;

  @override
  Widget build(BuildContext context) {
    final fg = outline ? Colors.white : const Color(0xFF0A0A12);
    return Material(
      color: outline ? Colors.transparent : Colors.white,
      shape: StadiumBorder(side: BorderSide(color: outline ? const Color(0x55FFFFFF) : Colors.white)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: () {
          AppHaptics.selection();
          onTap();
        },
        child: SizedBox(
          height: big ? 52 : 40,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[IconlyIcon(icon, size: 20, color: fg), const SizedBox(width: 4)],
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Text(label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: fg, fontSize: big ? 15 : 13, fontWeight: FontWeight.w800)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class RoutineRoundButton extends StatelessWidget {
  const RoutineRoundButton({super.key, required this.icon, required this.onTap, this.size = 40});
  final IconData icon;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) => Material(
        color: const Color(0x14FFFFFF),
        shape: const CircleBorder(side: BorderSide(color: Color(0x33FFFFFF))),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(width: size, height: size, child: IconlyIcon(icon, color: Colors.white, size: size * .5)),
        ),
      );
}
