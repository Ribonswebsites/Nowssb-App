/// Full-screen NowssB quotes calendar, laid out like the Payrix liquid-glass
/// week screen: pale flow backdrop, translucent glass panel, week strip,
/// inset frosted quote list, and a floating glass nav.
library;

import 'dart:math' as math;
import 'dart:ui' show ColorFilter, ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_liquid_glass_plus/flutter_liquid_glass.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';

import '../data/app_haptics.dart';
import '../data/settings.dart';
import '../features/economy/reward_fx.dart' show reportEarn;
import '../widgets/nwsb_icon.dart';
import 'notifications_sheet.dart';
import 'player_settings.dart';
import 'practice.dart';
import 'sound_library.dart';
import 'store.dart';
import 'subscription.dart';
import 'ultra/ultra_notes.dart';

const _kQuoteMarks = 'nwsb_quote_marks';

const _months = <String>[
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];
const _monthsShort = <String>[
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
  'Dec',
];
const _weekdays = <String>[
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];
const _weekdaysShort = <String>['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

const _coral = Color(0xFFFF5A62);
const _ink = Color(0xFF1C2428);
const _muted = Color(0xFF8B969C);
const _teal = Color(0xFF2A9A86);
const _flowBg = 'assets/images/quotes_calendar_flow_bg.jpg';
const _flowLoop = 'assets/flutter_video/quotes_calendar_flow_loop.mp4';
const _markAsset = 'assets/brand/calendar_logo.png';
const _flowAlign = Alignment.center;
const _rowIcons = <String>[
  'assets/images/quotes_cal/row_quote.png',
  'assets/images/quotes_cal/row_heart.png',
  'assets/images/quotes_cal/row_save.png',
  'assets/images/quotes_cal/row_sun.png',
  'assets/images/quotes_cal/row_wave.png',
  'assets/images/quotes_cal/row_cal.png',
  'assets/images/quotes_cal/row_leaf.png',
];

bool get _inWidgetTest =>
    WidgetsBinding.instance.runtimeType.toString().contains('TestWidgetsFlutterBinding');

/// Liquid-glass shaders need Impeller. Skia, web, and widget tests keep the
/// frosted fallback so the calendar still draws when the shader cannot load.
bool get _liquidShaderSupported =>
    !_inWidgetTest && ImageFilter.isShaderFilterSupported;

String quoteDayKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

DateTime? _parseDayKey(String key) {
  final p = key.split('-');
  if (p.length != 3) return null;
  final y = int.tryParse(p[0]);
  final m = int.tryParse(p[1]);
  final d = int.tryParse(p[2]);
  if (y == null || m == null || d == null) return null;
  return DateTime(y, m, d);
}

Future<({Set<String> likes, Set<String> saves})> readQuoteMarks() async {
  final p = await SharedPreferences.getInstance();
  final raw = p.getStringList(_kQuoteMarks) ?? const <String>[];
  final likes = <String>{};
  final saves = <String>{};
  for (final item in raw) {
    final i = item.indexOf('|');
    if (i <= 0) continue;
    final day = item.substring(0, i);
    final kind = item.substring(i + 1);
    if (kind == 'like') likes.add(day);
    if (kind == 'save') saves.add(day);
  }
  return (likes: likes, saves: saves);
}

Future<void> writeQuoteMarks(Set<String> likes, Set<String> saves) async {
  final p = await SharedPreferences.getInstance();
  await p.setStringList(_kQuoteMarks, [
    for (final d in likes) '$d|like',
    for (final d in saves) '$d|save',
  ]);
}

String quoteLineFor(DateTime day) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final live = Settings.instance.liveQuote.trim();
  if (_dateOnly(day) == today && live.isNotEmpty) {
    return Settings.instance.todayQuote;
  }
  return Settings.instance.quoteFor(day);
}

String _dotDate(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${(d.year % 100).toString().padLeft(2, '0')}';

TextStyle _outfit({
  required double size,
  FontWeight weight = FontWeight.w400,
  Color color = Colors.white,
  double? height,
  double? spacing,
}) =>
    TextStyle(
      fontFamily: 'Outfit',
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      letterSpacing: spacing,
      fontStyle: FontStyle.normal,
      decoration: TextDecoration.none,
    );

/// Full-screen NowssB quote calendar (Your month).
class NowssbQuoteCalendarPage extends StatelessWidget {
  const NowssbQuoteCalendarPage({super.key});

  @override
  Widget build(BuildContext context) => const QuoteCalendarSheet();
}

/// Opens the quote calendar from home, the menu, or the quotes page.
void openNowssbQuoteCalendar(BuildContext context) {
  precacheImage(const AssetImage(_flowBg), context);
  precacheImage(const AssetImage(_markAsset), context);
  showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Calendar',
    barrierColor: const Color(0x33000000),
    transitionDuration: const Duration(milliseconds: 380),
    pageBuilder: (_, __, ___) => const NowssbQuoteCalendarPage(),
    transitionBuilder: (_, anim, __, child) {
      final t = Curves.easeOutCubic.transform(anim.value);
      return Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, (1 - t) * 28),
          child: Transform.scale(
            scale: 0.94 + 0.06 * t,
            child: child,
          ),
        ),
      );
    },
  );
}

enum _QuoteTab { all, saved, liked }

/// The quotes calendar surface. Public so tests can pump it directly.
class QuoteCalendarSheet extends StatefulWidget {
  const QuoteCalendarSheet({super.key});

  @override
  State<QuoteCalendarSheet> createState() => _QuoteCalendarSheetState();
}

class _QuoteCalendarSheetState extends State<QuoteCalendarSheet> {
  late DateTime _selected;
  Set<String> _likes = {};
  Set<String> _saves = {};
  _QuoteTab _tab = _QuoteTab.all;
  DateTime? _openQuote;

  @override
  void initState() {
    super.initState();
    _selected = _dateOnly(DateTime.now());
    _load();
  }

  Future<void> _load() async {
    final marks = await readQuoteMarks();
    if (!mounted) return;
    setState(() {
      _likes = marks.likes;
      _saves = marks.saves;
    });
  }

  Future<void> _toggle(String kind, DateTime day) async {
    AppHaptics.selection();
    final id = quoteDayKey(day);
    final set = kind == 'like' ? _likes : _saves;
    final turningOn = !set.contains(id);
    if (turningOn) {
      set.add(id);
      final today = _dateOnly(DateTime.now());
      if (_dateOnly(day) == today) reportEarn('quote');
    } else {
      set.remove(id);
    }
    await writeQuoteMarks(_likes, _saves);
    if (mounted) setState(() {});
  }

  void _pick(DateTime d) {
    final next = _dateOnly(d);
    if (quoteDayKey(next) == quoteDayKey(_selected) && _openQuote == null) {
      return;
    }
    AppHaptics.selection();
    setState(() {
      _selected = next;
      if (_tab != _QuoteTab.all) {
        // Keep the chosen day even when a filter hid it; switching back to
        // All shows the week around it.
      }
    });
  }

  void _shift(int days) {
    _pick(DateTime(_selected.year, _selected.month, _selected.day + days));
  }

  DateTime _dayOffset(int i) =>
      DateTime(_selected.year, _selected.month, _selected.day + i);

  void _close() {
    AppHaptics.selection();
    Navigator.of(context).maybePop();
  }

  void _openFullQuote(DateTime day) {
    AppHaptics.selection();
    setState(() {
      _selected = _dateOnly(day);
      _openQuote = _dateOnly(day);
    });
  }

  void _closeFullQuote() {
    AppHaptics.selection();
    setState(() => _openQuote = null);
  }

  List<DateTime> _rows() {
    switch (_tab) {
      case _QuoteTab.all:
        return [for (var i = -3; i <= 3; i++) _dayOffset(i)];
      case _QuoteTab.saved:
        final days = [
          for (final k in _saves)
            if (_parseDayKey(k) != null) _parseDayKey(k)!,
        ]..sort((a, b) => b.compareTo(a));
        return days;
      case _QuoteTab.liked:
        final days = [
          for (final k in _likes)
            if (_parseDayKey(k) != null) _parseDayKey(k)!,
        ]..sort((a, b) => b.compareTo(a));
        return days;
    }
  }

  void _openInsidePages() {
    AppHaptics.selection();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        void go(Widget page) {
          Navigator.of(ctx).pop();
          Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => page),
          );
        }

        Widget row(String mark, String title, String sub, VoidCallback onTap) {
          return ListTile(
            leading: NwsbIcon(mark, color: _ink, size: 22),
            title: Text(
              title,
              style: _outfit(size: 16, weight: FontWeight.w600, color: _ink),
            ),
            subtitle: Text(
              sub,
              style: _outfit(size: 13, weight: FontWeight.w300, color: _muted),
            ),
            trailing: Text(
              'Open',
              style: _outfit(size: 13, weight: FontWeight.w600, color: _ink),
            ),
            onTap: onTap,
          );
        }

        return Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: _LiquidGlass(
            radius: 28,
            blur: 26,
            tint: const Color(0xE6FFFFFF),
            child: SafeArea(
              top: false,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(ctx).size.height * 0.72,
                ),
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    const SizedBox(height: 10),
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0x331C2428),
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Pages inside NowssB',
                          style: _outfit(
                            size: 18,
                            weight: FontWeight.w600,
                            color: _ink,
                          ),
                        ),
                      ),
                    ),
                    row(NwsbMarks.stories, 'Notes calendar',
                        'See notes by the day you wrote them',
                        () => go(const NotesCalendarPage())),
                    row(NwsbMarks.thought, 'My Notes',
                        'Plans, pictures, reflections',
                        () => go(const UltraNotesPage())),
                    row(NwsbMarks.sun, 'Practice', "Today's session",
                        () => go(const PracticeScreen())),
                    row(NwsbMarks.discover, 'Sound library',
                        'Tones and frequencies',
                        () => go(const SoundLibraryScreen())),
                    row(NwsbMarks.feed, 'Store', 'Words, meanings and eBooks',
                        () => go(const StoreScreen())),
                    row(NwsbMarks.gear, 'Player settings',
                        'Equalizer, clock, quality',
                        () => go(const PlayerSettingsScreen())),
                    row(NwsbMarks.bell, 'Notifications', 'Reminders and updates',
                        () {
                      Navigator.of(ctx).pop();
                      showNotificationsSheet(context);
                    }),
                    row(NwsbMarks.shield, 'Subscription', 'Plans and access',
                        () => go(const SubscriptionScreen())),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _openMore() {
    AppHaptics.selection();
    final id = quoteDayKey(_selected);
    final liked = _likes.contains(id);
    final saved = _saves.contains(id);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        Widget action(String label, VoidCallback onTap) {
          return ListTile(
            title: Text(
              label,
              style: _outfit(size: 16, weight: FontWeight.w500, color: _ink),
            ),
            onTap: () {
              Navigator.of(ctx).pop();
              onTap();
            },
          );
        }

        return Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: _LiquidGlass(
            radius: 28,
            blur: 26,
            tint: const Color(0xE6FFFFFF),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 8),
                  action(liked ? 'Unlike this quote' : 'Like this quote',
                      () => _toggle('like', _selected)),
                  action(saved ? 'Remove from saved' : 'Save this quote',
                      () => _toggle('save', _selected)),
                  action('Read the full quote', () => _openFullQuote(_selected)),
                  action('Copy quote', () async {
                    await Clipboard.setData(
                        ClipboardData(text: quoteLineFor(_selected)));
                    if (!mounted) return;
                    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                      const SnackBar(
                        behavior: SnackBarBehavior.floating,
                        content: Text('Quote copied'),
                      ),
                    );
                  }),
                  action('Jump to today', () => _pick(DateTime.now())),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final size = mq.size;
    final tablet = size.shortestSide >= 600;
    final side = tablet
        ? math.max(28.0, (size.width - 430) / 2)
        : math.max(18.0, size.width * 0.055);
    final headerTop = mq.padding.top + 6;
    const navH = 62.0;
    final navBottom = math.max(12.0, mq.padding.bottom + 8);
    final panelTop = headerTop + 50;
    final panelBottom = navBottom + navH + 12;
    final panelW = size.width - side * 2;
    final panelH = math.max(280.0, size.height - panelTop - panelBottom);

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          const Positioned.fill(child: _FlowBackdrop(live: true)),
          Positioned.fill(
            child: GestureDetector(
              key: const ValueKey('quotes-cal-scrim'),
              behavior: HitTestBehavior.opaque,
              onTap: () {
                if (_openQuote != null) {
                  _closeFullQuote();
                } else {
                  Navigator.of(context).maybePop();
                }
              },
            ),
          ),
          Positioned(
            top: headerTop,
            left: side,
            right: side,
            height: 44,
            child: _header(),
          ),
          Positioned(
            top: panelTop,
            left: side,
            width: panelW,
            height: panelH,
            child: _panel(panelW, panelH),
          ),
          Positioned(
            left: side,
            right: side,
            bottom: navBottom,
            height: navH,
            child: _bottomNav(),
          ),
          if (_openQuote != null) _quoteOverlay(_openQuote!),
        ],
      ),
    );
  }

  Widget _header() {
    return Row(
      children: [
        Image.asset(
          _markAsset,
          key: const ValueKey('quotes-cal-logo'),
          height: 34,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.high,
        ),
        const SizedBox(width: 8),
        Text(
          'NowssB',
          style: _outfit(
            size: 20,
            weight: FontWeight.w500,
            color: const Color(0xF8FFFFFF),
            spacing: 0.1,
          ).copyWith(
            shadows: const [
              Shadow(
                color: Color(0x6608141C),
                blurRadius: 10,
                offset: Offset(0, 1),
              ),
            ],
          ),
        ),
        const Spacer(),
        Semantics(
          button: true,
          label: 'Pages inside NowssB',
          child: GestureDetector(
            key: const ValueKey('quotes-cal-pages'),
            behavior: HitTestBehavior.opaque,
            onTap: _openInsidePages,
            child: _GlassCircle(
              size: 40,
              child: CustomPaint(painter: _MenuPainter()),
            ),
          ),
        ),
      ],
    );
  }

  Widget _panel(double panelW, double panelH) {
    final radius = (panelW * 0.105).clamp(32.0, 42.0);
    final days = [for (var i = -3; i <= 3; i++) _dayOffset(i)];
    final bandH = (panelH * 0.072).clamp(44.0, 52.0);
    final inset = (panelW * 0.034).clamp(10.0, 14.0);

    return GestureDetector(
      onHorizontalDragEnd: (d) {
        final v = d.primaryVelocity ?? 0;
        if (v < -250) _shift(1);
        if (v > 250) _shift(-1);
      },
        child: _LiquidGlass(
        radius: radius,
        blur: 12,
        tint: const Color(0x06FFFFFF),
        shader: true,
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(panelW * 0.07, 16, panelW * 0.045, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${_months[_selected.month - 1]} ${_selected.day}',
                      key: const ValueKey('quotes-cal-title'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _outfit(
                        size: 22,
                        weight: FontWeight.w300,
                        color: const Color(0xF5FFFFFF),
                        spacing: -0.2,
                      ),
                    ),
                  ),
                  _closeButton(34),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Row(
                children: [
                  for (final d in days)
                    Expanded(
                      child: Text(
                        _weekdaysShort[d.weekday - 1],
                        textAlign: TextAlign.center,
                        style: _outfit(
                          size: 12,
                          weight: FontWeight.w300,
                          color: _liquidShaderSupported
                            ? const Color(0xF2FFFFFF)
                            : const Color(0xFF243036),
                        ).copyWith(
                          shadows: const [
                            Shadow(
                              color: Color(0x6608141C),
                              blurRadius: 6,
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: _LiquidGlass(
                radius: bandH / 2,
                blur: 8,
                tint: const Color(0x12FFFFFF),
                shader: true,
                shadow: false,
                rim: 0.62,
                thickness: 12,
                refraction: 1.18,
                frostFallback: false,
                child: SizedBox(
                  height: bandH,
                  child: Row(
                    children: [
                      for (final d in days) Expanded(child: _dayCell(d, bandH)),
                    ],
                  ),
                ),
              ),
            ),
            SizedBox(height: inset + 2),
            Expanded(
              child: Padding(
                padding: EdgeInsets.fromLTRB(inset, 0, inset, inset),
                child: _quoteCard(radius - 6),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _closeButton(double d) {
    return Semantics(
      button: true,
      label: 'Close',
      child: GestureDetector(
        key: const ValueKey('quotes-cal-close'),
        behavior: HitTestBehavior.opaque,
        onTap: _close,
        child: _GlassCircle(
          size: d,
          frost: false,
          child: CustomPaint(
            size: Size(d, d),
            painter: _ThinXPainter(
              color: _liquidShaderSupported
                  ? const Color(0xFFFFFFFF)
                  : const Color(0xFF243036),
            ),
          ),
        ),
      ),
    );
  }

  Widget _dayCell(DateTime d, double bandH) {
    final on = quoteDayKey(d) == quoteDayKey(_selected);
    final dot = math.min(bandH * 0.68, 32.0);
    return Semantics(
      button: true,
      selected: on,
      label: '${_weekdays[d.weekday - 1]} ${d.day} ${_months[d.month - 1]}',
      child: GestureDetector(
        key: ValueKey('quotes-cal-day-${quoteDayKey(d)}'),
        behavior: HitTestBehavior.opaque,
        onTap: () => _pick(d),
        child: Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            width: dot,
            height: dot,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: on ? _coral : Colors.transparent,
              boxShadow: on
                  ? const [
                      BoxShadow(
                        color: Color(0x66FF5A62),
                        blurRadius: 10,
                        offset: Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            child: Text(
              '${d.day}',
              style: _outfit(
                size: 13,
                weight: on ? FontWeight.w500 : FontWeight.w400,
                color: on
                    ? Colors.white
                    : (_liquidShaderSupported
                        ? const Color(0xF7FFFFFF)
                        : const Color(0xFF243036)),
              ).copyWith(
                shadows: on || !_liquidShaderSupported
                    ? null
                    : const [
                        Shadow(
                          color: Color(0xB308141C),
                          blurRadius: 6,
                        ),
                      ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _quoteCard(double radius) {
    final rows = _rows();
    final title = switch (_tab) {
      _QuoteTab.all => 'Quotes',
      _QuoteTab.saved => 'Saved',
      _QuoteTab.liked => 'Liked',
    };
    final cardRadius = radius.clamp(22.0, 32.0);
    return CustomPaint(
      foregroundPainter: _GlassRimPainter(radius: cardRadius, strength: 0.72),
      child: ClipRRect(
      borderRadius: BorderRadius.circular(cardRadius),
      child: BackdropFilter(
        filter: ImageFilter.compose(
          outer: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          inner: const ColorFilter.matrix(<double>[
            1.12, 0, 0, 0, 0,
            0, 1.12, 0, 0, 0,
            0, 0, 1.12, 0, 0,
            0, 0, 0, 1, 0,
          ]),
        ),
        child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(cardRadius),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xC8FFFFFF),
              Color(0xB8FBFEFF),
              Color(0xA8FFFFFF),
            ],
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x14081C28),
              blurRadius: 22,
            ),
          ],
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 10, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      key: const ValueKey('quotes-cal-card-title'),
                      style: _outfit(
                        size: 22,
                        weight: FontWeight.w500,
                        color: _ink,
                      ),
                    ),
                  ),
                  Semantics(
                    button: true,
                    label: 'Quote actions',
                    child: GestureDetector(
                      key: const ValueKey('quotes-cal-more'),
                      behavior: HitTestBehavior.opaque,
                      onTap: _openMore,
                      child: const Padding(
                        padding: EdgeInsets.all(8),
                        child: _MoreDots(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: rows.isEmpty
                  ? _emptyFilter()
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
                      itemCount: rows.length,
                      itemBuilder: (context, i) => _quoteRow(rows[i]),
                    ),
            ),
          ],
        ),
        ),
      ),
      ),
    );
  }

  Widget _emptyFilter() {
    final line = _tab == _QuoteTab.saved
        ? 'Saved quotes will sit here.'
        : 'Liked quotes will sit here.';
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          line,
          textAlign: TextAlign.center,
          style: _outfit(size: 15, weight: FontWeight.w400, color: _muted),
        ),
      ),
    );
  }

  Widget _quoteRow(DateTime d) {
    final id = quoteDayKey(d);
    final quote = quoteLineFor(d);
    final liked = _likes.contains(id);
    final saved = _saves.contains(id);
    final selected = id == quoteDayKey(_selected);
    final right = liked
        ? 'Liked'
        : saved
            ? 'Saved'
            : _weekdaysShort[d.weekday - 1];
    final rightColor = liked
        ? _coral
        : saved
            ? _teal
            : _muted;
    return GestureDetector(
      key: ValueKey('quotes-cal-row-$id'),
      behavior: HitTestBehavior.opaque,
      onTap: () => _openFullQuote(d),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 52,
        margin: const EdgeInsets.only(bottom: 2),
        padding: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          color: selected ? const Color(0x142A6F86) : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
                border: Border.all(color: const Color(0x14000000)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x14000000),
                    blurRadius: 6,
                    offset: Offset(0, 1),
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: Image.asset(
                _rowIcons[d.weekday - 1],
                fit: BoxFit.cover,
                filterQuality: FilterQuality.medium,
                errorBuilder: (_, __, ___) => Center(
                  child: Text(
                    '${d.day}',
                    style: _outfit(
                      size: 13,
                      weight: FontWeight.w500,
                      color: _ink,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                quote,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _outfit(
                  size: 14.5,
                  weight: FontWeight.w400,
                  color: _ink,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              _dotDate(d),
              style: _outfit(
                size: 12,
                weight: FontWeight.w300,
                color: _muted,
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 48,
              child: Text(
                right,
                textAlign: TextAlign.right,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _outfit(
                  size: 12.5,
                  weight: FontWeight.w500,
                  color: rightColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bottomNav() {
    return _LiquidGlass(
      radius: 32,
      blur: 10,
      tint: const Color(0x08FFFFFF),
      shader: true,
      thickness: 16,
      refraction: 1.22,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
        child: Row(
          children: [
            _navSlot(
              tab: _QuoteTab.all,
              mark: NwsbMarks.feed,
              label: 'All',
              keyName: 'quotes-cal-tab-all',
            ),
            _navSlot(
              tab: _QuoteTab.saved,
              mark: NwsbMarks.stories,
              label: 'Saved',
              keyName: 'quotes-cal-tab-saved',
            ),
            _navSlot(
              tab: _QuoteTab.liked,
              mark: NwsbMarks.quote,
              label: 'Liked',
              keyName: 'quotes-cal-tab-liked',
            ),
            Semantics(
              button: true,
              label: 'More pages',
              child: GestureDetector(
                key: const ValueKey('quotes-cal-nav-more'),
                behavior: HitTestBehavior.opaque,
                onTap: _openInsidePages,
                child: const SizedBox(
                  width: 48,
                  height: 48,
                  child: Center(
                    child: NwsbIcon(
                      NwsbMarks.gear,
                      size: 22,
                      color: Color(0xF2FFFFFF),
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

  Widget _navSlot({
    required _QuoteTab tab,
    required String mark,
    required String label,
    required String keyName,
  }) {
    final on = _tab == tab;
    return Expanded(
      child: Semantics(
        button: true,
        selected: on,
        label: label,
        child: GestureDetector(
          key: ValueKey(keyName),
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (_tab == tab) return;
            AppHaptics.selection();
            setState(() => _tab = tab);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            height: 48,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            decoration: BoxDecoration(
              color: on ? Colors.white : Colors.transparent,
              borderRadius: BorderRadius.circular(24),
              boxShadow: on
                  ? const [
                      BoxShadow(
                        color: Color(0x1A081C28),
                        blurRadius: 10,
                        offset: Offset(0, 3),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                NwsbIcon(
                  mark,
                  size: 20,
                  color: on ? _ink : const Color(0xF2FFFFFF),
                ),
                if (on) ...[
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _outfit(
                        size: 13,
                        weight: FontWeight.w600,
                        color: _ink,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _quoteOverlay(DateTime day) {
    final id = quoteDayKey(day);
    final quote = quoteLineFor(day);
    final liked = _likes.contains(id);
    final saved = _saves.contains(id);
    return Positioned.fill(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _closeFullQuote,
        child: ColoredBox(
          color: const Color(0x33081418),
          child: Center(
            child: GestureDetector(
              onTap: () {},
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: _LiquidGlass(
                  radius: 28,
                  blur: 28,
                  tint: const Color(0xF2FFFFFF),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${_weekdays[day.weekday - 1]}, ${day.day} ${_monthsShort[day.month - 1]}',
                                style: _outfit(
                                  size: 13,
                                  weight: FontWeight.w400,
                                  color: _muted,
                                ),
                              ),
                            ),
                            GestureDetector(
                              key: const ValueKey('quotes-cal-quote-close'),
                              onTap: _closeFullQuote,
                              child: Text(
                                'Close',
                                style: _outfit(
                                  size: 13,
                                  weight: FontWeight.w500,
                                  color: _ink,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          quote,
                          key: ValueKey('quotes-cal-quote-$id'),
                          style: _outfit(
                            size: 20,
                            weight: FontWeight.w400,
                            height: 1.35,
                            color: _ink,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            _quietAction(
                              liked ? 'Liked' : 'Like',
                              liked,
                              () => _toggle('like', day),
                              'quotes-cal-like',
                            ),
                            const SizedBox(width: 18),
                            _quietAction(
                              saved ? 'Saved' : 'Save',
                              saved,
                              () => _toggle('save', day),
                              'quotes-cal-save',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _quietAction(String label, bool on, VoidCallback tap, String key) {
    return GestureDetector(
      key: ValueKey(key),
      behavior: HitTestBehavior.opaque,
      onTap: tap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Text(
          label,
          style: _outfit(
            size: 14,
            weight: on ? FontWeight.w600 : FontWeight.w400,
            color: on ? const Color(0xFF1A4A58) : const Color(0xFF6A7C84),
          ),
        ),
      ),
    );
  }
}

class _FlowStill extends StatelessWidget {
  const _FlowStill();

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      _flowBg,
      fit: BoxFit.cover,
      alignment: _flowAlign,
      filterQuality: FilterQuality.high,
      gaplessPlayback: true,
    );
  }
}

/// Scales and lifts the flow art so the orange glow sits behind the week
/// strip, matching the Payrix reference after perspective correction.
class _LiftedFlow extends StatelessWidget {
  const _LiftedFlow({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;
        const scale = 1.08;
        const lift = 0.04;
        return ClipRect(
          child: Transform.translate(
            offset: Offset(0, -h * lift),
            child: OverflowBox(
              alignment: Alignment.topCenter,
              minWidth: w,
              maxWidth: w,
              minHeight: h * scale,
              maxHeight: h * scale,
              child: child,
            ),
          ),
        );
      },
    );
  }
}

class _FlowBackdrop extends StatelessWidget {
  const _FlowBackdrop({this.live = false});
  final bool live;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: Color(0xFFE6EAED)),
        if (live && !_inWidgetTest)
          const _FlowLoop()
        else
          const _LiftedFlow(
            child: _FlowStill(),
          ),
        const IgnorePointer(child: CustomPaint(painter: _FlowGlossPainter())),
      ],
    );
  }
}

/// One muted looping backdrop. The still stays underneath so the first
/// frame is never blank, and the decoder is released with the page.
class _FlowLoop extends StatefulWidget {
  const _FlowLoop();

  @override
  State<_FlowLoop> createState() => _FlowLoopState();
}

class _FlowLoopState extends State<_FlowLoop> {
  VideoPlayerController? _controller;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    final c = VideoPlayerController.asset(_flowLoop);
    try {
      await c.initialize();
      await c.setLooping(true);
      await c.setVolume(0);
      await c.play();
      if (!mounted) {
        await c.dispose();
        return;
      }
      setState(() => _controller = c);
    } catch (_) {
      await c.dispose();
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    return _LiftedFlow(
      child: Stack(
        fit: StackFit.expand,
        children: [
          const _FlowStill(),
          if (c != null && c.value.isInitialized)
            FittedBox(
              fit: BoxFit.cover,
              alignment: _flowAlign,
              child: SizedBox(
                width: c.value.size.width,
                height: c.value.size.height,
                child: VideoPlayer(c),
              ),
            ),
        ],
      ),
    );
  }
}

/// Extra specular streaks so the blue form reads as glossy liquid, not a flat photo.
class _FlowGlossPainter extends CustomPainter {
  const _FlowGlossPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final gloss = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0x33FFFFFF),
          Color(0x00FFFFFF),
          Color(0x1AFFFFFF),
        ],
        stops: [0.0, 0.42, 1.0],
      ).createShader(Offset.zero & size);
    final path = Path()
      ..moveTo(size.width * 0.02, size.height * 0.08)
      ..quadraticBezierTo(
        size.width * 0.18,
        size.height * 0.22,
        size.width * 0.08,
        size.height * 0.48,
      )
      ..quadraticBezierTo(
        size.width * 0.02,
        size.height * 0.62,
        size.width * 0.12,
        size.height * 0.78,
      );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width * 0.035
        ..strokeCap = StrokeCap.round
        ..color = const Color(0x33FFFFFF)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
    canvas.drawRect(Offset.zero & size, gloss..blendMode = BlendMode.softLight);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Saturation lift so the backdrop keeps its colour after the frost.
const _glassSaturation = ColorFilter.matrix(<double>[
  1.18, 0, 0, 0, 0,
  0, 1.18, 0, 0, 0,
  0, 0, 1.18, 0, 0,
  0, 0, 0, 1, 0,
]);

ImageFilter _frostFilter(double blur) => ImageFilter.compose(
      outer: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
      inner: _glassSaturation,
    );

class _LiquidGlass extends StatelessWidget {
  const _LiquidGlass({
    required this.child,
    required this.radius,
    this.blur = 26,
    this.tint = const Color(0x18FFFFFF),
    this.shader = false,
    this.shadow = true,
    this.rim = 1,
    this.thickness = 26,
    this.refraction = 1.32,
    this.frostFallback = true,
  });

  final Widget child;
  final double radius;
  final double blur;
  final Color tint;
  final bool shader;
  final bool shadow;
  final double rim;
  final double thickness;
  final double refraction;
  final bool frostFallback;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    final useShader = shader && _liquidShaderSupported;
    // Keep labels and SVG marks above the glass. Rasterizing them into the
    // liquid-glass layer smears the nav icons on Impeller.
    final surface = useShader
        ? LiquidGlass.withOwnLayer(
            fake: false,
            shape: LiquidRoundedSuperellipse(borderRadius: radius),
            settings: LiquidGlassSettings(
              thickness: thickness,
              blur: blur,
              glassColor: tint,
              lightIntensity: 0.78,
              refractiveIndex: refraction,
              saturation: 1.32,
              chromaticAberration: 0.012,
              ambientStrength: 0.12,
            ),
            child: const SizedBox.expand(),
          )
        : frostFallback
            ? BackdropFilter(
                filter: _frostFilter(blur),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color.lerp(tint, Colors.white, 0.02)!,
                        tint,
                        Color.lerp(tint, const Color(0x10D7F3F8), 0.06)!,
                      ],
                    ),
                  ),
                  child: const SizedBox.expand(),
                ),
              )
            : DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      Color.lerp(tint, Colors.white, 0.08)!,
                      tint,
                      Color.lerp(tint, const Color(0x10D7F3F8), 0.04)!,
                    ],
                  ),
                ),
                child: const SizedBox.expand(),
              );
    final glass = ClipRRect(
      borderRadius: r,
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          Positioned.fill(child: surface),
          child,
        ],
      ),
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: r,
        boxShadow: shadow
            ? const [
                BoxShadow(
                  color: Color(0x14081C28),
                  blurRadius: 36,
                  spreadRadius: -4,
                ),
              ]
            : null,
      ),
      child: CustomPaint(
        foregroundPainter: _GlassRimPainter(radius: radius, strength: rim),
        child: glass,
      ),
    );
  }
}

class _GlassRimPainter extends CustomPainter {
  const _GlassRimPainter({required this.radius, this.strength = 1});
  final double radius;
  final double strength;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(0.7, 0.7, size.width - 1.4, size.height - 1.4);
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));
    Color lit(int alpha) => Color.fromARGB((alpha * strength).round().clamp(0, 255), 255, 255, 255);

    // Thickness sits just inside the edge so the rim reads as glass, not a flat outline.
    final thickness = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          lit(0x55),
          lit(0x10),
          lit(0x08),
          lit(0x2A),
        ],
      ).createShader(rect);
    canvas.drawRRect(rrect.deflate(1.2), thickness);

    final rim = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..shader = SweepGradient(
        center: Alignment.center,
        startAngle: -0.9,
        colors: [
          lit(0xF2),
          lit(0x48),
          lit(0x14),
          lit(0xC4),
          lit(0x1C),
          lit(0xF2),
        ],
        stops: const [0.0, 0.18, 0.42, 0.58, 0.82, 1.0],
      ).createShader(rect);
    canvas.drawRRect(rrect, rim);

    // Soft inner glow stays on the rim. A wide blur washed out the close button.
    final glow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.6)
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          lit(0x3A),
          lit(0x00),
          lit(0x18),
        ],
      ).createShader(rect);
    canvas.drawRRect(rrect.deflate(2.2), glow);
  }

  @override
  bool shouldRepaint(covariant _GlassRimPainter oldDelegate) =>
      oldDelegate.radius != radius || oldDelegate.strength != strength;
}

class _GlassCircle extends StatelessWidget {
  const _GlassCircle({
    required this.size,
    required this.child,
    this.frost = true,
  });
  final double size;
  final Widget child;
  final bool frost;

  @override
  Widget build(BuildContext context) {
    final useShader = _liquidShaderSupported;
    final body = SizedBox(
      width: size,
      height: size,
      child: child,
    );
    return DecoratedBox(
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Color(0x12081C28),
            blurRadius: 18,
          ),
        ],
      ),
      child: CustomPaint(
        foregroundPainter: _GlassRimPainter(radius: size / 2),
        child: ClipOval(
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: useShader
                    ? LiquidGlass.withOwnLayer(
                        fake: false,
                        shape: LiquidRoundedSuperellipse(
                          borderRadius: size / 2,
                        ),
                        settings: const LiquidGlassSettings(
                          thickness: 18,
                          blur: 14,
                          glassColor: Color(0x14FFFFFF),
                          lightIntensity: 0.7,
                          refractiveIndex: 1.22,
                          saturation: 1.25,
                          chromaticAberration: 0.008,
                        ),
                        child: const SizedBox.expand(),
                      )
                    : frost
                        ? BackdropFilter(
                            filter: _frostFilter(14),
                            child: const ColoredBox(
                              color: Color(0x14FFFFFF),
                              child: SizedBox.expand(),
                            ),
                          )
                        : const ColoredBox(color: Color(0x28FFFFFF)),
              ),
              body,
            ],
          ),
        ),
      ),
    );
  }
}

class _MoreDots extends StatelessWidget {
  const _MoreDots();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 3; i++)
          Container(
            width: 4.5,
            height: 4.5,
            margin: EdgeInsets.only(left: i == 0 ? 0 : 3.5),
            decoration: const BoxDecoration(
              color: Color(0xFF2A3338),
              shape: BoxShape.circle,
            ),
          ),
      ],
    );
  }
}

class _ThinXPainter extends CustomPainter {
  const _ThinXPainter({this.color = const Color(0xFFFFFFFF)});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final a = size.width * 0.16;
    final shade = Paint()
      ..color = const Color(0x9908141C)
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2);
    final p = Paint()
      ..color = color
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(c + Offset(-a, -a), c + Offset(a, a), shade);
    canvas.drawLine(c + Offset(a, -a), c + Offset(-a, a), shade);
    canvas.drawLine(c + Offset(-a, -a), c + Offset(a, a), p);
    canvas.drawLine(c + Offset(a, -a), c + Offset(-a, a), p);
  }

  @override
  bool shouldRepaint(covariant _ThinXPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _MenuPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xF2FFFFFF)
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    final cx = size.width / 2;
    final cy = size.height / 2;
    canvas.drawLine(Offset(cx - 7, cy - 5), Offset(cx + 7, cy - 5), p);
    canvas.drawLine(Offset(cx - 7, cy), Offset(cx + 7, cy), p);
    canvas.drawLine(Offset(cx - 7, cy + 5), Offset(cx + 3, cy + 5), p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
