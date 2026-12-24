/// Saved words — the quick library opened from the clock.
///
/// These are words the listener saved. Nothing here is a download.
library;

import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:nowssb/widgets/nowssb_icon.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../admin/layout/page_block.dart';
import '../admin/template/editable.dart';
import '../data/content.dart';
import '../data/models.dart';
import '../data/word_art.dart';
import 'player_settings.dart';
import 'practice_player.dart';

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

  Widget _stackedWordTile(String rawWord) {
    final clean = rawWord.trim().toUpperCase();
    final mid = (clean.length / 2).ceil();
    final compact = clean.length <= 7
        ? clean
        : '${clean.substring(0, mid)}\n${clean.substring(mid)}';
    return Container(
      width: 52,
      height: 52,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFF050608),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: const Color(0x28FFFFFF)),
      ),
      alignment: Alignment.center,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          compact,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.6,
            height: 0.96,
          ),
        ),
      ),
    );
  }

  Widget _thumb(Word word) {
    final hasRealImg = (word.img.startsWith('assets/') || word.img.startsWith('http')) &&
        !word.img.contains('nowssb-store-mark');
    final asset = hasRealImg ? WordArt.instance.imageFor(word.word, word.img) : '';
    if (asset.isEmpty || asset.contains('nowssb-store-mark')) {
      return _stackedWordTile(word.word);
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(13),
      child: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color: const Color(0xFF050608),
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: const Color(0x24FFFFFF)),
        ),
        child: EditableImage.asset(
          asset,
          fit: BoxFit.cover,
          alignment: Alignment.center,
          word: word.word,
          errorBuilder: (_, __, ___) => _stackedWordTile(word.word),
          slot: 'saved_words.SavedWordsScreen',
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

  Widget _circleAction({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0x14FFFFFF),
              border: Border.all(color: const Color(0x24FFFFFF)),
            ),
            alignment: Alignment.center,
            child: IconlyIcon(icon, color: Colors.white, size: 19),
          ),
        ),
      ),
    );
  }

  Widget _wordGroupCard({
    required String sectionLabel,
    required List<Word> words,
    required List<Word> playQueue,
    required int queueOffset,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
            child: Text(
              sectionLabel,
              style: const TextStyle(
                color: Color(0x88FFFFFF),
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.5,
              ),
            ),
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF0C0F16),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: const Color(0x1CFFFFFF)),
                ),
                child: Column(
                  children: [
                    for (var i = 0; i < words.length; i++) ...[
                      if (i > 0)
                        const Divider(
                          height: 1,
                          thickness: 1,
                          indent: 76,
                          endIndent: 16,
                          color: Color(0x12FFFFFF),
                        ),
                      _wordRow(
                        words[i],
                        onTap: () {
                          final idx = queueOffset + i;
                          _open([
                            ...playQueue.sublist(idx),
                            ...playQueue.sublist(0, idx),
                          ]);
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _wordRow(Word word, {required VoidCallback onTap}) {
    final origin = word.origin.isEmpty
        ? 'NATURAL ORIGIN'
        : word.origin.toUpperCase();
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            _thumb(word),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    word.word,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    origin,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0x88FFFFFF),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.1,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0x10FFFFFF),
                border: Border.all(color: const Color(0x18FFFFFF)),
              ),
              alignment: Alignment.center,
              child: const IconlyIcon(
                Icons.play_arrow_rounded,
                color: Colors.white,
                size: 18,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final suggested = _suggested();
    final rows = _rows();
    final countLabel = _ready
        ? '${_saved.length} ${_saved.length == 1 ? 'word' : 'words'} saved'
        : 'Saved words';

    return Scaffold(
      backgroundColor: const Color(0xFF06080D),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0.0, -0.85),
            radius: 1.25,
            colors: [Color(0xFF121622), Color(0xFF07090E), Color(0xFF050608)],
            stops: [0.0, 0.55, 1.0],
          ),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                child: Row(
                  children: [
                    _circleAction(
                      icon: Icons.arrow_back_rounded,
                      tooltip: 'Back',
                      onTap: () => Navigator.maybePop(context),
                    ),
                    const Spacer(),
                    _circleAction(
                      icon: Icons.schedule_rounded,
                      tooltip: 'Back to the player',
                      onTap: () => Navigator.maybePop(context),
                    ),
                    const SizedBox(width: 10),
                    _circleAction(
                      icon: Icons.settings_outlined,
                      tooltip: 'Player settings',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const PlayerSettingsScreen(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Expanded(
                      child: EditableLabel(
                        'saved_words.SavedWordsScreen',
                        'Library',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 32,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.9,
                          height: 1.05,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0x14FFFFFF),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: const Color(0x20FFFFFF)),
                      ),
                      child: Text(
                        countLabel,
                        style: const TextStyle(
                          color: Color(0xCCFFFFFF),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: PageBlock(
                  pageId: 'saved',
                  title: 'Saved words',
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    children: [
                      if (_saved.isNotEmpty)
                        _wordGroupCard(
                          sectionLabel: 'SAVED',
                          words: _saved,
                          playQueue: rows,
                          queueOffset: 0,
                        ),
                      if (suggested.isNotEmpty)
                        _wordGroupCard(
                          sectionLabel: 'SUGGESTED',
                          words: suggested,
                          playQueue: rows,
                          queueOffset: _saved.length,
                        ),
                      if (rows.isEmpty && _ready)
                        Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0C0F16),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: const Color(0x1CFFFFFF)),
                          ),
                          child: const Text(
                            'Words you like in the player appear here.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Color(0xAAFFFFFF),
                              fontSize: 14,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (_saved.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(22),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                      child: InkWell(
                        onTap: () => _open(_saved),
                        borderRadius: BorderRadius.circular(22),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 11,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xE610131C),
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(color: const Color(0x26FFFFFF)),
                          ),
                          child: Row(
                            children: [
                              _thumb(_saved.first),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      _saved.first.word,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      _saved.first.origin.isEmpty
                                          ? 'NATURAL ORIGIN'
                                          : _saved.first.origin.toUpperCase(),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Color(0x88FFFFFF),
                                        fontSize: 10.5,
                                        letterSpacing: 1.0,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const IconlyIcon(
                                Icons.skip_previous_rounded,
                                color: Colors.white70,
                                size: 24,
                              ),
                              const SizedBox(width: 6),
                              Container(
                                width: 38,
                                height: 38,
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.white,
                                ),
                                alignment: Alignment.center,
                                child: const IconlyIcon(
                                  Icons.play_arrow_rounded,
                                  color: Color(0xFF06080D),
                                  size: 22,
                                ),
                              ),
                              const SizedBox(width: 6),
                              const IconlyIcon(
                                Icons.skip_next_rounded,
                                color: Colors.white70,
                                size: 24,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
