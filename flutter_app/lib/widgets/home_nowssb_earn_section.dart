import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../data/settings.dart';
import '../features/earn/earnings_screen.dart';
import '../features/economy/economy_api.dart';
import '../features/economy/money.dart';
import '../screens/ultra/ultra_kit.dart' show U, uText;
import '../theme/grove.dart';
import 'nwsb_icon.dart' show NwsbMarks;
import 'nwsb_icon.dart' show NwsbIcon;
import 'unique_orb.dart';

/// Opens the same NowssB Earn page as the Home "Earn" shortcut, including
/// the first-open Earn setup prompt (EarningsScreen wraps EarnRegisterGate).
void openNowssbEarnPage(BuildContext context) => Navigator.of(context)
    .push(MaterialPageRoute<void>(builder: (_) => const EarningsScreen()));

/// The Home "NowssB Earn" section, laid out dot-to-dot like the frosted
/// two-tile glass card in Ribon's reference (Instagram DbQrRuMjKCW, slide 1):
/// one large frosted rounded panel, two tall inner tiles side by side, each
/// with a small label at the top left and a value at the top right over a
/// soft centre visual, and one centred status line under the tiles.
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
        final headColor = grove ? kGroveCream : (classic ? const Color(0xFF2B2D33) : U.ink);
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
                      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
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
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: _EarnFrostPanel(),
            ),
          ],
        );
      },
    );
  }
}

class _EarnFrostPanel extends StatelessWidget {
  const _EarnFrostPanel();

  @override
  Widget build(BuildContext context) {
    final m = EconomyMirror.instance;
    final signedIn = m.uid != null;
    final cash = signedIn ? FxBook.instance.formatCents(m.cash) : FxBook.instance.formatCents(0);
    final coins = signedIn ? '${m.coins}' : '0';
    final caption = signedIn
        ? (m.wordsSold > 0 || m.teamCount > 0
            ? '${m.wordsSold} words sold · ${m.teamCount} in your team'
            : 'Your NowssB Earn balance and coins, all in one place.')
        : 'Invite friends and keep your coins and rewards here.';

    return GestureDetector(
      key: const ValueKey('home-nowssb-earn-card'),
      behavior: HitTestBehavior.opaque,
      onTap: () => openNowssbEarnPage(context),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(40),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.10),
              blurRadius: 30,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(40),
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 26, sigmaY: 26),
            child: Container(
              padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(40),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    const Color(0xFFB9BCC2).withValues(alpha: 0.78),
                    const Color(0xFF8E9199).withValues(alpha: 0.72),
                    const Color(0xFFA9ACB3).withValues(alpha: 0.76),
                  ],
                ),
                border: Border.all(
                    color: Colors.white.withValues(alpha: 0.55), width: 1.2),
              ),
              child: Column(
                children: [
                  LayoutBuilder(builder: (context, c) {
                    final tileW = (c.maxWidth - 12) / 2;
                    final tileH = (tileW * 1.02).clamp(140.0, 210.0);
                    return SizedBox(
                      height: tileH,
                      child: Row(
                        children: [
                          Expanded(
                            child: _FrostTile(
                              label: 'Cash',
                              value: cash,
                              child: ClipOval(
                                child: SizedBox(
                                  width: tileH * 0.62,
                                  height: tileH * 0.62,
                                  child: const Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      UniqueOrb(variant: OrbVariant.oceanRing),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _FrostTile(
                              label: 'Coins',
                              value: coins,
                              child: Container(
                                width: tileH * 0.62,
                                height: tileH * 0.62,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: RadialGradient(
                                    center: const Alignment(-0.3, -0.4),
                                    colors: [
                                      Colors.white.withValues(alpha: 0.55),
                                      Colors.white.withValues(alpha: 0.16),
                                    ],
                                  ),
                                  border: Border.all(
                                      color: Colors.white.withValues(alpha: 0.6)),
                                ),
                                child: Center(
                                  child: NwsbIcon(NwsbMarks.piggy,
                                      size: tileH * 0.32,
                                      color: const Color(0xFF2B2D33).withValues(alpha: 0.78)),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                  const SizedBox(height: 18),
                  Text(
                    caption,
                    key: const ValueKey('home-nowssb-earn-caption'),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: uText(14, FontWeight.w500,
                        color: Colors.white.withValues(alpha: 0.92), height: 1.3),
                  ),
                  const SizedBox(height: 4),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One inner tile: frosted, lighter on the left and darker on the right like
/// the reference, label top-left, value top-right, visual centred low.
class _FrostTile extends StatelessWidget {
  const _FrostTile({required this.label, required this.value, required this.child});
  final String label;
  final String value;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final labelStyle =
        uText(14, FontWeight.w500, color: Colors.white.withValues(alpha: 0.95));
    return ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: Stack(
        fit: StackFit.expand,
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [Color(0x8CFFFFFF), Color(0x40FFFFFF), Color(0x73000000)],
                stops: [0, 0.48, 1],
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
            ),
          ),
          Align(
            alignment: const Alignment(0, 0.45),
            child: child,
          ),
          Positioned(
            left: 14,
            right: 14,
            top: 14,
            child: Row(
              children: [
                Expanded(
                  child: Text(label,
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: labelStyle),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(value, maxLines: 1, style: labelStyle),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
