/// Daily Life home — orange silk, glass chips, Listen, floating bar host.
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
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 8, 22, 120),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const DailyLifeLotus(),
                const Spacer(),
                DailyLifeRoundGlass(
                  tooltip: 'Menu',
                  onTap: onMenu,
                  child: const Icon(Icons.menu_rounded,
                      color: DailyLifeColors.white, size: 22),
                ),
              ],
            ),
            const SizedBox(height: 28),
            Text('Hi, $name!',
                style: dailyLifeText(size: 22, weight: FontWeight.w400)),
            const SizedBox(height: 18),
            DailyLifeGlass(
              key: const ValueKey('daily-life-recommended'),
              radius: 22,
              onTap: onRecommended,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Text('Recommended',
                  style: dailyLifeText(size: 13, weight: FontWeight.w500)),
            ),
            const SizedBox(height: 14),
            Text('Relief\nMeditation',
                style: dailyLifeText(
                    size: 44, weight: FontWeight.w500, height: 0.98)),
            const SizedBox(height: 12),
            Text(relief.subtitle,
                style: dailyLifeText(
                    size: 15,
                    height: 1.3,
                    color: const Color(0xE6FFFFFF))),
            const SizedBox(height: 18),
            DailyLifeSolidPill(
              key: const ValueKey('daily-life-listen-home'),
              label: 'Listen',
              icon: Icons.play_arrow_rounded,
              onTap: () => openDailyLifeListen(context, relief),
            ),
            const Spacer(),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final c in kDailyLifeCategories) ...[
                    DailyLifeGlass(
                      key: ValueKey('daily-life-cat-$c'),
                      radius: 22,
                      onTap: () => onCategory(c),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      child: Text(c,
                          style:
                              dailyLifeText(size: 13, weight: FontWeight.w500)),
                    ),
                    const SizedBox(width: 8),
                  ],
                  DailyLifeGlass(
                    radius: 22,
                    onTap: onOpenMeditations,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    child: Text('All',
                        style: dailyLifeText(size: 13, weight: FontWeight.w500)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
