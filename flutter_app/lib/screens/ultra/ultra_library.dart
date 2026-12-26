/// Sound Library, rebuilt. Glass, orbs, nothing from the old photo grid.
library;

import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../data/content.dart';
import '../../data/models.dart';
import '../practice_player.dart';
import '../word_detail.dart';
import 'ultra_kit.dart';

const _orbs = [
  'assets/player_entry/orb_evening.png',
  'assets/player_entry/orb_calm.png',
  'assets/player_entry/orb_clarity.png',
  'assets/images/update_orb_lavender.png',
  'assets/images/update_orb_coral.png',
  'assets/images/earn_orb_amber.jpg',
];

class UltraLibrary extends StatefulWidget {
  const UltraLibrary({super.key, this.embedded = true});
  final bool embedded;

  @override
  State<UltraLibrary> createState() => _UltraLibraryState();
}

class _UltraLibraryState extends State<UltraLibrary> {
  final _search = TextEditingController();
  String _q = '';
  String _filter = 'All';

  @override
  void initState() {
    super.initState();
    ContentStore.instance.addListener(_refresh);
  }

  @override
  void dispose() {
    ContentStore.instance.removeListener(_refresh);
    _search.dispose();
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  List<Word> _shown(List<Word> all) {
    final q = _q.trim().toLowerCase();
    return all.where((w) {
      if (_filter != 'All' && !w.categories.contains(_filter)) return false;
      if (q.isEmpty) return true;
      return w.word.toLowerCase().contains(q) ||
          w.meaning.toLowerCase().contains(q) ||
          w.deva.contains(q);
    }).toList();
  }

  void _push(Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final all = ContentStore.instance.library;
    final cats = <String>{
      for (final w in all) ...w.categories,
    }.where((c) => c.trim().isNotEmpty).take(8).toList();
    final shown = _shown(all);
    final bottom = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      key: const ValueKey('ultra-library'),
      backgroundColor: const Color(0xFFF3F1EE),
      body: Stack(
        children: [
          const Positioned(
            top: -40,
            right: -30,
            child: _Orb('assets/player_entry/orb_evening.png', 200),
          ),
          const Positioned(
            top: 220,
            left: -70,
            child: _Orb('assets/player_entry/orb_calm.png', 160),
          ),
          const Positioned(
            bottom: 40,
            right: -40,
            child: _Orb('assets/images/update_orb_lavender.png', 180),
          ),
          SafeArea(
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 16, 0),
                  child: Row(
                    children: [
                      if (!widget.embedded)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: _GlassCircle(
                            icon: Icons.arrow_back_rounded,
                            tooltip: 'Back',
                            onTap: () => Navigator.of(context).maybePop(),
                          ),
                        ),
                      Expanded(
                        child: Text('Library', style: uText(34, FontWeight.w700, height: 1)),
                      ),
                      _GlassPill(
                        key: const ValueKey('library-play-all'),
                        label: 'Play all',
                        onTap: shown.isEmpty
                            ? null
                            : () => _push(PracticePlayerScreen(
                                  words: shown,
                                  title: 'Sound Library',
                                )),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: _Glass(
                    radius: 26,
                    child: SizedBox(
                      height: 48,
                      child: Row(
                        children: [
                          const SizedBox(width: 14),
                          const Icon(Icons.search_rounded, size: 20, color: U.muted),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              key: const ValueKey('library-search'),
                              controller: _search,
                              onChanged: (v) => setState(() => _q = v),
                              style: uText(15, FontWeight.w500),
                              cursorColor: U.ink,
                              decoration: InputDecoration(
                                hintText: 'Search words',
                                hintStyle: uText(15, FontWeight.w500, color: U.muted),
                                border: InputBorder.none,
                                isCollapsed: true,
                              ),
                            ),
                          ),
                          if (_q.isNotEmpty)
                            IconButton(
                              onPressed: () {
                                _search.clear();
                                setState(() => _q = '');
                              },
                              icon: const Icon(Icons.close_rounded, size: 18),
                            )
                          else
                            const SizedBox(width: 8),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 40,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    children: [
                      for (final label in ['All', ...cats]) ...[
                        _FilterChip(
                          label: label,
                          selected: label == _filter,
                          onTap: () => setState(() => _filter = label),
                        ),
                        const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 14, 22, 8),
                  child: Text(
                    shown.isEmpty ? 'No words' : '${shown.length} words',
                    style: uText(13, FontWeight.w600, color: U.muted),
                  ),
                ),
                Expanded(
                  child: shown.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 20),
                          child: _Glass(
                            child: Text(
                              'Nothing in this filter. Try another word or All.',
                            ),
                          ),
                        )
                      : ListView.separated(
                          padding: EdgeInsets.fromLTRB(
                            20,
                            0,
                            20,
                            (widget.embedded ? 108 : 28) + bottom,
                          ),
                          itemCount: shown.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 10),
                          itemBuilder: (_, i) {
                            final w = shown[i];
                            return _WordGlass(
                              word: w,
                              orb: _orbs[i % _orbs.length],
                              onOpen: () => _push(WordDetail(word: w)),
                              onPlay: () => _push(PracticePlayerScreen(
                                words: [w],
                                title: w.word,
                              )),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WordGlass extends StatelessWidget {
  const _WordGlass({
    required this.word,
    required this.orb,
    required this.onOpen,
    required this.onPlay,
  });

  final Word word;
  final String orb;
  final VoidCallback onOpen;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    return _Glass(
      onTap: onOpen,
      child: Row(
        children: [
          ClipOval(
            child: Image.asset(
              orb,
              width: 54,
              height: 54,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const ColoredBox(
                color: Color(0xFFD8D0E8),
                child: SizedBox(width: 54, height: 54),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  word.word,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: uText(17, FontWeight.w700),
                ),
                if (word.meaning.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    word.meaning,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: uText(13, FontWeight.w500, color: U.muted),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          _GlassCircle(
            icon: Icons.play_arrow_rounded,
            tooltip: 'Practise ${word.word}',
            onTap: onPlay,
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? U.ink : Colors.white.withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? U.ink : Colors.white.withValues(alpha: 0.9),
          ),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: uText(
            13.5,
            FontWeight.w600,
            color: selected ? Colors.white : U.ink,
          ),
        ),
      ),
    );
  }
}

class _GlassPill extends StatelessWidget {
  const _GlassPill({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return _Glass(
      onTap: onTap,
      radius: 22,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Text(label, style: uText(13.5, FontWeight.w700)),
    );
  }
}

class _GlassCircle extends StatelessWidget {
  const _GlassCircle({
    required this.icon,
    required this.onTap,
    required this.tooltip,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: _Glass(
        onTap: onTap,
        radius: 22,
        padding: const EdgeInsets.all(8),
        child: Icon(icon, size: 22, color: U.ink),
      ),
    );
  }
}

class _Glass extends StatelessWidget {
  const _Glass({
    required this.child,
    this.onTap,
    this.radius = 24,
    this.padding = const EdgeInsets.fromLTRB(12, 12, 12, 12),
  });

  final Widget child;
  final VoidCallback? onTap;
  final double radius;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final box = ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: Colors.white.withValues(alpha: 0.9)),
          ),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
    if (onTap == null) return box;
    return GestureDetector(onTap: onTap, child: box);
  }
}

class _Orb extends StatelessWidget {
  const _Orb(this.asset, this.size);
  final String asset;
  final double size;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Image.asset(
        asset,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
      ),
    );
  }
}
