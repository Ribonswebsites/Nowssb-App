/// Meditations list: grey field, glass header, filter chips, swipe cards.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'daily_life_data.dart';
import 'daily_life_glass.dart';
import 'daily_life_player.dart';
import 'daily_life_store.dart';
import 'daily_life_theme.dart';

class DailyLifeMeditationsTab extends StatefulWidget {
  const DailyLifeMeditationsTab({
    super.key,
    required this.onBack,
    required this.onMenu,
    this.initialFilter = 'All Practices',
    this.category,
  });

  final VoidCallback onBack;
  final VoidCallback onMenu;
  final String initialFilter;
  final String? category;

  @override
  State<DailyLifeMeditationsTab> createState() =>
      _DailyLifeMeditationsTabState();
}

class _DailyLifeMeditationsTabState extends State<DailyLifeMeditationsTab> {
  late String _filter = widget.initialFilter;
  late final PageController _pages = PageController(viewportFraction: 0.78);

  @override
  void didUpdateWidget(covariant DailyLifeMeditationsTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialFilter != widget.initialFilter) {
      _filter = widget.initialFilter;
    }
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  List<DailyLifePractice> get _items =>
      dailyLifeFiltered(filter: _filter, category: widget.category);

  @override
  Widget build(BuildContext context) {
    final items = _items;
    return ColoredBox(
      color: DailyLifeColors.mist,
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
              child: Row(
                children: [
                  DailyLifeRoundGlass(
                    tooltip: 'Back',
                    onTap: widget.onBack,
                    child: const Icon(Icons.arrow_back_rounded,
                        color: DailyLifeColors.ink, size: 22),
                  ),
                  const Spacer(),
                  Text('Meditations',
                      style: dailyLifeText(
                          size: 18,
                          weight: FontWeight.w600,
                          color: DailyLifeColors.ink)),
                  const Spacer(),
                  DailyLifeRoundGlass(
                    tooltip: 'Menu',
                    onTap: widget.onMenu,
                    child: const Icon(Icons.menu_rounded,
                        color: DailyLifeColors.ink, size: 22),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 8),
              child: Text(
                widget.category == null
                    ? 'Which meditation will you\nchoose today?'
                    : '${widget.category} practices\nfor today',
                style: dailyLifeText(
                    size: 30,
                    weight: FontWeight.w500,
                    color: DailyLifeColors.ink,
                    height: 1.12),
              ),
            ),
            SizedBox(
              height: 44,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                scrollDirection: Axis.horizontal,
                itemCount: kDailyLifeFilters.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final label = kDailyLifeFilters[i];
                  final on = label == _filter;
                  return DailyLifeGlass(
                    key: ValueKey('daily-life-filter-$label'),
                    radius: 20,
                    fill: on ? const Color(0xF2FFFFFF) : const Color(0x66FFFFFF),
                    border: const Color(0x99FFFFFF),
                    onTap: () => setState(() => _filter = label),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    child: Text(
                      label,
                      style: dailyLifeText(
                        size: 13,
                        weight: FontWeight.w500,
                        color: DailyLifeColors.ink,
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: items.isEmpty
                  ? Center(
                      child: Text('No practices in this filter.',
                          style: dailyLifeText(
                              color: DailyLifeColors.grey, size: 15)),
                    )
                  : PageView.builder(
                      controller: _pages,
                      itemCount: items.length,
                      itemBuilder: (context, i) {
                        return AnimatedBuilder(
                          animation: _pages,
                          builder: (context, child) {
                            var scale = 1.0;
                            if (_pages.hasClients &&
                                _pages.position.haveDimensions) {
                              final page = _pages.page ?? i.toDouble();
                              scale = (1 - ((page - i).abs() * 0.08))
                                  .clamp(0.9, 1.0);
                            }
                            return Transform.scale(scale: scale, child: child);
                          },
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(8, 8, 8, 118),
                            child: ListenableBuilder(
                              listenable: DailyLifeStore.instance,
                              builder: (_, __) =>
                                  _PracticeCard(practice: items[i]),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PracticeCard extends StatelessWidget {
  const _PracticeCard({required this.practice});

  final DailyLifePractice practice;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(36),
      child: Stack(
        fit: StackFit.expand,
        children: [
          DailyLifeImage(
            asset: practice.art,
            fallback: Color(practice.artFallback),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x33000000), Color(0x00000000), Color(0x99000000)],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(practice.title,
                    style: dailyLifeText(size: 28, weight: FontWeight.w600)),
                const Spacer(),
                Row(
                  children: [
                    Text('${practice.minutes} min',
                        style: dailyLifeText(size: 14, weight: FontWeight.w500)),
                    const Spacer(),
                    SizedBox(
                      width: 54,
                      height: 54,
                      child: CustomPaint(
                        painter: _TickDialPainter(practice.progress),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    DailyLifeSolidPill(
                      label: 'Listen',
                      icon: Icons.play_arrow_rounded,
                      onTap: () => openDailyLifeListen(context, practice),
                    ),
                    const Spacer(),
                    DailyLifeRoundGlass(
                      tooltip: DailyLifeStore.instance.isSaved(practice.id)
                          ? 'Remove saved'
                          : 'Save practice',
                      onTap: () =>
                          DailyLifeStore.instance.toggleSaved(practice.id),
                      child: Icon(
                        DailyLifeStore.instance.isSaved(practice.id)
                            ? Icons.bookmark_rounded
                            : Icons.bookmark_border_rounded,
                        color: DailyLifeColors.white,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TickDialPainter extends CustomPainter {
  const _TickDialPainter(this.progress);
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2 - 3;
    final base = Paint()
      ..color = const Color(0x66FFFFFF)
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    final hot = Paint()
      ..color = DailyLifeColors.white
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    const ticks = 28;
    for (var i = 0; i < ticks; i++) {
      final a = -math.pi / 2 + (i / ticks) * math.pi * 2;
      final inner = Offset(c.dx + math.cos(a) * (r - 7), c.dy + math.sin(a) * (r - 7));
      final outer = Offset(c.dx + math.cos(a) * r, c.dy + math.sin(a) * r);
      canvas.drawLine(inner, outer, i / ticks <= progress ? hot : base);
    }
  }

  @override
  bool shouldRepaint(covariant _TickDialPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
