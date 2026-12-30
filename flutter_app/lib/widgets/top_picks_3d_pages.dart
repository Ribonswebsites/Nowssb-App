/// 3D-shadow Top Picks showcase & curved notched-rail detail experience.
///
/// Built to match the tactile overhead 3D botanical depth, overhanging card
/// silhouettes with true multi-pass alpha-silhouette directional shadows,
/// and the animated curved inverted-notch white thumbnail rail.
library;

import '../theme/grove.dart';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../data/cart_bag.dart';
import '../data/content.dart';
import '../data/entitlements.dart';
import '../data/models.dart';
import '../data/practice_progress.dart';
import '../data/store_catalog.dart';
import '../data/store_prices.dart';
import '../data/trending_words.dart';
import '../data/word_origin.dart';
import '../screens/poster/poster_kit.dart' show inr;
import '../screens/practice_player.dart';
import '../screens/store/store_actions.dart';
import '../screens/ultra/ultra_bag.dart';
import 'liquid_glass_orb.dart';

/// Matte botanical sage palette matching the 3D showcase aesthetic.
class TopPicks3dPalette {
  const TopPicks3dPalette._();

  static const Color sage = Color(0xFF5F8D6A);
  static const Color sageDark = Color(0xFF4B7556);
  static const Color shadowInk = Color(0xFF102416);
  static const Color cream = Color(0xFFEBE5B9);
  static const Color creamSoft = Color(0xFFF4F1DC);
  static const Color ink = Color(0xFF131915);
  static const Color muted = Color(0xFF9EA6A1);
  static const Color badgeMuted = Color(0xFFB7C0BA);
  static const Color surface = Colors.white;
}

/// Bundled transparent-background overhead 3D studio assets.
const List<String> kTopPicks3dAssets = <String>[
  'assets/top_picks_3d/rosette_olive.png',
  'assets/top_picks_3d/rosette_silver.png',
  'assets/top_picks_3d/jade_lotus.png',
  'assets/top_picks_3d/moss_olive.png',
  'assets/top_picks_3d/boxwood.png',
];

const String kTopPicks3dHeroAsset = 'assets/top_picks_3d/boxwood.png';

/// One resolved word item shown in the 3D Top Picks showcase & detail view.
class TopPick3dItem {
  const TopPick3dItem({
    required this.word,
    required this.root,
    required this.assetPath,
    required this.category,
    required this.originLabel,
    required this.description,
    required this.stageCount,
    required this.resonanceLabel,
    this.libraryWord,
  });

  final String word;
  final String root;
  final String assetPath;
  final String category;
  final String originLabel;
  final String description;
  final int stageCount;
  final String resonanceLabel;
  final Word? libraryWord;

  String get bagId => 'word:${word.toLowerCase()}';

  num get price => StorePrices.instance.priceFor(bagId);

  /// Bought by this account. A plan or a test login does not count as owned.
  bool get owned => Entitlements.instance.ownsItem(bagId);

  BagItem toBagItem() => wordBagItem(
        name: word,
        root: root,
        img: assetPath,
        price: price,
      );
}

/// Every store word, in the Top Picks layout.
List<TopPick3dItem> buildEveryStore3dItem() => _everyTopPickItem();

/// Meaning Store words: the same list, each with its own scalloped
/// liquid-glass orb (cycling silver, rose, indigo, amber).
List<TopPick3dItem> buildMeaningStore3dItems() {
  final all = _everyTopPickItem();
  return <TopPick3dItem>[
    for (var i = 0; i < all.length; i++)
      TopPick3dItem(
        word: all[i].word,
        root: all[i].root,
        assetPath: liquidGlassOrbAt(i).still,
        category: all[i].category,
        originLabel: all[i].originLabel,
        description: all[i].description,
        stageCount: all[i].stageCount,
        resonanceLabel: all[i].resonanceLabel,
        libraryWord: all[i].libraryWord,
      ),
  ];
}

/// Every store word, before the daily cut of ten.
List<TopPick3dItem> _everyTopPickItem() {
  final storeEntries = wordStoreEntries();
  final lib = ContentStore.instance.library;
  final byKey = <String, Word>{
    for (final w in lib) w.word.trim().toLowerCase(): w,
  };

  final source = storeEntries.isNotEmpty
      ? storeEntries
      : <RmWordEntry>[
          for (final w in lib)
            RmWordEntry(
              w.word,
              w.origin.trim().isNotEmpty ? w.origin.trim() : 'Natural Origin',
            ),
        ];

  final out = <TopPick3dItem>[];
  for (var i = 0; i < source.length; i++) {
    final e = source[i];
    final w = byKey[e.word.trim().toLowerCase()];
    final origin = wordOriginFor(e.word, e.root);
    final lang = origin.language.toLowerCase();

    String cat;
    if (lang.contains('sanskrit') || lang.contains('hindi') || lang.contains('marathi')) {
      cat = 'Sanskrit';
    } else if (lang.contains('japanese')) {
      cat = 'Japanese';
    } else {
      cat = 'Calm';
    }

    final descParts = <String>[];
    if (w != null && w.meaning.trim().isNotEmpty) {
      descParts.add(w.meaning.trim());
    }
    if (w != null && w.benefit.trim().isNotEmpty) {
      descParts.add(w.benefit.trim());
    } else if (w != null && w.description.trim().isNotEmpty) {
      descParts.add(w.description.trim());
    }
    final description = descParts.isNotEmpty
        ? descParts.join(' ')
        : 'A grounded ${origin.language} sound practice from ${origin.country}, crafted for calm breath and steady vocal resonance.';

    final resonance = (w != null && w.resonance.trim().isNotEmpty)
        ? w.resonance.trim()
        : origin.language;

    final stages = (w != null && w.parts.isNotEmpty) ? w.parts.length : 4;

    out.add(
      TopPick3dItem(
        word: e.word,
        root: e.root,
        assetPath: kTopPicks3dAssets[i % kTopPicks3dAssets.length],
        category: cat,
        originLabel: '${origin.language} · ${origin.country}',
        description: description,
        stageCount: stages,
        resonanceLabel: resonance,
        libraryWord: w,
      ),
    );
  }
  return out;
}

int _daySalt(int salt) {
  final day = DateTime.now();
  return day.year * 10000 + day.month * 100 + day.day + salt;
}

int _dailyRank(String word, int salt, int people) {
  final h = (word.toLowerCase().hashCode ^ _daySalt(salt)) & 0x7fffffff;
  return people * 1000003 + (h % 1000003);
}

List<TopPick3dItem> _dailySlice(List<TopPick3dItem> all, int count, int salt) {
  if (all.length <= count) return all;
  final counts = practiceCounts();
  final copy = [...all]..sort((a, b) {
      final ap = counts[a.word] ?? counts[a.word.toLowerCase()] ?? 0;
      final bp = counts[b.word] ?? counts[b.word.toLowerCase()] ?? 0;
      return _dailyRank(b.word, salt, bp).compareTo(_dailyRank(a.word, salt, ap));
    });
  return copy.take(count).toList();
}

/// Ten words for today. Words people practise come first, and the ten
/// changes with the date so Top Picks is never the whole library.
List<TopPick3dItem> buildTopPicks3dItems() =>
    _dailySlice(_everyTopPickItem(), 10, 1);

/// Six other words, a different daily cut from the ones already in Top Picks.
List<TopPick3dItem> buildTopPickSuggestions() {
  final picks = buildTopPicks3dItems().map((e) => e.word.toLowerCase()).toSet();
  final rest = _everyTopPickItem()
      .where((e) => !picks.contains(e.word.toLowerCase()))
      .toList();
  return _dailySlice(rest, 6, 9);
}

/// Renders a transparent-background overhead 3D PNG with a true multi-pass
/// alpha-silhouette directional shadow shifted down-right so the object floats
/// physically above any surface.
class Object3dShadow extends StatelessWidget {
  const Object3dShadow({
    super.key,
    required this.assetPath,
    required this.size,
    this.shadowOffset = const Offset(12, 18),
    this.blurSigma = 14,
    this.shadowOpacity = 0.42,
    this.contactOffset = const Offset(5, 8),
    this.contactSigma = 5,
    this.contactOpacity = 0.34,
  });

  final String assetPath;
  final double size;
  final Offset shadowOffset;
  final double blurSigma;
  final double shadowOpacity;
  final Offset contactOffset;
  final double contactSigma;
  final double contactOpacity;

  Widget _silhouette(Color color, double sigma) {
    return ImageFiltered(
      imageFilter: ui.ImageFilter.blur(
        sigmaX: sigma,
        sigmaY: sigma,
        tileMode: TileMode.decal,
      ),
      child: ColorFiltered(
        colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
        child: Image.asset(
          assetPath,
          width: size,
          height: size,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.high,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Transform.translate(
            offset: shadowOffset,
            child: _silhouette(
              TopPicks3dPalette.shadowInk.withValues(alpha: shadowOpacity),
              blurSigma,
            ),
          ),
          Transform.translate(
            offset: contactOffset,
            child: _silhouette(
              TopPicks3dPalette.shadowInk.withValues(alpha: contactOpacity),
              contactSigma,
            ),
          ),
          Image.asset(
            assetPath,
            width: size,
            height: size,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.high,
          ),
        ],
      ),
    );
  }
}

/// Top-right frosted shopping bag circle with live [CartBag.instance.cartCount] badge.
class _FrostedBagButton extends StatelessWidget {
  const _FrostedBagButton({required this.onTap, this.dark = false});

  final VoidCallback onTap;

  /// Dark icon on a pale header (Meaning Store liquid-glass look).
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: CartBag.instance,
      builder: (context, _) {
        final count = CartBag.instance.cartCount;
        return Material(
          color: Colors.transparent,
          child: InkWell(
            key: const ValueKey('top-picks-3d-bag-btn'),
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.22),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.shopping_bag_outlined,
                    color: dark ? TopPicks3dPalette.ink : Colors.white,
                    size: 20,
                  ),
                ),
                if (count > 0)
                  Positioned(
                    right: -2,
                    top: -2,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                      constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                      decoration: BoxDecoration(
                        color: TopPicks3dPalette.ink,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.white, width: 1.4),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        count > 9 ? '9+' : '$count',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          height: 1.0,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Three tiny rounded-square outlined spec badges matching the reference card icons.
class _SpecIconRow extends StatelessWidget {
  const _SpecIconRow({this.iconSize = 14, this.boxSize = 27, this.dark = false});

  final double iconSize;
  final double boxSize;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    const icons = <IconData>[
      Icons.water_drop_outlined,
      Icons.graphic_eq_rounded,
      Icons.wb_sunny_outlined,
    ];
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < icons.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Container(
            width: boxSize,
            height: boxSize,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(7),
              border: Border.all(
                color: dark
                    ? TopPicks3dPalette.ink.withValues(alpha: 0.30)
                    : Colors.white.withValues(alpha: 0.34),
                width: 1.1,
              ),
            ),
            alignment: Alignment.center,
            child: Icon(
              icons[i],
              size: iconSize,
              color: dark
                  ? TopPicks3dPalette.ink.withValues(alpha: 0.78)
                  : Colors.white.withValues(alpha: 0.84),
            ),
          ),
        ],
      ],
    );
  }
}

// =============================================================================
// LEFT SCREEN — TopPicks3dPage
// =============================================================================

/// Full-screen 3D-shadow Top Picks showcase.
class TopPicks3dPage extends StatefulWidget {
  const TopPicks3dPage({
    super.key,
    this.items,
    this.heading = 'Top\npicks',
    this.liquidGlass = false,
  });

  /// Meaning Store: generated scalloped liquid-glass orb videos replace the
  /// 3D plants, and the sage green becomes orb-matched non-green colours.
  final bool liquidGlass;

  /// Optional injected items (defaults to live [buildTopPicks3dItems]).
  final List<TopPick3dItem>? items;

  /// The big cream title on the green header. Meaning Store uses the same page.
  final String heading;

  @override
  State<TopPicks3dPage> createState() => _TopPicks3dPageState();
}

class _TopPicks3dPageState extends State<TopPicks3dPage> {
  static const List<String> _tabs = <String>['All', 'Sanskrit', 'Japanese', 'Calm'];

  String _selectedTab = 'All';
  bool _searchOpen = false;
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<TopPick3dItem> _allItems() => widget.items ?? buildTopPicks3dItems();

  List<TopPick3dItem> _forTab(List<TopPick3dItem> all, String tab) {
    if (tab == 'All') return all;
    return all.where((e) => e.category == tab).toList();
  }

  List<TopPick3dItem> _filtered(List<TopPick3dItem> all) {
    final base = _forTab(all, _selectedTab);
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return base;
    return base.where((e) {
      return e.word.toLowerCase().contains(q) ||
          e.root.toLowerCase().contains(q) ||
          e.originLabel.toLowerCase().contains(q);
    }).toList();
  }

  void _openCart() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const UltraCartPage()),
    );
  }

  void _openDetail(List<TopPick3dItem> items, int index) {
    if (items.isEmpty) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TopPick3dDetailPage(
          items: items,
          initialIndex: index,
          liquidGlass: widget.liquidGlass,
        ),
      ),
    );
  }

  Future<void> _toggleCart(TopPick3dItem item) async {
    if (item.owned) {
      final w = item.libraryWord;
      if (w != null && mounted) {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => PracticePlayerScreen(words: [w], title: w.word),
          ),
        );
      }
      return;
    }
    if (CartBag.instance.inCart(item.bagId)) {
      await CartBag.instance.removeCart(item.bagId);
    } else {
      await CartBag.instance.addCart(item.toBagItem());
    }
  }

  @override
  Widget build(BuildContext context) {
    final lg = widget.liquidGlass;
    final headInk = lg ? TopPicks3dPalette.ink : Colors.white;
    return Scaffold(
      key: ValueKey(widget.liquidGlass ? 'meaning-store-liquid-page' : 'top-picks-3d-page'),
      backgroundColor: TopPicks3dPalette.surface,
      body: ListenableBuilder(
        listenable: Listenable.merge([
          CartBag.instance,
          Entitlements.instance,
          StorePrices.instance,
          ContentStore.instance,
        ]),
        builder: (context, _) {
          final all = _allItems();
          final shown = _filtered(all);
          final counts = <String, int>{
            for (final t in _tabs) t: _forTab(all, t).length,
          };

          return LayoutBuilder(
            builder: (context, constraints) {
              final w = constraints.maxWidth;
              final heroHeight = (w * 0.84).clamp(290.0, 360.0);
              final heroObjSize = (w * 0.56).clamp(185.0, 240.0);
              final canPop = Navigator.of(context).canPop();

              return CustomScrollView(
                physics: const BouncingScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Hero + overlapping category count badges
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            // Matte sage green hero container
                            Container(
                              height: heroHeight,
                              width: double.infinity,
                              decoration: BoxDecoration(
                                color: widget.liquidGlass
                                    ? kLiquidGlassOrbs[0].card
                                    : TopPicks3dPalette.sage,
                                borderRadius: const BorderRadius.only(
                                  bottomLeft: Radius.circular(36),
                                  bottomRight: Radius.circular(36),
                                ),
                              ),
                              child: SafeArea(
                                bottom: false,
                                child: Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    // Giant floating 3D boxwood sphere with directional shadow
                                    Positioned(
                                      top: _searchOpen ? 96 : 64,
                                      right: (w * 0.08).clamp(18.0, 48.0),
                                      child: widget.liquidGlass
                                          ? (groveOn
                                              ? GroveOrbReplacement(size: heroObjSize, slot: 1)
                                              : LiquidGlassOrb(
                                              key: const ValueKey('meaning-store-hero-orb'),
                                              look: kLiquidGlassOrbs[0],
                                              size: heroObjSize,
                                              cutout: false,
                                            ))
                                          : Object3dShadow(
                                        assetPath: kTopPicks3dHeroAsset,
                                        size: heroObjSize,
                                        shadowOffset: const Offset(16, 24),
                                        blurSigma: 18,
                                        shadowOpacity: 0.44,
                                        contactOffset: const Offset(7, 11),
                                        contactSigma: 6,
                                        contactOpacity: 0.34,
                                      ),
                                    ),
                                    // Top bar: NowssB wordmark + Search + Bag
                                    Positioned(
                                      top: 8,
                                      left: 16,
                                      right: 18,
                                      child: Row(
                                        children: [
                                          if (canPop)
                                            IconButton(
                                              key: const ValueKey('top-picks-3d-back-btn'),
                                              onPressed: () => Navigator.of(context).maybePop(),
                                              icon: Icon(
                                                Icons.chevron_left_rounded,
                                                color: headInk,
                                                size: 26,
                                              ),
                                              padding: EdgeInsets.zero,
                                              constraints: const BoxConstraints(
                                                minWidth: 32,
                                                minHeight: 36,
                                              ),
                                            ),
                                          Text(
                                            'nowssb',
                                            style: TextStyle(
                                              color: lg
                                                  ? TopPicks3dPalette.ink
                                                  : Colors.white.withValues(alpha: 0.96),
                                              fontSize: 20,
                                              fontWeight: FontWeight.w600,
                                              letterSpacing: -0.4,
                                            ),
                                          ),
                                          const Spacer(),
                                          IconButton(
                                            key: const ValueKey('top-picks-3d-search-btn'),
                                            onPressed: () {
                                              setState(() {
                                                _searchOpen = !_searchOpen;
                                                if (!_searchOpen) {
                                                  _searchCtrl.clear();
                                                  _query = '';
                                                }
                                              });
                                            },
                                            icon: Icon(
                                              _searchOpen
                                                  ? Icons.close_rounded
                                                  : Icons.search_rounded,
                                              color: headInk,
                                              size: 23,
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          _FrostedBagButton(onTap: _openCart, dark: lg),
                                        ],
                                      ),
                                    ),
                                    // Optional inline search pill
                                    if (_searchOpen)
                                      Positioned(
                                        top: 56,
                                        left: 22,
                                        right: 22,
                                        child: Container(
                                          height: 40,
                                          decoration: BoxDecoration(
                                            color: Colors.white.withValues(alpha: 0.18),
                                            borderRadius: BorderRadius.circular(20),
                                            border: Border.all(
                                              color: Colors.white.withValues(alpha: 0.30),
                                            ),
                                          ),
                                          padding: const EdgeInsets.symmetric(horizontal: 14),
                                          alignment: Alignment.center,
                                          child: TextField(
                                            key: const ValueKey('top-picks-3d-search-field'),
                                            controller: _searchCtrl,
                                            onChanged: (v) => setState(() => _query = v),
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 14,
                                              fontWeight: FontWeight.w500,
                                            ),
                                            cursorColor: TopPicks3dPalette.cream,
                                            decoration: InputDecoration(
                                              hintText: 'Search words or origins...',
                                              hintStyle: TextStyle(
                                                color: Colors.white.withValues(alpha: 0.72),
                                                fontSize: 14,
                                              ),
                                              border: InputBorder.none,
                                              isDense: true,
                                              contentPadding: EdgeInsets.zero,
                                            ),
                                          ),
                                        ),
                                      ),
                                    // Warm cream bold display title "Top picks"
                                    Positioned(
                                      left: 24,
                                      bottom: 30,
                                      child: Text(
                                        widget.heading,
                                        style: TextStyle(
                                          color: lg
                                              ? TopPicks3dPalette.ink
                                              : TopPicks3dPalette.cream,
                                          fontSize: (w * 0.118).clamp(38.0, 48.0),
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
                          ],
                        ),

                        // Category strip whose count pills sit right on the bottom curve
                        Transform.translate(
                          offset: const Offset(0, -11),
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                for (var i = 0; i < _tabs.length; i++) ...[
                                  if (i > 0) const SizedBox(width: 28),
                                  Builder(builder: (context) {
                                final tab = _tabs[i];
                                final selected = tab == _selectedTab;
                                final count = counts[tab] ?? 0;
                                return GestureDetector(
                                  key: ValueKey('top-picks-3d-tab-$tab'),
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () => setState(() => _selectedTab = tab),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      AnimatedContainer(
                                        duration: const Duration(milliseconds: 180),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 2.5,
                                        ),
                                        constraints: const BoxConstraints(
                                          minWidth: 26,
                                          minHeight: 20,
                                        ),
                                        decoration: BoxDecoration(
                                          color: selected
                                              ? TopPicks3dPalette.ink
                                              : widget.liquidGlass
                                                  ? const Color(0xFFB9BCC4)
                                                  : TopPicks3dPalette.badgeMuted,
                                          borderRadius: BorderRadius.circular(11),
                                        ),
                                        alignment: Alignment.center,
                                        child: Text(
                                          '$count',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            height: 1.1,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        tab,
                                        style: TextStyle(
                                          color: selected
                                              ? TopPicks3dPalette.ink
                                              : TopPicks3dPalette.muted,
                                          fontSize: 20,
                                          fontWeight: selected
                                              ? FontWeight.w700
                                              : FontWeight.w500,
                                          letterSpacing: -0.3,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                                  }),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  if (shown.isEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 28,
                          vertical: 40,
                        ),
                        child: Text(
                          'No matching words in this collection yet.',
                          style: TextStyle(
                            color: TopPicks3dPalette.ink.withValues(alpha: 0.6),
                            fontSize: 15,
                          ),
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(18, 6, 0, 8),
                      sliver: SliverList.separated(
                        itemCount: shown.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 18),
                        itemBuilder: (context, index) {
                          final item = shown[index];
                          final inCart = CartBag.instance.inCart(item.bagId);
                          return _TopPick3dCard(
                            item: item,
                            liquidGlass: widget.liquidGlass,
                            orbIndex: index,
                            inCart: inCart,
                            onOpen: () => _openDetail(shown, index),
                            onToggleCart: () => _toggleCart(item),
                          );
                        },
                      ),
                    ),
                  if (_selectedTab == 'All' && _query.trim().isEmpty && widget.items == null)
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(18, 8, 0, 32),
                      sliver: SliverList.separated(
                        itemCount: buildTopPickSuggestions().length + 1,
                        separatorBuilder: (_, __) => const SizedBox(height: 18),
                        itemBuilder: (context, index) {
                          final more = buildTopPickSuggestions();
                          if (index == 0) {
                            return const Padding(
                              padding: EdgeInsets.only(top: 8, right: 18),
                              child: Text(
                                'You may also want',
                                style: TextStyle(
                                  color: TopPicks3dPalette.ink,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            );
                          }
                          final item = more[index - 1];
                          return _TopPick3dCard(
                            item: item,
                            liquidGlass: widget.liquidGlass,
                            orbIndex: index - 1,
                            inCart: CartBag.instance.inCart(item.bagId),
                            onOpen: () => _openDetail(more, index - 1),
                            onToggleCart: () => _toggleCart(item),
                          );
                        },
                      ),
                    )
                  else
                    const SliverToBoxAdapter(child: SizedBox(height: 24)),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _TopPick3dCard extends StatelessWidget {
  const _TopPick3dCard({
    required this.item,
    required this.inCart,
    required this.onOpen,
    required this.onToggleCart,
    this.liquidGlass = false,
    this.orbIndex = 0,
  });

  final TopPick3dItem item;
  final bool liquidGlass;
  final int orbIndex;
  final bool inCart;
  final VoidCallback onOpen;
  final VoidCallback onToggleCart;

  @override
  Widget build(BuildContext context) {
    final look = liquidGlassOrbAt(orbIndex < 0 ? 0 : orbIndex);
    return GestureDetector(
      key: ValueKey('top-picks-3d-card-${item.word.toLowerCase()}'),
      onTap: onOpen,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        height: 122,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.centerLeft,
          children: [
            // Inset matte sage green rounded card
            Positioned.fill(
              left: 38,
              child: Container(
                decoration: BoxDecoration(
                  color: liquidGlass ? look.card : TopPicks3dPalette.sage,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(26),
                    bottomLeft: Radius.circular(26),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: (liquidGlass ? look.cardDeep : TopPicks3dPalette.sageDark)
                          .withValues(alpha: 0.18),
                      blurRadius: 16,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                padding: const EdgeInsets.fromLTRB(62, 16, 22, 14),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            item.word,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: liquidGlass
                                  ? TopPicks3dPalette.ink
                                  : TopPicks3dPalette.creamSoft,
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              height: 1.18,
                              letterSpacing: -0.2,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            item.owned ? 'Owned · Tap to play' : inr(item.price),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: liquidGlass
                                  ? TopPicks3dPalette.ink.withValues(alpha: 0.66)
                                  : Colors.white.withValues(alpha: 0.78),
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 10),
                          _SpecIconRow(iconSize: 13, boxSize: 25, dark: liquidGlass),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    // Crisp white rounded-square + quick-add button
                    Material(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      elevation: 3,
                      shadowColor: TopPicks3dPalette.shadowInk.withValues(alpha: 0.22),
                      child: InkWell(
                        key: ValueKey('top-picks-3d-add-${item.word.toLowerCase()}'),
                        onTap: onToggleCart,
                        borderRadius: BorderRadius.circular(16),
                        child: SizedBox(
                          width: 54,
                          height: 54,
                          child: Icon(
                            item.owned
                                ? Icons.play_arrow_rounded
                                : inCart
                                    ? Icons.check_rounded
                                    : Icons.add_rounded,
                            color: inCart || item.owned
                                ? (liquidGlass ? look.cardDeep : TopPicks3dPalette.sageDark)
                                : TopPicks3dPalette.ink,
                            size: 26,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Overhanging 3D botanical object with multi-pass silhouette shadow
            Positioned(
              left: -4,
              top: 12,
              child: IgnorePointer(
                child: liquidGlass
                    ? (groveOn
                        ? GroveOrbReplacement(seedSlot: item.word, size: 98)
                        : LiquidGlassOrb(
                        key: ValueKey('meaning-store-orb-${look.name}-${item.word.toLowerCase()}'),
                        look: look,
                        size: 98,
                        cutout: false,
                      ))
                    : Object3dShadow(
                  assetPath: item.assetPath,
                  size: 98,
                  shadowOffset: const Offset(9, 14),
                  blurSigma: 11,
                  shadowOpacity: 0.42,
                  contactOffset: const Offset(4, 6),
                  contactSigma: 4,
                  contactOpacity: 0.30,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// RIGHT SCREEN — TopPick3dDetailPage (Curved Inverted-Notch White Rail)
// =============================================================================

/// CustomClipper that carves a smooth, organic curved inverted notch into the
/// right edge of the left white thumbnail rail at [notchCenterY].
class CurvedNotchRailClipper extends CustomClipper<Path> {
  const CurvedNotchRailClipper({
    required this.notchCenterY,
    this.notchHalfHeight = 56,
    this.notchDepth = 84,
    this.cornerRadius = 26,
  });

  final double notchCenterY;
  final double notchHalfHeight;
  final double notchDepth;
  final double cornerRadius;

  @override
  Path getClip(Size size) {
    final w = size.width;
    final h = size.height;
    final r = cornerRadius.clamp(0.0, math.min(w * 0.45, h * 0.15)).toDouble();

    // Clamp notch so it always leaves room for the rounded top/bottom corners.
    final minCy = r + notchHalfHeight + 10;
    final maxCy = math.max(minCy, h - r - notchHalfHeight - 10);
    final cy = notchCenterY.clamp(minCy, maxCy).toDouble();

    final topY = cy - notchHalfHeight;
    final botY = cy + notchHalfHeight;
    final insetX = (w - notchDepth).clamp(8.0, w - 16.0).toDouble();
    const curveSpan = 22.0;

    final p = Path();
    // Start top-left, go across top to top-right rounded corner
    p.moveTo(0, 0);
    p.lineTo(w - r, 0);
    p.quadraticBezierTo(w, 0, w, r);

    // Down right edge to start of upper notch flare
    p.lineTo(w, topY - curveSpan);

    // Smooth S-curve curving inward from x=w into the cove top wall
    p.cubicTo(
      w, topY - 4,
      w - 4, topY + 6,
      w - 22, topY + 6,
    );
    p.lineTo(insetX + 24, topY + 6);

    // Inner cove left-side smooth vertical wall (rounded corners top & bottom)
    p.quadraticBezierTo(insetX, topY + 6, insetX, topY + 30);
    p.lineTo(insetX, botY - 30);
    p.quadraticBezierTo(insetX, botY - 6, insetX + 24, botY - 6);

    // Smooth S-curve flaring back out to x=w at bottom of cove
    p.lineTo(w - 22, botY - 6);
    p.cubicTo(
      w - 4, botY - 6,
      w, botY + 4,
      w, botY + curveSpan,
    );

    // Down right edge to bottom-right rounded corner
    p.lineTo(w, h - r);
    p.quadraticBezierTo(w, h, w - r, h);
    p.lineTo(0, h);
    p.close();
    return p;
  }

  @override
  bool shouldReclip(CurvedNotchRailClipper oldClipper) {
    return oldClipper.notchCenterY != notchCenterY ||
        oldClipper.notchHalfHeight != notchHalfHeight ||
        oldClipper.notchDepth != notchDepth ||
        oldClipper.cornerRadius != cornerRadius;
  }
}

/// Detail screen with the full matte sage-green canvas, animated curved
/// inverted-notch white left thumbnail rail, and giant overhanging 3D hero.
class TopPick3dDetailPage extends StatefulWidget {
  const TopPick3dDetailPage({
    super.key,
    required this.items,
    this.initialIndex = 0,
    this.liquidGlass = false,
  });

  final List<TopPick3dItem> items;
  final int initialIndex;

  /// Meaning Store detail: liquid-glass orb videos and non-green canvas.
  final bool liquidGlass;

  @override
  State<TopPick3dDetailPage> createState() => _TopPick3dDetailPageState();
}

class _TopPick3dDetailPageState extends State<TopPick3dDetailPage> {
  late int _selectedIndex;

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.items.isEmpty
        ? 0
        : widget.initialIndex.clamp(0, widget.items.length - 1);
  }

  void _select(int index) {
    if (widget.items.isEmpty) return;
    setState(() => _selectedIndex = index % widget.items.length);
  }

  void _openCart() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const UltraCartPage()),
    );
  }

  Future<void> _primaryAction(TopPick3dItem item) async {
    if (item.owned) {
      final w = item.libraryWord;
      if (w != null && mounted) {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => PracticePlayerScreen(words: [w], title: w.word),
          ),
        );
      }
      return;
    }
    await storeBuyNow(context, item.toBagItem());
  }

  Future<void> _toggleBag(TopPick3dItem item) async {
    if (CartBag.instance.inCart(item.bagId)) {
      await CartBag.instance.removeCart(item.bagId);
    } else {
      await CartBag.instance.addCart(item.toBagItem());
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.items.isNotEmpty ? widget.items : buildTopPicks3dItems();
    if (items.isEmpty) {
      return Scaffold(
        backgroundColor:
            widget.liquidGlass ? kLiquidGlassOrbs[0].card : TopPicks3dPalette.sage,
        appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0),
        body: const Center(
          child: Text('No words available', style: TextStyle(color: Colors.white)),
        ),
      );
    }

    final current = items[_selectedIndex.clamp(0, items.length - 1)];
    // Show up to 4 visible slots in the left rail (windowed around _selectedIndex)
    final visibleCount = math.min(4, items.length);
    final windowStart = items.length <= 4
        ? 0
        : (_selectedIndex - 2).clamp(0, items.length - visibleCount);
    final railIndices = <int>[
      for (var i = 0; i < visibleCount; i++) windowStart + i,
    ];
    final activeSlot = railIndices.indexOf(_selectedIndex).clamp(0, visibleCount - 1);

    final lg = widget.liquidGlass;
    final headInk = lg ? TopPicks3dPalette.ink : Colors.white;
    return Scaffold(
      key: ValueKey(widget.liquidGlass ? 'meaning-store-liquid-detail' : 'top-pick-3d-detail-page'),
      backgroundColor: widget.liquidGlass
          ? liquidGlassOrbAt(_selectedIndex).card
          : TopPicks3dPalette.sage,
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: Listenable.merge([
            CartBag.instance,
            Entitlements.instance,
            StorePrices.instance,
          ]),
          builder: (context, _) {
            final inCart = CartBag.instance.inCart(current.bagId);
            return LayoutBuilder(
              builder: (context, constraints) {
                final w = constraints.maxWidth;
                final h = constraints.maxHeight;
                final railWidth = (w * 0.275).clamp(96.0, 120.0);
                const topBarHeight = 56.0;
                const railTop = topBarHeight + 18.0;
                const railBottomMargin = 58.0;
                final railHeight = math.max(360.0, h - railTop - railBottomMargin);
                final slotHeight = ((railHeight - 76.0) / math.max(1, visibleCount))
                    .clamp(78.0, 128.0);
                final notchCenterY = 20.0 + activeSlot * slotHeight + slotHeight / 2;
                final heroSize = ((w - railWidth) * 0.96).clamp(210.0, 310.0);

                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // 1. Top navigation bar: < Back on left, Search + Bag on right
                    Positioned(
                      top: 6,
                      left: 12,
                      right: 18,
                      height: topBarHeight,
                      child: Row(
                        children: [
                          InkWell(
                            key: const ValueKey('top-pick-detail-back'),
                            onTap: () => Navigator.of(context).maybePop(),
                            borderRadius: BorderRadius.circular(18),
                            child: Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 8,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.chevron_left_rounded,
                                    color: headInk,
                                    size: 24,
                                  ),
                                  SizedBox(width: 2),
                                  Text(
                                    'Back',
                                    style: TextStyle(
                                      color: headInk,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            key: const ValueKey('top-pick-detail-search'),
                            onPressed: () => Navigator.of(context).maybePop(),
                            icon: Icon(
                              Icons.search_rounded,
                              color: headInk,
                              size: 23,
                            ),
                          ),
                          const SizedBox(width: 4),
                          _FrostedBagButton(onTap: _openCart, dark: lg),
                        ],
                      ),
                    ),

                    // 2. Giant overhanging 3D hero object bleeding slightly off right edge
                    Positioned(
                      top: topBarHeight + 24,
                      right: widget.liquidGlass ? 12 : -(heroSize * 0.14),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 280),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        transitionBuilder: (child, anim) => FadeTransition(
                          opacity: anim,
                          child: ScaleTransition(
                            scale: Tween<double>(begin: 0.90, end: 1.0).animate(anim),
                            child: child,
                          ),
                        ),
                        child: widget.liquidGlass
                            ? (groveOn
                                ? GroveOrbReplacement(slot: _selectedIndex, size: heroSize)
                                : LiquidGlassOrb(
                                look: liquidGlassOrbAt(_selectedIndex),
                                size: heroSize,
                                cutout: false,
                              ))
                            : Object3dShadow(
                          key: ValueKey('hero-${current.word}-${current.assetPath}'),
                          assetPath: current.assetPath,
                          size: heroSize,
                          shadowOffset: const Offset(18, 26),
                          blurSigma: 20,
                          shadowOpacity: 0.48,
                          contactOffset: const Offset(8, 12),
                          contactSigma: 7,
                          contactOpacity: 0.36,
                        ),
                      ),
                    ),

                    // 3. Left vertical white thumbnail rail with animated curved inverted notch
                    Positioned(
                      left: 0,
                      top: railTop,
                      width: railWidth,
                      height: railHeight,
                      child: TweenAnimationBuilder<double>(
                        tween: Tween<double>(end: notchCenterY),
                        duration: const Duration(milliseconds: 280),
                        curve: Curves.easeOutCubic,
                        builder: (context, animCy, child) {
                          return Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Positioned.fill(
                                child: ClipPath(
                                  clipper: CurvedNotchRailClipper(
                                    notchCenterY: animCy,
                                    notchHalfHeight: (slotHeight * 0.50).clamp(44.0, 62.0),
                                    notchDepth: railWidth - 10,
                                    cornerRadius: 26,
                                  ),
                                  child: Container(
                                    color: TopPicks3dPalette.surface,
                                  ),
                                ),
                              ),
                              child!,
                            ],
                          );
                        },
                        child: Column(
                          children: [
                            const SizedBox(height: 20),
                            for (var slot = 0; slot < visibleCount; slot++)
                              SizedBox(
                                height: slotHeight,
                                child: GestureDetector(
                                  key: ValueKey('top-pick-rail-item-$slot'),
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () => _select(railIndices[slot]),
                                  child: Center(
                                    child: AnimatedScale(
                                      scale: slot == activeSlot ? 1.08 : 0.92,
                                      duration: const Duration(milliseconds: 220),
                                      curve: Curves.easeOutCubic,
                                      child: widget.liquidGlass
                                          ? (groveOn
                                              ? GroveOrbReplacement(slot: railIndices[slot], size: (railWidth * 0.62).clamp(52.0, 66.0))
                                              : LiquidGlassOrb(
                                              look: liquidGlassOrbAt(railIndices[slot]),
                                              size: (railWidth * 0.62).clamp(52.0, 66.0),
                                              play: false,
                                              cutout: false,
                                            ))
                                          : Object3dShadow(
                                        assetPath: items[railIndices[slot]].assetPath,
                                        size: (railWidth * 0.62).clamp(52.0, 66.0),
                                        shadowOffset: const Offset(5, 8),
                                        blurSigma: 7,
                                        shadowOpacity: 0.36,
                                        contactOffset: const Offset(2, 4),
                                        contactSigma: 3,
                                        contactOpacity: 0.26,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            const Spacer(),
                            IconButton(
                              key: const ValueKey('top-pick-rail-next'),
                              onPressed: () => _select(_selectedIndex + 1),
                              icon: const Icon(
                                Icons.keyboard_arrow_down_rounded,
                                color: TopPicks3dPalette.ink,
                                size: 28,
                              ),
                            ),
                            const SizedBox(height: 6),
                          ],
                        ),
                      ),
                    ),

                    // 4. Right detail typography, price, spec icons, description & CTA
                    Positioned(
                      left: railWidth + 18,
                      right: 20,
                      top: topBarHeight + heroSize * 0.96,
                      bottom: 20,
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              current.word,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: lg
                                    ? TopPicks3dPalette.ink
                                    : TopPicks3dPalette.cream,
                                fontSize: 30,
                                fontWeight: FontWeight.w700,
                                height: 1.08,
                                letterSpacing: -0.6,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              current.owned ? 'Owned' : inr(current.price),
                              style: TextStyle(
                                color: lg
                                    ? TopPicks3dPalette.ink.withValues(alpha: 0.8)
                                    : TopPicks3dPalette.creamSoft,
                                fontSize: 19,
                                fontWeight: FontWeight.w600,
                                letterSpacing: -0.2,
                              ),
                            ),
                            const SizedBox(height: 14),
                            _SpecIconRow(iconSize: 15, boxSize: 29, dark: lg),
                            const SizedBox(height: 16),
                            Text(
                              current.description,
                              maxLines: 5,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: lg
                                    ? TopPicks3dPalette.ink.withValues(alpha: 0.78)
                                    : Colors.white.withValues(alpha: 0.88),
                                fontSize: 13.5,
                                fontWeight: FontWeight.w400,
                                height: 1.52,
                              ),
                            ),
                            const SizedBox(height: 20),
                            Row(
                              children: [
                                Expanded(
                                  child: Material(
                                    color: TopPicks3dPalette.creamSoft,
                                    borderRadius: BorderRadius.circular(24),
                                    elevation: 2,
                                    shadowColor: TopPicks3dPalette.shadowInk
                                        .withValues(alpha: 0.24),
                                    child: InkWell(
                                      key: const ValueKey('top-pick-detail-cta'),
                                      onTap: () => _primaryAction(current),
                                      borderRadius: BorderRadius.circular(24),
                                      child: Container(
                                        height: 46,
                                        alignment: Alignment.center,
                                        padding: const EdgeInsets.symmetric(horizontal: 14),
                                        child: Text(
                                          current.owned ? 'Play' : 'Buy now',
                                          style: const TextStyle(
                                            color: TopPicks3dPalette.ink,
                                            fontSize: 14.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                if (!current.owned) ...[
                                  const SizedBox(width: 10),
                                  Material(
                                    color: lg
                                        ? Colors.white.withValues(alpha: 0.7)
                                        : Colors.white.withValues(alpha: 0.20),
                                    borderRadius: BorderRadius.circular(23),
                                    child: InkWell(
                                      key: const ValueKey('top-pick-detail-bag-toggle'),
                                      onTap: () => _toggleBag(current),
                                      borderRadius: BorderRadius.circular(23),
                                      child: SizedBox(
                                        width: 46,
                                        height: 46,
                                        child: Icon(
                                          inCart
                                              ? Icons.check_rounded
                                              : Icons.add_shopping_cart_rounded,
                                          color: headInk,
                                          size: 20,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}


/// Compact additive entry card placed on the Store screen so users can launch
/// the full 2-screen 3D Top Picks experience anytime without disturbing
/// existing Store word boxes.
class TopPicks3dEntryCard extends StatelessWidget {
  const TopPicks3dEntryCard({super.key, this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
      child: GestureDetector(
        key: const ValueKey('top-picks-3d-entry-card'),
        onTap: onTap ??
            () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const TopPicks3dPage()),
              );
            },
        child: SizedBox(
          height: 92 * MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6),
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.centerLeft,
            children: [
              Positioned.fill(
                left: 24,
                child: Container(
                  decoration: BoxDecoration(
                    color: TopPicks3dPalette.sage,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: TopPicks3dPalette.sageDark.withValues(alpha: 0.22),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.fromLTRB(62, 14, 16, 14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text(
                              'Top Picks',
                              style: TextStyle(
                                color: TopPicks3dPalette.cream,
                                fontSize: 19,
                                fontWeight: FontWeight.w700,
                                height: 1.1,
                                letterSpacing: -0.3,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Handpicked words to explore',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.84),
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.arrow_forward_rounded,
                          color: TopPicks3dPalette.ink,
                          size: 20,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Positioned(
                left: -2,
                top: 6,
                child: IgnorePointer(
                  child: Object3dShadow(
                    assetPath: 'assets/top_picks_3d/rosette_olive.png',
                    size: 80,
                    shadowOffset: Offset(7, 11),
                    blurSigma: 9,
                    shadowOpacity: 0.40,
                    contactOffset: Offset(3, 5),
                    contactSigma: 4,
                    contactOpacity: 0.28,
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
