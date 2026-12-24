/// The Player's own tab suite (Ribon, Dec 24): the dark DhDj3aHDZyu iOS 26
/// Liquid Glass Player / Home / Live / Settings tabs live inside the Player,
/// switched by a floating Liquid Glass dock. Not an app theme.
library;

import 'package:flutter/material.dart';

import '../data/app_haptics.dart';
import 'player_settings_view.dart';
import 'sotto/sotto_kit.dart';

/// Height the floating dock takes at the bottom of the Player.
const double kPlayerSuiteDockSpace = 78;

class PlayerSuiteDock extends StatelessWidget {
  const PlayerSuiteDock({super.key, required this.active, required this.onSelect});

  final int active;
  final ValueChanged<int> onSelect;

  static const _items = <(IconData, String)>[
    (Icons.play_circle_outline_rounded, 'Player'),
    (Icons.home_rounded, 'Home'),
    (Icons.graphic_eq_rounded, 'Live'),
    (Icons.tune_rounded, 'Settings'),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(22, 0, 22, 10),
      child: LiquidGlassSurface(
        key: const ValueKey('player-suite-dock'),
        radius: 999,
        blur: 28,
        tint: const Color(0x73121418),
        sheenOpacity: 0.18,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
        child: SizedBox(
          height: 50,
          child: Row(
            children: [
              for (var i = 0; i < _items.length; i++)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: active == i,
                    label: _items[i].$2,
                    child: GestureDetector(
                      key: ValueKey('player-suite-tab-${_items[i].$2.toLowerCase()}'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        if (active != i) AppHaptics.selection();
                        onSelect(i);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutCubic,
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          color: active == i ? const Color(0x2EFFFFFF) : Colors.transparent,
                          border: Border.all(
                            color: active == i ? const Color(0x40FFFFFF) : Colors.transparent,
                            width: 0.8,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(_items[i].$1, size: 21, color: active == i ? kSottoWhite : kSottoMuted),
                            const SizedBox(height: 2),
                            Text(
                              _items[i].$2,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textScaler: TextScaler.linear(
                                MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.15),
                              ),
                              style: TextStyle(
                                fontSize: 10.5,
                                height: 1.1,
                                fontWeight: active == i ? FontWeight.w600 : FontWeight.w400,
                                color: active == i ? kSottoWhite : kSottoMuted,
                              ),
                            ),
                          ],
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
  });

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
    );
  }
}
