/// A Settings-styled picker: dark glass, a badge-headed pane, black rows,
/// and a white pill on the current choice. Used by Settings rows that have
/// more than one option, so a tap opens a list instead of flipping the value.
library;

import 'package:nowssb/widgets/nowssb_icon.dart';
import 'package:flutter/material.dart';

import 'glass_list_card.dart';
import 'package:nowssb/data/app_haptics.dart';

class SettingsChoice<T> {
  const SettingsChoice({
    required this.value,
    required this.label,
    this.sub,
    this.icon,
  });

  final T value;
  final String label;
  final String? sub;
  final IconData? icon;
}

Future<T?> showSettingsChoiceSheet<T>({
  required BuildContext context,
  required IconData icon,
  required String overline,
  required String title,
  required T current,
  required List<SettingsChoice<T>> choices,
}) {
  return showModalBottomSheet<T>(
    context: context,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0x99000000),
    isScrollControlled: true,
    isDismissible: true,
    enableDrag: true,
    builder: (ctx) {
      final bottom = MediaQuery.paddingOf(ctx).bottom;
      // Shrink-wrap the card so the dimmed barrier above it can receive
      // taps. Align expands to the full sheet height and swallows them.
      return SettingsLightScope(
        child: SettingsNeutralScope(
        child: Padding(
        padding: EdgeInsets.fromLTRB(16, 0, 16, 12 + bottom),
        child: IntrinsicHeight(
          child: GlassListCard(
            key: const ValueKey('settings-choice-sheet'),
            margin: EdgeInsets.zero,
            icon: icon,
            overline: overline,
            title: title,
            children: [
              for (final choice in choices)
                GlassTile(
                  key: ValueKey('settings-choice-${choice.label}'),
                  icon: choice.icon ?? icon,
                  title: choice.label,
                  sub: choice.sub,
                  onTap: () {
                    AppHaptics.selection();
                    Navigator.of(ctx).pop(choice.value);
                  },
                  trailing: choice.value == current
                      ? const _CurrentPill()
                      : const IconlyIcon(
                          Icons.arrow_forward_ios_rounded,
                          size: 14,
                          color: kNeutralMuted,
                        ),
                ),
            ],
          ),
        ),
      ),
      ),
      );
    },
  );
}

class _CurrentPill extends StatelessWidget {
  const _CurrentPill();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: kNeutralPill,
        borderRadius: BorderRadius.circular(20),
      ),
      child:
          const IconlyIcon(Icons.check_rounded, size: 16, color: Colors.white),
    );
  }
}
