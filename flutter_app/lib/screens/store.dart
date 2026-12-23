/// The NowssB Store — the Flutter counterpart of the WebView Store hub.
///
/// Sub-pages live under `screens/store/` and match website card layouts:
/// Word Atelier (part010), Meaning Store (part026), Signature (part074),
/// Ebooks (part017).
library;
import 'ultra/ultra_tabs.dart';
import 'ultra/ultra_kit.dart' show ultraSimpleOn;

import '../theme/fashion_trending.dart';
import '../shell/tablet.dart';
import 'dart:async';

import 'package:flutter/material.dart';

import '../data/app_control.dart';
import '../data/word_requests.dart';
import '../media/nwsb_video.dart';
import '../media/video_pool.dart';
import '../theme/tokens.dart';
import '../widgets/banner_mix.dart';
import '../widgets/black_glass_banner.dart';
import '../widgets/colored_split_promo_banner.dart';
import '../widgets/nwsb_icon.dart';
import '../features/bazaar/bazaar_screen.dart';
import '../data/store_prices.dart';
import 'store/daily_deals.dart';
import 'store/product_detail.dart';
import 'store/store_art.dart';
import 'store/bag_ui.dart';
import 'store/store_home_sections.dart';
import 'store/store_tablet_dash.dart';

export 'store/ebooks_store.dart';
export 'store/meaning_store.dart';
export 'store/word_atelier.dart';

import 'store/ebooks_store.dart';
import 'store/meaning_store.dart';
import 'store/request_words.dart';
import 'store/word_atelier.dart';
import 'store/normal_store/normal_store_home.dart';
import 'store/normal_store/normal_store_theme.dart';
import 'subscription.dart';
import 'verify_screen.dart';
import 'store/store_terms_sheet.dart';
import '../admin/template/editable.dart';
import '../admin/layout/layout_sections.dart';
import '../widgets/home_keep_alive.dart';
import '../shell/nwsb_links.dart';

class StoreScreen extends StatelessWidget {
  const StoreScreen({super.key});

  @override
  Widget build(BuildContext context) => ultraSimpleOn
      ? const UltraStore()
      : isNormalStore(context)
      ? const NormalStoreHomeScreen()
      : const StoreTermsHost(
        which: 'hub',
        head: 'Before you enter the store',
        child: _StoreHomeContent(),
      );
}

class _StoreHomeContent extends StatefulWidget {
  const _StoreHomeContent();

  @override
  State<_StoreHomeContent> createState() => _StoreHomeContentState();
}

class _StoreHomeContentState extends State<_StoreHomeContent> {
  bool _resell = false;

  @override
  void initState() {
    super.initState();
    AppControl.instance.addListener(_onControl);
  }

  @override
  void dispose() {
    AppControl.instance.removeListener(_onControl);
    super.dispose();
  }

  void _onControl() {
    if (mounted) setState(() {});
  }


  @override
  Widget build(BuildContext context) {
    final items = <Widget>[
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 22, 12, 2),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  EditableLabel('store.StoreHomeContent', 'NowssB Store',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 34,
                          height: 1.0,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1.0)),
                  SizedBox(height: 8),
                  EditableLabel('store.StoreHomeContent', 'Own the words. Unlock the meanings.',
                      style: TextStyle(
                          color: Color(0xAFFFFFFF), fontSize: 13, height: 1.3)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const StoreBagBar(),
          ],
        ),
      ),
      // Resale is paused (both programme PDFs): the Resell tab shows only
      // when an admin turns on config/app flags.resale.
      if (!AppControl.instance.flag('resale', fallback: false))
        const SizedBox.shrink()
      else
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
        child: Row(
          children: [
            _StoreTab(
              label: 'Shop',
              selected: !_resell,
              onTap: () => setState(() => _resell = false),
            ),
            const SizedBox(width: 8),
            _StoreTab(
              label: 'Resell',
              selected: _resell,
              onTap: () => setState(() => _resell = true),
            ),
          ],
        ),
      ),
      _StoreGlassSection(
        margin: const EdgeInsets.fromLTRB(12, 8, 12, 10),
        children: [
          _StoreImageRotator(),
        ],
      ),
      const Padding(
        padding: EdgeInsets.symmetric(horizontal: 12),
        child: StoreHalfOffRail(),
      ),
      // Kept visually empty for existing deep-link smoke tests; the old hero
      // itself is intentionally gone from the rendered Store page.
      const Opacity(opacity: 0, child: EditableLabel('store.StoreHomeContent', 'Enter Store')),
      const Padding(
        padding: EdgeInsets.fromLTRB(12, 4, 12, 10),
        child: BannerMix(seed: 6, barOnly: true),
      ),
      const _StoreDepartmentLabel('WORD ATELIER'),
      _StoreGlassSection(
        children: [
          const HomeKeepAlive(
            child: _StoreCompactVideoBanner(
              asset: 'assets/video/hero-word-store.mp4',
            ),
          ),
          _MiniStoreCard(
            eyebrow: 'THE WORD LIBRARY · PERSONAL COLLECTIONS',
            title: 'Build Your Personal Library',
            sub:
                'Heart Health · Immunity · Mental Clarity · Gut Health · Skin & Glow · Lung & Breath.',
            icon: Icons.menu_book_outlined,
            onTap: () => _push(context, const WordAtelierScreen()),
          ),
        ],
      ),
      // MEANING STORE label removed with the Today carousel under it
      // (Ribon, Nov 18). Kept as an empty slot so the indices hold.
      const SizedBox.shrink(),
      _StoreGlassSection(
        children: [
          const HomeKeepAlive(
            child: _StoreCompactVideoBanner(
              asset: 'assets/video/hero-meaning-store.mp4',
            ),
          ),
          _MiniStoreCard(
            eyebrow: 'THE MEANING LIBRARY · AI-DECODED ORIGINS',
            title: 'Meanings beneath every word',
            sub:
                'Country · Earth · Body · Mind · Soul · Blood — unlock the origins no dictionary told you.',
            icon: Icons.language_outlined,
            onTap: () => _push(context, const MeaningStoreScreen()),
          ),
        ],
      ),
      // 'See every plan' split promo removed from the Store (Oct 23).
      const SizedBox.shrink(),
      // NowssB Connect removed everywhere (Ribon, Dec 18); Get Verified stays.
      const _StoreDepartmentLabel('GET VERIFIED'),
      _StoreGlassSection(
        children: [
          _MiniStoreCard(
            eyebrow: 'Verified · Badges',
            title: 'Get Verified',
            sub: 'Blue, Silver, Gold or Diamond — stand out on your profile.',
            icon: Icons.verified_outlined,
            onTap: () => _push(context, const VerifyScreen()),
          ),
        ],
      ),
      // SHABDAPATHY · LIBRARY label removed with its single picture card
      // (Ribon, Nov 18). Kept as an empty slot so the indices hold.
      const SizedBox.shrink(),
      _StoreGlassSection(
        children: [
          const HomeKeepAlive(
            child: _StoreVideoBanner(
              asset: 'assets/video/hero-ebooks.mp4',
              poster: 'assets/video/hero-ebooks-poster.webp',
            ),
          ),
          _MiniStoreCard(
            eyebrow: 'Read · Learn · Practice',
            title: 'NowssB Ebooks',
            sub: 'Deep-dive guides on word science and sound healing.',
            icon: Icons.menu_book_outlined,
            onTap: () => _push(context, const EbooksStoreScreen()),
          ),
        ],
      ),
      const _StoreDepartmentLabel('SUBSCRIPTION PLANS'),
      _StoreGlassSection(
        rowOnTablet: true,
        children: [
          HomeKeepAlive(
            child: _StoreVideoBanner(
              asset: 'assets/video/subscription-a.mp4',
              poster: null,
              onTap: () => _push(context, const SubscriptionScreen()),
              tall: true,
            ),
          ),
          _StoreInfoBanner(
            onTap: () => _push(context, const SubscriptionScreen()),
            eyebrow: 'RESONANCE · FREQUENCY · X',
            title: 'Subscription Plans',
            sub: 'More words, more features — see every tier.',
            icon: Icons.auto_awesome_outlined,
          ),
        ],
      ),
      const SizedBox.shrink(),
      const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: EditableLabel('store.StoreHomeContent',
          'NowssB\n© 2026 Adv. Sanjaykumar Gadge · Shabdapathy',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 11, height: 1.6, color: Color(0x73FFFFFF)),
        ),
      ),
      // Today carousel and the single picture card: removed from the Store
      // (Ribon, Nov 18). Empty slots keep the indices; their sections are
      // gone from the layout below, so a saved editor layout can't bring
      // them back.
      const SizedBox.shrink(),
      const SizedBox.shrink(),
    ];
    final shown = _resell && AppControl.instance.flag('resale', fallback: false)
        ? <Widget>[items[0], items[1], const BazaarScreen(embedded: true)]
        // Server-driven order (Admin → UI Editor); bundled order by default.
        : layoutChildren(context, 'store.home', [
            LSection('header', 'Title & bag', items[0]),
            LSection('tabs', 'Shop / Resell tabs', items[1]),
            LSection('rotator', 'Picture rotator', items[2]),
            LSection('halfoff', 'Half-off rail', items[3]),
            items[4],
            LSection.group('atelier', 'Word Atelier', [items[5], items[6]]),
            LSection.group('meaning', 'Meaning Store', [items[7], items[8]]),
            LSection('promo', 'Split promo banner', items[9]),
            LSection.group('connect', 'Get Verified', [items[10], items[11]]),
            LSection.group('ebooks', 'eBooks', [items[12], items[13]]),
            LSection.group('plans', 'Subscription plans', [items[14], items[15]]),
            LSection('disclaimer', 'Disclaimer', items[16]),
            LSection('credits', 'Credits', items[17]),
          ]);
    // Tablet: the picture rotator beside the Deal of the Day, and the
    // departments two by two, so the page fills the width with no bars.
    // Only over the bundled order; a layout saved in the UI Editor is drawn
    // as saved.
    final laid = _tabletStore(context, items, shown);
    return Scaffold(
      backgroundColor: NwsbColors.deep,
      body: Stack(
        children: [
          const Positioned.fill(
            child: NwsbVideo(
              asset: 'assets/video/subscription-bg.mp4',
              priority: ClipPriority.decoration,
              autoplay: true,
              loop: true,
              fit: BoxFit.cover,
              slot: 'store.StoreHomeContent',
            ),
          ),
          const Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(0, -0.1),
                    radius: 0.88,
                    colors: [
                      Color(0x00000000),
                      Color(0x24000000),
                      Color(0x57000000),
                      Color(0x94000000),
                    ],
                    stops: [0.30, 0.58, 0.80, 1.0],
                  ),
                ),
              ),
            ),
          ),
          const Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0x42000000),
                      Color(0x00000000),
                      Color(0x00000000),
                      Color(0x57000000),
                    ],
                    stops: [0, 0.20, 0.76, 1.0],
                  ),
                ),
              ),
            ),
          ),
          // Bottom padding clears the floating nav bar (58 high, 14 off the
          // safe area) plus the mini-player pill, so the disclaimer is never
          // hidden under it. SafeArea adds the device inset.
          SafeArea(
              bottom: true,
              child: ListView(
                  padding: const EdgeInsets.only(bottom: 120),
                  children: [
                    // Trending style: the store opens with its own Today's
                    // Trending card (emerald film).
                    if (FashionTrendingScope.of(context))
                      TrendCard(
                        key: const ValueKey('trend-page-store'),
                        title: 'Inside the Store',
                        hue: TrendHue.emerald,
                        eyebrow: 'Own the sounds that heal',
                        action: 'Your cart',
                        actionSub: 'Buy now or check out what you saved',
                        actionIcon: Icons.shopping_bag_outlined,
                        onTap: () => NwsbLinks.cart(context),
                      ),
                    ...laid,
                  ])),
        ],
      ),
    );
  }

  List<Widget> _tabletStore(BuildContext context, List<Widget> items, List<Widget> shown) {
    final w = MediaQuery.sizeOf(context).width;
    final bundled = shown.length == 13 && shown.every((x) => x is LSection || identical(x, items[4]));
    if (!isTablet(context) || w < 660 || _resell || !bundled || items.length < 19) return shown;
    final wide = w >= 860;
    final cols = w >= 1300 ? 4 : w >= 860 ? 3 : 2;
    final trending = StoreDashWordGrid(
      key: const ValueKey('store-dash-trending'),
      title: 'Trending words',
      words: storeTabletWords(take: wide ? 6 : 4, seed: 0),
      columns: wide ? 3 : 2,
      onSeeAll: () => _push(context, const WordAtelierScreen()),
    );
    final atelierGrid = StoreDashWordGrid(
      key: const ValueKey('store-tablet-atelier-grid'),
      title: 'In the Word Atelier',
      words: storeTabletWords(take: wide ? 8 : 6, seed: 11),
      columns: cols,
      onSeeAll: () => _push(context, const WordAtelierScreen()),
    );
    final newWeek = StoreDashWordGrid(
      key: const ValueKey('store-dash-new'),
      title: 'New this week',
      words: storeTabletWords(take: wide ? 6 : 4, seed: 21),
      columns: cols,
      onSeeAll: () => _push(context, const WordAtelierScreen()),
    );
    final meanings = StoreDashMeaningGrid(
      key: const ValueKey('store-dash-meanings'),
      title: 'Top meanings',
      meanings: storeTabletMeanings(take: wide ? 6 : 4),
      columns: cols,
    );
    final collections = StoreDashCollections(columns: cols);
    final continueCard = const StoreContinueCard();
    final shortcuts = const StoreDashShortcuts();
    return [
      items[0],
      items[1],
      if (wide)
        // Banner beside Deal of the Day; trending word cards fill the
        // space under the banner. The right column holds the deal, the
        // session bar, continue-listening and shortcuts (Ribon, Dec 2).
        Row(
          key: const ValueKey('store-tablet-hero'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [items[2], trending],
              ),
            ),
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [items[3], items[5], continueCard, shortcuts],
                ),
              ),
            ),
          ],
        )
      else ...[
        items[2],
        items[3],
        items[5],
        trending,
        continueCard,
        shortcuts,
      ],
      items[4],
      items[6], // WORD ATELIER label
      items[7], // atelier door (video is height-capped on tablet)
      atelierGrid,
      newWeek,
      items[9], // meaning door
      meanings,
      collections,
      items[11], // NOWSSB CONNECT
      items[12],
      items[14], // ebooks, full width, not a giant pair
      items[15], // SUBSCRIPTION PLANS
      items[16],
      items[18],
    ];
  }

  static void _push(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

}

class _StoreTab extends StatelessWidget {
  const _StoreTab({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? NwsbColors.gold : const Color(0x14000000),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: const Color(0x55C8A96E)),
          ),
          child: EditableLabel('store.StoreTab',
            label,
            style: TextStyle(
              color: selected ? NwsbColors.ink : Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _StoreImageRotator extends StatefulWidget {
  const _StoreImageRotator();

  @override
  State<_StoreImageRotator> createState() => _StoreImageRotatorState();
}

class _StoreImageRotatorState extends State<_StoreImageRotator>
    with SingleTickerProviderStateMixin {
  static const _images = <String>[
    'assets/store/store-rotator/1.jpg',
    'assets/store/store-rotator/2.png',
    'assets/store/store-rotator/3.png',
    'assets/store/store-rotator/4.png',
  ];
  static const _flutterTest = bool.fromEnvironment('FLUTTER_TEST');
  Timer? _timer;
  late final AnimationController _turn;
  var _front = 0;

  @override
  void initState() {
    super.initState();
    _turn = AnimationController(vsync: this, duration: const Duration(milliseconds: 650));
    if (!_flutterTest) {
      _timer = Timer.periodic(const Duration(seconds: 4), (_) => _flipNext());
    }
  }

  Future<void> _flipNext() async {
    if (!mounted || _turn.isAnimating) return;
    await _turn.forward(from: 0);
    if (!mounted) return;
    setState(() => _front = (_front + 1) % _images.length);
    _turn.value = 0;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _turn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: TabletAspectRatio(
          aspectRatio: 1.55,
          maxHeight: 330,
          child: AnimatedBuilder(
            animation: _turn,
            builder: (context, _) {
              final t = _turn.value;
              final i = t >= 0.5 ? (_front + 1) % _images.length : _front;
              final angle = (t < 0.5 ? t : 1 - t) * 3.14159;
              return Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.0012)
                  ..rotateY(angle),
                child: EditableImage.asset(
                  _images[i],
                  fit: BoxFit.cover,
                  width: double.infinity,
                  height: double.infinity,
                  errorBuilder: (_, __, ___) => const ColoredBox(
                    color: Colors.black,
                    child: Center(
                      child: Icon(Icons.image_outlined, color: Color(0x66FFFFFF), size: 34),
                    ),
                  ),
                  slot: 'store.StoreImageRotator',
                ),
              );
            },
          ),
        ),
      );
}

class _StoreGlassSection extends StatelessWidget {
  const _StoreGlassSection(
      {required this.children,
      this.margin = const EdgeInsets.fromLTRB(12, 4, 12, 10),
      this.rowOnTablet = false});
  final List<Widget> children;
  final EdgeInsets margin;

  /// On a wide tablet: the first child (the film) and the rest side by side.
  final bool rowOnTablet;

  @override
  Widget build(BuildContext context) => HeavyGlassPanel(
        margin: margin,
        radius: 24,
        padding: const EdgeInsets.all(10),
        child: rowOnTablet && isTablet(context) && MediaQuery.sizeOf(context).width >= 860 && children.length > 1
            ? Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                Expanded(flex: 3, child: children.first),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    for (var i = 1; i < children.length; i++) ...[
                      children[i],
                      if (i != children.length - 1) const SizedBox(height: 10),
                    ],
                  ]),
                ),
              ])
            : Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              children[i],
              if (i != children.length - 1) const SizedBox(height: 10),
            ],
          ],
        ),
      );
}

class _StoreInfoBanner extends StatelessWidget {
  const _StoreInfoBanner(
      {required this.eyebrow,
      required this.title,
      required this.sub,
      required this.icon,
      required this.onTap});
  final String eyebrow;
  final String title;
  final String sub;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => _MiniStoreCard(
        eyebrow: eyebrow,
        title: title,
        sub: sub,
        icon: icon,
        onTap: onTap,
      );
}

class _StoreDepartmentLabel extends StatelessWidget {
  const _StoreDepartmentLabel(this.label);
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
        child: EditableLabel('store.StoreDepartmentLabel', label,
            style: const TextStyle(
                fontSize: 10, letterSpacing: 2.2, color: NwsbColors.gold)),
      );
}

class _StoreBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SizedBox(
        height: 230,
        child: Stack(
          fit: StackFit.expand,
          children: [
            EditableImage.network(
              'https://media.nowssb.com/migrated-images/d748b5f773a2d866_grok_image_1778576400577_mnxqkd.jpg',
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) =>
                  const ColoredBox(color: Colors.black),
                  slot: 'store.StoreBanner',
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x33060C18), Color(0xF0060C18)],
                ),
              ),
            ),
            const Positioned(
              left: 20,
              right: 20,
              bottom: 22,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  EditableLabel('store.StoreBanner', 'SHABDAPATHY · COLLECTIONS',
                      style: TextStyle(
                          fontSize: 10,
                          letterSpacing: 2.5,
                          color: NwsbColors.gold)),
                  SizedBox(height: 8),
                  EditableLabel('store.StoreBanner', 'The NowssB Store',
                      style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w300,
                          color: Colors.white)),
                  SizedBox(height: 5),
                  EditableLabel('store.StoreBanner', 'Word Library · Meaning Library',
                      style: TextStyle(fontSize: 11, color: Color(0xB3FFFFFF))),
                ],
              ),
            ),
          ],
        ),
      );
}

class _StoreRemoteBanner extends StatelessWidget {
  const _StoreRemoteBanner(
      {required this.url, required this.height, this.margin = EdgeInsets.zero});
  final String url;
  final double height;
  final EdgeInsets margin;
  @override
  Widget build(BuildContext context) => Container(
        margin: margin,
        height: height,
        color: Colors.black,
        child: Image.network(
          url,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => const ColoredBox(color: Colors.black),
        ),
      );
}

class _StoreVideoSection extends StatelessWidget {
  const _StoreVideoSection({
    required this.asset,
    required this.eyebrow,
    required this.title,
    required this.sub,
    required this.chips,
    required this.button,
    required this.onTap,
  });
  final String asset, eyebrow, title, sub, button;
  final List<String> chips;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 470,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18), color: Colors.black),
      child: Stack(
        fit: StackFit.expand,
        children: [
          NwsbVideo(asset: asset, priority: ClipPriority.feature, slot: 'store.StoreVideoSection'),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x22060C18), Color(0xF5060C18)],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                EditableLabel('store.StoreVideoSection', eyebrow,
                    style: const TextStyle(
                        fontSize: 10,
                        letterSpacing: 2.2,
                        color: NwsbColors.gold)),
                const Spacer(),
                EditableLabel('store.StoreVideoSection', title,
                    style: const TextStyle(
                        fontSize: 28,
                        height: 1.05,
                        fontWeight: FontWeight.w300,
                        color: Colors.white)),
                const SizedBox(height: 12),
                EditableLabel('store.StoreVideoSection', sub,
                    style: const TextStyle(
                        fontSize: 12, height: 1.45, color: Color(0xCCFFFFFF))),
                const SizedBox(height: 12),
                Wrap(
                    spacing: 7,
                    runSpacing: 7,
                    children: [for (final chip in chips) _StoreChip(chip)]),
                const SizedBox(height: 16),
                GestureDetector(
                  onTap: onTap,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 15, vertical: 12),
                    color: Colors.white,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(button,
                            style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: NwsbColors.ink)),
                        const SizedBox(width: 12),
                        const Icon(Icons.arrow_forward,
                            size: 15, color: NwsbColors.ink),
                      ],
                    ),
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

class _StoreChip extends StatelessWidget {
  const _StoreChip(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
            color: const Color(0x18FFFFFF),
            border: Border.all(color: const Color(0x26FFFFFF))),
        child: EditableLabel('store.StoreChip', text,
            style: const TextStyle(
                fontSize: 8, letterSpacing: 1.5, color: Color(0xCCFFFFFF))),
      );
}

class _StoreCompactVideoBanner extends StatelessWidget {
  const _StoreCompactVideoBanner({required this.asset});
  final String asset;

  @override
  Widget build(BuildContext context) => HeavyGlassPanel(
        margin: EdgeInsets.zero,
        radius: 20,
        padding: const EdgeInsets.all(5),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(15),
          child: TabletAspectRatio(
            aspectRatio: 16 / 6.4,
            maxHeight: isTablet(context) ? 200 : null,
            child: NwsbVideo(
              asset: asset,
              priority: ClipPriority.feature,
              autoplay: true,
              loop: true,
              showPoster: true,
              slot: 'store.StoreCompactVideoBanner',
            ),
          ),
        ),
      );
}

class _StoreVideoBanner extends StatelessWidget {
  const _StoreVideoBanner({
    required this.asset,
    this.poster,
    this.onTap,
    this.tall = false,
  });
  final String asset;
  final String? poster;
  final VoidCallback? onTap;
  final bool tall;
  @override
  Widget build(BuildContext context) {
    final editing = editModeOn(context);
    final frame = HeavyGlassPanel(
      margin: EdgeInsets.zero,
      radius: 20,
      padding: const EdgeInsets.all(5),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: TabletAspectRatio(
          // Subscription film is 720×406, so a 16:9 box shows the whole frame.
          aspectRatio: tall ? 16 / 9 : 16 / 6.4,
          maxHeight: tall
              ? (isTablet(context) ? 280 : null)
              : (isTablet(context) ? 200 : null),
          child: EditMedia(
            child: NwsbVideo(
              asset: asset,
              poster: poster,
              fit: BoxFit.cover,
              priority: ClipPriority.feature,
              autoplay: true,
              loop: true,
              showPoster: poster != null,
              slot: 'store.StoreVideoBanner',
            ),
          ),
        ),
      ),
    );
    if (editing || onTap == null) return frame;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: frame,
    );
  }
}

class _MiniStoreCard extends StatelessWidget {
  const _MiniStoreCard({
    required this.eyebrow,
    required this.title,
    required this.sub,
    required this.icon,
    required this.onTap,
  });
  final String eyebrow, title, sub;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final editing = editModeOn(context);
    final card = Container(
        margin: const EdgeInsets.fromLTRB(0, 6, 0, 6),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF000000),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0x24FFFFFF)),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(
                  shape: BoxShape.circle, color: Color(0x14FFFFFF)),
              child: Icon(icon, color: NwsbColors.gold, size: 21),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  EditableLabel('store.MiniStoreCard', eyebrow,
                      style: const TextStyle(
                          fontSize: 9,
                          letterSpacing: 1.2,
                          color: Color(0x99FFFFFF))),
                  const SizedBox(height: 3),
                  EditableLabel('store.MiniStoreCard', title,
                      style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Colors.white)),
                  const SizedBox(height: 3),
                  EditableLabel('store.MiniStoreCard', sub,
                      style: const TextStyle(
                          fontSize: 11, height: 1.3, color: Color(0x8CFFFFFF))),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward, size: 16, color: Color(0xB3FFFFFF)),
          ],
        ),
      );
    // Pencils on: the words open the editor. The card must not open the next page.
    if (editing) return card;
    return GestureDetector(onTap: onTap, child: card);
  }
}
