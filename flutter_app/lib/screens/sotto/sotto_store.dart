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
import '../../widgets/liquid_glass_store_word_box.dart';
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
                  child: const LiquidGlassSurface(
                    radius: 999,
                    blur: 24,
                    tint: Color(0x8814161D),
                    child: SizedBox(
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
            LiquidGlassStoreStage(
              padding: const EdgeInsets.fromLTRB(12, 16, 12, 18),
              borderRadius: 30,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final cols = constraints.maxWidth >= 900
                      ? 4
                      : constraints.maxWidth >= 580
                          ? 3
                          : 2;
                  final shown = items.take(20).toList();
                  return GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: shown.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: cols,
                      mainAxisSpacing: 14,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.65,
                    ),
                    itemBuilder: (_, i) => _SottoStoreItemCard(
                      item: shown[i],
                      variantIndex: i,
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SottoStoreItemCard extends StatelessWidget {
  const _SottoStoreItemCard({required this.item, this.variantIndex = 0});
  final RmWordEntry item;
  final int variantIndex;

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
    return LiquidGlassStoreWordBox(
      word: item.word,
      root: item.root,
      subtitle: owned ? '3 stages · Owned' : '3 stages · $price',
      variantIndex: variantIndex,
      owned: owned,
      onTap: () => _open(context),
      onActionTap: () => _open(context),
    );
  }
}
