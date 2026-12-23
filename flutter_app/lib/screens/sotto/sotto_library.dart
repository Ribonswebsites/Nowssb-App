/// Sotto Dark Sound Library — pure #000000 pitch-black canvas with iOS 26
/// Liquid Glass search pill, sliding filter pills, and luminous word cards.
library;

import 'package:flutter/material.dart';

import '../../data/app_haptics.dart';
import '../../data/models.dart';
import '../../shell/nav_shell.dart' show NavClearance;
import 'sotto_kit.dart';

class SottoLibrary extends StatefulWidget {
  const SottoLibrary({
    super.key,
    required this.words,
    required this.chips,
    required this.chip,
    required this.onChip,
    required this.onPlayWord,
    required this.onOpenWord,
    required this.embedded,
    required this.onBack,
  });

  final List<Word> words;
  final List<String> chips;
  final String chip;
  final ValueChanged<String> onChip;
  final ValueChanged<Word> onPlayWord;
  final ValueChanged<Word> onOpenWord;
  final bool embedded;
  final VoidCallback onBack;

  @override
  State<SottoLibrary> createState() => _SottoLibraryState();
}

class _SottoLibraryState extends State<SottoLibrary> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final navClear = NavClearance.of(context);
    final q = _query.trim().toLowerCase();
    final filtered = q.isEmpty
        ? widget.words
        : widget.words
            .where((w) =>
                w.word.toLowerCase().contains(q) ||
                w.deva.toLowerCase().contains(q) ||
                w.meaning.toLowerCase().contains(q))
            .toList();

    return ColoredBox(
      key: const ValueKey('sotto-library'),
      color: kSottoBg,
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            20,
            12,
            20,
            (navClear > 0 ? navClear : 104) + 20,
          ),
          children: [
            Row(
              children: [
                if (!widget.embedded) ...[
                  GestureDetector(
                    onTap: widget.onBack,
                    child: LiquidGlassSurface(
                      radius: 999,
                      blur: 24,
                      tint: const Color(0x8814161D),
                      child: const SizedBox(
                        width: 40,
                        height: 40,
                        child: Icon(Icons.west_rounded,
                            color: kSottoWhite, size: 18),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                const Expanded(
                  child: Text(
                    'Sound Library',
                    style: TextStyle(
                      color: kSottoWhite,
                      fontSize: 28,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.6,
                    ),
                  ),
                ),
                SottoDotMatrixText(
                  '${filtered.length}',
                  dotSize: 2.2,
                  dotGap: 1.0,
                  charGap: 4,
                  color: kSottoMuted,
                  glow: false,
                ),
              ],
            ),
            const SizedBox(height: 16),
            LiquidGlassSurface(
              radius: 999,
              blur: 28,
              tint: const Color(0x73141720),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
              child: TextField(
                controller: _search,
                onChanged: (v) => setState(() => _query = v),
                style: const TextStyle(color: kSottoWhite, fontSize: 14.5),
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  icon: Icon(Icons.search_rounded, color: kSottoMuted, size: 20),
                  hintText: 'Search words & sounds...',
                  hintStyle: TextStyle(color: kSottoMuted, fontSize: 14.5),
                ),
              ),
            ),
            const SizedBox(height: 14),
            if (widget.chips.isNotEmpty)
              SizedBox(
                height: 38,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: widget.chips.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, i) {
                    final c = widget.chips[i];
                    final active = c == widget.chip;
                    return GestureDetector(
                      onTap: () {
                        AppHaptics.selection();
                        widget.onChip(c);
                      },
                      child: LiquidGlassSurface(
                        radius: 999,
                        blur: 20,
                        elevated: false,
                        tint: active
                            ? const Color(0x38FFFFFF)
                            : const Color(0x6612151C),
                        topLeftRim: active
                            ? const Color(0x99FFFFFF)
                            : const Color(0x33FFFFFF),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: Text(
                          c,
                          style: TextStyle(
                            color: active ? Colors.white : kSottoMuted,
                            fontSize: 13,
                            fontWeight:
                                active ? FontWeight.w600 : FontWeight.w400,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            const SizedBox(height: 18),
            for (final w in filtered.take(30)) ...[
              GestureDetector(
                onTap: () {
                  AppHaptics.selection();
                  widget.onPlayWord(w);
                },
                child: LiquidGlassSurface(
                  radius: 22,
                  blur: 22,
                  elevated: false,
                  tint: const Color(0x6613161E),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Color(0xFFE52267),
                              Color(0xFF3E56C4),
                            ],
                          ),
                          border: Border.all(color: const Color(0x55FFFFFF)),
                        ),
                        child: const Icon(
                          Icons.play_arrow_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              w.word,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: kSottoWhite,
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (w.deva.isNotEmpty || w.meaning.isNotEmpty)
                              Text(
                                w.deva.isNotEmpty ? w.deva : w.meaning,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: kSottoMuted,
                                  fontSize: 12.5,
                                ),
                              ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Open word',
                        icon: const Icon(Icons.chevron_right_rounded,
                            color: kSottoMuted),
                        onPressed: () => widget.onOpenWord(w),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }
}
