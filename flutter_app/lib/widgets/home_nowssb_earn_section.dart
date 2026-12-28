import 'package:flutter/material.dart';

import '../data/settings.dart';
import '../features/earn/earnings_screen.dart';
import '../features/economy/economy_api.dart';
import '../features/economy/money.dart';
import '../screens/ultra/ultra_kit.dart' show U, uText;
import '../theme/grove.dart';
import 'nwsb_icon.dart' show NwsbIcon, NwsbMarks;

/// Opens the same NowssB Earn page as the Home "Earn" shortcut, including
/// the first-open Earn setup prompt (EarningsScreen wraps EarnRegisterGate).
void openNowssbEarnPage(BuildContext context) => Navigator.of(context)
    .push(MaterialPageRoute<void>(builder: (_) => const EarningsScreen()));

/// The Home "NowssB Earn" section, laid out dot-to-dot like the row of
/// feature cards in Ribon's reference (Instagram DbQrRuMjKCW, slide 7):
/// white cards with a hairline grey border and soft corners, a small pale
/// circle holding a thin line SVG in the TOP-LEFT corner, and the title with
/// a short grey description sitting at the bottom left. No orbs.
class HomeNowssbEarnSection extends StatelessWidget {
  const HomeNowssbEarnSection({super.key, this.classic = false});

  /// Classic (Normal #1) home: its own heading style.
  final bool classic;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge(
          [EconomyMirror.instance, Settings.instance, FxBook.instance]),
      builder: (context, _) {
        final grove = !classic && Settings.instance.topPicksSkin;
        final headColor =
            grove ? kGroveCream : (classic ? const Color(0xFF2B2D33) : U.ink);
        final actionColor = grove ? const Color(0xCCEBE5B9) : U.muted;
        return Column(
          key: const ValueKey('home-nowssb-earn-section'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: classic
                  ? const EdgeInsets.fromLTRB(24, 10, 20, 14)
                  : const EdgeInsets.fromLTRB(20, 22, 20, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text('NowssB Earn',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: classic
                            ? const TextStyle(
                                fontSize: 21,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF2B2D33))
                            : uText(18, FontWeight.w700,
                                spacing: -0.2, color: headColor)),
                  ),
                  GestureDetector(
                    key: const ValueKey('home-nowssb-earn-open'),
                    behavior: HitTestBehavior.opaque,
                    onTap: () => openNowssbEarnPage(context),
                    child: Padding(
                      padding:
                          const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                      child: Text('Open',
                          style: classic
                              ? const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF6B6E76))
                              : uText(14, FontWeight.w500, color: actionColor)),
                    ),
                  ),
                ],
              ),
            ),
            _EarnCardRow(grove: grove),
          ],
        );
      },
    );
  }
}

class _EarnCardRow extends StatelessWidget {
  const _EarnCardRow({required this.grove});
  final bool grove;

  @override
  Widget build(BuildContext context) {
    final m = EconomyMirror.instance;
    final signedIn = m.uid != null;
    final cash = FxBook.instance.formatCents(signedIn ? m.cash : 0);
    final coins = signedIn ? m.coins : 0;
    final team = signedIn ? m.teamCount : 0;
    final sold = signedIn ? m.wordsSold : 0;

    final cards = <_EarnCardData>[
      _EarnCardData(
        icon: NwsbMarks.earn,
        title: 'Cash',
        value: cash,
        line: signedIn
            ? 'Available in your NowssB Earn balance.'
            : 'Your NowssB Earn balance shows here.',
      ),
      _EarnCardData(
        icon: NwsbMarks.rewards,
        title: 'Coins',
        value: '$coins',
        line: 'Coins you collect with NowssB.',
      ),
      _EarnCardData(
        icon: NwsbMarks.people,
        title: 'Your team',
        value: '$team',
        line: 'People who joined with your invite.',
      ),
      _EarnCardData(
        icon: NwsbMarks.trending,
        title: 'Words sold',
        value: '$sold',
        line: 'Sales counted on your NowssB Earn.',
      ),
    ];

    return LayoutBuilder(builder: (context, c) {
      // Two cards across with the next one peeking in, like the reference row.
      final cardW = ((c.maxWidth - 40 - 12) / 2).clamp(140.0, 220.0);
      final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6);
      final cardH = cardW * 1.06 + (scale - 1) * 90;
      return SizedBox(
        key: const ValueKey('home-nowssb-earn-card'),
        height: cardH,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          itemCount: cards.length,
          separatorBuilder: (_, __) => const SizedBox(width: 12),
          itemBuilder: (_, i) => SizedBox(
            width: cardW,
            child: _EarnFeatureCard(
              key: ValueKey('home-nowssb-earn-tile-$i'),
              data: cards[i],
              grove: grove,
            ),
          ),
        ),
      );
    });
  }
}

class _EarnCardData {
  const _EarnCardData({
    required this.icon,
    required this.title,
    required this.value,
    required this.line,
  });
  final String icon;
  final String title;
  final String value;
  final String line;
}

class _EarnFeatureCard extends StatelessWidget {
  const _EarnFeatureCard({super.key, required this.data, required this.grove});
  final _EarnCardData data;
  final bool grove;

  @override
  Widget build(BuildContext context) {
    final fill = grove ? kGroveSage : Colors.white;
    final border = grove ? const Color(0x66EBE5B9) : const Color(0xFFE3E3E6);
    final chip = grove ? const Color(0x33EBE5B9) : const Color(0xFFF3F3F4);
    final iconColor = grove ? kGroveCream : const Color(0xFF3A3A40);
    final titleColor = grove ? kGroveCream : const Color(0xFF4A4A50);
    final lineColor = grove ? const Color(0xCCEBE5B9) : const Color(0xFFA3A3A8);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => openNowssbEarnPage(context),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 16, 14, 16),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: border, width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: chip, shape: BoxShape.circle),
              child: Center(
                child: NwsbIcon(data.icon,
                    size: 18, color: iconColor, strokeWidth: 1.5),
              ),
            ),
            const Spacer(),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Flexible(
                  child: Text(data.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: uText(15, FontWeight.w500,
                          color: titleColor, spacing: -0.1)),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(data.value,
                        maxLines: 1,
                        style: uText(15, FontWeight.w600, color: titleColor)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(data.line,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: uText(12, FontWeight.w400, color: lineColor, height: 1.35)),
          ],
        ),
      ),
    );
  }
}
