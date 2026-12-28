/// The Player's own tab suite (Ribon, Dec 24): the dark DhDj3aHDZyu iOS 26
/// Liquid Glass Player / Home / Live / Settings tabs live inside the Player,
/// switched by a floating Liquid Glass dock. Not an app theme.
library;

import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../data/app_haptics.dart';
import '../widgets/nowssb_icon.dart';
import 'player_settings_view.dart';
import 'sotto/sotto_kit.dart';

/// Height the floating dock takes at the bottom of the Player.
const double kPlayerSuiteDockSpace = 78;

class PlayerSuiteDock extends StatelessWidget {
  const PlayerSuiteDock(
      {super.key, required this.active, required this.onSelect});

  final int active;
  final ValueChanged<int> onSelect;

  /// Height of the floating glass pill and the white Live circle.
  static const double _pieceHeight = 60;

  void _pick(int i) {
    if (active != i) AppHaptics.selection();
    onSelect(i);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: SizedBox(
        key: const ValueKey('player-suite-dock'),
        height: _pieceHeight,
        child: Row(
          children: [
            // Left: crystal-clear iOS 26 Liquid Glass pill, icon-only.
            Expanded(
              child: _ClearGlassPill(
                child: Row(
                  children: [
                    Expanded(
                      child: _GlassTabIcon(
                        tabKey: const ValueKey('player-suite-tab-home'),
                        label: 'Home',
                        svg: 'home',
                        selected: active == 1,
                        onTap: () => _pick(1),
                      ),
                    ),
                    Expanded(
                      child: _GlassTabIcon(
                        tabKey: const ValueKey('player-suite-tab-player'),
                        label: 'Player',
                        svg: 'play_circle',
                        selected: active == 0,
                        onTap: () => _pick(0),
                      ),
                    ),
                    Expanded(
                      child: _GlassTabIcon(
                        tabKey: const ValueKey('player-suite-tab-settings'),
                        label: 'Settings',
                        svg: 'settings',
                        selected: active == 3,
                        onTap: () => _pick(3),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            // Right: separate solid pure-white circle that opens Live practice.
            _WhiteLiveButton(
              selected: active == 2,
              onTap: () => _pick(2),
            ),
          ],
        ),
      ),
    );
  }
}

/// Ultra-light translucent glass capsule: real backdrop blur so the colourful
/// cards underneath glow through, with a thin luminous specular rim.
class _ClearGlassPill extends StatelessWidget {
  const _ClearGlassPill({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final br = BorderRadius.circular(999);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: br,
        boxShadow: const [
          BoxShadow(
              color: Color(0x33000000), blurRadius: 22, offset: Offset(0, 10)),
        ],
      ),
      child: ClipRRect(
        borderRadius: br,
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 26, sigmaY: 26),
          child: CustomPaint(
            foregroundPainter:
                const _SpecularRimPainter(radius: 999, strokeWidth: 1.0),
            child: DecoratedBox(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x1FFFFFFF), Color(0x0DFFFFFF)],
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SpecularRimPainter extends CustomPainter {
  const _SpecularRimPainter({required this.radius, this.strokeWidth = 1.0});

  final double radius;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(
      strokeWidth / 2,
      strokeWidth / 2,
      size.width - strokeWidth,
      size.height - strokeWidth,
    );
    final rr = RRect.fromRectAndRadius(rect, Radius.circular(radius));
    canvas.drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: [0.0, 0.35, 0.65, 1.0],
          colors: [
            Color(0xB3FFFFFF),
            Color(0x33FFFFFF),
            Color(0x26FFFFFF),
            Color(0x80FFFFFF),
          ],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _SpecularRimPainter old) =>
      old.radius != radius || old.strokeWidth != strokeWidth;
}

class _GlassTabIcon extends StatelessWidget {
  const _GlassTabIcon({
    required this.tabKey,
    required this.label,
    required this.svg,
    required this.selected,
    required this.onTap,
  });

  final Key tabKey;
  final String label;

  /// Name of the app's Iconly-style outline in `assets/ui_svgs/`.
  final String svg;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Tooltip(
        message: label,
        child: GestureDetector(
          key: tabKey,
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              width: 74,
              height: 50,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                color: selected
                    ? const Color(0x24FFFFFF)
                    : const Color(0x00FFFFFF),
                border: Border.all(
                  color: selected
                      ? const Color(0x8CFFFFFF)
                      : const Color(0x00FFFFFF),
                  width: 1.0,
                ),
                boxShadow: selected
                    ? const [
                        BoxShadow(color: Color(0x1FFFFFFF), blurRadius: 10)
                      ]
                    : null,
              ),
              child: Center(
                child: NowssbIcon(
                  svg,
                  size: 24,
                  color: selected
                      ? const Color(0xFFFFFFFF)
                      : const Color(0xE6FFFFFF),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WhiteLiveButton extends StatelessWidget {
  const _WhiteLiveButton({required this.selected, required this.onTap});

  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: 'Live',
      child: Tooltip(
        message: 'Live',
        child: GestureDetector(
          key: const ValueKey('player-suite-tab-live'),
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            width: PlayerSuiteDock._pieceHeight,
            height: PlayerSuiteDock._pieceHeight,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              border: Border.all(
                color: selected
                    ? const Color(0xF2FFFFFF)
                    : const Color(0x66FFFFFF),
                width: selected ? 2.0 : 1.0,
              ),
              boxShadow: [
                const BoxShadow(
                    color: Color(0x40000000),
                    blurRadius: 18,
                    offset: Offset(0, 8)),
                if (selected)
                  const BoxShadow(
                      color: Color(0x8CFFFFFF),
                      blurRadius: 16,
                      spreadRadius: 2),
              ],
            ),
            child: const Center(
              child: NowssbIcon('mic', size: 26, color: Color(0xFF111114)),
            ),
          ),
        ),
      ),
    );
  }
}

/// Dark Liquid Glass Player Settings tab — delegates to [PlayerSettingsView]
/// in `player_settings_view.dart` (matched dot-for-dot to DhA_GwMDfUF).
class PlayerSuiteSettings extends StatelessWidget {
  const PlayerSuiteSettings({
    super.key,
    required this.loop,
    required this.onLoop,
    required this.shuffle,
    required this.onShuffle,
    required this.onOpenStages,
    required this.bottomInset,
    this.stageLabel,
    this.onBack,
  });

  final VoidCallback? onBack;
  final bool loop;
  final ValueChanged<bool> onLoop;
  final bool shuffle;
  final ValueChanged<bool> onShuffle;
  final VoidCallback onOpenStages;
  final double bottomInset;
  final String? stageLabel;

  @override
  Widget build(BuildContext context) {
    return PlayerSettingsView(
      loop: loop,
      onLoop: onLoop,
      shuffle: shuffle,
      onShuffle: onShuffle,
      onOpenStages: onOpenStages,
      bottomInset: bottomInset,
      stageLabel: stageLabel,
      onBack: onBack,
    );
  }
}
