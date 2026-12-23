/// Sotto Dark Store — pure #000000 pitch-black canvas with iOS 26 Liquid Glass
/// cards, unaltered NowssB Store bag-with-headphones mark, and platform-neutral
/// "Buy now" / "Open" buttons (App Store / Play Store compliant).
library;

import 'package:flutter/material.dart';

import '../../data/app_haptics.dart';
import '../../data/entitlements.dart';
import '../../data/store_catalog.dart';
import '../../data/store_prices.dart';
import '../../shell/nav_shell.dart' show NavClearance;
import '../fashion_v2/home_trending_v2.dart' show t2PriceLabel;
import '../store/cart_pages.dart';
import '../store/product_detail.dart' show openAtelierWord;
import 'sotto_kit.dart';

class SottoStore extends StatelessWidget {
  const SottoStore({super.key});

  @override
  Widget build(BuildContext context) {
    final navClear = NavClearance.of(context);
    final items = wordStoreEntries();

    return ColoredBox(
      key: const ValueKey('sotto-store'),
      color: kSottoBg,
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            20,
            14,
            20,
            (navClear > 0 ? navClear : 104) + 20,
          ),
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'NowssB Store',
                    style: TextStyle(
                      color: kSottoWhite,
                      fontSize: 28,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.6,
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    AppHaptics.selection();
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => const CartPage()),
                    );
                  },
                  child: LiquidGlassSurface(
                    radius: 999,
                    blur: 24,
                    tint: const Color(0x8814161D),
                    child: const SizedBox(
                      width: 42,
                      height: 42,
                      child: Icon(
                        Icons.shopping_bag_outlined,
                        color: kSottoWhite,
                        size: 20,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            LiquidGlassSurface(
              radius: 28,
              blur: 28,
              topLeftRim: const Color(0x88FFD08A),
              bottomRightRim: const Color(0x5575A8FF),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF1A225A),
                  Color(0xFF42315E),
                  Color(0xFF8C5328),
                ],
              ),
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Image.asset(
                      'assets/store/nowssb-store-mark.png',
                      width: 74,
                      height: 74,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const SizedBox(
                        width: 74,
                        height: 74,
                        child: Icon(Icons.shopping_bag_outlined,
                            color: Colors.white),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Word Collections',
                          style: TextStyle(
                            color: kSottoWhite,
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Studio audio packs & pronunciation guides',
                          style: TextStyle(
                            color: Color(0xCCFFFFFF),
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            for (final item in items.take(20)) ...[
              _SottoStoreItemCard(item: item),
              const SizedBox(height: 12),
            ],
          ],
        ),
      ),
    );
  }
}

class _SottoStoreItemCard extends StatelessWidget {
  const _SottoStoreItemCard({required this.item});
  final RmWordEntry item;

  void _open(BuildContext context) {
    openAtelierWord(
      context,
      word: item.word,
      root: item.root,
      img: 'assets/store/nowssb-store-mark.png',
      price: StorePrices.instance.priceFor('word:${item.word.toLowerCase()}'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final id = 'word:${item.word.toLowerCase()}';
    final price = t2PriceLabel(id);
    final owned = Entitlements.instance.ownsOrIncluded(id);
    return GestureDetector(
      onTap: () {
        AppHaptics.selection();
        _open(context);
      },
      child: LiquidGlassSurface(
        radius: 24,
        blur: 24,
        elevated: false,
        tint: const Color(0x6613161E),
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.asset(
                'assets/store/nowssb-store-mark.png',
                width: 52,
                height: 52,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.word,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: kSottoWhite,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    price,
                    style: const TextStyle(
                      color: kSottoAmber,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            LiquidGlassSurface(
              radius: 999,
              blur: 18,
              elevated: false,
              tint: owned ? const Color(0x28FFFFFF) : const Color(0x44FF8A3D),
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 9,
              ),
              child: Text(
                owned ? 'Open' : 'Buy now',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
