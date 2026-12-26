/// Normal #2 — Ultra Simple: Practice, Sound Library and Store tabs, plus
/// the Meaning and eBook catalogues. Same pieces as the home: bold title,
/// flat search pill, pill filters, rounded image cards, plain rows.
library;

import 'package:flutter/material.dart';

import '../../widgets/top_picks_3d_pages.dart';

import '../../data/cart_bag.dart';
import '../../data/content.dart';
import '../../data/day_part.dart';
import '../../data/entitlements.dart';
import '../../data/models.dart';
import '../../data/practice_progress.dart';
import '../../data/store_catalog.dart';
import '../../data/store_categories.dart';
import '../../widgets/store_search_glass.dart';
import '../../data/store_prices.dart';
import '../../data/word_origin.dart';
import '../../shell/nav_shell.dart';
import '../poster/poster_kit.dart' show inr;
import '../practice.dart' show nwsbSlot;
import '../practice_player.dart';
import '../store/cart_pages.dart';
import '../store/product_detail.dart';
import '../store/store_actions.dart';
import '../store/store_art.dart' show kNowssbStoreMark;
import '../word_detail.dart';
import 'ultra_art.dart';
import '../../widgets/liquid_glass_store_word_box.dart';
import '../../widgets/nwsb_icon.dart';
import 'ultra_kit.dart';
import 'ultra_library.dart';
import 'ultra_nav.dart';

export 'ultra_library.dart' show UltraLibrary;


const _slotTitle = {
  'morning': 'Morning Ritual',
  'afternoon': 'Afternoon Session',
  'evening': 'Evening Practice',
  'night': 'Night Restoration',
};

/// A word's Ultra Simple picture: its own Store photograph (never the
/// text-wave player poster).
String ultraWordPic(String word) => ultraPhotoFor(word);

void _push(BuildContext context, Widget page) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

Widget _cartAction(BuildContext context) => ListenableBuilder(
      listenable: CartBag.instance,
      builder: (context, _) => URoundIcon(
        icon: Icons.shopping_bag_outlined,
        tooltip: 'Cart',
        badge: CartBag.instance.cartCount,
        onTap: () => _push(context, const CartPage()),
      ),
    );

// ───────────────────────────── Practice ─────────────────────────────

class UltraPractice extends StatefulWidget {
  const UltraPractice({super.key});

  @override
  State<UltraPractice> createState() => _UltraPracticeState();
}

class _UltraPracticeState extends State<UltraPractice> {
  var _selected = 0;

  @override
  void initState() {
    super.initState();
    ContentStore.instance.addListener(_refresh);
  }

  @override
  void dispose() {
    ContentStore.instance.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final slot = nwsbSlot();
    final all = ContentStore.instance.library;
    final now = all.where((w) => w.time == slot || w.time == 'any').toList();
    final rest = all.where((w) => !now.contains(w)).toList();
    final session = now.isEmpty ? rest : now;
    final title = _slotTitle[slot] ?? 'Practice';
    final sel = session.isEmpty ? 0 : _selected.clamp(0, session.length - 1);
    final lead = session.isEmpty ? null : session[sel];

    // Distinct Store photographs for every card on this page.
    final pics = UltraPics(7);
    final leadPic = lead == null ? '' : pics.forWord(lead.word);
    final sessionList = now.isEmpty ? session : now;
    final rowPics = [for (final w in sessionList) pics.forWord(w.word)];
    final restPics = [for (final w in rest) pics.forWord(w.word)];

    void start(List<Word> words, String t) {
      if (words.isEmpty) return;
      _push(context, PracticePlayerScreen(words: words, title: t));
    }

    Widget card(Widget child, {EdgeInsets padding = const EdgeInsets.all(16)}) =>
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 20),
          padding: padding,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: U.line),
          ),
          child: child,
        );

    Widget stat(IconData icon, String value, String label) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFF4F5F7),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                Icon(icon, size: 18, color: U.ink),
                const SizedBox(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(value, maxLines: 1, style: uText(14, FontWeight.w700)),
                ),
                Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: uText(11, FontWeight.w500, color: U.muted)),
              ],
            ),
          ),
        );

    return Scaffold(
      key: const ValueKey('ultra-practice'),
      backgroundColor: U.bg,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const UTopBar(title: 'Practice'),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('TODAY',
                      style: uText(11.5, FontWeight.w700, color: U.muted, spacing: 1.4)),
                  const SizedBox(height: 4),
                  Text(title,
                      key: const ValueKey('ultra-practice-title'),
                      style: uText(30, FontWeight.w800, spacing: -0.6, height: 1.05)),
                ],
              ),
            ),
            if (all.isEmpty)
              Padding(
                padding: const EdgeInsets.all(24),
                child: Text('Your words are loading.',
                    textAlign: TextAlign.center,
                    style: uText(14, FontWeight.w500, color: U.muted)),
              ),
            if (lead != null) ...[
              card(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AspectRatio(
                      aspectRatio: 1.55,
                      child: UFeatureCard(
                        key: const ValueKey('ultra-practice-hero'),
                        image: leadPic,
                        title: lead.word,
                        subtitle: lead.meaning,
                        radius: 18,
                        stats: [
                          (Icons.graphic_eq_rounded, '3 stages'),
                          if (lead.origin.isNotEmpty) (Icons.public_rounded, lead.origin),
                        ],
                        onTap: () => _push(context, WordDetail(word: lead)),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text('READY TO PLAY',
                        style: uText(11, FontWeight.w700, color: U.muted, spacing: 1.2)),
                    const SizedBox(height: 4),
                    Text('${session.length} ${session.length == 1 ? 'word' : 'words'}',
                        style: uText(22, FontWeight.w800, spacing: -0.4)),
                    const SizedBox(height: 2),
                    Text('Say each one on the exhale, and hold the last sound.',
                        style: uText(13, FontWeight.w500, color: U.muted, height: 1.35)),
                    if (session.length > 1) ...[
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 36,
                        child: ListView.separated(
                          key: const ValueKey('ultra-practice-chips'),
                          scrollDirection: Axis.horizontal,
                          itemCount: session.length.clamp(0, 8),
                          separatorBuilder: (_, __) => const SizedBox(width: 6),
                          itemBuilder: (_, i) => UChip(
                            label: session[i].word,
                            selected: i == sel,
                            onTap: () => setState(() => _selected = i),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    UPillButton(
                      key: const ValueKey('ultra-practice-start'),
                solid: true,
                      label: 'Start Player',
                      icon: Icons.play_arrow_rounded,
                      light: false,
                      height: 50,
                      expand: true,
                      onTap: () => start(session, title),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    stat(Icons.graphic_eq_rounded, '${session.length}', 'words'),
                    const SizedBox(width: 8),
                    stat(Icons.schedule_rounded, '~${(session.length * 2).clamp(2, 30)} min', 'session'),
                    const SizedBox(width: 8),
                    stat(Icons.local_fire_department_outlined,
                        '${PracticeProgress.instance.streak}', 'day streak'),
                  ],
                ),
              ),
            ],
            USectionHead(
              'This session',
              onSeeAll: session.isEmpty ? null : () => start(session, title),
              seeAll: 'Play all',
            ),
            if (sessionList.isNotEmpty)
              card(
                Column(
                  children: [
                    for (var i = 0; i < sessionList.length; i++) ...[
                      if (i > 0) Container(height: 1, color: U.line),
                      URow(
                        title: sessionList[i].word,
                        subtitle: sessionList[i].meaning,
                        image: rowPics[i],
                        onTap: () => _push(context, WordDetail(word: sessionList[i])),
                      ),
                    ],
                  ],
                ),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              ),
            if (now.isNotEmpty && rest.isNotEmpty) ...[
              const USectionHead('Also today'),
              card(
                Column(
                  children: [
                    for (var i = 0; i < rest.length; i++) ...[
                      if (i > 0) Container(height: 1, color: U.line),
                      URow(
                        title: rest[i].word,
                        subtitle: rest[i].meaning,
                        image: restPics[i],
                        onTap: () => _push(context, WordDetail(word: rest[i])),
                      ),
                    ],
                  ],
                ),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              ),
            ],
            const USectionHead('How to practise'),
            card(
              Column(
                children: [
                  for (final (n, t, s) in const [
                    ('1', 'Listen', 'Play the word once and let it settle.'),
                    ('2', 'Speak on the exhale', 'Say it slowly as the breath leaves.'),
                    ('3', 'Hold the last sound', 'Let it ring until the breath ends.'),
                  ])
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 28,
                            height: 28,
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(
                                color: U.chipInk, shape: BoxShape.circle),
                            child: Text(n,
                                style: uText(12.5, FontWeight.w700, color: Colors.white)),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(t, style: uText(14.5, FontWeight.w700)),
                                Text(s,
                                    style: uText(12.5, FontWeight.w500,
                                        color: U.muted, height: 1.3)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const UNavGap(),
          ],
        ),
      ),
    );
  }
}

// Library lives in ultra_library.dart.

// ───────────────────────────── Store ─────────────────────────────

String _priceLabel(String id) {
  final p = StorePrices.instance.priceFor(id);
  if (p <= 0) return 'Free';
  if (Entitlements.instance.ownsItem(id)) return 'Owned';
  return inr(p);
}

class UltraStore extends StatefulWidget {
  const UltraStore({super.key, this.initialFilter = 'All', this.pushed = false});

  /// Opens on one collection (Home's Browse collections).
  final String initialFilter;

  /// Pushed over the shell rather than shown as the Store tab.
  final bool pushed;

  @override
  State<UltraStore> createState() => _UltraStoreState();
}

class _UltraStoreState extends State<UltraStore> {
  final _search = TextEditingController();
  final _searchFocus = FocusNode();
  String _q = '';
  late String _filter = widget.initialFilter;
  bool _suggestOpen = false;

  static const _filters = [
    ...kStoreCategoryFilters,
    'Owned',
    'In Cart',
  ];

  @override
  void initState() {
    super.initState();
    _searchFocus.addListener(_onFocus);
  }

  void _onFocus() {
    if (_searchFocus.hasFocus) {
      if (!_suggestOpen) setState(() => _suggestOpen = true);
    } else if (_q.trim().isEmpty && _suggestOpen) {
      setState(() => _suggestOpen = false);
    }
  }

  @override
  void dispose() {
    _searchFocus.removeListener(_onFocus);
    _searchFocus.dispose();
    _search.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _search.clear();
    _searchFocus.unfocus();
    setState(() {
      _q = '';
      _suggestOpen = false;
    });
  }

  bool _inFilter(RmWordEntry e) {
    final id = 'word:${e.word.toLowerCase()}';
    final price = StorePrices.instance.priceFor(id);
    return switch (_filter) {
      'Owned' => Entitlements.instance.ownsItem(id),
      'In Cart' => CartBag.instance.inCart(id),
      _ => storeCategoryMatches(_filter, e.word),
    };
  }

  String _facts(RmWordEntry e) {
    final o = wordOriginFor(e.word, e.root);
    return '${e.root} ${o.country} ${o.capital} ${o.language} ${o.currency} '
        '${storeCategoryOf(e.word)}';
  }

  bool _matches(RmWordEntry e, List<RmWordEntry> pool) {
    if (!_inFilter(e)) return false;
    final q = _q.trim();
    if (q.isEmpty) return true;
    if (storeSearchScore(q, e.word, _facts(e)) <= 3) return true;
    // Nothing matches directly: show the closest words instead of an
    // empty page.
    if (storeSearchHasDirect(q, pool, (x) => x.word, _facts)) return false;
    return storeSearchSuggestions(q, pool, (x) => x.word, _facts)
        .contains(e);
  }

  void _open(RmWordEntry e) => openAtelierWord(
        context,
        word: e.word,
        root: e.root,
        img: ultraWordPic(e.word),
        price: StorePrices.instance.priceFor('word:${e.word.toLowerCase()}'),
      );

  void _pickSuggestion(RmWordEntry e) {
    _searchFocus.unfocus();
    setState(() => _suggestOpen = false);
    _open(e);
  }

  Widget _searchField() {
    final hasText = _q.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
      child: Container(
        height: 50,
        padding: EdgeInsets.only(left: 16, right: hasText ? 6 : 16),
        decoration: BoxDecoration(
          color: U.field,
          borderRadius: BorderRadius.circular(25),
        ),
        child: Row(
          children: [
            const Icon(Icons.search_rounded, size: 21, color: U.muted),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                key: const ValueKey('store-search-field'),
                controller: _search,
                focusNode: _searchFocus,
                onChanged: (v) => setState(() {
                  _q = v;
                  _suggestOpen = true;
                }),
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => setState(() => _suggestOpen = false),
                style: uText(14.5, FontWeight.w500),
                cursorColor: U.ink,
                decoration: InputDecoration(
                  isDense: true,
                  border: InputBorder.none,
                  hintText: 'Search words, countries, capitals',
                  hintStyle: uText(14.5, FontWeight.w500, color: U.muted),
                ),
              ),
            ),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 160),
              transitionBuilder: (c, a) =>
                  ScaleTransition(scale: a, child: FadeTransition(opacity: a, child: c)),
              child: hasText
                  ? Semantics(
                      button: true,
                      label: 'Clear search',
                      child: GestureDetector(
                        key: const ValueKey('store-search-clear'),
                        behavior: HitTestBehavior.opaque,
                        onTap: _clearSearch,
                        child: Container(
                          width: 38,
                          height: 38,
                          alignment: Alignment.center,
                          child: Container(
                            width: 22,
                            height: 22,
                            decoration: const BoxDecoration(
                              color: Color(0xFFD9D9DF),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.close_rounded,
                                size: 15, color: U.ink),
                          ),
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const ValueKey('ultra-store'),
      backgroundColor: U.bg,
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: Listenable.merge(
              [CartBag.instance, Entitlements.instance, StorePrices.instance]),
          builder: (context, _) {
            final all = wordStoreEntries();
            final pool = all.where(_inFilter).toList();
            final q = _q.trim();
            final shown = all.where((e) => _matches(e, pool)).toList();
            final fuzzy = q.isNotEmpty &&
                pool.isNotEmpty &&
                !storeSearchHasDirect(q, pool, (x) => x.word, _facts);
            final sp = UltraPics();
            final featurePics = [for (final e in all.take(8)) sp.forWord(e.word)];
            final gridPics = [for (final e in shown) sp.forWord(e.word)];
            final suggestions = storeSearchSuggestions(
                q, pool, (x) => x.word, _facts);
            final suggestionTitle = q.isEmpty
                ? 'Popular words'
                : storeSearchHasDirect(q, pool, (x) => x.word, _facts)
                    ? 'Suggestions'
                    : 'Closest words';
            final heading = shown.isEmpty
                ? (_filter == 'Owned'
                    ? 'No owned words yet'
                    : _filter == 'In Cart'
                        ? 'Your cart is empty'
                        : 'No words here yet')
                : fuzzy
                    ? 'Closest words'
                    : q.isNotEmpty
                        ? 'Results'
                        : _filter == 'All'
                            ? 'All words'
                            : _filter;
            return Column(
              children: [
                UTopBar(
                  title: widget.pushed && _filter != 'All' ? _filter : 'Store',
                  onBack: widget.pushed ? () => Navigator.of(context).maybePop() : null,
                  actions: [
                    URoundIcon(
                      icon: Icons.favorite_border_rounded,
                      tooltip: 'Wishlist',
                      badge: CartBag.instance.wishCount,
                      onTap: () => _push(context, const WishlistPage()),
                    ),
                    _cartAction(context),
                  ],
                ),
                _searchField(),
                Expanded(
                  child: Stack(
                    children: [
                      ListView(
              padding: EdgeInsets.zero,
              children: [
                const SizedBox(height: 14),
                UChipRow(
                  labels: _filters,
                  selected: _filter,
                  onPick: (f) => setState(() => _filter = f),
                ),
                if (q.isEmpty && _filter == 'All' && all.isNotEmpty) ...[
                  const USectionHead('Featured'),
                  SizedBox(
                    height: 214,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: all.length.clamp(0, 8),
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (_, i) => SizedBox(
                        width: 168,
                            child: _StoreGridCard(
                              entry: all[i],
                              pic: featurePics[i],
                              variantIndex: i,
                              onOpen: () => _open(all[i]),
                            ),
                          ),
                    ),
                  ),
                ],
                const TopPicks3dEntryCard(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: UPillButton(
                          label: 'Meaning Store',
                          height: 44,
                          light: false,
                          onTap: () => _push(context, const UltraMeaningStore()),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: UPillButton(
                          label: 'eBooks',
                          height: 44,
                          onTap: () => _push(context, const UltraEbooksStore()),
                        ),
                      ),
                    ],
                  ),
                ),
                USectionHead(heading),
                if (shown.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: LayoutBuilder(
                        builder: (context, constraints) {
                          final cols = constraints.maxWidth >= 900
                              ? 4
                              : constraints.maxWidth >= 580
                                  ? 3
                                  : 2;
                          return GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: shown.length,
                            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: cols,
                              mainAxisSpacing: 14,
                              crossAxisSpacing: 12,
                              childAspectRatio: 0.80,
                            ),
                            itemBuilder: (_, i) => _StoreGridCard(
                              entry: shown[i],
                              pic: gridPics[i],
                              variantIndex: i,
                              onOpen: () => _open(shown[i]),
                            ),
                          );
                        },
                    ),
                  ),
                const UNavGap(),
              ],
            ),
                      Positioned(
                        top: 6,
                        left: 8,
                        right: 0,
                        child: IgnorePointer(
                          ignoring: !_suggestOpen,
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 240),
                            switchInCurve: Curves.easeOutCubic,
                            switchOutCurve: Curves.easeInCubic,
                            transitionBuilder: (child, anim) => FadeTransition(
                              opacity: anim,
                              child: SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(0, -0.06),
                                  end: Offset.zero,
                                ).animate(anim),
                                child: child,
                              ),
                            ),
                            child: _suggestOpen && suggestions.isNotEmpty
                                ? StoreSearchGlassPanel(
                                    key: const ValueKey('store-suggest-open'),
                                    title: suggestionTitle,
                                    items: [
                                      for (final e in suggestions)
                                        StoreSuggestion(
                                          word: e.word,
                                          subtitle: storeCategorySubtitle(
                                              e.word,
                                              wordOriginFor(e.word, e.root)
                                                  .country),
                                          onTap: () => _pickSuggestion(e),
                                        ),
                                    ],
                                  )
                                : const SizedBox.shrink(
                                    key: ValueKey('store-suggest-closed')),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _StoreGridCard extends StatelessWidget {
  const _StoreGridCard({
    required this.entry,
    required this.pic,
    required this.onOpen,
    this.variantIndex = 0,
  });

  final RmWordEntry entry;
  final String pic;
  final VoidCallback onOpen;
  final int variantIndex;

  @override
  Widget build(BuildContext context) {
    final id = 'word:${entry.word.toLowerCase()}';
    final price = StorePrices.instance.priceFor(id);
    final owned = Entitlements.instance.ownsItem(id);
    final inCart = CartBag.instance.inCart(id);
    final target = entry.word.trim().toLowerCase();
    Word? libWord;
    for (final w in ContentStore.instance.library) {
      if (w.word.trim().toLowerCase() == target) {
        libWord = w;
        break;
      }
    }
    final stages = (libWord != null && libWord.stages.isNotEmpty)
        ? libWord.stages.length
        : 3;
    final status = owned
        ? (price <= 0 ? 'Included' : 'Owned')
        : inCart
            ? 'In Cart'
            : _priceLabel(id);
    final subtitle = '$stages stages · $status';
    return LiquidGlassStoreWordBox(
      word: entry.word,
      root: entry.root,
      subtitle: subtitle,
      stageCount: stages,
      variantIndex: variantIndex,
      owned: owned,
      inCart: inCart,
      onTap: onOpen,
      onActionTap: onOpen,
    );
  }
}
class _SmallBtn extends StatelessWidget {
  const _SmallBtn({required this.label, required this.filled, required this.onTap});
  final String label;
  final bool filled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: 34,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          color: filled ? U.chipInk : U.chip,
          borderRadius: BorderRadius.circular(17),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(label,
            maxLines: 1,
            style: uText(11.5, FontWeight.w700,
                color: filled ? Colors.white : U.ink)),
        ),
      ),
    );
  }
}

// ───────────────────────── Meaning catalogue ─────────────────────────

class UltraMeaningStore extends StatefulWidget {
  const UltraMeaningStore({super.key});

  @override
  State<UltraMeaningStore> createState() => _UltraMeaningStoreState();
}

class _UltraMeaningStoreState extends State<UltraMeaningStore> {
  final _search = TextEditingController();
  String _q = '';
  String _filter = 'All';
  bool _searchOpen = false;

  static const _orbs = [
    ('assets/player_entry/orb_calm.png', 'assets/player_entry/orb_calm_loop.mp4'),
    ('assets/player_entry/orb_evening.png', 'assets/player_entry/orb_evening_loop.mp4'),
    ('assets/player_entry/orb_clarity.png', 'assets/player_entry/orb_clarity_loop.mp4'),
    ('assets/images/earn_orb_amber.jpg', 'assets/player_entry/orb_amber_core_loop.mp4'),
  ];
  static const _paper = Color(0xFFE6E4E0);
  static const _ink = Color(0xFF1C1C1E);
  static const _muted = Color(0xFF8A8A90);

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Word? _libraryWord(String word) {
    final key = word.trim().toLowerCase();
    for (final w in ContentStore.instance.library) {
      if (w.word.trim().toLowerCase() == key) return w;
    }
    return null;
  }

  /// Same words as the Word Store. No made-up roots.
  String _line(RmWordEntry e) {
    final w = _libraryWord(e.word);
    final meaning = w?.meaning.trim() ?? '';
    if (meaning.isNotEmpty && !meaning.toLowerCase().contains('proto')) return meaning;
    final origin = (w != null && w.origin.trim().isNotEmpty) ? w.origin.trim() : '';
    if (origin.isNotEmpty && !origin.toLowerCase().contains('proto')) return origin;
    return 'Meaning';
  }

  bool _matches(RmWordEntry e) {
    if (_filter != 'All' && !storeCategoryMatches(_filter, e.word)) return false;
    final q = _q.trim().toLowerCase();
    if (q.isEmpty) return true;
    return '${e.word} ${_line(e)}'.toLowerCase().contains(q);
  }

  Widget _row(RmWordEntry e, int index) {
    final id = 'meaning:${e.word.toLowerCase()}';
    final price = StorePrices.instance.priceFor(id);
    final item = meaningBagItem(word: e.word, root: _line(e), img: kNowssbStoreMark, price: price);
    final bought = Entitlements.instance.ownsItem(id);
    final inCart = CartBag.instance.inCart(id);
    return _GlassMeanRow(
      word: e.word,
      price: bought ? 'Owned' : inr(price),
      still: _orbs[index % _orbs.length].$1,
      loop: _orbs[index % _orbs.length].$2,
      inCart: inCart,
      owned: bought,
      onOpen: () => openMeaningDetail(
        context,
        MsMeaning(word: e.word, key: e.word.toLowerCase(), root: _line(e), category: 'Meanings', price: price, img: kNowssbStoreMark),
      ),
      onAdd: bought
          ? () => openMeaningDetail(
                context,
                MsMeaning(word: e.word, key: e.word.toLowerCase(), root: _line(e), category: 'Meanings', price: price, img: kNowssbStoreMark),
              )
          : inCart
              ? () => _push(context, const CartPage())
              : () => storeAddToCart(context, item),
    );
  }

  @override
  Widget build(BuildContext context) {
    final all = wordStoreEntries().where(_matches).toList();
    final counts = <String, int>{
      for (final f in kStoreCategoryFilters)
        f: wordStoreEntries().where((e) {
          if (f != 'All' && !storeCategoryMatches(f, e.word)) return false;
          final q = _q.trim().toLowerCase();
          if (q.isEmpty) return true;
          return '${e.word} ${_line(e)}'.toLowerCase().contains(q);
        }).length,
    };
    return Scaffold(
      key: const ValueKey('ultra-meaning-store'),
      backgroundColor: Colors.white,
      body: ListenableBuilder(
        listenable: Listenable.merge(
            [CartBag.instance, Entitlements.instance, StorePrices.instance, ContentStore.instance]),
        builder: (context, _) => ListView(
          padding: EdgeInsets.zero,
          children: [
            Container(
              height: _searchOpen ? 250 : 210,
              decoration: const BoxDecoration(
                color: _paper,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(36),
                  bottomRight: Radius.circular(36),
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    const Positioned(
                      top: 8,
                      right: 12,
                      child: SizedBox(
                        width: 176,
                        height: 148,
                        child: Stack(
                          children: [
                            Positioned(
                              right: 0,
                              top: 36,
                              child: _StoreOrb(
                                still: 'assets/player_entry/orb_clarity.png',
                                loop: 'assets/player_entry/orb_clarity_loop.mp4',
                                size: 78,
                              ),
                            ),
                            Positioned(
                              left: 0,
                              top: 0,
                              child: _StoreOrb(
                                still: 'assets/player_entry/orb_calm.png',
                                loop: 'assets/player_entry/orb_calm_loop.mp4',
                                size: 118,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      top: 4,
                      left: 8,
                      right: 12,
                      child: Row(
                        children: [
                          IconButton(
                            onPressed: () => Navigator.of(context).maybePop(),
                            icon: const Icon(Icons.chevron_left_rounded, color: _ink, size: 28),
                          ),
                          const Text('nowssb', style: TextStyle(color: _ink, fontSize: 20, fontWeight: FontWeight.w600, letterSpacing: -0.4)),
                          const Spacer(),
                          IconButton(
                            onPressed: () => setState(() {
                              _searchOpen = !_searchOpen;
                              if (!_searchOpen) {
                                _search.clear();
                                _q = '';
                              }
                            }),
                            icon: Icon(_searchOpen ? Icons.close_rounded : Icons.search_rounded, color: _ink, size: 22),
                          ),
                          _cartAction(context),
                        ],
                      ),
                    ),
                    if (_searchOpen)
                      Positioned(
                        top: 56,
                        left: 22,
                        right: 22,
                        child: Container(
                          height: 40,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          alignment: Alignment.center,
                          child: TextField(
                            controller: _search,
                            onChanged: (v) => setState(() => _q = v),
                            style: const TextStyle(color: _ink, fontSize: 14),
                            decoration: const InputDecoration(
                              hintText: 'Search meanings',
                              border: InputBorder.none,
                              isDense: true,
                            ),
                          ),
                        ),
                      ),
                    const Positioned(
                      left: 24,
                      bottom: 28,
                      child: Text(
                        'Meaning\nstore',
                        style: TextStyle(
                          color: _ink,
                          fontSize: 42,
                          fontWeight: FontWeight.w700,
                          height: 1.02,
                          letterSpacing: -1.1,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Transform.translate(
              offset: const Offset(0, -11),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Row(
                  children: [
                    for (var i = 0; i < kStoreCategoryFilters.length; i++) ...[
                      if (i > 0) const SizedBox(width: 28),
                      GestureDetector(
                        onTap: () => setState(() => _filter = kStoreCategoryFilters[i]),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                              constraints: const BoxConstraints(minWidth: 26, minHeight: 20),
                              decoration: BoxDecoration(
                                color: _filter == kStoreCategoryFilters[i] ? _ink : const Color(0xFFC8C6C2),
                                borderRadius: BorderRadius.circular(11),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                '${counts[kStoreCategoryFilters[i]] ?? 0}',
                                style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              kStoreCategoryFilters[i],
                              style: TextStyle(
                                color: _filter == kStoreCategoryFilters[i] ? _ink : _muted,
                                fontSize: 18,
                                fontWeight: _filter == kStoreCategoryFilters[i] ? FontWeight.w700 : FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            if (all.isEmpty)
              const Padding(
                padding: EdgeInsets.all(28),
                child: Text('Nothing found', style: TextStyle(color: _muted, fontSize: 15)),
              )
            else
              for (var i = 0; i < all.length; i++) ...[
                _row(all[i], i),
                const SizedBox(height: 16),
              ],
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _GlassMeanRow extends StatelessWidget {
  const _GlassMeanRow({
    required this.word,
    required this.price,
    required this.still,
    required this.loop,
    required this.inCart,
    required this.owned,
    required this.onOpen,
    required this.onAdd,
  });

  final String word;
  final String price;
  final String still;
  final String loop;
  final bool inCart;
  final bool owned;
  final VoidCallback onOpen;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onOpen,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        height: 122,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              left: 38,
              child: Container(
                decoration: const BoxDecoration(
                  color: _UltraMeaningStoreState._paper,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(26),
                    bottomLeft: Radius.circular(26),
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(62, 16, 18, 14),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            word,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: _UltraMeaningStoreState._ink,
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -0.2,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(price, style: const TextStyle(color: _UltraMeaningStoreState._muted, fontSize: 12, fontWeight: FontWeight.w500)),
                          const SizedBox(height: 10),
                          const Row(
                            children: [
                              _MiniSpec(Icons.water_drop_outlined),
                              SizedBox(width: 6),
                              _MiniSpec(Icons.graphic_eq_rounded),
                              SizedBox(width: 6),
                              _MiniSpec(Icons.wb_sunny_outlined),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Material(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      elevation: 2,
                      child: InkWell(
                        onTap: onAdd,
                        borderRadius: BorderRadius.circular(16),
                        child: SizedBox(
                          width: 54,
                          height: 54,
                          child: Icon(
                            owned ? Icons.play_arrow_rounded : inCart ? Icons.check_rounded : Icons.add_rounded,
                            color: _UltraMeaningStoreState._ink,
                            size: 26,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 10,
              top: 11,
              child: _StoreOrb(still: still, loop: loop, size: 100),
            ),
          ],
        ),
      ),
    );
  }
}

class _StoreOrb extends StatelessWidget {
  const _StoreOrb({required this.still, required this.loop, required this.size});
  final String still;
  final String loop;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.16),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipOval(
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(still, fit: BoxFit.cover),
            OrbLoopVideo(asset: loop),
          ],
        ),
      ),
    );
  }
}

class _MiniSpec extends StatelessWidget {
  const _MiniSpec(this.icon);
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 25,
      height: 25,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFD0CEC9)),
      ),
      child: Icon(icon, size: 13, color: _UltraMeaningStoreState._ink),
    );
  }
}

// ───────────────────────── eBook catalogue ─────────────────────────

class UltraEbooksStore extends StatelessWidget {
  const UltraEbooksStore({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const ValueKey('ultra-ebooks-store'),
      backgroundColor: U.bg,
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: Listenable.merge(
              [CartBag.instance, Entitlements.instance, StorePrices.instance]),
          builder: (context, _) => ListView(
            padding: EdgeInsets.zero,
            children: [
              UTopBar(
                title: 'eBooks',
                onBack: () => Navigator.of(context).maybePop(),
                actions: [_cartAction(context)],
              ),
              const USectionHead('Books'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    for (final b in kEbBooks)
                      Builder(builder: (context) {
                        final id = 'ebook:${b.title.toLowerCase()}';
                        final item = ebookBagItem(
                            title: b.title, sub: b.sub, img: b.cover, price: b.price);
                        final owned = Entitlements.instance.ownsOrIncluded(id,
                            price: StorePrices.instance.priceFor(id, shown: b.price));
                        final inCart = CartBag.instance.inCart(id);
                        return URow(
                          title: b.title,
                          subtitle: '${b.sub} · ${_priceLabel(id)}',
                          image: b.cover,
                          mark: NwsbMarks.book,
                          onTap: () => openEbookDetail(context, b),
                          trailing: owned
                              ? null
                              : Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _SmallBtn(
                                      label: 'Buy now',
                                      filled: true,
                                      onTap: () => storeBuyNow(context, item),
                                    ),
                                    const SizedBox(width: 6),
                                    _SmallBtn(
                                      label: inCart ? 'In Cart' : 'Add to Cart',
                                      filled: false,
                                      onTap: inCart
                                          ? () => _push(context, const CartPage())
                                          : () => storeAddToCart(context, item),
                                    ),
                                  ],
                                ),
                        );
                      }),
                  ],
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}

// Keep the day-part import used (slot titles follow the hour).
// ignore: unused_element
String _dayPart() => dayPartFor(DayClock.now()).slot;
