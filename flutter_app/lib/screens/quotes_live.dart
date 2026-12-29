/// "Today quotes to live by" tab, the week page, and the admin editor.
library;

import 'package:nowssb/widgets/nowssb_icon.dart';
import '../features/economy/reward_fx.dart' show reportEarn;
import '../shell/tablet.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:cloud_firestore/cloud_firestore.dart' hide Settings;
import '../data/app_control.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_thinking_orbs/flutter_thinking_orbs.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../widgets/home_orb_card.dart';
import '../widgets/nwsb_icon.dart';
import '../data/app_haptics.dart';
import '../data/firebase.dart';
import '../data/settings.dart';
import '../media/quote_film.dart';
import '../theme/grove.dart';
import '../widgets/app_thinking_loader.dart';
import '../widgets/colored_split_promo_banner.dart';
import '../widgets/glass_wrap.dart';
import '../widgets/home_skin.dart';
import '../widgets/neumorphic.dart';
import '../widgets/scroll_progress_rail.dart';
import 'notifications_sheet.dart';
import 'player_settings.dart';
import 'practice.dart';
import 'sound_library.dart';
import 'store.dart';
import 'subscription.dart';
import 'ultra/ultra_notes.dart';
import '../admin/layout/layout_sections.dart';
import '../admin/template/editable.dart';

const _days = <String>[
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

const _kBuddhaQuote =
    'Without a weapon in hand, the enlightened Mahaveer Buddha guided the world, not by the sword, but by the power of Natural Origin Words';

const _kQuoteMarks = 'nwsb_quote_marks';
const _kHomeQuoteHidden = 'nwsb_home_quote_hidden_day';
const _kDailyQuoteShown = 'nwsb_daily_quote_popup_v4';

/// Notifications wait until this day's quote has opened or been skipped.
class DailyQuoteGate {
  DailyQuoteGate._();
  static final done = ValueNotifier<bool>(false);
}

String _dayKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

Future<({Set<String> likes, Set<String> saves})> _readMarks() async {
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

Future<void> _writeMarks(Set<String> likes, Set<String> saves) async {
  final p = await SharedPreferences.getInstance();
  await p.setStringList(_kQuoteMarks, [
    for (final d in likes) '$d|like',
    for (final d in saves) '$d|save',
  ]);
}

class LiveQuoteTab extends StatefulWidget {
  const LiveQuoteTab({super.key});

  @override
  State<LiveQuoteTab> createState() => _LiveQuoteTabState();
}

class _LiveQuoteTabState extends State<LiveQuoteTab> {
  var _hidden = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    final day = p.getString(_kHomeQuoteHidden);
    if (!mounted) return;
    setState(() => _hidden = day == _dayKey(DateTime.now()));
  }

  Future<void> _hide() async {
    setState(() => _hidden = true);
    final p = await SharedPreferences.getInstance();
    await p.setString(_kHomeQuoteHidden, _dayKey(DateTime.now()));
  }

  @override
  Widget build(BuildContext context) {
    if (_hidden) return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: Settings.instance,
      builder: (context, _) {
        final live = Settings.instance.liveQuote.trim();
        final quote = live.isNotEmpty ? live : _kBuddhaQuote;
        final inner = Container(
          decoration: BoxDecoration(
            color: const Color(0xFF0B0B12),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 28, 8),
                child: GestureDetector(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const QuotesWeekScreen()),
                  ),
                  behavior: HitTestBehavior.opaque,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const EditableLabel('quotes_live.LiveQuoteTab',
                              'Today quotes to live by',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Color(0xFFE8D5A3),
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              quote,
                              maxLines: 4,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13.5,
                                height: 1.25,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                top: 4,
                right: 4,
                child: GestureDetector(
                  onTap: _hide,
                  behavior: HitTestBehavior.opaque,
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: IconlyIcon(Icons.close_rounded, color: Colors.white, size: 18),
                  ),
                ),
              ),
            ],
          ),
        );
        final normal = HomeSkinScope.of(context) == HomeSkin.normal;
        final banner = Dismissible(
          key: const ValueKey('home-today-quote'),
          direction: DismissDirection.horizontal,
          onDismissed: (_) => _hide(),
          child: normal
              ? Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
                  child: NeuCard(
                    padding: const EdgeInsets.all(8),
                    radius: 24,
                    child: inner,
                  ),
                )
              : GlassWrap(
                  margin: const EdgeInsets.fromLTRB(16, 6, 16, 0),
                  padding: const EdgeInsets.all(8),
                  child: inner,
                ),
        );
        return banner;
      },
    );
  }
}

class QuotesWeekScreen extends StatefulWidget {
  const QuotesWeekScreen({super.key});

  @override
  State<QuotesWeekScreen> createState() => _QuotesWeekScreenState();
}

class _QuotesWeekScreenState extends State<QuotesWeekScreen> {
  final _rail = ScrollController();
  final _thought = TextEditingController();
  final _daysPager = PageController(viewportFraction: 0.46);
  List<_SharedLine> _remote = const [];

  @override
  void initState() {
    super.initState();
    _loadThoughts();
  }

  @override
  void dispose() {
    _rail.dispose();
    _thought.dispose();
    _daysPager.dispose();
    super.dispose();
  }

  /// Same dark glass on Normal and Fashion. Not a second skin.
  bool get _neu => false;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = now.weekday - 1;
    final last = (today + 6) % 7;
    final ink = _neu ? const Color(0xFF2B2D33) : Colors.white;
    final bg = _neu ? const Color(0xFFECEEF2) : const Color(0xFF07060C);
    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: Settings.instance,
          builder: (context, _) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 6, 16, 0),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.maybePop(context),
                        icon: IconlyIcon(Icons.arrow_back_rounded, color: ink),
                      ),
                      Expanded(
                        child: EditableLabel('quotes_live.QuotesWeekScreen',
                          "Today's Quotes",
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: ink,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: _openMonth,
                        icon: IconlyIcon(Icons.edit_outlined, color: ink),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  child: Text(
                    'Today · ${_days[today]}    Last day · ${_days[last]}',
                    style: TextStyle(
                      color: _neu ? const Color(0xFF6B7280) : const Color(0xB3FFFFFF),
                      fontSize: 13,
                    ),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_neu) ...[
                          ScrollProgressRail(controller: _rail),
                          const SizedBox(width: 8),
                        ],
                        Expanded(
                          child: ListView(
                            controller: _rail,
                            // Server-driven order (Admin → UI Editor); bundled order by default.
                            children: layoutIndexed(context, 'quotes', const {
                              0: ('promo', 'Top banner'),
                              1: ('calendar', 'This week'),
                              3: ('quotes', 'Quotes of the week'),
                              5: ('promo2', 'Practice banner'),
                              7: ('share', 'Share'),
                              9: ('more', 'More to open'),
                            }, [
                              ColoredSplitPromoBanner(
                                spec: SplitPromoExtras.at(
                                  4,
                                  onTap: () => _push(const PracticeScreen()),
                                ),
                                margin: const EdgeInsets.only(bottom: 36),
                              ),
                              _calendarStrip(),
                              const SizedBox(height: 8),
                              const _WeekQuotesBox(),
                              const SizedBox(height: 8),
                              ColoredSplitPromoBanner(
                                spec: SplitPromoExtras.at(
                                  8,
                                  onTap: () => _push(const PracticeScreen()),
                                ),
                                margin: EdgeInsets.zero,
                              ),
                              const SizedBox(height: 8),
                              _shareBox(),
                              const SizedBox(height: 12),
                              _blackOption(
                                'Practice',
                                'Open today’s session',
                                () => _push(const PracticeScreen()),
                              ),
                              _blackOption(
                                'Sound Library',
                                'Hear the frequency',
                                () => _push(const SoundLibraryScreen()),
                              ),
                              _blackOption(
                                'The Store',
                                'Words and meanings',
                                () => _push(const StoreScreen()),
                              ),
                              _blackOption(
                                'Player settings',
                                'Equalizer, clock, quality',
                                () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => const PlayerSettingsScreen(),
                                  ),
                                ),
                              ),
                              _blackOption(
                                'Subscription',
                                'Free, then 50% off',
                                () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => const SubscriptionScreen(),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 24),
                            ]),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  void _push(Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  Widget _skin(Widget child) {
    if (_neu) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: NeuCard(
          padding: const EdgeInsets.all(6),
          radius: 18,
          elevation: NwsbElevation.sm,
          child: child,
        ),
      );
    }
    return GlassWrap(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(6),
      child: child,
    );
  }

  Widget _dayCard(int i, {required int today, required int last, bool big = false}) {
    final shown = i == today && Settings.instance.liveQuote.trim().isNotEmpty
        ? Settings.instance.liveQuote
        : Settings.instance.quoteFor(_dateForWeekday(i + 1));
    final tag = i == today
        ? 'Today'
        : i == last
            ? 'Last day'
            : null;
    return _skin(Container(
      padding: EdgeInsets.fromLTRB(12, big ? 16 : 10, 12, big ? 16 : 10),
      decoration: BoxDecoration(
        color: const Color(0xFF0B0B12),
        borderRadius: BorderRadius.circular(big ? 20 : 16),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      _days[i],
                      style: TextStyle(
                        color: const Color(0xFFE8D5A3),
                        fontWeight: FontWeight.w800,
                        fontSize: big ? 16 : 13,
                      ),
                    ),
                    if (tag != null) ...[
                      const SizedBox(width: 8),
                      Text(
                        tag,
                        style: TextStyle(color: Colors.white, fontSize: big ? 13 : 11),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  shown,
                  maxLines: big ? 4 : 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: big ? 18 : 13,
                    height: 1.3,
                    fontWeight: big ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ));
  }

  DateTime _dateForWeekday(int weekday) {
    final now = DateTime.now();
    return now.add(Duration(days: weekday - now.weekday));
  }

  static const _strip = <(String, Color)>[
    ('assets/store/nowssb-store-mark.png', Color(0xFFE07A32)),
    ('assets/store/nowssb-store-mark.png', Color(0xFF7C4DFF)),
    ('assets/store/nowssb-store-mark.png', Color(0xFF2EC4B6)),
    ('assets/store/nowssb-store-mark.png', Color(0xFFE85D9A)),
    ('assets/store/nowssb-store-mark.png', Color(0xFFD4A017)),
    ('assets/store/nowssb-store-mark.png', Color(0xFFE67E22)),
    ('assets/store/nowssb-store-mark.png', Color(0xFF3D8BDB)),
  ];

  Widget _calendarStrip() {
    final ink = _neu ? const Color(0xFF2B2D33) : Colors.white;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
          child: EditableLabel('quotes_live.QuotesWeekScreen',
            'This week',
            style: TextStyle(color: ink, fontSize: 18, fontWeight: FontWeight.w800),
          ),
        ),
        SizedBox(
          height: 156,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: 7,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (_, i) {
              final art = _strip[i];
              final wide = i == 0;
              return GestureDetector(
                onTap: _openCalendar,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: SizedBox(
                    width: wide ? 228 : 132,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        ColoredBox(color: art.$2),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(6, 8, 6, 28),
                          child: EditableImage.asset(
                            art.$1,
                            fit: BoxFit.contain,
                            alignment: Alignment.bottomCenter,
                            slot: 'quotes_live.QuotesWeekScreen',
                          ),
                        ),
                        Positioned(
                          left: 10,
                          right: 8,
                          bottom: 8,
                          child: Text(
                            _days[i],
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  void _openMonth() => openNowssbQuoteCalendar(context);

  void _openCalendar() => _openMonth();

  Widget _otherDays(int today) {
    final order = <int>[
      for (var i = today - 1; i >= 0; i--) i,
      for (var i = today + 1; i < 7; i++) i,
    ];
    final last = (today + 6) % 7;
    return SizedBox(
      height: 300,
      child: PageView.builder(
        controller: _daysPager,
        scrollDirection: Axis.vertical,
        itemCount: order.length,
        itemBuilder: (context, index) {
          return AnimatedBuilder(
            animation: _daysPager,
            builder: (context, child) {
              var delta = 0.0;
              if (_daysPager.hasClients && _daysPager.position.haveDimensions) {
                delta = (_daysPager.page ?? index.toDouble()) - index;
              }
              final tilt = (delta * 0.85).clamp(-0.9, 0.9);
              return Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.0016)
                  ..rotateX(tilt)
                  ..translateByDouble(0, 0, -delta.abs() * 40, 1),
                child: Opacity(opacity: (1 - delta.abs() * 0.35).clamp(0.45, 1), child: child),
              );
            },
            child: _dayCard(order[index], today: today, last: last),
          );
        },
      ),
    );
  }

  Future<void> _loadThoughts() async {
    if (!NwsbFirebase.ready) return;
    try {
      final snap = await FirebaseFirestore.instance
          .collection('posts')
          .where('visibility', isEqualTo: 'public')
          .limit(40)
          .get();
      final out = <_SharedLine>[];
      for (final doc in snap.docs) {
        final data = doc.data();
        if (data['kind'] != 'thought') continue;
        final text = (data['text'] ?? '').toString().trim();
        if (text.isEmpty) continue;
        out.add(_SharedLine((data['displayName'] ?? 'NowssB').toString(), text));
      }
      if (mounted) setState(() => _remote = out);
    } catch (_) {}
  }

  Future<void> _shareThought() async {
    final text = _thought.text.trim();
    if (text.isEmpty) return;
    final stop = AppControl.instance.blockFor('community');
    if (stop != null) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(behavior: SnackBarBehavior.floating, content: Text(stop)));
      return;
    }
    await Settings.instance.addSharedThought(text);
    var shared = false;
    if (NwsbFirebase.ready) {
      try {
        final user = FirebaseAuth.instance.currentUser;
        if (user != null) {
          await FirebaseFirestore.instance.collection('posts').add({
            'uid': user.uid,
            'visibility': 'public',
            'kind': 'thought',
            'text': text,
            'displayName': (user.displayName ?? '').trim().isEmpty
                ? 'NowssB'
                : user.displayName,
            'createdAt': FieldValue.serverTimestamp(),
          });
          shared = true;
          await _loadThoughts();
        }
      } catch (_) {}
    }
    if (!mounted) return;
    _thought.clear();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          shared
              ? 'Shared with everyone.'
              : 'Saved on this phone. Sign in to share it with everyone.',
        ),
      ),
    );
  }

  Widget _shareBox() {
    final mine = Settings.instance.sharedThoughts;
    return _skin(Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      decoration: BoxDecoration(
        color: const Color(0xFF0B0B12),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const EditableLabel('quotes_live.QuotesWeekScreen',
            'Share your thoughts',
            style: TextStyle(
              color: Color(0xFFE8D5A3),
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 4),
          const EditableLabel('quotes_live.QuotesWeekScreen',
            'The day’s quotes are written by us. Type a line of your own and share it with everyone.',
            style: TextStyle(color: Color(0xB3FFFFFF), fontSize: 12, height: 1.3),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _thought,
            minLines: 1,
            maxLines: 3,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: 'Type a quote',
              hintStyle: const TextStyle(color: Color(0x66FFFFFF)),
              filled: true,
              fillColor: const Color(0xFF14121A),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
          const SizedBox(height: 10),
          GestureDetector(
            onTap: _shareThought,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 12),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFFE8D5A3),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const EditableLabel('quotes_live.QuotesWeekScreen',
                'Share your thoughts',
                style: TextStyle(
                  color: Color(0xFF1A1A2E),
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          if (mine.isNotEmpty || _remote.isNotEmpty) const SizedBox(height: 12),
          for (final line in mine.take(4))
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(line, style: const TextStyle(color: Colors.white, height: 1.3)),
            ),
          for (final line in _remote.take(6))
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                '${line.name} · ${line.text}',
                style: const TextStyle(color: Color(0xB3FFFFFF), height: 1.3),
              ),
            ),
        ],
      ),
    ));
  }

  Widget _blackOption(String title, String sub, VoidCallback onTap) {
    return _skin(GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
          decoration: BoxDecoration(
            color: const Color(0xFF0B0B12),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    EditableLabel('quotes_live.QuotesWeekScreen',
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                    EditableLabel('quotes_live.QuotesWeekScreen',
                      sub,
                      style: const TextStyle(color: Color(0xB3FFFFFF), fontSize: 12),
                    ),
                  ],
                ),
              ),
              const IconlyIcon(Icons.chevron_right, color: Color(0xFFE8D5A3)),
            ],
          ),
        ),
    ));
  }
}

class _WeekQuotesBox extends StatefulWidget {
  const _WeekQuotesBox();

  @override
  State<_WeekQuotesBox> createState() => _WeekQuotesBoxState();
}

class _WeekQuotesBoxState extends State<_WeekQuotesBox> {
  Set<String> _likes = {};
  Set<String> _saves = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final marks = await _readMarks();
    if (!mounted) return;
    setState(() {
      _likes = marks.likes;
      _saves = marks.saves;
    });
  }

  Future<void> _toggle(String kind) async {
    final id = _dayKey(DateTime.now());
    final set = kind == 'like' ? _likes : _saves;
    if (set.contains(id)) {
      set.remove(id);
    } else {
      set.add(id);
      // Liked or saved today's quote: the daily quote task (server-capped).
      reportEarn('quote');
    }
    await _writeMarks(_likes, _saves);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = now.weekday - 1;
    final id = _dayKey(now);
    final live = Settings.instance.liveQuote.trim();
    final headline = (today == DateTime.thursday - 1 && live.isEmpty)
        ? _kBuddhaQuote
        : (live.isNotEmpty && today == now.weekday - 1
            ? Settings.instance.todayQuote
            : Settings.instance.quoteFor(now));
    return GlassWrap(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(8),
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
        decoration: BoxDecoration(
          color: const Color(0xFF0B0B12),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${_days[today]} · Today',
                        style: const TextStyle(
                          color: Color(0xFFE8D5A3),
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 6),
                      EditableLabel('quotes_live.WeekQuotesBox',
                        headline,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          height: 1.25,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _mark('Like', Icons.favorite_border, _likes.contains(id), () => _toggle('like')),
                const SizedBox(width: 8),
                _mark('Save', Icons.bookmark_border, _saves.contains(id), () => _toggle('save')),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _mark(String label, IconData icon, bool on, VoidCallback tap) {
    return GestureDetector(
      onTap: tap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: on ? const Color(0xFFE8D5A3) : const Color(0xFF14121A),
          borderRadius: BorderRadius.circular(99),
        ),
        child: Row(
          children: [
            IconlyIcon(icon, size: 16, color: on ? const Color(0xFF1A1A2E) : Colors.white),
            const SizedBox(width: 6),
            EditableLabel('quotes_live.WeekQuotesBox',
              label,
              style: TextStyle(
                color: on ? const Color(0xFF1A1A2E) : Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Full-screen NowssB quote calendar (Your month).
class NowssbQuoteCalendarPage extends StatelessWidget {
  const NowssbQuoteCalendarPage({super.key});

  @override
  Widget build(BuildContext context) => const _QuoteMonthSheet();
}

/// Opens the quote calendar from home, the menu, or the quotes page.
void openNowssbQuoteCalendar(BuildContext context) {
  precacheImage(
    const AssetImage('assets/images/quotes_calendar_flow_bg.jpg'),
    context,
  );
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

/// Expanded Quotes Calendar, laid out like Instagram DeCVR68jBEg slide 1
/// (the phone screen): a NowssB header with a frosted round button, then a
/// tall airy glass card over a sky-blue curve and a soft orange glow.
/// "Month day", a ringed close button, seven weekday names, a soft date
/// band with the chosen day in a small coral circle, and a near-white
/// quote card flush with the glass sides and bottom.
class _QuoteMonthSheet extends StatefulWidget {
  const _QuoteMonthSheet();

  @override
  State<_QuoteMonthSheet> createState() => _QuoteMonthSheetState();
}

class _QuoteMonthSheetState extends State<_QuoteMonthSheet> {
  late DateTime _selected;
  Set<String> _likes = {};
  Set<String> _saves = {};

  static const _months = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];
  static const _short = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  static const _coral = Color(0xFFFF5A62);
  static const _flowBg = 'assets/images/quotes_calendar_flow_bg.jpg';

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selected = DateTime(now.year, now.month, now.day);
    _load();
  }

  Future<void> _load() async {
    final marks = await _readMarks();
    if (!mounted) return;
    setState(() {
      _likes = marks.likes;
      _saves = marks.saves;
    });
  }

  Future<void> _toggle(String kind) async {
    AppHaptics.selection();
    final id = _dayKey(_selected);
    final set = kind == 'like' ? _likes : _saves;
    if (set.contains(id)) {
      set.remove(id);
    } else {
      set.add(id);
    }
    await _writeMarks(_likes, _saves);
    if (mounted) setState(() {});
  }

  void _pick(DateTime d) {
    if (_dayKey(d) == _dayKey(_selected)) return;
    AppHaptics.selection();
    setState(() => _selected = d);
  }

  /// Swipe the band: the chosen day moves one day, or a whole week on a fling.
  void _shift(int days) {
    _pick(DateTime(_selected.year, _selected.month, _selected.day + days));
  }

  DateTime _dayOffset(int i) =>
      DateTime(_selected.year, _selected.month, _selected.day + i);

  void _close() {
    AppHaptics.selection();
    Navigator.of(context).maybePop();
  }

  void _openInsidePages() {
    AppHaptics.selection();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        void go(Widget page) {
          Navigator.of(ctx).pop();
          Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => page),
          );
        }

        Widget row(IconData icon, String title, String sub, VoidCallback onTap) {
          return ListTile(
            leading: Icon(icon, color: const Color(0xFF1A1A1E)),
            title: Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: Color(0xFF1A1A1E),
              ),
            ),
            subtitle: Text(sub),
            trailing: const Text(
              'Open',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: Color(0xFF1A1A1E),
              ),
            ),
            onTap: onTap,
          );
        }

        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFE4E4E7),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 14, 20, 6),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Pages inside NowssB',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1A1A1E),
                    ),
                  ),
                ),
              ),
              row(Icons.calendar_month_outlined, 'Notes calendar',
                  'See notes by the day you wrote them',
                  () => go(const NotesCalendarPage())),
              row(Icons.edit_note_rounded, 'My Notes',
                  'Plans, pictures, reflections',
                  () => go(const UltraNotesPage())),
              row(Icons.self_improvement_rounded, 'Practice',
                  "Today's session", () => go(const PracticeScreen())),
              row(Icons.graphic_eq_rounded, 'Sound library',
                  'Tones and frequencies', () => go(const SoundLibraryScreen())),
              row(Icons.shopping_bag_outlined, 'Store',
                  'Words, meanings and eBooks', () => go(const StoreScreen())),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final size = mq.size;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final live = Settings.instance.liveQuote.trim();
    final quote = _selected == today && live.isNotEmpty
        ? Settings.instance.todayQuote
        : Settings.instance.quoteFor(_selected);
    final id = _dayKey(_selected);

    final side = math.max(18.0, size.width * 0.055);
    final panelW = size.width - side * 2;
    final headerTop = mq.padding.top + 8;
    final cardTop = headerTop + 52;
    final cardBottom = math.max(10.0, mq.padding.bottom * 0.35);
    final panelH = size.height - cardTop - cardBottom;

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          const Positioned.fill(
            child: ColoredBox(color: Color(0xFFE7EEF2)),
          ),
          Positioned.fill(
            child: Image.asset(
              _flowBg,
              fit: BoxFit.cover,
              alignment: Alignment.center,
              filterQuality: FilterQuality.high,
              gaplessPlayback: true,
            ),
          ),
          Positioned.fill(
            child: GestureDetector(
              key: const ValueKey('quotes-cal-scrim'),
              behavior: HitTestBehavior.opaque,
              onTap: () => Navigator.of(context).maybePop(),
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
            top: cardTop,
            left: side,
            width: panelW,
            height: panelH,
            child: _panel(panelW, panelH, quote, id),
          ),
        ],
      ),
    );
  }

  Widget _header() {
    return Row(
      children: [
        Text(
          'NowssB',
          style: _outfit(
            size: 18,
            weight: FontWeight.w400,
            color: const Color(0xF2FFFFFF),
            spacing: 0.2,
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
            child: ClipOval(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0x33FFFFFF),
                    border: Border.all(color: const Color(0xB3FFFFFF), width: 1),
                  ),
                  child: CustomPaint(painter: _MenuPainter()),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _panel(double panelW, double panelH, String quote, String id) {
    final radius = (panelW * 0.11).clamp(34.0, 44.0);
    final days = [for (var i = -3; i <= 3; i++) _dayOffset(i)];
    final bandH = (panelH * 0.078).clamp(46.0, 54.0);

    return GestureDetector(
      onHorizontalDragEnd: (d) {
        final v = d.primaryVelocity ?? 0;
        if (v < -250) _shift(1);
        if (v > 250) _shift(-1);
      },
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          boxShadow: const [
            BoxShadow(
              color: Color(0x33081C28),
              blurRadius: 28,
              offset: Offset(0, 12),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 32, sigmaY: 32),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(radius),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0x2EFFFFFF),
                    Color(0x18FFFFFF),
                    Color(0x22F7FCFD),
                  ],
                ),
                border: Border.all(color: const Color(0xD9FFFFFF), width: 1),
              ),
              child: Column(
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(panelW * 0.07, 18, panelW * 0.05, 0),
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
                        _closeButton(36),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      for (final d in days)
                        Expanded(
                          child: Text(
                            _short[d.weekday - 1],
                            textAlign: TextAlign.center,
                            style: _outfit(
                              size: 12,
                              weight: FontWeight.w300,
                              color: const Color(0xE6FFFFFF),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    height: bandH,
                    child: ColoredBox(
                      color: const Color(0x2EFFFFFF),
                      child: Row(
                        children: [
                          for (final d in days) Expanded(child: _dayCell(d, bandH)),
                        ],
                      ),
                    ),
                  ),
                  Expanded(child: _quoteCard(quote, id, radius)),
                ],
              ),
            ),
          ),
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
        child: Container(
          width: d,
          height: d,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0x14FFFFFF),
            border: Border.all(color: const Color(0xCCFFFFFF), width: 1),
          ),
          child: CustomPaint(painter: _ThinXPainter()),
        ),
      ),
    );
  }

  Widget _dayCell(DateTime d, double bandH) {
    final on = _dayKey(d) == _dayKey(_selected);
    final dot = math.min(bandH * 0.62, 30.0);
    return Semantics(
      button: true,
      selected: on,
      label: '${_days[d.weekday - 1]} ${d.day} ${_months[d.month - 1]}',
      child: GestureDetector(
        key: ValueKey('quotes-cal-day-${_dayKey(d)}'),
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
            ),
            child: Text(
              '${d.day}',
              style: _outfit(
                size: 13,
                weight: FontWeight.w400,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _quoteCard(String quote, String id, double outerRadius) {
    final liked = _likes.contains(id);
    final saved = _saves.contains(id);
    final topR = math.min(28.0, outerRadius - 4);
    return ClipRRect(
      borderRadius: BorderRadius.vertical(top: Radius.circular(topR)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.vertical(top: Radius.circular(topR)),
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xF2FFFFFF),
                Color(0xF7FBFEFF),
                Color(0xFCFFFFFF),
              ],
            ),
          ),
          child: Stack(
            children: [
              ShaderMask(
                blendMode: BlendMode.dstIn,
                shaderCallback: (rect) {
                  return const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xFFFFFFFF),
                      Color(0xFFFFFFFF),
                      Color(0x00FFFFFF),
                    ],
                    stops: [0.0, 0.62, 1.0],
                  ).createShader(rect);
                },
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 18, 18, 56),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Quote',
                              style: _outfit(
                                size: 22,
                                weight: FontWeight.w400,
                                color: const Color(0xFF1A2226),
                              ),
                            ),
                          ),
                          Text(
                            '${_short[_selected.weekday - 1]}, ${_selected.day} ${_kMonths[_selected.month - 1]}',
                            style: _outfit(
                              size: 12,
                              weight: FontWeight.w300,
                              color: const Color(0xFF7A8A90),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 240),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        child: Text(
                          quote,
                          key: ValueKey('quotes-cal-quote-$id'),
                          style: _outfit(
                            size: 17,
                            weight: FontWeight.w400,
                            height: 1.35,
                            color: const Color(0xFF243036),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          _quietAction(
                            liked ? 'Liked' : 'Like',
                            liked,
                            () => _toggle('like'),
                            'quotes-cal-like',
                          ),
                          const SizedBox(width: 16),
                          _quietAction(
                            saved ? 'Saved' : 'Save',
                            saved,
                            () => _toggle('save'),
                            'quotes-cal-save',
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      for (var i = -3; i <= 3; i++)
                        if (i != 0) _weekRow(_dayOffset(i)),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 72,
                child: IgnorePointer(
                  child: ClipRect(
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                      child: const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Color(0x00FFFFFF),
                              Color(0x99FFFFFF),
                              Color(0xF2FFFFFF),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _weekRow(DateTime d) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final live = Settings.instance.liveQuote.trim();
    final line = d == today && live.isNotEmpty
        ? Settings.instance.todayQuote
        : Settings.instance.quoteFor(d);
    return GestureDetector(
      key: ValueKey('quotes-cal-row-${_dayKey(d)}'),
      behavior: HitTestBehavior.opaque,
      onTap: () => _pick(d),
      child: SizedBox(
        height: 52,
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFFFFFFF),
                border: Border.all(color: const Color(0x14000000)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x14000000),
                    blurRadius: 6,
                    offset: Offset(0, 1),
                  ),
                ],
              ),
              child: Text(
                '${d.day}',
                style: _outfit(
                  size: 13,
                  weight: FontWeight.w400,
                  color: const Color(0xFF1E282C),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                line,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _outfit(
                  size: 14,
                  weight: FontWeight.w400,
                  color: const Color(0xFF243036),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              _days[d.weekday - 1].substring(0, 3),
              style: _outfit(
                size: 12,
                weight: FontWeight.w300,
                color: const Color(0xFF8A989E),
              ),
            ),
          ],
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
            size: 13,
            weight: on ? FontWeight.w500 : FontWeight.w300,
            color: on ? const Color(0xFF1A4A58) : const Color(0xFF6A7C84),
          ),
        ),
      ),
    );
  }
}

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

class _ThinXPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xF2FFFFFF)
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round;
    final c = size.center(Offset.zero);
    final a = size.width * 0.16;
    canvas.drawLine(c + Offset(-a, -a), c + Offset(a, a), p);
    canvas.drawLine(c + Offset(a, -a), c + Offset(-a, a), p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _MenuPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xF2FFFFFF)
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    final cx = size.width / 2;
    final cy = size.height / 2;
    for (final dy in [-5.0, 0.0, 5.0]) {
      canvas.drawLine(Offset(cx - 7, cy + dy), Offset(cx + 7, cy + dy), p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SharedLine {
  const _SharedLine(this.name, this.text);
  final String name;
  final String text;
}

/// Older builds wrote this (device-wide) key — only AFTER the pop-up was
/// dismissed, so a pop-up that was still open when the app was swiped away,
/// or two shells opening at once, meant it came back on every launch.
const _kDailyQuoteShownLegacy = _kDailyQuoteShown;

/// One mark per account (or per device when signed out), per local day.
String dailyQuoteShownKey([String? uid]) =>
    (uid == null || uid.isEmpty) ? 'nwsb_daily_quote_seen_v5' : 'nwsb_daily_quote_seen_v5_$uid';

String? _quoteUid() {
  try {
    return NwsbFirebase.ready ? FirebaseAuth.instance.currentUser?.uid : null;
  } catch (_) {
    return null;
  }
}

/// True while a daily check is running — a second shell (auth swap, home
/// switch) arriving at the same moment must not open a second pop-up.
bool _dailyQuoteBusy = false;

/// Whether today's pop-up has not been shown yet on this account.
Future<bool> dailyQuoteDue({DateTime? now, String? uid}) async {
  final prefs = await SharedPreferences.getInstance();
  final today = _dayKey(now ?? DateTime.now());
  final key = dailyQuoteShownKey(uid ?? _quoteUid());
  if (prefs.getString(key) == today) return false;
  if (prefs.getString(_kDailyQuoteShownLegacy) == today) return false;
  return true;
}

/// Called when the home loads: on a day the pop-up is still due, decode its
/// poster and open its film now so it plays the instant it appears.
Future<void> warmDailyQuote(BuildContext context) async {
  try {
    if (!await dailyQuoteDue()) return;
    if (!context.mounted) return;
    unawaited(QuoteFilm.precachePoster(context));
    unawaited(QuoteFilm.prepare());
  } catch (_) {}
}

/// At most once per calendar day (local date), after the splash. The day is
/// claimed BEFORE the card opens, so closing the app with it open, or two
/// shells asking at once, can never bring it back the same day.
Future<void> showDailyQuoteIfNeeded(BuildContext context, {DateTime? now, String? uid}) async {
  if (_dailyQuoteBusy) return;
  _dailyQuoteBusy = true;
  try {
    final id = uid ?? _quoteUid();
    if (!await dailyQuoteDue(now: now, uid: id)) {
      unawaited(QuoteFilm.release());
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(dailyQuoteShownKey(id), _dayKey(now ?? DateTime.now()));
    if (!context.mounted) {
      unawaited(QuoteFilm.release());
      return;
    }
    await showTodayQuote(context, now: now);
  } finally {
    _dailyQuoteBusy = false;
    DailyQuoteGate.done.value = true;
  }
}

/// Today's quote card, any time (the daily open, or by hand from Quotes).
Future<void> showTodayQuote(BuildContext context, {DateTime? now}) async {
  final live = Settings.instance.liveQuote.trim();
  final line = live.isNotEmpty ? live : _kBuddhaQuote;
  unawaited(QuoteFilm.prepare());
  try {
    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: "Today's quote",
      barrierColor: const Color(0x33000000),
      transitionDuration: const Duration(milliseconds: 320),
      pageBuilder: (dialogContext, _, __) {
        return _DailyQuotePopup(
          quote: line,
          day: now ?? DateTime.now(),
          uid: _quoteUid(),
          onClose: () => Navigator.of(dialogContext).pop(),
          onQuotes: () {
            Navigator.of(dialogContext).pop();
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!context.mounted) return;
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const QuotesWeekScreen()),
              );
            });
          },
        );
      },
      transitionBuilder: (context, anim, _, child) {
        final a = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: a,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.96, end: 1).animate(a),
            child: child,
          ),
        );
      },
    );
  } finally {
    unawaited(QuoteFilm.release());
  }
}

const _kMonths = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

TextStyle _dm({
  required double size,
  FontWeight weight = FontWeight.w400,
  Color color = Colors.white,
  double? height,
  double? spacing,
}) =>
    TextStyle(
      fontFamily: 'DM Sans',
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      letterSpacing: spacing,
      fontStyle: FontStyle.normal,
      decoration: TextDecoration.none,
    );

/// Per account (or per device when signed out): which quote was shown on
/// each day, so the week strip can bring back the exact same line.
String quoteSeenKey([String? uid]) => (uid == null || uid.isEmpty)
    ? 'nwsb_quote_seen_v1'
    : 'nwsb_quote_seen_v1_$uid';

/// Per account (or per device when signed out): the person's own short note
/// on each day's quote.
String quoteThoughtsKey([String? uid]) => (uid == null || uid.isEmpty)
    ? 'nwsb_quote_thoughts_v1'
    : 'nwsb_quote_thoughts_v1_$uid';

Future<Map<String, String>> _readDayMap(String key) async {
  try {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(key);
    if (raw == null || raw.isEmpty) return <String, String>{};
    final m = jsonDecode(raw);
    if (m is! Map) return <String, String>{};
    return {
      for (final e in m.entries)
        if (e.key is String && e.value is String)
          e.key as String: e.value as String,
    };
  } catch (_) {
    return <String, String>{};
  }
}

/// Keeps the newest 90 days so the store never grows without end.
Future<void> _writeDayMap(String key, Map<String, String> m) async {
  final keys = m.keys.toList()..sort();
  final keep = keys.length > 90 ? keys.sublist(keys.length - 90) : keys;
  final p = await SharedPreferences.getInstance();
  await p.setString(key, jsonEncode({for (final k in keep) k: m[k]}));
}

DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

const _kThoughtMax = 160;

class _DailyQuotePopup extends StatefulWidget {
  const _DailyQuotePopup({
    required this.quote,
    required this.day,
    required this.uid,
    required this.onClose,
    required this.onQuotes,
  });
  final String quote;
  final DateTime day;
  final String? uid;
  final VoidCallback onClose;
  final VoidCallback onQuotes;

  @override
  State<_DailyQuotePopup> createState() => _DailyQuotePopupState();
}

class _DailyQuotePopupState extends State<_DailyQuotePopup> {
  Set<String> _likes = {};
  Set<String> _saves = {};
  Map<String, String> _seen = {};
  Map<String, String> _thoughts = {};
  late DateTime _selected = _dateOnly(widget.day);
  final _note = TextEditingController();
  final _noteFocus = FocusNode();
  var _editing = false;
  var _pull = 0.0;
  var _closing = false;
  var _tab = 0;

  DateTime get _today => _dateOnly(widget.day);
  String get _id => _dayKey(_selected);
  bool get _isToday => _id == _dayKey(_today);

  /// Today: the live line. A past day: the line that was shown that day, or
  /// that day's line when the app was not opened.
  String get _quote => _isToday
      ? widget.quote
      : (_seen[_id] ?? Settings.instance.quoteFor(_selected));

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _note.dispose();
    _noteFocus.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final m = await _readMarks();
      final seen = await _readDayMap(quoteSeenKey(widget.uid));
      final thoughts = await _readDayMap(quoteThoughtsKey(widget.uid));
      final today = _dayKey(_today);
      if (seen[today] != widget.quote) {
        seen[today] = widget.quote;
        await _writeDayMap(quoteSeenKey(widget.uid), seen);
      }
      if (!mounted) return;
      setState(() {
        _likes = m.likes;
        _saves = m.saves;
        _seen = seen;
        _thoughts = thoughts;
        _syncNote();
      });
    } catch (_) {}
  }

  void _syncNote() {
    _note.text = _thoughts[_id] ?? '';
    _editing = false;
  }

  void _pickDay(DateTime d) {
    if (_dayKey(d) == _id) return;
    AppHaptics.selection();
    FocusScope.of(context).unfocus();
    setState(() {
      _selected = d;
      _syncNote();
    });
  }

  /// The same Save the Quotes page keeps for the day.
  Future<void> _toggleSave() async {
    AppHaptics.selection();
    final on = !_saves.contains(_id);
    // Saved today's quote: the daily quote task (server-capped).
    if (on && _isToday) reportEarn('quote');
    setState(() => on ? _saves.add(_id) : _saves.remove(_id));
    await _writeMarks(_likes, _saves);
  }

  Future<void> _saveThought() async {
    AppHaptics.light();
    FocusScope.of(context).unfocus();
    final text = _note.text.trim();
    setState(() {
      if (text.isEmpty) {
        _thoughts.remove(_id);
      } else {
        _thoughts[_id] = text;
      }
      _note.text = text;
      _editing = false;
    });
    await _writeDayMap(quoteThoughtsKey(widget.uid), _thoughts);
  }

  void _edit() {
    AppHaptics.selection();
    setState(() => _editing = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _noteFocus.requestFocus();
    });
  }

  void _close() {
    if (_closing) return;
    _closing = true;
    widget.onClose();
  }

  void _tapClose() {
    AppHaptics.selection();
    _close();
  }

  void _tapQuotes() {
    AppHaptics.selection();
    if (_closing) return;
    _closing = true;
    widget.onQuotes();
  }

  /// Pulling down past the top of the card closes it (no buzz: not a tap).
  bool _onScroll(ScrollNotification n) {
    if (n.metrics.axis != Axis.vertical) return false;
    if (n is OverscrollNotification &&
        n.dragDetails != null &&
        n.overscroll < 0) {
      _pull += -n.overscroll;
      if (_pull > 70) _close();
    } else if (n is ScrollUpdateNotification &&
        n.dragDetails != null &&
        n.metrics.pixels < n.metrics.minScrollExtent - 70) {
      _close();
    } else if (n is ScrollEndNotification) {
      _pull = 0;
    }
    return false;
  }

  double _quoteSize(String q) {
    final n = q.length;
    if (n <= 70) return 24;
    if (n <= 130) return 21;
    if (n <= 200) return 18.5;
    return 16.5;
  }

  String _dateLine(DateTime d) =>
      '${_days[d.weekday - 1].substring(0, 3)}, ${d.day} ${_kMonths[d.month - 1]}';

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final size = mq.size;
    final tablet = size.shortestSide >= 600;
    final landscape = size.width > size.height && size.width >= 560;
    final avail = math.max(0.0, size.width - mq.padding.horizontal - 32);
    final maxH = math.max(
      220.0,
      size.height - mq.padding.vertical - mq.viewInsets.bottom - 24,
    );

    final Widget content;
    if (tablet) {
      // Tablet, either way up: film and quote on the left, the extras in
      // their own panel on the right.
      const gap = 16.0;
      final left = math.min(avail * 0.58, landscape ? 540.0 : 480.0);
      final right = math.min(math.max(0.0, avail - left - gap), 380.0);
      content = Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _card(
            key: const ValueKey('daily-quote-popup'),
            width: left,
            maxH: maxH,
            child: _mainColumn(),
          ),
          const SizedBox(width: gap),
          _card(
            key: const ValueKey('daily-quote-side'),
            width: right,
            maxH: maxH,
            child: _sidePanel(),
          ),
        ],
      );
    } else if (landscape) {
      // Phone on its side: film left, quote right, nothing else.
      content = _card(
        key: const ValueKey('daily-quote-popup'),
        width: math.min(avail, 760.0),
        maxH: maxH,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 5,
              child: _scroll(
                key: const ValueKey('daily-quote-left'),
                padding: const EdgeInsets.fromLTRB(22, 22, 12, 16),
                children: [
                  _quoteText(),
                ],
              ),
            ),
            Expanded(
              flex: 6,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Flexible(
                    child: _scroll(
                      key: const ValueKey('daily-quote-right'),
                      padding: const EdgeInsets.fromLTRB(12, 18, 16, 12),
                      children: [
                        _header(),
                        const SizedBox(height: 10),
                        _quoteText(),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 16, 14),
                    child: _buttons(),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    } else {
      // Phone: the film and the quote, as before.
      content = _card(
        key: const ValueKey('daily-quote-popup'),
        width: math.min(avail, 400.0),
        maxH: maxH,
        child: _mainColumn(),
      );
    }

    return Material(
      type: MaterialType.transparency,
      child: Padding(
        padding: EdgeInsets.only(bottom: mq.viewInsets.bottom),
        child: SafeArea(
          child: Center(
            child: GestureDetector(
              // Swipe down on a card that does not scroll: close.
              onVerticalDragUpdate: (d) {
                if (d.delta.dy > 0) setState(() => _pull += d.delta.dy);
              },
              onVerticalDragEnd: (d) {
                if (_pull > 70 || (d.primaryVelocity ?? 0) > 700) {
                  _close();
                } else {
                  setState(() => _pull = 0);
                }
              },
              onVerticalDragCancel: () => setState(() => _pull = 0),
              child: Transform.translate(
                offset: Offset(0, (_pull * 0.5).clamp(0.0, 60.0)),
                child: NotificationListener<ScrollNotification>(
                  onNotification: _onScroll,
                  child: content,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Same card as Start your meditation.
  Widget _card({
    required Key key,
    required double width,
    required double maxH,
    required Widget child,
  }) {
    return SizedBox(
      key: key,
      width: width,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxH),
        child: HomeMilkyCard(child: child),
      ),
    );
  }

  /// Orb on the left, the line beside it. Same row as the meditation card.
  Widget _mainColumn() {
    final saved = _saves.contains(_id);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const HomeHelloOrb(mark: NwsbMarks.quote),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: _header()),
                  _TextHit(
                    key: const ValueKey('daily-quote-save'),
                    label: saved ? 'Saved' : 'Save',
                    onTap: _toggleSave,
                  ),
                  _TextHit(
                    key: const ValueKey('daily-quote-x'),
                    label: 'Close',
                    onTap: _tapClose,
                  ),
                ],
              ),
              Flexible(
                child: _scroll(
                  key: const ValueKey('daily-quote-scroll'),
                  padding: const EdgeInsets.fromLTRB(0, 8, 0, 8),
                  children: [
                    _quoteText(),
                  ],
                ),
              ),
              _buttons(),
            ],
          ),
        ),
      ],
    );
  }

  /// Tablet only: This week and Your thoughts, each its own tab.
  Widget _sidePanel() {
    return _scroll(
      key: const ValueKey('daily-quote-side-scroll'),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
      children: [
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: const Color(0x0DFFFFFF),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0x1FFFFFFF)),
          ),
          child: Row(
            children: [
              Expanded(child: _tabChip(0, 'This week', 'daily-quote-tab-week')),
              const SizedBox(width: 4),
              Expanded(child: _tabChip(1, 'Your thoughts', 'daily-quote-tab-thoughts')),
            ],
          ),
        ),
        const SizedBox(height: 14),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: KeyedSubtree(
            key: ValueKey('daily-quote-tab-body-$_tab'),
            child: _tab == 0 ? _week() : _thoughtsBox(),
          ),
        ),
      ],
    );
  }

  Widget _tabChip(int i, String label, String key) {
    final on = _tab == i;
    return Semantics(
      button: true,
      selected: on,
      child: GestureDetector(
        key: ValueKey(key),
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (_tab == i) return;
          AppHaptics.selection();
          FocusScope.of(context).unfocus();
          setState(() => _tab = i);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          constraints: const BoxConstraints(minHeight: 38),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: _dm(
              size: 13.5,
              weight: FontWeight.w700,
              color: on ? const Color(0xFF07070C) : Colors.white,
            ),
          ),
        ),
      ),
    );
  }

  Widget _scroll({
    required Key key,
    required EdgeInsets padding,
    required List<Widget> children,
  }) {
    return SingleChildScrollView(
      key: key,
      padding: padding,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.manual,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }

  Widget _header() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _dateLine(_isToday ? _today : _selected),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: _dm(size: 13, weight: FontWeight.w600, color: groveOn ? const Color(0xCCEBE5B9) : const Color(0xFF8A847C)),
        ),
        if (!_isToday)
          GestureDetector(
            key: const ValueKey('daily-quote-back-today'),
            behavior: HitTestBehavior.opaque,
            onTap: () => _pickDay(_today),
            child: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text('Back to today', style: _dm(size: 12.5, weight: FontWeight.w700, color: groveOn ? kGroveCream : const Color(0xFF1C1C1C))),
            ),
          ),
      ],
    );
  }

  Widget _quoteText() {
    final q = _quote;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      child: Text(
        q,
        key: ValueKey('daily-quote-text-$_id'),
        style: _dm(
          size: _quoteSize(q),
          weight: FontWeight.w600,
          height: 1.32,
          spacing: -0.2,
          color: groveOn ? kGroveCream : const Color(0xFF1C1C1C),
        ),
      ),
    );
  }

  /// This week: the last seven days. A ring marks a day you opened the
  /// quote, a bookmark a day you saved it. Tap a day to read its quote.
  Widget _week() {
    const letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final days = [
      for (var i = 6; i >= 0; i--)
        DateTime(_today.year, _today.month, _today.day - i)
    ];
    return Container(
      key: const ValueKey('daily-quote-week'),
      padding: const EdgeInsets.fromLTRB(10, 12, 10, 10),
      decoration: BoxDecoration(
        color: const Color(0x0DFFFFFF),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0x1FFFFFFF)),
        boxShadow: const [
          BoxShadow(
              color: Color(0x14FFFFFF), blurRadius: 10, offset: Offset(-3, -3)),
          BoxShadow(
              color: Color(0x99000000), blurRadius: 12, offset: Offset(4, 5)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 2,
              children: [
                Text('This week',
                    style: _dm(size: 14, weight: FontWeight.w700)),
                Text('Tap a day to read it',
                    style: _dm(size: 11.5, color: const Color(0x8CFFFFFF))),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final d in days)
                Expanded(child: _dayCell(d, letters[d.weekday - 1])),
            ],
          ),
        ],
      ),
    );
  }

  Widget _dayCell(DateTime d, String letter) {
    final id = _dayKey(d);
    final on = id == _id;
    final seen = _seen.containsKey(id);
    final saved = _saves.contains(id);
    final noted = _thoughts.containsKey(id);
    return Semantics(
      button: true,
      selected: on,
      label:
          '${_days[d.weekday - 1]} ${d.day}${seen ? ', opened' : ''}${saved ? ', saved' : ''}',
      child: GestureDetector(
        key: ValueKey('daily-quote-day-$id'),
        behavior: HitTestBehavior.opaque,
        onTap: () => _pickDay(d),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(letter,
                  maxLines: 1,
                  style: _dm(
                      size: 11,
                      weight: FontWeight.w600,
                      color: const Color(0x8CFFFFFF))),
              const SizedBox(height: 6),
              LayoutBuilder(
                builder: (context, c) {
                  final size = math.min(40.0, c.maxWidth);
                  return Container(
                  width: size,
                  height: size,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: on
                        ? Colors.white
                        : (seen ? const Color(0x1AFFFFFF) : Colors.transparent),
                    border: Border.all(
                      color: on
                          ? Colors.white
                          : (seen
                              ? const Color(0x8CFFFFFF)
                              : const Color(0x24FFFFFF)),
                      width: seen && !on ? 1.4 : 1,
                    ),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Text(
                        '${d.day}',
                        maxLines: 1,
                        style: _dm(
                          size: 13,
                          weight: FontWeight.w800,
                          color: on
                              ? const Color(0xFF07070C)
                              : (seen ? Colors.white : const Color(0x73FFFFFF)),
                        ),
                      ),
                    ),
                  ),
                );
                },
              ),
              const SizedBox(height: 5),
              SizedBox(
                height: 12,
                child: saved
                    ? const IconlyIcon(Icons.bookmark_rounded,
                        size: 12, color: Colors.white)
                    : (noted
                        ? const IconlyIcon(Icons.edit_note_rounded,
                            size: 12, color: Colors.white)
                        : (seen
                            ? Center(
                                child: Container(
                                  width: 4,
                                  height: 4,
                                  decoration: const BoxDecoration(
                                      color: Color(0xB3FFFFFF),
                                      shape: BoxShape.circle),
                                ),
                              )
                            : null)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// "Your thoughts": a short note kept with the day's quote.
  Widget _thoughtsBox() {
    final saved = _thoughts[_id];
    final showField = _editing || saved == null;
    return Container(
      key: const ValueKey('daily-quote-thoughts'),
      foregroundDecoration: BoxDecoration(borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0x1FFFFFFF)),),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: const Color(0xFF0B0B10),
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
              color: Color(0x14FFFFFF), blurRadius: 10, offset: Offset(-3, -3)),
          BoxShadow(
              color: Color(0x99000000), blurRadius: 12, offset: Offset(4, 5)),
        ],
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: Opacity(
              opacity: 0.55,
              child: Image.asset(
                'assets/store/nowssb-store-mark.png',
                fit: BoxFit.cover,
                alignment: Alignment.centerRight,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
          ),
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    Color(0xF00B0B10),
                    Color(0xB30B0B10),
                    Color(0x330B0B10)
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _isToday ? 'Add your thoughts' : 'Your thoughts that day',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _dm(size: 14, weight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                if (showField)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            color: const Color(0x99000000),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0x29FFFFFF)),
                          ),
                          child: TextField(
                            key: const ValueKey('daily-quote-thought-field'),
                            controller: _note,
                            focusNode: _noteFocus,
                            minLines: 1,
                            maxLines: 4,
                            maxLength: _kThoughtMax,
                            textCapitalization: TextCapitalization.sentences,
                            cursorColor: Colors.white,
                            style: _dm(size: 14.5, height: 1.35),
                            scrollPadding: const EdgeInsets.only(bottom: 120),
                            decoration: InputDecoration(
                              isDense: true,
                              border: InputBorder.none,
                              counterText: '',
                              contentPadding:
                                  const EdgeInsets.fromLTRB(12, 11, 12, 11),
                              hintText: 'What does it mean to you?',
                              hintMaxLines: 2,
                              hintStyle:
                                  _dm(size: 14, color: const Color(0x73FFFFFF)),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _SmallPill(
                        key: const ValueKey('daily-quote-thought-save'),
                        label: 'Save',
                        white: true,
                        onTap: _saveThought,
                      ),
                    ],
                  )
                else ...[
                  Text(
                    saved,
                    key: const ValueKey('daily-quote-thought-text'),
                    style: _dm(
                        size: 14.5,
                        height: 1.4,
                        color: const Color(0xE6FFFFFF)),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Saved for you',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              _dm(size: 11.5, color: const Color(0x8CFFFFFF)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _SmallPill(
                        key: const ValueKey('daily-quote-thought-edit'),
                        label: 'Edit',
                        onTap: _edit,
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buttons() {
    return Row(
      children: [
        Expanded(
          child: _PopPill(
            key: const ValueKey('daily-quote-close'),
            label: 'Close',
            onTap: _tapClose,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _PopPill(
            key: const ValueKey('daily-quote-open'),
            label: 'Open Quotes',
            white: true,
            onTap: _tapQuotes,
          ),
        ),
      ],
    );
  }
}

/// A small pill for the thoughts box.
class _SmallPill extends StatelessWidget {
  const _SmallPill(
      {super.key,
      required this.label,
      required this.onTap,
      this.white = false});
  final String label;
  final VoidCallback onTap;
  final bool white;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          constraints: const BoxConstraints(minHeight: 40),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: white ? Colors.white : const Color(0x14FFFFFF),
            borderRadius: BorderRadius.circular(19),
            border: white ? null : Border.all(color: const Color(0x29FFFFFF)),
          ),
          child: Text(
            label,
            maxLines: 1,
            style: _dm(
              size: 13.5,
              weight: FontWeight.w700,
              color: white ? const Color(0xFF07070C) : Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

class _TextHit extends StatelessWidget {
  const _TextHit({super.key, required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Text(label, style: _dm(size: 13, weight: FontWeight.w700, color: groveOn ? kGroveCream : const Color(0xFF1C1C1C))),
        ),
      ),
    );
  }
}

/// A flat text action. Not the old rounded pills.
class _PopPill extends StatelessWidget {
  const _PopPill({super.key, required this.label, required this.onTap, this.white = false});
  final String label;
  final VoidCallback onTap;
  final bool white;

  @override
  Widget build(BuildContext context) {
    final g = groveOn;
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          height: 50,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: white ? (g ? kGroveCream : const Color(0xFF17171C)) : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
            border: white ? null : Border.all(color: g ? const Color(0x66EBE5B9) : const Color(0x3317171C)),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _dm(
              size: 15,
              weight: white ? FontWeight.w800 : FontWeight.w600,
              color: white ? (g ? kGroveInk : Colors.white) : (g ? kGroveCream : const Color(0xFF1C1C1C)),
            ),
          ),
        ),
      ),
    );
  }
}
