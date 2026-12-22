/// Designer-crafted vector SVG emblems, per-tier verification badges, and
/// interactive Tier Progress sheet for NowssB Earn & Profile.
///
/// Assets are bundled under `assets/earn_svgs/` from open-source icon libraries:
/// - Microsoft Fluent UI Color & Fluent Emoji (MIT)
/// - Google Noto Color Emoji & Material Symbols (Apache 2.0)
/// - Lucide (ISC), Phosphor (MIT), Solar (CC BY 4.0), MingCute (Apache 2.0)
///
/// Palette: crisp obsidian black / monochrome with subtle metallic tier accents
/// (Slate -> Bronze -> Silver -> Gold -> Ice Diamond -> Platinum Diamond).
/// Zero purple/plum/lavender UI colors; zero background video; zero orbital rings.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../data/app_haptics.dart';
import '../features/economy/economy_api.dart';
import '../features/economy/money.dart';
import '../features/programs/program_router.dart';

/// Bundled designer SVG asset for NowssB Coins / Earnings
/// (Lucide `coins`, ISC — minimal white line).
const kEarnCoinsSvgAsset = 'assets/earn_svgs/coins_minimal.svg';

/// Metadata + unique bundled vector SVG assets for each of the 6 NowssB Earn tiers.
class EarnTierSpec {
  const EarnTierSpec({
    required this.index,
    required this.title,
    required this.shortCode,
    required this.minWords,
    required this.ratePct,
    required this.teamL1Pct,
    required this.teamL2Pct,
    required this.metalLabel,
    required this.bgTop,
    required this.bgBottom,
    required this.accent,
    required this.accentSoft,
    required this.badgeFill,
    required this.badgeCheck,
    required this.emblemAsset,
    required this.verificationBadgeAsset,
  });

  final int index; // 0..5
  final String title;
  final String shortCode;
  final int minWords;
  final num ratePct;
  final num teamL1Pct;
  final num teamL2Pct;
  final String metalLabel;
  final Color bgTop;
  final Color bgBottom;
  final Color accent;
  final Color accentSoft;
  final Color badgeFill;
  final Color badgeCheck;
  final String emblemAsset;
  final String verificationBadgeAsset;

  int get rankNumber => index + 1;

  String get promotionSummary => minWords == 0
      ? 'Starting tier · 0+ words sold'
      : 'Promoted at $minWords words sold';

  String get perkSummary {
    final r = _fmtNum(ratePct);
    if (teamL1Pct > 0) {
      final l1 = _fmtNum(teamL1Pct);
      final l2 = _fmtNum(teamL2Pct);
      return teamL2Pct > 0
          ? '$r% of Net · Team L1 $l1% · L2 $l2%'
          : '$r% of Net · Team L1 $l1%';
    }
    return '$r% of Net on verified sales';
  }
}

String _fmtNum(num v) => v == v.roundToDouble() ? '${v.round()}' : '$v';

/// The 6 canonical NowssB Earn promotion tiers (matching earn.ranks).
const kEarnTierSpecs = <EarnTierSpec>[
  // 1. Assistant Officer — Fluent Shield Checkmark + Lucide Badge Check (Slate)
  EarnTierSpec(
    index: 0,
    title: 'Assistant Officer',
    shortCode: 'AO',
    minWords: 0,
    ratePct: 15,
    teamL1Pct: 0,
    teamL2Pct: 0,
    metalLabel: 'Obsidian',
    bgTop: Color(0xFF1A1C22),
    bgBottom: Color(0xFF0C0D10),
    accent: Color(0xFF94A3B8),
    accentSoft: Color(0xFF64748B),
    badgeFill: Color(0xFF64748B),
    badgeCheck: Color(0xFFFFFFFF),
    emblemAsset: 'assets/earn_svgs/tier_1_assistant_officer.svg',
    verificationBadgeAsset: 'assets/earn_svgs/badge_1_assistant_officer.svg',
  ),

  // 2. Officer — Fluent Ribbon Star Medal + Phosphor Seal Check (Bronze)
  EarnTierSpec(
    index: 1,
    title: 'Officer',
    shortCode: 'O',
    minWords: 100,
    ratePct: 22,
    teamL1Pct: 3,
    teamL2Pct: 0,
    metalLabel: 'Bronze',
    bgTop: Color(0xFF211810),
    bgBottom: Color(0xFF0E0B08),
    accent: Color(0xFFD99B5E),
    accentSoft: Color(0xFF9C6635),
    badgeFill: Color(0xFFC98544),
    badgeCheck: Color(0xFFFFF4E6),
    emblemAsset: 'assets/earn_svgs/tier_2_officer.svg',
    verificationBadgeAsset: 'assets/earn_svgs/badge_2_officer.svg',
  ),

  // 3. Executive Officer I — Noto Gold Trophy + Material Verified (Silver)
  EarnTierSpec(
    index: 2,
    title: 'Executive Officer I',
    shortCode: 'EO1',
    minWords: 500,
    ratePct: 28,
    teamL1Pct: 4,
    teamL2Pct: 1.5,
    metalLabel: 'Silver',
    bgTop: Color(0xFF1F2228),
    bgBottom: Color(0xFF0E1014),
    accent: Color(0xFFD6DCE6),
    accentSoft: Color(0xFF8C96A6),
    badgeFill: Color(0xFF9BA5B5),
    badgeCheck: Color(0xFFFFFFFF),
    emblemAsset: 'assets/earn_svgs/tier_3_executive_officer_1.svg',
    verificationBadgeAsset: 'assets/earn_svgs/badge_3_executive_officer_1.svg',
  ),

  // 4. Executive Officer II — Noto Royal Crown + Fluent Starburst Check (Gold)
  EarnTierSpec(
    index: 3,
    title: 'Executive Officer II',
    shortCode: 'EO2',
    minWords: 1000,
    ratePct: 34,
    teamL1Pct: 5,
    teamL2Pct: 2,
    metalLabel: 'Gold',
    bgTop: Color(0xFF241D0F),
    bgBottom: Color(0xFF0E0B06),
    accent: Color(0xFFF5C451),
    accentSoft: Color(0xFFB88924),
    badgeFill: Color(0xFFE5AE2E),
    badgeCheck: Color(0xFF111111),
    emblemAsset: 'assets/earn_svgs/tier_4_executive_officer_2.svg',
    verificationBadgeAsset: 'assets/earn_svgs/badge_4_executive_officer_2.svg',
  ),

  // 5. Diamond I — Fluent Faceted Sapphire-Ice Diamond + Solar Verified (Ice Blue)
  EarnTierSpec(
    index: 4,
    title: 'Diamond I',
    shortCode: 'D1',
    minWords: 2000,
    ratePct: 40,
    teamL1Pct: 6,
    teamL2Pct: 2.5,
    metalLabel: 'Ice Diamond',
    bgTop: Color(0xFF111D29),
    bgBottom: Color(0xFF090E14),
    accent: Color(0xFF56CCF2),
    accentSoft: Color(0xFF2D9CDB),
    badgeFill: Color(0xFF38BDF8),
    badgeCheck: Color(0xFF08141E),
    emblemAsset: 'assets/earn_svgs/tier_5_diamond_1.svg',
    verificationBadgeAsset: 'assets/earn_svgs/badge_5_diamond_1.svg',
  ),

  // 6. Diamond II — Noto Radiant Platinum Diamond + MingCute Diamond Seal (Platinum)
  EarnTierSpec(
    index: 5,
    title: 'Diamond II',
    shortCode: 'D2',
    minWords: 3000,
    ratePct: 45,
    teamL1Pct: 7,
    teamL2Pct: 3,
    metalLabel: 'Platinum Diamond',
    bgTop: Color(0xFF18222B),
    bgBottom: Color(0xFF0A0D12),
    accent: Color(0xFFE2F1FF),
    accentSoft: Color(0xFF93C5FD),
    badgeFill: Color(0xFFBAE6FD),
    badgeCheck: Color(0xFF0A0E14),
    emblemAsset: 'assets/earn_svgs/tier_6_diamond_2.svg',
    verificationBadgeAsset: 'assets/earn_svgs/badge_6_diamond_2.svg',
  ),
];

/// Resolves a tier name or [wordsSold] count to its canonical 0..5 index.
int earnTierIndexFor({String? title, int? wordsSold}) {
  if (title != null && title.trim().isNotEmpty) {
    final norm = title.trim().toLowerCase();
    for (final spec in kEarnTierSpecs) {
      if (spec.title.toLowerCase() == norm ||
          spec.shortCode.toLowerCase() == norm) {
        return spec.index;
      }
    }
    if (norm.contains('diamond ii') || norm.contains('diamond 2')) return 5;
    if (norm.contains('diamond')) return 4;
    if (norm.contains('executive officer ii') || norm.contains('eo2')) return 3;
    if (norm.contains('executive')) return 2;
    if (norm == 'officer') return 1;
    if (norm.contains('assistant')) return 0;
  }
  if (wordsSold != null && wordsSold >= 0) {
    var best = 0;
    for (final spec in kEarnTierSpecs) {
      if (wordsSold >= spec.minWords) best = spec.index;
    }
    return best;
  }
  return 0;
}

/// Resolves a tier name, explicit [index], or [wordsSold] count to its [EarnTierSpec].
EarnTierSpec earnTierSpecFor({String? title, int? wordsSold, int? index}) {
  if (index != null) {
    return kEarnTierSpecs[index.clamp(0, kEarnTierSpecs.length - 1)];
  }
  return kEarnTierSpecs[earnTierIndexFor(title: title, wordsSold: wordsSold)];
}


const _kSurface = Color(0xFF0A0A0A);
const _kHair = Color(0x24FFFFFF); // rgba(255,255,255,0.14)
const _kMuted = Color(0xFF8E8E93);

/// Minimal rounded-square icon box (My routine style): #0A0A0A, hairline
/// border, crisp white line SVG centred. No animation, no gradients.
class _MinimalIconBox extends StatelessWidget {
  const _MinimalIconBox({
    required this.asset,
    required this.size,
    this.borderRadius,
    this.boxKey,
  });

  final String asset;
  final double size;
  final double? borderRadius;
  final Key? boxKey;

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? math.min(12.0, size * 0.28);
    return Container(
      key: boxKey,
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: _kSurface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: _kHair, width: 1),
      ),
      alignment: Alignment.center,
      child: SizedBox(
        width: size * 0.46,
        height: size * 0.46,
        child: SvgPicture.asset(asset, fit: BoxFit.contain),
      ),
    );
  }
}

/// Minimal white line tier emblem (Lucide/Tabler) in a #0A0A0A box with a
/// tiny restrained tier-coloured micro-dot baked into the SVG.
class AnimatedEarnTierSvg extends StatelessWidget {
  const AnimatedEarnTierSvg({
    super.key,
    required this.tier,
    this.size = 56,
    this.borderRadius,
    this.showHalo = true,
  });

  final EarnTierSpec tier;
  final double size;
  final double? borderRadius;
  final bool showHalo;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${tier.title} emblem',
      child: _MinimalIconBox(
        boxKey: ValueKey('earn-tier-svg-${tier.index}'),
        asset: tier.emblemAsset,
        size: size,
        borderRadius: borderRadius,
      ),
    );
  }
}

/// Minimal white line coins (Lucide coins) with a tiny warm-gold dot.
class AnimatedEarnCoinsSvg extends StatelessWidget {
  const AnimatedEarnCoinsSvg({
    super.key,
    this.size = 56,
    this.borderRadius,
  });

  final double size;
  final double? borderRadius;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'NowssB Coins',
      child: _MinimalIconBox(
        boxKey: const ValueKey('earn-coins-svg'),
        asset: kEarnCoinsSvgAsset,
        size: size,
        borderRadius: borderRadius,
      ),
    );
  }
}

/// Unique designer verification seal SVG for each of the 6 NowssB Earn tiers.
class EarnVerificationBadgeSvg extends StatelessWidget {
  const EarnVerificationBadgeSvg({
    super.key,
    required this.tier,
    this.size = 18,
  });

  final EarnTierSpec tier;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${tier.title} verified badge',
      child: SizedBox(
        width: size,
        height: size,
        child: SvgPicture.asset(
          tier.verificationBadgeAsset,
          key: ValueKey('earn-verify-badge-${tier.index}'),
          fit: BoxFit.contain,
          colorFilter: ColorFilter.mode(tier.badgeFill, BlendMode.srcIn),
        ),
      ),
    );
  }
}

/// Interactive Tier Progress Popup showing current position, promotion progress
/// bar, exact promotion milestone, and the full 6-tier promotion ladder.
///
/// Dismisses cleanly on outside tap, swipe down, close X button, or back.
Future<void> showEarnTierProgressSheet(
  BuildContext context, {
  int? wordsSold,
  int? paidReferrals,
  int? coins,
  String? currentTierTitle,
  bool showOpenEarnButton = true,
}) {
  AppHaptics.selection();
  final mirror = EconomyMirror.instance;
  final words = wordsSold ?? mirror.wordsSold;
  final refs = paidReferrals ?? mirror.paidReferrals;
  final coinCount = coins ?? mirror.coins;
  final tierIndex = earnTierIndexFor(
    title: currentTierTitle,
    wordsSold: words,
  );
  // If wordsSold puts the user higher than the string title (e.g. 'Member'),
  // prefer the higher of the two so progress is always accurate.
  final byWords = earnTierIndexFor(wordsSold: words);
  final resolvedIndex = math.max(tierIndex, byWords);

  return showModalBottomSheet<void>(
    context: context,
    isDismissible: true,
    enableDrag: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0xB3000000),
    builder: (ctx) => _EarnTierProgressSheet(
      currentIndex: resolvedIndex,
      wordsSold: words,
      paidReferrals: refs,
      coins: coinCount,
      lifetimeCents: mirror.lifetimeCents,
      showOpenEarnButton: showOpenEarnButton,
    ),
  );
}

class _EarnTierProgressSheet extends StatelessWidget {
  const _EarnTierProgressSheet({
    required this.currentIndex,
    required this.wordsSold,
    required this.paidReferrals,
    required this.coins,
    required this.lifetimeCents,
    required this.showOpenEarnButton,
  });

  final int currentIndex;
  final int wordsSold;
  final int paidReferrals;
  final int coins;
  final int lifetimeCents;
  final bool showOpenEarnButton;

  @override
  Widget build(BuildContext context) {
    final current = kEarnTierSpecs[currentIndex];
    final hasNext = currentIndex < kEarnTierSpecs.length - 1;
    final nextTier = hasNext ? kEarnTierSpecs[currentIndex + 1] : null;
    final remaining =
        nextTier == null ? 0 : math.max(0, nextTier.minWords - wordsSold);
    final span = nextTier == null
        ? 1
        : math.max(1, nextTier.minWords - current.minWords);
    final progress = nextTier == null
        ? 1.0
        : ((wordsSold - current.minWords) / span).clamp(0.0, 1.0).toDouble();
    final pct = (progress * 100).round();
    final maxH = MediaQuery.sizeOf(context).height * 0.88;

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxH, maxWidth: 560),
        child: Container(
          key: const ValueKey('earn-tier-progress-sheet'),
          decoration: const BoxDecoration(
            color: Colors.black,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(top: BorderSide(color: _kHair)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0x33FFFFFF),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 6),
                child: Row(
                  children: [
                    Semantics(
                      button: true,
                      label: 'Close',
                      child: GestureDetector(
                        key: const ValueKey('earn-tier-progress-close'),
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          AppHaptics.selection();
                          Navigator.of(context).maybePop();
                        },
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.close_rounded,
                              size: 20, color: Colors.black),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Text(
                        'Rank & Promotion Progress',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(18, 10, 18, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _MinimalCard(
                        key: const ValueKey('earn-tier-progress-hero'),
                        padding: const EdgeInsets.fromLTRB(20, 20, 16, 20),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          current.title,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 22,
                                            height: 1.15,
                                            fontWeight: FontWeight.w600,
                                            letterSpacing: -0.4,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      EarnVerificationBadgeSvg(
                                          tier: current, size: 18),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Tier ${current.rankNumber} of ${kEarnTierSpecs.length} · ${current.perkSummary}',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        color: _kMuted, fontSize: 12.5),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            AnimatedEarnTierSvg(tier: current, size: 52),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      _MinimalCard(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 14),
                        child: Row(
                          children: [
                            _StatCell(label: 'Words sold', value: '$wordsSold'),
                            const _VDivider(),
                            _StatCell(
                                label: 'Referrals', value: '$paidReferrals'),
                            const _VDivider(),
                            _StatCell(label: 'Coins', value: '$coins'),
                            if (lifetimeCents > 0) ...[
                              const _VDivider(),
                              _StatCell(
                                  label: 'Lifetime',
                                  value: FxBook.instance
                                      .formatCents(lifetimeCents)),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      _MinimalCard(
                        key: const ValueKey('earn-tier-progress-bar-card'),
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    nextTier == null
                                        ? 'Top tier reached'
                                        : 'Next promotion: ${nextTier.title}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Text(
                                  '$pct%',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                value: progress,
                                minHeight: 3,
                                backgroundColor: const Color(0x1FFFFFFF),
                                valueColor: AlwaysStoppedAnimation<Color>(
                                    (nextTier ?? current).accent),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              nextTier == null
                                  ? 'Top tier reached — verified ${current.title} (${_fmtNum(current.ratePct)}% commission).'
                                  : '$remaining more words sold to unlock ${nextTier.title} (${_fmtNum(nextTier.ratePct)}% commission). Promotion happens automatically at ${nextTier.minWords} words.',
                              style: const TextStyle(
                                fontSize: 12.5,
                                height: 1.4,
                                color: _kMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 26),
                      const Padding(
                        padding: EdgeInsets.only(left: 4, bottom: 12),
                        child: Text(
                          'All 6 Promotion Tiers',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.3,
                          ),
                        ),
                      ),
                      for (final t in kEarnTierSpecs) ...[
                        _LadderTierRow(
                          tier: t,
                          isCurrent: t.index == currentIndex,
                          isUnlocked: t.index < currentIndex,
                          isNext: t.index == currentIndex + 1,
                        ),
                        const SizedBox(height: 10),
                      ],
                      if (showOpenEarnButton) ...[
                        const SizedBox(height: 8),
                        Center(
                          child: GestureDetector(
                            key: const ValueKey('earn-tier-progress-open-earn'),
                            onTap: () {
                              AppHaptics.selection();
                              Navigator.of(context).pop();
                              Programmes.open(context, Programme.earn);
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 22, vertical: 13),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: const Text(
                                'Open NowssB Earn',
                                style: TextStyle(
                                  color: Colors.black,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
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

class _MinimalCard extends StatelessWidget {
  const _MinimalCard({super.key, required this.child, required this.padding});
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: const Color(0xFF050505),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _kHair),
      ),
      child: child,
    );
  }
}

class _VDivider extends StatelessWidget {
  const _VDivider();
  @override
  Widget build(BuildContext context) =>
      Container(width: 1, height: 30, color: _kHair);
}

class _StatCell extends StatelessWidget {
  const _StatCell({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: _kMuted, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _LadderTierRow extends StatelessWidget {
  const _LadderTierRow({
    required this.tier,
    required this.isCurrent,
    required this.isUnlocked,
    required this.isNext,
  });

  final EarnTierSpec tier;
  final bool isCurrent;
  final bool isUnlocked;
  final bool isNext;

  @override
  Widget build(BuildContext context) {
    final String statusText = isCurrent
        ? 'Current'
        : isUnlocked
            ? 'Unlocked'
            : isNext
                ? 'Next'
                : 'Locked';
    return Container(
      key: ValueKey('earn-ladder-tier-${tier.index}'),
      padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
      decoration: BoxDecoration(
        color: const Color(0xFF050505),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isCurrent ? const Color(0x59FFFFFF) : _kHair,
        ),
      ),
      child: Row(
        children: [
          AnimatedEarnTierSvg(tier: tier, size: 42),
          Container(
            width: 1,
            height: 34,
            margin: const EdgeInsets.symmetric(horizontal: 14),
            color: _kHair,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        tier.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    EarnVerificationBadgeSvg(tier: tier, size: 15),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  '${tier.promotionSummary} · ${tier.perkSummary}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: _kMuted, fontSize: 12, height: 1.3),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
            decoration: BoxDecoration(
              color: isCurrent ? Colors.white : null,
              borderRadius: BorderRadius.circular(999),
              border: isCurrent ? null : Border.all(color: _kHair),
            ),
            child: Text(
              statusText,
              style: TextStyle(
                color: isCurrent
                    ? Colors.black
                    : (isUnlocked ? Colors.white : _kMuted),
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
