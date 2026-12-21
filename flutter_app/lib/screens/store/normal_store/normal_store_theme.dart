/// Shared palette, typography, scope, animated sliding bottom nav,
/// spring-flippable card, radial-lit grid card with animated SVGs, and
/// notched ticket summary with reel-style Checkout celebration animation
/// for Normal-home Store screens — zero background video.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../data/app_haptics.dart';
import '../../../data/cart_bag.dart';
import '../../../data/settings.dart';
import '../../../shell/nav_shell.dart';
import '../../../widgets/faint_film.dart';
import '../../../data/word_origin.dart';
import '../../../data/word_posters.dart';
import '../../../widgets/routine_deck.dart' show StoreWordTextCard;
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

class NormalStoreFlipArt extends StatefulWidget {
  const NormalStoreFlipArt({
    super.key,
    required this.word,
    required this.frontImage,
    this.meaning = false,
    this.cutout = false,
    this.height = 176,
    this.width,
    this.radius = 22,
    this.fontSize = 30,
    this.frontKey,
    this.backKey,
    this.onTapWhenNotFlipping,
  });

  final String word;
  final String frontImage;
  final bool meaning;
  final bool cutout;
  final double height;
  final double? width;
  final double radius;
  final double fontSize;
  final Key? frontKey;
  final Key? backKey;
  final VoidCallback? onTapWhenNotFlipping;

  @override
  State<NormalStoreFlipArt> createState() => _NormalStoreFlipArtState();
}

class _NormalStoreFlipArtState extends State<NormalStoreFlipArt>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _curved;
  bool _flipped = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    _curved = CurvedAnimation(
      parent: _ctrl,
      curve: Curves.easeOutBack,
      reverseCurve: Curves.easeInOutCubic,
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _toggle() {
    AppHaptics.selection();
    _flipped = !_flipped;
    if (_flipped) {
      _ctrl.forward();
    } else {
      _ctrl.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: _flipped
          ? '${widget.word} — tap to show image'
          : '${widget.word} — tap to flip and read word',
      child: GestureDetector(
        onTap: _toggle,
        child: AnimatedBuilder(
          animation: _curved,
          builder: (context, _) {
            final v = _curved.value.clamp(0.0, 1.0);
            final angle = v * math.pi;
            final showBack = angle > math.pi / 2;
            // Subtle lift during mid-flip for tactile depth
            final lift = 1.0 + math.sin(v * math.pi) * 0.04;
            final face = showBack
                ? Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()..rotateY(math.pi),
                    child: Container(
                      key: widget.backKey,
                      decoration: BoxDecoration(
                        color: kReelWhite,
                        borderRadius: BorderRadius.circular(widget.radius),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x30000000),
                            blurRadius: 24,
                            offset: Offset(0, 12),
                          ),
                        ],
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: StoreWordTextCard(
                        word: widget.word,
                        subtitle: widget.meaning ? 'Meaning' : null,
                        fontSize: widget.fontSize,
                      ),
                    ),
                  )
                : widget.cutout
                    ? SizedBox(
                        key: widget.frontKey,
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: NormalStoreWordArtwork(
                            word: widget.word,
                            fit: BoxFit.contain,
                          ),
                        ),
                      )
                    : Container(
                        key: widget.frontKey,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(widget.radius),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x38000000),
                              blurRadius: 24,
                              offset: Offset(0, 12),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(widget.radius),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              const ColoredBox(color: kReelBlack),
                              if (widget.frontImage.isEmpty ||
                                  isLivePoster(widget.frontImage))
                                WordPosterArt(
                                  word: isLivePoster(widget.frontImage)
                                      ? livePosterWord(widget.frontImage)
                                      : widget.word,
                                )
                              else
                                StoreNetImage(
                                  url: widget.frontImage,
                                  fit: BoxFit.cover,
                                ),
                            ],
                          ),
                        ),
                      );
            return Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0014)
                ..rotateY(angle)
                ..scaleByDouble(lift, lift, 1.0, 1.0),
              child: SizedBox(
                height: widget.height,
                width: widget.width,
                child: face,
              ),
            );
          },
        ),
      ),
    );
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
    this.meaning = false,
    this.cutout = false,
    this.country,
    this.showFlagStripe = true,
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
        child: Stack(
          children: [
            // Full-height top-to-bottom country-flag stripe flush on the LEFT edge
            if (showFlagStripe)
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                child: IgnorePointer(
                  child: CountryFlagVerticalStripe(
                    key: ValueKey('card-flag-stripe-${word.toLowerCase()}'),
                    country: resolvedCountry,
                    width: 9,
                  ),
                ),
              ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                showFlagStripe ? 18 : 12,
                12,
                12,
                12,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Flippable real word photo (taps flip to white bold-black word card)
                  Stack(
                    children: [
                      NormalStoreFlipArt(
                        word: word,
                        frontImage: resolvedFront,
                        meaning: meaning,
                        cutout: false,
                        height: 124,
                        radius: 16,
                        fontSize: 22,
                        frontKey: ValueKey('grid-flip-front-${word.toLowerCase()}'),
                        backKey: ValueKey('grid-flip-back-${word.toLowerCase()}'),
                      ),
                      Positioned(
                        top: 6,
                        right: 6,
                        child: Container(
                          width: 30,
                          height: 30,
                          decoration: const BoxDecoration(
                            color: Color(0x7A000000),
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: AnimatedWishlistHeartSvg(
                              wished: wished,
                              onTap: onToggleWish,
                              size: 15,
                              activeColor: const Color(0xFFFF6B6B),
                              inactiveColor: kReelWhite,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // Title + subtitle on the left, Animated Category SVG on the RIGHT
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
                            const SizedBox(height: 2),
                            Text(
                              '$subtitle · $priceLabel',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xCCFFFFFF),
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                                height: 1.2,
                              ),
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
                  // Translucent pill action bar with custom Buy/Cart SVG action
                  Container(
                    height: 38,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      color: const Color(0x2EFFFFFF),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      children: [
                        AnimatedTapBounce(
                          onTap: onSecondaryAction ?? onOpen,
                          child: Container(
                            width: 30,
                            height: 30,
                            decoration: const BoxDecoration(
                              color: Color(0x28FFFFFF),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(secondaryIcon, size: 16, color: kReelWhite),
                          ),
                        ),
                        Expanded(
                          child: Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 4),
                                child: Text(
                                  centerLabel ??
                                      (owned
                                          ? 'Owned'
                                          : inCart
                                              ? 'In cart'
                                              : priceLabel),
                                  maxLines: 1,
                                  style: const TextStyle(
                                    color: kReelWhite,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        AnimatedTapBounce(
                          onTap: onPrimaryAction,
                          child: Container(
                            width: 30,
                            height: 30,
                            decoration: const BoxDecoration(
                              color: kReelWhite,
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: owned
                                  ? const Icon(Icons.play_arrow_rounded,
                                      size: 18, color: kReelBlack)
                                  : NormalSvgIcon(
                                      svg: svgCartBag(kReelBlack, checked: inCart),
                                      size: 16,
                                    ),
                            ),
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

// ── Deep forest green notched ticket summary card with Checkout celebration ──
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
                    final burstProgress = _celebrating
                        ? ((t - 0.22) / 0.78).clamp(0.0, 1.0)
                        : 0.0;
                    final pillW =
                        constraints.maxWidth - (constraints.maxWidth - 52) * morph;

                    return SizedBox(
                      height: 52,
                      child: Stack(
                        alignment: Alignment.center,
                        clipBehavior: Clip.none,
                        children: [
                          if (burstProgress > 0 && burstProgress < 1)
                            Positioned.fill(
                              child: IgnorePointer(
                                child: CustomPaint(
                                  painter: CheckoutSparkleBurstPainter(
                                    progress: burstProgress,
                                  ),
                                ),
                              ),
                            ),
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
