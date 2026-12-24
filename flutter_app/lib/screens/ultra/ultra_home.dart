/// Normal #2 — Ultra Simple home, laid out like the left phone on slide 4
/// of the reference (bold title, flat search pill, pill filters, rounded
/// photo cards, white + dark pill buttons) and filled out with every part of
/// NowssB (Ribon, Dec 23: "add more thing more section"): today's practice,
/// featured words, the word of the day, trending, collections, routine and
/// streak, a store shelf, plans and Earn. No background video. Every card is
/// a real Store photograph and no two cards share one (ultra_art.dart).
library;

import 'dart:math' as math;
import 'dart:ui' as ui;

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
                _TodayCard(
                  title: sessionTitle,
                  words: session,
                  art: heroPic,
                  streak: PracticeProgress.instance.streak,
                  onStart: () => _practise(session, sessionTitle),
                  onOpen: () => _go(1),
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

class _TodayCard extends StatelessWidget {
  const _TodayCard({
    required this.title,
    required this.words,
    required this.art,
    required this.streak,
    required this.onStart,
    required this.onOpen,
  });
  final String title;
  final List<Word> words;
  final String art;
  final int streak;
  final VoidCallback onStart;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final n = words.length;
    final mins = (n * 2).clamp(2, 30);
    const radius = 32.0;
    final rr = BorderRadius.circular(radius);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: GestureDetector(
        key: const ValueKey('ultra-today'),
        behavior: HitTestBehavior.opaque,
        onTap: onOpen,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: rr,
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF1F6AC2).withValues(alpha: 0.34),
                blurRadius: 34,
                spreadRadius: -6,
                offset: const Offset(0, 8),
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.28),
                blurRadius: 18,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: rr,
            child: Stack(
              children: [
                // Pure-black OLED base.
                const Positioned.fill(child: ColoredBox(color: Color(0xFF000000))),
                // The Player's own rainbow-prism aura artwork (My Player).
                Positioned.fill(
                  child: Image.asset(
                    'assets/images/player_home_aura.jpg',
                    fit: BoxFit.cover,
                    alignment: const Alignment(0.1, 0.05),
                    filterQuality: FilterQuality.high,
                    errorBuilder: (_, __, ___) =>
                        const ColoredBox(color: Color(0xFF000000)),
                  ),
                ),
                // Cobalt light waves from the Daily Goal screen, low on the card.
                Positioned.fill(
                  child: Opacity(
                    opacity: 0.55,
                    child: ShaderMask(
                      blendMode: BlendMode.dstIn,
                      shaderCallback: (rect) => const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x00000000), Color(0xFF000000)],
                        stops: [0.35, 1.0],
                      ).createShader(rect),
                      child: Image.asset(
                        'assets/player_entry/pre_entry_glass_backdrop.jpg',
                        fit: BoxFit.cover,
                        alignment: const Alignment(0, 0.6),
                      ),
                    ),
                  ),
                ),
                // Dark scrim so the crisp Player type stays readable.
                const Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: [Color(0xB3000000), Color(0x66000000), Color(0x33000000)],
                      ),
                    ),
                  ),
                ),
                // Daily Goal liquid-glass plane.
                Positioned.fill(
                  child: BackdropFilter(
                    filter: ui.ImageFilter.blur(sigmaX: 6, sigmaY: 6),
                    child: const SizedBox.expand(),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 16, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text("TODAY'S PRACTICE",
                                    style: uText(11, FontWeight.w600,
                                        color: const Color(0xFF9CCBFF),
                                        spacing: 1.6)),
                                const SizedBox(height: 8),
                                Text(title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: uText(24, FontWeight.w700,
                                        color: const Color(0xFFF3F6FB),
                                        spacing: -0.4,
                                        height: 1.1)),
                                const SizedBox(height: 6),
                                Text(
                                  '$n ${n == 1 ? 'word' : 'words'} ready · about $mins min'
                                  '${streak > 0 ? ' · $streak-day streak' : ''}',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: uText(13, FontWeight.w400,
                                      color: const Color(0xBFD9DFE9),
                                      height: 1.3),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          // My Player radial tick ring + glowing orb.
                          const SizedBox(
                            width: 104,
                            height: 104,
                            child: CustomPaint(
                              painter: _PlayerTickRingPainter(),
                              child: Center(child: _PlayerOrbEmblem(size: 50)),
                            ),
                          ),
                        ],
                      ),
                      if (words.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final w in words.take(4)) _GlassChip(w.word),
                          ],
                        ),
                      ],
                      const SizedBox(height: 16),
                      // The Daily Goal screen's luminous cobalt "Enter Player" pill.
                      Semantics(
                        button: true,
                        child: GestureDetector(
                          key: const ValueKey('ultra-start-practice'),
                          behavior: HitTestBehavior.opaque,
                          onTap: onStart,
                          child: Container(
                            height: 52,
                            width: double.infinity,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(24),
                              gradient: const LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Color(0xFF2B6BB0),
                                  Color(0xFF1F538C),
                                  Color(0xFF163D6A),
                                ],
                                stops: [0.0, 0.55, 1.0],
                              ),
                              border: Border.all(
                                color: const Color(0x886AB3FA),
                                width: 1.15,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF2574CC)
                                      .withValues(alpha: 0.44),
                                  blurRadius: 22,
                                  spreadRadius: -2,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                DecoratedBox(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(24),
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.center,
                                      colors: [
                                        Colors.white.withValues(alpha: 0.22),
                                        Colors.transparent,
                                      ],
                                    ),
                                  ),
                                ),
                                Center(
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text('Start practice',
                                          style: uText(15.5, FontWeight.w600,
                                              color: const Color(0xFFF6F9FF),
                                              spacing: 0.1)),
                                      const SizedBox(width: 6),
                                      const Icon(Icons.play_arrow_rounded,
                                          size: 22, color: Color(0xFFF6F9FF)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // Luminous cobalt inner-bevel glass rim of the Daily Goal card.
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: const _PlayerCobaltRimPainter(radius: radius),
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

/// Glowing centre orb from My Player (prism orb + white sound-wave glyph).
class _PlayerOrbEmblem extends StatelessWidget {
  const _PlayerOrbEmblem({required this.size});
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0x99FFB27A), width: 1.2),
        boxShadow: const [
          BoxShadow(color: Color(0x66FF9B52), blurRadius: 18, spreadRadius: 1),
          BoxShadow(color: Color(0x554B9CF2), blurRadius: 26, spreadRadius: 2),
        ],
      ),
      child: ClipOval(
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              'assets/images/player_home_orb.png',
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) =>
                  const ColoredBox(color: Color(0xFF10131C)),
            ),
            Center(
              child: Icon(
                Icons.graphic_eq_rounded,
                color: Colors.white,
                size: size * 0.44,
                shadows: const [Shadow(color: Color(0x99000000), blurRadius: 6)],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Precision radial tick ring around the orb, like the My Player dial.
class _PlayerTickRingPainter extends CustomPainter {
  const _PlayerTickRingPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final outer = size.shortestSide / 2 - 1;
    const ticks = 72;
    for (var i = 0; i < ticks; i++) {
      final a = i * 2 * math.pi / ticks - math.pi / 2;
      final major = i % 6 == 0;
      final len = major ? 8.0 : 4.5;
      final p1 = c + Offset(math.cos(a), math.sin(a)) * (outer - len);
      final p2 = c + Offset(math.cos(a), math.sin(a)) * outer;
      final t = (math.sin(a) + 1) / 2;
      final col = Color.lerp(
          const Color(0xCCBFE0FF), const Color(0xCCFFC58F), t)!;
      canvas.drawLine(
        p1,
        p2,
        Paint()
          ..color = major ? col : col.withValues(alpha: 0.45)
          ..strokeWidth = major ? 1.4 : 0.9
          ..strokeCap = StrokeCap.round,
      );
    }
    canvas.drawCircle(
      c,
      outer - 13,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = const Color(0x55BFE0FF),
    );
  }

  @override
  bool shouldRepaint(covariant _PlayerTickRingPainter oldDelegate) => false;
}

/// The Daily Goal card's luminous cobalt-blue inner-bevel glass rim.
class _PlayerCobaltRimPainter extends CustomPainter {
  const _PlayerCobaltRimPainter({required this.radius});
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));

    final bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0x3D0A1424), Color(0x52070C15), Color(0x3D081222)],
        stops: [0.0, 0.52, 1.0],
      ).createShader(rect);
    canvas.drawRRect(rrect, bgPaint);

    canvas.save();
    canvas.clipRRect(rrect);
    final innerGlowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 22
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18)
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xCC4B9CF2), Color(0x882468B8), Color(0xAA2973C7)],
        stops: [0.0, 0.52, 1.0],
      ).createShader(rect);
    canvas.drawRRect(rrect.deflate(2), innerGlowPaint);

    final topArcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8)
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xBB7BC2FF), Color(0x001E5EA8)],
        stops: [0.0, 0.35],
      ).createShader(rect);
    canvas.drawRRect(rrect.deflate(1), topArcPaint);
    canvas.restore();

    final strokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xCC6BB5FA), Color(0x662768B2), Color(0x88357EC9)],
      ).createShader(rect);
    canvas.drawRRect(rrect.deflate(0.7), strokePaint);
  }

  @override
  bool shouldRepaint(covariant _PlayerCobaltRimPainter oldDelegate) =>
      oldDelegate.radius != radius;
}

/// Frosted dark-cobalt word pill with a luminous 1px ice-blue rim.
class _GlassChip extends StatelessWidget {
  const _GlassChip(this.label);
  final String label;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x8C14335C), Color(0x8C0A1C36)],
            ),
            border: Border.all(color: const Color(0x996AB3FA), width: 1),
          ),
          child: Text(label,
              style: uText(12.5, FontWeight.w600,
                  color: const Color(0xFFF3F6FB), spacing: 0.4)),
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
