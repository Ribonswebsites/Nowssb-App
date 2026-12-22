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
/// (Microsoft Fluent UI Color `coin-multiple-48`, MIT).
const kEarnCoinsSvgAsset = 'assets/earn_svgs/coins_fluent.svg';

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

/// High-craft per-tier vector SVG emblem with a subtle luxury diagonal glass sheen.
/// Respects [MediaQuery.disableAnimationsOf].
class AnimatedEarnTierSvg extends StatefulWidget {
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
  State<AnimatedEarnTierSvg> createState() => _AnimatedEarnTierSvgState();
}

class _AnimatedEarnTierSvgState extends State<AnimatedEarnTierSvg>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 5600),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disabled = MediaQuery.disableAnimationsOf(context);
    if (disabled) {
      _ctrl.stop();
      _ctrl.value = 0.0;
    } else if (!_ctrl.isAnimating) {
      _ctrl.repeat();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final radius = widget.borderRadius ?? (widget.size * 0.24);
    final tier = widget.tier;
    final disabled = MediaQuery.disableAnimationsOf(context);

    final icon = Padding(
      padding: EdgeInsets.all(widget.size * 0.14),
      child: SvgPicture.asset(
        tier.emblemAsset,
        key: ValueKey('earn-tier-svg-${tier.index}'),
        fit: BoxFit.contain,
      ),
    );

    return Semantics(
      label: '${tier.title} tier emblem',
      child: Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [tier.bgTop, tier.bgBottom],
          ),
          border: Border.all(
            color: tier.accent.withValues(alpha: 0.34),
            width: 1.1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.28),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(math.max(0, radius - 1)),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Soft radial back-glow matching the tier metal
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(0, -0.2),
                      radius: 0.85,
                      colors: [
                        tier.accent.withValues(alpha: 0.14),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
              icon,
              if (widget.showHalo && !disabled)
                Positioned.fill(
                  child: IgnorePointer(
                    child: AnimatedBuilder(
                      animation: _ctrl,
                      builder: (context, _) => CustomPaint(
                        painter: _SubtleSheenPainter(
                          progress: _ctrl.value,
                          tint: tier.accent,
                        ),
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

/// High-craft NowssB Coins / Earnings vector SVG emblem with a subtle glass sheen.
/// Replaces static bitmap card images on Earnings / Coins rows.
class AnimatedEarnCoinsSvg extends StatefulWidget {
  const AnimatedEarnCoinsSvg({
    super.key,
    this.size = 56,
    this.borderRadius,
  });

  final double size;
  final double? borderRadius;

  @override
  State<AnimatedEarnCoinsSvg> createState() => _AnimatedEarnCoinsSvgState();
}

class _AnimatedEarnCoinsSvgState extends State<AnimatedEarnCoinsSvg>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 5200),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disabled = MediaQuery.disableAnimationsOf(context);
    if (disabled) {
      _ctrl.stop();
      _ctrl.value = 0.0;
    } else if (!_ctrl.isAnimating) {
      _ctrl.repeat();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final radius = widget.borderRadius ?? (widget.size * 0.24);
    const gold = Color(0xFFF5C451);
    final disabled = MediaQuery.disableAnimationsOf(context);

    final icon = Padding(
      padding: EdgeInsets.all(widget.size * 0.14),
      child: SvgPicture.asset(
        kEarnCoinsSvgAsset,
        key: const ValueKey('earn-coins-svg'),
        fit: BoxFit.contain,
      ),
    );

    return Semantics(
      label: 'NowssB Earn coins emblem',
      child: Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF211C12), Color(0xFF0C0C0E)],
          ),
          border: Border.all(
            color: gold.withValues(alpha: 0.36),
            width: 1.1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.28),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(math.max(0, radius - 1)),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(0, -0.2),
                      radius: 0.85,
                      colors: [
                        gold.withValues(alpha: 0.15),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
              icon,
              if (!disabled)
                Positioned.fill(
                  child: IgnorePointer(
                    child: AnimatedBuilder(
                      animation: _ctrl,
                      builder: (context, _) => CustomPaint(
                        painter: _SubtleSheenPainter(
                          progress: _ctrl.value,
                          tint: gold,
                        ),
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

/// Restrained diagonal glass-sheen sweep clipped inside the metallic tile.
/// Sweeps once briefly per cycle and rests quietly between sweeps.
class _SubtleSheenPainter extends CustomPainter {
  const _SubtleSheenPainter({required this.progress, required this.tint});

  final double progress;
  final Color tint;

  @override
  void paint(Canvas canvas, Size size) {
    // Active sweep occupies only the first 28% of the cycle; quiet the rest.
    if (progress > 0.28) return;
    final p = Curves.easeInOut.transform(progress / 0.28);
    final travel = size.width * 2.2;
    final cx = -size.width * 0.6 + travel * p;
    final band = size.width * 0.32;
    final rect = Rect.fromLTWH(cx - band, -size.height * 0.3, band * 2, size.height * 1.6);

    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.rotate(-0.42);
    canvas.translate(-size.width / 2, -size.height / 2);
    final paint = Paint()
      ..shader = LinearGradient(
        colors: [
          Colors.transparent,
          Colors.white.withValues(alpha: 0.14),
          tint.withValues(alpha: 0.10),
          Colors.transparent,
        ],
        stops: const [0.0, 0.45, 0.6, 1.0],
      ).createShader(rect);
    canvas.drawRect(rect, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SubtleSheenPainter old) =>
      old.progress != progress || old.tint != tint;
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
    barrierColor: const Color(0x99000000),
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
    final remaining = nextTier == null
        ? 0
        : math.max(0, nextTier.minWords - wordsSold);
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
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFD4D4D8),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
                child: Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'NOWSSB EARN',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.1,
                              color: Color(0xFF71717A),
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Rank & Promotion Progress',
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3,
                              color: Color(0xFF111114),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      key: const ValueKey('earn-tier-progress-close'),
                      tooltip: 'Close',
                      onPressed: () {
                        AppHaptics.selection();
                        Navigator.of(context).maybePop();
                      },
                      icon: const Icon(Icons.close_rounded, color: Color(0xFF111114)),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // ── Current Position Hero ────────────────────────
                      Container(
                        key: const ValueKey('earn-tier-progress-hero'),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFF111114),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: current.accent.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                AnimatedEarnTierSvg(
                                  tier: current,
                                  size: 64,
                                  borderRadius: 16,
                                ),
                                const SizedBox(width: 14),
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
                                          color: current.accent.withValues(alpha: 0.16),
                                          borderRadius: BorderRadius.circular(999),
                                        ),
                                        child: Text(
                                          'Tier ${current.rankNumber} of ${kEarnTierSpecs.length} · ${current.metalLabel}',
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w700,
                                            color: current.accent,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Row(
                                        children: [
                                          Flexible(
                                            child: Text(
                                              current.title,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 19,
                                                fontWeight: FontWeight.w800,
                                                color: Colors.white,
                                                height: 1.15,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          EarnVerificationBadgeSvg(
                                            tier: current,
                                            size: 20,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        current.perkSummary,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Color(0xFFB4B6BE),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _HeroStatChip(
                                  label: 'Words sold',
                                  value: '$wordsSold',
                                ),
                                _HeroStatChip(
                                  label: 'Paid referrals',
                                  value: '$paidReferrals',
                                ),
                                _HeroStatChip(
                                  label: 'Coins',
                                  value: '$coins',
                                ),
                                if (lifetimeCents > 0)
                                  _HeroStatChip(
                                    label: 'Lifetime',
                                    value: FxBook.instance.formatCents(lifetimeCents),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // ── Next Promotion Progress Card ─────────────────
                      Container(
                        key: const ValueKey('earn-tier-progress-bar-card'),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF6F7F8),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: const Color(0xFFE6E7EC)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    nextTier == null
                                        ? 'Top tier reached'
                                        : 'Next promotion: ${nextTier.title}',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF111114),
                                    ),
                                  ),
                                ),
                                Text(
                                  '$pct%',
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF111114),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                value: progress,
                                minHeight: 8,
                                backgroundColor: const Color(0xFFE2E4E9),
                                valueColor: const AlwaysStoppedAnimation<Color>(
                                  Color(0xFF111114),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              nextTier == null
                                  ? 'Top tier reached — verified ${current.title} (${_fmtNum(current.ratePct)}% commission).'
                                  : '$remaining more words sold to unlock ${nextTier.title} (${_fmtNum(nextTier.ratePct)}% commission). Promotion happens automatically at ${nextTier.minWords} words.',
                              style: const TextStyle(
                                fontSize: 12.5,
                                height: 1.35,
                                color: Color(0xFF52525B),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // ── Full 6-Tier Promotion Ladder ─────────────────
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 2),
                        child: Text(
                          'All 6 Promotion Tiers',
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF111114),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      for (var i = 0; i < kEarnTierSpecs.length; i++)
                        _LadderTierRow(
                          tier: kEarnTierSpecs[i],
                          isCurrent: i == currentIndex,
                          isUnlocked: i < currentIndex,
                          isNext: i == currentIndex + 1,
                        ),

                      if (showOpenEarnButton) ...[
                        const SizedBox(height: 14),
                        SizedBox(
                          height: 48,
                          child: ElevatedButton(
                            key: const ValueKey('earn-tier-progress-open-earn'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF111114),
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed: () {
                              AppHaptics.selection();
                              Navigator.of(context).pop();
                              Programmes.open(context, Programme.earn);
                            },
                            child: const Text(
                              'Open NowssB Earn',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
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

class _HeroStatChip extends StatelessWidget {
  const _HeroStatChip({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label: ',
            style: const TextStyle(
              fontSize: 11.5,
              color: Color(0xFFA1A1AA),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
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
    final bg = isCurrent ? const Color(0xFF111114) : const Color(0xFFF6F7F8);
    final fg = isCurrent ? Colors.white : const Color(0xFF111114);
    final sub = isCurrent ? const Color(0xFFD4D4D8) : const Color(0xFF52525B);

    final String statusText;
    final Color statusBg;
    final Color statusFg;
    if (isCurrent) {
      statusText = 'Current';
      statusBg = tier.accent;
      statusFg = const Color(0xFF111114);
    } else if (isUnlocked) {
      statusText = 'Unlocked';
      statusBg = const Color(0xFF111114);
      statusFg = Colors.white;
    } else if (isNext) {
      statusText = 'Next';
      statusBg = const Color(0xFFE4E4E7);
      statusFg = const Color(0xFF111114);
    } else {
      statusText = 'Locked';
      statusBg = const Color(0xFFEAECEF);
      statusFg = const Color(0xFF71717A);
    }

    return Container(
      key: ValueKey('earn-ladder-tier-${tier.index}'),
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isCurrent
              ? tier.accent.withValues(alpha: 0.5)
              : const Color(0xFFE6E7EC),
        ),
      ),
      child: Row(
        children: [
          AnimatedEarnTierSvg(
            tier: tier,
            size: 44,
            borderRadius: 12,
            showHalo: isCurrent,
          ),
          const SizedBox(width: 11),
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
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: fg,
                        ),
                      ),
                    ),
                    const SizedBox(width: 5),
                    EarnVerificationBadgeSvg(tier: tier, size: 16),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  tier.promotionSummary,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11.5, color: sub),
                ),
                const SizedBox(height: 1),
                Text(
                  tier.perkSummary,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: isCurrent ? tier.accent : const Color(0xFF3F3F46),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: statusBg,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              statusText,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: statusFg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
