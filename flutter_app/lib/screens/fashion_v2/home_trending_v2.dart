/// NowssB Trending v2 — Home (Ribon, Dec 23). An editorial feed where
/// every section has its own shape: a status bar, one cinematic wave hero,
/// an asymmetric bento, ONE Today's Trending centerpiece, a swipe rail, a
/// pill strip, a spotlight pair and a minimal Earn card. Over the static
/// editorial backdrop — no background video.
library;

import 'package:flutter/material.dart';

import '../../data/cart_bag.dart';
import '../../data/content.dart';
import '../../data/entitlements.dart';
import '../../data/practice_progress.dart';
import '../../data/store_catalog.dart';
import '../../data/store_prices.dart';
import '../../features/economy/economy_api.dart';
import '../../theme/fashion_trending.dart';
import '../poster/poster_kit.dart' show inr;
import '../practice.dart' show nwsbSlot;
import '../store/cart_pages.dart';
import '../store/product_detail.dart' show openAtelierWord;
import '../store/store_actions.dart';
import '../ultra/ultra_tabs.dart' show ultraWordPic;
import 'trend_v2_kit.dart';

const _slotTitle = {
  'morning': 'Morning ritual',
  'afternoon': 'Afternoon session',
  'evening': 'Evening practice',
  'night': 'Night restoration',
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
  final word = words.isEmpty ? '' : words[(DateTime.now().day + 3) % words.length].word;
  return [
    _StatusBar(key: const ValueKey('f2-home-status'), name: name, onQuick: go.quick),
    _PracticeHero(key: const ValueKey('f2-home-hero'), onStart: go.practice),
    _Bento(key: const ValueKey('f2-home-bento'), onLibrary: go.library, onRoutine: go.routine),
    TrendCard(
      key: const ValueKey('trend-home-trending'),
      title: "Today's Trending",
      hue: TrendHue.violet,
      word: word,
      action: "Today's Trending",
      actionSub: 'See which words are healing the most people right now',
      onTap: go.trending,
      margin: const EdgeInsets.fromLTRB(16, 26, 16, 4),
    ),
    _StoreRail(key: const ValueKey('f2-home-store-rail'), onViewStore: go.store),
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

class _StatusBar extends StatelessWidget {
  const _StatusBar({super.key, required this.name, required this.onQuick});
  final String name;
  final VoidCallback onQuick;

  @override
  Widget build(BuildContext context) {
    const months = ['JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN', 'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC'];
    final now = DateTime.now();
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 16, 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${now.day} ${months[now.month - 1]} · NOWSSB EDITION', style: T2.eyebrow, maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 6),
              Text('${_greeting()},', style: const TextStyle(color: T2.sub, fontSize: 15, fontWeight: FontWeight.w500), maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 2),
              Text(name, style: T2.h1, maxLines: 1, overflow: TextOverflow.ellipsis),
            ]),
          ),
          const SizedBox(width: 10),
          ListenableBuilder(
            listenable: PracticeProgress.instance,
            builder: (context, _) {
              final streak = PracticeProgress.instance.streak;
              return Container(
                key: const ValueKey('f2-home-streak-pill'),
                padding: const EdgeInsets.fromLTRB(12, 5, 5, 5),
                decoration: BoxDecoration(
                  color: const Color(0xE6111216),
                  borderRadius: BorderRadius.circular(40),
                  border: Border.all(color: T2.line),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.local_fire_department_rounded, size: 16, color: T2.ember),
                  const SizedBox(width: 4),
                  Text('$streak', style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700)),
                  const SizedBox(width: 8),
                  InkWell(
                    key: const ValueKey('f2-home-quick'),
                    onTap: onQuick,
                    customBorder: const CircleBorder(),
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                      child: const Icon(Icons.bolt_rounded, size: 18, color: Colors.black),
                    ),
                  ),
                ]),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _PracticeHero extends StatelessWidget {
  const _PracticeHero({super.key, required this.onStart});
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final slot = nwsbSlot();
    final all = ContentStore.instance.library;
    final n = all.where((w) => w.time == slot || w.time == 'any').length;
    final count = n == 0 ? 3 : (n > 3 ? 3 : n);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Container(
          constraints: const BoxConstraints(minHeight: 248),
          decoration: BoxDecoration(
            color: Colors.black,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: T2.line),
          ),
          child: Stack(children: [
            const Positioned.fill(child: T2Wave(hue: TrendHue.ember)),
            const Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xF2000000), Color(0xB3000000), Color(0x00000000)],
                      stops: [0, 0.5, 0.95],
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(children: [
                    const T2Dot(T2.ember),
                    const SizedBox(width: 8),
                    Flexible(child: Text("TODAY'S PRACTICE · ${(_slotTitle[slot] ?? 'Session').toUpperCase()}", style: T2.eyebrow, maxLines: 1, overflow: TextOverflow.ellipsis)),
                  ]),
                  const SizedBox(height: 14),
                  const FractionallySizedBox(
                    widthFactor: 0.68,
                    alignment: Alignment.centerLeft,
                    child: Text('Speak the words\nthat heal you', style: TextStyle(color: Colors.white, fontSize: 28, height: 1.05, fontWeight: FontWeight.w700, letterSpacing: -0.6)),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    key: const ValueKey('f2-home-hero-count'),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: const Color(0x26FFFFFF),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0x33FFFFFF)),
                    ),
                    child: Text('$count words · about ${count * 2} min', style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w600)),
                  ),
                  const SizedBox(height: 18),
                  T2Button('Start session', key: const ValueKey('f2-home-start'), icon: Icons.arrow_forward_rounded, onTap: onStart),
                ],
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _Bento extends StatelessWidget {
  const _Bento({super.key, required this.onLibrary, required this.onRoutine});
  final VoidCallback onLibrary;
  final VoidCallback onRoutine;

  @override
  Widget build(BuildContext context) {
    final words = ContentStore.instance.library.length;
    final slot = nwsbSlot();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.12,
        child: IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(
            flex: 7,
            child: T2Box(
              key: const ValueKey('f2-bento-library'),
              glow: const Color(0xFFFFB02E),
              glowAt: Alignment.topLeft,
              onTap: onLibrary,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const T2Badge(Icons.library_music_outlined, color: Color(0xFFFFC566)),
                const SizedBox(height: 22),
                Text('$words', style: const TextStyle(color: Colors.white, fontSize: 34, height: 1, fontWeight: FontWeight.w700, letterSpacing: -1)),
                const SizedBox(height: 4),
                const Text('healing words', style: T2.body),
                const SizedBox(height: 14),
                const Text('Sound Library', style: T2.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                const Text('Play any word, any time', style: T2.body, maxLines: 2, overflow: TextOverflow.ellipsis),
              ]),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 5,
            child: T2Box(
              key: const ValueKey('f2-bento-routine'),
              color: const Color(0xFF15100F),
              glow: T2.ember,
              glowAt: Alignment.bottomRight,
              onTap: onRoutine,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('MY ROUTINE', style: T2.eyebrow),
                const Spacer(),
                const Icon(Icons.wb_twilight_rounded, color: Color(0xFFFF8A6E), size: 30),
                const SizedBox(height: 12),
                Text(_slotTitle[slot] ?? 'Today', style: T2.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 10),
                Row(children: [
                  for (final s in const ['morning', 'afternoon', 'evening', 'night']) ...[
                    Expanded(
                      child: Container(
                        height: 3,
                        decoration: BoxDecoration(
                          color: s == slot ? T2.ember : const Color(0x26FFFFFF),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    if (s != 'night') const SizedBox(width: 4),
                  ],
                ]),
                const SizedBox(height: 8),
                const Text('4 sessions a day', style: T2.body, maxLines: 1, overflow: TextOverflow.ellipsis),
              ]),
            ),
          ),
        ]),
        ),
      ),
    );
  }
}

class _StoreRail extends StatelessWidget {
  const _StoreRail({super.key, required this.onViewStore});
  final VoidCallback onViewStore;

  @override
  Widget build(BuildContext context) {
    final entries = wordStoreEntries().take(8).toList();
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.3);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      T2Head('Inside the Store', eyebrow: 'New drops', link: 'View Store', onLink: onViewStore),
      SizedBox(
        height: 236 + 64 * scale,
        child: ListenableBuilder(
          listenable: CartBag.instance,
          builder: (context, _) => ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: entries.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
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
    final pic = ultraWordPic(entry.word);
    final owned = Entitlements.instance.ownsOrIncluded(id, price: price);
    void open() => openAtelierWord(context, word: entry.word, root: entry.root, img: pic, price: price);
    return SizedBox(
      width: 172,
      child: T2Box(
        key: ValueKey('f2-rail-card-$index'),
        padding: const EdgeInsets.all(8),
        radius: 20,
        onTap: open,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Stack(fit: StackFit.expand, children: [
                Image.asset(pic, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFF1A1B21))),
                Positioned(
                  left: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: const Color(0xCC000000), borderRadius: BorderRadius.circular(10)),
                    child: Text('No. ${index + 1}', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 0.6)),
                  ),
                ),
              ]),
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(entry.word, style: T2.title, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 2, 4, 8),
            child: Text(t2PriceLabel(id), style: T2.body, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
          T2Button(
            owned ? 'Open' : 'Buy now',
            key: ValueKey('f2-rail-buy-$index'),
            dense: true,
            height: 34,
            onTap: owned
                ? open
                : () => storeBuyNow(context, wordBagItem(name: entry.word, root: entry.root, img: pic, price: price)),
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
                const Icon(Icons.chevron_right_rounded, color: T2.muted, size: 20),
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

  Widget _banner(Key key, {required String eyebrow, required String title, required String sub, required String art, required String cta, required VoidCallback onTap, required bool artLeft}) {
    final thumb = ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(width: 96, height: 112, child: Image.asset(art, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFF1A1B21)))),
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
              art: 'assets/ebooks/ebooks-headphones.jpg',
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
              art: 'assets/coach/personal_coach_hero.jpg',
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
                const Text('Share a word.\nEarn when it heals.', style: T2.h2),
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
