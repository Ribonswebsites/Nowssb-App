/// Normal #2 — Ultra Simple home, laid out like the left phone on slide 4
/// of the reference (bold title, flat search pill, pill filters, rounded
/// photo cards, white + dark pill buttons) and filled out with every part of
/// NowssB (Ribon, Dec 23: "add more thing more section"): today's practice,
/// featured words, the word of the day, trending, collections, routine and
/// streak, a store shelf, plans and Earn. No background video. Every card is
/// a real Store photograph and no two cards share one (ultra_art.dart).
library;

import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/cart_bag.dart';
import '../../data/content.dart';
import '../../data/day_part.dart';
import '../../data/models.dart';
import '../../data/notifications.dart';
import '../../data/practice_progress.dart';
import '../../data/settings.dart';
import '../../data/store_catalog.dart';
import '../../data/store_prices.dart';
import '../../data/word_origin.dart';
import '../../shell/nav_shell.dart';
import '../../widgets/unique_orb.dart';
import '../../widgets/home_nowssb_earn_section.dart';
import '../../features/progress/my_progress_screen.dart';
import '../quotes_live.dart';
import '../app_settings.dart';
import '../my_routine.dart';
import '../notifications_sheet.dart';
import '../poster/poster_kit.dart' show inr;
import '../practice.dart' show nwsbSlot;
import '../practice_player.dart';
import '../store/cart_pages.dart';
import '../store/product_detail.dart';
import '../store/request_words.dart';
import '../store/store_actions.dart';
import '../subscription.dart';
import '../word_detail.dart';
import '../../features/earn/earnings_screen.dart';
import 'ultra_art.dart';
import 'ultra_kit.dart';
import '../../theme/grove.dart';
import '../../widgets/nowssb_logo.dart';
import '../../widgets/nwsb_icon.dart';
import 'ultra_nav.dart';
import 'ultra_notes.dart';
import 'ultra_quotes.dart';
import 'ultra_streak.dart';
import 'ultra_tabs.dart';
import '../../features/daily_life/daily_life_entry.dart';

const _slotTitle = {
  'morning': 'Morning Ritual',
  'afternoon': 'Afternoon Session',
  'evening': 'Evening Practice',
  'night': 'Night Restoration',
};

/// The one top-right button on Ultra Simple pages: Settings and the Menu
/// are a single page here (Ribon, Dec 23).
class USettingsButton extends StatelessWidget {
  const USettingsButton({super.key});

  @override
  Widget build(BuildContext context) => URoundIcon(
        key: const ValueKey('ultra-settings-menu'),
        icon: Icons.settings_outlined,
        tooltip: 'Settings and menu',
        onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const AppSettingsScreen())),
      );
}

class UltraHome extends StatefulWidget {
  const UltraHome({super.key});

  @override
  State<UltraHome> createState() => _UltraHomeState();
}

class _UltraHomeState extends State<UltraHome> {
  final _search = TextEditingController();
  String _query = '';
  String _filter = 'Trending';

  static const _filters = ['Trending', 'Words', 'Meanings', 'eBooks'];

  @override
  void initState() {
    super.initState();
    ContentStore.instance.addListener(_refresh);
    Settings.instance.addListener(_refresh);
  }

  @override
  void dispose() {
    ContentStore.instance.removeListener(_refresh);
    Settings.instance.removeListener(_refresh);
    _search.dispose();
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  void _go(int tab) => NavScope.goTo(context, tab);

  void _push(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  void _openWord(Word w) => _push(WordDetail(word: w));

  void _practise(List<Word> words, String title) {
    if (words.isEmpty) {
      _go(1);
      return;
    }
    _push(PracticePlayerScreen(words: words, title: title));
  }

  void _pickFilter(String f) {
    setState(() => _filter = f);
    switch (f) {
      case 'Meanings':
        _push(const UltraMeaningStore());
      case 'eBooks':
        _push(const UltraEbooksStore());
    }
  }

  void _openStoreWord(RmWordEntry e, String pic) => openAtelierWord(context,
      word: e.word,
      root: e.root,
      img: pic,
      price: StorePrices.instance.priceFor('word:${e.word.toLowerCase()}'));

  @override
  Widget build(BuildContext context) {
    final all = ContentStore.instance.library;
    final q = _query.trim().toLowerCase();
    final results = q.isEmpty
        ? const <Word>[]
        : all
            .where((w) =>
                w.word.toLowerCase().contains(q) ||
                w.meaning.toLowerCase().contains(q) ||
                w.deva.contains(q))
            .toList();
    final featured = (_filter == 'Words'
            ? all
            : [
                ...all.where((w) => w.time == 'any' || w.time.isEmpty),
                ...all.where((w) => w.time != 'any' && w.time.isNotEmpty)
              ])
        .take(10)
        .toList();
    final store = wordStoreEntries();
    final slot = nwsbSlot();
    final now = all.where((w) => w.time == slot || w.time == 'any').toList();
    final session = now.isEmpty ? all.take(3).toList() : now;
    final sessionTitle = _slotTitle[slot] ?? 'Practice';
    final daily = all.isEmpty
        ? null
        : all[DateTime.now().difference(DateTime(2026)).inDays.abs() % all.length];

    // One photo per card, never twice on this page.
    final pics = UltraPics();
    pics.next();
    final featuredPics = [for (final w in featured) pics.forWord(w.word)];
    final dailyPic = daily == null ? '' : pics.forWord(daily.word);
    final trend = store.take(6).toList();
    final trendPics = [for (final e in trend) pics.forWord(e.word)];
    final collectionPics = [for (var i = 0; i < 6; i++) pics.next()];
    final shelf = store.skip(trend.length).take(4).toList();
    final shelfPics = [for (final e in shelf) pics.forWord(e.word)];
    final routinePic = pics.next();

    return Scaffold(
      key: const ValueKey('ultra-home'),
      backgroundColor: U.bg,
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: Listenable.merge([
            NotifStore.instance,
            CartBag.instance,
            PracticeProgress.instance,
            StorePrices.instance,
            Settings.instance,
          ]),
          builder: (context, _) => ListView(
            padding: EdgeInsets.zero,
            children: [
              UTopBar(
                titleWidget: const NowssBLogo(height: 32, color: U.ink),
                actions: [
                  URoundIcon(
                    icon: Icons.notifications_none_rounded,
                    tooltip: 'Notifications',
                    badge: NotifStore.instance.unreadCount,
                    onTap: () => showNotificationsSheet(context),
                  ),
                  const USettingsButton(),
                ],
              ),
              USearch(
                controller: _search,
                hint: 'Search words, meanings, origins',
                onChanged: (v) => setState(() => _query = v),
              ),
              const SizedBox(height: 14),
              UChipRow(
                labels: _filters,
                selected: _filter,
                onPick: _pickFilter,
              ),
              if (q.isNotEmpty) ...[
                USectionHead(results.isEmpty ? 'No words found' : 'Results'),
                Builder(builder: (context) {
                  final rp = UltraPics();
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      children: [
                        for (final w in results)
                          URow(
                            title: w.word,
                            subtitle: w.meaning,
                            image: rp.forWord(w.word),
                            onTap: () => _openWord(w),
                          ),
                      ],
                    ),
                  );
                }),
              ] else ...[
                const SizedBox(height: 18),
                _MiniMeditation(
                  when: dayPartFor(DayClock.now()).label,
                  onStart: () => _practise(session, sessionTitle),
                  onStore: () => _go(3),
                  onRequest: () => _push(const RequestWordsScreen()),
                  onEarn: () => _push(const EarningsScreen()),
                ),
                const USectionHead('Daily Life'),
                const DailyLifeHomeCard(),
                USectionHead('Your streak', onSeeAll: () => _push(const UltraStreakPage())),
                UltraStreakCard(onTap: () => _push(const UltraStreakPage())),
                USectionHead('Quotes', seeAll: 'See all', onSeeAll: () => _push(const UltraQuotesPage())),
                UltraQuotesCard(key: ValueKey('quotes-${Settings.instance.topPicksSkin}')),
                USectionHead('My Notes', seeAll: 'See all', onSeeAll: () => _push(const UltraNotesPage())),
                UltraNotesSectionCard(onOpenPage: () => _push(const UltraNotesPage())),
                const HomeNowssbEarnSection(),
                USectionHead('Featured', onSeeAll: () => _go(2)),
                SizedBox(
                  key: const ValueKey('ultra-featured'),
                  height: Settings.instance.topPicksSkin ? 132 : 268,
                  child: featured.isEmpty
                      ? const Center(
                          child: CircularProgressIndicator(color: U.ink))
                      : ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          itemCount: featured.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(width: 12),
                          itemBuilder: (_, i) {
                            final w = featured[i];
                            if (!Settings.instance.topPicksSkin) {
                              // Each card is its own word: its own 3D clip,
                              // its own word page and its own session.
                              return SizedBox(
                                width: 214,
                                height: 268,
                                child: _BannerCard(
                                  key: ValueKey('featured-card-${w.word}'),
                                  orbIndex: i,
                                  title: w.word,
                                  subtitle: nwsbPlain(w.meaning),
                                  actionLabel: 'Practise',
                                  actionKey: ValueKey('featured-practise-${w.word}'),
                                  onAction: () => _practise([w], w.word),
                                  onTap: () => _openWord(w),
                                ),
                              );
                            }
                            return SizedBox(
                              width: 280,
                              child: _OrbGlassCard(
                                key: ValueKey('featured-card-${w.word}'),
                                orbIndex: i,
                                title: w.word,
                                subtitle: nwsbPlain(w.meaning),
                                actionLabel: 'Practise',
                                onAction: () => _practise([w], w.word),
                                onTap: () => _openWord(w),
                              ),
                            );
                          },
                        ),
                ),
                if (daily != null) ...[
                  const USectionHead('Word of the day'),
                  _DailyCard(
                    word: daily,
                    art: dailyPic,
                    onPractise: () => _practise([daily], daily.word),
                    onOpen: () => _openWord(daily),
                  ),
                ],
                if (trend.isNotEmpty) ...[
                  USectionHead('Trending now', onSeeAll: () => _go(3)),
                  SizedBox(
                    key: const ValueKey('ultra-trending'),
                    height: 132,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: trend.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (_, i) {
                        final e = trend[i];
                        final pic = trendPics[i];
                        final id = 'word:${e.word.toLowerCase()}';
                        final p = StorePrices.instance.priceFor(id);
                        final origin = wordOriginFor(e.word, e.root);
                        return SizedBox(
                          width: 300,
                          child: _OrbGlassCard(
                            orbIndex: i + 4,
                            title: e.word,
                            subtitle: [
                              if (origin.country.isNotEmpty) origin.country,
                              if (p > 0) inr(p),
                            ].join(' · '),
                            actionLabel: 'Buy now',
                            onAction: () => storeBuyNow(
                                context,
                                wordBagItem(
                                    name: e.word, root: e.root, img: pic, price: p)),
                            onTap: () => _openStoreWord(e, pic),
                          ),
                        );
                      },
                    ),
                  ),
                ],
                const USectionHead('Browse collections'),
                SizedBox(
                  key: const ValueKey('ultra-collections'),
                  height: 148,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    children: [
                      for (final (i, (label, sub, open)) in <(String, String, VoidCallback)>[
                        ('Countries', 'Words that name a country', () => _push(const UltraStore(initialFilter: 'Countries', pushed: true))),
                        ('Famous Words', 'Loved words from around the world', () => _push(const UltraStore(initialFilter: 'Famous Words', pushed: true))),
                        ('Capitals', 'Capital city words', () => _push(const UltraStore(initialFilter: 'Capitals', pushed: true))),
                        ('Currencies', 'Including MANAT', () => _push(const UltraStore(initialFilter: 'Currencies', pushed: true))),
                        ('Meanings', 'Picture meanings', () => _push(const UltraMeaningStore())),
                        ('eBook', 'The Shabdapathy Codex', () => _push(const UltraEbooksStore())),
                      ].indexed) ...[
                        if (i > 0) const SizedBox(width: 12),
                        SizedBox(
                          width: 280,
                          child: _OrbGlassCard(
                            key: ValueKey('ultra-collection-$label'),
                          orbIndex: i + 8,
                            title: label,
                            subtitle: sub,
                            actionLabel: 'Open',
                            onAction: open,
                            onTap: open,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const USectionHead('Your routine'),
                _RoutineCard(
                  art: routinePic,
                  onTap: () => _push(const MyRoutineScreen()),
                  onProfile: () => _push(const MyProgressScreen()),
                ),
                if (shelf.isNotEmpty) ...[
                  USectionHead('Inside the store', onSeeAll: () => _go(3)),
                  SizedBox(
                    key: const ValueKey('ultra-shelf'),
                    height: 132,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: shelf.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (_, i) => SizedBox(
                        width: 300,
                        child: _ShelfCard(
                          entry: shelf[i],
                          art: shelfPics[i],
                          orbIndex: i + 2,
                          onOpen: () => _openStoreWord(shelf[i], shelfPics[i]),
                          onCart: () => _push(const CartPage()),
                        ),
                      ),
                    ),
                  ),
                ],
                const USectionHead('More from NowssB'),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: _InfoCard(
                            key: const ValueKey('ultra-plans'),
                            icon: Icons.workspace_premium_outlined,
                            title: 'All-Access Plans',
                            sub: 'Every word, meaning and eBook',
                            cta: 'See plans',
                            dark: true,
                            onTap: () => _push(const SubscriptionScreen()),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _InfoCard(
                            key: const ValueKey('ultra-earn'),
                            icon: Icons.savings_outlined,
                            title: 'NowssB Earn',
                            sub: 'Coins, referrals and rewards',
                            cta: 'Open Earn',
                            onTap: () => _push(const EarningsScreen()),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const UNavGap(),
            ],
          ),
        ),
      ),
    );
  }
}

const _kCardBorder = Color(0xFFECECEF);

BoxDecoration _cardBox({bool dark = false}) => BoxDecoration(
      color: dark ? const Color(0xFF131622) : Colors.white,
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: dark ? const Color(0xFF131622) : _kCardBorder),
    );

class _HelloLine extends StatefulWidget {
  const _HelloLine();

  @override
  State<_HelloLine> createState() => _HelloLineState();
}

class _HelloLineState extends State<_HelloLine> {
  @override
  void initState() {
    super.initState();
    nowssbDisplayName.addListener(_onName);
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('nowssb_name')?.trim() ?? '';
    if (saved.isNotEmpty) nowssbDisplayName.value = saved;
    if (mounted) setState(() {});
  }

  void _onName() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    nowssbDisplayName.removeListener(_onName);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final name = nowssbDisplayName.value.trim();
    final hello = name.isEmpty ? 'Hello' : 'Hello, $name!';
    final onSage = Settings.instance.topPicksSkin;
    final text = Text(
      hello,
      maxLines: 1,
      overflow: onSage ? TextOverflow.visible : TextOverflow.ellipsis,
      softWrap: false,
      style: uText(34, FontWeight.w300, spacing: -0.8, height: 1, color: onSage ? const Color(0xFFEBE5B9) : U.ink),
    );
    if (!onSage) return text;
    // Sculpt: the full greeting always shows; it shrinks to fit instead of
    // cutting off with an ellipsis on narrow phones or large text.
    return FittedBox(
      key: const ValueKey('sculpt-hello-fit'),
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: text,
    );
  }
}

class _MiniMeditation extends StatelessWidget {
  const _MiniMeditation({
    required this.when,
    required this.onStart,
    required this.onStore,
    required this.onRequest,
    required this.onEarn,
  });

  final String when;
  final VoidCallback onStart;
  final VoidCallback onStore;
  final VoidCallback onRequest;
  final VoidCallback onEarn;

  @override
  Widget build(BuildContext context) {
    final picks = Settings.instance.topPicksSkin;
    final orbs = Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _FocusOrb(
          label: 'Store',
          variant: OrbSlots.homeStore,
          mark: NwsbMarks.bag,
          plant: kSculptHomeStore,
          onTap: onStore,
          light: picks,
        ),
        _FocusOrb(
          label: 'Request',
          variant: OrbSlots.homeRequest,
          mark: NwsbMarks.word,
          plant: kSculptHomeRequest,
          onTap: onRequest,
          light: picks,
        ),
        _FocusOrb(
          label: 'Earn',
          variant: OrbSlots.homeEarn,
          mark: NwsbMarks.piggy,
          plant: kSculptHomeEarn,
          onTap: onEarn,
          light: picks,
        ),
      ],
    );
    final helloBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _HelloLine(),
        const SizedBox(height: 16),
        orbs,
      ],
    );
    return Padding(
      key: const ValueKey('ultra-today'),
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (picks)
            ClipRRect(
              borderRadius: BorderRadius.circular(32),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(8, 22, 8, 20),
                decoration: const BoxDecoration(color: Color(0xFF5F8D6A)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      height: 78,
                      child: Stack(
                        children: [
                          const Align(
                            alignment: Alignment.centerLeft,
                            child: Padding(
                              padding: EdgeInsets.only(left: 8, right: 88),
                              child: _HelloLine(),
                            ),
                          ),
                          Positioned(
                            right: 4,
                            top: 0,
                            child: const GrovePlant(asset: kGroveBush, size: 78),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    orbs,
                  ],
                ),
              ),
            )
          else
            helloBlock,
          const SizedBox(height: 18),
          _MilkyPlayer(when: when, onStart: onStart),
        ],
      ),
    );
  }
}

class _FocusOrb extends StatelessWidget {
  const _FocusOrb({
    required this.label,
    required this.variant,
    required this.mark,
    required this.plant,
    required this.onTap,
    this.light = false,
  });

  final String label;
  final OrbVariant variant;
  final String mark;
  final String plant;
  final VoidCallback onTap;
  final bool light;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        children: [
          if (light)
            GrovePlant(asset: plant, size: 78)
          else
            Container(
            width: 78,
            height: 78,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.16),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: ClipOval(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  UniqueOrb(variant: variant),
                  Center(
                    child: NwsbIcon(mark, size: 26, color: Colors.white, strokeWidth: 1.7),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(label, style: uText(12, FontWeight.w500, color: light ? const Color(0xFFF4F1DC) : const Color(0xFF3A3A42))),
        ],
      ),
    );
  }
}

class _BannerCard extends StatelessWidget {
  const _BannerCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.orbIndex,
    required this.actionLabel,
    this.actionKey,
    required this.onAction,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final int orbIndex;
  final String actionLabel;
  final Key? actionKey;
  final VoidCallback onAction;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const fills = [
      Color(0xFF1C6B72),
      Color(0xFFC45A32),
      Color(0xFF5B4B9A),
      Color(0xFF2F6F4E),
      Color(0xFFB4536A),
      Color(0xFF2C4E86),
    ];
    const arts = [
      'assets/images/update_orb_teal.png',
      'assets/images/player_home_orb.png',
      'assets/images/update_orb_lavender.png',
      'assets/images/update_orb_coral.png',
      'assets/images/earn_orb_amber.jpg',
      'assets/images/earn_orb_blue.jpg',
    ];
    final fill = fills[orbIndex % fills.length];
    final art = arts[orbIndex % arts.length];
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(color: fill.withValues(alpha: 0.38), blurRadius: 22, offset: const Offset(0, 10)),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: Stack(
            fit: StackFit.expand,
            children: [
              ColoredBox(color: fill),
              Positioned(
                top: -8,
                left: 8,
                right: 8,
                height: 148,
                child: Image.asset(art, fit: BoxFit.contain, filterQuality: FilterQuality.high),
              ),
              Positioned(
                left: 10,
                right: 10,
                bottom: 10,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: BackdropFilter(
                    filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.45)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: uText(18, FontWeight.w700, color: Colors.white, spacing: -0.3)),
                          const SizedBox(height: 2),
                          Text(subtitle,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: uText(12, FontWeight.w500, color: const Color(0xE6FFFFFF), height: 1.25)),
                          const SizedBox(height: 8),
                          UPillButton(
                            key: actionKey,
                            label: actionLabel,
                            icon: Icons.arrow_outward_rounded,
                            light: false,
                            solid: true,
                            expand: true,
                            onTap: onAction,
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
      ),
    );
  }
}

class _OrbGlassCard extends StatelessWidget {
  const _OrbGlassCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.orbIndex,
    required this.actionLabel,
    required this.onAction,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final int orbIndex;
  final String actionLabel;
  final VoidCallback onAction;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final grove = Settings.instance.topPicksSkin;
    final titleColor = grove ? kGroveCream : const Color(0xFF17171C);
    final subColor = grove ? const Color(0xCCEBE5B9) : const Color(0xFF6A6A74);
    if (grove) {
      return GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.centerLeft,
          children: [
            Container(
              margin: const EdgeInsets.only(left: 30),
              constraints: const BoxConstraints(minHeight: 116),
              padding: const EdgeInsets.fromLTRB(56, 12, 12, 12),
              decoration: sculptCardDecoration(),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: uText(17, FontWeight.w600, color: kGroveCream, spacing: -0.2)),
                        const SizedBox(height: 2),
                        Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: uText(12, FontWeight.w500, color: Colors.white.withValues(alpha: 0.78), height: 1.25)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: onAction,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(15),
                        boxShadow: [
                          BoxShadow(color: const Color(0xFF102416).withValues(alpha: 0.22), blurRadius: 6, offset: const Offset(0, 3)),
                        ],
                      ),
                      child: Text(actionLabel, style: uText(12, FontWeight.w700, color: kGroveInk)),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              left: -6,
              child: IgnorePointer(
                child: GrovePlant(asset: sculptPlantFor('home-card:$title', pool: kSculptHomeCardPlants), size: 90),
              ),
            ),
          ],
        ),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 22, sigmaY: 22),
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: Container(
            constraints: const BoxConstraints(minHeight: 116),
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              color: grove ? kGroveSage : null,
              gradient: grove
                  ? null
                  : LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.white.withValues(alpha: 0.86),
                        Colors.white.withValues(alpha: 0.62),
                      ],
                    ),
              border: Border.all(color: grove ? const Color(0x66EBE5B9) : Colors.white.withValues(alpha: 0.95), width: 1.2),
            ),
            child: Row(
              children: [
                if (grove)
                  GrovePlant(asset: sculptPlantFor('home-card:$title', pool: kSculptHomeCardPlants), size: 72)
                else
                  ClipOval(
                  child: SizedBox(
                    width: 64,
                    height: 64,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        UniqueOrb(variant: OrbSlots.homeCard(orbIndex)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: uText(16, FontWeight.w700, color: titleColor, spacing: -0.3)),
                      const SizedBox(height: 2),
                      Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: uText(12, FontWeight.w500, color: subColor, height: 1.25)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: onAction,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: grove ? kGroveCream : const Color(0xFF17171C),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(actionLabel, style: uText(12, FontWeight.w600, color: grove ? kGroveInk : Colors.white)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MilkyPlayer extends StatelessWidget {
  const _MilkyPlayer({required this.when, required this.onStart});

  final String when;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final grove = Settings.instance.topPicksSkin;
    if (grove) {
      return GestureDetector(
        key: const ValueKey('ultra-start-practice'),
        onTap: onStart,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          height: 112,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.centerLeft,
            children: [
              Positioned.fill(
                left: 30,
                child: Container(
                  decoration: sculptCardDecoration(),
                  padding: const EdgeInsets.fromLTRB(60, 12, 14, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(when, style: uText(13, FontWeight.w500, color: Colors.white.withValues(alpha: 0.78))),
                            const SizedBox(height: 2),
                            Text('Start your meditation', maxLines: 2, overflow: TextOverflow.ellipsis,
                                style: uText(18, FontWeight.w600, color: kGroveCream, spacing: -0.2, height: 1.15)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      const SculptActionTile(
                        size: 52,
                        child: Icon(Icons.play_arrow_rounded, color: kGroveInk, size: 28),
                      ),
                    ],
                  ),
                ),
              ),
              const Positioned(
                left: -6,
                child: IgnorePointer(child: GrovePlant(asset: kSculptHomeMorning, size: 94)),
              ),
            ],
          ),
        ),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 22, sigmaY: 22),
        child: GestureDetector(
          key: const ValueKey('ultra-start-practice'),
          onTap: onStart,
          behavior: HitTestBehavior.opaque,
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              color: grove ? kGroveSage : null,
              gradient: grove
                  ? null
                  : LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.white.withValues(alpha: 0.82),
                        Colors.white.withValues(alpha: 0.58),
                      ],
                    ),
              border: Border.all(color: grove ? const Color(0x66EBE5B9) : Colors.white.withValues(alpha: 0.95), width: 1.2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: grove ? 0.16 : 0.06),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Row(
              children: [
                if (grove)
                  const GrovePlant(asset: kSculptHomeMorning, size: 78)
                else
                  Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF7AA0FF).withValues(alpha: 0.35),
                        blurRadius: 18,
                      ),
                    ],
                  ),
                  child: const ClipOval(
                    child: UniqueOrb(variant: OrbSlots.morning),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(when, style: uText(13, FontWeight.w600, color: grove ? const Color(0xCCEBE5B9) : const Color(0xFF6A6A74), spacing: 0.2)),
                      const SizedBox(height: 2),
                      Text(
                        'Start your meditation',
                        maxLines: 2,
                        style: uText(18, FontWeight.w600, color: grove ? kGroveCream : const Color(0xFF17171C), spacing: -0.3, height: 1.15),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: grove ? kGroveCream : const Color(0xFF17171C),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.16),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Icon(Icons.play_arrow_rounded, color: grove ? kGroveInk : Colors.white, size: 28),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DailyCard extends StatelessWidget {
  const _DailyCard({
    required this.word,
    required this.art,
    required this.onPractise,
    required this.onOpen,
  });
  final Word word;
  final String art;
  final VoidCallback onPractise;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final id = 'word:${word.word.toLowerCase()}';
    final bag = CartBag.instance;
    final saved = bag.inWish(id);
    final meaning = nwsbPlain(word.meaning);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: GestureDetector(
        key: const ValueKey('ultra-daily'),
        behavior: HitTestBehavior.opaque,
        onTap: onOpen,
        child: Container(
          height: groveOn ? 168 : 228,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            boxShadow: groveOn
                ? null
                : [
                    BoxShadow(
                      color: const Color(0xFFC45A32).withValues(alpha: 0.32),
                      blurRadius: 22,
                      offset: const Offset(0, 10),
                    ),
                  ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: groveOn
                ? Container(
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                    color: const Color(0xFFE7E7EA),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const GroveOrbReplacement(slot: 5, plant: kGroveMonstera),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(word.word,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: uText(22, FontWeight.w800, color: const Color(0xFF1A1A1C), spacing: -0.4)),
                            ),
                          ],
                        ),
                        const Spacer(),
                        Row(
                          children: [
                            Expanded(
                              child: UPillButton(
                                label: 'Practise',
                                icon: Icons.arrow_outward_rounded,
                                light: false,
                                solid: true,
                                expand: true,
                                onTap: onPractise,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: UPillButton(
                                key: const ValueKey('ultra-daily-save'),
                                label: saved ? 'Saved' : 'Save',
                                icon: saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                                expand: true,
                                onTap: () {
                                  if (saved) {
                                    bag.removeWishlist(id);
                                  } else {
                                    bag.addWishlist(wordBagItem(
                                        name: word.word,
                                        root: word.origin,
                                        img: art,
                                        price: StorePrices.instance.priceFor(id)));
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  )
                : Stack(
                    fit: StackFit.expand,
                    children: [
                      const ColoredBox(color: Color(0xFFC45A32)),
                      Positioned(
                        right: -12,
                        top: -6,
                        width: 168,
                        height: 168,
                        child: Image.asset('assets/images/player_home_orb.png', fit: BoxFit.contain),
                      ),
                      Positioned(
                        left: 12,
                        right: 12,
                        bottom: 12,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: BackdropFilter(
                            filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                            child: Container(
                              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.22),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: Colors.white.withValues(alpha: 0.45)),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(word.word,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: uText(22, FontWeight.w700, color: Colors.white, spacing: -0.4)),
                                  if (meaning.isNotEmpty) ...[
                                    const SizedBox(height: 2),
                                    Text(meaning,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: uText(13, FontWeight.w500, color: const Color(0xE6FFFFFF), height: 1.25)),
                                  ],
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: UPillButton(
                                          label: 'Practise',
                                          icon: Icons.arrow_outward_rounded,
                                          light: false,
                                          solid: true,
                                          expand: true,
                                          onTap: onPractise,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: UPillButton(
                                          key: const ValueKey('ultra-daily-save'),
                                          label: saved ? 'Saved' : 'Save',
                                          icon: saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                                          expand: true,
                                          onTap: () {
                                            if (saved) {
                                              bag.removeWishlist(id);
                                            } else {
                                              bag.addWishlist(wordBagItem(
                                                  name: word.word,
                                                  root: word.origin,
                                                  img: art,
                                                  price: StorePrices.instance.priceFor(id)));
                                            }
                                          },
                                        ),
                                      ),
                                    ],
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
        ),
      ),
    );
  }
}

class _RoutineCard extends StatelessWidget {
  const _RoutineCard({required this.art, required this.onTap, required this.onProfile});
  final String art;
  final VoidCallback onTap;
  final VoidCallback onProfile;

  @override
  Widget build(BuildContext context) {
    final p = PracticeProgress.instance;
    final days = p.thisWeekDays;
    const names = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: GestureDetector(
        key: const ValueKey('ultra-routine'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF7D4CFF).withValues(alpha: groveOn ? 0.08 : 0.28),
                blurRadius: 24,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: Stack(
              children: [
                Positioned.fill(
                  child: groveOn
                      ? const ColoredBox(color: Color(0xFFF7F6F2))
                      : const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [Color(0xFF1A1430), Color(0xFF0A0D1C)],
                            ),
                          ),
                        ),
                ),
                if (!groveOn)
                  Positioned(
                    right: -18,
                    top: -10,
                    width: 150,
                    height: 150,
                    child: Image.asset('assets/images/update_orb_teal.png', fit: BoxFit.contain),
                  ),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (groveOn) const GroveOrbReplacement(size: 72, slot: 8),
                          if (groveOn) const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Your routine',
                                    style: uText(22, FontWeight.w800,
                                        spacing: -0.4, color: groveOn ? U.ink : Colors.white)),
                                const SizedBox(height: 4),
                                Text('${p.streak} day streak',
                                    style: uText(13, FontWeight.w600,
                                        color: groveOn ? U.ink2 : const Color(0xFFD8CCFF))),
                                Text('${p.todaySessions} today · ${p.totalMinutes} minutes',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: uText(12.5, FontWeight.w500,
                                        color: groveOn ? U.muted : const Color(0xCCFFFFFF))),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          for (var i = 0; i < 7; i++)
                            Column(
                              children: [
                                ClipOval(
                                  child: BackdropFilter(
                                    filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                                    child: Container(
                                      width: 32,
                                      height: 32,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: i < days.length && days[i].done
                                            ? const Color(0xFF7D4CFF)
                                            : (groveOn
                                                ? U.chip
                                                : Colors.white.withValues(alpha: 0.12)),
                                        border: Border.all(
                                          color: i < days.length && days[i].isToday
                                              ? const Color(0xFFE8DEFF)
                                              : Colors.white.withValues(alpha: groveOn ? 0.0 : 0.28),
                                          width: i < days.length && days[i].isToday ? 1.6 : 1,
                                        ),
                                      ),
                                      child: i < days.length && days[i].done
                                          ? const Icon(Icons.check_rounded, size: 14, color: Colors.white)
                                          : null,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(names[i],
                                    style: uText(11, FontWeight.w600,
                                        color: groveOn ? U.muted : const Color(0xCCFFFFFF))),
                              ],
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: UPillButton(
                              label: 'Open',
                              icon: Icons.arrow_outward_rounded,
                              light: false,
                              solid: true,
                              expand: true,
                              onTap: onTap,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: UPillButton(
                              label: 'Progress',
                              expand: true,
                              onTap: onProfile,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ShelfCard extends StatelessWidget {
  const _ShelfCard({
    required this.entry,
    required this.art,
    required this.orbIndex,
    required this.onOpen,
    required this.onCart,
  });
  final RmWordEntry entry;
  final String art;
  final int orbIndex;
  final VoidCallback onOpen;
  final VoidCallback onCart;

  @override
  Widget build(BuildContext context) {
    final id = 'word:${entry.word.toLowerCase()}';
    final price = StorePrices.instance.priceFor(id);
    final inCart = CartBag.instance.inCart(id);
    final item = wordBagItem(name: entry.word, root: entry.root, img: art, price: price);
    return _OrbGlassCard(
      orbIndex: orbIndex,
      title: entry.word,
      subtitle: price > 0 ? inr(price) : 'Free',
      actionLabel: inCart ? 'In Cart' : 'Buy',
      onAction: inCart ? onCart : () => storeBuyNow(context, item),
      onTap: onOpen,
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    super.key,
    required this.icon,
    required this.title,
    required this.sub,
    required this.cta,
    required this.onTap,
    this.dark = false,
  });
  final IconData icon;
  final String title;
  final String sub;
  final String cta;
  final VoidCallback onTap;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final ink = dark ? Colors.white : U.ink;
    final muted = dark ? U.darkMuted : U.muted;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: _cardBox(dark: dark),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: dark ? const Color(0xFF262A3A) : U.chip,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 20, color: ink),
            ),
            const SizedBox(height: 12),
            Text(title, maxLines: 2, style: uText(15, FontWeight.w700, color: ink, height: 1.15)),
            const SizedBox(height: 4),
            Text(sub,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: uText(12, FontWeight.w500, color: muted, height: 1.3)),
            const SizedBox(height: 12),
            Row(
              children: [
                Flexible(
                  child: Text(cta,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: uText(13, FontWeight.w700, color: ink)),
                ),
                const SizedBox(width: 4),
                Icon(Icons.arrow_forward_rounded, size: 16, color: ink),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
