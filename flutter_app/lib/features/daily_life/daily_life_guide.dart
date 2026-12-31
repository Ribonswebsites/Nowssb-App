/// First-run Daily Life walkthrough. Re-openable from the menu.
library;

import 'package:flutter/material.dart';

import 'daily_life_assets.dart';
import 'daily_life_glass.dart';
import 'daily_life_store.dart';
import 'daily_life_theme.dart';

class DailyLifeGuidePage {
  const DailyLifeGuidePage({
    required this.title,
    required this.body,
    required this.art,
    required this.fallback,
  });

  final String title;
  final String body;
  final String art;
  final int fallback;
}

const kDailyLifeGuidePages = <DailyLifeGuidePage>[
  DailyLifeGuidePage(
    title: 'Welcome to Daily Life',
    body:
        'This is a calm home for meditation. The orange fabric, glass buttons and round controls are all live.',
    art: DailyLifeAssets.blinds,
    fallback: DailyLifeAssets.blindsFallback,
  ),
  DailyLifeGuidePage(
    title: 'Home screen',
    body:
        'Hi uses your name. Recommended opens today’s practice. Listen starts the NowssB player. Music, Mix, Sleep, Ambient and Breath open that group.',
    art: DailyLifeAssets.blinds,
    fallback: DailyLifeAssets.blindsFallback,
  ),
  DailyLifeGuidePage(
    title: 'Meditations',
    body:
        'Swipe the stacked cards. Filter chips keep All Practices, Beginner, Reduces Stress or Self-control. Each Listen pill opens the same NowssB player.',
    art: DailyLifeAssets.breath,
    fallback: DailyLifeAssets.breathFallback,
  ),
  DailyLifeGuidePage(
    title: 'Bottom bar',
    body:
        'Home, Meditations, Breath, Saved and Profile are the five round buttons. The menu at the top right opens this guide again, plus Sound Library and a way back to NowssB.',
    art: DailyLifeAssets.orb,
    fallback: DailyLifeAssets.orbFallback,
  ),
  DailyLifeGuidePage(
    title: 'You are ready',
    body:
        'Open Daily Life from the card on the NowssB home. Nothing here is a dead button: every chip, card and glass control goes somewhere.',
    art: DailyLifeAssets.calm,
    fallback: DailyLifeAssets.calmFallback,
  ),
];

class DailyLifeGuideScreen extends StatefulWidget {
  const DailyLifeGuideScreen({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  State<DailyLifeGuideScreen> createState() => _DailyLifeGuideScreenState();
}

class _DailyLifeGuideScreenState extends State<DailyLifeGuideScreen> {
  final _pages = PageController();
  int _index = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    await DailyLifeStore.instance.markGuideSeen();
    widget.onDone();
  }

  void _next() {
    if (_index >= kDailyLifeGuidePages.length - 1) {
      _finish();
      return;
    }
    _pages.nextPage(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final page = kDailyLifeGuidePages[_index];
    return Material(
      color: DailyLifeColors.black,
      child: Stack(
        fit: StackFit.expand,
        children: [
          DailyLifeImage(
            asset: page.art,
            fallback: Color(page.fallback),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x66000000), Color(0xCC000000)],
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      DailyLifeGlass(
                        radius: 20,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        child: Text(
                          '${_index + 1} of ${kDailyLifeGuidePages.length}',
                          style: dailyLifeText(size: 13, weight: FontWeight.w500),
                        ),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: _finish,
                        child: Text('Skip',
                            style: dailyLifeText(
                                size: 15, weight: FontWeight.w500)),
                      ),
                    ],
                  ),
                  Expanded(
                    child: PageView.builder(
                      controller: _pages,
                      itemCount: kDailyLifeGuidePages.length,
                      onPageChanged: (i) => setState(() => _index = i),
                      itemBuilder: (context, i) {
                        final p = kDailyLifeGuidePages[i];
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Spacer(),
                            DailyLifeGlass(
                              radius: 28,
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(p.title,
                                      style: dailyLifeText(
                                          size: 28,
                                          weight: FontWeight.w600,
                                          height: 1.1)),
                                  const SizedBox(height: 12),
                                  Text(p.body,
                                      style: dailyLifeText(
                                          size: 16,
                                          height: 1.35,
                                          color: const Color(0xF2FFFFFF))),
                                ],
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      for (var i = 0; i < kDailyLifeGuidePages.length; i++)
                        Container(
                          width: i == _index ? 18 : 7,
                          height: 7,
                          margin: const EdgeInsets.only(right: 6),
                          decoration: BoxDecoration(
                            color: i == _index
                                ? DailyLifeColors.white
                                : const Color(0x66FFFFFF),
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      const Spacer(),
                      DailyLifeGlass(
                        radius: 24,
                        fill: const Color(0xF2FFFFFF),
                        border: const Color(0x00FFFFFF),
                        onTap: _next,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 18, vertical: 12),
                        child: Text(
                          _index == kDailyLifeGuidePages.length - 1
                              ? 'Start'
                              : 'Next',
                          style: dailyLifeText(
                            size: 15,
                            weight: FontWeight.w600,
                            color: DailyLifeColors.ink,
                          ),
                        ),
                      ),
                    ],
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
