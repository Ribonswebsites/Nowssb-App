/// Normal #2 — Ultra Simple home, laid out like the left phone on slide 4
/// of the reference (bold title, flat search pill, pill filters, rounded
/// photo cards, white + dark pill buttons) and filled out with every part of
/// NowssB (Ribon, Dec 23: "add more thing more section"): today's practice,
/// featured words, the word of the day, trending, collections, routine and
/// streak, a store shelf, plans and Earn. No background video. Every card is
/// a real Store photograph and no two cards share one (ultra_art.dart).
library;

import 'package:flutter/material.dart';

import '../../data/cart_bag.dart';
import '../../data/content.dart';
import '../../data/models.dart';
import '../../data/notifications.dart';
import '../../data/practice_progress.dart';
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
import '../store/store_actions.dart';
import '../subscription.dart';
import '../word_detail.dart';
import '../../features/earn/earnings_screen.dart';
import 'ultra_art.dart';
import 'ultra_kit.dart';
import '../../widgets/nowssb_logo.dart';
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
    final heroPic = pics.next();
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
                _ReelPlayerSection(
                  prompt: session.isEmpty
                      ? 'A calm practice, spoken slowly, one word at a time.'
                      : session.take(4).map((w) => w.word).join(', '),
                  art: heroPic,
                  onStart: () => _practise(session, sessionTitle),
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

class _ReelPlayerSection extends StatefulWidget {
  const _ReelPlayerSection({
    required this.prompt,
    required this.art,
    required this.onStart,
  });

  final String prompt;
  final String art;
  final VoidCallback onStart;

  @override
  State<_ReelPlayerSection> createState() => _ReelPlayerSectionState();
}

class _ReelPlayerSectionState extends State<_ReelPlayerSection> {
  static const _orbs = <(String, String)>[
    ('Calm', 'assets/player_entry/orb_calm.png'),
    ('Clarity', 'assets/player_entry/orb_clarity.png'),
    ('Evening', 'assets/player_entry/orb_evening.png'),
  ];
  static const _durations = ['5s', '8s', '12s'];
  static const _styles = ['Cinematic', 'Anime', 'Realistic'];

  int _orb = 0;
  int _duration = 1;
  int _style = 0;

  @override
  Widget build(BuildContext context) {
    return Padding(
      key: const ValueKey('ultra-today'),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Hello', style: uText(34, FontWeight.w300, spacing: -0.8, height: 1)),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (var i = 0; i < _orbs.length; i++)
                _FocusOrb(
                  label: _orbs[i].$1,
                  asset: _orbs[i].$2,
                  selected: _orb == i,
                  onTap: () => setState(() => _orb = i),
                ),
            ],
          ),
          const SizedBox(height: 16),
          _CompactReel(
            prompt: widget.prompt,
            art: widget.art,
            durations: _durations,
            styles: _styles,
            duration: _duration,
            styleIndex: _style,
            onDuration: (i) => setState(() => _duration = i),
            onStyle: (i) => setState(() => _style = i),
            onStart: widget.onStart,
          ),
        ],
      ),
    );
  }
}

class _FocusOrb extends StatelessWidget {
  const _FocusOrb({
    required this.label,
    required this.asset,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String asset;
  final bool selected;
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
                  color: Colors.black.withValues(alpha: selected ? 0.28 : 0.16),
                  blurRadius: selected ? 18 : 10,
                  offset: const Offset(0, 6),
                ),
              ],
              border: Border.all(
                color: selected ? Colors.white : const Color(0x33FFFFFF),
                width: selected ? 2 : 1,
              ),
            ),
            child: ClipOval(
              child: Image.asset(
                asset,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFF1A1C24)),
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

class _CompactReel extends StatelessWidget {
  const _CompactReel({
    required this.prompt,
    required this.art,
    required this.durations,
    required this.styles,
    required this.duration,
    required this.styleIndex,
    required this.onDuration,
    required this.onStyle,
    required this.onStart,
  });

  final String prompt;
  final String art;
  final List<String> durations;
  final List<String> styles;
  final int duration;
  final int styleIndex;
  final ValueChanged<int> onDuration;
  final ValueChanged<int> onStyle;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF12141C),
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Prompt', style: uText(16, FontWeight.w700, color: Colors.white, spacing: -0.2)),
                    const SizedBox(height: 2),
                    Text(
                      'Review and adjust your practice',
                      style: uText(12, FontWeight.w400, color: const Color(0xFF8E93A3)),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.tune_rounded, color: Color(0xFFB7BCCB), size: 20),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFF1C1F2A),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              prompt,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: uText(13, FontWeight.w400, color: const Color(0xFFE6E8F0), height: 1.35),
            ),
          ),
          const SizedBox(height: 10),
          _ChipLine(
            label: 'Duration',
            values: durations,
            selected: duration,
            onPick: onDuration,
          ),
          const SizedBox(height: 8),
          _ChipLine(
            label: 'Style',
            values: styles,
            selected: styleIndex,
            onPick: onStyle,
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox(
              height: 112,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (art.isEmpty)
                    Image.asset(
                      'assets/images/player_home_aura.jpg',
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          const ColoredBox(color: Color(0xFF0B0D14)),
                    )
                  else
                    UImage(art),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x22000000), Color(0x66000000)],
                      ),
                    ),
                  ),
                  Center(
                    child: GestureDetector(
                      onTap: onStart,
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.play_arrow_rounded, color: Color(0xFF12141C), size: 28),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          GestureDetector(
            key: const ValueKey('ultra-start-practice'),
            onTap: onStart,
            behavior: HitTestBehavior.opaque,
            child: Container(
              height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFF3B6DFF),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text('Continue', style: uText(15, FontWeight.w700, color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChipLine extends StatelessWidget {
  const _ChipLine({
    required this.label,
    required this.values,
    required this.selected,
    required this.onPick,
  });

  final String label;
  final List<String> values;
  final int selected;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 68,
          child: Text(label, style: uText(12.5, FontWeight.w500, color: const Color(0xFFC5C9D6))),
        ),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < values.length; i++) ...[
                  if (i > 0) const SizedBox(width: 6),
                  GestureDetector(
                    onTap: () => onPick(i),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: selected == i ? Colors.white : const Color(0xFF1C1F2A),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        values[i],
                        style: uText(
                          12,
                          FontWeight.w600,
                          color: selected == i ? const Color(0xFF12141C) : const Color(0xFF9AA0B2),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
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
                    borderRadius: BorderRadius.circular(18),
                    child: SizedBox(width: 92, height: 92, child: UImage(art)),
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
  });
  final String label;
  final String sub;
  final String art;
  final VoidCallback onTap;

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
                  child: SizedBox(width: 124, child: UImage(art)),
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
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: i < days.length && days[i].done ? U.chipInk : U.chip,
                            border: i < days.length && days[i].isToday
                                ? Border.all(color: U.chipInk, width: 1.5)
                                : null,
                          ),
                          child: i < days.length && days[i].done
                              ? const Icon(Icons.check_rounded, size: 15, color: Colors.white)
                              : null,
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
  });
  final RmWordEntry entry;
  final String art;
  final VoidCallback onOpen;
  final VoidCallback onCart;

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
                child: SizedBox(width: 156, child: UImage(art)),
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
