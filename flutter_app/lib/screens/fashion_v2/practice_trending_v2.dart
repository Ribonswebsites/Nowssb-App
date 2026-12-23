/// NowssB Trending v2 — Practice (Fashion #2).
/// Dot-to-dot rebuild on Instagram DgsBKCwqR5I slide 0 RIGHT ("Upper body strength"):
/// * Header: round back/audio button | centered title + "Word 1 of N" |
///   frosted pill with clock icon + session length.
/// * Segmented linear progress bar with current & next word labels.
/// * Large 224pt segmented circular ring (T2SegmentedRing) with clean frosted
///   empty center showing WORDS + thin 1/4 + "3 to go" (ZERO random 3D blobs!).
/// * Bold centered word title + metadata line.
/// * Unified 3-column frosted stats pill card with hairline dividers.
/// * Frosted tip banner with glowing bulb + Meaning pill.
/// * Two side-by-side stepper cards (Minutes & Stages, matching Reps & Weight).
/// * Bottom control bar: 48pt round queue/prev | wide solid white Play word |
///   48pt round next.
/// * Session queue below with NowssB Store mark mini-thumbnails.
library;

import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:nowssb/widgets/nowssb_icon.dart';

import '../../data/models.dart';
import '../../data/practice_progress.dart';
import '../../shell/nav_shell.dart' show NavClearance, NavScope;
import 'trend_v2_kit.dart';

class TrendV2Practice extends StatefulWidget {
  const TrendV2Practice({
    super.key,
    required this.title,
    required this.words,
    required this.also,
    required this.onPlayFrom,
    required this.onOpenWord,
  });

  final String title;
  final List<Word> words;
  final List<Word> also;
  final ValueChanged<int> onPlayFrom;
  final ValueChanged<Word> onOpenWord;

  @override
  State<TrendV2Practice> createState() => _TrendV2PracticeState();
}

class _TrendV2PracticeState extends State<TrendV2Practice> {
  int _i = 0;
  int _minutes = 2;
  int _stages = 3;

  @override
  Widget build(BuildContext context) {
    final words = widget.words;
    final i = words.isEmpty ? 0 : _i.clamp(0, words.length - 1);
    final w = words.isEmpty ? null : words[i];
    final nextW = words.length > 1 ? words[(i + 1) % words.length] : null;
    final nav = Navigator.of(context).canPop();
    final bottom = NavClearance.of(context) > 0 ? NavClearance.of(context) : MediaQuery.paddingOf(context).bottom + 48;
    final done = PracticeProgress.instance.todaySessions;
    const goal = PracticeProgress.dailyPracticeGoal;

    return Scaffold(
      key: const ValueKey('f2-practice'),
      backgroundColor: Colors.white,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const Positioned.fill(child: TrendV2Backdrop()),
          // Soft dreamy pastel radial ambient aura (exact DgsBKCwqR5I right)
          const Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFFFFFFFF), Color(0xFFF8F7FC)],
                  ),
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: Alignment(0.92, -0.88),
                          radius: 0.95,
                          colors: [Color(0x52C2CCFF), Color(0x22DDD6FE), Color(0x00FFFFFF)],
                          stops: [0.0, 0.52, 1.0],
                        ),
                      ),
                    ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: Alignment(0.88, 0.92),
                          radius: 0.9,
                          colors: [Color(0x52FFD6C2), Color(0x22FFE8DE), Color(0x00FFFFFF)],
                          stops: [0.0, 0.52, 1.0],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: ListView(
              physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
              padding: EdgeInsets.fromLTRB(16, 8, 16, bottom),
              children: [
                // Top bar (exact DgsBKCwqR5I right)
                Row(
                  children: [
                    T2GlassCircle(
                      icon: Icons.chevron_left_rounded,
                      size: 40,
                      onTap: nav
                          ? () => Navigator.of(context).maybePop()
                          : () => NavScope.goTo(context, 0),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        children: [
                          Text(
                            widget.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Color(0xFF18181B), fontSize: 16, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            words.isEmpty ? 'No words yet' : 'Word ${i + 1} of ${words.length}',
                            style: const TextStyle(color: T2.muted, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      height: 36,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        color: Colors.white,
                        border: Border.all(color: T2.lineSoft),
                        boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 14, offset: Offset(0, 4))],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const IconlyIcon(Icons.timer_outlined, size: 14, color: Color(0xFF18181B)),
                          const SizedBox(width: 5),
                          Text(
                            '${_minutes.toString().padLeft(2, '0')}:00',
                            style: const TextStyle(color: Color(0xFF18181B), fontSize: 12.5, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // Segmented linear progress bar (exact DgsBKCwqR5I right)
                if (words.isNotEmpty) ...[
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          w!.word.toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Color(0xFF18181B), fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                      ),
                      if (nextW != null)
                        Expanded(
                          child: Text(
                            'Next: ${nextW.word.toUpperCase()}',
                            textAlign: TextAlign.right,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: T2.muted, fontSize: 12),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      for (var k = 0; k < words.length.clamp(1, 6); k++) ...[
                        if (k > 0) const SizedBox(width: 5),
                        Expanded(
                          child: Container(
                            height: 4,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(999),
                              color: k <= i ? T2.ember : const Color(0x1F000000),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
                const SizedBox(height: 22),
                // Large segmented ring with clean frosted empty center (exact DgsBKCwqR5I right)
                Center(
                  key: const ValueKey('f2-practice-deck'),
                  child: GestureDetector(
                    onTap: words.isEmpty ? null : () => widget.onPlayFrom(i),
                    child: T2SegmentedRing(
                      current: words.isEmpty ? 0 : i + 1,
                      total: words.isEmpty ? 1 : words.length,
                      topLabel: 'WORDS',
                      size: 224,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                // Word title & subtitle
                Text(
                  w == null ? 'Your session' : w.word.toUpperCase(),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF18181B),
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$_minutes min · $_stages stages · Natural Origin',
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: T2.body,
                ),
                const SizedBox(height: 16),
                // Unified 3-column frosted stats pill card (exact DgsBKCwqR5I right)
                T2Box(
                  radius: 20,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                  child: IntrinsicHeight(
                    child: Row(
                      children: [
                        Expanded(
                          child: _StatCol(
                            icon: Icons.graphic_eq_rounded,
                            tint: T2.ember,
                            value: '${words.isEmpty ? 0 : i + 1}/${words.length}',
                            label: 'Words',
                          ),
                        ),
                        const VerticalDivider(color: T2.lineSoft, width: 1, thickness: 1),
                        Expanded(
                          child: _StatCol(
                            icon: Icons.timer_outlined,
                            tint: T2.orange,
                            value: '$_minutes min',
                            label: 'Per word',
                          ),
                        ),
                        const VerticalDivider(color: T2.lineSoft, width: 1, thickness: 1),
                        Expanded(
                          child: _StatCol(
                            icon: Icons.check_circle_outline_rounded,
                            tint: T2.violet,
                            value: '$done/$goal',
                            label: 'Today',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                // Elevated frosted glassmorphic bottom sheet card (exact DgsBKCwqR5I right)
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: const [
                      BoxShadow(color: Color(0x181E1B4B), blurRadius: 28, offset: Offset(0, 10)),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(28),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(28),
                          color: const Color(0xD6FFFFFF),
                          border: Border.all(color: Colors.white, width: 1.2),
                        ),
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(20),
                                gradient: const LinearGradient(
                                  begin: Alignment.centerLeft,
                                  end: Alignment.centerRight,
                                  colors: [Color(0xFFFFF5EB), Color(0xFFF3EEFF), Color(0xFFE9E4FF)],
                                ),
                                border: Border.all(color: Colors.white, width: 1),
                              ),
                              child: Row(
                                children: [
                                  const IconlyIcon(Icons.lightbulb_outline_rounded, size: 19, color: Color(0xFFF59E0B)),
                                  const SizedBox(width: 10),
                                  const Expanded(
                                    child: Text(
                                      'Speak slowly and clearly.',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(color: Color(0xFF18181B), fontSize: 12.5, fontWeight: FontWeight.w500),
                                    ),
                                  ),
                                  if (w != null) ...[
                                    const SizedBox(width: 8),
                                    Material(
                                      color: const Color(0xFF5B4CE6),
                                      shape: const StadiumBorder(),
                                      child: InkWell(
                                        onTap: () => widget.onOpenWord(w),
                                        customBorder: const StadiumBorder(),
                                        child: const Padding(
                                          padding: EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                          child: Text(
                                            'Meaning',
                                            style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: _StepperCard(
                                    value: '$_minutes',
                                    unit: 'min',
                                    label: 'Duration',
                                    onMinus: () => setState(() => _minutes = (_minutes - 1).clamp(1, 10)),
                                    onPlus: () => setState(() => _minutes = (_minutes + 1).clamp(1, 10)),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _StepperCard(
                                    value: '$_stages',
                                    unit: '',
                                    label: 'Stages',
                                    onMinus: () => setState(() => _stages = (_stages - 1).clamp(1, 5)),
                                    onPlus: () => setState(() => _stages = (_stages + 1).clamp(1, 5)),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                T2Round(
                                  icon: Icons.skip_previous_rounded,
                                  size: 48,
                                  onTap: words.length < 2
                                      ? () {}
                                      : () => setState(() => _i = (i - 1 + words.length) % words.length),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: SizedBox(
                                    height: 50,
                                    child: T2Button(
                                      label: 'Play word',
                                      icon: Icons.check_rounded,
                                      onTap: words.isEmpty ? () {} : () => widget.onPlayFrom(i),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                T2Round(
                                  icon: Icons.skip_next_rounded,
                                  size: 48,
                                  onTap: words.length < 2 ? () {} : () => setState(() => _i = (i + 1) % words.length),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                if (words.isNotEmpty) ...[
                  const SizedBox(height: 22),
                  const T2Head(title: 'This session', eyebrow: 'Tap a word to open it'),
                  const SizedBox(height: 10),
                  T2Box(
                    radius: 22,
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        for (var k = 0; k < words.length; k++) ...[
                          if (k > 0) const T2Divider(indent: 58),
                          _QueueRow(
                            index: k + 1,
                            word: words[k],
                            active: k == i,
                            onTap: () {
                              setState(() => _i = k);
                              widget.onOpenWord(words[k]);
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
                if (widget.also.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  const T2Head(title: 'More to practise'),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 36,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      itemCount: widget.also.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (_, k) => T2Chip(
                        label: widget.also[k].word.toUpperCase(),
                        active: false,
                        onTap: () => widget.onOpenWord(widget.also[k]),
                      ),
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

class _StatCol extends StatelessWidget {
  const _StatCol({required this.icon, required this.tint, required this.value, required this.label});
  final IconData icon;
  final Color tint;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconlyIcon(icon, size: 16, color: tint),
            const SizedBox(width: 6),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFF18181B), fontSize: 13, fontWeight: FontWeight.w700)),
                  Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: T2.muted, fontSize: 10.5)),
                ],
              ),
            ),
          ],
        ),
      );
}

class _StepperCard extends StatelessWidget {
  const _StepperCard({
    required this.value,
    required this.unit,
    required this.label,
    required this.onMinus,
    required this.onPlus,
  });

  final String value;
  final String unit;
  final String label;
  final VoidCallback onMinus;
  final VoidCallback onPlus;

  @override
  Widget build(BuildContext context) => T2Box(
        radius: 22,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        child: Row(
          children: [
            T2Round(icon: Icons.remove_rounded, size: 32, onTap: onMinus),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(value, style: const TextStyle(color: Color(0xFF18181B), fontSize: 17, fontWeight: FontWeight.w700)),
                      if (unit.isNotEmpty) ...[
                        const SizedBox(width: 3),
                        Text(unit, style: const TextStyle(color: T2.sub, fontSize: 11.5, fontWeight: FontWeight.w500)),
                      ],
                    ],
                  ),
                  Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: T2.muted, fontSize: 10.5)),
                ],
              ),
            ),
            T2Round(icon: Icons.add_rounded, size: 32, light: true, onTap: onPlus),
          ],
        ),
      );
}

class _QueueRow extends StatelessWidget {
  const _QueueRow({required this.index, required this.word, required this.active, required this.onTap});
  final int index;
  final Word word;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            children: [
              const SizedBox(
                width: 32,
                height: 32,
                child: T2StoreMark(radius: 8, padding: EdgeInsets.all(2)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      word.word.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: T2.title,
                    ),
                    Text(
                      '${index.toString().padLeft(2, '0')} · 2 min · tap to open',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: T2.body,
                    ),
                  ],
                ),
              ),
              if (active) ...[
                const T2Dot(T2.orange),
                const SizedBox(width: 8),
              ],
              const IconlyIcon(Icons.chevron_right_rounded, color: T2.muted, size: 18),
            ],
          ),
        ),
      );
}
