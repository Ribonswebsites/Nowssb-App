/// Sound Library, rebuilt. Glass, orbs, nothing from the old photo grid.
library;

import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../data/content.dart';
import '../../data/models.dart';
import '../practice_player.dart';
import '../word_detail.dart';
import 'ultra_kit.dart';
import '../../widgets/unique_orb.dart';
import '../../theme/grove.dart';
import '../../widgets/top_picks_3d_pages.dart' show TopPicks3dPalette;
import 'ultra_nav.dart';

const _libVariants = [
  OrbVariant.rubyPlum,
  OrbVariant.sageMint,
  OrbVariant.champagnePearl,
  OrbVariant.bronzeJade,
  OrbVariant.oceanRing,
  OrbVariant.aquaBloom,
  OrbVariant.cobaltSwirl,
  OrbVariant.emberSwirl,
  OrbVariant.jadeSwirl,
  OrbVariant.lilacMist,
  OrbVariant.apricotGlow,
  OrbVariant.seaGlass,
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
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          if (groveOn) const Positioned.fill(child: SculptTreeBackdrop()),
          if (!groveOn) Positioned(
            right: -40,
            top: 20,
            child: IgnorePointer(child: SizedBox(key: const ValueKey('library-bg-orb-silver'), width: 250, height: 250, child: Image.asset('assets/images/player_home_orb.png', fit: BoxFit.contain))),
          ),
          if (!groveOn) Positioned(
            left: -50,
            top: 40,
            child: IgnorePointer(child: SizedBox(key: const ValueKey('library-bg-orb-rose'), width: 210, height: 210, child: Image.asset('assets/images/player_home_orb.png', fit: BoxFit.contain))),
          ),
          if (!groveOn) Positioned(
            right: -30,
            top: 340,
            child: IgnorePointer(child: SizedBox(key: const ValueKey('library-bg-orb-indigo'), width: 230, height: 230, child: Image.asset('assets/images/player_home_orb.png', fit: BoxFit.contain))),
          ),
          ListView(
        padding: EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 8, 20, (widget.embedded ? 108 : 28) + bottom),
        children: [
          Row(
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
                child: Text('Library', style: uText(34, FontWeight.w700, height: 1, color: U.ink)),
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
          const SizedBox(height: 14),
              _Glass(
                radius: 26,
                child: SizedBox(
                  height: 48,
                  child: Row(
                    children: [
                      const SizedBox(width: 14),
                      Icon(Icons.search_rounded, size: 20, color: groveOn ? kSculptInk.withValues(alpha: 0.62) : U.muted),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          key: const ValueKey('library-search'),
                          controller: _search,
                          onChanged: (v) => setState(() => _q = v),
                          style: uText(15, FontWeight.w500, color: groveOn ? kSculptInk : U.ink),
                          cursorColor: U.ink,
                          decoration: InputDecoration(
                            hintText: 'Search words',
                            hintStyle: uText(15, FontWeight.w500, color: groveOn ? kSculptInk.withValues(alpha: 0.55) : U.muted),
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
              const SizedBox(height: 12),
              SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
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
                padding: const EdgeInsets.fromLTRB(2, 14, 2, 8),
                child: Text(
                  shown.isEmpty ? 'No words' : '${shown.length} words',
                  style: uText(13, FontWeight.w600, color: U.ink),
                ),
              ),
              if (shown.isEmpty)
                const _Glass(
                  child: Text(
                    'Nothing in this filter. Try another word or All.',
                  ),
                )
              else
                for (var i = 0; i < shown.length; i++) ...[
                  _WordGlass(
                    word: shown[i],
                    slot: i,
                    variant: _libVariants[i % _libVariants.length],
                    onOpen: () => _push(WordDetail(word: shown[i])),
                    onPlay: () => _push(PracticePlayerScreen(
                      words: [shown[i]],
                      title: shown[i].word,
                    )),
                  ),
                  const SizedBox(height: 10),
                ],
            ],
          ),
        ],
      ),
    );
  }
}

class _LibraryOrb extends StatelessWidget {
  const _LibraryOrb(this.variant, this.size);
  final OrbVariant variant;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: ClipOval(
        child: Stack(
          fit: StackFit.expand,
          children: [
            UniqueOrb(variant: variant),
          ],
        ),
      ),
    );
  }
}

class _WordGlass extends StatelessWidget {
  const _WordGlass({
    required this.word,
    this.slot = 0,
    required this.variant,
    required this.onOpen,
    required this.onPlay,
  });

  final Word word;
  final int slot;
  final OrbVariant variant;
  final VoidCallback onOpen;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    if (groveOn) {
      return SculptRowCard(
        plant: sculptPlantAt(slot, offset: 6),
        onTap: onOpen,
        minHeight: 88,
        child: Row(
          children: [
            Expanded(
              child: Text(
                word.word,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: uText(18, FontWeight.w600, color: TopPicks3dPalette.creamSoft, spacing: -0.2),
              ),
            ),
            const SizedBox(width: 10),
            SculptActionTile(
              size: 48,
              onTap: onPlay,
              child: const Icon(Icons.play_arrow_rounded, color: TopPicks3dPalette.ink, size: 26),
            ),
          ],
        ),
      );
    }
    return _Glass(
      onTap: onOpen,
      child: Row(
        children: [
          ClipOval(
            child: SizedBox(
              width: 54,
              height: 54,
              child: UniqueOrb(variant: variant),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              word.word,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: uText(17, FontWeight.w700),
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
        decoration: groveOn
            ? sculptWhiteDecoration(radius: 20, active: selected)
            : BoxDecoration(
                color: selected ? U.ink : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: selected ? U.ink : const Color(0xFFE6E6EA),
                ),
              ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: uText(
            13.5,
            groveOn && selected ? FontWeight.w800 : FontWeight.w600,
            color: groveOn ? kSculptInk : (selected ? Colors.white : U.ink),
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
      child: Text(label, style: uText(13.5, FontWeight.w700, color: groveOn ? kSculptInk : U.ink)),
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
    if (groveOn) {
      final box = Container(
        decoration: sculptWhiteDecoration(radius: radius),
        padding: padding,
        child: DefaultTextStyle.merge(
          style: const TextStyle(color: kSculptInk),
          child: child,
        ),
      );
      if (onTap == null) return box;
      return GestureDetector(onTap: onTap, child: box);
    }
    final box = ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: const Color(0xFFF2F2F4)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0F000000),
                blurRadius: 18,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
    if (onTap == null) return box;
    return GestureDetector(onTap: onTap, child: box);
  }
}
