/// Saved words — the quick library opened from the clock.
///
/// These are words the listener saved. Nothing here is a download.
library;

import 'package:flutter/material.dart';
import 'package:nowssb/widgets/nowssb_icon.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../admin/layout/page_block.dart';
import '../admin/template/editable.dart';
import '../data/content.dart';
import '../data/settings.dart';
import '../theme/grove.dart';
import '../data/models.dart';
import '../data/word_art.dart';
import 'player_settings.dart';
import 'practice_player.dart';
import 'ultra/ultra_kit.dart';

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
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: const Color(0xFF111111),
        borderRadius: BorderRadius.circular(14),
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
    final hasRealImg =
        (word.img.startsWith('assets/') || word.img.startsWith('http')) &&
            !word.img.contains('nowssb-store-mark');
    final asset =
        hasRealImg ? WordArt.instance.imageFor(word.word, word.img) : '';
    if (asset.isEmpty || asset.contains('nowssb-store-mark')) {
      return _stackedWordTile(word.word);
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        width: 52,
        height: 52,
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
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Color(0x12000000),
                  blurRadius: 12,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: IconlyIcon(icon, color: const Color(0xFF111111), size: 19),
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
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 0, 6, 10),
            child: Text(
              sectionLabel,
              style: uText(
                11,
                FontWeight.w700,
                color: const Color(0xFF77777F),
                spacing: 1.4,
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: groveOn ? kGroveSage : Colors.white,
              borderRadius: BorderRadius.circular(28),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x0A000000),
                  blurRadius: 24,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (var i = 0; i < words.length; i++) ...[
                  if (i > 0)
                    Divider(
                      height: 1,
                      thickness: 1,
                      indent: 80,
                      endIndent: 18,
                      color: groveOn ? const Color(0x33EBE5B9) : Color(0xFFF0F0F3),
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
        ],
      ),
    );
  }

  Widget _wordRow(Word word, {required VoidCallback onTap}) {
    final origin =
        word.origin.isEmpty ? 'NATURAL ORIGIN' : word.origin.toUpperCase();
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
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
                      style: uText(
                        16,
                        FontWeight.w700,
                        color: groveOn ? kGroveCream : const Color(0xFF111111),
                        spacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      origin,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: uText(
                        11,
                        FontWeight.w600,
                        color: groveOn ? kGroveCream : const Color(0xFF77777F),
                        spacing: 1.0,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                width: 34,
                height: 34,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0xFFF2F2F4),
                ),
                alignment: Alignment.center,
                child: const IconlyIcon(
                  Icons.play_arrow_rounded,
                  color: Color(0xFF111111),
                  size: 18,
                ),
              ),
            ],
          ),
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
      backgroundColor: groveOn ? const Color(0xFFF7F6F2) : const Color(0xFFF7F7F7),
      body: Stack(
        children: [
          if (groveOn) const Positioned.fill(child: SculptTreeBackdrop()),
          if (groveOn) const Positioned.fill(child: GroveCornerFoliage()),
          SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 10),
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
              padding: const EdgeInsets.fromLTRB(22, 6, 22, 18),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: EditableLabel(
                      'saved_words.SavedWordsScreen',
                      'Library',
                      style: uText(
                        32,
                        FontWeight.w700,
                        color: const Color(0xFF111111),
                        spacing: -0.9,
                        height: 1.05,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFECECEF),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      countLabel,
                      style: uText(
                        12,
                        FontWeight.w600,
                        color: const Color(0xFF4A4A52),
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
                  padding: const EdgeInsets.fromLTRB(18, 2, 18, 24),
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
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(28),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x0A000000),
                              blurRadius: 24,
                              offset: Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Text(
                          'Words you like in the player appear here.',
                          textAlign: TextAlign.center,
                          style: uText(
                            14,
                            FontWeight.w500,
                            color: const Color(0xFF66666E),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (_saved.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 6, 18, 14),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x14000000),
                        blurRadius: 24,
                        offset: Offset(0, 8),
                      ),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => _open(_saved),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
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
                                    style: uText(
                                      14.5,
                                      FontWeight.w700,
                                      color: const Color(0xFF111111),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _saved.first.origin.isEmpty
                                        ? 'NATURAL ORIGIN'
                                        : _saved.first.origin.toUpperCase(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: uText(
                                      10.5,
                                      FontWeight.w600,
                                      color: const Color(0xFF77777F),
                                      spacing: 1.0,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const IconlyIcon(
                              Icons.skip_previous_rounded,
                              color: Color(0xFF4A4A52),
                              size: 24,
                            ),
                            const SizedBox(width: 6),
                            Container(
                              width: 38,
                              height: 38,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Color(0xFF111111),
                              ),
                              alignment: Alignment.center,
                              child: const IconlyIcon(
                                Icons.play_arrow_rounded,
                                color: Colors.white,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 6),
                            const IconlyIcon(
                              Icons.skip_next_rounded,
                              color: Color(0xFF4A4A52),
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
        ],
      ),
    );
  }
}
