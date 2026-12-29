/// NowssB Earn v2 Sub-Pages & Visual Primitives — dot-for-dot recreation of
/// EVERY screen in Instagram carousel DgxiSmYCIRQ (Slides 1, 2, 4, 5, 6, 7):
///  - Slides 1 & 2: EarnScoreDashboardView & EarnSalesDetailPage (green-amber
///    frosted hero with LED dot-matrix numerals, equalizer wave, nested glass
///    cards, white 3D stack referral tile, hot-pink concentric target tile).
///  - Slide 4: EarnPayoutDetailPage (warm backlit amber silhouette hero + dark
///    translucent frosted amber clearing card with white oval 3D capsule).
///  - Slides 5 & 6: EarnTargetsDetailPage (sunset-orange to ice-blue radial
///    hero with dot-matrix numeral & ruler scale + 2x2 3D glossy glass-orb
///    tier cards with neon-lime #DDF51E pills).
///  - Slides 6 & 7: EarnReferralDetailPage (dreamy editorial backdrop + frosted
///    glass referral code/copy/share card + glossy orb perk cards).
library;

import '../../theme/grove.dart';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/earn_wallet.dart';
import '../../data/firebase.dart';
import '../account/payout_details_page.dart';
import '../economy/economy_api.dart';
import '../economy/money.dart';
import 'earn_start.dart' show shareEarnInvite;
import 'earn_team_page.dart';
import 'earnings_screen.dart' show EarnHistory;
import 'ultra_earn_pages.dart' show UltraPayoutAccountPage;

const kEarnCanvas = Color(0xFFECECEC);
const kEarnCard = Color(0xFFF6F6F6);
const kEarnInk = Color(0xFF1D1D1D);
const kEarnMuted = Color(0xFF6B6B6B);
const kEarnLime = Color(0xFFDDF51E);

// ─────────────────────────── LED Dot-Matrix Numerals (Slides 1, 2, 5) ───────────────────────────

/// Crisp 5x7 dot-matrix numeral renderer matching the signature dotted digits
/// in DgxiSmYCIRQ slides 1, 2, and 5 ("70", "103", "43", "25").
class EarnDotMatrixText extends StatelessWidget {
  const EarnDotMatrixText(
    this.text, {
    super.key,
    this.dotRadius = 2.1,
    this.spacing = 6.0,
    this.charGap = 9.0,
    this.color = Colors.white,
  });

  final String text;
  final double dotRadius;
  final double spacing;
  final double charGap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final chars = text.split('');
    final charW = 4 * spacing + dotRadius * 2;
    final totalW = chars.isEmpty
        ? 0.0
        : chars.length * charW + (chars.length - 1) * charGap;
    final totalH = 6 * spacing + dotRadius * 2;
    return Semantics(
      label: text,
      child: CustomPaint(
        size: Size(totalW, totalH),
        painter: _DotMatrixPainter(
          chars: chars,
          dotRadius: dotRadius,
          spacing: spacing,
          charGap: charGap,
          color: color,
        ),
      ),
    );
  }
}

class _DotMatrixPainter extends CustomPainter {
  const _DotMatrixPainter({
    required this.chars,
    required this.dotRadius,
    required this.spacing,
    required this.charGap,
    required this.color,
  });

  final List<String> chars;
  final double dotRadius;
  final double spacing;
  final double charGap;
  final Color color;

  static const _glyphs = <String, List<String>>{
    '0': [
      '01110',
      '10001',
      '10001',
      '10001',
      '10001',
      '10001',
      '01110',
    ],
    '1': [
      '00100',
      '01100',
      '00100',
      '00100',
      '00100',
      '00100',
      '01110',
    ],
    '2': [
      '01110',
      '10001',
      '00001',
      '00110',
      '01000',
      '10000',
      '11111',
    ],
    '3': [
      '01110',
      '10001',
      '00001',
      '00110',
      '00001',
      '10001',
      '01110',
    ],
    '4': [
      '00010',
      '00110',
      '01010',
      '10010',
      '11111',
      '00010',
      '00010',
    ],
    '5': [
      '11111',
      '10000',
      '11110',
      '00001',
      '00001',
      '10001',
      '01110',
    ],
    '6': [
      '01110',
      '10000',
      '11110',
      '10001',
      '10001',
      '10001',
      '01110',
    ],
    '7': [
      '11111',
      '00001',
      '00010',
      '00100',
      '01000',
      '01000',
      '01000',
    ],
    '8': [
      '01110',
      '10001',
      '10001',
      '01110',
      '10001',
      '10001',
      '01110',
    ],
    '9': [
      '01110',
      '10001',
      '10001',
      '01111',
      '00001',
      '00001',
      '01110',
    ],
    '%': [
      '11001',
      '11010',
      '00010',
      '00100',
      '01000',
      '01011',
      '10011',
    ],
    '.': [
      '00000',
      '00000',
      '00000',
      '00000',
      '00000',
      '01100',
      '01100',
    ],
  };

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final charW = 4 * spacing + dotRadius * 2;
    for (var ci = 0; ci < chars.length; ci++) {
      final rows = _glyphs[chars[ci]] ?? _glyphs['0']!;
      final baseX = ci * (charW + charGap) + dotRadius;
      for (var r = 0; r < rows.length; r++) {
        for (var c = 0; c < rows[r].length; c++) {
          if (rows[r][c] == '1') {
            canvas.drawCircle(
              Offset(baseX + c * spacing, dotRadius + r * spacing),
              dotRadius,
              paint,
            );
          }
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DotMatrixPainter old) =>
      old.chars.join() != chars.join() || old.color != color;
}

/// Dot-matrix equalizer waveform matching Slides 1 & 2.
class _DotEqualizerPainter extends CustomPainter {
  const _DotEqualizerPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    const cols = 31;
    const maxRows = 5;
    final dx = size.width / (cols - 1);
    final dy = size.height / (maxRows - 1);
    const heights = [
      1,
      1,
      2,
      1,
      2,
      1,
      2,
      1,
      2,
      2,
      2,
      1,
      4,
      5,
      3,
      2,
      2,
      2,
      3,
      2,
      4,
      1,
      2,
      2,
      1,
      2,
      1,
      1,
      2,
      1,
      1,
    ];
    for (var c = 0; c < cols; c++) {
      final isCenter = c >= 12 && c <= 20;
      final activeRows = heights[c % heights.length];
      for (var r = 0; r < activeRows; r++) {
        final y = size.height - r * dy;
        final alpha = isCenter ? 0.94 : 0.24;
        canvas.drawCircle(
          Offset(c * dx, y),
          isCenter ? 1.55 : 1.25,
          Paint()..color = Colors.white.withValues(alpha: alpha),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DotEqualizerPainter old) =>
      old.progress != progress;
}

/// Glowing concentric target + bottom sound-wave arcs for the pink Slide 1/2 tile.
class _PinkTargetVisualPainter extends CustomPainter {
  const _PinkTargetVisualPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.42);
    // Thin outer ring
    canvas.drawCircle(
      center,
      30,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    // Soft translucent frosted inner ring
    canvas.drawCircle(
      center,
      15.5,
      Paint()..color = Colors.white.withValues(alpha: 0.88),
    );
    // Inner pink halo
    canvas.drawCircle(
      center,
      9.5,
      Paint()..color = const Color(0xFFF65E8A),
    );
    // Bright lemon-yellow core dot
    canvas.drawCircle(
      center,
      4.5,
      Paint()..color = const Color(0xFFF6EE28),
    );

    // Bottom subtle concentric wave arcs ((((O))))
    final arcY = size.height * 0.86;
    final arcCenter = Offset(size.width / 2, arcY);
    canvas.drawCircle(
      arcCenter,
      6.5,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.82)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    for (var i = 1; i <= 4; i++) {
      final r = 6.5 + i * 7.0;
      final a = (0.72 - i * 0.13).clamp(0.18, 0.8);
      final p = Paint()
        ..color = Colors.white.withValues(alpha: a)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.15;
      canvas.drawArc(
        Rect.fromCircle(center: arcCenter, radius: r),
        math.pi * 0.72,
        math.pi * 0.56,
        false,
        p,
      );
      canvas.drawArc(
        Rect.fromCircle(center: arcCenter, radius: r),
        -math.pi * 0.28,
        math.pi * 0.56,
        false,
        p,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Horizontal ruler tick scale matching Slide 5's hero card.
class _RulerScalePainter extends CustomPainter {
  const _RulerScalePainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    const ticks = 35;
    final dx = size.width / (ticks - 1);
    final activeIdx = ((ticks - 1) * progress.clamp(0.15, 0.85)).round();
    for (var i = 0; i < ticks; i++) {
      final isCenter = i == activeIdx;
      final isMajor = i % 5 == 0;
      final h = isCenter
          ? size.height
          : isMajor
              ? size.height * 0.68
              : size.height * 0.36;
      final y0 = size.height - h;
      canvas.drawLine(
        Offset(i * dx, y0),
        Offset(i * dx, size.height),
        Paint()
          ..color = Colors.white.withValues(
            alpha: isCenter ? 0.98 : (isMajor ? 0.48 : 0.28),
          )
          ..strokeWidth = isCenter ? 2.4 : 1.1
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RulerScalePainter old) =>
      old.progress != progress;
}

// ─────────────────────────── Shared Sub-Page Header ───────────────────────────

class _SubPageBar extends StatelessWidget {
  const _SubPageBar({
    required this.title,
    this.dark = false,
  });

  final String title;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w400,
              letterSpacing: -0.7,
              color: dark ? Colors.white : kEarnInk,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Material(
          color: dark ? Colors.white.withValues(alpha: 0.9) : Colors.white,
          shape: const CircleBorder(),
          child: InkWell(
            key: const ValueKey('earn-sub-close'),
            customBorder: const CircleBorder(),
            onTap: () => Navigator.of(context).maybePop(),
            child: const SizedBox(
              width: 44,
              height: 44,
              child: Center(
                child: Icon(Icons.close_rounded, size: 19, color: kEarnInk),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────── SLIDES 1 & 2: Score Dashboard & Word Sales Page ───────────────────────────

/// Reusable Slide 1 & 2 Score Dashboard (used in the main Earn "Score" tab
/// AND inside EarnSalesDetailPage).
class EarnScoreDashboardView extends StatelessWidget {
  const EarnScoreDashboardView({
    super.key,
    required this.w,
    required this.ratePct,
    required this.onOpenReferral,
    required this.onOpenPayout,
    required this.onOpenTargets,
    this.darkBackdrop = false,
  });

  final EconomyMirror w;
  final int ratePct;
  final VoidCallback onOpenReferral;
  final VoidCallback onOpenPayout;
  final VoidCallback onOpenTargets;
  final bool darkBackdrop;

  @override
  Widget build(BuildContext context) {
    final target = math.max(1, w.nextSellerTarget);
    final sold = w.wordsSold;
    final score = ((sold / target) * 100).clamp(0, 100).round();
    final progress = (sold / target).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Giant Peach-Amber -> Emerald-Green Frosted Score Hero Card (Slides 1 & 2)
        ClipRRect(
          borderRadius: BorderRadius.circular(34),
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: Container(
              key: const ValueKey('earn-score-hero'),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(34),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    const Color(0xFFE7B082)
                        .withValues(alpha: darkBackdrop ? 0.88 : 0.96),
                    const Color(0xFF79C462)
                        .withValues(alpha: darkBackdrop ? 0.84 : 0.96),
                    const Color(0xFF399A3B)
                        .withValues(alpha: darkBackdrop ? 0.88 : 0.98),
                  ],
                  stops: const [0.0, 0.42, 1.0],
                ),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.3),
                  width: 1,
                ),
              ),
              padding: const EdgeInsets.fromLTRB(16, 22, 16, 16),
              child: Column(
                children: [
                  Text(
                    'NowssB Earn Score',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w400,
                      color: Colors.white.withValues(alpha: 0.9),
                      letterSpacing: -0.1,
                    ),
                  ),
                  const SizedBox(height: 18),
                  EarnDotMatrixText(
                    '$score',
                    dotRadius: 1.75,
                    spacing: 4.9,
                    charGap: 8,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    sold >= target
                        ? 'Target Reached'
                        : '${w.sellerTier} · On Track',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w400,
                      color: Colors.white.withValues(alpha: 0.9),
                    ),
                  ),
                  const SizedBox(height: 22),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: SizedBox(
                      height: 24,
                      width: double.infinity,
                      child: CustomPaint(
                        painter: _DotEqualizerPainter(progress: progress),
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  // Two nested translucent frosted green metric cards
                  Row(
                    children: [
                      Expanded(
                        child: _NestedGreenGlassCard(
                          icon: Icons.favorite_border_rounded,
                          label: 'Words Sold',
                          dottedValue: '$sold',
                          unit: 'words',
                          sub:
                              'Lifetime ${FxBook.instance.formatCents(w.lifetimeCents)}',
                          onTap: onOpenTargets,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _NestedGreenGlassCard(
                          icon: Icons.auto_awesome_outlined,
                          label: 'Commission',
                          dottedValue: '${ratePct > 0 ? ratePct : 10}',
                          unit: '%',
                          sub: 'Goal $target words',
                          onTap: onOpenTargets,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        // Bottom 2 side-by-side rounded-30 cards (Slide 1 & 2 exact match)
        Row(
          children: [
            // Bottom-left: Crisp white 3D stack referral card
            Expanded(
              child: Material(
                color: darkBackdrop
                    ? Colors.black.withValues(alpha: 0.36)
                    : kEarnCard,
                borderRadius: BorderRadius.circular(30),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  key: const ValueKey('earn-score-referral-tile'),
                  onTap: onOpenReferral,
                  child: SizedBox(
                    height: 206,
                    child: Stack(
                      children: [
                        Positioned(
                          left: 16,
                          top: 16,
                          right: 60,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.topLeft,
                            child: Text(
                              'Share\nReferral Link',
                              maxLines: 2,
                              style: TextStyle(
                                fontSize: 15,
                                height: 1.2,
                                fontWeight: FontWeight.w400,
                                letterSpacing: -0.3,
                                color: darkBackdrop ? Colors.white : kEarnInk,
                              ),
                            ),
                          ),
                        ),
                        const Positioned(
                          right: 14,
                          top: 14,
                          child: _PlusCircle(),
                        ),
                        Positioned(
                          left: 16,
                          right: 16,
                          top: 66,
                          bottom: 42,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: Image.asset(
                              'assets/images/earn_records_stack.jpg',
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const SizedBox(),
                            ),
                          ),
                        ),
                        Positioned(
                          left: 10,
                          right: 10,
                          bottom: 10,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(22),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text(
                                  'Your Code',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w500,
                                    color: kEarnInk,
                                  ),
                                ),
                                Text(
                                  w.code.isNotEmpty ? w.code : 'Tap to share',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: kEarnMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            // Bottom-right: Luminous Hot-Pink Concentric Target Payout Card
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(30),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    key: const ValueKey('earn-score-payout-tile'),
                    onTap: onOpenPayout,
                    child: Container(
                      height: 206,
                      decoration: const BoxDecoration(
                        gradient: RadialGradient(
                          center: Alignment(0, 0.1),
                          radius: 0.9,
                          colors: [
                            Color(0xFFF95282),
                            Color(0xFFF789AC),
                            Color(0xFFF6C2D4),
                          ],
                          stops: [0.0, 0.55, 1.0],
                        ),
                      ),
                      padding: const EdgeInsets.all(14),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  'Payout\nAccount',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 15,
                                    height: 1.2,
                                    fontWeight: FontWeight.w400,
                                    letterSpacing: -0.3,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              _PlusCircle(),
                            ],
                          ),
                          Expanded(
                            child: SizedBox.expand(
                              child: CustomPaint(
                                painter: _PinkTargetVisualPainter(),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _NestedGreenGlassCard extends StatelessWidget {
  const _NestedGreenGlassCard({
    required this.icon,
    required this.label,
    required this.dottedValue,
    required this.unit,
    required this.sub,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String dottedValue;
  final String unit;
  final String sub;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.24),
              width: 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Icon(icon, size: 15, color: Colors.white),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        label,
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: EarnDotMatrixText(
                        dottedValue,
                        dotRadius: 1.2,
                        spacing: 3.4,
                        charGap: 4.5,
                      ),
                    ),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    unit,
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.white.withValues(alpha: 0.88),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                sub,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.white.withValues(alpha: 0.78),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlusCircle extends StatelessWidget {
  const _PlusCircle();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      decoration: const BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
      ),
      child: const Center(
        child: Icon(Icons.add_rounded, size: 18, color: kEarnInk),
      ),
    );
  }
}

/// Full-screen Slide 2 Word Sales Commission Detail Page with emerald
/// botanical shadow backdrop + frosted green-amber score dashboard + real sales ledger.
class EarnSalesDetailPage extends StatelessWidget {
  const EarnSalesDetailPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const ValueKey('earn-sales-detail'),
      backgroundColor: const Color(0xFF1F3B1B),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/earn_emerald_hero.jpg',
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) =>
                const ColoredBox(color: Color(0xFF1F3B1B)),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  const Color(0xFF72C34E).withValues(alpha: 0.22),
                  const Color(0xFF3E8C2E).withValues(alpha: 0.16),
                ],
              ),
            ),
          ),
          SafeArea(
            child: ListenableBuilder(
              listenable: Listenable.merge([
                EconomyMirror.instance,
                EarnWallet.instance,
              ]),
              builder: (context, _) {
                final w = EconomyMirror.instance;
                final ratePct = EarnWallet.instance.commissionPercent;
                final user = NwsbFirebase.ready
                    ? FirebaseAuth.instance.currentUser
                    : null;
                return Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
                      children: [
                        const _SubPageBar(
                          title: 'Word Sales Commission',
                          dark: true,
                        ),
                        const SizedBox(height: 16),
                        EarnScoreDashboardView(
                          w: w,
                          ratePct: ratePct,
                          darkBackdrop: true,
                          onOpenReferral: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const EarnReferralDetailPage(),
                            ),
                          ),
                          onOpenPayout: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const EarnPayoutDetailPage(),
                            ),
                          ),
                          onOpenTargets: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const EarnTargetsDetailPage(),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(28),
                          child: BackdropFilter(
                            filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                            child: Container(
                              padding: const EdgeInsets.all(18),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.9),
                                borderRadius: BorderRadius.circular(28),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Recent Word Sales',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w500,
                                      color: kEarnInk,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  if (user != null)
                                    EarnHistory(
                                        uid: user.uid,
                                        filter: 'sale',
                                        onLight: true)
                                  else
                                    const Text(
                                      'Completed word sales through your referral link appear here with your commission.',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: kEarnMuted,
                                        height: 1.4,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────── SLIDES 5 & 6: Target & Promotion Detail Page ───────────────────────────

class EarnTargetsDetailPage extends StatelessWidget {
  const EarnTargetsDetailPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const ValueKey('earn-targets-detail'),
      backgroundColor: kEarnCanvas,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge([
            EconomyMirror.instance,
            EarnWallet.instance,
          ]),
          builder: (context, _) {
            final w = EconomyMirror.instance;
            final sold = w.wordsSold;
            final target = math.max(1, w.nextSellerTarget);
            final remaining = math.max(0, target - sold);
            final progress = (sold / target).clamp(0.0, 1.0);

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
                  children: [
                    Stack(
                      children: [
                        Container(
                          key: const ValueKey('earn-targets-hero'),
                          height: 312,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(34),
                            gradient: const RadialGradient(
                              center: Alignment(0.02, -0.10),
                              radius: 0.98,
                              colors: [
                                Color(0xFFFCA23C),
                                Color(0xFFFA8348),
                                Color(0xFFE9CED3),
                                Color(0xFFD5E4F0),
                              ],
                              stops: [0.0, 0.34, 0.66, 1.0],
                            ),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.65),
                              width: 1.2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFFFA8B42)
                                    .withValues(alpha: 0.16),
                                blurRadius: 28,
                                offset: const Offset(0, 12),
                              ),
                            ],
                          ),
                          padding: const EdgeInsets.fromLTRB(20, 24, 20, 22),
                          child: Column(
                            children: [
                              const Spacer(),
                              EarnDotMatrixText(
                                '$sold',
                                dotRadius: 1.85,
                                spacing: 5.2,
                                charGap: 8.5,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                remaining > 0
                                    ? '$remaining words to next promotion'
                                    : 'Promotion target unlocked',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  color: Colors.white.withValues(alpha: 0.94),
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                              const Spacer(),
                              SizedBox(
                                height: 38,
                                width: double.infinity,
                                child: CustomPaint(
                                  painter:
                                      _RulerScalePainter(progress: progress),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Positioned(
                          right: 14,
                          top: 14,
                          child: Material(
                            color: Colors.white.withValues(alpha: 0.85),
                            shape: const CircleBorder(),
                            child: InkWell(
                              key: const ValueKey('earn-sub-close'),
                              customBorder: const CircleBorder(),
                              onTap: () => Navigator.of(context).maybePop(),
                              child: const SizedBox(
                                width: 42,
                                height: 42,
                                child: Center(
                                  child: Icon(
                                    Icons.close_rounded,
                                    size: 18,
                                    color: kEarnInk,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    // Carousel dots indicator (Slide 5 exact detail)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < 4; i++)
                          Container(
                            width: i == 0 ? 7 : 5,
                            height: i == 0 ? 7 : 5,
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            decoration: BoxDecoration(
                              color:
                                  i == 0 ? kEarnInk : const Color(0xFFC4C4C4),
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Promotion Tiers for You',
                      style: TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.w400,
                        letterSpacing: -0.6,
                        color: kEarnInk,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Sell words with your link to climb each tier automatically',
                      style: TextStyle(
                        fontSize: 13,
                        color: kEarnMuted,
                      ),
                    ),
                    const SizedBox(height: 16),
                    // 2x2 Glossy 3D Glass-Orb Cards (Slides 5 & 6 exact match)
                    Row(
                      children: [
                        Expanded(
                          child: _OrbTierCard(
                            badge: sold >= 100 ? 'Unlocked' : 'Next Goal',
                            limeBadge: true,
                            asset: 'assets/images/earn_orb_green.jpg',
                            label: 'Silver · 100 words',
                            value: '10%',
                            onTap: () => shareEarnInvite(context),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _OrbTierCard(
                            badge: sold >= 250 ? 'Unlocked' : 'Best Seller',
                            limeBadge: true,
                            asset: 'assets/images/earn_orb_blue.jpg',
                            label: 'Gold · 250 words',
                            value: '15%',
                            onTap: () => shareEarnInvite(context),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _OrbTierCard(
                            badge: 'Milestone',
                            limeBadge: false,
                            asset: 'assets/images/earn_orb_amber.jpg',
                            label: 'Platinum · 500 words',
                            value: '20%',
                            onTap: () => shareEarnInvite(context),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _OrbTierCard(
                            badge: 'Top Tier',
                            limeBadge: false,
                            darkCard: true,
                            asset: 'assets/images/earn_orb_pearl.jpg',
                            label: 'Diamond · 1000 words',
                            value: '25%',
                            onTap: () => shareEarnInvite(context),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _OrbTierCard extends StatelessWidget {
  const _OrbTierCard({
    super.key,
    required this.badge,
    required this.limeBadge,
    required this.asset,
    required this.label,
    required this.value,
    required this.onTap,
    this.darkCard = false,
    this.frostedWhite = false,
  });

  final String badge;
  final bool limeBadge;
  final String asset;
  final String label;
  final String value;
  final VoidCallback onTap;
  final bool darkCard;
  final bool frostedWhite;

  @override
  Widget build(BuildContext context) {
    final bgColor = darkCard
        ? const Color(0xFF280E1B).withValues(alpha: 0.42)
        : frostedWhite
            ? Colors.white.withValues(alpha: 0.80)
            : Colors.white.withValues(alpha: 0.94);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: darkCard ? 0.18 : 0.06),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(
            sigmaX: darkCard ? 28 : (frostedWhite ? 22 : 12),
            sigmaY: darkCard ? 28 : (frostedWhite ? 22 : 12),
          ),
          child: Material(
            color: bgColor,
            child: InkWell(
              onTap: onTap,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(32),
                  border: Border.all(
                    color: darkCard
                        ? Colors.white.withValues(alpha: 0.28)
                        : Colors.white.withValues(alpha: 0.85),
                    width: 1.15,
                  ),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: darkCard
                        ? [
                            Colors.white.withValues(alpha: 0.14),
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.16),
                          ]
                        : [
                            Colors.white.withValues(alpha: 0.45),
                            Colors.white.withValues(alpha: 0.0),
                          ],
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 18),
                child: Column(
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: limeBadge
                              ? kEarnLime
                              : (darkCard
                                  ? Colors.white.withValues(alpha: 0.16)
                                  : const Color(0xFFF0F0F0)),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          badge,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: limeBadge
                                ? kEarnInk
                                : (darkCard ? Colors.white70 : kEarnMuted),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 106,
                      width: 106,
                      child: darkCard
                          ? ColorFiltered(
                              colorFilter: const ColorFilter.mode(
                                Colors.transparent,
                                BlendMode.dst,
                              ),
                              child: ShaderMask(
                                shaderCallback: (r) => const RadialGradient(
                                  colors: [
                                    Colors.white,
                                    Colors.white,
                                    Colors.transparent,
                                  ],
                                  stops: [0.0, 0.58, 0.96],
                                ).createShader(r),
                                blendMode: BlendMode.dstIn,
                                child: groveOn
                                  ? GroveOrbReplacement(seedSlot: label, size: 72)
                                  : Image.asset(
                                  asset,
                                  fit: BoxFit.contain,
                                  colorBlendMode: BlendMode.screen,
                                  errorBuilder: (_, __, ___) => const Icon(
                                    Icons.circle,
                                    size: 48,
                                    color: Colors.white24,
                                  ),
                                ),
                              ),
                            )
                          : groveOn
                          ? GroveOrbReplacement(seedSlot: label, size: 72)
                          : Image.asset(
                              asset,
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) => const Icon(
                                Icons.circle,
                                size: 48,
                                color: Colors.black12,
                              ),
                            ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: darkCard
                            ? Colors.white.withValues(alpha: 0.78)
                            : kEarnMuted,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w300,
                        letterSpacing: -0.5,
                        color: darkCard ? Colors.white : kEarnInk,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────── SLIDES 6 & 7: Referral Link Detail Page ───────────────────────────

class EarnReferralDetailPage extends StatelessWidget {
  const EarnReferralDetailPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const ValueKey('earn-referral-detail'),
      backgroundColor: const Color(0xFF3A1626),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/earn_rose_hero.jpg',
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) =>
                const ColoredBox(color: Color(0xFF3A1626)),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  const Color(0xFFF0789E).withValues(alpha: 0.14),
                  Colors.black.withValues(alpha: 0.12),
                ],
              ),
            ),
          ),
          SafeArea(
            child: ListenableBuilder(
              listenable: Listenable.merge([
                EconomyMirror.instance,
                EarnWallet.instance,
              ]),
              builder: (context, _) {
                final w = EconomyMirror.instance;
                final code = w.code.trim();
                final url = code.isEmpty
                    ? 'https://nowssb.com'
                    : 'https://nowssb.com/?ref=$code';
                final rate = EarnWallet.instance.commissionPercent > 0
                    ? EarnWallet.instance.commissionPercent
                    : 10;

                Future<void> copyLink() async {
                  await Clipboard.setData(ClipboardData(text: url));
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        code.isEmpty
                            ? 'NowssB link copied.'
                            : 'Referral link copied ($code).',
                      ),
                    ),
                  );
                }

                return Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
                      children: [
                        const _SubPageBar(title: 'Referral Link', dark: true),
                        const SizedBox(height: 54),
                        // Exact Reference Slide 6 composition: 4 floating 2x2 liquid-glass orb cards over luminous rose silk!
                        Row(
                          children: [
                            Expanded(
                              child: _OrbTierCard(
                                badge: 'Best Seller',
                                limeBadge: true,
                                asset: 'assets/images/earn_orb_green.jpg',
                                label: 'Direct Word Share',
                                value: '$rate%',
                                onTap: () => shareEarnInvite(context),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _OrbTierCard(
                                badge: 'Best Seller',
                                limeBadge: true,
                                asset: 'assets/images/earn_orb_blue.jpg',
                                label: 'Your Team Sellers',
                                value: '${w.teamCount}',
                                onTap: () => EarnTeamPage.open(context),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _OrbTierCard(
                                key: const ValueKey('earn-ref-copy-btn'),
                                badge: 'Tap to Copy',
                                limeBadge: false,
                                frostedWhite: true,
                                asset: 'assets/images/earn_orb_amber.jpg',
                                label: 'Referral Code',
                                value: code.isNotEmpty ? code : 'Copy',
                                onTap: copyLink,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _OrbTierCard(
                                key: const ValueKey('earn-ref-share-btn'),
                                badge: 'Share Link',
                                limeBadge: false,
                                darkCard: true,
                                asset: 'assets/images/earn_orb_pearl.jpg',
                                label: 'Invite Friends',
                                value: 'Share',
                                onTap: () => shareEarnInvite(context),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────── SLIDE 4: Payout Account & Clearing Detail Page ───────────────────────────

class EarnPayoutDetailPage extends StatelessWidget {
  const EarnPayoutDetailPage({
    super.key,
    this.onRequestPayout,
    this.onOpenAccount,
  });

  final VoidCallback? onRequestPayout;
  final VoidCallback? onOpenAccount;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const ValueKey('earn-payout-detail'),
      backgroundColor: const Color(0xFF2B1306),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/earn_amber_hero.jpg',
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) =>
                const ColoredBox(color: Color(0xFF2B1306)),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  const Color(0xFFFF9A2A).withValues(alpha: 0.08),
                  Colors.black.withValues(alpha: 0.08),
                ],
              ),
            ),
          ),
          SafeArea(
            child: ListenableBuilder(
              listenable: EconomyMirror.instance,
              builder: (context, _) {
                final w = EconomyMirror.instance;
                final hasCash = w.cash > 0;
                final hasRail = w.payoutRail.isNotEmpty;
                return Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: LayoutBuilder(
                      builder: (context, box) => SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: math.max(0, box.maxHeight - 34),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const _SubPageBar(
                                title: 'Payout Account',
                                dark: true,
                              ),
                              const SizedBox(height: 28),
                              // Exact Slide 4 ONE true translucent liquid-glass card where the backlit silhouette visibly blurs through!
                              Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(34),
                                  boxShadow: [
                                    BoxShadow(
                                      color:
                                          Colors.black.withValues(alpha: 0.28),
                                      blurRadius: 34,
                                      offset: const Offset(0, 14),
                                    ),
                                  ],
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(34),
                                  child: BackdropFilter(
                                    filter: ui.ImageFilter.blur(
                                      sigmaX: 26,
                                      sigmaY: 26,
                                    ),
                                    child: Container(
                                      key: const ValueKey(
                                        'earn-payout-amber-card',
                                      ),
                                      padding: const EdgeInsets.fromLTRB(
                                        24,
                                        22,
                                        18,
                                        24,
                                      ),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(34),
                                        gradient: LinearGradient(
                                          begin: Alignment.centerLeft,
                                          end: Alignment.centerRight,
                                          colors: [
                                            const Color(0xFFFFD07A)
                                                .withValues(alpha: 0.48),
                                            const Color(0xFF7B3B12)
                                                .withValues(alpha: 0.30),
                                            const Color(0xFF281004)
                                                .withValues(alpha: 0.44),
                                          ],
                                          stops: const [0.0, 0.48, 1.0],
                                        ),
                                        border: Border.all(
                                          color: const Color(0xFFFFEBC8)
                                              .withValues(alpha: 0.45),
                                          width: 1.2,
                                        ),
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  hasCash
                                                      ? 'Available to withdraw'
                                                      : 'Your payout is clearing',
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    fontSize: 18,
                                                    fontWeight: FontWeight.w300,
                                                    color: Colors.white,
                                                    letterSpacing: -0.35,
                                                  ),
                                                ),
                                              ),
                                              Material(
                                                color: Colors.white,
                                                shape: const CircleBorder(),
                                                child: InkWell(
                                                  customBorder:
                                                      const CircleBorder(),
                                                  onTap: () =>
                                                      Navigator.of(context)
                                                          .maybePop(),
                                                  child: const SizedBox(
                                                    width: 44,
                                                    height: 44,
                                                    child: Center(
                                                      child: Icon(
                                                        Icons.close_rounded,
                                                        size: 18,
                                                        color: kEarnInk,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 12),
                                          Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.center,
                                            children: [
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Row(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        Flexible(
                                                          child: Text(
                                                            hasCash
                                                                ? FxBook
                                                                    .instance
                                                                    .formatCents(
                                                                    w.cash,
                                                                  )
                                                                : '30',
                                                            maxLines: 1,
                                                            overflow:
                                                                TextOverflow
                                                                    .ellipsis,
                                                            style:
                                                                const TextStyle(
                                                              fontSize: 36,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w300,
                                                              letterSpacing:
                                                                  -1.0,
                                                              color:
                                                                  Colors.white,
                                                            ),
                                                          ),
                                                        ),
                                                        Padding(
                                                          padding:
                                                              const EdgeInsets
                                                                  .only(
                                                            top: 4,
                                                            left: 6,
                                                          ),
                                                          child: Text(
                                                            hasCash
                                                                ? 'Ready'
                                                                : 'Days',
                                                            style: TextStyle(
                                                              fontSize: 11.5,
                                                              color: Colors
                                                                  .white
                                                                  .withValues(
                                                                alpha: 0.82,
                                                              ),
                                                            ),
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                    const SizedBox(height: 18),
                                                    SizedBox(
                                                      height: 18,
                                                      width: double.infinity,
                                                      child: CustomPaint(
                                                        painter:
                                                            _WhiteTrackPainter(),
                                                      ),
                                                    ),
                                                    const SizedBox(height: 24),
                                                    Text(
                                                      hasCash
                                                          ? 'Send cleared commission\nto your saved bank or Wise.'
                                                          : 'Cleared sales become ready\nafter the 30-day hold.',
                                                      maxLines: 2,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: TextStyle(
                                                        fontSize: 11.5,
                                                        height: 1.35,
                                                        color: Colors.white
                                                            .withValues(
                                                          alpha: 0.82,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              const SizedBox(width: 12),
                                              ClipOval(
                                                child: Container(
                                                  width: 126,
                                                  height: 154,
                                                  color:
                                                      const Color(0xFFFBFBFB),
                                                  padding:
                                                      const EdgeInsets.all(14),
                                                  child: Image.asset(
                                                    'assets/images/earn_hero_capsule.jpg',
                                                    fit: BoxFit.contain,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 44),
                              // Two sleek ultra-translucent floating glass pills near the bottom (letting the full backlit silhouette shine!)
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _FrostedGlassPillButton(
                                    key: const ValueKey('earn-payout-primary'),
                                    label: hasCash && hasRail
                                        ? 'Request payout (${FxBook.instance.formatCents(w.cash)})'
                                        : (hasRail
                                            ? 'Change payout account (${w.payoutRail.toUpperCase()})'
                                            : 'Set up Wise or PayPal'),
                                    onTap: hasCash && hasRail
                                        ? (onRequestPayout ??
                                            () => ScaffoldMessenger.of(context)
                                                    .showSnackBar(
                                                  const SnackBar(
                                                    content: Text(
                                                      'Payout request queued.',
                                                    ),
                                                  ),
                                                ))
                                        : (onOpenAccount ??
                                            () => Navigator.of(context).push(
                                                  MaterialPageRoute<void>(
                                                    builder: (_) =>
                                                        const UltraPayoutAccountPage(),
                                                  ),
                                                )),
                                  ),
                                  const SizedBox(height: 10),
                                  _FrostedGlassPillButton(
                                    key: const ValueKey('earn-payout-bank'),
                                    icon: Icons.account_balance_outlined,
                                    label: 'Bank / UPI / IBAN details',
                                    onTap: () =>
                                        PayoutDetailsPage.open(context),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _FrostedGlassPillButton extends StatelessWidget {
  const _FrostedGlassPillButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
  });

  final String label;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Material(
          color: Colors.white.withValues(alpha: 0.14),
          child: InkWell(
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(26),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.34),
                  width: 1.0,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 16, color: Colors.white),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WhiteTrackPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cy = size.height / 2;
    const leftR = 6.5;
    const startX = leftR + 1;
    final endX = math.max(startX + 40, size.width - 26);

    canvas.drawLine(
      Offset(startX + leftR, cy),
      Offset(endX - 9, cy),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.45)
        ..strokeWidth = 1.1,
    );
    canvas.drawCircle(
      Offset(startX, cy),
      leftR,
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      Offset(endX, cy),
      8.5,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.72)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
    );
    canvas.drawCircle(
      Offset(endX, cy),
      4.5,
      Paint()..color = Colors.white.withValues(alpha: 0.78),
    );
    final dot = Paint()..color = Colors.white.withValues(alpha: 0.65);
    canvas.drawCircle(Offset(endX + 13, cy - 3.6), 1.4, dot);
    canvas.drawCircle(Offset(endX + 13, cy + 3.6), 1.4, dot);
    canvas.drawCircle(
      Offset(endX + 19.5, cy),
      3.0,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.65)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
