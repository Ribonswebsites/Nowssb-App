/// Daily Life home — full-bleed orange fabric, centred hero, glass chips.
library;

import 'package:flutter/material.dart';

import 'daily_life_data.dart';
import 'daily_life_glass.dart';
import 'daily_life_player.dart';
import 'daily_life_theme.dart';

class DailyLifeHomeTab extends StatelessWidget {
  const DailyLifeHomeTab({
    super.key,
    required this.name,
    required this.onMenu,
    required this.onRecommended,
    required this.onCategory,
    required this.onOpenMeditations,
  });

  final String name;
  final VoidCallback onMenu;
  final VoidCallback onRecommended;
  final ValueChanged<String> onCategory;
  final VoidCallback onOpenMeditations;

  @override
  Widget build(BuildContext context) {
    final relief = dailyLifePracticeById('relief');
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 6, 18, 0),
            child: Row(
              children: [
                const DailyLifeLotus(size: 26),
                const Spacer(),
                DailyLifeRoundGlass(
                  tooltip: 'Menu',
                  onTap: onMenu,
                  size: 50,
                  blur: 20,
                  fill: const Color(0x24FFFFFF),
                  border: const Color(0xB3FFFFFF),
                  child: const Icon(Icons.menu_rounded,
                      color: DailyLifeColors.white, size: 22),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 14, 24, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Hi, $name!',
                style: dailyLifeText(
                  size: 18,
                  weight: FontWeight.w300,
                  height: 1.1,
                ),
              ),
            ),
          ),
          Expanded(
            child: Align(
              alignment: const Alignment(0, -0.08),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DailyLifeGlass(
                      key: const ValueKey('daily-life-recommended'),
                      radius: 18,
                      blur: 16,
                      fill: const Color(0x1AFFFFFF),
                      border: const Color(0x99FFFFFF),
                      borderWidth: 0.8,
                      sheen: false,
                      onTap: onRecommended,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      child: Text(
                        'Recommended',
                        style: dailyLifeText(
                          size: 12,
                          weight: FontWeight.w300,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Relief\nMeditation',
                      textAlign: TextAlign.center,
                      style: dailyLifeText(
                        size: 42,
                        weight: FontWeight.w300,
                        height: 1.02,
                        spacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      relief.subtitle,
                      textAlign: TextAlign.center,
                      style: dailyLifeText(
                        size: 14,
                        weight: FontWeight.w300,
                        height: 1.28,
                        color: const Color(0xE6FFFFFF),
                      ),
                    ),
                    const SizedBox(height: 18),
                    DailyLifeSolidPill(
                      key: const ValueKey('daily-life-listen-home'),
                      label: 'Listen',
                      icon: Icons.play_arrow_rounded,
                      weight: FontWeight.w400,
                      fontSize: 15,
                      iconSize: 18,
                      horizontal: 16,
                      vertical: 10,
                      onTap: () => openDailyLifeListen(context, relief),
                    ),
                    const SizedBox(height: 22),
                    Container(
                      key: const ValueKey('daily-life-home-divider'),
                      width: 86,
                      height: 1,
                      color: const Color(0x8CFFFFFF),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.only(bottom: 64 + bottomInset),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                children: [
                  for (final c in kDailyLifeCategories) ...[
                    DailyLifeGlass(
                      key: ValueKey('daily-life-cat-$c'),
                      radius: 16,
                      blur: 16,
                      fill: const Color(0x1FFFFFFF),
                      border: const Color(0x8CFFFFFF),
                      borderWidth: 0.8,
                      sheen: false,
                      onTap: () => onCategory(c),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 7),
                      child: Text(
                        c,
                        style: dailyLifeText(
                          size: 12,
                          weight: FontWeight.w300,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  DailyLifeGlass(
                    radius: 16,
                    blur: 16,
                    fill: const Color(0x1FFFFFFF),
                    border: const Color(0x8CFFFFFF),
                    borderWidth: 0.8,
                    sheen: false,
                    onTap: onOpenMeditations,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    child: Text(
                      'All',
                      style: dailyLifeText(size: 12, weight: FontWeight.w300),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
