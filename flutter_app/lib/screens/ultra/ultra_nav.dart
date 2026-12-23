/// Normal #2 — Ultra Simple bottom bar, like the reference's white bar:
/// line icons with small labels under them, the active one near-black and
/// the rest light grey, a hairline on top. Same five NowssB destinations.
library;

import 'package:nowssb/widgets/nowssb_icon.dart';
import 'package:flutter/material.dart';

import '../../data/app_haptics.dart';
import 'ultra_kit.dart';

class UltraNavBar extends StatelessWidget {
  const UltraNavBar({
    super.key,
    required this.slots,
    required this.activeOf,
    required this.labelOf,
    required this.onTap,
  });

  final List<String> slots;
  final bool Function(String slot) activeOf;
  final String Function(String slot) labelOf;
  final void Function(String slot) onTap;

  static IconData iconFor(String slot, bool active) => switch (slot) {
        'connect' || 'home' => active ? Icons.home_rounded : Icons.home_outlined,
        'practice' => active ? Icons.graphic_eq_rounded : Icons.graphic_eq_rounded,
        'library' => active ? Icons.grid_view_rounded : Icons.grid_view_outlined,
        'store' =>
          active ? Icons.shopping_bag_rounded : Icons.shopping_bag_outlined,
        'profile' => active ? Icons.person_rounded : Icons.person_outline_rounded,
        _ => Icons.circle_outlined,
      };

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Container(
      key: const ValueKey('ultra-nav'),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: U.line)),
      ),
      padding: EdgeInsets.only(bottom: bottom > 0 ? bottom : 8, top: 8),
      child: Row(
        children: [
          for (final slot in slots)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  AppHaptics.selection();
                  onTap(slot);
                },
                child: Builder(builder: (context) {
                  final active = activeOf(slot);
                  final color = active ? U.ink : const Color(0xFFC4C4CC);
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconlyIcon(iconFor(slot, active), size: 24, color: color),
                      const SizedBox(height: 3),
                      Text(
                        labelOf(slot),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: uText(10.5,
                            active ? FontWeight.w700 : FontWeight.w500,
                            color: active ? U.ink : const Color(0xFFB0B0B8)),
                      ),
                    ],
                  );
                }),
              ),
            ),
        ],
      ),
    );
  }
}
