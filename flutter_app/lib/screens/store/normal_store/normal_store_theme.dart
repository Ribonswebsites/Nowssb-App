/// Shared palette, typography, scope, bottom nav, flippable card, grid card,
/// and notched ticket summary for Normal-home Store screens — matching the
/// Instagram reel DhK882ltxsf dot-to-dot with zero background video.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../data/app_haptics.dart';
import '../../../data/cart_bag.dart';
import '../../../data/settings.dart';
import '../../../shell/nav_shell.dart';
import '../../../widgets/faint_film.dart';
import '../../../widgets/routine_deck.dart' show StoreWordTextCard;
import '../../store.dart';
import '../cart_pages.dart';
import '../store_cards.dart' show StoreNetImage;

// ── Exact reel palette ──────────────────────────────────────────────────────
const kReelGreen = Color(0xFF17402D);
const kReelTerracotta = Color(0xFFA84C21);
const kReelCanvas = Color(0xFFF4F4F2);
const kReelWhite = Color(0xFFFFFFFF);
const kReelBlack = Color(0xFF111111);
const kReelMuted = Color(0xFF6E6E6E);
const kReelSoftPill = Color(0xFFF0F0EE);
const kReelWarmCream = Color(0xFFF3C3A3);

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

/// Floating white pill bottom navigation bar matching the reel's bottom bar
/// (white capsule with soft drop shadow, solid black active pill with white
/// icon & label, muted dark-grey inactive icons).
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
                    color: Color(0x1C000000),
                    blurRadius: 24,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                children: [
                  _NavPill(
                    key: const ValueKey('normal-nav-store'),
                    icon: Icons.home_rounded,
                    label: 'Store',
                    selected: active == NormalStoreTab.store,
                    onTap: () => _go(context, NormalStoreTab.store),
                  ),
                  _NavPill(
                    key: const ValueKey('normal-nav-words'),
                    icon: Icons.inventory_2_outlined,
                    label: 'Words',
                    selected: active == NormalStoreTab.words,
                    onTap: () => _go(context, NormalStoreTab.words),
                  ),
                  _NavPill(
                    key: const ValueKey('normal-nav-meanings'),
                    icon: Icons.auto_stories_outlined,
                    label: 'Meanings',
                    selected: active == NormalStoreTab.meanings,
                    onTap: () => _go(context, NormalStoreTab.meanings),
                  ),
                  _NavPill(
                    key: const ValueKey('normal-nav-wishlist'),
                    icon: Icons.favorite_border_rounded,
                    label: 'Saved',
                    badge: wishCount,
                    selected: active == NormalStoreTab.wishlist,
                    onTap: () => _go(context, NormalStoreTab.wishlist),
                  ),
                  _NavPill(
                    key: const ValueKey('normal-nav-cart'),
                    icon: Icons.shopping_bag_outlined,
                    label: 'Cart',
                    badge: cartCount,
                    selected: active == NormalStoreTab.cart,
                    onTap: () => _go(context, NormalStoreTab.cart),
                  ),
                ],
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
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badge = 0,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          height: double.infinity,
          decoration: BoxDecoration(
            color: selected ? kReelBlack : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(
                    icon,
                    size: 20,
                    color: selected ? kReelWhite : kReelBlack,
                  ),
                  if (badge > 0)
                    Positioned(
                      right: -8,
                      top: -4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 4, vertical: 1),
                        decoration: BoxDecoration(
                          color: selected ? kReelTerracotta : kReelGreen,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '$badge',
                          style: const TextStyle(
                            color: kReelWhite,
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            height: 1.1,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    color: selected ? kReelWhite : kReelMuted,
                    fontSize: 10.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    height: 1.05,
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

// ── Flippable word artwork card ─────────────────────────────────────────────
/// Front: common word image (frontImage).
/// Tap flips smoothly (3D rotateY) to a pure white card with bold black word.
class NormalStoreFlipArt extends StatefulWidget {
  const NormalStoreFlipArt({
    super.key,
    required this.word,
    required this.frontImage,
    this.meaning = false,
    this.height = 180,
    this.width,
    this.radius = 20,
    this.fontSize = 30,
    this.frontKey,
    this.backKey,
  });

  final String word;
  final String frontImage;
  final bool meaning;
  final double height;
  final double? width;
  final double radius;
  final double fontSize;
  final Key? frontKey;
  final Key? backKey;

  @override
  State<NormalStoreFlipArt> createState() => _NormalStoreFlipArtState();
}

class _NormalStoreFlipArtState extends State<NormalStoreFlipArt>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );
  bool _back = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _toggle() {
    AppHaptics.selection();
    setState(() => _back = !_back);
    if (_back) {
      _c.forward();
    } else {
      _c.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: _back
          ? '${widget.word}, word card. Tap to see picture'
          : '${widget.word} picture. Tap to flip',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _toggle,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final t = Curves.easeInOutCubic.transform(_c.value);
            final angle = t * math.pi;
            final showBack = t >= 0.5;
            final face = showBack
                ? Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()..rotateY(math.pi),
                    child: KeyedSubtree(
                      key: widget.backKey ?? const ValueKey('word-flip-back'),
                      child: StoreWordTextCard(
                        word: widget.word,
                        subtitle: widget.meaning ? 'Meaning' : null,
                        height: widget.height,
                        radius: widget.radius,
                        fontSize: widget.fontSize,
                      ),
                    ),
                  )
                : KeyedSubtree(
                    key: widget.frontKey ?? const ValueKey('word-flip-front'),
                    child: Container(
                      height: widget.height,
                      width: widget.width ?? double.infinity,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(widget.radius),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x30000000),
                            blurRadius: 18,
                            offset: Offset(0, 8),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(widget.radius),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            const ColoredBox(color: kReelBlack),
                            StoreNetImage(
                              url: widget.frontImage,
                              fit: BoxFit.cover,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
            return Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0012)
                ..rotateY(angle),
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
  final VoidCallback onOpen;
  final VoidCallback onToggleWish;
  final VoidCallback onPrimaryAction;
  final VoidCallback? onSecondaryAction;
  final IconData secondaryIcon;
  final String? centerLabel;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onOpen,
      child: Container(
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(24),
          boxShadow: const [
            BoxShadow(
              color: Color(0x14000000),
              blurRadius: 14,
              offset: Offset(0, 6),
            ),
          ],
        ),
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Artwork with floating wishlist heart in top-right
            Stack(
              children: [
                NormalStoreFlipArt(
                  word: word,
                  frontImage: frontImage,
                  meaning: meaning,
                  height: 128,
                  radius: 16,
                  fontSize: 22,
                  frontKey: ValueKey('grid-flip-front-${word.toLowerCase()}'),
                  backKey: ValueKey('grid-flip-back-${word.toLowerCase()}'),
                ),
                Positioned(
                  top: 6,
                  right: 6,
                  child: GestureDetector(
                    onTap: onToggleWish,
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: const BoxDecoration(
                        color: Color(0x66000000),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        wished
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        size: 16,
                        color: wished ? const Color(0xFFFF6B6B) : kReelWhite,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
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
                fontSize: 12,
                fontWeight: FontWeight.w500,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 10),
            // Translucent pill stepper bar matching the reel's - 1 + pill
            Container(
              height: 38,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                color: const Color(0x33FFFFFF),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                children: [
                  GestureDetector(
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
                  GestureDetector(
                    onTap: onPrimaryAction,
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: const BoxDecoration(
                        color: kReelWhite,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        owned
                            ? Icons.play_arrow_rounded
                            : inCart
                                ? Icons.check_rounded
                                : Icons.add_rounded,
                        size: 18,
                        color: kReelBlack,
                      ),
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

// ── Deep forest green notched ticket summary card (matching Frame 3 bottom) ─
class NormalStoreNotchedTicket extends StatelessWidget {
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

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('normal-store-ticket'),
      decoration: BoxDecoration(
        color: kReelGreen,
        borderRadius: BorderRadius.circular(26),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1C000000),
            blurRadius: 20,
            offset: Offset(0, 8),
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
                        title,
                        style: const TextStyle(
                          color: kReelWhite,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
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
                if (strikePrice != null) ...[
                  Text(
                    strikePrice!,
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
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      priceLabel,
                      style: reelDisplay(size: 40, color: kReelWhite),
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
                  child: CustomPaint(
                    painter: _DashedLinePainter(color: const Color(0x55FFFFFF)),
                    size: const Size(double.infinity, 1),
                  ),
                ),
                Positioned(
                  left: -10,
                  child: Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: notchColor,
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
                      color: notchColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // White full-width pill CTA
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: GestureDetector(
              onTap: busy ? null : onCta,
              child: Container(
                height: 52,
                decoration: BoxDecoration(
                  color: kReelWhite,
                  borderRadius: BorderRadius.circular(999),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (busy)
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: kReelBlack,
                        ),
                      )
                    else
                      Icon(ctaIcon, size: 19, color: kReelBlack),
                    const SizedBox(width: 8),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          ctaLabel,
                          maxLines: 1,
                          style: const TextStyle(
                            color: kReelBlack,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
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
    final p = Paint()
      ..color = color
      ..strokeWidth = 1.2;
    const dash = 5.0;
    const gap = 5.0;
    double x = 0;
    while (x < size.width) {
      canvas.drawLine(Offset(x, 0), Offset(math.min(x + dash, size.width), 0), p);
      x += dash + gap;
    }
  }

  @override
  bool shouldRepaint(_DashedLinePainter old) => old.color != color;
}

/// Top circular back button used across Normal-home Store screens.
class NormalStoreCircleButton extends StatelessWidget {
  const NormalStoreCircleButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.dark = false,
    this.iconColor,
    this.semanticLabel,
  });

  final IconData icon;
  final VoidCallback onTap;
  final bool dark;
  final Color? iconColor;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: dark ? const Color(0x33FFFFFF) : kReelWhite,
            shape: BoxShape.circle,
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
          child: Icon(
            icon,
            size: 20,
            color: iconColor ?? (dark ? kReelWhite : kReelBlack),
          ),
        ),
      ),
    );
  }
}
