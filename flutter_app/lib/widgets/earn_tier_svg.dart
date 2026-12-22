/// Animated SVG emblems, per-tier verification badges, and interactive
/// Tier Progress sheet for NowssB Earn & Profile.
///
/// Palette: crisp obsidian black / monochrome with subtle metallic tier accents
/// (Graphite -> Bronze -> Silver -> Gold -> Platinum -> Royal Diamond).
/// Zero purple/plum/lavender UI colors; zero background video.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../data/app_haptics.dart';
import '../features/economy/economy_api.dart';
import '../features/economy/money.dart';
import '../features/programs/program_router.dart';

/// Metadata + unique vector SVG assets for each of the 6 NowssB Earn tiers.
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
    required this.emblemSvg,
    required this.verificationBadgeSvg,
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
  final String emblemSvg;
  final String verificationBadgeSvg;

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
  // 1. Assistant Officer — Obsidian / Graphite Hex Crest + Circle Seal
  EarnTierSpec(
    index: 0,
    title: 'Assistant Officer',
    shortCode: 'AO',
    minWords: 0,
    ratePct: 15,
    teamL1Pct: 0,
    teamL2Pct: 0,
    metalLabel: 'Obsidian',
    bgTop: Color(0xFF1A1B1F),
    bgBottom: Color(0xFF0C0C0F),
    accent: Color(0xFFD4D8E0),
    accentSoft: Color(0xFF7D8492),
    badgeFill: Color(0xFF2B2E36),
    badgeCheck: Color(0xFFFFFFFF),
    emblemSvg: '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64" fill="none">
  <defs>
    <linearGradient id="ao_metal" x1="12" y1="8" x2="52" y2="56" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#F2F4F8"/>
      <stop offset="50%" stop-color="#B8C0CC"/>
      <stop offset="100%" stop-color="#6B7280"/>
    </linearGradient>
    <linearGradient id="ao_inner" x1="20" y1="16" x2="44" y2="48" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#272A32"/>
      <stop offset="100%" stop-color="#111216"/>
    </linearGradient>
  </defs>
  <polygon points="32,7 53,19 53,45 32,57 11,45 11,19" fill="url(#ao_inner)" stroke="url(#ao_metal)" stroke-width="2.4" stroke-linejoin="round"/>
  <polygon points="32,13 47,22 47,42 32,51 17,42 17,22" fill="none" stroke="#FFFFFF" stroke-opacity="0.16" stroke-width="1.2"/>
  <path d="M22 36L32 25L42 36" stroke="url(#ao_metal)" stroke-width="3.6" stroke-linecap="round" stroke-linejoin="round"/>
  <circle cx="32" cy="40" r="2.6" fill="#E5E7EB"/>
</svg>
''',
    verificationBadgeSvg: '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none">
  <circle cx="12" cy="12" r="10" fill="#23262E" stroke="#C8CDD6" stroke-width="1.6"/>
  <path d="M8.2 12.2L10.8 14.8L16 9.4" stroke="#FFFFFF" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"/>
</svg>
''',
  ),

  // 2. Officer — Warm Bronze Double-Chevron Shield + Scalloped Seal
  EarnTierSpec(
    index: 1,
    title: 'Officer',
    shortCode: 'O',
    minWords: 100,
    ratePct: 22,
    teamL1Pct: 3,
    teamL2Pct: 0,
    metalLabel: 'Bronze',
    bgTop: Color(0xFF21170F),
    bgBottom: Color(0xFF0E0A07),
    accent: Color(0xFFE0A46A),
    accentSoft: Color(0xFF9C6635),
    badgeFill: Color(0xFF8C5A2B),
    badgeCheck: Color(0xFFFFF4E6),
    emblemSvg: '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64" fill="none">
  <defs>
    <linearGradient id="of_metal" x1="12" y1="8" x2="52" y2="56" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#F6CFA3"/>
      <stop offset="48%" stop-color="#D18E52"/>
      <stop offset="100%" stop-color="#7B4820"/>
    </linearGradient>
    <linearGradient id="of_inner" x1="18" y1="12" x2="46" y2="54" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#2D1E12"/>
      <stop offset="100%" stop-color="#140D08"/>
    </linearGradient>
  </defs>
  <path d="M32 7L51 14V31C51 43.5 42.6 52.8 32 57C21.4 52.8 13 43.5 13 31V14L32 7Z" fill="url(#of_inner)" stroke="url(#of_metal)" stroke-width="2.4" stroke-linejoin="round"/>
  <path d="M22 31L32 21L42 31" stroke="url(#of_metal)" stroke-width="3.2" stroke-linecap="round" stroke-linejoin="round"/>
  <path d="M22 40L32 30L42 40" stroke="url(#of_metal)" stroke-width="3.2" stroke-linecap="round" stroke-linejoin="round"/>
  <circle cx="32" cy="15" r="2.2" fill="#F6CFA3"/>
</svg>
''',
    verificationBadgeSvg: '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none">
  <path d="M12 2L14.8 4.1L18.3 4.3L19.6 7.5L22 10.1L20.8 13.4L21.3 16.9L18.2 18.6L16.3 21.5L12.8 20.9L9.5 22L7.1 19.4L3.8 18.3L3.9 14.8L2 11.8L4.1 9L4.5 5.5L7.8 4.4L10.3 2L12 2Z" fill="#8C5A2B" stroke="#F3C998" stroke-width="1.3" stroke-linejoin="round"/>
  <path d="M8.3 12.2L10.8 14.7L15.9 9.5" stroke="#FFF7ED" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"/>
</svg>
''',
  ),

  // 3. Executive Officer I — Brushed Silver Star-Shield + Octagonal Rosette Seal
  EarnTierSpec(
    index: 2,
    title: 'Executive Officer I',
    shortCode: 'EO I',
    minWords: 500,
    ratePct: 30,
    teamL1Pct: 5,
    teamL2Pct: 1.5,
    metalLabel: 'Silver',
    bgTop: Color(0xFF1A2029),
    bgBottom: Color(0xFF0C0F14),
    accent: Color(0xFFE2E8F0),
    accentSoft: Color(0xFF94A3B8),
    badgeFill: Color(0xFF475569),
    badgeCheck: Color(0xFFFFFFFF),
    emblemSvg: '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64" fill="none">
  <defs>
    <linearGradient id="eo1_metal" x1="10" y1="8" x2="54" y2="56" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#FFFFFF"/>
      <stop offset="45%" stop-color="#CBD5E1"/>
      <stop offset="100%" stop-color="#64748B"/>
    </linearGradient>
    <linearGradient id="eo1_inner" x1="16" y1="10" x2="48" y2="54" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#27313F"/>
      <stop offset="100%" stop-color="#0F141B"/>
    </linearGradient>
  </defs>
  <polygon points="32,6 49,13 56,30 49,48 32,58 15,48 8,30 15,13" fill="url(#eo1_inner)" stroke="url(#eo1_metal)" stroke-width="2.4" stroke-linejoin="round"/>
  <polygon points="32,16 36.2,26.2 47,27.2 38.8,34.3 41.3,45 32,39.2 22.7,45 25.2,34.3 17,27.2 27.8,26.2" fill="url(#eo1_metal)"/>
  <circle cx="32" cy="32" r="4" fill="#0F141B"/>
</svg>
''',
    verificationBadgeSvg: '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none">
  <polygon points="12,2 18.8,4.8 22,12 18.8,19.2 12,22 5.2,19.2 2,12 5.2,4.8" fill="#475569" stroke="#E2E8F0" stroke-width="1.5" stroke-linejoin="round"/>
  <path d="M8.1 12.1L10.7 14.8L16.1 9.3" stroke="#FFFFFF" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"/>
</svg>
''',
  ),

  // 4. Executive Officer II — Sovereign Gold Laurel Crest + 12-Point Sunburst Seal
  EarnTierSpec(
    index: 3,
    title: 'Executive Officer II',
    shortCode: 'EO II',
    minWords: 1000,
    ratePct: 38,
    teamL1Pct: 5,
    teamL2Pct: 1.5,
    metalLabel: 'Gold',
    bgTop: Color(0xFF241C0C),
    bgBottom: Color(0xFF100C05),
    accent: Color(0xFFF6C756),
    accentSoft: Color(0xFFB8860B),
    badgeFill: Color(0xFFB8860B),
    badgeCheck: Color(0xFF141008),
    emblemSvg: '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64" fill="none">
  <defs>
    <linearGradient id="eo2_gold" x1="10" y1="8" x2="54" y2="56" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#FFF2B2"/>
      <stop offset="45%" stop-color="#F5C451"/>
      <stop offset="100%" stop-color="#9A6B10"/>
    </linearGradient>
    <linearGradient id="eo2_inner" x1="18" y1="12" x2="46" y2="54" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#33260F"/>
      <stop offset="100%" stop-color="#140F06"/>
    </linearGradient>
  </defs>
  <circle cx="32" cy="32" r="24" fill="url(#eo2_inner)" stroke="url(#eo2_gold)" stroke-width="2.5"/>
  <path d="M17 38C15 29 19 21 25 17" stroke="url(#eo2_gold)" stroke-width="2.2" stroke-linecap="round"/>
  <path d="M47 38C49 29 45 21 39 17" stroke="url(#eo2_gold)" stroke-width="2.2" stroke-linecap="round"/>
  <path d="M23 27L32 19L41 27" stroke="url(#eo2_gold)" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"/>
  <path d="M23 35L32 27L41 35" stroke="url(#eo2_gold)" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"/>
  <path d="M23 43L32 35L41 43" stroke="url(#eo2_gold)" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"/>
</svg>
''',
    verificationBadgeSvg: '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none">
  <polygon points="12,1.8 14.5,4.4 18,3.6 18.8,7.1 22.2,8.6 20.6,12 22.2,15.4 18.8,16.9 18,20.4 14.5,19.6 12,22.2 9.5,19.6 6,20.4 5.2,16.9 1.8,15.4 3.4,12 1.8,8.6 5.2,7.1 6,3.6 9.5,4.4" fill="#EAB308" stroke="#FEF08A" stroke-width="1.2" stroke-linejoin="round"/>
  <path d="M8.1 12.2L10.8 14.9L16.1 9.3" stroke="#181205" stroke-width="2.3" stroke-linecap="round" stroke-linejoin="round"/>
</svg>
''',
  ),

  // 5. Diamond I — Platinum Ice Faceted Gem + Diamond-Cut Verification Seal
  EarnTierSpec(
    index: 4,
    title: 'Diamond I',
    shortCode: 'D I',
    minWords: 2000,
    ratePct: 45,
    teamL1Pct: 7,
    teamL2Pct: 3,
    metalLabel: 'Platinum',
    bgTop: Color(0xFF101C26),
    bgBottom: Color(0xFF080D13),
    accent: Color(0xFFBAE6FD),
    accentSoft: Color(0xFF38BDF8),
    badgeFill: Color(0xFF0284C7),
    badgeCheck: Color(0xFFFFFFFF),
    emblemSvg: '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64" fill="none">
  <defs>
    <linearGradient id="d1_gem" x1="12" y1="10" x2="52" y2="54" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#F0F9FF"/>
      <stop offset="45%" stop-color="#7DD3FC"/>
      <stop offset="100%" stop-color="#0369A1"/>
    </linearGradient>
    <linearGradient id="d1_facet" x1="20" y1="14" x2="44" y2="50" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#E0F2FE" stop-opacity="0.9"/>
      <stop offset="100%" stop-color="#0C4A6E" stop-opacity="0.85"/>
    </linearGradient>
  </defs>
  <polygon points="20,13 44,13 55,26 32,54 9,26" fill="url(#d1_facet)" stroke="url(#d1_gem)" stroke-width="2.4" stroke-linejoin="round"/>
  <polyline points="9,26 55,26" stroke="#E0F2FE" stroke-width="1.6"/>
  <polyline points="20,13 25,26 32,54 39,26 44,13" stroke="#BAE6FD" stroke-width="1.5" stroke-linejoin="round"/>
  <polygon points="25,26 32,16 39,26" fill="#FFFFFF" fill-opacity="0.35"/>
</svg>
''',
    verificationBadgeSvg: '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none">
  <polygon points="12,1.8 22.2,12 12,22.2 1.8,12" fill="#0284C7" stroke="#BAE6FD" stroke-width="1.5" stroke-linejoin="round"/>
  <path d="M8.3 12.1L10.9 14.7L16 9.4" stroke="#FFFFFF" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"/>
</svg>
''',
  ),

  // 6. Diamond II — Sovereign Obsidian & Royal Gold-Diamond Crown + Imperial Seal
  EarnTierSpec(
    index: 5,
    title: 'Diamond II',
    shortCode: 'D II',
    minWords: 3000,
    ratePct: 50,
    teamL1Pct: 7,
    teamL2Pct: 3,
    metalLabel: 'Crown Diamond',
    bgTop: Color(0xFF1F1A10),
    bgBottom: Color(0xFF09090B),
    accent: Color(0xFFFFE58F),
    accentSoft: Color(0xFFEAB308),
    badgeFill: Color(0xFF111114),
    badgeCheck: Color(0xFFFFE58F),
    emblemSvg: '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64" fill="none">
  <defs>
    <linearGradient id="d2_crown" x1="10" y1="8" x2="54" y2="54" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#FFFBEB"/>
      <stop offset="40%" stop-color="#FDE047"/>
      <stop offset="100%" stop-color="#B45309"/>
    </linearGradient>
    <linearGradient id="d2_gem" x1="22" y1="24" x2="42" y2="52" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#FFFFFF"/>
      <stop offset="50%" stop-color="#BAE6FD"/>
      <stop offset="100%" stop-color="#38BDF8"/>
    </linearGradient>
  </defs>
  <path d="M12 29L18 16L27 24L32 11L37 24L46 16L52 29H12Z" fill="url(#d2_crown)" stroke="#FFFBEB" stroke-width="1.4" stroke-linejoin="round"/>
  <rect x="14" y="31" width="36" height="5" rx="2.5" fill="url(#d2_crown)"/>
  <polygon points="22,39 42,39 32,55" fill="url(#d2_gem)" stroke="#FFFBEB" stroke-width="1.4" stroke-linejoin="round"/>
  <circle cx="32" cy="11" r="2.2" fill="#FFFFFF"/>
  <circle cx="18" cy="16" r="1.8" fill="#FFFBEB"/>
  <circle cx="46" cy="16" r="1.8" fill="#FFFBEB"/>
</svg>
''',
    verificationBadgeSvg: '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none">
  <circle cx="12" cy="12" r="10.2" fill="#111114" stroke="#FDE047" stroke-width="1.7"/>
  <circle cx="12" cy="12" r="7.5" fill="none" stroke="#FDE047" stroke-opacity="0.45" stroke-width="1"/>
  <path d="M8.1 12.2L10.8 14.9L16.2 9.2" stroke="#FFE58F" stroke-width="2.3" stroke-linecap="round" stroke-linejoin="round"/>
</svg>
''',
  ),
];

/// Stacked metallic NowssB coins vector emblem (zero raster image).
const kEarnCoinsSvg = '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64" fill="none">
  <defs>
    <linearGradient id="coin_gold" x1="12" y1="10" x2="52" y2="54" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#FFF5C4"/>
      <stop offset="45%" stop-color="#F5C451"/>
      <stop offset="100%" stop-color="#9A6B10"/>
    </linearGradient>
    <linearGradient id="coin_face" x1="18" y1="14" x2="46" y2="48" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#27221A"/>
      <stop offset="100%" stop-color="#111114"/>
    </linearGradient>
  </defs>
  <ellipse cx="32" cy="46" rx="18" ry="6.5" fill="#7A520C"/>
  <ellipse cx="32" cy="42.5" rx="18" ry="6.5" fill="url(#coin_gold)" stroke="#FFF5C4" stroke-width="1"/>
  <ellipse cx="32" cy="34.5" rx="18" ry="6.5" fill="#8C5E0F"/>
  <ellipse cx="32" cy="31" rx="18" ry="6.5" fill="url(#coin_gold)" stroke="#FFF5C4" stroke-width="1"/>
  <circle cx="32" cy="24" r="14.5" fill="url(#coin_face)" stroke="url(#coin_gold)" stroke-width="2.6"/>
  <circle cx="32" cy="24" r="10.2" fill="none" stroke="#F5C451" stroke-opacity="0.45" stroke-width="1.2"/>
  <path d="M27.5 29V19L36.5 29V19" stroke="url(#coin_gold)" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"/>
  <path d="M49 12L50.4 15.6L54 17L50.4 18.4L49 22L47.6 18.4L44 17L47.6 15.6L49 12Z" fill="#FFF5C4"/>
</svg>
''';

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

/// Animated per-tier vector SVG emblem with a subtle orbital halo & metallic pulse.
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
      duration: const Duration(milliseconds: 5200),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disabled = MediaQuery.disableAnimationsOf(context);
    if (disabled) {
      _ctrl.stop();
      _ctrl.value = 0.25;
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
    return Semantics(
      label: '${tier.title} tier emblem',
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, child) {
          final t = _ctrl.value;
          final pulse = 1.0 + 0.03 * math.sin(t * math.pi * 2);
          return Container(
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
                color: tier.accent.withValues(alpha: 0.42),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: tier.accent.withValues(alpha: 0.16),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (widget.showHalo)
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _OrbitalHaloPainter(
                        progress: t,
                        color: tier.accent,
                      ),
                    ),
                  ),
                Transform.scale(
                  scale: pulse,
                  child: child,
                ),
              ],
            ),
          );
        },
        child: Padding(
          padding: EdgeInsets.all(widget.size * 0.11),
          child: SvgPicture.string(
            tier.emblemSvg,
            key: ValueKey('earn-tier-svg-${tier.index}'),
            fit: BoxFit.contain,
          ),
        ),
      ),
    );
  }
}

/// Animated NowssB Coins / Earnings vector SVG emblem with gentle float & glint.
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
      duration: const Duration(milliseconds: 4600),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disabled = MediaQuery.disableAnimationsOf(context);
    if (disabled) {
      _ctrl.stop();
      _ctrl.value = 0.2;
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
    return Semantics(
      label: 'NowssB Earn coins emblem',
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, child) {
          final t = _ctrl.value;
          final bob = math.sin(t * math.pi * 2) * (widget.size * 0.025);
          return Container(
            width: widget.size,
            height: widget.size,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF1F1B12), Color(0xFF0C0C0E)],
              ),
              border: Border.all(
                color: gold.withValues(alpha: 0.45),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: gold.withValues(alpha: 0.16),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _OrbitalHaloPainter(progress: t, color: gold),
                  ),
                ),
                Transform.translate(
                  offset: Offset(0, bob),
                  child: child,
                ),
              ],
            ),
          );
        },
        child: Padding(
          padding: EdgeInsets.all(widget.size * 0.09),
          child: SvgPicture.string(
            kEarnCoinsSvg,
            key: const ValueKey('earn-coins-svg'),
            fit: BoxFit.contain,
          ),
        ),
      ),
    );
  }
}

/// Unique verification seal SVG for each of the 6 NowssB Earn tiers.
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
        child: SvgPicture.string(
          tier.verificationBadgeSvg,
          key: ValueKey('earn-verify-badge-${tier.index}'),
          fit: BoxFit.contain,
        ),
      ),
    );
  }
}

class _OrbitalHaloPainter extends CustomPainter {
  const _OrbitalHaloPainter({required this.progress, required this.color});
  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) * 0.43;
    final start = progress * math.pi * 2;
    final arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round
      ..color = color.withValues(alpha: 0.34);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      start,
      math.pi * 0.55,
      false,
      arcPaint,
    );
    final dotAngle = start + math.pi * 0.55;
    final dot = Offset(
      center.dx + math.cos(dotAngle) * radius,
      center.dy + math.sin(dotAngle) * radius,
    );
    canvas.drawCircle(dot, 1.8, Paint()..color = color.withValues(alpha: 0.85));
  }

  @override
  bool shouldRepaint(_OrbitalHaloPainter old) =>
      old.progress != progress || old.color != color;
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
