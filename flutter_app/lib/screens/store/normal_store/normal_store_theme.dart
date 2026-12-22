/// Shared palette, typography, scope, animated sliding bottom nav,
/// spring-flippable card, radial-lit grid card with animated SVGs, and
/// notched ticket summary with reel-style Checkout celebration animation
/// for Normal-home Store screens — zero background video.
library;


import 'package:flutter/material.dart';

import '../../../data/app_haptics.dart';
import '../../../data/cart_bag.dart';
import '../../../data/settings.dart';
import '../../../shell/nav_shell.dart';
import '../../../widgets/faint_film.dart';
import '../../../data/word_origin.dart';
import '../../../data/word_posters.dart';
import '../../../widgets/store_word_three_card_stack.dart';
import '../../../widgets/word_poster_art.dart';
import '../../store.dart';
import '../cart_pages.dart';
import '../store_cards.dart' show StoreNetImage;
import '../../../data/word_photos.dart' show kWordPhotos;
import '../store_word_page.dart' show storeWordFrontPicture;
import 'normal_store_svg.dart';

// ── Exact reel palette ──────────────────────────────────────────────────────
const kReelGreen = Color(0xFF17402D);
const kReelGreenLight = Color(0xFF235D42);
const kReelGreenDeep = Color(0xFF0F2D1F);
const kReelTerracotta = Color(0xFFA84C21);
const kReelTerracottaLight = Color(0xFFC55D2B);
const kReelTerracottaDeep = Color(0xFF7E3413);
const kReelCanvas = Color(0xFFF4F4F2);
const kReelWarmCard = Color(0xFFFAF8F5);
const kReelWarmBorder = Color(0xFFE7E0D5);
const kReelWhite = Color(0xFFFFFFFF);
const kReelBlack = Color(0xFF111111);
const kReelMuted = Color(0xFF6E6E6E);
const kReelSoftPill = Color(0xFFF0F0EE);
const kReelWarmCream = Color(0xFFF5CCA8);
const kReelObsidian = Color(0xFF0E0E10);
const kReelObsidianLight = Color(0xFF1D1D23);
const kReelObsidianDeep = Color(0xFF060608);
const kReelCardBlack = Color(0xFF121215);

/// Sleek obsidian black studio radial depth (zero video).
const kReelObsidianHeroGradient = RadialGradient(
  center: Alignment(0.0, -0.25),
  radius: 1.05,
  colors: [kReelObsidianLight, kReelObsidian, kReelObsidianDeep],
  stops: [0.0, 0.58, 1.0],
);

/// Sleek black card radial depth for 2-column Store grid cards.
const kReelBlackCardGradient = RadialGradient(
  center: Alignment(0.0, -0.4),
  radius: 1.15,
  colors: [Color(0xFF1E1E24), kReelCardBlack, Color(0xFF0A0A0D)],
  stops: [0.0, 0.58, 1.0],
);

/// Rich radial studio lighting on deep forest green (zero video).
const kReelGreenHeroGradient = RadialGradient(
  center: Alignment(0.0, -0.25),
  radius: 1.05,
  colors: [kReelGreenLight, kReelGreen, kReelGreenDeep],
  stops: [0.0, 0.56, 1.0],
);

/// Rich radial studio lighting on burnt terracotta (zero video).
const kReelTerracottaHeroGradient = RadialGradient(
  center: Alignment(0.0, -0.25),
  radius: 1.05,
  colors: [kReelTerracottaLight, kReelTerracotta, kReelTerracottaDeep],
  stops: [0.0, 0.58, 1.0],
);

/// Tells Store screens whether they were opened from Normal (Simple) home.
/// Defaults to false so Dark/Zen Plus home and existing dark-Store widget tests
/// keep their untouched dark glass UI.
class NormalStoreScope extends InheritedWidget {
  const NormalStoreScope({
    super.key,
    required this.active,
    required super.child,
  });

  final bool active;

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<NormalStoreScope>()?.active ??
      false;

  @override
  bool updateShouldNotify(NormalStoreScope old) => old.active != active;
}

/// Convenience helper for Store screens.
bool isNormalStore(BuildContext context) => NormalStoreScope.of(context);

/// Listens to [Settings.instance] and provides [NormalStoreScope] to the
/// entire app (including pushed routes) whenever Simple/Normal home is active.
class NormalStoreHost extends StatelessWidget {
  const NormalStoreHost({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Settings.instance,
      builder: (context, _) => NormalStoreScope(
        active: !Settings.instance.fashionHome,
        child: child,
      ),
    );
  }
}

/// Pauses any background film while a Normal-home Store screen is mounted.
class NormalStoreFilmGuard extends StatefulWidget {
  const NormalStoreFilmGuard({super.key, required this.child});
  final Widget child;

  @override
  State<NormalStoreFilmGuard> createState() => _NormalStoreFilmGuardState();
}

class _NormalStoreFilmGuardState extends State<NormalStoreFilmGuard> {
  @override
  void initState() {
    super.initState();
    FaintFilmPause.hold();
  }

  @override
  void dispose() {
    FaintFilmPause.release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

// ── Typography ──────────────────────────────────────────────────────────────
TextStyle reelDisplay({
  double size = 32,
  Color color = kReelWhite,
  double height = 0.94,
  double letterSpacing = 0.2,
}) =>
    TextStyle(
      fontFamily: 'Anton',
      fontSize: size,
      fontWeight: FontWeight.w400,
      height: height,
      letterSpacing: letterSpacing,
      color: color,
    );

TextStyle reelBody({
  double size = 14,
  FontWeight weight = FontWeight.w500,
  Color color = kReelBlack,
  double height = 1.25,
}) =>
    TextStyle(
      fontSize: size,
      fontWeight: weight,
      height: height,
      color: color,
    );

// ── Navigation tabs ─────────────────────────────────────────────────────────
enum NormalStoreTab { store, words, meanings, wishlist, cart }

/// Floating white pill bottom navigation bar with a smoothly sliding solid
/// black active pill, crisp custom SVG icons, and bouncing count badges.
class NormalStoreBottomNav extends StatelessWidget {
  const NormalStoreBottomNav({
    super.key,
    required this.active,
    this.onNavigate,
  });

  final NormalStoreTab active;
  final void Function(NormalStoreTab tab)? onNavigate;

  void _go(BuildContext context, NormalStoreTab tab) {
    if (tab == active) return;
    AppHaptics.selection();
    if (onNavigate != null) {
      onNavigate!(tab);
      return;
    }
    final nav = Navigator.of(context);
    switch (tab) {
      case NormalStoreTab.store:
        if (nav.canPop()) {
          nav.popUntil((r) => r.isFirst);
          NavScope.goTo(context, 3);
        } else {
          nav.pushReplacement(
            MaterialPageRoute<void>(builder: (_) => const StoreScreen()),
          );
        }
      case NormalStoreTab.words:
        _openTabPage(context, const WordAtelierScreen());
      case NormalStoreTab.meanings:
        _openTabPage(context, const MeaningStoreScreen());
      case NormalStoreTab.wishlist:
        _openTabPage(context, const WishlistPage());
      case NormalStoreTab.cart:
        _openTabPage(context, const CartPage());
    }
  }

  void _openTabPage(BuildContext context, Widget page) {
    final nav = Navigator.of(context);
    if (active == NormalStoreTab.store) {
      nav.push(MaterialPageRoute<void>(builder: (_) => page));
    } else {
      nav.pushReplacement(MaterialPageRoute<void>(builder: (_) => page));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: CartBag.instance,
      builder: (context, _) {
        final wishCount = CartBag.instance.wishlist.length;
        final cartCount = CartBag.instance.cart.length;
        final activeIdx = active.index;
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Container(
              key: const ValueKey('normal-store-bottom-nav'),
              height: 64,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: kReelWhite,
                borderRadius: BorderRadius.circular(999),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x22000000),
                    blurRadius: 24,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final slotW = constraints.maxWidth / 5;
                  return Stack(
                    children: [
                      // Smoothly sliding solid black active capsule
                      AnimatedPositioned(
                        key: const ValueKey('normal-nav-sliding-pill'),
                        duration: const Duration(milliseconds: 280),
                        curve: Curves.easeOutCubic,
                        left: activeIdx * slotW,
                        top: 0,
                        bottom: 0,
                        width: slotW,
                        child: Container(
                          decoration: BoxDecoration(
                            color: kReelBlack,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          _NavPill(
                            key: const ValueKey('normal-nav-store'),
                            svgBuilder: svgNavStore,
                            label: 'Store',
                            selected: active == NormalStoreTab.store,
                            onTap: () => _go(context, NormalStoreTab.store),
                          ),
                          _NavPill(
                            key: const ValueKey('normal-nav-words'),
                            svgBuilder: svgNavWords,
                            label: 'Words',
                            selected: active == NormalStoreTab.words,
                            onTap: () => _go(context, NormalStoreTab.words),
                          ),
                          _NavPill(
                            key: const ValueKey('normal-nav-meanings'),
                            svgBuilder: svgNavMeanings,
                            label: 'Meanings',
                            selected: active == NormalStoreTab.meanings,
                            onTap: () => _go(context, NormalStoreTab.meanings),
                          ),
                          _NavPill(
                            key: const ValueKey('normal-nav-wishlist'),
                            svgBuilder: (c) =>
                                svgWishlistHeart(c, filled: active == NormalStoreTab.wishlist),
                            label: 'Saved',
                            badge: wishCount,
                            selected: active == NormalStoreTab.wishlist,
                            onTap: () => _go(context, NormalStoreTab.wishlist),
                          ),
                          _NavPill(
                            key: const ValueKey('normal-nav-cart'),
                            svgBuilder: svgNavCart,
                            label: 'Cart',
                            badge: cartCount,
                            selected: active == NormalStoreTab.cart,
                            onTap: () => _go(context, NormalStoreTab.cart),
                          ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }
}

class _NavPill extends StatelessWidget {
  const _NavPill({
    super.key,
    required this.svgBuilder,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badge = 0,
  });

  final String Function(Color) svgBuilder;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? kReelWhite : const Color(0xFF4A4A4A);
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          height: double.infinity,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  NormalSvgIcon(svg: svgBuilder(fg), size: 20),
                  if (badge > 0)
                    Positioned(
                      right: -8,
                      top: -5,
                      child: TweenAnimationBuilder<double>(
                        key: ValueKey('badge-$label-$badge'),
                        tween: Tween(begin: 0.65, end: 1.0),
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.elasticOut,
                        builder: (context, s, child) =>
                            Transform.scale(scale: s, child: child),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 4.5, vertical: 1),
                          decoration: BoxDecoration(
                            color: selected ? kReelTerracotta : kReelBlack,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            badge > 99 ? '99+' : '$badge',
                            style: const TextStyle(
                              color: kReelWhite,
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              height: 1.1,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Text(
                    label,
                    maxLines: 1,
                    style: TextStyle(
                      color: fg,
                      fontSize: 10.5,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      height: 1.1,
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

// ── Top circular action button ──────────────────────────────────────────────
class NormalStoreCircleButton extends StatelessWidget {
  const NormalStoreCircleButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.dark = false,
    this.iconColor,
    this.semanticLabel,
    this.child,
  });

  final IconData icon;
  final VoidCallback onTap;
  final bool dark;
  final Color? iconColor;
  final String? semanticLabel;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final bg = dark ? const Color(0x36FFFFFF) : kReelWhite;
    final fg = iconColor ?? (dark ? kReelWhite : kReelBlack);
    return Semantics(
      button: true,
      label: semanticLabel,
      child: AnimatedTapBounce(
        onTap: () {
          AppHaptics.selection();
          onTap();
        },
        child: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: bg,
            shape: BoxShape.circle,
            border: dark
                ? Border.all(color: const Color(0x28FFFFFF), width: 1)
                : null,
            boxShadow: dark
                ? null
                : const [
                    BoxShadow(
                      color: Color(0x12000000),
                      blurRadius: 10,
                      offset: Offset(0, 3),
                    ),
                  ],
          ),
          child: Center(
            child: child ?? Icon(icon, size: 20, color: fg),
          ),
        ),
      ),
    );
  }
}

// ── Flippable Word Art Card (3D perspective spring flip) ────────────────────
/// Renders a word's own NowssB artwork with its black background cleanly
/// removed so it floats and blends directly onto terracotta/forest-green heroes.
/// Resolves a word's real photograph for the front of the Store flip card
/// (bundled word photo -> concept-art still -> editorial subject photo).
/// Never falls back to person/Cleopatra cutouts.
const _kCleanWordPhotoFallbacks = <String, String>{
  'aarogya': 'bloom',
  'prana': 'breath',
  'shakti': 'sun',
  'ananda': 'calm',
  'soma': 'moon',
  'chandra': 'moon',
  'kapha': 'water',
  'tejas': 'light',
  'ojas': 'dawn',
};

String normalStoreWordFrontImage(String word, {String fallback = ''}) {
  final primary = storeWordFrontPicture(word, '');
  if (primary.isNotEmpty) return primary;
  final fb = fallback.trim();
  if (fb.isNotEmpty &&
      !isLivePoster(fb) &&
      !fb.contains('word_posters/') &&
      !fb.contains('word_cutouts/') &&
      !fb.contains('cleopatra') &&
      !fb.contains('aarogya-woman') &&
      !fb.contains('hero-curve/') &&
      !fb.contains('assets/rails/')) {
    return fb;
  }
  final key = word.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
  final mapped = _kCleanWordPhotoFallbacks[key];
  if (mapped != null && kWordPhotos.containsKey(mapped)) {
    return kWordPhotos[mapped]!;
  }
  final values = kWordPhotos.values.toList(growable: false);
  final h = key.codeUnits.fold<int>(0, (a, b) => (a * 31 + b) & 0x7fffffff);
  return values[h % values.length];
}

class NormalStoreWordArtwork extends StatelessWidget {
  const NormalStoreWordArtwork({
    super.key,
    required this.word,
    this.fit = BoxFit.contain,
  });

  final String word;
  final BoxFit fit;

  // Turns pure-black (#000000) background on generated white-on-black posters
  // 100% transparent while keeping bold white typography and glowing silver
  // soundwave crisp with zero dark fringe.
  static const _whiteLumAlpha = ColorFilter.matrix(<double>[
    0, 0, 0, 0, 255,
    0, 0, 0, 0, 255,
    0, 0, 0, 0, 255,
    0.38, 0.38, 0.38, 0, -10,
  ]);

  @override
  Widget build(BuildContext context) {
    final cutout = wordCutoutPath(word);
    if (cutout != null) {
      return Image.asset(
        cutout,
        fit: fit,
        filterQuality: FilterQuality.medium,
        errorBuilder: (_, __, ___) =>
            WordPosterArt(word: word, transparentBackground: true),
      );
    }
    final poster = wordPosterPath(word);
    if (isLivePoster(poster)) {
      return WordPosterArt(
        word: livePosterWord(poster),
        transparentBackground: true,
      );
    }
    return ColorFiltered(
      colorFilter: _whiteLumAlpha,
      child: Image.asset(
        poster,
        fit: fit,
        filterQuality: FilterQuality.medium,
        errorBuilder: (_, __, ___) =>
            WordPosterArt(word: word, transparentBackground: true),
      ),
    );
  }
}

class NormalStoreFlipArt extends StatelessWidget {
  const NormalStoreFlipArt({
    super.key,
    required this.word,
    required this.frontImage,
    this.meaning = false,
    this.cutout = false,
    this.compact = true,
    this.height = 140,
    this.width,
    this.radius = 16,
    this.fontSize = 22,
    this.frontKey,
    this.visualKey,
    this.backKey,
    this.onTapWhenNotFlipping,
  });

  final String word;
  final String frontImage;
  final bool meaning;
  final bool cutout;
  final bool compact;
  final double height;
  final double? width;
  final double radius;
  final double fontSize;
  final Key? frontKey;
  final Key? visualKey;
  final Key? backKey;
  final VoidCallback? onTapWhenNotFlipping;

  @override
  Widget build(BuildContext context) {
    final stack = StoreWordThreeCardStack(
      word: word,
      visualImage: frontImage,
      meaning: meaning,
      height: height,
      radius: radius,
      compact: compact,
      fontSize: fontSize,
      card1Key: frontKey,
      card2Key: visualKey ?? ValueKey('grid-flip-visual-${word.toLowerCase()}'),
      card3Key: backKey,
    );
    if (width != null) {
      return SizedBox(width: width, height: height, child: stack);
    }
    return stack;
  }
}

// ── Colored 2-column grid card (matching Frame 3 Mango Chili / Matcha cards) ─
class NormalStoreGridCard extends StatelessWidget {
  const NormalStoreGridCard({
    super.key,
    required this.word,
    required this.subtitle,
    required this.priceLabel,
    required this.frontImage,
    required this.backgroundColor,
    required this.wished,
    required this.inCart,
    required this.owned,
    required this.onOpen,
    required this.onToggleWish,
    required this.onPrimaryAction,
    this.onBuy,
    this.meaning = false,
    this.cutout = false,
    this.country,
    this.showFlagStripe = false,
    this.onSecondaryAction,
    this.secondaryIcon = Icons.open_in_new_rounded,
    this.centerLabel,
  });

  final String word;
  final String subtitle;
  final String priceLabel;
  final String frontImage;
  final Color backgroundColor;
  final bool wished;
  final bool inCart;
  final bool owned;
  final bool meaning;
  final bool cutout;
  final String? country;
  final bool showFlagStripe;
  final VoidCallback onOpen;
  final VoidCallback onToggleWish;
  final VoidCallback onPrimaryAction;
  final VoidCallback? onBuy;
  final VoidCallback? onSecondaryAction;
  final IconData secondaryIcon;
  final String? centerLabel;

  @override
  Widget build(BuildContext context) {
    final resolvedCountry = (country != null && country!.trim().isNotEmpty)
        ? country!
        : wordOriginFor(word, subtitle).country;
    final resolvedFront = normalStoreWordFrontImage(word, fallback: frontImage);

    return GestureDetector(
      onTap: onOpen,
      child: Container(
        key: ValueKey('grid-card-${word.toLowerCase()}'),
        decoration: BoxDecoration(
          color: kReelCardBlack,
          gradient: kReelBlackCardGradient,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: const Color(0x22FFFFFF),
            width: 0.9,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x30000000),
              blurRadius: 16,
              offset: Offset(0, 7),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 3-card stacked deck (Card 1 uncropped NOWSSB STORE -> Card 2 word visual -> Card 3 white/black word)
              Stack(
                children: [
                  NormalStoreFlipArt(
                    word: word,
                    frontImage: resolvedFront,
                    meaning: meaning,
                    compact: true,
                    height: 140,
                    radius: 16,
                    fontSize: 22,
                    frontKey: ValueKey('grid-flip-front-${word.toLowerCase()}'),
                    visualKey: ValueKey('grid-flip-visual-${word.toLowerCase()}'),
                    backKey: ValueKey('grid-flip-back-${word.toLowerCase()}'),
                  ),
                  Positioned(
                    bottom: 6,
                    right: 6,
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: const BoxDecoration(
                        color: Color(0xA6000000),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: AnimatedWishlistHeartSvg(
                          wished: wished,
                          onTap: onToggleWish,
                          size: 14,
                          activeColor: const Color(0xFFFF6B6B),
                          inactiveColor: kReelWhite,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // Title + inline Flag SVG & subtitle on the left, Animated Category SVG on the RIGHT
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          word,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: kReelWhite,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(2.5),
                              child: NormalSvgIcon(
                                svg: svgCountryFlag(resolvedCountry),
                                size: 12,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                '$subtitle · $priceLabel',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Color(0xCCFFFFFF),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  height: 1.2,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  AnimatedCategorySvg(
                    key: ValueKey('card-category-svg-${word.toLowerCase()}'),
                    word: word,
                    root: subtitle,
                    size: 30,
                    compact: true,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (centerLabel != null) ...[
                const SizedBox(height: 2),
                Text(
                  centerLabel!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xAAFFFFFF),
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              // Clear e-commerce action buttons: Buy + Add to Cart (or Cart Buy + Remove, or Owned · Practice)
              if (onSecondaryAction != null && !owned)
                Row(
                  children: [
                    AnimatedTapBounce(
                      onTap: onSecondaryAction!,
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: const Color(0x22FFFFFF),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: const Color(0x45FFFFFF),
                            width: 1,
                          ),
                        ),
                        child: Icon(secondaryIcon, size: 17, color: kReelWhite),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: AnimatedTapBounce(
                        key: ValueKey('grid-buy-${word.toLowerCase()}'),
                        onTap: onBuy ?? onPrimaryAction,
                        child: Container(
                          height: 36,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          decoration: BoxDecoration(
                            color: kReelWhite,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                'Buy now',
                                maxLines: 1,
                                style: TextStyle(
                                  color: kReelBlack,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                )
              else if (owned)
                AnimatedTapBounce(
                  key: ValueKey('grid-owned-${word.toLowerCase()}'),
                  onTap: onOpen,
                  child: Container(
                    height: 36,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: kReelWhite,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.play_arrow_rounded,
                                size: 16, color: kReelBlack),
                            SizedBox(width: 4),
                            Text(
                              'Owned · Practice',
                              maxLines: 1,
                              style: TextStyle(
                                color: kReelBlack,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                )
              else
                Row(
                  children: [
                    Expanded(
                      flex: 5,
                      child: AnimatedTapBounce(
                        key: ValueKey('grid-buy-${word.toLowerCase()}'),
                        onTap: onBuy ?? onOpen,
                        child: Container(
                          height: 36,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          decoration: BoxDecoration(
                            color: kReelWhite,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                'Buy',
                                maxLines: 1,
                                style: TextStyle(
                                  color: kReelBlack,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      flex: 7,
                      child: AnimatedTapBounce(
                        key: ValueKey('grid-cart-${word.toLowerCase()}'),
                        onTap: onPrimaryAction,
                        child: Container(
                          height: 36,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          decoration: BoxDecoration(
                            color: inCart
                                ? const Color(0x337AE582)
                                : const Color(0x1EFFFFFF),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: inCart
                                  ? const Color(0xAA7AE582)
                                  : const Color(0x45FFFFFF),
                              width: 1,
                            ),
                          ),
                          child: Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  NormalSvgIcon(
                                    svg: svgCartBag(kReelWhite, checked: inCart),
                                    size: 13,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    inCart ? 'In Cart' : 'Add to Cart',
                                    maxLines: 1,
                                    style: const TextStyle(
                                      color: kReelWhite,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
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

class NormalStoreNotchedTicket extends StatefulWidget {
  const NormalStoreNotchedTicket({
    super.key,
    required this.title,
    required this.subtitle,
    required this.priceLabel,
    required this.ctaLabel,
    required this.onCta,
    this.strikePrice,
    this.ctaIcon = Icons.card_giftcard_rounded,
    this.notchColor = kReelCanvas,
    this.busy = false,
    this.celebrateOnCta = true,
  });

  final String title;
  final String subtitle;
  final String priceLabel;
  final String? strikePrice;
  final String ctaLabel;
  final IconData ctaIcon;
  final VoidCallback? onCta;
  final Color notchColor;
  final bool busy;
  final bool celebrateOnCta;

  @override
  State<NormalStoreNotchedTicket> createState() =>
      _NormalStoreNotchedTicketState();
}

class _NormalStoreNotchedTicketState extends State<NormalStoreNotchedTicket>
    with SingleTickerProviderStateMixin {
  late final AnimationController _celebrateCtrl;
  bool _celebrating = false;

  @override
  void initState() {
    super.initState();
    _celebrateCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 680),
    );
  }

  @override
  void dispose() {
    _celebrateCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleTap() async {
    if (widget.busy || widget.onCta == null || _celebrating) return;
    AppHaptics.selection();
    if (!widget.celebrateOnCta) {
      widget.onCta!();
      return;
    }
    setState(() => _celebrating = true);
    await _celebrateCtrl.forward(from: 0);
    if (!mounted) return;
    widget.onCta!();
    if (mounted) {
      setState(() => _celebrating = false);
      _celebrateCtrl.reset();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('normal-store-ticket'),
      decoration: BoxDecoration(
        color: kReelGreen,
        gradient: kReelGreenHeroGradient,
        borderRadius: BorderRadius.circular(26),
        boxShadow: const [
          BoxShadow(
            color: Color(0x22000000),
            blurRadius: 22,
            offset: Offset(0, 9),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.title,
                        style: const TextStyle(
                          color: kReelWhite,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        widget.subtitle,
                        style: const TextStyle(
                          color: Color(0xB8FFFFFF),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                if (widget.strikePrice != null) ...[
                  Text(
                    widget.strikePrice!,
                    style: const TextStyle(
                      color: Color(0x99FFFFFF),
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      decoration: TextDecoration.lineThrough,
                      decorationColor: Color(0x99FFFFFF),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 240),
                    child: FittedBox(
                      key: ValueKey(widget.priceLabel),
                      fit: BoxFit.scaleDown,
                      child: Text(
                        widget.priceLabel,
                        style: reelDisplay(size: 40, color: kReelWhite),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Semicircular side notches + dashed horizontal divider
          SizedBox(
            height: 20,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: const CustomPaint(
                    painter: _DashedLinePainter(color: Color(0x55FFFFFF)),
                    size: Size(double.infinity, 1),
                  ),
                ),
                Positioned(
                  left: -10,
                  child: Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: widget.notchColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                Positioned(
                  right: -10,
                  child: Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: widget.notchColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Full-width pure white pill CTA that morphs into circular checkmark badge
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
            child: LayoutBuilder(
              builder: (context, constraints) {
                return AnimatedBuilder(
                  animation: _celebrateCtrl,
                  builder: (context, _) {
                    final t = _celebrateCtrl.value;
                    final morph = _celebrating
                        ? Curves.easeInOutCubic.transform(
                            (t / 0.35).clamp(0.0, 1.0))
                        : 0.0;
                    final checkProgress = _celebrating
                        ? Curves.easeOutCubic.transform(
                            ((t - 0.28) / 0.45).clamp(0.0, 1.0))
                        : 0.0;
                    final pillW =
                        constraints.maxWidth - (constraints.maxWidth - 52) * morph;

                    return SizedBox(
                      height: 52,
                      child: Stack(
                        alignment: Alignment.center,
                        clipBehavior: Clip.none,
                        children: [
                          GestureDetector(
                            key: const ValueKey('normal-ticket-cta'),
                            onTap: widget.busy ? null : _handleTap,
                            child: Container(
                              width: pillW,
                              height: 52,
                              decoration: BoxDecoration(
                                color: kReelWhite,
                                borderRadius: BorderRadius.circular(999),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x26000000),
                                    blurRadius: 12,
                                    offset: Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Center(
                                child: widget.busy
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.2,
                                          color: kReelBlack,
                                        ),
                                      )
                                    : _celebrating && morph > 0.65
                                        ? AnimatedCheckStroke(
                                            key: const ValueKey(
                                                'normal-ticket-check'),
                                            progress: checkProgress,
                                            color: kReelGreen,
                                            size: 24,
                                          )
                                        : Opacity(
                                            opacity: (1.0 - morph * 1.8)
                                                .clamp(0.0, 1.0),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                NormalSvgIcon(
                                                  svg: svgBuyBag(kReelBlack),
                                                  size: 18,
                                                ),
                                                const SizedBox(width: 8),
                                                Flexible(
                                                  child: Text(
                                                    widget.ctaLabel,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      color: kReelBlack,
                                                      fontSize: 15,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  const _DashedLinePainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    const dash = 5.0;
    const gap = 5.0;
    double x = 0;
    while (x < size.width) {
      canvas.drawLine(
        Offset(x, size.height / 2),
        Offset((x + dash).clamp(0, size.width), size.height / 2),
        paint,
      );
      x += dash + gap;
    }
  }

  @override
  bool shouldRepaint(_DashedLinePainter old) => old.color != color;
}

// ── Reusable Top Search Bar + Filter Chips (modeled on Home Search pill) ────
class NormalStoreSearchFilterBar extends StatelessWidget {
  const NormalStoreSearchFilterBar({
    super.key,
    required this.controller,
    required this.query,
    required this.onQueryChanged,
    required this.filters,
    required this.selectedFilter,
    required this.onFilterSelected,
    this.hintText = 'Search any word, country, or meaning...',
    this.darkSurface = false,
  });

  final TextEditingController controller;
  final String query;
  final ValueChanged<String> onQueryChanged;
  final List<String> filters;
  final String selectedFilter;
  final ValueChanged<String> onFilterSelected;
  final String hintText;
  final bool darkSurface;

  @override
  Widget build(BuildContext context) {
    final pillBg = darkSurface ? const Color(0xFF191A20) : kReelWhite;
    final pillBorder =
        darkSurface ? const Color(0x2BFFFFFF) : const Color(0x16000000);
    final textColor = darkSurface ? kReelWhite : kReelBlack;
    final hintColor = darkSurface ? const Color(0x88FFFFFF) : kReelMuted;
    final iconBg =
        darkSurface ? const Color(0x22FFFFFF) : const Color(0xFFF2F2F0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          key: const ValueKey('store-search-bar'),
          height: 48,
          padding: const EdgeInsets.only(left: 14, right: 6),
          decoration: BoxDecoration(
            color: pillBg,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: pillBorder, width: 1),
            boxShadow: darkSurface
                ? null
                : const [
                    BoxShadow(
                      color: Color(0x12000000),
                      blurRadius: 14,
                      offset: Offset(0, 4),
                    ),
                  ],
          ),
          child: Row(
            children: [
              Icon(Icons.search_rounded, size: 19, color: hintColor),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  key: const ValueKey('store-search-input'),
                  controller: controller,
                  onChanged: onQueryChanged,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                  ),
                  cursorColor: darkSurface ? kReelWhite : kReelBlack,
                  decoration: InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                    hintText: hintText,
                    hintStyle: TextStyle(
                      color: hintColor,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              ),
              if (query.trim().isNotEmpty)
                GestureDetector(
                  key: const ValueKey('store-search-clear'),
                  onTap: () {
                    AppHaptics.selection();
                    controller.clear();
                    onQueryChanged('');
                  },
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: iconBg,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.close_rounded, size: 16, color: textColor),
                  ),
                )
              else
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: iconBg,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.tune_rounded,
                    size: 16,
                    color: darkSurface ? kReelWhite : kReelGreen,
                  ),
                ),
            ],
          ),
        ),
        if (filters.isNotEmpty) ...[
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: [
                for (var i = 0; i < filters.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  GestureDetector(
                    key: ValueKey('store-filter-${filters[i].toLowerCase()}'),
                    onTap: () {
                      AppHaptics.selection();
                      onFilterSelected(filters[i]);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      curve: Curves.easeOutCubic,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: filters[i] == selectedFilter
                            ? (darkSurface ? kReelWhite : kReelBlack)
                            : (darkSurface
                                ? const Color(0xFF191A20)
                                : kReelWhite),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: filters[i] == selectedFilter
                              ? (darkSurface ? kReelWhite : kReelBlack)
                              : pillBorder,
                        ),
                      ),
                      child: Text(
                        filters[i],
                        style: TextStyle(
                          color: filters[i] == selectedFilter
                              ? (darkSurface ? kReelBlack : kReelWhite)
                              : textColor,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

// ── Uniform Rich Obsidian Editorial Header for Store Sub-Screens ────────────
class NormalStoreRichHeader extends StatelessWidget {
  const NormalStoreRichHeader({
    super.key,
    required this.title,
    required this.eyebrow,
    required this.subtitle,
    required this.categoryWord,
    this.categoryRoot = 'Natural Origin',
    this.telemetryLabel,
    this.trailing,
    this.onBack,
  });

  final String title;
  final String eyebrow;
  final String subtitle;
  final String categoryWord;
  final String categoryRoot;
  final String? telemetryLabel;
  final Widget? trailing;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final cat = wordCategoryFor(categoryWord, categoryRoot);
    return ClipRRect(
      borderRadius: const BorderRadius.only(
        bottomLeft: Radius.circular(28),
        bottomRight: Radius.circular(28),
      ),
      child: Container(
        decoration: const BoxDecoration(
          color: kReelObsidian,
          gradient: kReelObsidianHeroGradient,
          boxShadow: [
            BoxShadow(
              color: Color(0x2B000000),
              blurRadius: 20,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    NormalStoreCircleButton(
                      icon: Icons.arrow_back_rounded,
                      dark: true,
                      semanticLabel: 'Back',
                      onTap: onBack ?? () => Navigator.of(context).pop(),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF17181E),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: const Color(0x2BFFFFFF)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: cat.accent,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  telemetryLabel ?? 'NOWSSB · 3 STAGES',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Color(0xE6FFFFFF),
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.9,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (trailing != null) ...[
                      const SizedBox(width: 8),
                      trailing!,
                    ],
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: cat.accent.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: cat.accent.withValues(alpha: 0.36),
                              ),
                            ),
                            child: Text(
                              eyebrow,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: cat.accent,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.0,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: reelDisplay(
                              size: 28,
                              color: kReelWhite,
                              height: 1.02,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xB8FFFFFF),
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    AnimatedCategorySvg(
                      word: categoryWord,
                      root: categoryRoot,
                      size: 46,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
