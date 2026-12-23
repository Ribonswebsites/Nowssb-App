/// Normal #2 — Ultra Simple detail pages, laid out like the middle phone on
/// slide 4: a deep navy sheet with rounded top corners under a thin light
/// strip, title + round heart, a big rounded picture with translucent stat
/// pills, a name / price row, three dark info tiles, and a white pill +
/// dark pill button pair at the bottom.
library;

import 'package:flutter/material.dart';

import '../../data/cart_bag.dart';
import '../../data/entitlements.dart';
import '../../data/models.dart';
import '../../data/word_posters.dart';
import '../../widgets/content_lock.dart' show ensureWordOpen;
import '../practice_player.dart';
import '../poster/poster_kit.dart' show inr;
import '../store/cart_pages.dart';
import 'ultra_kit.dart';

void _push(BuildContext context, Widget page) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

/// The dark sheet frame.
class UltraDetailFrame extends StatelessWidget {
  const UltraDetailFrame({
    super.key,
    required this.title,
    required this.children,
    this.trailing,
    this.bottom,
  });

  final String title;
  final List<Widget> children;
  final Widget? trailing;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return Scaffold(
      backgroundColor: const Color(0xFFF1F1F4),
      body: Column(
        children: [
          SizedBox(height: top + 10),
          Expanded(
            child: Container(
              decoration: const BoxDecoration(
                color: U.dark,
                borderRadius: BorderRadius.vertical(top: Radius.circular(34)),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0x55FFFFFF),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 8, 16, 6),
                    child: Row(
                      children: [
                        URoundIcon(
                          icon: Icons.arrow_back_rounded,
                          dark: true,
                          tooltip: 'Back',
                          onTap: () => Navigator.of(context).maybePop(),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: uText(19, FontWeight.w700, color: Colors.white)),
                        ),
                        if (trailing != null) trailing!,
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                      children: children,
                    ),
                  ),
                  if (bottom != null)
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                          16, 8, 16, 14 + MediaQuery.paddingOf(context).bottom),
                      child: bottom!,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DarkTile extends StatelessWidget {
  const _DarkTile({required this.icon, required this.value, required this.label});
  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        height: 96,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        decoration: BoxDecoration(
          color: U.darkTile,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: U.darkTileLine),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20, color: Colors.white),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(value,
                  maxLines: 1,
                  textAlign: TextAlign.center,
                  style: uText(13.5, FontWeight.w700, color: Colors.white)),
            ),
            Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: uText(11.5, FontWeight.w500, color: U.darkMuted)),
          ],
        ),
      ),
    );
  }
}

class _DarkSection extends StatelessWidget {
  const _DarkSection({required this.title, required this.body});
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: U.darkTile,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: U.darkTileLine),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: uText(12, FontWeight.w700, color: U.darkMuted, spacing: 0.6)),
          const SizedBox(height: 6),
          Text(body, style: uText(14.5, FontWeight.w500, color: Colors.white, height: 1.45)),
        ],
      ),
    );
  }
}

Widget _picture(String src, String? word, List<(IconData, String)> stats) {
  return AspectRatio(
    aspectRatio: 1,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: Stack(
        fit: StackFit.expand,
        children: [
          UImage(src, word: word),
          if (stats.isNotEmpty)
            Positioned(
              left: 12,
              right: 12,
              bottom: 12,
              child: Row(
                children: [
                  for (var i = 0; i < stats.length; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Flexible(child: UStatPill(icon: stats[i].$1, text: stats[i].$2)),
                  ],
                ],
              ),
            ),
        ],
      ),
    ),
  );
}

// ───────────────────────────── Word detail ─────────────────────────────

class UltraWordDetail extends StatelessWidget {
  const UltraWordDetail({super.key, required this.word, required this.open});
  final Word word;
  final bool open;

  @override
  Widget build(BuildContext context) {
    final w = word;
    void practise() async {
      if (!open) {
        final ok = await ensureWordOpen(context, w);
        if (!ok || !context.mounted) return;
      }
      _push(context, PracticePlayerScreen(words: [w], title: w.word));
    }

    final facts = <(String, String)>[
      if (open && w.meaning.isNotEmpty) ('Meaning', w.meaning),
      if (w.benefit.isNotEmpty) ('What it does', w.benefit),
      if (w.organ.isNotEmpty) ('Where it works', w.organ),
      if (w.mouthPos.isNotEmpty) ('Your mouth', w.mouthPos),
      if (w.resonance.isNotEmpty) ('Where you feel it', w.resonance),
      if (w.mistake.isNotEmpty) ('The common mistake', w.mistake),
      if (w.tip.isNotEmpty) ('A tip', w.tip),
      if (w.notes.isNotEmpty) ('Notes', w.notes),
    ];

    return UltraDetailFrame(
      key: const ValueKey('ultra-word-detail'),
      title: w.deva.isNotEmpty ? '${w.word} · ${w.deva}' : w.word,
      trailing: URoundIcon(
        icon: Icons.library_music_outlined,
        dark: true,
        tooltip: 'Practise',
        onTap: practise,
      ),
      bottom: Row(
        children: [
          Expanded(
            flex: 11,
            child: UWhitePillButton(
              label: open ? 'Practise' : 'Unlock this word',
              icon: open ? Icons.play_arrow_rounded : Icons.lock_open_rounded,
              onTap: practise,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 9,
            child: UDarkPillButton(
              label: 'See all words',
              onTap: () => Navigator.of(context).maybePop(),
            ),
          ),
        ],
      ),
      children: [
        _picture(wordPosterPath(w.word), w.word, [
          (Icons.graphic_eq_rounded, '3 stages'),
          if (w.origin.isNotEmpty) (Icons.public_rounded, w.origin),
          if (!open) (Icons.lock_outline_rounded, 'Locked'),
        ]),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(w.word,
                      style: uText(18, FontWeight.w700, color: Colors.white)),
                  if (w.phonetic.isNotEmpty)
                    Text(w.phonetic,
                        style: uText(13, FontWeight.w500, color: U.darkMuted)),
                ],
              ),
            ),
            if (w.deva.isNotEmpty)
              Text(w.deva,
                  style: uText(20, FontWeight.w700, color: Colors.white)),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            _DarkTile(
              icon: Icons.graphic_eq_rounded,
              value: w.stages.isNotEmpty ? '${w.stages.length}' : '3',
              label: 'stages',
            ),
            const SizedBox(width: 10),
            _DarkTile(
              icon: Icons.public_rounded,
              value: w.origin.isNotEmpty ? w.origin : 'Natural',
              label: 'origin',
            ),
            const SizedBox(width: 10),
            _DarkTile(
              icon: open ? Icons.lock_open_rounded : Icons.lock_outline_rounded,
              value: open ? 'Open' : 'Locked',
              label: 'access',
            ),
          ],
        ),
        if (!open)
          const _DarkSection(
            title: 'LOCKED',
            body:
                'Recordings, video and meaning open when you own the word or have a plan.',
          ),
        if (w.description.isNotEmpty)
          _DarkSection(title: 'ABOUT THIS WORD', body: w.description),
        for (final f in facts) _DarkSection(title: f.$1.toUpperCase(), body: f.$2),
      ],
    );
  }
}

// ───────────────────── Store product detail (word / meaning / ebook) ─────────

class UltraProductDetail extends StatelessWidget {
  const UltraProductDetail({
    super.key,
    required this.kind,
    required this.title,
    required this.root,
    required this.picture,
    required this.about,
    required this.highlights,
    required this.open,
    required this.price,
    required this.itemId,
    required this.item,
    required this.onAddToCart,
    required this.onBuy,
    required this.onOpenOwned,
  });

  final String kind;
  final String title;
  final String root;
  final String picture;
  final String about;
  final List<String> highlights;
  final bool open;
  final num price;
  final String itemId;
  final BagItem Function() item;
  final VoidCallback onAddToCart;
  final VoidCallback onBuy;
  final VoidCallback onOpenOwned;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([CartBag.instance, Entitlements.instance]),
      builder: (context, _) {
        final inCart = CartBag.instance.inCart(itemId);
        final wished = CartBag.instance.inWish(itemId);
        final priceText = price <= 0 ? 'Free' : (open ? 'Owned' : inr(price));
        return UltraDetailFrame(
          key: const ValueKey('ultra-product-detail'),
          title: title,
          trailing: URoundIcon(
            icon: wished ? Icons.favorite_rounded : Icons.favorite_border_rounded,
            dark: true,
            tooltip: wished ? 'Remove from wishlist' : 'Add to wishlist',
            onTap: () {
              if (wished) {
                CartBag.instance.removeWishlist(itemId);
              } else {
                CartBag.instance.addWishlist(item());
              }
            },
          ),
          bottom: Row(
            children: [
              Expanded(
                flex: 11,
                child: UWhitePillButton(
                  label: open ? 'Open' : 'Buy now',
                  onTap: open ? onOpenOwned : onBuy,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 9,
                child: UDarkPillButton(
                  label: open ? 'See all' : (inCart ? 'In Cart' : 'Add to Cart'),
                  onTap: open
                      ? () => Navigator.of(context).maybePop()
                      : inCart
                          ? () => _push(context, const CartPage())
                          : onAddToCart,
                ),
              ),
            ],
          ),
          children: [
            _picture(picture, title, [
              (Icons.sell_outlined, priceText),
              (Icons.graphic_eq_rounded, '3 stages'),
            ]),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: uText(18, FontWeight.w700, color: Colors.white)),
                      Text(root.isNotEmpty ? root : kind,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: uText(13, FontWeight.w500, color: U.darkMuted)),
                    ],
                  ),
                ),
                Text(priceText,
                    style: uText(18, FontWeight.w700, color: Colors.white)),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                _DarkTile(icon: Icons.graphic_eq_rounded, value: '3', label: 'stages'),
                const SizedBox(width: 10),
                _DarkTile(
                    icon: Icons.all_inclusive_rounded,
                    value: 'Forever',
                    label: 'yours to keep'),
                const SizedBox(width: 10),
                _DarkTile(
                  icon: open ? Icons.lock_open_rounded : Icons.lock_outline_rounded,
                  value: open ? 'Owned' : 'Available',
                  label: 'access',
                ),
              ],
            ),
            if (about.trim().isNotEmpty) _DarkSection(title: 'ABOUT', body: about.trim()),
            for (final h in highlights)
              if (h.trim().isNotEmpty) _DarkSection(title: kind.toUpperCase(), body: h.trim()),
          ],
        );
      },
    );
  }
}
