/// Ultra Simple — Practice, laid out like Ribon's Instagram reference
/// (@uiuxcenter, post DhGzqE_IgHr) but strictly monochrome: white, black,
/// neutral greys and frosted glass only. Avatar with round frosted search /
/// menu buttons, "Hello, name" over a big light two-line title, outlined
/// topic chips, a frosted course card with two big stat numbers, the NowssB
/// Store bag-with-headphones image on black and a black ↗ button, then every
/// word of the plan as a vertical stacked card deck inside a frosted glass
/// wrapper (front card pure black with the Store image, the next words
/// peeking as tabs above it), then the calendar block. Tapping a session
/// opens the player. The only picture used anywhere is the NowssB
/// Store bag-with-headphones image; no background video.
library;

import 'package:nowssb/widgets/nowssb_icon.dart';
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
import '../../widgets/unique_orb.dart';
import 'ultra_nav.dart';
import '../../theme/grove.dart';
import '../../widgets/user_avatar.dart';
import '../../widgets/top_picks_3d_pages.dart' show TopPicks3dPalette;
import 'ultra_tabs.dart' show UltraLibrary;

/// Monochrome palette: white, black, neutral greys. Glass comes from
/// translucent white over the page with a backdrop blur.
abstract final class IG {
  static const top = Color(0xFFF7F7F8);
  static const bottom = Color(0xFFE6E6E8);
  static const session = Color(0xFFF2F2F3);
  static const soft = Color(0xFFF3F3F4);
  static const line = Color(0xFFE6E6E8);
  static const ink = Color(0xFF111111);
  static const ink2 = Color(0xFF4A4A4D);
  static const muted = Color(0xFF7C7C80);
  static const stroke = Color(0x33111111);
}

/// The one picture NowssB uses here: the Store bag with headphones.
const kIgStoreImage = 'assets/store/nowssb-store-mark.png';

/// Frosted glass surface: blur + translucent white + 1px hairline.
class IGGlass extends StatelessWidget {
  const IGGlass(
      {super.key,
      required this.child,
      this.radius = 30,
      this.padding = EdgeInsets.zero,
      this.alpha = 0.55,
      this.shadow = true});
  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;
  final double alpha;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    if (groveOn) {
      return Container(
        padding: padding,
        decoration: sculptCardDecoration(radius: radius),
        child: child,
      );
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: r,
        boxShadow: shadow
            ? [
                BoxShadow(
                    color: Colors.black.withValues(alpha: 0.07),
                    blurRadius: 26,
                    offset: const Offset(0, 10)),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: r,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              borderRadius: r,
              color: Colors.white.withValues(alpha: alpha),
              border: Border.all(color: Colors.white.withValues(alpha: 0.9)),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// The Store bag-with-headphones image, uncropped on pure black.
class IGStoreImage extends StatelessWidget {
  const IGStoreImage(
      {super.key, this.radius = 0, this.padding = EdgeInsets.zero, this.circle = false, this.bg = Colors.black});
  final Color bg;
  final double radius;
  final EdgeInsetsGeometry padding;
  final bool circle;

  @override
  Widget build(BuildContext context) {
    final box = ColoredBox(
      color: bg,
      child: Padding(
        padding: padding,
        child: Center(
          child: Image.asset(kIgStoreImage,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.medium,
              errorBuilder: (_, __, ___) => const SizedBox.shrink()),
        ),
      ),
    );
    if (circle) return ClipOval(child: box);
    if (radius == 0) return box;
    return ClipRRect(borderRadius: BorderRadius.circular(radius), child: box);
  }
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

OrbVariant _orbFor(String slot) => switch (slot) {
      'afternoon' => OrbVariant.rubyPlum,
      'evening' => OrbVariant.apricotGlow,
      'night' => OrbVariant.plumRing,
      _ => OrbVariant.champagnePearl,
    };
const _slotTitle = {
  'morning': 'Morning Ritual',
  'afternoon': 'Afternoon Session',
  'evening': 'Evening Practice',
  'night': 'Night Session',
};

const _slotChip = {
  'morning': 'Morning',
  'afternoon': 'Afternoon',
  'evening': 'Evening',
  'night': 'Night',
};

const _slotAbout = {
  'morning': 'Start the day by listening to your words and saying them back.',
  'afternoon': 'A short midday round: listen, say each word, see your score.',
  'evening': "Go back over today's words at an easy pace.",
  'night': 'One last quiet round of listening and speaking.',
};

const _slotHour = {
  'morning': ('6', 'AM'),
  'afternoon': ('12', 'PM'),
  'evening': ('6', 'PM'),
  'night': ('9', 'PM'),
};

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
              child: IconlyIcon(icon, size: size * 0.44, color: IG.ink),
            ),
          ),
        ),
      ),
    );
  }
}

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

  void _openSession(String slot) {
    final words = _wordsFor(slot);
    if (words.isEmpty) return;
    _push(context, PracticePlayerScreen(words: words, title: _slotTitle[slot] ?? 'Session'));
  }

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
      backgroundColor: groveOn ? Colors.white : IG.top,
      body: DecoratedBox(
        decoration: groveOn
            ? const BoxDecoration(color: Colors.white)
            : const BoxDecoration(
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
                    style: igText(15, FontWeight.w400, color: groveOn ? TopPicks3dPalette.sageDark : IG.ink2)),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
                child: Text('Your Practice\nPlan',
                    style: igText(38, FontWeight.w400, height: 1.08, spacing: -0.8, color: groveOn ? TopPicks3dPalette.ink : IG.ink)),
              ),
              const SizedBox(height: 18),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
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
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.9),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white),
                          ),
                          child: const IconlyIcon(Icons.filter_list_rounded, size: 18, color: IG.ink),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(28),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(6, 10, 6, 10),
                            decoration: groveOn
                                ? sculptWhiteDecoration(radius: 28)
                                : BoxDecoration(
                                    borderRadius: BorderRadius.circular(28),
                                    color: Colors.white.withValues(alpha: 0.62),
                                    border: Border.all(color: Colors.white.withValues(alpha: 0.9)),
                                  ),
                            child: Row(
                              children: [
                                for (final s in _slots)
                                  Expanded(
                                    child: GestureDetector(
                                      key: ValueKey('ig-chip-$s'),
                                      behavior: HitTestBehavior.opaque,
                                      onTap: () => setState(() {
                                        if (_picked.contains(s)) {
                                          if (_picked.length > 1) _picked.remove(s);
                                        } else {
                                          _picked.add(s);
                                        }
                                      }),
                                      child: _SessionTile(
                                        slot: s,
                                        label: _slotChip[s]!,
                                        selected: _picked.contains(s),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: _CourseCard(
                  slot: focus,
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
              if (shownRows.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: _WordDeck(
                    words: shownRows,
                    onOpen: (w) => _push(context, WordDetail(word: w)),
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
    // Real profile photo, or the default NowssB face; never a letter circle.
    return const UserAvatar(size: 46, openProfile: false);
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
              const IconlyIcon(Icons.close_rounded, size: 13, color: IG.muted),
            ],
          ],
        ),
      ),
    );
  }
}

const _slotGlow = {
  'morning': Color(0xFFFFB15A),
  'afternoon': Color(0xFFFFE08A),
  'evening': Color(0xFFFF8A3D),
  'night': Color(0xFF3D5AFE),
};

const _slotFill = {
  'morning': Color(0xFFFF8A4A),
  'afternoon': Color(0xFFF0B429),
  'evening': Color(0xFFC45A32),
  'night': Color(0xFF1B2A6B),
};

const _slotArt = {
  'morning': 'assets/images/update_orb_coral.png',
  'afternoon': 'assets/images/player_home_orb.png',
  'evening': 'assets/images/update_orb_lavender.png',
  'night': 'assets/images/update_orb_teal.png',
};

class _SessionTile extends StatelessWidget {
  const _SessionTile({required this.slot, required this.label, required this.selected});
  final String slot;
  final String label;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final glow = _slotGlow[slot] ?? const Color(0xFFFFB15A);
    final fill = _slotFill[slot] ?? const Color(0xFFFF8A4A);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              fill.withValues(alpha: selected ? 0.95 : 0.55),
              fill.withValues(alpha: selected ? 0.72 : 0.28),
            ],
          ),
          border: Border.all(color: Colors.white.withValues(alpha: selected ? 0.9 : 0.4)),
          boxShadow: [
            BoxShadow(
              color: glow.withValues(alpha: selected ? 0.55 : 0.18),
              blurRadius: selected ? 16 : 8,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          children: [
            ClipOval(
              child: SizedBox(
                width: 42,
                height: 42,
                child: Image.asset(_slotArt[slot] ?? 'assets/images/update_orb_teal.png', fit: BoxFit.cover),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: igText(10, selected ? FontWeight.w700 : FontWeight.w600, color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}

class _CourseCard extends StatelessWidget {
  const _CourseCard({
    required this.slot,
    required this.title,
    required this.about,
    required this.words,
    required this.done,
    required this.onOpen,
    required this.onMore,
  });
  final String slot;
  final String title;
  final String about;
  final List<Word> words;
  final int done;
  final VoidCallback onOpen;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final fill = _slotFill[slot] ?? const Color(0xFFFF8A4A);
    final glow = _slotGlow[slot] ?? const Color(0xFFFFB15A);
    return GestureDetector(
      key: const ValueKey('ig-course-card'),
      onTap: onOpen,
      child: _sculptOverhang(Container(
        padding: const EdgeInsets.fromLTRB(18, 18, 10, 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [fill, Color.lerp(fill, const Color(0xFF1A1020), 0.35)!],
          ),
          border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
          boxShadow: [
            BoxShadow(color: glow.withValues(alpha: 0.42), blurRadius: 24, offset: const Offset(0, 12)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(left: groveOn ? 52 : 0),
                    child: Text(title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: igText(24, FontWeight.w600, height: 1.1, color: Colors.white)),
                  ),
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
                  style: igText(13, FontWeight.w500, color: const Color(0xF2FFFFFF), height: 1.35)),
            ),
            const SizedBox(height: 14),
            Container(
              height: 132,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: Colors.white.withValues(alpha: 0.4)),
              ),
              clipBehavior: Clip.none,
              child: Row(
                children: [
                  Expanded(
                    flex: 9,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _Stat(label: 'Words', value: '${words.length}', light: true),
                          const Spacer(),
                          Row(
                            children: [
                              const IconlyIcon(Icons.schedule_rounded,
                                  size: 14, color: Colors.white),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text('${_minutes(words)} min',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: igText(11.5, FontWeight.w500,
                                        color: Colors.white)),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  Container(width: 1, color: IG.line),
                  Expanded(
                    flex: 8,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 4, 14),
                      child: Align(
                        alignment: Alignment.bottomLeft,
                        child: _Stat(label: 'Done', value: '$done', light: true),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 92,
                    child: Center(
                      child: SizedBox(
                        width: 64,
                        height: 64,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            ClipOval(
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  Image.asset(
                                    _slotArt[slot] ?? 'assets/images/update_orb_teal.png',
                                    fit: BoxFit.cover,
                                  ),
                                ],
                              ),
                            ),
                            Positioned(
                              right: -4,
                              bottom: -4,
                              child: Semantics(
                                button: true,
                                label: 'Open session',
                                child: GestureDetector(
                                  key: const ValueKey('ig-course-open'),
                                  onTap: onOpen,
                                  child: Container(
                                    width: 28,
                                    height: 28,
                                    decoration: const BoxDecoration(
                                        color: Colors.white, shape: BoxShape.circle),
                                    child: const IconlyIcon(Icons.north_east_rounded,
                                        size: 14, color: IG.ink),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      )),

    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, this.light = false});
  final String label;
  final String value;
  final bool light;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: igText(11.5, FontWeight.w600, color: light ? const Color(0xE6FFFFFF) : IG.ink2)),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(value,
              style: igText(34, FontWeight.w700, height: 1.05, color: light ? Colors.white : IG.ink)),
        ),
      ],
    );
  }
}

/// Every word of the plan as a vertical stacked card deck (like the Store
/// word deck: `STORE · STAGE 1` front, the next cards peeking as tabs
/// above), inside a frosted glass wrapper. Works for any number of words:
/// the front card shows the Store bag-with-headphones image on pure black,
/// up to three following words peek above it. Tap a peeking tab to bring
/// that word to the front, swipe the deck to cycle, tap the front card to
/// open the word.
class _WordDeck extends StatefulWidget {
  const _WordDeck({required this.words, required this.onOpen});
  final List<Word> words;
  final void Function(Word w) onOpen;

  @override
  State<_WordDeck> createState() => _WordDeckState();
}

class _WordDeckState extends State<_WordDeck> {
  int _front = 0;
  double _drag = 0;

  int get _n => widget.words.length;

  void _go(int i) {
    if (_n == 0) return;
    setState(() => _front = ((i % _n) + _n) % _n);
  }

  @override
  void didUpdateWidget(covariant _WordDeck old) {
    super.didUpdateWidget(old);
    if (_front >= _n) _front = 0;
  }

  static String _sub(Word w) {
    final o = w.origin.trim();
    final stages = w.stages.isNotEmpty ? w.stages.length : 3;
    return o.isNotEmpty ? '$o · $stages stages' : '$stages stages to listen and say';
  }

  @override
  Widget build(BuildContext context) {
    final n = _n;
    final peeks = n <= 1 ? 0 : (n - 1).clamp(0, 3);
    const step = 26.0;
    const frontH = 300.0;
    final w = widget.words[_front];
    // Tabs from the back-most (furthest) to the one right behind the front.
    final peekIdx = [
      for (var k = peeks; k >= 1; k--) (_front + k) % n,
    ];
    Color tabBg(int depth) => switch (depth) {
          3 => const Color(0xFFF4F4F5),
          2 => const Color(0xFFE6E6E8),
          _ => const Color(0xFF232325),
        };
    // Depth 1 = right behind the front (charcoal), further back = lighter,
    // like the reference: light top tab, charcoal middle, black front.
    Color tabFg(int depth) => depth == 1 ? Colors.white70 : IG.ink2;

    return IGGlass(
      key: const ValueKey('ig-word-deck'),
      radius: 32,
      alpha: 0.5,
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 0, 4, 12),
            child: Row(
              children: [
                Expanded(
                  child: Text('Your words',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: igText(17, FontWeight.w500, color: groveOn ? TopPicks3dPalette.cream : IG.ink)),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.8),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: IG.line),
                  ),
                  child: Text(n == 1 ? '1 word' : '$n words',
                      style: igText(12, FontWeight.w500)),
                ),
              ],
            ),
          ),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragStart: (_) => _drag = 0,
            onHorizontalDragUpdate: (d) => _drag += d.delta.dx,
            onHorizontalDragEnd: (d) {
              final v = d.primaryVelocity ?? 0;
              if (_drag.abs() > 24 || v.abs() > 180) {
                _go(_front + ((_drag < 0 || v < -180) ? 1 : -1));
              }
              _drag = 0;
            },
            onVerticalDragStart: (_) => _drag = 0,
            onVerticalDragUpdate: (d) => _drag += d.delta.dy,
            onVerticalDragEnd: (d) {
              final v = d.primaryVelocity ?? 0;
              if (_drag.abs() > 28 || v.abs() > 220) {
                _go(_front + ((_drag > 0 || v > 220) ? 1 : -1));
              }
              _drag = 0;
            },
            child: SizedBox(
              height: frontH + step * peeks,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  for (var k = 0; k < peekIdx.length; k++)
                    _peek(
                      index: peekIdx[k],
                      depth: peeks - k,
                      top: step * k,
                      bg: tabBg(peeks - k),
                      fg: tabFg(peeks - k),
                      frontH: frontH,
                    ),
                  Positioned(
                    left: 0,
                    right: 0,
                    top: step * peeks,
                    height: frontH,
                    child: _frontCard(w, n),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _peek({
    required int index,
    required int depth,
    required double top,
    required Color bg,
    required Color fg,
    required double frontH,
  }) {
    final word = widget.words[index];
    final inset = 12.0 * depth;
    return Positioned(
      left: inset,
      right: inset,
      top: top,
      height: frontH,
      child: Semantics(
        button: true,
        label: 'Show ${word.word}',
        child: GestureDetector(
          key: ValueKey('ig-deck-peek-${word.word}'),
          behavior: HitTestBehavior.opaque,
          onTap: () => _go(index),
          child: Container(
            alignment: Alignment.topLeft,
            padding: const EdgeInsets.fromLTRB(18, 5, 18, 0),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                  color: depth == 1
                      ? Colors.white.withValues(alpha: 0.14)
                      : Colors.black.withValues(alpha: 0.08)),
            ),
            child: Text(
              '${word.word.toUpperCase()} · WORD ${index + 1}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: igText(11.5, FontWeight.w600, color: fg, spacing: 1.2),
            ),
          ),
        ),
      ),
    );
  }

  Widget _frontCard(Word w, int n) {
    Widget pill(Widget child) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.black,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
          ),
          child: child,
        );
    return Semantics(
      button: true,
      label: 'Open ${w.word}',
      child: GestureDetector(
        key: const ValueKey('ig-deck-front'),
        behavior: HitTestBehavior.opaque,
        onTap: () => widget.onOpen(w),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.black,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withValues(alpha: 0.22),
                  blurRadius: 18,
                  offset: const Offset(0, 8)),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Flexible(
                    child: pill(Text(
                      'WORD · ${_front + 1}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: igText(11.5, FontWeight.w700,
                          color: Colors.white, spacing: 1.2),
                    )),
                  ),
                  const Spacer(),
                  pill(Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('${_front + 1}/$n',
                          key: const ValueKey('ig-deck-count'),
                          style: igText(11.5, FontWeight.w700,
                              color: Colors.white)),
                      const SizedBox(width: 5),
                      const IconlyIcon(Icons.filter_none_rounded,
                          size: 12, color: Colors.white),
                    ],
                  )),
                ],
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Image.asset(
                    'assets/images/update_orb_teal.png',
                    fit: BoxFit.contain,
                  ),
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(w.word.toUpperCase(),
                    maxLines: 1,
                    style: igText(24, FontWeight.w700,
                        color: Colors.white, spacing: 0.5)),
              ),
              const SizedBox(height: 2),
              Text(_sub(w),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: igText(12.5, FontWeight.w400,
                      color: Colors.white.withValues(alpha: 0.62))),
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
      decoration: BoxDecoration(
        color: groveOn ? TopPicks3dPalette.sage : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(34)),
        boxShadow: groveOn
            ? [
                BoxShadow(
                  color: TopPicks3dPalette.sageDark.withValues(alpha: 0.18),
                  blurRadius: 16,
                  offset: const Offset(0, -4),
                ),
              ]
            : null,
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
                      style: igText(22, FontWeight.w400, color: groveOn ? TopPicks3dPalette.cream : IG.ink)),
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
            child: Container(height: 1, color: IG.line),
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
        color: groveOn ? (today ? TopPicks3dPalette.cream : TopPicks3dPalette.sageDark) : (today ? IG.ink : IG.soft),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(day,
                style: igText(10.5, FontWeight.w400,
                    color: groveOn ? (today ? TopPicks3dPalette.sageDark : TopPicks3dPalette.creamSoft) : (today ? Colors.white70 : IG.muted))),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text('$date', style: igText(16, FontWeight.w400, color: groveOn ? (today ? TopPicks3dPalette.ink : TopPicks3dPalette.cream) : fg)),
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
                    child: Text(hour.$1, style: igText(20, FontWeight.w400, color: groveOn ? TopPicks3dPalette.cream : IG.ink))),
                const SizedBox(width: 3),
                Padding(
                  padding: const EdgeInsets.only(top: 9),
                  child: Text(hour.$2,
                      style: igText(9, FontWeight.w400, color: groveOn ? TopPicks3dPalette.creamSoft : IG.muted)),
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
                  color: groveOn ? TopPicks3dPalette.sageDark : IG.soft,
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(
                      color: groveOn
                          ? (current ? TopPicks3dPalette.cream : TopPicks3dPalette.sageDark)
                          : (current ? IG.ink : IG.line),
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
                              style: igText(17, FontWeight.w400, color: groveOn ? TopPicks3dPalette.cream : IG.ink)),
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
                            color: groveOn ? Colors.white.withValues(alpha: 0.8) : IG.ink2, height: 1.3)),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: IG.line),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                              child: _Stat(
                                  label: 'Words', value: '${words.length}')),
                          Expanded(child: _Stat(label: 'Done', value: '$done')),
                          if (words.isNotEmpty)
                            SizedBox(
                              width: 34,
                              height: 34,
                              child: groveOn
                                  ? GroveOrbReplacement(slot: _slots.indexOf(slot), size: 34)
                                  : ClipOval(
                                      child: UniqueOrb(variant: _orbFor(slot), moving: false),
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
        ],
      ),
    );
  }
}

/// Sculpt: the Practice course card gets the Top Picks overhanging 3D plant,
/// overhanging its top-left corner beside the title.
Widget _sculptOverhang(Widget card) {
  if (!groveOn) return card;
  return Stack(
    clipBehavior: Clip.none,
    children: [
      card,
      const Positioned(
        left: -12,
        top: -18,
        child: IgnorePointer(
          child: GrovePlant(key: ValueKey('practice-sculpt-plant'), asset: kGroveMonstera, size: 76),
        ),
      ),
    ],
  );
}
