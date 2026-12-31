/// Meditations: light grey field, two-tone heading, stacked practice cards.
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
  int _index = 0;

  @override
  void didUpdateWidget(covariant DailyLifeMeditationsTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialFilter != widget.initialFilter ||
        oldWidget.category != widget.category) {
      _filter = widget.initialFilter;
      _index = 0;
    }
  }

  List<DailyLifePractice> get _items =>
      dailyLifeFiltered(filter: _filter, category: widget.category);

  void _setFilter(String label) {
    setState(() {
      _filter = label;
      _index = 0;
    });
  }

  void _step(int delta) {
    final items = _items;
    if (items.isEmpty) return;
    setState(() {
      _index = (_index + delta).clamp(0, items.length - 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    if (_index >= items.length) _index = 0;
    return ColoredBox(
      color: DailyLifeColors.mistLight,
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 6, 18, 0),
              child: SizedBox(
                height: 46,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: DailyLifeRoundGlass(
                        tooltip: 'Back',
                        onTap: widget.onBack,
                        size: 44,
                        blur: 14,
                        fill: const Color(0x66FFFFFF),
                        border: const Color(0xCCFFFFFF),
                        child: const Icon(Icons.arrow_back_rounded,
                            color: DailyLifeColors.inkSoft, size: 20),
                      ),
                    ),
                    Text(
                      'Meditations',
                      style: dailyLifeText(
                        size: 16,
                        weight: FontWeight.w400,
                        color: DailyLifeColors.inkSoft,
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: DailyLifeRoundGlass(
                        tooltip: 'Menu',
                        onTap: widget.onMenu,
                        size: 44,
                        blur: 14,
                        fill: const Color(0x66FFFFFF),
                        border: const Color(0xCCFFFFFF),
                        child: const Icon(Icons.more_horiz_rounded,
                            color: DailyLifeColors.inkSoft, size: 22),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 10),
              child: widget.category == null
                  ? Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: 'Which meditation will you\n',
                            style: dailyLifeText(
                              size: 28,
                              weight: FontWeight.w300,
                              color: DailyLifeColors.ink,
                              height: 1.12,
                            ),
                          ),
                          TextSpan(
                            text: 'choose today?',
                            style: dailyLifeText(
                              size: 28,
                              weight: FontWeight.w300,
                              color: DailyLifeColors.mute,
                              height: 1.12,
                            ),
                          ),
                        ],
                      ),
                    )
                  : Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: '${widget.category} practices\n',
                            style: dailyLifeText(
                              size: 28,
                              weight: FontWeight.w300,
                              color: DailyLifeColors.ink,
                              height: 1.12,
                            ),
                          ),
                          TextSpan(
                            text: 'for today',
                            style: dailyLifeText(
                              size: 28,
                              weight: FontWeight.w300,
                              color: DailyLifeColors.mute,
                              height: 1.12,
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
            SizedBox(
              height: 38,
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
                    radius: 18,
                    blur: 10,
                    fill: on ? const Color(0xF2FFFFFF) : const Color(0x00FFFFFF),
                    border: on
                        ? const Color(0xFFD0D0D0)
                        : const Color(0xFFC8C8C8),
                    borderWidth: 0.9,
                    sheen: false,
                    onTap: () => _setFilter(label),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 13, vertical: 8),
                    child: Text(
                      label,
                      style: dailyLifeText(
                        size: 12,
                        weight: FontWeight.w300,
                        color: DailyLifeColors.inkSoft,
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: items.isEmpty
                  ? Center(
                      child: Text('No practices in this filter.',
                          style: dailyLifeText(
                              color: DailyLifeColors.grey, size: 15)),
                    )
                  : GestureDetector(
                      onVerticalDragEnd: (details) {
                        final v = details.primaryVelocity ?? 0;
                        if (v < -180) _step(1);
                        if (v > 180) _step(-1);
                      },
                      onHorizontalDragEnd: (details) {
                        final v = details.primaryVelocity ?? 0;
                        if (v < -180) _step(1);
                        if (v > 180) _step(-1);
                      },
                      child: ListenableBuilder(
                        listenable: DailyLifeStore.instance,
                        builder: (_, __) => _StackedCards(
                          items: items,
                          index: _index,
                          onOpenNext: () => _step(1),
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StackedCards extends StatelessWidget {
  const _StackedCards({
    required this.items,
    required this.index,
    required this.onOpenNext,
  });

  final List<DailyLifePractice> items;
  final int index;
  final VoidCallback onOpenNext;

  @override
  Widget build(BuildContext context) {
    final current = items[index];
    final next = index + 1 < items.length ? items[index + 1] : null;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;
        final cardWidth = width - 36;
        final cardHeight = math.min(height - 118, cardWidth * 1.36);
        return Stack(
          alignment: Alignment.topCenter,
          children: [
            if (next != null)
              Positioned(
                top: cardHeight - 22,
                child: GestureDetector(
                  onTap: onOpenNext,
                  child: SizedBox(
                    width: cardWidth - 22,
                    height: math.min(150, height - (cardHeight - 22)),
                    child: _PracticeCard(
                      practice: next,
                      peek: true,
                    ),
                  ),
                ),
              ),
            Positioned(
              top: 0,
              child: GestureDetector(
                onLongPress: () =>
                    DailyLifeStore.instance.toggleSaved(current.id),
                child: SizedBox(
                  width: cardWidth,
                  height: cardHeight,
                  child: _PracticeCard(practice: current),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _PracticeCard extends StatelessWidget {
  const _PracticeCard({required this.practice, this.peek = false});

  final DailyLifePractice practice;
  final bool peek;

  @override
  Widget build(BuildContext context) {
    final title = practice.title.replaceFirst(' ', '\n');
    return ClipRRect(
      borderRadius: BorderRadius.circular(42),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Transform.flip(
            flipX: practice.id == 'breath',
            child: DailyLifeImage(
              asset: practice.art,
              fallback: Color(practice.artFallback),
              alignment: practice.id == 'breath'
                  ? const Alignment(0.15, -0.15)
                  : Alignment.center,
            ),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x33000000),
                  Color(0x00000000),
                  Color(0x66000000),
                ],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(22, peek ? 18 : 24, 18, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: dailyLifeText(
                    size: peek ? 22 : 28,
                    weight: FontWeight.w300,
                    height: 1.05,
                  ),
                ),
                if (!peek) ...[
                  const Spacer(),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Padding(
                      padding: const EdgeInsets.only(right: 4, bottom: 10),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              SizedBox(
                                width: 86,
                                height: 54,
                                child: CustomPaint(
                                  painter: _TickDialPainter(practice.progress),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${practice.minutes} min',
                                style: dailyLifeText(
                                  size: 12,
                                  weight: FontWeight.w300,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: DailyLifeSolidPill(
                      key: ValueKey('daily-life-listen-${practice.id}'),
                      label: 'Listen',
                      icon: Icons.play_arrow_rounded,
                      weight: FontWeight.w400,
                      fontSize: 15,
                      iconSize: 18,
                      horizontal: 16,
                      vertical: 10,
                      onTap: () => openDailyLifeListen(context, practice),
                    ),
                  ),
                ],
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
    final base = Paint()
      ..color = const Color(0x99FFFFFF)
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;
    final hot = Paint()
      ..color = DailyLifeColors.white
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    const ticks = 9;
    for (var i = 0; i < ticks; i++) {
      final t = i / (ticks - 1);
      final x = 4 + t * (size.width - 8);
      final wave = 0.45 + 0.55 * math.sin(t * math.pi);
      final len = size.height * wave;
      canvas.drawLine(
        Offset(x, size.height),
        Offset(x, size.height - len),
        t <= progress ? hot : base,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TickDialPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
