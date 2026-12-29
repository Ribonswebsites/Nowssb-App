/// Tablet pages laid out in the Instagram DaAvTqiDEq5 multi-column template
/// (left sidebar + wide multi-column workspace), filled with the real
/// NowssB styling: white Liquid Glass cards, the real moving NowssB orbs
/// (Store copper, Request purple, Earn teal-green), the real Start your
/// meditation card, the real Your streak hero card, the smooth moving
/// words orb (UniqueOrb, cycling so neighbours never repeat) on every word
/// card, and the Meaning Store scalloped liquid-glass orb (LiquidGlassOrb)
/// on Meaning cards. Never the NowssB Store bag image on a word card.
///
/// Content is NowssB practice data only: words, routines, streak, library,
/// store and profile. No health or benefit claims.
library;

import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/app_haptics.dart';
import '../data/content.dart';
import '../data/day_part.dart';
import '../data/models.dart';
import '../data/playback_session.dart';
import '../data/practice_progress.dart';
import '../data/store_catalog.dart';
import '../data/store_prices.dart';
import '../features/earn/earnings_screen.dart';
import '../screens/app_settings.dart';
import '../screens/my_routine.dart';
import '../screens/practice_player.dart';
import '../screens/store/product_detail.dart' show openMeaningDetail;
import '../screens/store/request_words.dart';
import '../screens/ultra/ultra_streak.dart'
    show UltraStreakPage, kStreakHeroAsset, streakPhaseLabel;
import '../screens/weather/weather_screen.dart';
import '../screens/word_detail.dart';
import '../widgets/home_nowssb_earn_section.dart';
import '../widgets/liquid_glass_orb.dart';
import '../widgets/unique_orb.dart';
import '../widgets/user_avatar.dart';
import 'nav_shell.dart';
import 'tablet_dashboard.dart' show DotMatrixText;

const _ink = Color(0xFF17171C);
const _muted = Color(0xFF6A6A74);
const _months = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];

/// White Liquid Glass surface used by the real NowssB home cards:
/// blur 22, white 0.82 to 0.58, radius 28, white hairline, soft shadow.
class _Glass extends StatelessWidget {
  const _Glass({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
    this.radius = 28,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: r,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: r,
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 22, sigmaY: 22),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              child: Container(
                padding: padding,
                decoration: BoxDecoration(
                  borderRadius: r,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.white.withValues(alpha: 0.82),
                      Colors.white.withValues(alpha: 0.58),
                    ],
                  ),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.95),
                    width: 1.2,
                  ),
                ),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A round moving NowssB orb.
class _Orb extends StatelessWidget {
  const _Orb(this.variant, this.size, {this.glow});
  final OrbVariant variant;
  final double size;
  final Color? glow;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: (glow ?? Colors.black).withValues(alpha: glow == null ? 0.10 : 0.30),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipOval(child: UniqueOrb(variant: variant)),
    );
  }
}

/// Smooth moving words-orb designs, the same cycle the phone Library uses
/// for its word rows, so neighbouring words never share a colour.
const _wordOrbVariants = <OrbVariant>[
  OrbVariant.rubyPlum,
  OrbVariant.sageMint,
  OrbVariant.champagnePearl,
  OrbVariant.bronzeJade,
  OrbVariant.oceanRing,
  OrbVariant.aquaBloom,
  OrbVariant.cobaltSwirl,
  OrbVariant.emberSwirl,
  OrbVariant.jadeSwirl,
  OrbVariant.lilacMist,
  OrbVariant.apricotGlow,
  OrbVariant.seaGlass,
];

OrbVariant wordOrbAt(int index) =>
    _wordOrbVariants[index.abs() % _wordOrbVariants.length];

/// One word's picture: the smooth moving words orb (UniqueOrb).
/// The design follows [index] so neighbours never match.
class _WordOrb extends StatelessWidget {
  const _WordOrb({required this.index, required this.size});
  final int index;
  final double size;

  @override
  Widget build(BuildContext context) {
    return _Orb(wordOrbAt(index), size);
  }
}

class TabletDaavPages extends StatefulWidget {
  const TabletDaavPages({super.key, required this.tab});
  final int tab;

  @override
  State<TabletDaavPages> createState() => _TabletDaavPagesState();
}

class _TabletDaavPagesState extends State<TabletDaavPages> {
  String _name = 'Practitioner';

  /// Tablet Store: false = Words (smooth word orbs), true = Meanings
  /// (scalloped liquid-glass orbs).
  bool _storeMeanings = false;

  @override
  void initState() {
    super.initState();
    ContentStore.instance.addListener(_tick);
    PracticeProgress.instance.addListener(_tick);
    PlaybackSession.instance.addListener(_tick);
    _loadName();
  }

  @override
  void dispose() {
    ContentStore.instance.removeListener(_tick);
    PracticeProgress.instance.removeListener(_tick);
    PlaybackSession.instance.removeListener(_tick);
    super.dispose();
  }

  void _tick() {
    if (mounted) setState(() {});
  }

  Future<void> _loadName() async {
    final p = await SharedPreferences.getInstance();
    final n = p.getString('nowssb_name')?.trim() ?? '';
    if (!mounted || n.isEmpty) return;
    setState(() => _name = n.split(' ').first);
  }

  List<Word> get _words => ContentStore.instance.library;

  void _push(Widget page) {
    AppHaptics.selection();
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  void _openWord(Word w) => _push(WordDetail(word: w));

  void _play(List<Word> words, String title) {
    if (words.isEmpty) {
      NavScope.goTo(context, 1);
      return;
    }
    _push(PracticePlayerScreen(words: words, title: title, showIntro: false));
  }

  List<Word> _slot(String slot) {
    final all = _words;
    final hit = all.where((w) => w.time == slot || w.time == 'any').toList();
    return hit.isEmpty ? all : hit;
  }

  @override
  Widget build(BuildContext context) {
    final body = switch (widget.tab) {
      1 => _practice(),
      2 => _library(),
      3 => _store(),
      4 => _profile(),
      _ => _home(),
    };
    return Material(color: Colors.transparent, child: body);
  }

  Widget _routinePair({required bool column}) {
    final a = _RoutineGlassCard(
      title: 'My routine',
      subtitle: 'Morning, afternoon, evening, night',
      variant: OrbVariant.roseRing,
      action: Icons.add_rounded,
      onTap: () => _push(const MyRoutineScreen()),
    );
    final b = _RoutineGlassCard(
      title: 'Weather routine',
      subtitle: 'Routine and words for today',
      variant: OrbVariant.sapphireCyan,
      action: Icons.chevron_right_rounded,
      onTap: () => _push(const WeatherScreen()),
    );
    if (column) {
      return Column(children: [
        Expanded(child: a),
        const SizedBox(height: 12),
        Expanded(child: b),
      ]);
    }
    return Row(children: [
      Expanded(child: a),
      const SizedBox(width: 14),
      Expanded(child: b),
    ]);
  }

  // Home

  Widget _home() {
    final words = _words;
    final progress = PracticeProgress.instance;
    final part = dayPartFor(DayClock.now());
    final today = _slot(part.slot);

    return LayoutBuilder(builder: (context, c) {
      final wide = c.maxWidth >= 860;
      final mid = c.maxWidth >= 640;
      final cols = c.maxWidth >= 980 ? 6 : c.maxWidth >= 760 ? 5 : c.maxWidth >= 520 ? 4 : 3;

      final start = _StartCard(
        when: part.label,
        onTap: () => _play(today.take(8).toList(), part.ritualTitle),
      );
      final streak = _StreakCard(
        streak: progress.streak,
        onTap: () => _push(const UltraStreakPage()),
      );

      Widget features;
      if (wide) {
        features = SizedBox(
          height: 256,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(flex: 5, child: start),
              const SizedBox(width: 14),
              Expanded(flex: 5, child: streak),
              const SizedBox(width: 14),
              Expanded(flex: 4, child: _routinePair(column: true)),
            ],
          ),
        );
      } else if (mid) {
        features = Column(children: [
          SizedBox(
            height: 240,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: start),
                const SizedBox(width: 14),
                Expanded(child: streak),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(height: 120, child: _routinePair(column: false)),
        ]);
      } else {
        features = Column(children: [
          SizedBox(height: 230, child: start),
          const SizedBox(height: 14),
          SizedBox(height: 240, child: streak),
          const SizedBox(height: 14),
          SizedBox(
            height: 104,
            child: _RoutineGlassCard(
              title: 'My routine',
              subtitle: 'Morning, afternoon, evening, night',
              variant: OrbVariant.roseRing,
              action: Icons.add_rounded,
              onTap: () => _push(const MyRoutineScreen()),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 104,
            child: _RoutineGlassCard(
              title: 'Weather routine',
              subtitle: 'Routine and words for today',
              variant: OrbVariant.sapphireCyan,
              action: Icons.chevron_right_rounded,
              onTap: () => _push(const WeatherScreen()),
            ),
          ),
        ]);
      }

      return SingleChildScrollView(
        key: const ValueKey('tablet-daav-home'),
        padding: const EdgeInsets.fromLTRB(22, 4, 22, 110),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const UserAvatar(size: 52, openProfile: true),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Hello, $_name',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontFamily: 'DM Sans',
                              color: _muted, fontSize: 15, fontWeight: FontWeight.w500)),
                      const SizedBox(height: 2),
                      const Text('Welcome back',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontFamily: 'DM Sans',
                              color: _ink,
                              fontSize: 32,
                              height: 1.05,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.8)),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                _QuickOrb(
                  label: 'Store',
                  variant: OrbSlots.homeStore,
                  onTap: () => NavScope.goTo(context, 3),
                ),
                const SizedBox(width: 14),
                _QuickOrb(
                  label: 'Request',
                  variant: OrbSlots.homeRequest,
                  onTap: () => _push(const RequestWordsScreen()),
                ),
                const SizedBox(width: 14),
                _QuickOrb(
                  label: 'Earn',
                  variant: OrbSlots.homeEarn,
                  onTap: () => _push(const EarningsScreen()),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _StatRow(items: [
              _StatItem('${progress.streak}', 'Day streak'),
              _StatItem('${words.length}', 'Words'),
              _StatItem('${progress.totalSessions}', 'Sessions'),
              _StatItem('${progress.totalMinutes}', 'Minutes'),
            ]),
            const SizedBox(height: 18),
            features,
            const SizedBox(height: 24),
            _SectionHead(
              title: 'Your words',
              subtitle: 'From your NowssB library',
              onSeeAll: () => NavScope.goTo(context, 2),
            ),
            const SizedBox(height: 12),
            _WordGrid(
              words: words.take(cols * 2).toList(),
              cols: cols,
              onOpen: _openWord,
            ),
            const SizedBox(height: 26),
            const HomeNowssbEarnSection(),
          ],
        ),
      );
    });
  }

  // Practice

  Widget _practice() {
    const slots = [
      ('morning', 'Morning', 'Morning Ritual', OrbSlots.morning),
      ('afternoon', 'Afternoon', 'Afternoon Ritual', OrbVariant.bronzeJade),
      ('evening', 'Evening', 'Evening Ritual', OrbVariant.periwinkleViolet),
      ('night', 'Night', 'Night Ritual', OrbVariant.indigoAurora),
    ];
    return LayoutBuilder(builder: (context, c) {
      final cols = c.maxWidth >= 860 ? 4 : 2;
      final wcols = c.maxWidth >= 980 ? 6 : c.maxWidth >= 760 ? 5 : c.maxWidth >= 520 ? 4 : 3;
      final part = dayPartFor(DayClock.now());
      return SingleChildScrollView(
        key: const ValueKey('tablet-daav-practice'),
        padding: const EdgeInsets.fromLTRB(22, 4, 22, 110),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              const UserAvatar(size: 46, openProfile: true),
              const SizedBox(width: 12),
              Expanded(
                child: Text('Hello, $_name',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontFamily: 'DM Sans', color: _muted, fontSize: 15)),
              ),
            ]),
            const SizedBox(height: 6),
            const Text('Your Practice Plan',
                style: TextStyle(fontFamily: 'DM Sans',
                    color: _ink,
                    fontSize: 34,
                    height: 1.05,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.8)),
            const SizedBox(height: 16),
            _StartCard(
              when: part.label,
              horizontal: true,
              onTap: () => _play(_slot(part.slot).take(8).toList(), 'Practice'),
            ),
            const SizedBox(height: 16),
            GridView.count(
              crossAxisCount: cols,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 14,
              crossAxisSpacing: 14,
              childAspectRatio: cols == 4 ? 1.05 : 1.6,
              children: [
                for (final s in slots)
                  _SlotCard(
                    label: s.$2,
                    count: _slot(s.$1).length,
                    variant: s.$4,
                    onTap: () => _play(_slot(s.$1), s.$3),
                  ),
              ],
            ),
            const SizedBox(height: 22),
            _SectionHead(
              title: 'Rituals',
              subtitle: 'Start a session from the words for that time',
              onSeeAll: () => _push(const MyRoutineScreen()),
            ),
            const SizedBox(height: 12),
            LayoutBuilder(builder: (context, box) {
              final two = box.maxWidth >= 720;
              final cards = [
                for (var i = 0; i < slots.length; i++)
                  _RitualCard(
                    title: slots[i].$3,
                    words: _slot(slots[i].$1).length,
                    variant: slots[i].$4,
                    onTap: () => _play(_slot(slots[i].$1), slots[i].$3),
                  ),
              ];
              if (!two) {
                return Column(children: [
                  for (final card in cards) ...[card, const SizedBox(height: 12)],
                ]);
              }
              return Column(children: [
                for (var i = 0; i < cards.length; i += 2) ...[
                  if (i > 0) const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: cards[i]),
                      const SizedBox(width: 14),
                      Expanded(child: i + 1 < cards.length ? cards[i + 1] : const SizedBox()),
                    ],
                  ),
                ],
              ]);
            }),
            const SizedBox(height: 22),
            _SectionHead(
              title: 'Your words',
              subtitle: 'Open a word to practise it',
              onSeeAll: () => NavScope.goTo(context, 2),
            ),
            const SizedBox(height: 12),
            _WordGrid(words: _words.take(wcols * 2).toList(), cols: wcols, onOpen: _openWord),
          ],
        ),
      );
    });
  }

  // Library

  Widget _library() {
    final words = _words;
    return LayoutBuilder(builder: (context, c) {
      final cols = c.maxWidth >= 980 ? 5 : c.maxWidth >= 760 ? 4 : c.maxWidth >= 520 ? 3 : 2;
      return CustomScrollView(
        key: const ValueKey('tablet-daav-library'),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(22, 4, 22, 8),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Library',
                      style: TextStyle(fontFamily: 'DM Sans',
                          color: _ink,
                          fontSize: 34,
                          height: 1.05,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.8)),
                  const SizedBox(height: 6),
                  Text('${words.length} words in your library',
                      style: const TextStyle(fontFamily: 'DM Sans', color: _muted, fontSize: 14)),
                  const SizedBox(height: 14),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 110),
            sliver: SliverGrid(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: cols,
                mainAxisSpacing: 14,
                crossAxisSpacing: 14,
                childAspectRatio: 0.86,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, i) => _WordTile(
                  word: words[i],
                  index: i + (i ~/ cols),
                  onTap: () => _openWord(words[i]),
                ),
                childCount: words.length,
              ),
            ),
          ),
        ],
      );
    });
  }

  // Store

  List<MsMeaning> _meanings() {
    final baseByKey = {for (final m in kMsBaseMeanings) m.key.toLowerCase(): m};
    final liveByKey = {
      for (final m in ContentStore.instance.meanings) m.key.toLowerCase(): m,
    };
    final out = <MsMeaning>[];
    for (final entry in wordStoreEntries()) {
      final key = entry.word.trim().toLowerCase();
      final base = baseByKey[key];
      final live = liveByKey[key];
      final price = StorePrices.instance.priceFor(
        'meaning:$key',
        shown: (live != null && live.price > 0)
            ? live.price
            : (base != null && base.price > 0 ? base.price : null),
      );
      out.add(MsMeaning(
        word: entry.word,
        key: key,
        root: base?.root ??
            (live != null && live.sub.isNotEmpty ? live.sub : entry.root),
        category: 'Meanings',
        price: price,
        img: '',
      ));
    }
    return out;
  }

  Widget _store() {
    final words = _words;
    final meanings = _storeMeanings ? _meanings() : const <MsMeaning>[];
    return LayoutBuilder(builder: (context, c) {
      final cols = c.maxWidth >= 980 ? 5 : c.maxWidth >= 760 ? 4 : c.maxWidth >= 520 ? 3 : 2;
      final count = _storeMeanings ? meanings.length : words.length;
      return CustomScrollView(
        key: const ValueKey('tablet-daav-store'),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(22, 4, 22, 8),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    const _Orb(OrbSlots.homeStore, 48),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Store',
                              style: TextStyle(fontFamily: 'DM Sans',
                                  color: _ink,
                                  fontSize: 34,
                                  height: 1.05,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.8)),
                          const SizedBox(height: 4),
                          Text(
                              _storeMeanings
                                  ? '${meanings.length} meanings from the Meaning Store'
                                  : '${words.length} words from the NowssB Store',
                              style: const TextStyle(fontFamily: 'DM Sans', color: _muted, fontSize: 14)),
                        ],
                      ),
                    ),
                  ]),
                  const SizedBox(height: 14),
                  _StoreKindTabs(
                    meanings: _storeMeanings,
                    onPick: (v) => setState(() => _storeMeanings = v),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 110),
            sliver: SliverGrid(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: cols,
                mainAxisSpacing: 14,
                crossAxisSpacing: 14,
                childAspectRatio: 0.74,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, i) {
                  final index = i + (i ~/ cols);
                  if (_storeMeanings) {
                    final m = meanings[i];
                    return _MeaningTile(
                      meaning: m,
                      index: index,
                      onTap: () => openMeaningDetail(context, m),
                    );
                  }
                  final w = words[i];
                  return _StoreTile(
                    word: w,
                    index: index,
                    onTap: () => _openWord(w),
                  );
                },
                childCount: count,
              ),
            ),
          ),
        ],
      );
    });
  }

  // Profile

  Widget _profile() {
    final progress = PracticeProgress.instance;
    return SingleChildScrollView(
      key: const ValueKey('tablet-daav-profile'),
      padding: const EdgeInsets.fromLTRB(22, 4, 22, 110),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            const UserAvatar(size: 76, openProfile: true),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Hello, $_name',
                      style: const TextStyle(fontFamily: 'DM Sans', color: _muted, fontSize: 15)),
                  Text(_name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontFamily: 'DM Sans',
                          color: _ink,
                          fontSize: 34,
                          height: 1.05,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.8)),
                ],
              ),
            ),
          ]),
          const SizedBox(height: 16),
          _StatRow(items: [
            _StatItem('${progress.streak}', 'Day streak'),
            _StatItem('${_words.length}', 'Words'),
            _StatItem('${progress.totalSessions}', 'Sessions'),
            _StatItem('${progress.totalMinutes}', 'Minutes'),
          ]),
          const SizedBox(height: 18),
          LayoutBuilder(builder: (context, c) {
            final two = c.maxWidth >= 700;
            final tiles = [
              _RoutineGlassCard(
                title: 'My routine',
                subtitle: 'Your practice times',
                variant: OrbVariant.roseRing,
                action: Icons.chevron_right_rounded,
                onTap: () => _push(const MyRoutineScreen()),
              ),
              _RoutineGlassCard(
                title: 'Weather routine',
                subtitle: 'Routine and words for today',
                variant: OrbVariant.sapphireCyan,
                action: Icons.chevron_right_rounded,
                onTap: () => _push(const WeatherScreen()),
              ),
              _RoutineGlassCard(
                title: 'NowssB Earn',
                subtitle: 'Balance, coins and invites',
                variant: OrbSlots.homeEarn,
                action: Icons.chevron_right_rounded,
                onTap: () => _push(const EarningsScreen()),
              ),
              _RoutineGlassCard(
                title: 'Settings',
                subtitle: 'Account and app settings',
                variant: OrbVariant.champagnePearl,
                action: Icons.chevron_right_rounded,
                onTap: () => _push(const AppSettingsScreen()),
              ),
            ];
            if (!two) {
              return Column(children: [
                for (final t in tiles) ...[SizedBox(height: 104, child: t), const SizedBox(height: 12)],
              ]);
            }
            return Column(children: [
              for (var r = 0; r < 2; r++) ...[
                if (r > 0) const SizedBox(height: 14),
                SizedBox(
                  height: 112,
                  child: Row(children: [
                    Expanded(child: tiles[r * 2]),
                    const SizedBox(width: 14),
                    Expanded(child: tiles[r * 2 + 1]),
                  ]),
                ),
              ],
            ]);
          }),
          const SizedBox(height: 22),
          SizedBox(
            height: 256,
            child: _StreakCard(
              streak: progress.streak,
              onTap: () => _push(const UltraStreakPage()),
            ),
          ),
          const SizedBox(height: 24),
          const HomeNowssbEarnSection(),
        ],
      ),
    );
  }
}

// pieces

class _QuickOrb extends StatelessWidget {
  const _QuickOrb({required this.label, required this.variant, required this.onTap});
  final String label;
  final OrbVariant variant;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: ValueKey('tablet-quick-${label.toLowerCase()}'),
      onTap: () {
        AppHaptics.selection();
        onTap();
      },
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _Orb(variant, 58),
          const SizedBox(height: 6),
          Text(label,
              style: const TextStyle(fontFamily: 'DM Sans',
                  color: _ink, fontSize: 13, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}

class _StatItem {
  const _StatItem(this.value, this.label);
  final String value;
  final String label;
}

class _StatRow extends StatelessWidget {
  const _StatRow({required this.items});
  final List<_StatItem> items;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 22,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final it in items)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              DotMatrixText(it.value, dotSize: 3.1, spacing: 1.5, color: const Color(0xFF2A2C31)),
              const SizedBox(width: 8),
              Text(it.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontFamily: 'DM Sans',
                      color: _muted, fontSize: 13, fontWeight: FontWeight.w500)),
            ],
          ),
      ],
    );
  }
}

/// The real NowssB "Start your meditation" milky glass card.
class _StartCard extends StatelessWidget {
  const _StartCard({required this.when, required this.onTap, this.horizontal = false});
  final String when;
  final VoidCallback onTap;
  final bool horizontal;

  @override
  Widget build(BuildContext context) {
    final play = Container(
      width: 50,
      height: 50,
      decoration: BoxDecoration(
        color: _ink,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.16), blurRadius: 12, offset: const Offset(0, 4)),
        ],
      ),
      child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 30),
    );
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(when,
            style: const TextStyle(fontFamily: 'DM Sans',
                color: _muted, fontSize: 13, fontWeight: FontWeight.w600, letterSpacing: 0.2)),
        const SizedBox(height: 4),
        const Text('Start your meditation',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontFamily: 'DM Sans',
                color: _ink, fontSize: 24, fontWeight: FontWeight.w600, letterSpacing: -0.4, height: 1.12)),
        const SizedBox(height: 6),
        const Text('Listen to your words and say them back.',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontFamily: 'DM Sans', color: _muted, fontSize: 13)),
      ],
    );
    if (horizontal) {
      return _Glass(
        key: const ValueKey('tablet-daav-start-card'),
        onTap: onTap,
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Row(children: [
          const _Orb(OrbSlots.morning, 72, glow: Color(0xFF7AA0FF)),
          const SizedBox(width: 16),
          Expanded(child: text),
          const SizedBox(width: 10),
          play,
        ]),
      );
    }
    return _Glass(
      key: const ValueKey('tablet-daav-start-card'),
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const _Orb(OrbSlots.morning, 84, glow: Color(0xFF7AA0FF)),
            const Spacer(),
            play,
          ]),
          const Spacer(),
          text,
        ],
      ),
    );
  }
}

/// The real NowssB "Your streak" card: rose hero photo, white bottom sheet,
/// "Today, <date>", "Day N" and the pink phase pill.
class _StreakCard extends StatelessWidget {
  const _StreakCard({required this.streak, required this.onTap});
  final int streak;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final phase = streakPhaseLabel(streak);
    return GestureDetector(
      key: const ValueKey('tablet-daav-streak-card'),
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFEF6FB1).withValues(alpha: 0.16),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                kStreakHeroAsset,
                fit: BoxFit.cover,
                alignment: const Alignment(0.0, -0.35),
                errorBuilder: (_, __, ___) => const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFFF6EEF2), Color(0xFFEFA3CA), Color(0xFFCF6EA2)],
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0.0, 0.42, 0.68, 1.0],
                      colors: [
                        Colors.transparent,
                        Colors.transparent,
                        const Color(0xFFDF79B0).withValues(alpha: 0.36),
                        const Color(0xFFCC649E).withValues(alpha: 0.56),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 14,
                left: 14,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: BackdropFilter(
                    filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        color: Colors.white.withValues(alpha: 0.28),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.55)),
                      ),
                      child: const Text('Your streak',
                          style: TextStyle(fontFamily: 'DM Sans',
                              color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w600)),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(18, 14, 16, 16),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(children: [
                        Expanded(
                          child: Text('Today, ${now.day} ${_months[now.month - 1]}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontFamily: 'DM Sans',
                                  color: Color(0xFF2B2B2E), fontSize: 13.5)),
                        ),
                        Container(
                          width: 34,
                          height: 34,
                          decoration: const BoxDecoration(color: Color(0xFF2B2B2E), shape: BoxShape.circle),
                          child: const Icon(Icons.chevron_right_rounded, color: Colors.white, size: 20),
                        ),
                      ]),
                      const SizedBox(height: 6),
                      Row(children: [
                        Text('Day $streak',
                            style: const TextStyle(fontFamily: 'DM Sans',
                                color: Color(0xFF252528),
                                fontSize: 34,
                                fontWeight: FontWeight.w300,
                                letterSpacing: -1.4,
                                height: 1.04)),
                        const SizedBox(width: 12),
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEF6FB1),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(phase,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontFamily: 'DM Sans',
                                    color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w500)),
                          ),
                        ),
                      ]),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoutineGlassCard extends StatelessWidget {
  const _RoutineGlassCard({
    required this.title,
    required this.subtitle,
    required this.variant,
    required this.action,
    required this.onTap,
  });
  final String title;
  final String subtitle;
  final OrbVariant variant;
  final IconData action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _Glass(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      child: LayoutBuilder(builder: (context, c) {
        final tight = c.maxWidth < 250;
        final orb = tight
            ? 40.0
            : (c.maxHeight.isFinite ? c.maxHeight : 80.0).clamp(40.0, 64.0);
        return Row(children: [
          _Orb(variant, orb),
          SizedBox(width: tight ? 8 : 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(title,
                      maxLines: 1,
                      style: const TextStyle(fontFamily: 'DM Sans',
                          color: _ink, fontSize: 17, fontWeight: FontWeight.w700, letterSpacing: -0.3)),
                ),
                const SizedBox(height: 3),
                Text(subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontFamily: 'DM Sans', color: _muted, fontSize: 12.5)),
              ],
            ),
          ),
          if (!tight) const SizedBox(width: 6),
          if (!tight) Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.9),
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0x14000000)),
            ),
            child: Icon(action, size: 18, color: _ink),
          ),
        ]);
      }),
    );
  }
}

class _SectionHead extends StatelessWidget {
  const _SectionHead({required this.title, required this.subtitle, required this.onSeeAll});
  final String title;
  final String subtitle;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: const TextStyle(fontFamily: 'DM Sans',
                    color: _ink, fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: -0.4)),
            const SizedBox(height: 2),
            Text(subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontFamily: 'DM Sans', color: _muted, fontSize: 13)),
          ],
        ),
      ),
      GestureDetector(
        onTap: onSeeAll,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white),
          ),
          child: const Text('See all',
              style: TextStyle(fontFamily: 'DM Sans', color: _ink, fontSize: 12.5, fontWeight: FontWeight.w600)),
        ),
      ),
    ]);
  }
}

class _WordGrid extends StatelessWidget {
  const _WordGrid({required this.words, required this.cols, required this.onOpen});
  final List<Word> words;
  final int cols;
  final void Function(Word) onOpen;

  @override
  Widget build(BuildContext context) {
    if (words.isEmpty) {
      return const Text('Your words are loading.',
          style: TextStyle(fontFamily: 'DM Sans', color: _muted));
    }
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: cols,
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
        childAspectRatio: 0.86,
      ),
      itemCount: words.length,
      itemBuilder: (context, i) => _WordTile(
        word: words[i],
        index: i + (i ~/ cols),
        onTap: () => onOpen(words[i]),
      ),
    );
  }
}

class _WordTile extends StatelessWidget {
  const _WordTile({required this.word, required this.index, required this.onTap});
  final Word word;
  final int index;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _Glass(
      key: ValueKey('tablet-word-${word.key}'),
      onTap: onTap,
      radius: 26,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(word.origin.isEmpty ? 'NowssB' : word.origin,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontFamily: 'DM Sans', color: _muted, fontSize: 11)),
          Expanded(
            child: Center(
              child: LayoutBuilder(builder: (context, c) {
                final s = (c.maxWidth < c.maxHeight ? c.maxWidth : c.maxHeight).clamp(40.0, 120.0);
                return _WordOrb(index: index, size: s.toDouble());
              }),
            ),
          ),
          const SizedBox(height: 6),
          Text(word.word,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontFamily: 'DM Sans',
                  color: _ink, fontSize: 17, fontWeight: FontWeight.w700, letterSpacing: -0.2)),
          Text(word.meaning,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontFamily: 'DM Sans', color: _muted, fontSize: 11.5)),
        ],
      ),
    );
  }
}

class _StoreTile extends StatelessWidget {
  const _StoreTile({required this.word, required this.index, required this.onTap});
  final Word word;
  final int index;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final price = word.price;
    final label = price == 0 ? 'Included' : '₹$price';
    return _Glass(
      key: ValueKey('tablet-store-${word.key}'),
      onTap: onTap,
      radius: 26,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(word.origin.isEmpty ? 'NowssB' : word.origin,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontFamily: 'DM Sans', color: _muted, fontSize: 11)),
          Expanded(
            child: Center(
              child: LayoutBuilder(builder: (context, c) {
                final s = (c.maxWidth < c.maxHeight ? c.maxWidth : c.maxHeight).clamp(40.0, 120.0);
                return _WordOrb(index: index, size: s.toDouble());
              }),
            ),
          ),
          Text(word.word,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontFamily: 'DM Sans',
                  color: _ink, fontSize: 17, fontWeight: FontWeight.w700, letterSpacing: -0.2)),
          const SizedBox(height: 2),
          Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontFamily: 'DM Sans', color: _ink, fontSize: 13.5, fontWeight: FontWeight.w500)),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(color: _ink, borderRadius: BorderRadius.circular(14)),
            alignment: Alignment.center,
            child: const Text('Buy',
                style: TextStyle(fontFamily: 'DM Sans', color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}

/// Meaning Store card: the scalloped liquid-glass orb on its matching pale
/// card colour. Neighbours cycle silver, rose, indigo and amber.
class _MeaningTile extends StatelessWidget {
  const _MeaningTile({required this.meaning, required this.index, required this.onTap});
  final MsMeaning meaning;
  final int index;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final id = 'meaning:${meaning.word.toLowerCase()}';
    final price = StorePrices.instance.priceFor('meaning:${meaning.word.toLowerCase()}', shown: meaning.price);
    final label = price <= 0 ? 'Included' : '₹$price';
    final look = liquidGlassOrbAt(index);
    return GestureDetector(
      key: ValueKey('tablet-meaning-${meaning.key}'),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [look.card, look.cardDeep],
          ),
          border: Border.all(color: Colors.white.withValues(alpha: 0.8)),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 18, offset: const Offset(0, 8)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(meaning.root.isEmpty ? 'Meaning' : meaning.root,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontFamily: 'DM Sans', color: Color(0xFF4A4A55), fontSize: 11)),
            Expanded(
              child: Center(
                child: LayoutBuilder(builder: (context, c) {
                  final s = (c.maxWidth < c.maxHeight ? c.maxWidth : c.maxHeight).clamp(40.0, 130.0);
                  return LiquidGlassOrb(look: look, size: s.toDouble(), cutout: true);
                }),
              ),
            ),
            Text(meaning.word,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontFamily: 'DM Sans',
                    color: _ink, fontSize: 17, fontWeight: FontWeight.w700, letterSpacing: -0.2)),
            const SizedBox(height: 2),
            Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontFamily: 'DM Sans', color: _ink, fontSize: 13.5, fontWeight: FontWeight.w500)),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(color: _ink, borderRadius: BorderRadius.circular(14)),
              alignment: Alignment.center,
              child: const Text('Buy',
                  style: TextStyle(fontFamily: 'DM Sans', color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      ),
    );
  }
}

class _StoreKindTabs extends StatelessWidget {
  const _StoreKindTabs({required this.meanings, required this.onPick});
  final bool meanings;
  final ValueChanged<bool> onPick;

  @override
  Widget build(BuildContext context) {
    Widget chip(String label, bool on, bool value) {
      return GestureDetector(
        key: ValueKey('tablet-store-tab-${label.toLowerCase()}'),
        onTap: () => onPick(value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
          decoration: BoxDecoration(
            color: on ? _ink : Colors.white.withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white),
          ),
          child: Text(label,
              style: TextStyle(
                fontFamily: 'DM Sans',
                color: on ? Colors.white : _ink,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              )),
        ),
      );
    }

    return Row(children: [
      chip('Words', !meanings, false),
      const SizedBox(width: 8),
      chip('Meanings', meanings, true),
    ]);
  }
}

class _SlotCard extends StatelessWidget {
  const _SlotCard({
    required this.label,
    required this.count,
    required this.variant,
    required this.onTap,
  });
  final String label;
  final int count;
  final OrbVariant variant;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _Glass(
      onTap: onTap,
      radius: 26,
      padding: const EdgeInsets.all(12),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(child: _Orb(variant, 64)),
          const SizedBox(height: 10),
          Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontFamily: 'DM Sans', color: _ink, fontSize: 16, fontWeight: FontWeight.w700)),
          Text('$count words',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontFamily: 'DM Sans', color: _muted, fontSize: 12)),
        ],
      ),
    );
  }
}

class _RitualCard extends StatelessWidget {
  const _RitualCard({
    required this.title,
    required this.words,
    required this.variant,
    required this.onTap,
  });
  final String title;
  final int words;
  final OrbVariant variant;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _Glass(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Row(children: [
        _Orb(variant, 60),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontFamily: 'DM Sans', color: _ink, fontSize: 20, fontWeight: FontWeight.w700)),
              const SizedBox(height: 3),
              const Text('Listen to your words and say them back.',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontFamily: 'DM Sans', color: _muted, fontSize: 13)),
              const SizedBox(height: 8),
              Row(children: [
                DotMatrixText('$words', dotSize: 3.0, spacing: 1.5, color: _ink),
                const SizedBox(width: 8),
                const Text('Words', style: TextStyle(fontFamily: 'DM Sans', color: _muted, fontSize: 12)),
              ]),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Container(
          width: 42,
          height: 42,
          decoration: const BoxDecoration(color: _ink, shape: BoxShape.circle),
          child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 24),
        ),
      ]),
    );
  }
}
