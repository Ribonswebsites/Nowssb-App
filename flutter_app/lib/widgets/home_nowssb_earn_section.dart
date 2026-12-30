import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../data/settings.dart';
import '../features/earn/earnings_screen.dart';
import '../features/economy/economy_api.dart';
import '../features/economy/money.dart';

/// Opens the same NowssB Earn page as the Home "Earn" shortcut, including
/// the first-open Earn setup prompt (EarningsScreen wraps EarnRegisterGate).
void openNowssbEarnPage(BuildContext context) => Navigator.of(context)
    .push(MaterialPageRoute<void>(builder: (_) => const EarningsScreen()));

const _kEarnLogo = 'assets/brand/earn_logo.png';
const _kPortrait = 'assets/home_earn/portrait.png';
const _kHeadBack = 'assets/home_earn/head_back.png';
const _kHeadFront = 'assets/home_earn/head_front.png';
const _kPale = Color(0xFFE7E7EA);
const _kInk = Color(0xFF1A1A1C);
const _kMute = Color(0xFF8A8A90);

/// Home NowssB Earn, compressed from the Soma device screen (Instagram
/// DbQrRuMjKCW slide 6): official logo, soft portrait, two frosted stat
/// cards, caption, and a swipe-to-start bar. Compact enough for Home.
class HomeNowssbEarnSection extends StatelessWidget {
  const HomeNowssbEarnSection({super.key, this.classic = false});

  /// Classic (Normal #1) home. Kept so existing call sites compile.
  final bool classic;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge(
          [EconomyMirror.instance, Settings.instance, FxBook.instance]),
      builder: (context, _) {
        final m = EconomyMirror.instance;
        final signedIn = m.uid != null;
        final cash = FxBook.instance.formatCents(signedIn ? m.cash : 0);
        final coins = signedIn ? m.coins : 0;
        final team = signedIn ? m.teamCount : 0;
        final sold = signedIn ? m.wordsSold : 0;
        return Padding(
          padding: classic
              ? const EdgeInsets.fromLTRB(16, 8, 16, 8)
              : const EdgeInsets.fromLTRB(16, 10, 16, 6),
          child: _EarnSomaCard(
            cash: cash,
            coins: coins,
            team: team,
            sold: sold,
            signedIn: signedIn,
          ),
        );
      },
    );
  }
}

class _EarnSomaCard extends StatelessWidget {
  const _EarnSomaCard({
    required this.cash,
    required this.coins,
    required this.team,
    required this.sold,
    required this.signedIn,
  });

  final String cash;
  final int coins;
  final int team;
  final int sold;
  final bool signedIn;

  @override
  Widget build(BuildContext context) {
    final caption = signedIn
        ? 'Your team · $team    Words sold · $sold'
        : 'Sign in to see cash, coins, team and Words sold.';
    return Semantics(
      label: 'NowssB Earn',
      child: Container(
        key: const ValueKey('home-nowssb-earn-section'),
        decoration: BoxDecoration(
          color: _kPale,
          borderRadius: BorderRadius.circular(28),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          key: const ValueKey('home-nowssb-earn-card'),
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 14),
            const _OfficialBrand(),
            const SizedBox(height: 2),
            SizedBox(
              height: 304,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  const Positioned.fill(
                    child: _PortraitFade(),
                  ),
                  Positioned(
                    left: 14,
                    right: 14,
                    bottom: 6,
                    child: Row(
                      children: [
                        Expanded(
                          child: _GlassStatCard(
                            key: const ValueKey('home-nowssb-earn-tile-0'),
                            label: 'Cash',
                            value: cash,
                            image: _kHeadBack,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _GlassStatCard(
                            key: const ValueKey('home-nowssb-earn-tile-1'),
                            label: 'Coins',
                            value: '$coins',
                            image: _kHeadFront,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 2, 18, 10),
              child: Text(
                caption,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 12.5,
                  height: 1.25,
                  fontWeight: FontWeight.w400,
                  color: _kMute,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: SizedBox(
                width: double.infinity,
                child: _SwipeToStart(
                  key: const ValueKey('home-nowssb-earn-open'),
                  onOpen: () => openNowssbEarnPage(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OfficialBrand extends StatelessWidget {
  const _OfficialBrand();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'NowssB',
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Image.asset(
            _kEarnLogo,
            height: 22,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.high,
            errorBuilder: (_, __, ___) => const SizedBox(width: 26, height: 26),
          ),
          const SizedBox(width: 7),
          const Text(
            'NowssB',
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 15,
              fontWeight: FontWeight.w500,
              letterSpacing: -0.2,
              color: _kInk,
            ),
          ),
        ],
      ),
    );
  }
}

class _PortraitFade extends StatelessWidget {
  const _PortraitFade();

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (rect) => const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFFFFFFFF),
          Color(0xFFFFFFFF),
          Color(0x00FFFFFF),
        ],
        stops: [0.0, 0.58, 1.0],
      ).createShader(rect),
        child: ImageFiltered(
          imageFilter: ImageFilter.blur(sigmaX: 2.8, sigmaY: 2.8),
          child: Image.asset(
            _kPortrait,
            fit: BoxFit.cover,
            alignment: const Alignment(0.55, -0.12),
            filterQuality: FilterQuality.high,
            errorBuilder: (_, __, ___) => const ColoredBox(color: _kPale),
          ),
        ),
    );
  }
}

class _GlassStatCard extends StatelessWidget {
  const _GlassStatCard({
    super.key,
    required this.label,
    required this.value,
    required this.image,
  });

  final String label;
  final String value;
  final String image;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => openNowssbEarnPage(context),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            height: 138,
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              color: const Color(0x66FFFFFF),
              border: Border.all(color: const Color(0x99FFFFFF), width: 1),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                          color: Color(0xFF5C5C62),
                        ),
                      ),
                    ),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          value,
                          maxLines: 1,
                          style: const TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: _kInk,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                Expanded(
                  child: Image.asset(
                    image,
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.medium,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SwipeToStart extends StatefulWidget {
  const _SwipeToStart({super.key, required this.onOpen});
  final VoidCallback onOpen;

  @override
  State<_SwipeToStart> createState() => _SwipeToStartState();
}

class _SwipeToStartState extends State<_SwipeToStart> {
  double _dx = 0;
  var _opened = false;

  void _finish() {
    if (_opened) return;
    _opened = true;
    widget.onOpen();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {
          _dx = 0;
          _opened = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      const thumb = 44.0;
      final maxDx = (c.maxWidth - thumb - 8).clamp(0.0, 400.0);
      return Semantics(
        button: true,
        label: 'Swipe to start',
        child: GestureDetector(
          onTap: widget.onOpen,
          onHorizontalDragUpdate: (d) {
            setState(() => _dx = (_dx + d.delta.dx).clamp(0.0, maxDx));
          },
          onHorizontalDragEnd: (_) {
            if (_dx > maxDx * 0.62) {
              _finish();
            } else {
              setState(() => _dx = 0);
            }
          },
          child: Container(
            height: 52,
            decoration: BoxDecoration(
              color: const Color(0xFF111113),
              borderRadius: BorderRadius.circular(28),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                const Text(
                  'Swipe to start',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: Colors.white,
                  ),
                ),
                Positioned(
                  right: 16,
                  child: Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1.4),
                    ),
                  ),
                ),
                Positioned(
                  left: 4 + _dx,
                  child: Container(
                    width: thumb,
                    height: thumb,
                    decoration: const BoxDecoration(
                      color: Color(0xFF2A2A2E),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.arrow_forward_rounded,
                        color: Colors.white, size: 20),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    });
  }
}
