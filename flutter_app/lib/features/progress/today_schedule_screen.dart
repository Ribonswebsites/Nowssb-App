/// Today's Schedule — the dark map of today's routine words.
///
/// Items come from [todaySchedule]. Completing one writes [RoutineStore],
/// which My Routine already reads, so both screens show the same tick.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../data/app_haptics.dart';
import '../../data/practice_progress.dart';
import '../../screens/my_routine.dart';
import '../../screens/practice_player.dart';
import '../routine/routine_store.dart';
import 'progress_goal.dart';
import 'progress_look.dart';
import 'progress_schedule.dart';

class TodayScheduleScreen extends StatefulWidget {
  const TodayScheduleScreen({super.key});

  @override
  State<TodayScheduleScreen> createState() => _TodayScheduleScreenState();
}

class _TodayScheduleScreenState extends State<TodayScheduleScreen> {
  final _store = RoutineStore.instance;
  int _page = 0;
  int _selected = 0;
  double _zoom = 1;
  bool _grid = false;
  double _slide = 0;

  @override
  void initState() {
    super.initState();
    _store.addListener(_tick);
    PracticeProgress.instance.addListener(_tick);
    _store.start();
  }

  @override
  void dispose() {
    _store.removeListener(_tick);
    PracticeProgress.instance.removeListener(_tick);
    super.dispose();
  }

  void _tick() {
    if (mounted) setState(() {});
  }

  List<ScheduleSlot> get _all => todaySchedule();

  List<ScheduleSlot> get _pageItems {
    final all = _all;
    if (all.length <= 6) return all;
    final start = (_page * 6).clamp(0, all.length);
    return all.sublist(start, math.min(start + 6, all.length));
  }

  int get _pages => math.max(1, (_all.length / 6).ceil());

  ScheduleSlot? get _current {
    final items = _pageItems;
    if (items.isEmpty) return null;
    return items[_selected.clamp(0, items.length - 1)];
  }

  Future<void> _toggle(ScheduleSlot slot) async {
    AppHaptics.selection();
    await _store.toggleDoneToday(slot.routine.id, slot.item.wordKey);
  }

  Future<void> _start(ScheduleSlot slot) async {
    final word = slot.word;
    if (word == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('That word is not in the library right now.'),
        behavior: SnackBarBehavior.floating,
      ));
      return;
    }
    AppHaptics.medium();
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => PracticePlayerScreen(
        words: [word],
        title: slot.item.word,
        showIntro: false,
        routineName: slot.routine.name,
        routineMinutes: [ProgressGoal.instance.sessionMins],
      ),
    ));
    final practiced = PracticeProgress.instance.sessionsSnapshot.any((s) {
      final today = DateTime.now();
      final key = '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
      return '${s['date']}' == key && '${s['word']}'.toLowerCase() == slot.item.word.toLowerCase();
    });
    if (practiced) {
      await _store.markDoneToday(slot.routine.id, slot.item.wordKey);
    }
  }

  Future<void> _openDetail(ScheduleSlot slot) async {
    AppHaptics.selection();
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => ScheduleDetailScreen(slot: slot),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    final items = _pageItems;
    final all = _all;
    return Scaffold(
      backgroundColor: ProgressLook.map,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Transform.scale(
            scale: _zoom,
            child: Image.asset('assets/progress/map_dark.jpg', fit: BoxFit.cover),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x66000000), Color(0x22000000), Color(0x88000000)],
              ),
            ),
          ),
          Positioned(
            left: 18,
            right: 18,
            top: pad.top + 8,
            child: Row(
              children: [
                _MapBtn(icon: Icons.arrow_back_rounded, onTap: () => Navigator.pop(context)),
                Expanded(
                  child: Text('Today', textAlign: TextAlign.center, style: ProgressLook.text(size: 22, weight: FontWeight.w600, color: Colors.white)),
                ),
                _MapBtn(
                  icon: _grid ? Icons.close_fullscreen_rounded : Icons.open_in_full_rounded,
                  onTap: () => setState(() => _grid = !_grid),
                ),
              ],
            ),
          ),
          if (!_grid && all.isNotEmpty) const _MapPins(),
          if (all.isEmpty)
            _EmptySchedule(onOpen: () {
              Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const MyRoutineScreen()));
            })
          else if (_grid)
            _Grid(items: all, onTap: _openDetail, onToggle: _toggle)
          else
            _Ring(
              items: items,
              selected: _selected.clamp(0, math.max(0, items.length - 1)),
              onSelect: (i) => setState(() => _selected = i),
              onOpen: (i) => _openDetail(items[i]),
              onClose: () => Navigator.pop(context),
            ),
          if (all.length > 6 && !_grid)
            Positioned(
              left: 0,
              right: 0,
              bottom: 118 + pad.bottom,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _MapBtn(
                    icon: Icons.chevron_left_rounded,
                    onTap: () => setState(() {
                      _page = (_page - 1).clamp(0, _pages - 1);
                      _selected = 0;
                    }),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text('${_page + 1} / $_pages', style: ProgressLook.text(color: Colors.white, size: 13)),
                  ),
                  _MapBtn(
                    icon: Icons.chevron_right_rounded,
                    onTap: () => setState(() {
                      _page = (_page + 1).clamp(0, _pages - 1);
                      _selected = 0;
                    }),
                  ),
                ],
              ),
            ),
          Positioned(
            right: 16,
            bottom: 128 + pad.bottom,
            child: Column(
              children: [
                _MapBtn(icon: Icons.add_rounded, onTap: () => setState(() => _zoom = (_zoom + 0.15).clamp(1, 1.8))),
                const SizedBox(height: 10),
                _MapBtn(icon: Icons.remove_rounded, onTap: () => setState(() => _zoom = (_zoom - 0.15).clamp(1, 1.8))),
              ],
            ),
          ),
          Positioned(
            left: 18,
            right: 18,
            bottom: 16 + pad.bottom,
            child: _SlideStart(
              value: _slide,
              enabled: _current != null,
              label: _current == null
                  ? 'Start'
                  : _current!.done
                      ? 'Done'
                      : 'Start',
              onChanged: (v) => setState(() => _slide = v),
              onDone: () async {
                final slot = _current;
                setState(() => _slide = 0);
                if (slot == null) return;
                if (slot.done) {
                  await _toggle(slot);
                } else {
                  await _start(slot);
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptySchedule extends StatelessWidget {
  const _EmptySchedule({required this.onOpen});
  final VoidCallback onOpen;
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Nothing scheduled today', textAlign: TextAlign.center, style: ProgressLook.text(size: 22, weight: FontWeight.w600, color: Colors.white)),
            const SizedBox(height: 8),
            Text('Add a routine that runs today, and its words will land on this map.', textAlign: TextAlign.center, style: ProgressLook.text(size: 14, color: const Color(0xCCFFFFFF), height: 1.35)),
            const SizedBox(height: 18),
            GestureDetector(
              key: const ValueKey('schedule-open-routine'),
              onTap: onOpen,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                decoration: BoxDecoration(color: ProgressLook.yellow, borderRadius: BorderRadius.circular(22)),
                child: Text('Open routine', style: ProgressLook.text(weight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Ring extends StatelessWidget {
  const _Ring({
    required this.items,
    required this.selected,
    required this.onSelect,
    required this.onOpen,
    required this.onClose,
  });

  final List<ScheduleSlot> items;
  final int selected;
  final ValueChanged<int> onSelect;
  final ValueChanged<int> onOpen;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final cx = box.maxWidth / 2;
      final cy = box.maxHeight * 0.50;
      final radius = math.min(box.maxWidth, box.maxHeight) * 0.30;
      return Stack(
        children: [
          for (var i = 0; i < items.length; i++)
            _placed(i, cx, cy, radius, items.length),
          Positioned(
            left: cx - 16,
            top: cy - 16,
            child: GestureDetector(
              key: const ValueKey('schedule-close'),
              onTap: onClose,
              child: const SizedBox(
                width: 36,
                height: 36,
                child: Icon(Icons.close_rounded, color: Colors.white, size: 28),
              ),
            ),
          ),
        ],
      );
    });
  }

  Widget _placed(int i, double cx, double cy, double radius, int n) {
    final slot = items[i];
    final on = i == selected;
    final size = on ? 88.0 : 70.0;
    late final double x;
    late final double y;
    if (n == 6) {
      const spots = <Offset>[
        Offset(-0.95, -0.06),
        Offset(-0.42, -0.90),
        Offset(0.50, -0.84),
        Offset(0.96, 0.08),
        Offset(0.44, 0.90),
        Offset(-0.50, 0.84),
      ];
      final spot = spots[i];
      x = cx + spot.dx * radius - size / 2;
      y = cy + spot.dy * radius - size / 2;
    } else {
      final angle = -math.pi / 2 + (i * 2 * math.pi / n);
      x = cx + math.cos(angle) * radius - size / 2;
      y = cy + math.sin(angle) * radius - size / 2;
    }
    return Positioned(
      left: x,
      top: y,
      child: GestureDetector(
        key: ValueKey('schedule-item-${slot.id}'),
        onTap: () {
          onSelect(i);
          onOpen(i);
        },
        child: Container(
          width: size,
          height: size,
          padding: EdgeInsets.all(on || slot.done ? 4 : 0),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white,
            border: Border.all(
              color: slot.done || on ? ProgressLook.yellow : Colors.white,
              width: slot.done || on ? 4 : 0,
            ),
            boxShadow: [
              const BoxShadow(color: Color(0x66000000), blurRadius: 10, offset: Offset(0, 4)),
              if (slot.done || on) const BoxShadow(color: Color(0x88F9F900), blurRadius: 16),
            ],
          ),
          child: ClipOval(
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(progressItemAsset(slot.index), fit: BoxFit.cover),
                if (slot.done)
                  const ColoredBox(
                    color: Color(0x66000000),
                    child: Icon(Icons.check_rounded, color: ProgressLook.yellow, size: 28),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Grid extends StatelessWidget {
  const _Grid({required this.items, required this.onTap, required this.onToggle});
  final List<ScheduleSlot> items;
  final ValueChanged<ScheduleSlot> onTap;
  final ValueChanged<ScheduleSlot> onToggle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 96, 18, 150),
      child: GridView.builder(
        itemCount: items.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 0.92,
        ),
        itemBuilder: (context, i) {
          final slot = items[i];
          return GestureDetector(
            onTap: () => onTap(slot),
            onLongPress: () => onToggle(slot),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(progressItemAsset(slot.index), fit: BoxFit.cover),
                  Align(
                    alignment: Alignment.bottomLeft,
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Text(slot.item.word, style: ProgressLook.text(color: Colors.white, weight: FontWeight.w700)),
                    ),
                  ),
                  if (slot.done)
                    const Align(
                      alignment: Alignment.topRight,
                      child: Padding(
                        padding: EdgeInsets.all(8),
                        child: Icon(Icons.check_circle, color: ProgressLook.yellow),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SlideStart extends StatelessWidget {
  const _SlideStart({
    required this.value,
    required this.enabled,
    required this.label,
    required this.onChanged,
    required this.onDone,
  });

  final double value;
  final bool enabled;
  final String label;
  final ValueChanged<double> onChanged;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final travel = math.max(0, box.maxWidth - 68);
      return Container(
        height: 64,
        decoration: BoxDecoration(color: const Color(0xE62C2C2C), borderRadius: BorderRadius.circular(34)),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Text(label, style: ProgressLook.text(size: 17, weight: FontWeight.w600, color: Colors.white)),
            const Positioned(right: 20, child: Icon(Icons.keyboard_double_arrow_right_rounded, color: Colors.white, size: 22)),
            Positioned(
              left: 6 + value * travel,
              child: GestureDetector(
                key: const ValueKey('schedule-slide'),
                onHorizontalDragUpdate: enabled
                    ? (d) => onChanged((value + d.delta.dx / travel).clamp(0, 1))
                    : null,
                onHorizontalDragEnd: enabled
                    ? (_) {
                        if (value > 0.82) {
                          onDone();
                        } else {
                          onChanged(0);
                        }
                      }
                    : null,
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  child: const Icon(Icons.back_hand_outlined, color: ProgressLook.ink, size: 22),
                ),
              ),
            ),
          ],
        ),
      );
    });
  }
}

class _MapPins extends StatelessWidget {
  const _MapPins();

  @override
  Widget build(BuildContext context) {
    return const IgnorePointer(
      child: Stack(
        children: [
          Positioned(left: 28, top: 128, child: _Pin()),
          Positioned(right: 28, top: 156, child: _Pin()),
          Positioned(left: 36, bottom: 168, child: _Pin()),
        ],
      ),
    );
  }
}

class _Pin extends StatelessWidget {
  const _Pin();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 54,
      height: 54,
      alignment: Alignment.center,
      decoration: const BoxDecoration(color: Color(0x992C2C2C), shape: BoxShape.circle),
      child: Container(
        width: 28,
        height: 28,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: ProgressLook.yellow, width: 1.6),
        ),
        child: const Text(
          'H',
          style: TextStyle(
            fontFamily: ProgressLook.family,
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: ProgressLook.yellow,
            decoration: TextDecoration.none,
          ),
        ),
      ),
    );
  }
}

class _MapBtn extends StatelessWidget {
  const _MapBtn({super.key, required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: const BoxDecoration(color: Color(0xCC2C2C2C), shape: BoxShape.circle),
        child: Icon(icon, color: Colors.white, size: 20),
      ),
    );
  }
}

/// One schedule word, in the flight-detail layout: hero photo, name, and a
/// card with the routine, minutes, and a done control.
class ScheduleDetailScreen extends StatelessWidget {
  const ScheduleDetailScreen({super.key, required this.slot});
  final ScheduleSlot slot;

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    return ListenableBuilder(
      listenable: RoutineStore.instance,
      builder: (context, _) {
        final done = slot.done;
        return Scaffold(
          backgroundColor: const Color(0xFFE8E4DE),
          body: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(progressItemAsset(slot.index), fit: BoxFit.cover),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x33000000), Color(0x00000000), Color(0xCCF4F1EC)],
                    stops: [0, 0.45, 1],
                  ),
                ),
              ),
              Positioned(
                left: 16,
                right: 16,
                top: pad.top + 8,
                child: Row(
                  children: [
                    _MapBtn(
                      key: const ValueKey('schedule-detail-back'),
                      icon: Icons.arrow_back_rounded,
                      onTap: () => Navigator.pop(context),
                    ),
                    Expanded(child: Text('View Word', textAlign: TextAlign.center, style: ProgressLook.text(size: 16, weight: FontWeight.w600))),
                    _MapBtn(icon: Icons.open_in_full_rounded, onTap: () => Navigator.pop(context)),
                  ],
                ),
              ),
              Positioned(
                left: 22,
                right: 22,
                top: pad.top + 70,
                child: Text(slot.item.word, style: ProgressLook.text(size: 40, weight: FontWeight.w700, height: 1)),
              ),
              Positioned(
                left: 16,
                right: 16,
                bottom: 18 + pad.bottom,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(slot.routine.name, style: ProgressLook.text(size: 18, weight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Text('${slot.item.minutes} min · ${slot.routine.timeLabel}', style: ProgressLook.text(size: 13, color: ProgressLook.mute)),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              key: const ValueKey('schedule-detail-done'),
                              onTap: () => RoutineStore.instance.toggleDoneToday(slot.routine.id, slot.item.wordKey),
                              child: Container(
                                height: 46,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: done ? ProgressLook.yellow : const Color(0xFFF1F1F1),
                                  borderRadius: BorderRadius.circular(23),
                                ),
                                child: Text(done ? 'Completed' : 'Mark done', style: ProgressLook.text(weight: FontWeight.w700)),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
