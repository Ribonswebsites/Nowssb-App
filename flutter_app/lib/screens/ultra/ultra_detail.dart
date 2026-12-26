/// Normal #2 — Ultra Simple detail pages.
///
/// Opening a word goes to the glass shop. The old practice-status page is gone.
/// [UltraDetailFrame] stays for other detail pages.
library;

import 'package:flutter/material.dart';

import '../../data/cart_bag.dart';
import '../../data/models.dart';
import '../practice_player.dart';
import '../store/store_actions.dart';
import 'ultra_buy.dart';
import 'ultra_kit.dart';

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
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: uText(
                              19,
                              FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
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
                        16,
                        8,
                        16,
                        14 + MediaQuery.paddingOf(context).bottom,
                      ),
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

/// The Store bag photo. Every word uses the same image.
String ultraWordPhoto(String word, {String fallback = ''}) {
  return 'assets/store/nowssb-store-mark.png';
}

class UltraWordDetail extends StatelessWidget {
  const UltraWordDetail({super.key, required this.word, required this.open});
  final Word word;
  final bool open;

  @override
  Widget build(BuildContext context) {
    final w = word;
    final about = [
      if (w.deva.isNotEmpty) w.deva,
      if (w.meaning.isNotEmpty) w.meaning,
      if (w.description.isNotEmpty) w.description,
    ].where((s) => s.trim().isNotEmpty).join('\n');
    final item = wordBagItem(
      name: w.word,
      root: w.origin.isNotEmpty ? w.origin : w.deva,
      img: '',
      price: w.price,
    );
    return UltraBuyPage(
      kind: 'Word',
      title: w.word,
      root: w.origin.isNotEmpty ? w.origin : 'Natural origin',
      about: about,
      highlights: const [],
      open: open,
      price: item.price,
      itemId: item.id,
      item: () => item,
      onAddToCart: () => storeAddToCart(context, item),
      onOpenOwned: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => PracticePlayerScreen(words: [w], title: w.word),
          ),
        );
      },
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
  final String about;
  final List<String> highlights;
  final bool open;
  final num price;
  final String itemId;
  final BagItem Function() item;
  final VoidCallback onAddToCart;
  final VoidCallback onOpenOwned;

  /// Still passed by every store caller. This page checks out itself so a
  /// chosen coupon reaches the payment quote.
  final VoidCallback onBuy;

  /// The old hero picture. The shop page uses orbs instead.
  final String picture;

  @override
  Widget build(BuildContext context) {
    // The shop page replaced the picture and the plain buy button.
    // Callers still pass both.
    picture;
    onBuy;
    return UltraBuyPage(
      kind: kind,
      title: title,
      root: root,
      about: about,
      highlights: highlights,
      open: open,
      price: price,
      itemId: itemId,
      item: item,
      onAddToCart: onAddToCart,
      onOpenOwned: onOpenOwned,
    );
  }
}
