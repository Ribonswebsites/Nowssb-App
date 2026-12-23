/// NowssB Trending v2 — Home (Ribon, Dec 23). Built on a normal app's
/// structure (Ribon's two Instagram references): a greeting header with an
/// Upgrade pill, a stories row, one photo hero with a progress ring and
/// stat pills, a practice sheet, a tabbed feed card, a Recommended rail and
/// the usual shortcuts — all in NowssB frosted glass over the static
/// editorial backdrop. Word cards use the approved NowssB Store
/// bag-with-headphones mark in pure-black / frosted glass frames; stories and
/// hero use clean dark frosted glassmorphism typography surfaces.
library;

import 'package:nowssb/widgets/nowssb_icon.dart';
import 'package:flutter/material.dart';

import '../../data/cart_bag.dart';
import '../../data/content.dart';
import '../../data/entitlements.dart';
import '../../data/models.dart';
import '../../data/practice_progress.dart';
import '../../data/store_catalog.dart';
import '../../data/store_prices.dart';
import '../../features/economy/economy_api.dart';
import '../poster/poster_kit.dart' show inr;
import '../practice.dart' show nwsbSlot;
import '../store/cart_pages.dart';
import '../store/product_detail.dart' show openAtelierWord;
import 'trend_v2_kit.dart';

const _slotTitle = {
  'morning': 'Morning ritual',
  'afternoon': 'Afternoon session',
  'evening': 'Evening practice',
  'night': 'Night session',
};

String t2PriceLabel(String id) {
  final p = StorePrices.instance.priceFor(id);
  if (p <= 0) return 'Free';
  if (Entitlements.instance.ownsOrIncluded(id, price: p)) return 'Owned';
  return inr(p);
}

/// Where each Home section goes.
class TrendV2HomeActions {
  const TrendV2HomeActions({
    required this.practice,
    required this.trending,
    required this.store,
    required this.library,
    required this.routine,
    required this.earn,
    required this.plans,
    required this.ebooks,
    required this.coach,
    required this.quotes,
    required this.quick,
  });
  final VoidCallback practice;
  final VoidCallback trending;
  final VoidCallback store;
  final VoidCallback library;
  final VoidCallback routine;
  final VoidCallback earn;
  final VoidCallback plans;
  final VoidCallback ebooks;
  final VoidCallback coach;
  final VoidCallback quotes;
  final VoidCallback quick;
}

/// The Home sections, in order. Each is its own row so the home's lazy list
/// keeps mounting them one at a time.
List<Widget> trendV2HomeSections(BuildContext context, {required String name, required TrendV2HomeActions go}) {
  final words = ContentStore.instance.library;
  final slot = nwsbSlot();
  final slotWords = words.where((w) => w.time == slot || w.time == 'any').toList();
  final heroWord = slotWords.isNotEmpty ? slotWords.first.word : (words.isEmpty ? 'calm' : words.first.word);
  final count = slotWords.isEmpty ? 3 : (slotWords.length > 3 ? 3 : slotWords.length);
  final store = wordStoreEntries();
  final rail = store.take(8).toList();
  final stories = words.take(8).toList();
  String at(int k) => words.isEmpty ? '' : words[k % words.length].word;
  final day = DateTime.now().day;
  final feed = <(String, String, String)>[
    ('Trending', at(day + 3), 'Most played right now'),
    ('New drops', store.length > 8 ? store[8 + day % (store.length - 8)].word : at(day + 5), 'Just landed in the Store'),
    ('For you', at(day + 7), 'Picked for your ${(_slotTitle[slot] ?? 'session').toLowerCase()}'),
  ];
  return [
    _StatusBar(key: const ValueKey('f2-home-status'), name: name, onUpgrade: go.plans, onQuick: go.quick),
    _Stories(
      key: const ValueKey('f2-home-stories'),
      words: stories,
      onStart: go.practice,
      onOpen: go.library,
    ),
    _PracticeHero(key: const ValueKey('f2-home-hero'), heroWord: heroWord, count: count, onStart: go.practice),
    _Bento(key: const ValueKey('f2-home-bento'), count: count, onPractice: go.practice, onLibrary: go.library, onRoutine: go.routine),
    _TrendingCard(
      key: const ValueKey('trend-home-trending'),
      feed: feed,
      onTap: go.trending,
    ),
    _StoreRail(key: const ValueKey('f2-home-store-rail'), entries: rail, onViewStore: go.store),
    _PillStrip(key: const ValueKey('f2-home-pills'), onQuotes: go.quotes, onPlans: go.plans),
    _Spotlight(key: const ValueKey('f2-home-spotlight'), onEbooks: go.ebooks, onCoach: go.coach),
    _EarnCard(key: const ValueKey('f2-home-earn'), onOpen: go.earn),
    const SizedBox(height: 28),
  ];
}

String _greeting() {
  final h = DateTime.now().hour;
  if (h < 12) return 'Good morning';
  if (h < 17) return 'Good afternoon';
  return 'Good evening';
}

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const _days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

/// Header row: greeting and name, an Upgrade pill and the quick-actions bolt.
class _StatusBar extends StatelessWidget {
  const _StatusBar({super.key, required this.name, required this.onUpgrade, required this.onQuick});
  final String name;
  final VoidCallback onUpgrade;
  final VoidCallback onQuick;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 16, 4),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${_greeting()},', style: const TextStyle(color: T2.sub, fontSize: 14, fontWeight: FontWeight.w500), maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 2),
              Text(name, style: T2.h1, maxLines: 1, overflow: TextOverflow.ellipsis),
            ]),
          ),
          const SizedBox(width: 8),
          Material(
            key: const ValueKey('f2-home-upgrade'),
            color: Colors.white,
            shape: const StadiumBorder(),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: onUpgrade,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                child: Text('Upgrade', style: TextStyle(color: Colors.black, fontSize: 13, fontWeight: FontWeight.w700)),
              ),
            ),
          ),
          const SizedBox(width: 8),
          T2Round(Icons.bolt_rounded, key: const ValueKey('f2-home-quick'), size: 40, tooltip: 'Quick actions', onTap: onQuick),
        ]),
      );
}

/// Stories row: start today's session, then one pill photo per word.
class _Stories extends StatelessWidget {
  const _Stories({super.key, required this.words, required this.onStart, required this.onOpen});
  final List<Word> words;
  final VoidCallback onStart;
  final VoidCallback onOpen;

  static String _mono(String word) {
    final t = word.trim();
    if (t.isEmpty) return 'N';
    return (t.length >= 2 ? t.substring(0, 2) : t).toUpperCase();
  }

  Widget _item({Key? key, required Widget face, required String label, required VoidCallback onTap}) => SizedBox(
        width: 68,
        child: GestureDetector(
          key: key,
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: Column(children: [
            SizedBox(width: 64, height: 84, child: face),
            const SizedBox(height: 6),
            Text(label, style: const TextStyle(color: T2.sub, fontSize: 11), maxLines: 1, overflow: TextOverflow.ellipsis),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.1,
        child: SizedBox(
          height: 124,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            itemCount: words.length + 1,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, i) {
              if (i == 0) {
                return _item(
                  key: const ValueKey('f2-story-start'),
                  label: 'Start',
                  onTap: onStart,
                  face: const T2Box(
                    radius: 32,
                    padding: EdgeInsets.zero,
                    color: Color(0xCC1A1410),
                    glow: T2.ember,
                    glowAt: Alignment.center,
                    child: Center(child: IconlyIcon(Icons.add_rounded, color: Color(0xFFFF8A3D), size: 28)),
                  ),
                );
              }
              final w = words[i - 1];
              return _item(
                key: ValueKey('f2-story-$i'),
                label: w.word,
                onTap: onOpen,
                face: T2Box(
                  radius: 32,
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
                  color: const Color(0xCC111216),
                  border: const Color(0x33FFFFFF),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _mono(w.word),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                        ),
                        maxLines: 1,
                      ),
                      const SizedBox(height: 6),
                      Container(
                        width: 18,
                        height: 2,
                        decoration: BoxDecoration(
                          color: const Color(0x4DFFFFFF),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      );
}

/// Frosted glass hero: date, headline, session pill, today's ring, and
/// three frosted stat pills over a clean dark obsidian glass surface.
class _PracticeHero extends StatelessWidget {
  const _PracticeHero({super.key, required this.heroWord, required this.count, required this.onStart});
  final String heroWord;
  final int count;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final slot = nwsbSlot();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: T2Box(
        key: const ValueKey('f2-home-hero-surface'),
        radius: 28,
        color: const Color(0xE60E0F14),
        border: const Color(0x2BFFFFFF),
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
        child: ListenableBuilder(
          listenable: PracticeProgress.instance,
          builder: (context, _) {
            final p = PracticeProgress.instance;
            const goal = PracticeProgress.dailyPracticeGoal;
            final done = p.todaySessions > goal ? goal : p.todaySessions;
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                T2Tag((_slotTitle[slot] ?? 'Session').toUpperCase(), icon: Icons.graphic_eq_rounded),
                const Spacer(),
                T2Tag(heroWord.toUpperCase()),
              ]),
              const SizedBox(height: 36),
                    Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${_days[now.weekday - 1]}, ${_months[now.month - 1]} ${now.day}', style: const TextStyle(color: Color(0xCCFFFFFF), fontSize: 12.5), maxLines: 1),
                          const SizedBox(height: 6),
                          const Text("Today's words,\nready to play", style: TextStyle(color: Colors.white, fontSize: 25, height: 1.1, fontWeight: FontWeight.w700, letterSpacing: -0.5)),
                          const SizedBox(height: 10),
                          GestureDetector(
                            key: const ValueKey('f2-home-start'),
                            onTap: onStart,
                            child: T2Tag('$count words · ${count * 2} min  ›', icon: Icons.play_circle_fill_rounded),
                          ),
                        ]),
                      ),
                      const SizedBox(width: 10),
                      T2Ring(
                        key: const ValueKey('f2-home-ring'),
                        value: done / goal,
                        size: 92,
                        stroke: 7,
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          Text('$done/$goal', style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700, height: 1)),
                          const SizedBox(height: 3),
                          const Text('TODAY', style: TextStyle(color: Color(0xCCFFFFFF), fontSize: 8.5, letterSpacing: 1.2, fontWeight: FontWeight.w700)),
                        ]),
                      ),
                    ]),
                    const SizedBox(height: 14),
                    MediaQuery.withClampedTextScaling(
                      maxScaleFactor: 1.1,
                      child: Row(children: [
                        _stat(Icons.local_fire_department_rounded, '${p.streak} days', 'Streak', T2.ember),
                        const SizedBox(width: 8),
                        _stat(Icons.graphic_eq_rounded, '${ContentStore.instance.library.length}', 'Words', const Color(0xFF9C7BFF)),
                        const SizedBox(width: 8),
                        _stat(Icons.timer_outlined, '${count * 2} min', 'Session', const Color(0xFF2FD3A6)),
                      ]),
                    ),
            ]);
          },
        ),
      ),
    );
  }

  static Widget _stat(IconData icon, String value, String label, Color tint) => Expanded(
        child: T2Box(
          radius: 18,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
          color: const Color(0x99101014),
          child: Row(children: [
            IconlyIcon(icon, size: 17, color: tint),
            const SizedBox(width: 6),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(value, style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w700), maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(label, style: const TextStyle(color: T2.sub, fontSize: 10), maxLines: 1, overflow: TextOverflow.ellipsis),
              ]),
            ),
          ]),
        ),
      );
}

/// The practice sheet under the hero (reference 1's bottom sheet): play
/// today's session, the Sound Library and My Routine, the day's progress.
class _Bento extends StatelessWidget {
  const _Bento({super.key, required this.count, required this.onPractice, required this.onLibrary, required this.onRoutine});
  final int count;
  final VoidCallback onPractice;
  final VoidCallback onLibrary;
  final VoidCallback onRoutine;

  @override
  Widget build(BuildContext context) {
    final words = ContentStore.instance.library.length;
    final slot = nwsbSlot();
    const order = ['morning', 'afternoon', 'evening', 'night'];
    final at = order.indexOf(slot);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: T2Box(
        radius: 26,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Center(child: Container(width: 36, height: 4, decoration: BoxDecoration(color: const Color(0x33FFFFFF), borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 12),
          InkWell(
            key: const ValueKey('f2-bento-practice'),
            onTap: onPractice,
            borderRadius: BorderRadius.circular(16),
            child: Row(children: [
              const T2Badge(Icons.record_voice_over_rounded, size: 48, color: Color(0xFFFF8A3D), fill: Color(0x33FF8A3D)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(_slotTitle[slot] ?? 'Today', style: T2.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 3),
                  Text('$count words · ${count * 2} min', style: T2.body, maxLines: 1, overflow: TextOverflow.ellipsis),
                ]),
              ),
              const SizedBox(width: 8),
              Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                child: const IconlyIcon(Icons.play_arrow_rounded, color: Colors.black, size: 28),
              ),
            ]),
          ),
          const SizedBox(height: 14),
          const T2Divider(),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: InkWell(
                key: const ValueKey('f2-bento-library'),
                onTap: onLibrary,
                borderRadius: BorderRadius.circular(12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('$words words', style: T2.body, maxLines: 1),
                  const SizedBox(height: 2),
                  const Text('Sound Library', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700), maxLines: 1, overflow: TextOverflow.ellipsis),
                ]),
              ),
            ),
            const SizedBox(width: 8),
            Material(
              key: const ValueKey('f2-bento-routine'),
              color: Colors.transparent,
              shape: const StadiumBorder(side: BorderSide(color: Color(0x40FFFFFF))),
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: onRoutine,
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    IconlyIcon(Icons.wb_twilight_rounded, size: 15, color: Colors.white),
                    SizedBox(width: 6),
                    Text('My routine', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
                  ]),
                ),
              ),
            ),
          ]),
          const SizedBox(height: 12),
          // The day's four sessions as one progress bar.
          Row(children: [
            for (var k = 0; k < order.length; k++) ...[
              Expanded(
                child: Container(
                  height: 6,
                  decoration: BoxDecoration(
                    gradient: k <= at ? const LinearGradient(colors: [Color(0xFFFF8A3D), Color(0xFFFFB86B)]) : null,
                    color: k <= at ? null : const Color(0x1FFFFFFF),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
              if (k < order.length - 1) const SizedBox(width: 4),
            ],
          ]),
        ]),
      ),
    );
  }
}

/// The tabbed feed card (reference 2): Trending / New drops / For you, a
/// NowssB author row, a big Store photo with frosted stats along its foot.
class _TrendingCard extends StatefulWidget {
  const _TrendingCard({super.key, required this.feed, required this.onTap});
  final List<(String, String, String)> feed;
  final VoidCallback onTap;

  @override
  State<_TrendingCard> createState() => _TrendingCardState();
}

class _TrendingCardState extends State<_TrendingCard> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final (label, word, sub) = widget.feed[_tab];
    final id = 'word:${word.toLowerCase()}';
    Widget stat(String k, String v) => Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(k, style: const TextStyle(color: Color(0xCCFFFFFF), fontSize: 10), maxLines: 1),
            const SizedBox(height: 2),
            Text(v, style: const TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w700), maxLines: 1, overflow: TextOverflow.ellipsis),
          ]),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 22, 16, 0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.1,
          child: Row(children: [
            for (var k = 0; k < widget.feed.length; k++) ...[
              Expanded(
                child: T2Chip(widget.feed[k].$1, key: ValueKey('f2-feed-tab-$k'), selected: k == _tab, onTap: () => setState(() => _tab = k)),
              ),
              if (k < widget.feed.length - 1) const SizedBox(width: 8),
            ],
          ]),
        ),
        const SizedBox(height: 14),
        Row(children: [
          const T2Badge(Icons.trending_up_rounded, size: 40, color: Color(0xFF9C7BFF)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label == 'Trending' ? "Today's Trending" : label, style: T2.title, maxLines: 1, overflow: TextOverflow.ellipsis),
              Text(sub, style: T2.body, maxLines: 1, overflow: TextOverflow.ellipsis),
            ]),
          ),
          const SizedBox(width: 8),
          Material(
            key: const ValueKey('f2-feed-open'),
            color: Colors.white,
            shape: const StadiumBorder(),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: widget.onTap,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: Text('Open', style: TextStyle(color: Colors.black, fontSize: 12, fontWeight: FontWeight.w700)),
              ),
            ),
          ),
        ]),
        const SizedBox(height: 12),
        GestureDetector(
          onTap: widget.onTap,
          child: AspectRatio(
            aspectRatio: 1.32,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.black,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: T2.line),
                ),
                child: Stack(fit: StackFit.expand, children: [
                T2StoreMark(
                  key: ValueKey('f2-home-trending-mark-$_tab'),
                  radius: 24,
                  padding: const EdgeInsets.fromLTRB(24, 34, 24, 84),
                ),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x26000000), Color(0x00000000), Color(0x8C000000)],
                      stops: [0, 0.45, 1],
                    ),
                  ),
                ),
                Positioned(left: 12, top: 12, child: T2Tag('#${_tab + 1} ${label.toUpperCase()}', icon: Icons.trending_up_rounded)),
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: 12,
                  child: MediaQuery.withClampedTextScaling(
                    maxScaleFactor: 1.15,
                    child: T2Box(
                      radius: 18,
                      color: const Color(0x8C0B0B0E),
                      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                      child: Row(children: [
                        stat('Word', word.isEmpty ? '—' : word),
                        stat('Listen', '2 min'),
                        stat('Price', t2PriceLabel(id)),
                      ]),
                    ),
                  ),
                ),
              ]),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

/// Recommended rail (reference 2): compact glass cards — Store photo,
/// word, price — that open the word.
class _StoreRail extends StatelessWidget {
  const _StoreRail({super.key, required this.entries, required this.onViewStore});
  final List<RmWordEntry> entries;
  final VoidCallback onViewStore;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.3);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 16, 10),
        child: Row(children: [
          const Expanded(child: Text('Recommended', style: T2.h2, maxLines: 1, overflow: TextOverflow.ellipsis)),
          T2Round(Icons.arrow_forward_rounded, key: const ValueKey('f2-rail-view-store'), size: 36, tooltip: 'View Store', onTap: onViewStore),
        ]),
      ),
      SizedBox(
        height: 84 * scale,
        child: ListenableBuilder(
          listenable: CartBag.instance,
          builder: (context, _) => ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: entries.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, i) => _RailCard(entry: entries[i], index: i),
          ),
        ),
      ),
    ]);
  }
}

class _RailCard extends StatelessWidget {
  const _RailCard({required this.entry, required this.index});
  final RmWordEntry entry;
  final int index;

  @override
  Widget build(BuildContext context) {
    final id = 'word:${entry.word.toLowerCase()}';
    final price = StorePrices.instance.priceFor(id);
    void open() => openAtelierWord(context, word: entry.word, root: entry.root, img: kTrendV2StoreMark, price: price);
    return SizedBox(
      width: 212,
      child: T2Box(
        key: ValueKey('f2-rail-card-$index'),
        padding: const EdgeInsets.all(8),
        radius: 20,
        onTap: open,
        child: Row(children: [
          const AspectRatio(aspectRatio: 1, child: T2StoreMark(radius: 14, padding: EdgeInsets.all(6), showBorder: true)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(entry.word, style: T2.title, maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 3),
              Text('${t2PriceLabel(id)} · ${entry.root.isEmpty ? 'Word' : entry.root}', style: const TextStyle(color: T2.sub, fontSize: 11.5), maxLines: 1, overflow: TextOverflow.ellipsis),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _PillStrip extends StatelessWidget {
  const _PillStrip({super.key, required this.onQuotes, required this.onPlans});
  final VoidCallback onQuotes;
  final VoidCallback onPlans;

  Widget _pill(Key key, IconData icon, String title, String sub, Color dot, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Material(
          key: key,
          color: const Color(0xE60E0F13),
          shape: const StadiumBorder(side: BorderSide(color: T2.line)),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 14, 8),
              child: Row(children: [
                T2Badge(icon, size: 36),
                const SizedBox(width: 12),
                Expanded(
                  child: Text.rich(
                    TextSpan(children: [
                      TextSpan(text: title, style: T2.title),
                      TextSpan(text: '   $sub', style: T2.body),
                    ]),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                T2Dot(dot),
                const SizedBox(width: 8),
                const IconlyIcon(Icons.chevron_right_rounded, color: T2.muted, size: 20),
              ]),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 22, 16, 0),
        child: Column(children: [
          _pill(const ValueKey('f2-pill-quotes'), Icons.format_quote_rounded, 'Words This Week', 'A line a day', const Color(0xFF9C7BFF), onQuotes),
          _pill(const ValueKey('f2-pill-edition'), Icons.workspace_premium_outlined, 'Your Edition', 'Plans & All-Access', const Color(0xFFFF4F8B), onPlans),
        ]),
      );
}

class _Spotlight extends StatelessWidget {
  const _Spotlight({super.key, required this.onEbooks, required this.onCoach});
  final VoidCallback onEbooks;
  final VoidCallback onCoach;

  Widget _banner(Key key, {required String eyebrow, required String title, required String sub, required IconData art, required String cta, required VoidCallback onTap, required bool artLeft}) {
    final thumb = ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Container(width: 96, height: 112, decoration: BoxDecoration(gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0x26FFFFFF), Color(0x0AFFFFFF)]), border: Border.all(color: const Color(0x24FFFFFF)), borderRadius: BorderRadius.circular(16)), child: IconlyIcon(art, size: 38, color: Colors.white)),
    );
    final text = Expanded(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Text(eyebrow, style: T2.eyebrow, maxLines: 1, overflow: TextOverflow.ellipsis),
        const SizedBox(height: 6),
        Text(title, style: T2.h2, maxLines: 2, overflow: TextOverflow.ellipsis),
        const SizedBox(height: 4),
        Text(sub, style: T2.body, maxLines: 2, overflow: TextOverflow.ellipsis),
        const SizedBox(height: 12),
        T2Button(cta, solid: false, dense: true, height: 34, icon: Icons.arrow_forward_rounded, onTap: onTap),
      ]),
    );
    return T2Box(
      key: key,
      color: const Color(0xCC121318),
      padding: const EdgeInsets.all(12),
      radius: 24,
      onTap: onTap,
      child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: artLeft
          ? [thumb, const SizedBox(width: 14), text]
          : [const SizedBox(width: 4), text, const SizedBox(width: 14), thumb]),
    );
  }

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const T2Head('Spotlight', eyebrow: 'Read · Be guided', padding: EdgeInsets.fromLTRB(20, 16, 12, 12)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _banner(const ValueKey('f2-spot-ebooks'),
              eyebrow: 'NOWSSB EBOOKS',
              title: 'The science of sacred sound',
              sub: 'Short reads for long practice',
              art: Icons.menu_book_rounded,
              cta: 'Browse eBooks',
              onTap: onEbooks,
              artLeft: true),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _banner(const ValueKey('f2-spot-coach'),
              eyebrow: 'PERSONAL COACH',
              title: 'A plan shaped by your voice',
              sub: 'Guided sessions, one to one',
              art: Icons.record_voice_over_rounded,
              cta: 'Meet your coach',
              onTap: onCoach,
              artLeft: false),
        ),
      ]);
}

class _EarnCard extends StatelessWidget {
  const _EarnCard({super.key, required this.onOpen});
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
        child: ListenableBuilder(
          listenable: EconomyMirror.instance,
          builder: (context, _) {
            final m = EconomyMirror.instance;
            Widget stat(String label, String value) => Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(value, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700), maxLines: 1, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 3),
                    Text(label, style: T2.body, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ]),
                );
            return T2Box(
              color: T2.deep,
              radius: 24,
              padding: const EdgeInsets.all(20),
              onTap: onOpen,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const Expanded(child: Text('NOWSSB EARN', style: T2.eyebrow)),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0x40FFFFFF))),
                    child: Text(m.sellerTier, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
                  ),
                ]),
                const SizedBox(height: 14),
                const Text('Share a word.\nEarn when it sells.', style: T2.h2),
                const SizedBox(height: 18),
                const T2Divider(),
                const SizedBox(height: 16),
                Row(children: [
                  stat('Coins', '${m.coins}'),
                  stat('Words sold', '${m.wordsSold}'),
                  stat('Streak', '${m.streak}d'),
                ]),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: T2Button('Open Earn', key: const ValueKey('f2-home-open-earn'), icon: Icons.arrow_forward_rounded, onTap: onOpen),
                ),
              ]),
            );
          },
        ),
      );
}

/// Cart page shortcut used by other Trending pages.
void t2OpenCart(BuildContext context) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const CartPage()));
