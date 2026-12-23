/// NowssB Trending v2 — Sound Library (Fashion #2).
/// Dot-to-dot rebuild on Instagram DgnJNzVGDZZ slide 1 LEFT ("Find Your Ride"):
/// * Bold header + orange waveform subline + two 40pt frosted round buttons.
/// * Frosted search pill with inline warm orange Practise pill.
/// * Filter chips row (solid white active + frosted inactive).
/// * Large featured card with NowssB Store mark, top-left frosted pill,
///   two stacked top-right round buttons, and bottom floating frosted overlay
///   bar with 40pt Store mark thumb + solid white play button.
/// * "Recommended for you" horizontal dark studio cards with top micro-pills,
///   white badge, and bottom-right warm orange circular arrow button.
/// * "All sounds" 2-column grid using ONLY `assets/store/nowssb-store-mark.png`.
library;

import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:nowssb/widgets/nowssb_icon.dart';

import '../../data/models.dart';
import '../../shell/nav_shell.dart' show NavClearance;
import 'trend_v2_kit.dart';

class TrendV2Library extends StatefulWidget {
  const TrendV2Library({
    super.key,
    required this.words,
    required this.chips,
    required this.chip,
    required this.onChip,
    required this.onPlayWord,
    required this.onOpenWord,
    required this.onMeanings,
    required this.onPractice,
    required this.embedded,
    required this.onBack,
  });

  final List<Word> words;
  final List<String> chips;
  final String chip;
  final ValueChanged<String> onChip;
  final ValueChanged<Word> onPlayWord;
  final ValueChanged<Word> onOpenWord;
  final VoidCallback onMeanings;
  final VoidCallback onPractice;
  final bool embedded;
  final VoidCallback onBack;

  @override
  State<TrendV2Library> createState() => _TrendV2LibraryState();
}

class _TrendV2LibraryState extends State<TrendV2Library> {
  final _search = TextEditingController();
  String _q = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _q.trim().toLowerCase();
    final filtered = q.isEmpty
        ? widget.words
        : widget.words.where((w) => w.word.toLowerCase().contains(q) || w.meaning.toLowerCase().contains(q)).toList();
    final featured = filtered.isEmpty ? null : filtered[DateTime.now().hour % filtered.length];
    final rec = filtered.where((w) => featured == null || w.word != featured.word).take(6).toList();
    final rows = (filtered.length / 2).ceil();
    final bottom = NavClearance.of(context) > 0 ? NavClearance.of(context) : MediaQuery.paddingOf(context).bottom + 48;

    return Scaffold(
      key: const ValueKey('f2-library'),
      backgroundColor: Colors.white,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const Positioned.fill(child: TrendV2Backdrop()),
          SafeArea(
            bottom: false,
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header row (exact DgnJNzVGDZZ slide 1 left)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            if (!widget.embedded) ...[
                              T2Round(icon: Icons.arrow_back_rounded, size: 40, onTap: widget.onBack),
                              const SizedBox(width: 10),
                            ],
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Sound Library', style: T2.h1, maxLines: 1, overflow: TextOverflow.ellipsis),
                                  const SizedBox(height: 3),
                                  Row(
                                    children: [
                                      const IconlyIcon(Icons.graphic_eq_rounded, size: 13, color: T2.orange),
                                      const SizedBox(width: 5),
                                      Expanded(
                                        child: Text(
                                          'Shabdapathy · ${widget.words.length} words',
                                          style: T2.body,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            T2Round(icon: Icons.menu_book_outlined, size: 40, onTap: widget.onMeanings),
                            const SizedBox(width: 8),
                            T2Round(icon: Icons.mic_none_rounded, size: 40, onTap: widget.onPractice),
                          ],
                        ),
                        const SizedBox(height: 14),
                        // Frosted search pill + inline warm orange Practise CTA
                        T2Search(
                          controller: _search,
                          hint: 'Search words',
                          onChanged: (v) => setState(() => _q = v),
                          actionLabel: 'Practise',
                          actionIcon: Icons.mic_none_rounded,
                          onAction: widget.onPractice,
                        ),
                        const SizedBox(height: 12),
                        // Filter chips
                        SizedBox(
                          height: 36,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            physics: const BouncingScrollPhysics(),
                            itemCount: widget.chips.length,
                            separatorBuilder: (_, __) => const SizedBox(width: 8),
                            itemBuilder: (_, i) => T2Chip(
                              label: widget.chips[i],
                              active: widget.chips[i] == widget.chip,
                              onTap: () => widget.onChip(widget.chips[i]),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        if (featured != null) ...[
                          _FeaturedCard(
                            key: const ValueKey('f2-library-featured'),
                            word: featured,
                            total: widget.words.length,
                            onPlay: () => widget.onPlayWord(featured),
                            onOpen: () => widget.onOpenWord(featured),
                            onMeanings: widget.onMeanings,
                          ),
                          const SizedBox(height: 22),
                        ],
                        if (rec.isNotEmpty) ...[
                          T2Head(title: 'Recommended for you', onAction: widget.onPractice),
                          const SizedBox(height: 12),
                          SizedBox(
                            height: 164,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              physics: const BouncingScrollPhysics(),
                              itemCount: rec.length,
                              separatorBuilder: (_, __) => const SizedBox(width: 12),
                              itemBuilder: (_, i) => _RecCard(
                                word: rec[i],
                                photo: i.isEven ? kTrendV2Rec1 : kTrendV2Rec2,
                                onPlay: () => widget.onPlayWord(rec[i]),
                                onOpen: () => widget.onOpenWord(rec[i]),
                              ),
                            ),
                          ),
                          const SizedBox(height: 22),
                        ],
                        T2Head(title: 'All sounds', eyebrow: '${filtered.length} words'),
                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                ),
                if (filtered.isEmpty)
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    sliver: SliverToBoxAdapter(
                      child: T2Box(
                        padding: const EdgeInsets.all(20),
                        child: Text(
                          q.isEmpty ? 'No sounds in this filter yet.' : 'No words matching "$_q".',
                          style: T2.body,
                        ),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    sliver: SliverList.builder(
                      itemCount: rows,
                      itemBuilder: (_, r) {
                        final a = filtered[r * 2];
                        final b = r * 2 + 1 < filtered.length ? filtered[r * 2 + 1] : null;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Row(
                            children: [
                              Expanded(
                                child: _GridTile(
                                  word: a,
                                  onPlay: () => widget.onPlayWord(a),
                                  onOpen: () => widget.onOpenWord(a),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: b == null
                                    ? const SizedBox.shrink()
                                    : _GridTile(
                                        word: b,
                                        onPlay: () => widget.onPlayWord(b),
                                        onOpen: () => widget.onOpenWord(b),
                                      ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                SliverToBoxAdapter(child: SizedBox(height: bottom)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Large featured card matching DgnJNzVGDZZ slide 1 left map preview card:
/// top-left pill, two stacked top-right round buttons, bottom floating bar.
class _FeaturedCard extends StatelessWidget {
  const _FeaturedCard({
    super.key,
    required this.word,
    required this.total,
    required this.onPlay,
    required this.onOpen,
    required this.onMeanings,
  });

  final Word word;
  final int total;
  final VoidCallback onPlay;
  final VoidCallback onOpen;
  final VoidCallback onMeanings;

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: const [
            BoxShadow(color: Color(0x14000000), blurRadius: 20, offset: Offset(0, 8)),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: GestureDetector(
            onTap: onOpen,
            child: SizedBox(
              height: 236,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(kTrendV2LibraryMap, fit: BoxFit.cover),
                  Positioned(
                    left: 12,
                    top: 12,
                    child: T2GlassPill('$total words · featured', icon: Icons.route_rounded),
                  ),
                  Positioned(
                    right: 12,
                    top: 12,
                    child: Column(
                      children: [
                        T2GlassCircle(icon: Icons.layers_outlined, size: 36, onTap: onMeanings),
                        const SizedBox(height: 8),
                        T2GlassCircle(icon: Icons.my_location_rounded, size: 36, onTap: onPlay),
                      ],
                    ),
                  ),
                  // Bottom floating frosted white glass pill card (exact DgnJNzVGDZZ slide 1)
                  Positioned(
                    left: 10,
                    right: 10,
                    bottom: 10,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(10, 9, 10, 9),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            color: const Color(0xDCFFFFFF),
                            border: Border.all(color: Colors.white, width: 1),
                            boxShadow: const [
                              BoxShadow(color: Color(0x1A000000), blurRadius: 14, offset: Offset(0, 4)),
                            ],
                          ),
                          child: Row(
                            children: [
                              ClipOval(
                                child: Image.asset(
                                  kTrendV2Rec1,
                                  width: 40,
                                  height: 40,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      word.word.toUpperCase(),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(color: Color(0xFF18181B), fontSize: 15, fontWeight: FontWeight.w700),
                                    ),
                                    const SizedBox(height: 2),
                                    const Text(
                                      '2 min · 3 stages · Tap to play',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: T2.body,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              T2GlassCircle(icon: Icons.north_east_rounded, size: 38, dark: true, onTap: onPlay),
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
        ),
      );
}

/// "Recommended for you" horizontal full-bleed photo card matching DgnJNzVGDZZ slide 1:
/// top-left frosted glass pills, top-right frosted star pill, bottom dark scrim + white title + orange ↗ button.
class _RecCard extends StatelessWidget {
  const _RecCard({
    required this.word,
    required this.photo,
    required this.onPlay,
    required this.onOpen,
  });
  final Word word;
  final String photo;
  final VoidCallback onPlay;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 244,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            boxShadow: const [
              BoxShadow(color: Color(0x18000000), blurRadius: 16, offset: Offset(0, 6)),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: GestureDetector(
              onTap: onOpen,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(photo, fit: BoxFit.cover),
                  const Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x18000000), Color(0x1A000000), Color(0xCC0D1117)],
                          stops: [0.0, 0.45, 1.0],
                        ),
                      ),
                    ),
                  ),
                  const Positioned(
                    left: 10,
                    top: 10,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        T2GlassPill('Shabdapathy', overPhoto: true),
                        SizedBox(width: 6),
                        T2GlassPill('2 min', overPhoto: true),
                      ],
                    ),
                  ),
                  const Positioned(
                    right: 10,
                    top: 10,
                    child: T2GlassPill('4.9', icon: Icons.star_rounded, light: true),
                  ),
                  Positioned(
                    left: 12,
                    right: 10,
                    bottom: 10,
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                word.word.toUpperCase(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Colors.white, fontSize: 15.5, fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 2),
                              const Text(
                                '2 min · 3 stages',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: Color(0xD9FFFFFF), fontSize: 11.5),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        T2Round(icon: Icons.north_east_rounded, size: 36, orange: true, onTap: onPlay),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}

class _GridTile extends StatelessWidget {
  const _GridTile({required this.word, required this.onPlay, required this.onOpen});
  final Word word;
  final VoidCallback onPlay;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => T2Box(
        radius: 20,
        padding: const EdgeInsets.all(10),
        onTap: onOpen,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 1.08,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  const ClipRRect(borderRadius: BorderRadius.all(Radius.circular(14)), child: T2LightArt(size: 78, align: Alignment.center)),
                  Positioned(
                    right: 7,
                    bottom: 7,
                    child: T2Round(icon: Icons.play_arrow_rounded, size: 32, light: true, onTap: onPlay),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text(
              word.word.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: T2.title,
            ),
            const SizedBox(height: 2),
            const Text('2 min · audio', style: T2.body, maxLines: 1, overflow: TextOverflow.ellipsis),
          ],
        ),
      );
}
