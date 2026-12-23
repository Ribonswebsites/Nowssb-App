/// NowssB Trending v2 — Home (Fashion #2).
/// Dot-to-dot rebuild on Ribon's two Instagram references:
/// * DgnJNzVGDZZ slide 0: avatar + name + warm orange Upgrade pill + bell,
///   tall vertical oval story capsules with mini-badges, 3 equal pill tabs,
///   featured media feed card with 4-column bottom stats + engagement row,
///   and Recommended horizontal compact cards.
/// * DgsBKCwqR5I left: greeting + glowing readiness ring + 3 frosted stat
///   pills + sheet-style practice card with drag handle, play button, and
///   continuous orange progress bar.
/// Uses ONLY `assets/store/nowssb-store-mark.png` and `assets/icons/logo-disc.webp`.
library;

import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:nowssb/widgets/nowssb_icon.dart';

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
  'morning': 'Morning session',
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
    this.menu,
    this.notifications,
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
  final VoidCallback? menu;
  final VoidCallback? notifications;
}

List<Widget> trendV2HomeSections(BuildContext context, {required String name, required TrendV2HomeActions go}) {
  final words = ContentStore.instance.library;
  final slot = nwsbSlot();
  final slotWords = words.where((w) => w.time == slot || w.time == 'any').toList();
  final heroWord = slotWords.isNotEmpty ? slotWords.first.word : (words.isEmpty ? 'SOMA' : words.first.word);
  final count = slotWords.isEmpty ? 3 : (slotWords.length > 3 ? 3 : slotWords.length);
  final store = wordStoreEntries();
  final rail = store.take(8).toList();
  final stories = words.take(8).toList();
  String at(int k) => words.isEmpty ? 'MANAT' : words[k % words.length].word;
  final day = DateTime.now().day;
  final feed = <(String, String, String)>[
    ('Trending', at(day + 3), 'Most played right now'),
    ('New drops', store.length > 8 ? store[8 + day % (store.length - 8)].word : at(day + 5), 'Just landed in the Store'),
    ('For you', at(day + 7), 'Picked for your ${(_slotTitle[slot] ?? 'session').toLowerCase()}'),
  ];
  return [
    _StatusBar(key: const ValueKey('f2-home-status'), name: name, onUpgrade: go.plans, onQuick: go.notifications ?? go.quick, onMenu: go.menu ?? go.quick),
    _Stories(key: const ValueKey('f2-home-stories'), words: stories, onStart: go.practice, onOpen: go.library),
    _TrendingCard(key: const ValueKey('trend-home-trending'), feed: feed, onTap: go.trending),
    _StoreRail(key: const ValueKey('f2-home-store-rail'), entries: rail, onViewStore: go.store),
    _PracticeHero(key: const ValueKey('f2-home-hero'), name: name, heroWord: heroWord, count: count, onStart: go.practice),
    _Bento(key: const ValueKey('f2-home-bento'), count: count, onPractice: go.practice, onLibrary: go.library, onRoutine: go.routine),
    _PillStrip(key: const ValueKey('f2-home-pills'), onQuotes: go.quotes, onPlans: go.plans),
    _Spotlight(key: const ValueKey('f2-home-spotlight'), onEbooks: go.ebooks, onCoach: go.coach),
    _EarnCard(key: const ValueKey('f2-home-earn'), onOpen: go.earn),
    const SizedBox(height: 28),
  ].map((w) => Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: w)).toList();
}

String _greeting() {
  final h = DateTime.now().hour;
  if (h < 12) return 'Good morning';
  if (h < 17) return 'Good afternoon';
  return 'Good evening';
}

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const _days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

/// 1. Top header row — exact DgnJNzVGDZZ slide 0:
///    circular avatar + user name | warm orange Upgrade pill + circular bell.
class _StatusBar extends StatelessWidget {
  const _StatusBar({super.key, required this.name, required this.onUpgrade, required this.onQuick, required this.onMenu});
  final VoidCallback onMenu;
  final String name;
  final VoidCallback onUpgrade;
  final VoidCallback onQuick;

  @override
  Widget build(BuildContext context) {
    final who = name.trim().isEmpty ? 'NowssB' : name.trim();
    final tier = Entitlements.instance.activeTier;
    final btnLabel = (tier == null || tier.isEmpty)
        ? 'Upgrade'
        : '${tier[0].toUpperCase()}${tier.substring(1)}';
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 4, 2, 12),
      child: Row(
        children: [
          GestureDetector(
            key: const ValueKey('f2-home-menu'),
            onTap: onMenu,
            child: ClipOval(
              child: Image.asset(
                kTrendV2Story1,
                fit: BoxFit.cover,
                width: 40,
                height: 40,
              ),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Text(
              who,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF18181B),
                fontSize: 17,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.2,
              ),
            ),
          ),
          const SizedBox(width: 8),
          T2OrangePill(
            label: btnLabel,
            onTap: onUpgrade,
            height: 36,
            horizontal: 18,
            fontSize: 13,
          ),
          const SizedBox(width: 8),
          T2Round(icon: Icons.notifications_none_rounded, size: 40, onTap: onQuick),
        ],
      ),
    );
  }
}

/// 2. Horizontal tall oval story capsules — exact DgnJNzVGDZZ slide 0:
///    58×84 vertical pills with overlapping mini circular badge at bottom.
class _Stories extends StatelessWidget {
  const _Stories({super.key, required this.words, required this.onStart, required this.onOpen});
  final List<Word> words;
  final VoidCallback onStart;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final items = words.isEmpty
        ? const ['Aarogya', 'Prana', 'Shakti', 'Ananda']
        : words.map((w) => w.word).toList();
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: SizedBox(
        height: 116,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          itemCount: items.length + 1,
          separatorBuilder: (_, __) => const SizedBox(width: 11),
          itemBuilder: (_, i) {
            if (i == 0) {
              return _StoryOval(
                label: 'Start',
                onTap: onStart,
                isAdd: true,
              );
            }
            final raw = items[i - 1];
            final label = raw.isEmpty ? 'Word' : '${raw[0].toUpperCase()}${raw.substring(1).toLowerCase()}';
            const photos = [kTrendV2Story1, kTrendV2HomeHero, kTrendV2Rec1, kTrendV2Rec2];
            const badges = [kTrendV2HomeHero, kTrendV2Story1, kTrendV2Rec2, kTrendV2Rec1];
            return _StoryOval(
              label: label,
              onTap: onOpen,
              isAdd: false,
              photo: photos[(i - 1) % photos.length],
              badgePhoto: badges[(i - 1) % badges.length],
            );
          },
        ),
      ),
    );
  }
}

class _StoryOval extends StatelessWidget {
  const _StoryOval({
    required this.label,
    required this.onTap,
    required this.isAdd,
    this.photo,
    this.badgePhoto,
  });
  final String label;
  final VoidCallback onTap;
  final bool isAdd;
  final String? photo;
  final String? badgePhoto;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: 62,
          child: Column(
            children: [
              SizedBox(
                width: 60,
                height: 86,
                child: Stack(
                  alignment: Alignment.topCenter,
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 60,
                      height: 84,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        color: isAdd ? const Color(0xFFFFF1E6) : const Color(0xFFE8EEF5),
                        border: Border.all(
                          color: isAdd ? const Color(0x33FF8A00) : Colors.white,
                          width: 2,
                        ),
                        boxShadow: const [
                          BoxShadow(color: Color(0x1A000000), blurRadius: 10, offset: Offset(0, 4)),
                        ],
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: isAdd
                          ? const Center(
                              child: Padding(
                                padding: EdgeInsets.only(bottom: 12),
                                child: IconlyIcon(Icons.add_rounded, color: T2.orange, size: 22),
                              ),
                            )
                          : Image.asset(
                              photo ?? kTrendV2Story1,
                              fit: BoxFit.cover,
                              width: 60,
                              height: 84,
                            ),
                    ),
                    // Crisp round bottom circular avatar badge with 2px solid white ring (exact DgnJNzVGDZZ slide 0)
                    Positioned(
                      bottom: 3,
                      child: Container(
                        width: 28,
                        height: 28,
                        padding: const EdgeInsets.all(2),
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
                          boxShadow: [
                            BoxShadow(color: Color(0x26000000), blurRadius: 6, offset: Offset(0, 2)),
                          ],
                        ),
                        child: ClipOval(
                          child: Image.asset(
                            isAdd ? kTrendV2Story1 : (badgePhoto ?? kTrendV2Story1),
                            fit: BoxFit.cover,
                            width: 24,
                            height: 24,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Color(0xFF18181B), fontSize: 11.5, fontWeight: FontWeight.w500),
              ),
            ],
          ),
        ),
      );
}

/// 3. Hero card — exact DgsBKCwqR5I left screen:
///    ambient dark luxury Store mark backdrop, greeting + green-dot Ready pill
///    on left, glowing readiness ring on right, 3 frosted stat pills below.
class _PracticeHero extends StatelessWidget {
  const _PracticeHero({
    super.key,
    required this.name,
    required this.heroWord,
    required this.count,
    required this.onStart,
  });
  final String name;
  final String heroWord;
  final int count;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final slot = nwsbSlot();
    final now = DateTime.now();
    final date = '${_days[now.weekday - 1]}, ${_months[now.month - 1]} ${now.day}';
    final done = PracticeProgress.instance.todaySessions;
    const goal = PracticeProgress.dailyPracticeGoal;
    final streak = PracticeProgress.instance.streak;
    final total = ContentStore.instance.library.length;
    final who = name.trim().isEmpty ? 'there' : name.trim();

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: T2Box(
        radius: 28,
        padding: EdgeInsets.zero,
        onTap: onStart,
        child: Stack(
          children: [
            // Subtle luxury Store mark depth in upper-right dark studio field
            Positioned.fill(
              child: Opacity(
                opacity: 0.24,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 8, bottom: 20),
                    child: Image.asset(
                      kTrendV2StoreMark,
                      fit: BoxFit.contain,
                      width: 210,
                    ),
                  ),
                ),
              ),
            ),
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xD8FFFFFF), Color(0x99FFFFFF), Color(0xE8FFFFFF)],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      T2Tag((_slotTitle[slot] ?? 'Today').toUpperCase(), icon: Icons.graphic_eq_rounded),
                      const Spacer(),
                      T2Tag(heroWord.toUpperCase()),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(date, style: const TextStyle(color: T2.sub, fontSize: 12, fontWeight: FontWeight.w500)),
                            const SizedBox(height: 4),
                            Text(
                              '${_greeting()},\n$who',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFF18181B),
                                fontSize: 23,
                                height: 1.12,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.4,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(999),
                                color: Colors.white,
                                border: Border.all(color: const Color(0x14000000)),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  T2Dot(T2.mint, size: 6.5),
                                  SizedBox(width: 7),
                                  Flexible(
                                    child: Text(
                                      'Ready for today',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(color: Color(0xFF18181B), fontSize: 11.5, fontWeight: FontWeight.w600),
                                    ),
                                  ),
                                  SizedBox(width: 3),
                                  IconlyIcon(Icons.chevron_right_rounded, size: 14, color: Color(0xFF18181B)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      T2Ring(
                        progress: goal == 0 ? 0.68 : (done == 0 ? 0.68 : done / goal),
                        value: '$done/$goal',
                        label: 'Today',
                        size: 88,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // 3 frosted stat pills (exact DgsBKCwqR5I left)
                  Row(
                    children: [
                      Expanded(child: _HeroStatPill(icon: Icons.local_fire_department_rounded, tint: T2.orange, value: '$streak days', label: 'Streak')),
                      const SizedBox(width: 8),
                      Expanded(child: _HeroStatPill(icon: Icons.graphic_eq_rounded, tint: T2.violet, value: '$total', label: 'Words')),
                      const SizedBox(width: 8),
                      Expanded(child: _HeroStatPill(icon: Icons.timer_outlined, tint: T2.mint, value: '${count * 2} min', label: 'Session')),
                    ],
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

class _HeroStatPill extends StatelessWidget {
  const _HeroStatPill({required this.icon, required this.tint, required this.value, required this.label});
  final IconData icon;
  final Color tint;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: const Color(0x1C000000),
          border: Border.all(color: const Color(0x28000000)),
        ),
        child: Row(
          children: [
            IconlyIcon(icon, size: 16, color: tint),
            const SizedBox(width: 7),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Color(0xFF18181B), fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: T2.muted, fontSize: 10),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}

/// 4. Sheet-style session + library progress card — exact DgsBKCwqR5I left bottom.
class _Bento extends StatelessWidget {
  const _Bento({
    super.key,
    required this.count,
    required this.onPractice,
    required this.onLibrary,
    required this.onRoutine,
  });
  final int count;
  final VoidCallback onPractice;
  final VoidCallback onLibrary;
  final VoidCallback onRoutine;

  @override
  Widget build(BuildContext context) {
    final total = ContentStore.instance.library.length;
    final slot = nwsbSlot();
    final done = PracticeProgress.instance.todaySessions;
    const goal = PracticeProgress.dailyPracticeGoal;
    final fill = (done / goal).clamp(0.18, 1.0);

    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: T2Box(
        radius: 28,
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
        child: Column(
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0x33000000),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 14),
            InkWell(
              onTap: onPractice,
              borderRadius: BorderRadius.circular(18),
              child: Row(
                children: [
                  const T2Badge(icon: Icons.record_voice_over_outlined, tint: T2.violet, size: 46),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _slotTitle[slot] ?? 'Today\'s session',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Color(0xFF18181B), fontSize: 16, fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '$count words · ${count * 2} min · 3 stages',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: T2.body,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  T2Round(icon: Icons.play_arrow_rounded, size: 46, light: true, onTap: onPractice),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const T2Divider(),
            const SizedBox(height: 14),
            InkWell(
              onTap: onLibrary,
              borderRadius: BorderRadius.circular(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Today\'s library', style: TextStyle(color: T2.sub, fontSize: 12)),
                            const SizedBox(height: 2),
                            Text(
                              '$total words',
                              style: const TextStyle(color: Color(0xFF18181B), fontSize: 17, fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),
                      T2Button(
                        label: 'My routine',
                        icon: Icons.wb_twilight_rounded,
                        primary: false,
                        compact: true,
                        onTap: onRoutine,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Continuous warm orange rounded progress bar (exact DgsBKCwqR5I left)
                  LayoutBuilder(
                    builder: (_, c) => Stack(
                      children: [
                        Container(
                          height: 5,
                          width: c.maxWidth,
                          decoration: BoxDecoration(
                            color: const Color(0x1C000000),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        Container(
                          height: 5,
                          width: c.maxWidth * fill,
                          decoration: BoxDecoration(
                            gradient: T2.orangeGrad,
                            borderRadius: BorderRadius.circular(999),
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

/// 5. Tabbed feed card — exact DgnJNzVGDZZ slide 0 middle:
///    3 equal pill tabs + brand author row with orange CTA + large 16:10
///    NowssB Store mark media card with top pills & 4-column bottom stats +
///    heart/comment/share/bookmark row.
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
    final active = widget.feed[_tab.clamp(0, widget.feed.length - 1)];
    final word = active.$2;
    final id = 'word:${word.toLowerCase()}';
    final total = ContentStore.instance.library.length;

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 3 equal-width segmented pill tabs (exact DgnJNzVGDZZ slide 0)
          Row(
            children: [
              for (var i = 0; i < widget.feed.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _tab = i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      height: 40,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        color: i == _tab ? Color(0xFF18181B) : Colors.white,
                        border: Border.all(color: i == _tab ? Color(0xFF18181B) : T2.line),
                      ),
                      child: Text(
                        widget.feed[i].$1,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: i == _tab ? Colors.white : const Color(0xD9000000),
                          fontSize: 13,
                          fontWeight: i == _tab ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),
          // Author header row (exact DgnJNzVGDZZ slide 0: avatar + title + orange pill + menu)
          Row(
            children: [
              ClipOval(
                child: Image.asset(
                  kTrendV2HomeHero,
                  fit: BoxFit.cover,
                  width: 40,
                  height: 40,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Today\'s Trending', style: T2.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                    Text(active.$3, style: T2.body, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              T2OrangePill(label: 'Open', onTap: widget.onTap, height: 34, horizontal: 16, fontSize: 12.5),
              const SizedBox(width: 4),
              const IconlyIcon(Icons.more_vert_rounded, size: 18, color: T2.muted),
            ],
          ),
          const SizedBox(height: 12),
          // Large rounded media card with NowssB Store mark + 4-column bottom stats
          T2Box(
            radius: 24,
            padding: EdgeInsets.zero,
            onTap: widget.onTap,
            child: Column(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                  child: SizedBox(
                    height: 236,
                    width: double.infinity,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.asset(
                          kTrendV2HomeHero,
                          fit: BoxFit.cover,
                          alignment: const Alignment(0, -0.2),
                        ),
                        // Top-left genuine translucent frosted-glass pill + overlapping mini avatars
                        Positioned(
                          left: 12,
                          top: 12,
                          child: T2GlassPill(
                            '1.2k',
                            icon: Icons.visibility_outlined,
                            frosted: true,
                            trailing: SizedBox(
                              width: 34,
                              height: 21,
                              child: Stack(
                                children: [
                                  Positioned(
                                    left: 0,
                                    child: Container(
                                      width: 21,
                                      height: 21,
                                      padding: const EdgeInsets.all(1.5),
                                      decoration: const BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: Colors.white,
                                      ),
                                      child: ClipOval(
                                        child: Image.asset(kTrendV2Story1, fit: BoxFit.cover, width: 18, height: 18),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    left: 13,
                                    child: Container(
                                      width: 21,
                                      height: 21,
                                      padding: const EdgeInsets.all(1.5),
                                      decoration: const BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: Colors.white,
                                      ),
                                      child: ClipOval(
                                        child: Image.asset(kTrendV2Rec1, fit: BoxFit.cover, width: 18, height: 18),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        // Top-right mini rounded square map thumbnail with translucent frosted white border
                        Positioned(
                          right: 12,
                          top: 12,
                          child: Container(
                            width: 62,
                            height: 52,
                            padding: const EdgeInsets.all(2.2),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              color: Colors.white.withOpacity(0.75),
                              boxShadow: const [
                                BoxShadow(color: Color(0x2E000000), blurRadius: 12, offset: Offset(0, 4)),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(11.8),
                              child: Image.asset(kTrendV2LibraryMap, fit: BoxFit.cover),
                            ),
                          ),
                        ),
                        // Real BackdropFilter frosted-glass bottom stats strip (exact cyclist reference)
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          child: ClipRect(
                            child: BackdropFilter(
                              filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                              child: Container(
                                padding: const EdgeInsets.fromLTRB(14, 11, 14, 12),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Colors.black.withOpacity(0.18),
                                      Colors.black.withOpacity(0.38),
                                    ],
                                  ),
                                  border: Border(
                                    top: BorderSide(color: Colors.white.withOpacity(0.22), width: 0.8),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(child: _FeedStat('Word', word.isEmpty ? 'MANAT' : word.toUpperCase())),
                                    const Expanded(child: _FeedStat('Length', '2 min')),
                                    Expanded(child: _FeedStat('Library', '$total')),
                                    Expanded(child: _FeedStat('Price', t2PriceLabel(id))),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Engagement row (exact DgnJNzVGDZZ slide 0)
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 11),
                  child: Row(
                    children: [
                      const IconlyIcon(Icons.favorite_border_rounded, size: 18, color: T2.sub),
                      const SizedBox(width: 5),
                      Text('${total * 12}', style: const TextStyle(color: T2.sub, fontSize: 12.5, fontWeight: FontWeight.w600)),
                      const SizedBox(width: 16),
                      const IconlyIcon(Icons.graphic_eq_rounded, size: 17, color: T2.sub),
                      const SizedBox(width: 5),
                      const Text('3 stages', style: TextStyle(color: T2.sub, fontSize: 12.5, fontWeight: FontWeight.w500)),
                      const SizedBox(width: 16),
                      const IconlyIcon(Icons.send_outlined, size: 17, color: T2.sub),
                      const Spacer(),
                      const IconlyIcon(Icons.bookmark_border_rounded, size: 18, color: T2.sub),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FeedStat extends StatelessWidget {
  const _FeedStat(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xCCFFFFFF), fontSize: 10.5, fontWeight: FontWeight.w500)),
          const SizedBox(height: 1),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w700),
          ),
        ],
      );
}

/// 6. Recommended horizontal compact cards — exact DgnJNzVGDZZ slide 0 bottom.
class _StoreRail extends StatelessWidget {
  const _StoreRail({super.key, required this.entries, required this.onViewStore});
  final List<RmWordEntry> entries;
  final VoidCallback onViewStore;

  void _open(BuildContext context, RmWordEntry e) => openAtelierWord(
        context,
        word: e.word,
        root: e.root,
        img: kTrendV2StoreMark,
        price: StorePrices.instance.priceFor('word:${e.word.toLowerCase()}'),
      );

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: Column(
          children: [
            T2Head(title: 'Recommended', onAction: onViewStore),
            const SizedBox(height: 12),
            SizedBox(
              height: 70,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: entries.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (context, i) {
                  final entry = entries[i];
                  final id = 'word:${entry.word.toLowerCase()}';
                  return SizedBox(
                    width: 204,
                    child: T2Box(
                      radius: 18,
                      padding: const EdgeInsets.all(8),
                      onTap: () => _open(context, entry),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(13),
                            child: Image.asset(
                              const [kTrendV2Rec1, kTrendV2Rec2, kTrendV2HomeHero, kTrendV2Story1][i % 4],
                              width: 52,
                              height: 52,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  entry.word,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(color: Color(0xFF18181B), fontSize: 13.5, fontWeight: FontWeight.w700),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${t2PriceLabel(id)} · ${entry.root.isEmpty ? 'Word' : entry.root}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(color: T2.sub, fontSize: 11.5),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      );
}

/// 7. Quick pills — Quotes, Plans, and Cart.
class _PillStrip extends StatelessWidget {
  const _PillStrip({super.key, required this.onQuotes, required this.onPlans});
  final VoidCallback onQuotes;
  final VoidCallback onPlans;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: ListenableBuilder(
          listenable: CartBag.instance,
          builder: (context, _) {
            final bag = CartBag.instance.cartCount;
            return Row(
              children: [
                Expanded(
                  child: T2Box(
                    radius: 18,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    onTap: onQuotes,
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconlyIcon(Icons.format_quote_rounded, size: 16, color: T2.gold),
                        SizedBox(width: 6),
                        Flexible(child: Text('Quotes', maxLines: 1, overflow: TextOverflow.ellipsis, style: T2.title)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: T2Box(
                    radius: 18,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    onTap: onPlans,
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconlyIcon(Icons.workspace_premium_outlined, size: 16, color: T2.orange),
                        SizedBox(width: 6),
                        Flexible(child: Text('Plans', maxLines: 1, overflow: TextOverflow.ellipsis, style: T2.title)),
                      ],
                    ),
                  ),
                ),
                if (bag > 0) ...[
                  const SizedBox(width: 8),
                  T2Round(
                    icon: Icons.shopping_bag_outlined,
                    badge: bag,
                    size: 46,
                    onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const CartPage())),
                  ),
                ],
              ],
            );
          },
        ),
      );
}

/// 8. Two-up spotlight — E-Books & Voice Coach.
class _Spotlight extends StatelessWidget {
  const _Spotlight({super.key, required this.onEbooks, required this.onCoach});
  final VoidCallback onEbooks;
  final VoidCallback onCoach;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Row(
          children: [
            Expanded(
              child: T2Box(
                radius: 22,
                padding: const EdgeInsets.all(14),
                onTap: onEbooks,
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    T2Badge(icon: Icons.menu_book_outlined, tint: T2.orange, size: 38),
                    SizedBox(height: 12),
                    Text('E-Books', style: T2.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                    SizedBox(height: 2),
                    Text('Short reads', style: T2.body, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: T2Box(
                radius: 22,
                padding: const EdgeInsets.all(14),
                onTap: onCoach,
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    T2Badge(icon: Icons.mic_none_rounded, tint: T2.violet, size: 38),
                    SizedBox(height: 12),
                    Text('Voice Coach', style: T2.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                    SizedBox(height: 2),
                    Text('Pronunciation', style: T2.body, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
}

/// 9. Earn & Coins card.
class _EarnCard extends StatelessWidget {
  const _EarnCard({super.key, required this.onOpen});
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: EconomyMirror.instance,
        builder: (_, __) {
          final coins = EconomyMirror.instance.coins;
          return T2Box(
            radius: 24,
            padding: const EdgeInsets.all(16),
            onTap: onOpen,
            child: Row(
              children: [
                const T2Badge(icon: Icons.toll_rounded, tint: T2.gold, size: 46),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('NowssB Earn', style: T2.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 2),
                      Text(
                        coins > 0 ? '$coins coins · invite & earn' : 'Share NowssB & earn coins',
                        style: T2.body,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                T2OrangePill(label: 'Open', onTap: onOpen, height: 34, horizontal: 14, fontSize: 12.5),
              ],
            ),
          );
        },
      );
}
