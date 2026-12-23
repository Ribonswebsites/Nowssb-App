/// Saved words — the quick library opened from the clock.
///
/// These are words the listener saved. Nothing here is a download.
library;

import 'package:nowssb/widgets/nowssb_icon.dart';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/content.dart';
import '../data/models.dart';
import '../data/word_art.dart';
import '../theme/player_aura.dart';
import 'player_settings.dart';
import 'practice_player.dart';
import '../admin/layout/page_block.dart';
import '../admin/template/editable.dart';

class SavedWordsScreen extends StatefulWidget {
  const SavedWordsScreen({super.key});

  @override
  State<SavedWordsScreen> createState() => _SavedWordsScreenState();
}

class _SavedWordsScreenState extends State<SavedWordsScreen> {
  static const _likedWordsKey = 'nwsb_liked_words';
  List<Word> _saved = const [];
  var _ready = false;

  @override
  void initState() {
    super.initState();
    WordArt.instance.addListener(_onArt);
    _load();
  }

  void _onArt() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    WordArt.instance.removeListener(_onArt);
    super.dispose();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final names =
        (prefs.getStringList(_likedWordsKey) ?? const <String>[]).toSet();
    final library = ContentStore.instance.library;
    final saved = <Word>[
      for (final word in library)
        if (names.contains(word.word)) word,
    ];
    if (!mounted) return;
    setState(() {
      _saved = saved;
      _ready = true;
    });
  }

  /// Up to five library words the person hasn't saved, listed under a
  /// "Suggested" header; they are not counted or played as saved words.
  List<Word> _suggested() {
    final have = _saved.map((w) => w.word).toSet();
    return [
      for (final word in ContentStore.instance.library)
        if (!have.contains(word.word)) word,
    ].take(5).toList();
  }

  List<Word> _rows() => [..._saved, ..._suggested()];

  static const _arts = <String>[
    'assets/store/nowssb-store-mark.png',
    'assets/store/nowssb-store-mark.png',
    'assets/store/nowssb-store-mark.png',
    'assets/store/nowssb-store-mark.png',
    'assets/store/nowssb-store-mark.png',
    'assets/store/nowssb-store-mark.png',
    'assets/store/nowssb-store-mark.png',
  ];

  static const _backs = <Color>[
    Color(0xFFE07A32),
    Color(0xFF7C4DFF),
    Color(0xFF2EC4B6),
    Color(0xFFE85D9A),
    Color(0xFFD4A017),
    Color(0xFF3D8BDB),
    Color(0xFF2D6A4F),
  ];

  Widget _thumb(Word word, int i) {
    final fallback = word.img.startsWith('assets/') || word.img.startsWith('http')
        ? word.img
        : _arts[i % _arts.length];
    final asset = WordArt.instance.imageFor(word.word, fallback);
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: 52,
        height: 52,
        child: ColoredBox(
          color: _backs[i % _backs.length],
          child: Padding(
            padding: const EdgeInsets.all(2),
            child: EditableImage.asset(
              asset,
              fit: BoxFit.contain,
              alignment: Alignment.bottomCenter,
              word: word.word,
              errorBuilder: (_, __, ___) =>
                  const ColoredBox(color: Color(0xFF1A1A1A)),
              slot: 'saved_words.SavedWordsScreen',
            ),
          ),
        ),
      ),
    );
  }

  void _open(List<Word> words) {
    if (words.isEmpty) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PracticePlayerScreen(
          words: words,
          title: 'Saved words',
          showIntro: false,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Shared player shell — same as Music Player Settings.
    return PlayerAuraPage(
      slot: 'saved_words.SavedWordsScreen',
      title: 'LIBRARY',
      titleSize: 34,
      subtitle: _ready ? '${_saved.length} WORDS · SAVED' : 'SAVED WORDS',
      actions: [
        IconButton(
          onPressed: () => Navigator.maybePop(context),
          tooltip: 'Back to the player',
          icon: const IconlyIcon(Icons.schedule_rounded, color: Colors.white),
        ),
        IconButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const PlayerSettingsScreen(),
            ),
          ),
          tooltip: 'Player settings',
          icon: const IconlyIcon(Icons.settings_outlined, color: Colors.white),
        ),
      ],
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: PageBlock(
              pageId: 'saved',
              title: 'Saved words',
              child: !_ready
                ? const SizedBox.shrink()
                : Builder(
                    builder: (context) {
                      final rows = _rows();
                      if (rows.isEmpty) {
                        return const Center(
                          child: Padding(
                            padding: EdgeInsets.all(28),
                            child: EditableLabel(
                              'saved_words.SavedWordsScreen',
                              'No saved words yet. Save a word from the player and it stays in this library.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  color: Color(0xB3FFFFFF), height: 1.4),
                            ),
                          ),
                        );
                      }
                      final savedCount = _saved.length;
                      final hasSuggested = rows.length > savedCount;
                      return ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                        itemCount: rows.length + (hasSuggested ? 1 : 0),
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          if (hasSuggested && index == savedCount) {
                            return const Padding(
                              padding: EdgeInsets.only(top: 10, left: 4),
                              child: EditableLabel(
                                'saved_words.SavedWordsScreen',
                                'SUGGESTED',
                                style: TextStyle(color: Color(0x88FFFFFF), fontSize: 11, letterSpacing: 1.6, fontWeight: FontWeight.w600),
                              ),
                            );
                          }
                          final i = hasSuggested && index > savedCount ? index - 1 : index;
                          final word = rows[i];
                          return Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: () => _open(i < savedCount ? _saved : [word]),
                              borderRadius: BorderRadius.circular(12),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    vertical: 6, horizontal: 4),
                                child: Row(
                                  children: [
                                    _thumb(word, i),
                                    const SizedBox(width: 10),
                                    Container(
                                      width: 1,
                                      height: 36,
                                      color: const Color(0x33FFFFFF),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            word.word,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 16,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          Text(
                                            word.origin.isEmpty
                                                ? 'NATURAL ORIGIN'
                                                : word.origin.toUpperCase(),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: Color(0x88FFFFFF),
                                              fontSize: 11,
                                              letterSpacing: 1.2,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
            ),
          ),
          if (_ready && _saved.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: const Color(0xB312161C),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: const Color(0x40FFFFFF)),
                    ),
                    child: InkWell(
                      onTap: () => _open(_saved),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(10, 8, 12, 8),
                        child: Row(
                          children: [
                            _thumb(_saved.first, 0),
                            const SizedBox(width: 10),
                            Container(
                              width: 1,
                              height: 32,
                              color: const Color(0x33FFFFFF),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _saved.first.word.toUpperCase(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 1.1,
                                    ),
                                  ),
                                  Text(
                                    _saved.first.origin.isEmpty
                                        ? 'NATURAL ORIGIN'
                                        : _saved.first.origin.toUpperCase(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Color(0x88FFFFFF),
                                      fontSize: 10,
                                      letterSpacing: 1.1,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const IconlyIcon(Icons.skip_previous_rounded,
                                color: Colors.white, size: 26),
                            const SizedBox(width: 4),
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border:
                                    Border.all(color: Colors.white, width: 1.6),
                              ),
                              child: const IconlyIcon(Icons.play_arrow_rounded,
                                  color: Colors.white, size: 22),
                            ),
                            const SizedBox(width: 4),
                            const IconlyIcon(Icons.skip_next_rounded,
                                color: Colors.white, size: 26),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
