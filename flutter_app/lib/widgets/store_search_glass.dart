import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import 'word_poster_art.dart';

/// One row in the Store search suggestion panel.
class StoreSuggestion {
  const StoreSuggestion({
    required this.word,
    required this.subtitle,
    required this.onTap,
  });

  final String word;
  final String subtitle;
  final VoidCallback onTap;
}

/// A word's own artwork in the Store word-card style: the word's atmospheric
/// blurred photograph with fanned mini-cards in a frosted glass pocket.
/// Never a broken image.
class StoreWordArtwork extends StatelessWidget {
  const StoreWordArtwork({super.key, required this.word});

  final String word;

  @override
  Widget build(BuildContext context) => WordPosterArt(word: word);
}

/// Frosted liquid-glass panel of live Store search suggestions, shown
/// right below the search bar while it is focused or has text.
class StoreSearchGlassPanel extends StatelessWidget {
  const StoreSearchGlassPanel({
    super.key,
    required this.title,
    required this.items,
  });

  final String title;
  final List<StoreSuggestion> items;

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.14),
              blurRadius: 32,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 26, sigmaY: 26),
            child: Container(
              key: const ValueKey('store-search-glass'),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withValues(alpha: 0.42),
                    Colors.white.withValues(alpha: 0.24),
                  ],
                ),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.85),
                  width: 1.2,
                ),
              ),
              padding: const EdgeInsets.fromLTRB(12, 12, 8, 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 0, 4, 6),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 180),
                      child: Align(
                        key: ValueKey(title),
                        alignment: Alignment.centerLeft,
                        child: Text(
                          title,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.2,
                            color: Color(0xFF5B5B64),
                          ),
                        ),
                      ),
                    ),
                  ),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    transitionBuilder: (child, anim) => FadeTransition(
                      opacity: anim,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, 0.04),
                          end: Offset.zero,
                        ).animate(anim),
                        child: child,
                      ),
                    ),
                    child: Column(
                      key: ValueKey(items.map((e) => e.word).join('|')),
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var i = 0; i < items.length; i++)
                          _SuggestionRow(item: items[i], last: i == items.length - 1),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SuggestionRow extends StatelessWidget {
  const _SuggestionRow({required this.item, required this.last});

  final StoreSuggestion item;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: item.onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          child: Row(
            children: [
              ClipOval(
                child: Image.asset(
                  const [
                    'assets/player_entry/orb_calm.png',
                    'assets/player_entry/orb_clarity.png',
                    'assets/player_entry/orb_evening.png',
                    'assets/images/update_orb_coral.png',
                    'assets/images/update_orb_lavender.png',
                    'assets/images/update_orb_teal.png',
                  ][item.word.hashCode.abs() % 6],
                  width: 46,
                  height: 46,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      item.word,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF17171C),
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF5B5B64),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded,
                  size: 22, color: Color(0xFF6E6E78)),
              const SizedBox(width: 4),
            ],
          ),
        ),
      ),
    );
  }
}
