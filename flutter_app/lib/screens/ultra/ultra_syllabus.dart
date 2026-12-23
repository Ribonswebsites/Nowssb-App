/// Ultra Simple — Practice, laid out like Ribon's Instagram reference
/// (@uiuxcenter, post DhGzqE_IgHr): a soft grey-to-lilac page, avatar with
/// round frosted search / menu buttons, "Hello, name" over a big light
/// two-line title, outlined topic chips with a round filter button, a large
/// lilac course card with two big stat numbers, a picture and a black ↗
/// button, pastel pill rows, then the calendar block: month title, a
/// seven-day strip with today in black and a timeline of pastel session
/// cards. Tapping a session opens [UltraSessionPage] — the lecture screen of
/// the reference: big picture header, round back / play / more buttons, a
/// small label over a big two-line title, a three-way pill switch, play rows
/// with durations and a white progress card at the bottom. Real NowssB words;
/// the artwork is the reference's own soft lilac 3D sculpture look (pink and
/// violet spheres on grey lattice rods) in assets/ultra_ig; no background
/// video.
library;

import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/content.dart';
import '../../data/models.dart';
import '../../data/practice_progress.dart';
import '../../shell/nav_shell.dart';
import '../../widgets/home_menu_drawer.dart';
import '../practice.dart' show nwsbSlot;
import '../practice_player.dart';
import '../word_detail.dart';
import 'ultra_kit.dart';
import 'ultra_tabs.dart' show UltraLibrary;

/// Reference palette.
abstract final class IG {
  static const top = Color(0xFFE8E7E5);
  static const bottom = Color(0xFFD2CADD);
  static const session = Color(0xFFC9C0D5);
  static const lilac = Color(0xFFD6CCE4);
  static const lilacDeep = Color(0xFFC9BCDB);
  static const lilacRow = Color(0xFFDCD3E8);
  static const pink = Color(0xFFE6C3CE);
  static const pinkDeep = Color(0xFFDDB1C0);
  static const teal = Color(0xFFC8E2DF);
  static const peach = Color(0xFFEBD9C8);
  static const ink = Color(0xFF141416);
  static const ink2 = Color(0xFF4A4852);
  static const muted = Color(0xFF7D7A86);
  static const stroke = Color(0x33141416);
}

TextStyle igText(double size, FontWeight weight,
        {Color color = IG.ink, double? height, double? spacing}) =>
    GoogleFonts.outfit(
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
        letterSpacing: spacing);

const _slots = ['morning', 'afternoon', 'evening', 'night'];

const _slotTitle = {
  'morning': 'Morning Ritual',
  'afternoon': 'Afternoon Session',
  'evening': 'Evening Practice',
  'night': 'Night Restoration',
};

const _slotChip = {
  'morning': 'Morning',
  'afternoon': 'Afternoon',
  'evening': 'Evening',
  'night': 'Night',
};

const _slotAbout = {
  'morning': 'Wake the voice gently: long, open sounds to start the day.',
  'afternoon': 'A short reset between tasks to steady breath and focus.',
  'evening': 'Unwind the day with warm, slow resonance practice.',
  'night': 'Soft, low sounds that settle the body before sleep.',
};

const _slotHour = {
  'morning': ('6', 'AM'),
  'afternoon': ('12', 'PM'),
  'evening': ('6', 'PM'),
  'night': ('9', 'PM'),
};

const _slotColor = {
  'morning': IG.pinkDeep,
  'afternoon': IG.teal,
  'evening': IG.lilacDeep,
  'night': IG.peach,
};

const _rowColors = [IG.pink, IG.teal, IG.lilacRow, IG.peach];

const _months = [
  'January', 'February', 'March', 'April', 'May', 'June', 'July',
  'August', 'September', 'October', 'November', 'December'
];
const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

List<Word> _wordsFor(String slot) {
  final all = ContentStore.instance.library;
  final own = all.where((w) => w.time == slot || w.time == 'any').toList();
  return own.isEmpty ? all : own;
}

/// Seconds one word takes in the player, from its parts' hold times.
int wordSeconds(Word w) {
  final s = w.parts.fold<double>(0, (a, p) => a + p.hold) * 3;
  return s < 6 ? 6 : s.round();
}

String _clock(int sec) =>
    '${sec ~/ 60}:${(sec % 60).toString().padLeft(2, '0')}';

int _minutes(List<Word> words) {
  final s = words.fold<int>(0, (a, w) => a + wordSeconds(w));
  return s <= 60 ? 1 : (s / 60).ceil();
}

void _push(BuildContext context, Widget page) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

/// Frosted round button (search / more / back / plus).
class IGRound extends StatelessWidget {
  const IGRound(
      {super.key,
      required this.icon,
      required this.onTap,
      required this.tooltip,
      this.size = 46,
      this.solid = false});
  final IconData icon;
  final VoidCallback onTap;
  final String tooltip;
  final double size;
  final bool solid;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: tooltip,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ClipOval(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: solid ? Colors.white : Colors.white.withValues(alpha: 0.55),
                border: Border.all(color: Colors.white.withValues(alpha: 0.8)),
              ),
              child: Icon(icon, size: size * 0.44, color: IG.ink),
            ),
          ),
        ),
      ),
    );
  }
}

/// Reference-style 3D artwork / portrait from assets/ultra_ig.
class _Art extends StatelessWidget {
  const _Art(this.name,
      {this.radius = 0,
      this.circle = false,
      this.alignment = Alignment.center});
  final String name;
  final double radius;
  final bool circle;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final img = Image.asset('assets/ultra_ig/$name.webp',
        fit: BoxFit.cover,
        alignment: alignment,
        filterQuality: FilterQuality.high,
        errorBuilder: (_, __, ___) => const ColoredBox(color: IG.lilac));
    if (circle) return ClipOval(child: img);
    if (radius == 0) return img;
    return ClipRRect(borderRadius: BorderRadius.circular(radius), child: img);
  }
}

/// Small round 3D icons for the pastel rows, like the reference's icon tiles.
const _rowIcons = ['ig_icon_b', 'ig_icon_c', 'ig_icon_a'];

// ───────────────────────────── Practice (screens 1 + 3) ─────────────────────────────

class UltraSyllabus extends StatefulWidget {
  const UltraSyllabus({super.key});

  @override
  State<UltraSyllabus> createState() => _UltraSyllabusState();
}

class _UltraSyllabusState extends State<UltraSyllabus> {
  String _name = 'Practitioner';
  String? _avatar;
  late final Set<String> _picked = {nwsbSlot()};

  @override
  void initState() {
    super.initState();
    ContentStore.instance.addListener(_refresh);
    PracticeProgress.instance.addListener(_refresh);
    _loadName();
  }

  Future<void> _loadName() async {
    final p = await SharedPreferences.getInstance();
    final n = p.getString('nowssb_name')?.trim() ?? '';
    final a = p.getString('nwsb_local_photo');
    if (!mounted) return;
    setState(() {
      if (n.isNotEmpty) _name = n.split(' ').first;
      _avatar = (a != null && a.startsWith('http')) ? a : null;
    });
  }

  @override
  void dispose() {
    ContentStore.instance.removeListener(_refresh);
    PracticeProgress.instance.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  void _openSession(String slot) => _push(context, UltraSessionPage(slot: slot));

  void _openLibrary() =>
      _push(context, const UltraLibrary(embedded: false));

  @override
  Widget build(BuildContext context) {
    final all = ContentStore.instance.library;
    final now = nwsbSlot();
    final focus = _slots.firstWhere(_picked.contains, orElse: () => now);
    final focusWords = _wordsFor(focus);
    final rows = <Word>[];
    for (final s in _slots.where(_picked.contains)) {
      for (final w in _wordsFor(s)) {
        if (!rows.any((x) => x.word == w.word)) rows.add(w);
      }
    }
    final shownRows = rows.isEmpty ? all : rows;

    return Scaffold(
      key: const ValueKey('ultra-practice'),
      backgroundColor: IG.top,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [IG.top, IG.bottom],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                child: Row(
                  children: [
                    _avatarDot(),
                    const Spacer(),
                    IGRound(
                      icon: Icons.search_rounded,
                      tooltip: 'Search words',
                      onTap: _openLibrary,
                    ),
                    const SizedBox(width: 10),
                    IGRound(
                      icon: Icons.more_horiz_rounded,
                      tooltip: 'Menu',
                      onTap: () => showHomeMenuDrawer(context,
                          goTab: (t) => NavScope.goTo(context, t)),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
                child: Text('Hello, $_name',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: igText(15, FontWeight.w400, color: IG.ink2)),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
                child: Text('Your Practice\nPlan',
                    style: igText(38, FontWeight.w400, height: 1.08, spacing: -0.8)),
              ),
              const SizedBox(height: 18),
              SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  children: [
                    Semantics(
                      button: true,
                      label: 'Show every session',
                      child: GestureDetector(
                        key: const ValueKey('ig-filter-all'),
                        onTap: () => setState(() => _picked
                          ..clear()
                          ..addAll(_slots)),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: const BoxDecoration(
                              color: Colors.white, shape: BoxShape.circle),
                          child: const Icon(Icons.filter_list_rounded,
                              size: 19, color: IG.ink),
                        ),
                      ),
                    ),
                    for (final s in _slots) ...[
                      const SizedBox(width: 8),
                      _TopicChip(
                        key: ValueKey('ig-chip-$s'),
                        label: _slotChip[s]!,
                        on: _picked.contains(s),
                        onTap: () => setState(() {
                          if (_picked.contains(s)) {
                            if (_picked.length > 1) _picked.remove(s);
                          } else {
                            _picked.add(s);
                          }
                        }),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: _CourseCard(
                  title: _slotTitle[focus]!,
                  about: _slotAbout[focus]!,
                  words: focusWords,
                  done: PracticeProgress.instance.completedTodayFor(focusWords),
                  onOpen: () => _openSession(focus),
                  onMore: _openLibrary,
                ),
              ),
              const SizedBox(height: 10),
              if (all.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text('Your words are loading.',
                      textAlign: TextAlign.center,
                      style: igText(14, FontWeight.w400, color: IG.muted)),
                ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Column(
                  children: [
                    for (var i = 0; i < shownRows.length && i < 6; i++)
                      _PastelRow(
                        index: i,
                        word: shownRows[i],
                        color: _rowColors[i % _rowColors.length],
                        onTap: () =>
                            _push(context, WordDetail(word: shownRows[i])),
                      ),
                  ],
                ),
              ),
              _Calendar(
                current: now,
                onOpen: _openSession,
                onAdd: _openLibrary,
              ),
              const UNavGap(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _avatarDot() {
    final initial = _name.isEmpty ? 'N' : _name.characters.first.toUpperCase();
    final letter = Text(initial, style: igText(18, FontWeight.w500));
    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: IG.lilac,
        border: Border.all(color: Colors.white, width: 2),
      ),
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      child: _avatar != null
          ? Image.network(_avatar!,
              fit: BoxFit.cover,
              width: 46,
              height: 46,
              errorBuilder: (_, __, ___) => letter)
          : letter,
    );
  }
}

class _TopicChip extends StatelessWidget {
  const _TopicChip(
      {super.key, required this.label, required this.on, required this.onTap});
  final String label;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: on ? Colors.white.withValues(alpha: 0.75) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: on ? Colors.white : IG.stroke),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label, style: igText(13, FontWeight.w400, color: IG.ink)),
            if (on) ...[
              const SizedBox(width: 6),
              const Icon(Icons.close_rounded, size: 13, color: IG.muted),
            ],
          ],
        ),
      ),
    );
  }
}

class _CourseCard extends StatelessWidget {
  const _CourseCard({
    required this.title,
    required this.about,
    required this.words,
    required this.done,
    required this.onOpen,
    required this.onMore,
  });
  final String title;
  final String about;
  final List<Word> words;
  final int done;
  final VoidCallback onOpen;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: const ValueKey('ig-course-card'),
      onTap: onOpen,
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 18, 10, 10),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [IG.lilac, IG.lilacDeep],
          ),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: Colors.white.withValues(alpha: 0.7)),
          boxShadow: [
            BoxShadow(
                color: const Color(0xFF8E7FA6).withValues(alpha: 0.18),
                blurRadius: 24,
                offset: const Offset(0, 10)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: igText(24, FontWeight.w400, height: 1.1)),
                ),
                IGRound(
                    icon: Icons.more_horiz_rounded,
                    tooltip: 'All words',
                    size: 36,
                    onTap: onMore),
              ],
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text(about,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: igText(13, FontWeight.w400, color: IG.ink2, height: 1.35)),
            ),
            const SizedBox(height: 14),
            Container(
              height: 170,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.28),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: Colors.white.withValues(alpha: 0.6)),
              ),
              clipBehavior: Clip.antiAlias,
              child: Row(
                children: [
                  Expanded(
                    flex: 9,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _Stat(label: 'Words', value: '${words.length}'),
                          const Spacer(),
                          Row(
                            children: [
                              const Icon(Icons.schedule_rounded,
                                  size: 14, color: IG.ink2),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text('${_minutes(words)} min',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: igText(11.5, FontWeight.w400,
                                        color: IG.ink2)),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  Container(width: 1, color: Colors.white.withValues(alpha: 0.6)),
                  Expanded(
                    flex: 8,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 4, 14),
                      child: Align(
                        alignment: Alignment.bottomLeft,
                        child: _Stat(label: 'Done', value: '$done'),
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 14,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        const _Art('ig_card',
                            alignment: Alignment(0.15, 0)),
                        Positioned(
                          right: 10,
                          bottom: 10,
                          child: Semantics(
                            button: true,
                            label: 'Open session',
                            child: GestureDetector(
                              key: const ValueKey('ig-course-open'),
                              onTap: onOpen,
                              child: Container(
                                width: 40,
                                height: 40,
                                decoration: const BoxDecoration(
                                    color: IG.ink, shape: BoxShape.circle),
                                child: const Icon(Icons.north_east_rounded,
                                    size: 18, color: Colors.white),
                              ),
                            ),
                          ),
                        ),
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

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: igText(11.5, FontWeight.w400, color: IG.ink2)),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(value, style: igText(32, FontWeight.w400, height: 1.05)),
        ),
      ],
    );
  }
}

class _PastelRow extends StatelessWidget {
  const _PastelRow(
      {required this.index,
      required this.word,
      required this.color,
      required this.onTap});
  final int index;
  final Word word;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final sub = word.meaning.isNotEmpty ? word.meaning : word.organ;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: Colors.white.withValues(alpha: 0.6)),
          ),
          child: Row(
            children: [
              SizedBox(
                  width: 42,
                  height: 42,
                  child: _Art(_rowIcons[index % _rowIcons.length], circle: true)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(word.word,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: igText(15, FontWeight.w500)),
                    if (sub.isNotEmpty)
                      Text(sub,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: igText(12, FontWeight.w400, color: IG.ink2)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Calendar extends StatelessWidget {
  const _Calendar(
      {required this.current, required this.onOpen, required this.onAdd});
  final String current;
  final void Function(String slot) onOpen;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final monday =
        DateTime(today.year, today.month, today.day - (today.weekday - 1));
    final week = PracticeProgress.instance.thisWeekDays;
    return Container(
      key: const ValueKey('ig-calendar'),
      margin: const EdgeInsets.only(top: 18),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(34)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text('${_months[today.month - 1]}, ${today.year}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: igText(22, FontWeight.w400)),
                ),
                IGRound(
                    icon: Icons.add_rounded,
                    tooltip: 'Add words',
                    solid: true,
                    onTap: onAdd),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                for (var i = 0; i < 7; i++)
                  Expanded(
                    child: _DayPill(
                      day: _days[i],
                      date: DateTime(monday.year, monday.month, monday.day + i).day,
                      today: i == today.weekday - 1,
                      done: i < week.length && week[i].done,
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 6),
            child: Container(height: 1, color: const Color(0xFFE6E4EA)),
          ),
          for (final s in _slots)
            _TimelineSlot(
              slot: s,
              current: s == current,
              onTap: () => onOpen(s),
            ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _DayPill extends StatelessWidget {
  const _DayPill(
      {required this.day,
      required this.date,
      required this.today,
      required this.done});
  final String day;
  final int date;
  final bool today;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final fg = today ? Colors.white : IG.ink;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 2.5),
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: BoxDecoration(
        color: today ? IG.ink : const Color(0xFFF3F2F5),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(day,
                style: igText(10.5, FontWeight.w400,
                    color: today ? Colors.white70 : IG.muted)),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text('$date', style: igText(16, FontWeight.w400, color: fg)),
          ),
          const SizedBox(height: 3),
          Container(
            width: 4,
            height: 4,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: done
                  ? (today ? Colors.white : IG.ink)
                  : Colors.transparent,
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelineSlot extends StatelessWidget {
  const _TimelineSlot(
      {required this.slot, required this.current, required this.onTap});
  final String slot;
  final bool current;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final words = _wordsFor(slot);
    final done = PracticeProgress.instance.completedTodayFor(words);
    final hour = _slotHour[slot]!;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 52,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Flexible(
                    child: Text(hour.$1, style: igText(20, FontWeight.w400))),
                const SizedBox(width: 3),
                Padding(
                  padding: const EdgeInsets.only(top: 9),
                  child: Text(hour.$2,
                      style: igText(9, FontWeight.w400, color: IG.muted)),
                ),
              ],
            ),
          ),
          Expanded(
            child: GestureDetector(
              key: ValueKey('ig-slot-$slot'),
              behavior: HitTestBehavior.opaque,
              onTap: onTap,
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 14, 10, 12),
                decoration: BoxDecoration(
                  color: _slotColor[slot],
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(
                      color: current
                          ? IG.ink
                          : Colors.white.withValues(alpha: 0.7),
                      width: current ? 1.4 : 1),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(_slotTitle[slot]!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: igText(17, FontWeight.w400)),
                        ),
                        IGRound(
                            icon: Icons.more_horiz_rounded,
                            tooltip: 'Open ${_slotTitle[slot]}',
                            size: 32,
                            onTap: onTap),
                      ],
                    ),
                    Text(_slotAbout[slot]!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: igText(11.5, FontWeight.w400,
                            color: IG.ink2, height: 1.3)),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                            color: Colors.white.withValues(alpha: 0.55)),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                              child: _Stat(
                                  label: 'Words', value: '${words.length}')),
                          Expanded(child: _Stat(label: 'Done', value: '$done')),
                          if (words.isNotEmpty)
                            const SizedBox(
                                width: 34,
                                height: 34,
                                child: _Art('ig_face', circle: true)),
                        ],
                      ),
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

// ───────────────────────────── Session (screen 2) ─────────────────────────────

class UltraSessionPage extends StatefulWidget {
  const UltraSessionPage({super.key, required this.slot});
  final String slot;

  @override
  State<UltraSessionPage> createState() => _UltraSessionPageState();
}

class _UltraSessionPageState extends State<UltraSessionPage> {
  String _tab = 'Words';
  static const _tabs = ['Words', 'Meanings', 'Origins'];

  @override
  void initState() {
    super.initState();
    PracticeProgress.instance.addListener(_refresh);
    ContentStore.instance.addListener(_refresh);
  }

  @override
  void dispose() {
    PracticeProgress.instance.removeListener(_refresh);
    ContentStore.instance.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  void _play(List<Word> words, String title) {
    if (words.isEmpty) return;
    _push(context, PracticePlayerScreen(words: words, title: title));
  }

  Future<void> _more(List<Word> words, String title) {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                      color: const Color(0xFFDAD8DE),
                      borderRadius: BorderRadius.circular(2))),
              const SizedBox(height: 8),
              ListTile(
                leading: const Icon(Icons.play_arrow_rounded, color: IG.ink),
                title: Text('Start this session',
                    style: igText(15, FontWeight.w400)),
                onTap: () {
                  Navigator.of(sheet).pop();
                  _play(words, title);
                },
              ),
              ListTile(
                leading: const Icon(Icons.grid_view_rounded, color: IG.ink),
                title: Text('Open Sound Library',
                    style: igText(15, FontWeight.w400)),
                onTap: () {
                  Navigator.of(sheet).pop();
                  _push(context, const UltraLibrary(embedded: false));
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final words = _wordsFor(widget.slot);
    final title = _slotTitle[widget.slot]!;
    final split = title.split(' ');
    final twoLine = split.length > 1
        ? '${split.first}\n${split.sublist(1).join(' ')}'
        : title;
    final done = PracticeProgress.instance.completedTodayFor(words);
    final pct = words.isEmpty
        ? 0
        : ((done / words.length) * 100).clamp(0, 100).round();
    final hero = words.isEmpty ? '' : words.first.word;
    final top = MediaQuery.paddingOf(context).top;
    final bottom = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      key: const ValueKey('ultra-session'),
      backgroundColor: IG.session,
      body: Stack(
        children: [
          ListView(
            padding: EdgeInsets.only(bottom: 176 + bottom),
            children: [
              SizedBox(
                height: 330 + top,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // Full-bleed lilac 3D sculpture, like the reference
                    // lecture header: big close-up spheres on the right that
                    // melt into the page colour on the left and bottom.
                    Positioned(
                      right: -MediaQuery.sizeOf(context).width * 0.22,
                      top: -24,
                      width: MediaQuery.sizeOf(context).width * 1.3,
                      height: MediaQuery.sizeOf(context).width * 1.3 * 4 / 3,
                      child: const _Art('ig_hero', alignment: Alignment.topCenter),
                    ),
                    const Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0x00C9C0D5), Color(0x00C9C0D5), IG.session],
                            stops: [0, 0.78, 1],
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 20,
                      right: 20,
                      top: top + 12,
                      child: Row(
                        children: [
                          IGRound(
                              icon: Icons.arrow_back_rounded,
                              tooltip: 'Back',
                              solid: true,
                              onTap: () => Navigator.of(context).maybePop()),
                          const Spacer(),
                          IGRound(
                              icon: Icons.play_arrow_rounded,
                              tooltip: 'Play all',
                              solid: true,
                              onTap: () => _play(words, title)),
                          const SizedBox(width: 10),
                          IGRound(
                              icon: Icons.more_horiz_rounded,
                              tooltip: 'More',
                              solid: true,
                              onTap: () => _more(words, title)),
                        ],
                      ),
                    ),
                    Positioned(
                      left: 20,
                      right: 20,
                      bottom: 18,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Session',
                              style: igText(15, FontWeight.w400,
                                  color: IG.ink2)),
                          const SizedBox(height: 6),
                          ConstrainedBox(
                            constraints: BoxConstraints(
                                maxWidth: MediaQuery.sizeOf(context).width * 0.46),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(twoLine,
                                  maxLines: 2,
                                  style: igText(38, FontWeight.w400,
                                      height: 1.06, spacing: -0.8)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: SizedBox(
                  child: Row(
                    children: [
                      for (final t in _tabs)
                        Expanded(
                          child: GestureDetector(
                            key: ValueKey('ig-tab-$t'),
                            behavior: HitTestBehavior.opaque,
                            onTap: () => setState(() => _tab = t),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 160),
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              padding:
                                  const EdgeInsets.symmetric(vertical: 11),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: _tab == t
                                    ? IG.ink
                                    : Colors.white.withValues(alpha: 0.42),
                                borderRadius: BorderRadius.circular(22),
                                border: Border.all(
                                    color: _tab == t
                                        ? IG.ink
                                        : Colors.white.withValues(alpha: 0.75)),
                              ),
                              child: Text(t,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: igText(13, FontWeight.w400,
                                      color: _tab == t
                                          ? Colors.white
                                          : IG.ink)),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 8),
                padding: const EdgeInsets.fromLTRB(8, 10, 8, 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFBCB3CB).withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Column(
                  children: [
                    if (words.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text('Your words are loading.',
                            style:
                                igText(14, FontWeight.w400, color: IG.ink2)),
                      ),
                    for (final w in words) _lessonRow(w),
                  ],
                ),
              ),
            ],
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _ProgressCard(
              word: hero,
              pct: pct,
              onStart: () => _play(words, title),
            ),
          ),
        ],
      ),
    );
  }

  Widget _lessonRow(Word w) {
    final sub = switch (_tab) {
      'Meanings' => w.meaning.isNotEmpty ? w.meaning : w.organ,
      'Origins' => w.origin.isNotEmpty
          ? w.origin
          : (w.deva.isNotEmpty ? w.deva : w.organ),
      _ => w.organ.isNotEmpty ? w.organ : w.meaning,
    };
    final playable = _tab == 'Words';
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => playable
            ? _play([w], w.word)
            : _push(context, WordDetail(word: w)),
        child: Container(
          padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.42),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: Colors.white.withValues(alpha: 0.6)),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: IG.ink2.withValues(alpha: 0.35)),
                ),
                child: Icon(
                    playable
                        ? Icons.play_arrow_outlined
                        : Icons.menu_book_outlined,
                    size: 20,
                    color: IG.ink2),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(w.word,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: igText(15, FontWeight.w400)),
                    if (sub.isNotEmpty)
                      Text(sub,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              igText(11.5, FontWeight.w400, color: IG.muted)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(_clock(wordSeconds(w)),
                  style: igText(14, FontWeight.w400, color: IG.ink)),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard(
      {required this.word, required this.pct, required this.onStart});
  final String word;
  final int pct;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Container(
      key: const ValueKey('ig-progress-card'),
      height: 164 + bottom,
      padding: EdgeInsets.only(bottom: bottom),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        boxShadow: [
          BoxShadow(
              color: const Color(0xFF6E5C8A).withValues(alpha: 0.16),
              blurRadius: 24,
              offset: const Offset(0, -6)),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(
            left: -60,
            top: -36,
            child: Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFE7E3EC)),
              ),
            ),
          ),
          Positioned(
            right: -40,
            bottom: -70,
            child: Container(
              width: 170,
              height: 170,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFE7E3EC)),
              ),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Padding(
                padding: EdgeInsets.only(left: 8, top: 10),
                child: SizedBox(
                    width: 128,
                    child: _Art('ig_person', alignment: Alignment.topCenter)),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 18, 12, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text('Your progress',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: igText(12.5, FontWeight.w400,
                                    color: IG.ink2)),
                          ),
                          Semantics(
                            button: true,
                            label: 'Start session',
                            child: GestureDetector(
                              key: const ValueKey('ig-progress-start'),
                              onTap: onStart,
                              child: Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(color: IG.stroke),
                                ),
                                child: const Icon(Icons.play_arrow_rounded,
                                    size: 18, color: IG.ink),
                              ),
                            ),
                          ),
                        ],
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text('$pct%',
                            style: igText(40, FontWeight.w400, height: 1.0)),
                      ),
                      const SizedBox(height: 6),
                      Flexible(
                        child: Text("of today's session is done.",
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: igText(12, FontWeight.w400,
                                color: IG.ink2, height: 1.3)),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
