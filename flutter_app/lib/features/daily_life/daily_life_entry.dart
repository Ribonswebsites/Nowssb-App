/// Home-page card that opens Daily Life.
library;

import 'package:flutter/material.dart';

import 'daily_life_assets.dart';
import 'daily_life_glass.dart';
import 'daily_life_shell.dart';
import 'daily_life_theme.dart';

class DailyLifeHomeCard extends StatelessWidget {
  const DailyLifeHomeCard({super.key, this.padding});

  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding ?? const EdgeInsets.fromLTRB(20, 8, 20, 8),
      child: GestureDetector(
        key: const ValueKey('daily-life-home-card'),
        onTap: () => openDailyLife(context),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: Stack(
            children: [
              const Positioned.fill(
                child: DailyLifeImage(
                  asset: DailyLifeAssets.blinds,
                  fallback: Color(DailyLifeAssets.blindsFallback),
                ),
              ),
              const Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [Color(0x99000000), Color(0x22000000)],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Daily Life',
                        style: dailyLifeText(
                            size: 13,
                            weight: FontWeight.w500,
                            color: const Color(0xE6FFFFFF))),
                    const SizedBox(height: 36),
                    Text('Relief Meditation',
                        style: dailyLifeText(
                            size: 26, weight: FontWeight.w600, height: 1.05)),
                    const SizedBox(height: 10),
                    DailyLifeGlass(
                      radius: 20,
                      fill: const Color(0xF2FFFFFF),
                      border: const Color(0x00FFFFFF),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      child: Text('Open Daily Life',
                          style: dailyLifeText(
                              size: 13,
                              weight: FontWeight.w600,
                              color: DailyLifeColors.ink)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
