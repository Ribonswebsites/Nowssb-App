/// My progress — an exact copy of the CliniQ profile screen Ribon sent
/// (Nov 30), in the reference's own colours: pale icy blue-grey page, a light
/// blue-grey hero card with the person cut out on the right, a pale-blue
/// Details pill and three white round buttons, a white three-stat strip with
/// teal numbers, a Select Date card (aqua selected tile), a tick ruler with a
/// teal bar, and a full-width dark navy-teal button.
///
/// Mapped to practice: the person is your Profile photo with its background
/// taken out ([PhotoCutout]) or a prebuilt NowssB avatar; the rating chip is
/// your streak; the stats are streak, words and coins; the dates are this
/// week's days with that day's practice; the ruler shows when you practised;
/// the button starts practice. Every number is real.
library;

import 'package:nowssb/widgets/nowssb_icon.dart';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/app_haptics.dart';
import '../../data/settings.dart';
import '../../theme/grove.dart';
import '../../data/content.dart';
import '../../data/firebase.dart';
import '../../data/photo_cutout.dart';
import '../../data/practice_progress.dart';
import '../../screens/daily_tasks.dart';
import '../../screens/practice_player.dart';
import '../../screens/saved_words.dart';
import '../../widgets/user_avatar.dart';
import '../coins/coins_screen.dart';
import '../economy/economy_api.dart';
import 'my_progress_kit.dart' show dayKey, dateOnly;
import 'progress_center.dart';
import 'progress_kit.dart';
import 'progress_sources.dart';

String goalMark(ProgressKind k) => switch (k) {
      ProgressKind.tasks => GoalMarks.tasks,
      ProgressKind.routine => GoalMarks.practice,
      ProgressKind.coins => GoalMarks.coins,
      ProgressKind.quest => GoalMarks.quest,
      ProgressKind.checkin => GoalMarks.checkin,
    };

/// Which look My progress wears, chosen by the home that opens it: the
/// simple (normal) home opens the CliniQ copy, the NowssB Fashion home the
/// same layout in NowssB glassmorphism.
enum ProgressLook { clinic, glass }

/// The page's colours for one [ProgressLook].
class CqPalette {
  const CqPalette({
    required this.look,
    required this.pageTop,
    required this.pageBottom,
    required this.heroTop,
    required this.heroBottom,
    required this.navy,
    required this.grey,
    required this.teal,
    required this.aqua,
    required this.selFg,
    required this.pill,
    required this.tile,
    required this.tick,
    required this.lit,
    required this.bar,
    required this.button,
    required this.buttonFg,
    required this.line,
    required this.card,
    required this.round,
    required this.edge,
    required this.sheet,
    required this.barrier,
    required this.neo,
    required this.neoSm,
  });
  final ProgressLook look;
  final Color pageTop, pageBottom, heroTop, heroBottom;

  /// Main text (navy / white), muted text, the accent (teal / white).
  final Color navy, grey, teal;

  /// Selected date tile and its text.
  final Color aqua, selFg;
  final Color pill, tile, tick, lit, bar, button, buttonFg, line;

  /// Card and round-button fill, and their light edge (glass only).
  final Color card, round;
  final Color? edge;
  final Color sheet, barrier;
  final List<BoxShadow> neo, neoSm;

  bool get glass => look == ProgressLook.glass;

  /// The CliniQ reference's own colours.
  static const clinic = CqPalette(
    look: ProgressLook.clinic,
    pageTop: Color(0xFFE3ECF1),
    pageBottom: Color(0xFFF8FAFB),
    heroTop: Color(0xFFE4EDF2),
    heroBottom: Color(0xFFC6D6DF),
    navy: Color(0xFF12293A),
    grey: Color(0xFF8A97A3),
    teal: Color(0xFF1B8A9C),
    aqua: Color(0xFFCDEAF0),
    selFg: Color(0xFF1B8A9C),
    pill: Color(0xFFDCEBF2),
    tile: Color(0xFFF2F6F8),
    tick: Color(0xFFC9D3DA),
    lit: Color(0xFF1B8A9C),
    bar: Color(0xFFCDEAF0),
    button: Color(0xFF0F3A4A),
    buttonFg: Colors.white,
    line: Color(0xFFE6ECF0),
    card: Colors.white,
    round: Colors.white,
    edge: null,
    sheet: Colors.white,
    barrier: Color(0x6612293A),
    neo: [
      BoxShadow(color: Color(0xE6FFFFFF), offset: Offset(-4, -4), blurRadius: 12),
      BoxShadow(color: Color(0x1F2B4556), offset: Offset(6, 8), blurRadius: 20),
    ],
    neoSm: [
      BoxShadow(color: Color(0xF2FFFFFF), offset: Offset(-2, -2), blurRadius: 6),
      BoxShadow(color: Color(0x262B4556), offset: Offset(3, 4), blurRadius: 10),
    ],
  );

  /// NowssB glassmorphism: black, frosted panes with a light edge, white.
  static const glassLook = CqPalette(
    look: ProgressLook.glass,
    pageTop: Color(0xFF161618),
    pageBottom: Color(0xFF000000),
    heroTop: Color(0x2EFFFFFF),
    heroBottom: Color(0x0DFFFFFF),
    navy: Colors.white,
    grey: Color(0xA6FFFFFF),
    teal: Colors.white,
    aqua: Color(0xFFE6E7EA),
    selFg: Color(0xFF0B0B0D),
    pill: Color(0x24FFFFFF),
    tile: Color(0x14FFFFFF),
    tick: Color(0x40FFFFFF),
    lit: Colors.white,
    bar: Color(0x33FFFFFF),
    button: Colors.white,
    buttonFg: Color(0xFF0B0B0D),
    line: Color(0x24FFFFFF),
    card: Color(0x17FFFFFF),
    round: Color(0x1FFFFFFF),
    edge: Color(0x38FFFFFF),
    sheet: Color(0xF2141416),
    barrier: Color(0x99000000),
    neo: [
      BoxShadow(color: Color(0x14FFFFFF), offset: Offset(-3, -3), blurRadius: 10),
      BoxShadow(color: Color(0xCC000000), offset: Offset(6, 8), blurRadius: 18),
    ],
    neoSm: [
      BoxShadow(color: Color(0x1AFFFFFF), offset: Offset(-2, -2), blurRadius: 6),
      BoxShadow(color: Color(0xB3000000), offset: Offset(3, 4), blurRadius: 9),
    ],
  );

  static const groveLook = CqPalette(
    look: ProgressLook.clinic,
    pageTop: Color(0xFFF7F6F2),
    pageBottom: Color(0xFFF7F6F2),
    heroTop: kGroveSage,
    heroBottom: kGroveDeep,
    navy: kGroveInk,
    grey: kGroveDeep,
    teal: kGroveDeep,
    aqua: Color(0xFFD7E6D4),
    selFg: kGroveDeep,
    pill: Color(0xFFE7EFE4),
    tile: Color(0xFFF3F6F1),
    tick: Color(0xFFB7CDB6),
    lit: kGroveDeep,
    bar: Color(0xFFD7E6D4),
    button: kGroveDeep,
    buttonFg: kGroveCream,
    line: Color(0xFFD5E2D2),
    card: Colors.white,
    round: Colors.white,
    edge: null,
    sheet: Color(0xFFF7F6F2),
    barrier: Color(0x66173024),
    neo: [
      BoxShadow(color: Color(0xE6FFFFFF), offset: Offset(-4, -4), blurRadius: 12),
      BoxShadow(color: Color(0x1F173024), offset: Offset(6, 8), blurRadius: 20),
    ],
    neoSm: [
      BoxShadow(color: Color(0xF2FFFFFF), offset: Offset(-2, -2), blurRadius: 6),
      BoxShadow(color: Color(0x26173024), offset: Offset(3, 4), blurRadius: 10),
    ],
  );

  static CqPalette forLook(ProgressLook l) =>
      groveOn ? groveLook : (l == ProgressLook.glass ? glassLook : clinic);

  static CqPalette of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<CqScope>()?.palette ?? clinic;

  Border? get border => edge == null ? null : Border.all(color: edge!);
}

class CqScope extends InheritedWidget {
  const CqScope({super.key, required this.palette, required super.child});
  final CqPalette palette;
  @override
  bool updateShouldNotify(CqScope old) => old.palette != palette;
}

const _months = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

class TodayProgressScreen extends StatefulWidget {
  const TodayProgressScreen({super.key, this.center, this.look = ProgressLook.clinic});
  final ProgressCenter? center;

  /// Set by the entry point: the Fashion home passes [ProgressLook.glass].
  final ProgressLook look;

  static Future<void> open(BuildContext context, {ProgressLook look = ProgressLook.clinic}) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => TodayProgressScreen(look: look)));

  @override
  State<TodayProgressScreen> createState() => _TodayProgressScreenState();
}

class _TodayProgressScreenState extends State<TodayProgressScreen> {
  final _body = GlobalKey<_TodayProgressBodyState>();

  @override
  void initState() {
    super.initState();
    ProgressSources.instance.refresh();
  }

  @override
  Widget build(BuildContext context) => CqScope(
        palette: CqPalette.forLook(widget.look),
        child: Builder(builder: _page),
      );

  Widget _page(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      backgroundColor: CqPalette.of(context).pageBottom,
      body: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [CqPalette.of(context).pageTop, CqPalette.of(context).pageBottom]),
            ),
          ),
          if (groveOn) const SculptTreeBackdrop(),
          if (groveOn) const GroveCornerFoliage(),
          SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Column(children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: TodayProgressBody(key: _body, center: widget.center, onBack: () => Navigator.of(context).maybePop()),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(20, 6, 20, 14 + bottom),
                  child: CqStartButton(onTap: () => _body.currentState?.startSession()),
                ),
              ]),
            ),
          ),
          ),
        ],
      ),
    );
  }
}

/// "How this page works" / Details, in plain words. Closes on an outside
/// tap, a swipe down and back.
Future<void> showProgressHowItWorks(BuildContext context, {List<(String, String)> numbers = const []}) {
  final pal = CqPalette.of(context);
  return showModalBottomSheet<void>(
      context: context,
      isDismissible: true,
      enableDrag: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: pal.barrier,
      builder: (context) => CqScope(palette: pal, child: Builder(builder: (context) {
        final bottom = MediaQuery.paddingOf(context).bottom;
        const rows = [
          ('Your photo', 'Your Profile photo with the background taken out. Change it on Profile.'),
          ('Streak', 'Days in a row you finished at least one word.'),
          ('Words', 'Different words you have finished in the player.'),
          ('Coins', 'Your NowssB coins. Tap them to see how to earn and spend.'),
          ('Dates and time', 'Pick a day to see when you practised and for how long.'),
        ];
        return Container(
          key: const ValueKey('progress-how-sheet'),
          padding: EdgeInsets.fromLTRB(22, 10, 22, 22 + bottom),
          decoration: BoxDecoration(
            color: CqPalette.of(context).sheet,
            border: CqPalette.of(context).glass ? Border(top: BorderSide(color: CqPalette.of(context).edge!)) : null,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: CqPalette.of(context).tick, borderRadius: BorderRadius.circular(2)))),
              const SizedBox(height: 16),
              Text('Details', style: TextStyle(color: CqPalette.of(context).navy, fontSize: 20, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text('Your practice at a glance. The numbers fill in by themselves as you practise.',
                  style: TextStyle(color: CqPalette.of(context).grey, fontSize: 13, height: 1.4)),
              if (numbers.isNotEmpty) ...[
                const SizedBox(height: 10),
                for (final n in numbers)
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(border: Border(bottom: BorderSide(color: CqPalette.of(context).line))),
                    child: Row(children: [
                      Expanded(child: Text(n.$1, style: TextStyle(color: CqPalette.of(context).grey, fontSize: 13))),
                      const SizedBox(width: 10),
                      Flexible(child: Text(n.$2, textAlign: TextAlign.right, style: TextStyle(color: CqPalette.of(context).navy, fontSize: 13.5, fontWeight: FontWeight.w700))),
                    ]),
                  ),
              ],
              const SizedBox(height: 6),
              for (final r in rows)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(r.$1, style: TextStyle(color: CqPalette.of(context).navy, fontSize: 14, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 3),
                    Text(r.$2, style: TextStyle(color: CqPalette.of(context).grey, fontSize: 13, height: 1.4)),
                  ]),
                ),
            ]),
          ),
        );
      })),
    );
}

/// The page content (split out so tests can render it without the button).
class TodayProgressBody extends StatefulWidget {
  const TodayProgressBody({super.key, this.center, this.clock, this.onBack});
  final ProgressCenter? center;
  final VoidCallback? onBack;

  /// Tests: a fixed "now".
  final DateTime Function()? clock;

  @override
  State<TodayProgressBody> createState() => _TodayProgressBodyState();
}

class _TodayProgressBodyState extends State<TodayProgressBody> {
  DateTime get _now => (widget.clock ?? DateTime.now)();
  String _name = 'Practitioner';
  late DateTime _day = dateOnly(_now);

  /// Last day of the four shown (moves in steps of four, never past today).
  late DateTime _windowEnd = dateOnly(_now);

  /// Ruler window start, minutes after midnight (null = follow the day).
  int? _rulerStart;

  @override
  void initState() {
    super.initState();
    ProfilePhoto.instance.refresh();
    _loadName();
  }

  Future<void> _loadName() async {
    String? name;
    try {
      final p = await SharedPreferences.getInstance();
      name = p.getString('nowssb_name')?.trim();
    } catch (_) {}
    if (name == null || name.isEmpty) {
      try {
        name = NwsbFirebase.ready ? FirebaseAuth.instance.currentUser?.displayName?.trim() : null;
      } catch (_) {}
    }
    if (mounted && name != null && name.isNotEmpty) setState(() => _name = name!);
  }

  Future<void> startSession() async {
    final nav = Navigator.of(context);
    final lib = ContentStore.instance.library;
    if (lib.isEmpty) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(const SnackBar(content: Text('Pick a few words for your routine first.')));
      ProgressRoutes.goTab(context, 1);
      return;
    }
    // Start on the first word not finished today, so a session moves on.
    final today = dayKey(_now);
    final doneToday = {
      for (final s in PracticeProgress.instance.sessionsSnapshot)
        if (s['date'] == today) '${s['word']}',
    };
    final at = lib.indexWhere((w) => !doneToday.contains(w.word));
    final i = at < 0 ? 0 : at;
    await nav.push(MaterialPageRoute<void>(builder: (_) => PracticePlayerScreen(words: [...lib.skip(i), ...lib.take(i)], title: 'Practice')));
    await ProgressSources.instance.refresh();
  }

  void _open(Widget page) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  void _shiftWindow(int days) {
    final today = dateOnly(_now);
    var end = DateTime(_windowEnd.year, _windowEnd.month, _windowEnd.day + days);
    if (end.isAfter(today)) end = today;
    setState(() {
      _windowEnd = end;
      _day = end;
      _rulerStart = null;
    });
  }

  /// That day's practice as (start, end) minutes after midnight.
  List<(int, int)> _spans(List<Map<String, dynamic>> sessions, DateTime day) {
    final key = dayKey(day);
    final out = <(int, int)>[];
    for (final s in sessions) {
      if (s['date'] != key) continue;
      final at = DateTime.tryParse('${s['completedAt'] ?? ''}')?.toLocal();
      if (at == null) continue;
      final end = at.hour * 60 + at.minute;
      final secs = s['durationSec'];
      final mins = secs is num && secs > 0 ? math.max(1, (secs / 60).round()) : 1;
      out.add((math.max(0, end - mins), end));
    }
    out.sort((a, b) => a.$1.compareTo(b.$1));
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.center ?? ProgressCenter.instance;
    return ListenableBuilder(
      listenable: Listenable.merge([c, PracticeProgress.instance, EconomyMirror.instance, ProfilePhoto.instance]),
      builder: (context, _) {
        final pp = PracticeProgress.instance;
        final items = c.items;
        final done = items.where((e) => e.complete).length;
        final sessions = pp.sessionsSnapshot;
        final practisedDays = {for (final s in sessions) '${s['date']}'};
        final streak = pp.streak;
        final m = EconomyMirror.instance;

        // The selected day.
        final dayK = dayKey(_day);
        var daySecs = 0, dayWords = 0;
        for (final s in sessions) {
          if (s['date'] != dayK) continue;
          dayWords++;
          final d = s['durationSec'];
          if (d is num && d > 0) daySecs += d.round();
        }
        final dayMins = (daySecs / 60).round();
        final spans = _spans(sessions, _day);
        final isToday = _day == dateOnly(_now);
        final dayName = isToday ? 'Today' : '${_weekdays[_day.weekday - 1]} ${_day.day}';
        final daySummary = dayWords == 0
            ? '$dayName \u00b7 no practice${isToday ? ' yet' : ''}'
            : '$dayName \u00b7 $dayWords word${dayWords == 1 ? '' : 's'} \u00b7 $dayMins min';

        // Ruler window: 90 minutes, on the half hour, from the day's first
        // practice (else the current half hour today, else 7:30).
        final nowMin = _now.hour * 60 + _now.minute;
        final follow = spans.isNotEmpty ? spans.first.$1 : (isToday ? nowMin - 30 : 450);
        final rulerStart = (_rulerStart ?? ((follow ~/ 30) * 30)).clamp(0, 24 * 60 - 90);

        final nameParts = _name.split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
        final nameLines = nameParts.length >= 2 ? '${nameParts.first}\n${nameParts.skip(1).join(' ')}' : _name;

        final hero = CqHero(
          name: nameLines,
          subtitle: 'Level ${pp.level} \u00b7 $done of ${items.length} done today',
          streak: streak,
          onBack: widget.onBack,
          onHeart: () => _open(const SavedWordsScreen()),
        );

        final actions = Row(children: [
          Expanded(
            child: CqPill(
              key: const ValueKey('progress-details'),
              onTap: () => showProgressHowItWorks(context, numbers: [
                ('Words finished', '${pp.totalSessions}'),
                ('Different words', '${pp.uniqueWords}'),
                ('Practice time', pp.timeLabel),
                ('This week', pp.weekTimeLabel),
                ('Today', '$done of ${items.length} done'),
              ]),
            ),
          ),
          const SizedBox(width: 14),
          CqRoundButton(key: const ValueKey('progress-listen'), icon: Icons.headphones_rounded, label: 'Listen in the Library', onTap: () => ProgressRoutes.goTab(context, 2)),
          const SizedBox(width: 10),
          CqRoundButton(key: const ValueKey('progress-practice'), icon: Icons.mic_none_rounded, label: 'Practice', onTap: () => ProgressRoutes.goTab(context, 1)),
          const SizedBox(width: 10),
          CqRoundButton(key: const ValueKey('progress-tasks'), icon: Icons.checklist_rounded, label: 'Daily tasks', onTap: () => _open(const DailyTasksPage())),
        ]);

        final stats = CqStatStrip(stats: [
          CqStat(key: const ValueKey('progress-stat-streak'), icon: Icons.local_fire_department_outlined, value: '$streak', label: streak == 1 ? 'Day Streak' : 'Days Streak', onTap: () => ProgressRoutes.goTab(context, 1)),
          CqStat(key: const ValueKey('progress-stat-words'), icon: Icons.menu_book_outlined, value: '${pp.uniqueWords}', label: 'Words Learnt', onTap: () => ProgressRoutes.goTab(context, 1)),
          CqStat(key: const ValueKey('progress-stat-coins'), icon: Icons.toll_outlined, value: '${m.coins}', label: m.uid == null ? 'Coins' : 'Coins Balance', onTap: () => _open(const CoinsScreen())),
        ]);

        final today = dateOnly(_now);
        final days = [for (var i = 3; i >= 0; i--) DateTime(_windowEnd.year, _windowEnd.month, _windowEnd.day - i)];
        final dateCard = CqCard(
          key: const ValueKey('progress-date-card'),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Expanded(child: Text('Select Date', style: TextStyle(color: CqPalette.of(context).navy, fontSize: 16, fontWeight: FontWeight.w700))),
              _Chevron(key: const ValueKey('progress-days-prev'), left: true, onTap: () => _shiftWindow(-4)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(_months[_day.month - 1], key: ValueKey('progress-month'), style: TextStyle(color: CqPalette.of(context).navy, fontSize: 13.5, fontWeight: FontWeight.w600)),
              ),
              _Chevron(key: const ValueKey('progress-days-next'), left: false, onTap: _windowEnd.isBefore(today) ? () => _shiftWindow(4) : null),
            ]),
            const SizedBox(height: 14),
            Row(children: [
              for (var i = 0; i < days.length; i++) ...[
                if (i > 0) const SizedBox(width: 10),
                Expanded(
                  child: CqDateTile(
                    key: ValueKey('progress-day-${dayKey(days[i])}'),
                    day: days[i],
                    selected: days[i] == _day,
                    practised: practisedDays.contains(dayKey(days[i])),
                    onTap: () => setState(() {
                      _day = days[i];
                      _rulerStart = null;
                    }),
                  ),
                ),
              ],
            ]),
            const SizedBox(height: 12),
            Text(daySummary, key: ValueKey('progress-day-summary'), style: TextStyle(color: CqPalette.of(context).grey, fontSize: 12.5, fontWeight: FontWeight.w600)),
          ]),
        );

        final timeCard = CqCard(
          key: const ValueKey('progress-time-card'),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Expanded(child: Text('Select Time', style: TextStyle(color: CqPalette.of(context).navy, fontSize: 16, fontWeight: FontWeight.w700))),
              Text(dayMins > 0 || dayWords > 0 ? '$dayMins min practised' : 'Nothing yet',
                  key: ValueKey('progress-time-total'), style: TextStyle(color: CqPalette.of(context).teal, fontSize: 12.5, fontWeight: FontWeight.w700)),
            ]),
            const SizedBox(height: 14),
            CqTickRuler(
              start: rulerStart,
              spans: spans,
              onShift: (d) => setState(() => _rulerStart = (rulerStart + d).clamp(0, 24 * 60 - 90)),
            ),
          ]),
        );

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            hero,
            const SizedBox(height: 18),
            Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: actions),
            const SizedBox(height: 18),
            stats,
            const SizedBox(height: 16),
            dateCard,
            const SizedBox(height: 16),
            timeCard,
          ]),
        );
      },
    );
  }
}

/// The top card: back and heart, streak chip, two-line name and subtitle
/// on the left, the person cut out on the right.
class CqHero extends StatelessWidget {
  const CqHero({super.key, required this.name, required this.subtitle, required this.streak, this.onBack, required this.onHeart});
  final String name;
  final String subtitle;
  final int streak;
  final VoidCallback? onBack;
  final VoidCallback onHeart;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(32);
    return LayoutBuilder(builder: (context, box) {
      final scale = MediaQuery.textScalerOf(context).scale(1);
      final h = math.max((box.maxWidth * 0.86).clamp(290.0, 380.0), 250 + 60 * scale);
      return Container(
        key: const ValueKey('progress-hero'),
        height: h,
        decoration: BoxDecoration(borderRadius: r, boxShadow: CqPalette.of(context).neo),
        foregroundDecoration: BoxDecoration(borderRadius: r, border: CqPalette.of(context).border),
        child: ClipRRect(
          borderRadius: r,
          child: Stack(fit: StackFit.expand, children: [
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [CqPalette.of(context).heroTop, CqPalette.of(context).heroBottom]),
              ),
            ),
            Positioned(
              right: -box.maxWidth * 0.04,
              bottom: 0,
              top: 54,
              width: box.maxWidth * 0.6,
              child: const ProgressCutoutPhoto(),
            ),
            Positioned(
              left: 16,
              top: 16,
              child: CqRoundButton(key: const ValueKey('progress-back'), icon: Icons.chevron_left_rounded, label: 'Back', onTap: onBack ?? () => Navigator.of(context).maybePop()),
            ),
            Positioned(
              right: 16,
              top: 16,
              child: CqRoundButton(key: const ValueKey('progress-heart'), icon: Icons.favorite_border_rounded, label: 'Saved words', onTap: onHeart),
            ),
            Positioned(
              left: 22,
              bottom: 26,
              width: box.maxWidth * 0.42,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Container(
                  key: const ValueKey('progress-streak-chip'),
                  padding: const EdgeInsets.fromLTRB(8, 4, 10, 4),
                  decoration: BoxDecoration(color: CqPalette.of(context).round, border: CqPalette.of(context).border, borderRadius: BorderRadius.circular(999), boxShadow: CqPalette.of(context).neoSm),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    IconlyIcon(Icons.star_rounded, size: 15, color: CqPalette.of(context).teal),
                    const SizedBox(width: 3),
                    Flexible(
                      child: Text('$streak', maxLines: 1, style: TextStyle(color: CqPalette.of(context).navy, fontSize: 12.5, fontWeight: FontWeight.w700)),
                    ),
                  ]),
                ),
                const SizedBox(height: 12),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(name,
                      key: const ValueKey('progress-name'),
                      style: TextStyle(color: CqPalette.of(context).navy, fontSize: 28, fontWeight: FontWeight.w800, height: 1.12)),
                ),
                const SizedBox(height: 6),
                Text(subtitle,
                    key: const ValueKey('progress-status'),
                    maxLines: 3,
                    style: TextStyle(color: CqPalette.of(context).grey, fontSize: 12, fontWeight: FontWeight.w500, height: 1.3)),
              ]),
            ),
          ]),
        ),
      );
    });
  }
}

/// The profile photo with its background removed, or the prebuilt avatar
/// (already cut). While a photo is being cut, or when it cannot be, the
/// photo sits in a soft round fade.
class ProgressCutoutPhoto extends StatefulWidget {
  const ProgressCutoutPhoto({super.key});
  @override
  State<ProgressCutoutPhoto> createState() => _ProgressCutoutPhotoState();
}

class _ProgressCutoutPhotoState extends State<ProgressCutoutPhoto> {
  CutoutSource? _source;
  String? _cut;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    ProfilePhoto.instance.addListener(_sync);
    _sync();
  }

  @override
  void dispose() {
    ProfilePhoto.instance.removeListener(_sync);
    super.dispose();
  }

  bool _same(CutoutSource? a, CutoutSource b) => switch ((a, b)) {
        (CutoutDefault(), CutoutDefault()) => true,
        (CutoutPhoto(filePath: final p1, url: final u1), CutoutPhoto(filePath: final p2, url: final u2)) => p1 == p2 && u1 == u2,
        _ => false,
      };

  void _sync() {
    final s = currentCutoutSource();
    if (_same(_source, s)) return;
    setState(() {
      _source = s;
      _cut = null;
      _failed = false;
    });
    if (s is CutoutPhoto) {
      PhotoCutout.instance.cutout(filePath: s.filePath, url: s.url).then((path) {
        if (!mounted || !_same(_source, s)) return;
        setState(() {
          _cut = path;
          _failed = path == null;
        });
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _source;
    if (s == null || s is CutoutDefault) {
      return Image.asset(
        kDefaultAvatarCutAsset,
        key: const ValueKey('progress-cutout-default'),
        fit: BoxFit.contain,
        alignment: Alignment.bottomCenter,
      );
    }
    final p = s as CutoutPhoto;
    final cut = _cut;
    if (cut != null) {
      return Image.file(
        File(cut),
        key: const ValueKey('progress-cutout-photo'),
        fit: BoxFit.contain,
        alignment: Alignment.bottomCenter,
        errorBuilder: (_, __, ___) => _fade(_original(p)),
      );
    }
    return KeyedSubtree(
      key: ValueKey(_failed ? 'progress-cutout-fade' : 'progress-cutout-wait'),
      child: _fade(_original(p)),
    );
  }

  ImageProvider _original(CutoutPhoto p) {
    final f = p.filePath;
    if (f != null) return f.startsWith('assets/') ? AssetImage(f) : FileImage(File(f)) as ImageProvider;
    return NetworkImage(p.url!);
  }

  /// Fallback: the photo in a soft circle that fades into the card.
  Widget _fade(ImageProvider image) => Align(
        alignment: const Alignment(0, 0.2),
        child: FractionallySizedBox(
          widthFactor: 0.9,
          child: AspectRatio(
            aspectRatio: 1,
            child: ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (rect) => const RadialGradient(
                colors: [Colors.white, Colors.white, Color(0x00FFFFFF)],
                stops: [0, 0.62, 1],
              ).createShader(rect),
              child: ClipOval(child: Image(image: image, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Image.asset(kDefaultAvatarCutAsset, fit: BoxFit.contain))),
            ),
          ),
        ),
      );
}

/// Pale-blue "Details" pill with an info mark.
class CqPill extends StatelessWidget {
  const CqPill({super.key, required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: 'Details',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            AppHaptics.light();
            onTap();
          },
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(color: CqPalette.of(context).pill, border: CqPalette.of(context).border, borderRadius: BorderRadius.circular(999), boxShadow: CqPalette.of(context).neoSm),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              IconlyIcon(Icons.info_outline_rounded, size: 18, color: CqPalette.of(context).navy),
              SizedBox(width: 8),
              Flexible(child: Text('Details', maxLines: 1, style: TextStyle(color: CqPalette.of(context).navy, fontSize: 14, fontWeight: FontWeight.w700))),
            ]),
          ),
        ),
      );
}

/// Round white button with the soft neumorphic light.
class CqRoundButton extends StatefulWidget {
  const CqRoundButton({super.key, required this.icon, required this.label, required this.onTap, this.size = 46});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final double size;
  @override
  State<CqRoundButton> createState() => _CqRoundButtonState();
}

class _CqRoundButtonState extends State<CqRoundButton> {
  var _down = false;
  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: widget.label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => _set(true),
          onTapCancel: () => _set(false),
          onTapUp: (_) => _set(false),
          onTap: () {
            AppHaptics.light();
            widget.onTap();
          },
          child: AnimatedScale(
            scale: _down ? 0.92 : 1,
            duration: const Duration(milliseconds: 110),
            child: Container(
              width: widget.size,
              height: widget.size,
              decoration: BoxDecoration(color: CqPalette.of(context).round, border: CqPalette.of(context).border, shape: BoxShape.circle, boxShadow: CqPalette.of(context).neoSm),
              child: IconlyIcon(widget.icon, size: widget.size * 0.46, color: CqPalette.of(context).navy),
            ),
          ),
        ),
      );
}

class CqCard extends StatelessWidget {
  const CqCard({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
        decoration: BoxDecoration(color: CqPalette.of(context).card, border: CqPalette.of(context).border, borderRadius: BorderRadius.circular(26), boxShadow: CqPalette.of(context).neo),
        child: child,
      );
}

class CqStat {
  const CqStat({required this.key, required this.icon, required this.value, required this.label, required this.onTap});
  final Key key;
  final IconData icon;
  final String value;
  final String label;
  final VoidCallback onTap;
}

/// White strip, three stats with thin dividers.
class CqStatStrip extends StatelessWidget {
  const CqStatStrip({super.key, required this.stats});
  final List<CqStat> stats;
  @override
  Widget build(BuildContext context) => Container(
        key: const ValueKey('progress-stats'),
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 6),
        decoration: BoxDecoration(color: CqPalette.of(context).card, border: CqPalette.of(context).border, borderRadius: BorderRadius.circular(24), boxShadow: CqPalette.of(context).neo),
        child: IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (var i = 0; i < stats.length; i++) ...[
              if (i > 0) VerticalDivider(width: 1, thickness: 1, color: CqPalette.of(context).line, indent: 4, endIndent: 4),
              Expanded(
                child: Semantics(
                  button: true,
                  label: '${stats[i].value} ${stats[i].label}',
                  child: GestureDetector(
                    key: stats[i].key,
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      AppHaptics.light();
                      stats[i].onTap();
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        IconlyIcon(stats[i].icon, size: 22, color: CqPalette.of(context).navy),
                        const SizedBox(height: 6),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(stats[i].value, maxLines: 1, style: TextStyle(color: CqPalette.of(context).teal, fontSize: 18, fontWeight: FontWeight.w800)),
                        ),
                        const SizedBox(height: 2),
                        Text(stats[i].label, textAlign: TextAlign.center, maxLines: 2, style: TextStyle(color: CqPalette.of(context).grey, fontSize: 11.5, fontWeight: FontWeight.w500, height: 1.25)),
                      ]),
                    ),
                  ),
                ),
              ),
            ],
          ]),
        ),
      );
}

class _Chevron extends StatelessWidget {
  const _Chevron({super.key, required this.left, this.onTap});
  final bool left;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap == null
            ? null
            : () {
                AppHaptics.light();
                onTap!();
              },
        child: SizedBox(
          width: 32,
          height: 32,
          child: IconlyIcon(left ? Icons.chevron_left_rounded : Icons.chevron_right_rounded, size: 22, color: onTap == null ? CqPalette.of(context).tick : CqPalette.of(context).navy),
        ),
      );
}

/// Number over weekday; the selected one light aqua with teal text.
class CqDateTile extends StatelessWidget {
  const CqDateTile({super.key, required this.day, required this.selected, required this.practised, required this.onTap});
  final DateTime day;
  final bool selected;
  final bool practised;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final fg = selected ? CqPalette.of(context).selFg : CqPalette.of(context).navy;
    return Semantics(
      button: true,
      selected: selected,
      label: '${_weekdays[day.weekday - 1]} ${day.day}${practised ? ', practised' : ''}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          AppHaptics.light();
          onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: selected ? CqPalette.of(context).aqua : CqPalette.of(context).tile,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('${day.day}', style: TextStyle(color: fg, fontSize: 18, fontWeight: FontWeight.w800, height: 1.1)),
            const SizedBox(height: 3),
            Text(_weekdays[day.weekday - 1], maxLines: 1, style: TextStyle(color: selected ? CqPalette.of(context).selFg : CqPalette.of(context).grey, fontSize: 12, fontWeight: FontWeight.w600)),
            const SizedBox(height: 5),
            Container(width: 5, height: 5, decoration: BoxDecoration(shape: BoxShape.circle, color: practised ? (selected ? CqPalette.of(context).selFg : CqPalette.of(context).teal) : Colors.transparent)),
          ]),
        ),
      ),
    );
  }
}

String _clock(int minutes) {
  final h = (minutes ~/ 60) % 24;
  final m = minutes % 60;
  final h12 = h % 12 == 0 ? 12 : h % 12;
  return '$h12:${m.toString().padLeft(2, '0')}';
}

/// 90 minutes of vertical ticks (every 3 minutes), the practised minutes
/// under a teal bar, times on the half hour below. Drag sideways to move by
/// half an hour.
class CqTickRuler extends StatelessWidget {
  const CqTickRuler({super.key, required this.start, required this.spans, required this.onShift});
  final int start;
  final List<(int, int)> spans;
  final ValueChanged<int> onShift;

  static const span = 90;
  static const step = 3;

  bool _lit(int minute) => spans.any((s) => minute >= s.$1 && minute <= s.$2);

  @override
  Widget build(BuildContext context) {
    const ticks = span ~/ step + 1;
    // The teal bar: the practised range inside the window.
    final inside = spans.where((s) => s.$2 >= start && s.$1 <= start + span).toList();
    final barFrom = inside.isEmpty ? null : math.max(start, inside.map((s) => s.$1).reduce(math.min));
    final barTo = inside.isEmpty ? null : math.min(start + span, inside.map((s) => s.$2).reduce(math.max));
    return GestureDetector(
      key: const ValueKey('progress-ruler'),
      behavior: HitTestBehavior.opaque,
      onHorizontalDragEnd: (d) {
        final v = d.primaryVelocity ?? 0;
        if (v.abs() < 50) return;
        onShift(v < 0 ? 30 : -30);
      },
      child: LayoutBuilder(builder: (context, box) {
        final w = box.maxWidth;
        double x(int minute) => (minute - start) / span * w;
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(
            height: 56,
            child: Stack(clipBehavior: Clip.none, children: [
              if (barFrom != null && barTo != null)
                Positioned(
                  left: x(barFrom) - 4,
                  width: math.max(10, x(barTo) - x(barFrom) + 8),
                  top: 4,
                  bottom: 4,
                  child: Container(
                    key: const ValueKey('progress-ruler-bar'),
                    decoration: BoxDecoration(color: CqPalette.of(context).bar, borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              Positioned.fill(
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  for (var i = 0; i < ticks; i++)
                    Container(
                      width: 2,
                      height: i % 10 == 0 ? 36 : (i % 5 == 0 ? 28 : 20),
                      decoration: BoxDecoration(
                        color: _lit(start + i * step) ? CqPalette.of(context).lit : CqPalette.of(context).tick,
                        borderRadius: BorderRadius.circular(1),
                      ),
                    ),
                ]),
              ),
            ]),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 18 * MediaQuery.textScalerOf(context).scale(1),
            child: Stack(children: [
              for (var i = 0; i < 4; i++)
                Align(
                  alignment: Alignment(-1 + 2 * i / 3, 0),
                  child: Text(_clock(start + i * 30),
                      maxLines: 1,
                      style: TextStyle(color: CqPalette.of(context).grey, fontSize: 12, fontWeight: FontWeight.w600)),
                ),
            ]),
          ),
        ]);
      }),
    );
  }
}

/// Full-width dark navy-teal pill.
class CqStartButton extends StatelessWidget {
  const CqStartButton({super.key, required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: 'Start practice',
        child: GestureDetector(
          key: const ValueKey('progress-start'),
          behavior: HitTestBehavior.opaque,
          onTap: () {
            AppHaptics.light();
            onTap();
          },
          child: Container(
            constraints: const BoxConstraints(minHeight: 58),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            decoration: BoxDecoration(
              color: CqPalette.of(context).button,
              borderRadius: BorderRadius.circular(999),
              boxShadow: [BoxShadow(color: CqPalette.of(context).glass ? const Color(0x33FFFFFF) : const Color(0x400F3A4A), offset: const Offset(0, 10), blurRadius: 22)],
            ),
            child: Text('Start practice', style: TextStyle(color: CqPalette.of(context).buttonFg, fontSize: 16, fontWeight: FontWeight.w700)),
          ),
        ),
      );
}
