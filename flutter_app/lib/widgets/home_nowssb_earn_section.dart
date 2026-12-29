import 'package:flutter/material.dart';

import '../data/settings.dart';
import '../features/earn/earnings_screen.dart';
import '../features/economy/economy_api.dart';
import '../features/economy/money.dart';
import '../screens/ultra/ultra_kit.dart' show U, uText;
import '../theme/grove.dart';
import 'fast_contact_glass.dart';
import 'nwsb_icon.dart' show NwsbIcon, NwsbMarks;
import '../features/earn/earn_v2_subpages.dart' show EarnDotMatrixText;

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
      final cardH = cardW * 1.22 + (scale - 1) * 90;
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

  static const _bubbleTints = <String, List<Color>>{
    'Cash': [Color(0xFF2F6BFF), Color(0xFF1E2A4A), Color(0xFF3E7BFA)],
    'Coins': [Color(0xFFE0A23A), Color(0xFF4A3516), Color(0xFFF2C46B)],
    'Your team': [Color(0xFF8B5CF6), Color(0xFF2C2150), Color(0xFFB79CFF)],
    'Words sold': [Color(0xFF14B8A6), Color(0xFF123B38), Color(0xFF5EEAD4)],
  };

  @override
  Widget build(BuildContext context) {
    final tints = _bubbleTints[data.title] ??
        const [Color(0xFF3A3D45), Color(0xFF1C1D22), Color(0xFF5A5E68)];
    // Split a currency symbol off the value so the digits can use the
    // reference's dotted digital type.
    final m = RegExp(r'^([^0-9]*)([0-9][0-9.,]*)(.*)$').firstMatch(data.value);
    final prefix = m?.group(1) ?? '';
    final digits = m?.group(2) ?? data.value;
    final suffix = m?.group(3) ?? '';
    final dotted = m != null && RegExp(r'^[0-9.]+$').hasMatch(digits);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => openNowssbEarnPage(context),
      child: FastContactGlass(
        radius: 32,
        rim: 6,
        padding: const EdgeInsets.fromLTRB(14, 13, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(
                      data.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: uText(14.5, FontWeight.w500,
                          color: Colors.white, spacing: -0.1),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                const FastContactPill(label: 'Open'),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (prefix.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(right: 3),
                    child: Text(prefix.trim(),
                        style: uText(15, FontWeight.w400,
                            color: const Color(0xB3FFFFFF))),
                  ),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: dotted
                        ? EarnDotMatrixText(
                            digits,
                            dotRadius: 1.7,
                            spacing: 4.6,
                            charGap: 6,
                            color: const Color(0xF2FFFFFF),
                          )
                        : Text(digits,
                            style: uText(24, FontWeight.w300,
                                color: Colors.white)),
                  ),
                ),
                if (suffix.trim().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(left: 3),
                    child: Text(suffix.trim(),
                        style: uText(13, FontWeight.w400,
                            color: const Color(0xB3FFFFFF))),
                  ),
              ],
            ),
            const Spacer(),
            SizedBox(
              height: 40,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: 0,
                    bottom: 4,
                    child: FastContactBubble(
                      size: 26,
                      tint: tints[1],
                      child: const SizedBox.shrink(),
                    ),
                  ),
                  Positioned(
                    left: 16,
                    bottom: 0,
                    child: FastContactBubble(
                      size: 38,
                      tint: tints[0],
                      glow: tints[2],
                      child: NwsbIcon(data.icon,
                          size: 17, color: Colors.white, strokeWidth: 1.6),
                    ),
                  ),
                  Positioned(
                    left: 46,
                    bottom: 7,
                    child: FastContactBubble(
                      size: 22,
                      tint: tints[2],
                      child: const SizedBox.shrink(),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 5),
            Text(
              data.line,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: uText(11, FontWeight.w400,
                  color: const Color(0xA6FFFFFF), height: 1.3),
            ),
          ],
        ),
      ),
    );
  }
}
