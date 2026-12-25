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
import '../../widgets/nwsb_icon.dart';
import '../../widgets/nowssb_logo.dart';
import 'ultra_nav.dart';
import 'ultra_notes.dart';
import 'ultra_quotes.dart';
import 'ultra_streak.dart';
import 'ultra_tabs.dart';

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
  }

  @override
  void dispose() {
    ContentStore.instance.removeListener(_refresh);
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
    final trendPic = store.isEmpty ? '' : pics.forWord(store.first.word);
    final collectionPics = [for (var i = 0; i < 6; i++) pics.next()];
    final shelf = store.skip(1).take(4).toList();
    final shelfPics = [for (final e in shelf) pics.forWord(e.word)];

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
          ]),
          builder: (context, _) => ListView(
            padding: EdgeInsets.zero,
            children: [
              UTopBar(
                titleWidget: const NowssBLogo(height: 27, color: U.ink),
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
                USectionHead('Your streak', onSeeAll: () => _push(const UltraStreakPage())),
                UltraStreakCard(onTap: () => _push(const UltraStreakPage())),
                USectionHead('Quotes', seeAll: 'See all', onSeeAll: () => _push(const UltraQuotesPage())),
                const UltraQuotesCard(),
                USectionHead('My Notes', seeAll: 'See all', onSeeAll: () => _push(const UltraNotesPage())),
                UltraNotesSectionCard(onOpenPage: () => _push(const UltraNotesPage())),
                USectionHead('Featured', onSeeAll: () => _go(2)),
                SizedBox(
                  key: const ValueKey('ultra-featured'),
                  height: 248,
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
                            return SizedBox(
                              width: 214,
                              child: UFeatureCard(
                                image: featuredPics[i],
                                word: w.word,
                                mark: i.isEven ? NwsbMarks.word : null,
                                title: w.word,
                                subtitle: w.meaning,
                                stats: [
                                  (Icons.graphic_eq_rounded, '3 stages'),
                                  if (w.origin.isNotEmpty)
                                    (Icons.public_rounded, w.origin),
                                ],
                                primaryLabel: 'Practise',
                                onPrimary: () => _practise([w], w.word),
                                secondaryLabel: 'Open',
                                onSecondary: () => _openWord(w),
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
                if (store.isNotEmpty) ...[
                  USectionHead('Trending now', onSeeAll: () => _go(3)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: AspectRatio(
                      key: const ValueKey('ultra-trending'),
                      aspectRatio: 1.45,
                      child: Builder(builder: (context) {
                        final e = store.first;
                        final id = 'word:${e.word.toLowerCase()}';
                        final p = StorePrices.instance.priceFor(id);
                        final origin = wordOriginFor(e.word, e.root);
                        return UFeatureCard(
                          image: trendPic,
                          word: e.word,
                          mark: NwsbMarks.word,
                          title: e.word,
                          subtitle: [
                            if (origin.country.isNotEmpty) origin.country,
                            if (p > 0) inr(p),
                          ].join(' · '),
                          heart: CartBag.instance.inWish(id),
                          onHeart: () {
                            final bag = CartBag.instance;
                            if (bag.inWish(id)) {
                              bag.removeWishlist(id);
                            } else {
                              bag.addWishlist(wordBagItem(
                                  name: e.word, root: e.root, img: trendPic, price: p));
                            }
                          },
                          primaryLabel: 'Buy now',
                          onPrimary: () => storeBuyNow(
                              context,
                              wordBagItem(
                                  name: e.word, root: e.root, img: trendPic, price: p)),
                          secondaryLabel: 'See all',
                          onSecondary: () => _go(3),
                          onTap: () => _openStoreWord(e, trendPic),
                        );
                      }),
                    ),
                  ),
                ],
                const USectionHead('Browse collections'),
                SizedBox(
                  key: const ValueKey('ultra-collections'),
                  height: 150,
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
                        ('eBooks', 'Read and practise', () => _push(const UltraEbooksStore())),
                      ].indexed) ...[
                        if (i > 0) const SizedBox(width: 10),
                        _CollectionTile(
                          key: ValueKey('ultra-collection-${label}'),
                          label: label,
                          sub: sub,
                          art: collectionPics[i],
                          orb: i.isEven,
                          mark: const [
                            NwsbMarks.word,
                            NwsbMarks.meaning,
                            NwsbMarks.word,
                            NwsbMarks.earn,
                            NwsbMarks.meaning,
                            NwsbMarks.book,
                          ][i],
                          onTap: open,
                        ),
                      ],
                    ],
                  ),
                ),
                const USectionHead('Your routine'),
                _RoutineCard(
                  onTap: () => _push(const MyRoutineScreen()),
                  onProfile: () => _go(4),
                ),
                if (shelf.isNotEmpty) ...[
                  USectionHead('Inside the store', onSeeAll: () => _go(3)),
                  SizedBox(
                    key: const ValueKey('ultra-shelf'),
                    height: 262,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: shelf.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (_, i) => _ShelfCard(
                        entry: shelf[i],
                        art: shelfPics[i],
                        orb: i.isEven,
                        onOpen: () => _openStoreWord(shelf[i], shelfPics[i]),
                        onCart: () => _push(const CartPage()),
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
                            mark: NwsbMarks.book,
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
                            mark: NwsbMarks.piggy,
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
    return Text(
      hello,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: uText(34, FontWeight.w300, spacing: -0.8, height: 1),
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
    return Padding(
      key: const ValueKey('ultra-today'),
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _HelloLine(),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _FocusOrb(
                label: 'Store',
                asset: 'assets/player_entry/orb_calm.png',
                loop: 'assets/player_entry/orb_calm_loop.mp4',
                mark: NwsbMarks.bag,
                onTap: onStore,
              ),
              _FocusOrb(
                label: 'Request',
                asset: 'assets/player_entry/orb_clarity.png',
                loop: 'assets/player_entry/orb_clarity_loop.mp4',
                mark: NwsbMarks.word,
                onTap: onRequest,
              ),
              _FocusOrb(
                label: 'Earn',
                asset: 'assets/player_entry/orb_evening.png',
                loop: 'assets/player_entry/orb_evening_loop.mp4',
                mark: NwsbMarks.piggy,
                onTap: onEarn,
              ),
            ],
          ),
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
    required this.asset,
    required this.loop,
    required this.mark,
    required this.onTap,
  });

  final String label;
  final String asset;
  final String loop;
  final String mark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        children: [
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
                  Image.asset(
                    asset,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) =>
                        const ColoredBox(color: Color(0xFFE8E8EE)),
                  ),
                  OrbLoopVideo(asset: loop),
                  Center(
                    child: NwsbIcon(mark, size: 26, color: Colors.white, strokeWidth: 1.7),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(label, style: uText(12, FontWeight.w500, color: const Color(0xFF3A3A42))),
        ],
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
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withValues(alpha: 0.82),
                  Colors.white.withValues(alpha: 0.58),
                ],
              ),
              border: Border.all(color: Colors.white.withValues(alpha: 0.95), width: 1.2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Row(
              children: [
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
                  child: ClipOval(
                    child: Image.asset(
                      'assets/player/sotto_listening_orb_still.jpg',
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Image.asset(
                        'assets/images/player_home_orb.png',
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(when, style: uText(13, FontWeight.w600, color: const Color(0xFF6A6A74), spacing: 0.2)),
                      const SizedBox(height: 2),
                      Text(
                        'Start your meditation',
                        maxLines: 2,
                        style: uText(18, FontWeight.w600, color: const Color(0xFF17171C), spacing: -0.3, height: 1.15),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: const Color(0xFF17171C),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.16),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 28),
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
    final say = word.phonetic.isNotEmpty
        ? word.phonetic
        : (word.translit.isNotEmpty ? word.translit : word.deva);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: GestureDetector(
        key: const ValueKey('ultra-daily'),
        behavior: HitTestBehavior.opaque,
        onTap: onOpen,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: _cardBox(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(46),
                    child: SizedBox(
                      width: 92,
                      height: 92,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          MarkOrb(mark: NwsbMarks.word, seed: word.word, size: 92),
                          Center(
                            child: ClipOval(
                              child: SizedBox(
                                width: 52,
                                height: 52,
                                child: UImage(art, word: word.word),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(word.word,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: uText(24, FontWeight.w800, spacing: -0.4)),
                        if (say.isNotEmpty)
                          Text('/ ${say} /',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: uText(13, FontWeight.w500, color: U.ink2)),
                        const SizedBox(height: 4),
                        Text(
                            word.meaning.isNotEmpty
                                ? word.meaning
                                : 'Say it on the exhale.',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: uText(12.5, FontWeight.w500,
                                color: U.muted, height: 1.3)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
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
                      icon: saved
                          ? Icons.bookmark_rounded
                          : Icons.bookmark_border_rounded,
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
    );
  }
}

class _CollectionTile extends StatelessWidget {
  const _CollectionTile({
    super.key,
    required this.label,
    required this.sub,
    required this.art,
    required this.onTap,
    this.orb = false,
    this.mark = NwsbMarks.word,
  });
  final String label;
  final String sub;
  final String art;
  final VoidCallback onTap;
  final bool orb;
  final String mark;

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: 124,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: orb
                      ? Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.asset(
                              MarkOrb.orbs[label.hashCode.abs() % MarkOrb.orbs.length],
                              fit: BoxFit.cover,
                            ),
                            Center(child: NwsbIcon(mark, size: 34, color: Colors.white)),
                          ],
                        )
                      : SizedBox(width: 124, child: UImage(art)),
                ),
              ),
              const SizedBox(height: 7),
              Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: uText(13.5, FontWeight.w700)),
              Text(sub,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: uText(11.5, FontWeight.w500, color: U.muted)),
            ],
          ),
        ),
      );
}

class _RoutineCard extends StatelessWidget {
  const _RoutineCard({required this.onTap, required this.onProfile});
  final VoidCallback onTap;
  final VoidCallback onProfile;

  @override
  Widget build(BuildContext context) {
    final p = PracticeProgress.instance;
    final days = p.thisWeekDays;
    const names = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    Widget stat(String value, String label) => Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value, maxLines: 1, style: uText(22, FontWeight.w800, spacing: -0.4)),
              Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: uText(12, FontWeight.w500, color: U.muted)),
            ],
          ),
        );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: GestureDetector(
        key: const ValueKey('ultra-routine'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          decoration: _cardBox(),
          child: Column(
            children: [
              Row(
                children: [
                  stat('${p.streak}', 'day streak'),
                  stat('${p.todaySessions}', 'today'),
                  stat('${p.totalMinutes}', 'minutes'),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (var i = 0; i < 7; i++)
                    Column(
                      children: [
                        Container(
                          width: 30,
                          height: 30,
                          alignment: Alignment.center,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              MarkOrb(
                                mark: i.isEven ? NwsbMarks.word : NwsbMarks.sound,
                                seed: 'streak-$i',
                                size: 30,
                              ),
                              if (i < days.length && days[i].done)
                                const Icon(Icons.check_rounded, size: 15, color: Colors.white),
                            ],
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(names[i], style: uText(11, FontWeight.w600, color: U.muted)),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Container(height: 1, color: U.line),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: Text('Open my routine', style: uText(14, FontWeight.w600)),
                  ),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onProfile,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(children: [
                        Text('Progress', style: uText(13, FontWeight.w500, color: U.muted)),
                        const Icon(Icons.chevron_right_rounded, color: U.muted),
                      ]),
                    ),
                  ),
                ],
              ),
            ],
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
    required this.onOpen,
    required this.onCart,
    this.orb = false,
  });
  final RmWordEntry entry;
  final String art;
  final VoidCallback onOpen;
  final VoidCallback onCart;
  final bool orb;

  @override
  Widget build(BuildContext context) {
    final id = 'word:${entry.word.toLowerCase()}';
    final price = StorePrices.instance.priceFor(id);
    final inCart = CartBag.instance.inCart(id);
    final item = wordBagItem(name: entry.word, root: entry.root, img: art, price: price);
    return SizedBox(
      width: 156,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onOpen,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: orb
                    ? Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.asset(
                            MarkOrb.orbs[entry.word.hashCode.abs() % MarkOrb.orbs.length],
                            fit: BoxFit.cover,
                          ),
                          Center(
                            child: NwsbIcon(NwsbMarks.word, size: 40, color: Colors.white),
                          ),
                        ],
                      )
                    : SizedBox(width: 156, child: UImage(art)),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(entry.word,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: uText(14, FontWeight.w700)),
                ),
                Text(price > 0 ? inr(price) : 'Free',
                    style: uText(12.5, FontWeight.w600, color: U.ink2)),
              ],
            ),
            const SizedBox(height: 8),
            _MiniBtn(label: 'Buy now', filled: true, onTap: () => storeBuyNow(context, item)),
            const SizedBox(height: 6),
            _MiniBtn(
              label: inCart ? 'In Cart' : 'Add to Cart',
              filled: false,
              onTap: inCart ? onCart : () => storeAddToCart(context, item),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniBtn extends StatelessWidget {
  const _MiniBtn({required this.label, required this.filled, required this.onTap});
  final String label;
  final bool filled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: filled ? U.chipInk : U.chip,
            borderRadius: BorderRadius.circular(17),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(label,
                maxLines: 1,
                style: uText(12, FontWeight.w700, color: filled ? Colors.white : U.ink)),
          ),
        ),
      );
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
    this.mark,
  });
  final IconData icon;
  final String? mark;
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
            if (mark != null)
              MarkOrb(mark: mark!, seed: title, size: 42)
            else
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
