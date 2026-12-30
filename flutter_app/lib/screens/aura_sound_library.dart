/// Player-sheet Sound Library.
///
/// Layout from Instagram Df-CjzkDJOr slides 10 and 8: deep navy with a
/// steel-blue bloom, dotted wordmark, liquid-glass header controls, a thin
/// rolling numeral, stacked hero cards, then collection cards and a floating
/// glass nav. Hero and strip art is each word's own picture. The main Library
/// tab still uses [SoundLibraryScreen].
library;

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../data/app_haptics.dart';
import '../data/content.dart';
import '../data/models.dart';
import '../data/playback_session.dart';
import '../data/practice_progress.dart';
import '../data/word_art.dart';
import '../data/word_photos.dart';
import '../data/word_posters.dart';
import '../widgets/liquid_glass_store_word_box.dart' show kStoreBoxBackgrounds;
import '../widgets/word_poster_art.dart';
import 'notifications_sheet.dart';
import 'practice.dart';
import 'practice_player.dart';
import 'sound_library.dart';
import 'store/request_words.dart';
import 'word_detail.dart';

const _kSans = 'Outfit';
const _kMint = Color(0xFF7ED9C4);
const _kNavy = Color(0xFF050910);

bool _usableWordImage(String? path) {
  final src = path?.trim() ?? '';
  if (src.isEmpty) return false;
  if (src.endsWith('nowssb-store-mark.png')) return false;
  return true;
}

/// The picture the rest of the app already shows for [word].
/// A shared store-mark placeholder is not treated as that word's art.
String? playerLibWordImage(Word word) {
  final uploaded = WordArt.instance.imageOf(word.word);
  if (_usableWordImage(uploaded)) return uploaded!.trim();
  if (_usableWordImage(word.img)) return word.img.trim();
  final poster = wordPosterFor(word.word);
  if (_usableWordImage(poster) && !isLivePoster(poster!)) return poster.trim();
  final photo = wordPhotoFor(word.word);
  if (_usableWordImage(photo)) return photo!.trim();
  return null;
}

/// Photograph the Store card already uses for [word] when no unique file is bundled.
String playerLibWordFallback(Word word) => kStoreBoxBackgrounds[storeMoodIndexFor(word.word)];

class AuraSoundLibraryScreen extends StatefulWidget {
  const AuraSoundLibraryScreen({super.key});

  @override
  State<AuraSoundLibraryScreen> createState() => _AuraSoundLibraryScreenState();
}

class _AuraSoundLibraryScreenState extends State<AuraSoundLibraryScreen> {
  String _chip = 'All';
  int _index = 0;
  late final FixedExtentScrollController _wheel;
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    final start = ContentStore.instance.library.length > 2 ? 1 : 0;
    _index = start;
    _wheel = FixedExtentScrollController(initialItem: start);
    ContentStore.instance.addListener(_onData);
    PracticeProgress.instance.addListener(_onData);
    PlaybackSession.instance.addListener(_onData);
    WordArt.instance.addListener(_onData);
  }

  @override
  void dispose() {
    ContentStore.instance.removeListener(_onData);
    PracticeProgress.instance.removeListener(_onData);
    PlaybackSession.instance.removeListener(_onData);
    WordArt.instance.removeListener(_onData);
    _wheel.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _onData() {
    if (mounted) setState(() {});
  }

  List<Word> get _all => ContentStore.instance.library;

  Map<String, int> _counts() {
    final out = <String, int>{};
    for (final s in PracticeProgress.instance.sessionsSnapshot) {
      final w = '${s['word'] ?? ''}'.trim();
      if (w.isEmpty) continue;
      out[w] = (out[w] ?? 0) + 1;
    }
    return out;
  }

  List<String> _chips(List<Word> all) {
    final cats = <String>{};
    for (final w in all) {
      cats.addAll(w.categories);
    }
    final sorted = cats.toList()..sort();
    return ['All', 'Currently Playing', 'My Words', 'Purchased', ...sorted];
  }

  List<Word> _chosen(List<Word> all) {
    final counts = _counts();
    List<Word> practiced() {
      final list = all.where((w) => (counts[w.word] ?? 0) > 0).toList()
        ..sort((a, b) => (counts[b.word] ?? 0).compareTo(counts[a.word] ?? 0));
      return list;
    }

    switch (_chip) {
      case 'All':
        return all;
      case 'Currently Playing':
        final live = practiced();
        if (PlaybackSession.instance.word != null) {
          final current = PlaybackSession.instance.word!;
          final rest = live.where((w) => w.key != current.key && w.word != current.word);
          return [current, ...rest];
        }
        return live.isNotEmpty ? live.take(8).toList() : all.take(1).toList();
      case 'My Words':
        return practiced();
      case 'Purchased':
        return all.where((w) => w.price == 0).toList();
      default:
        return all.where((w) => w.categories.contains(_chip)).toList();
    }
  }

  List<Word> _stripWords(List<Word> all, String filter) {
    final pool = switch (filter) {
      'All' => all,
      'My Words' => _chosen(all),
      _ => all.where((w) => w.categories.contains(filter)).toList(),
    };
    if (pool.isEmpty) return all.take(3).toList();
    return pool.take(3).toList();
  }

  List<_Collection> _collections(List<Word> all) {
    final counts = <String, int>{};
    for (final w in all) {
      for (final c in w.categories) {
        counts[c] = (counts[c] ?? 0) + 1;
      }
    }
    final ranked = counts.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final out = <_Collection>[
      for (final e in ranked.take(2))
        _Collection(title: e.key, count: e.value, filter: e.key),
    ];
    if (out.isEmpty) {
      out.add(_Collection(title: 'Library', count: all.length, filter: 'All'));
    }
    if (out.length == 1) {
      final mine = _counts().length;
      out.add(_Collection(title: 'My Words', count: mine, filter: 'My Words'));
    }
    return out;
  }

  void _select(int i, int length) {
    if (length <= 0) return;
    final next = i.clamp(0, length - 1);
    if (next == _index) return;
    setState(() => _index = next);
    if (_wheel.hasClients && _wheel.selectedItem != next) {
      _wheel.animateToItem(next, duration: const Duration(milliseconds: 280), curve: Curves.easeOutCubic);
    }
  }

  void _applyFilter(String chip, {bool jumpWheel = true}) {
    setState(() {
      _chip = chip;
      _index = 0;
    });
    if (jumpWheel && _wheel.hasClients) _wheel.jumpToItem(0);
  }

  Future<void> _play(List<Word> words) async {
    if (words.isEmpty) return;
    AppHaptics.light();
    final i = _index.clamp(0, words.length - 1);
    final selected = words[i];
    final session = PlaybackSession.instance;
    if (session.active && session.word != null && (session.word!.key == selected.key || session.word!.word == selected.word)) {
      await session.togglePlay();
      return;
    }
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PracticePlayerScreen(
          words: words.sublist(i),
          title: selected.word,
        ),
      ),
    );
  }

  void _openWord(Word w) {
    AppHaptics.light();
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => WordDetail(word: w)));
  }

  void _push(Widget page) {
    AppHaptics.light();
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  Future<void> _pickFilter(List<String> chips) async {
    AppHaptics.light();
    final chosen = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: const Color(0xFF10182C),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Text('Library filter', style: TextStyle(fontFamily: _kSans, color: Colors.white, fontSize: 16, fontWeight: FontWeight.w400)),
            ),
            for (final c in chips)
              ListTile(
                title: Text(c, style: const TextStyle(fontFamily: _kSans, color: Colors.white)),
                trailing: c == _chip ? const Icon(Icons.check, color: Colors.white70) : null,
                onTap: () => Navigator.pop(ctx, c),
              ),
            ListTile(
              title: const Text('Full library list', style: TextStyle(fontFamily: _kSans, color: Colors.white70)),
              onTap: () {
                Navigator.pop(ctx);
                _push(const SoundLibraryScreen());
              },
            ),
          ],
        ),
      ),
    );
    if (chosen == null || !mounted) return;
    _applyFilter(chosen);
  }

  Future<void> _more(Word word, List<Word> words) async {
    AppHaptics.light();
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: const Color(0xFF10182C),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(_titleCase(word.word), style: const TextStyle(fontFamily: _kSans, color: Colors.white)),
              subtitle: Text(word.categories.isEmpty ? 'Library' : word.categories.join(' · '), style: TextStyle(fontFamily: _kSans, color: Colors.white.withValues(alpha: 0.6))),
            ),
            ListTile(
              leading: const Icon(Icons.play_arrow_rounded, color: Colors.white),
              title: const Text('Play', style: TextStyle(fontFamily: _kSans, color: Colors.white)),
              onTap: () => Navigator.pop(ctx, 'play'),
            ),
            ListTile(
              leading: const Icon(Icons.info_outline_rounded, color: Colors.white),
              title: const Text('Word details', style: TextStyle(fontFamily: _kSans, color: Colors.white)),
              onTap: () => Navigator.pop(ctx, 'detail'),
            ),
            ListTile(
              leading: const Icon(Icons.tune_rounded, color: Colors.white),
              title: const Text('Change filter', style: TextStyle(fontFamily: _kSans, color: Colors.white)),
              onTap: () => Navigator.pop(ctx, 'filter'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;
    switch (action) {
      case 'play':
        await _play(words);
      case 'detail':
        _openWord(word);
      case 'filter':
        await _pickFilter(_chips(_all));
    }
  }

  String _summary(List<Word> words) {
    final mins = PracticeProgress.instance.totalMinutes;
    final unique = PracticeProgress.instance.uniqueWords;
    if (mins > 0 && unique > 0) {
      final h = mins ~/ 60;
      final m = mins % 60;
      final time = h > 0 ? '$h h ${m.toString().padLeft(2, '0')} min' : '$m min';
      return 'You practiced $time\nacross $unique.';
    }
    final n = words.length;
    return 'You have $n word${n == 1 ? '' : 's'}\nacross ${_chip == 'All' ? 'the library' : _chip}.';
  }

  String _clockLabel() {
    final session = PlaybackSession.instance;
    if (session.active) return _fmtClock(session.listenedSeconds);
    final mins = PracticeProgress.instance.totalMinutes;
    final h = mins ~/ 60;
    final m = mins % 60;
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
  }

  void _onClock() {
    AppHaptics.light();
    final session = PlaybackSession.instance;
    if (session.active && session.words.isNotEmpty) {
      _push(PracticePlayerScreen(words: session.words, title: session.title, showIntro: false));
      return;
    }
    _push(const PracticeScreen());
  }

  void _scrollTop() {
    if (!_scroll.hasClients) return;
    _scroll.animateTo(0, duration: const Duration(milliseconds: 320), curve: Curves.easeOutCubic);
  }

  @override
  Widget build(BuildContext context) {
    final all = _all;
    final words = _chosen(all);
    if (words.length < 2) {
      _index = 0;
    } else if (_index >= words.length) {
      _index = words.length - 1;
    }
    final chips = _chips(all);
    final selected = words.isEmpty ? null : words[_index];
    final collections = _collections(all);
    final width = MediaQuery.sizeOf(context).width;
    final height = MediaQuery.sizeOf(context).height;

    return Material(
      color: Colors.transparent,
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        child: Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: _kNavy),
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFF0C1A2C), Color(0xFF07111C), Color(0xFF050910)],
                    stops: [0, 0.42, 1],
                  ),
                ),
              ),
            ),
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(0.86, -0.92),
                    radius: 1.05,
                    colors: [Color(0x889BB6D4), Color(0x333A5C82), Color(0x00050910)],
                    stops: [0, 0.46, 1],
                  ),
                ),
              ),
            ),
            const Positioned.fill(child: CustomPaint(painter: _GrainPainter())),
            SafeArea(
              top: false,
              bottom: false,
              child: words.isEmpty
                  ? _EmptyLibrary(onFilter: () => _pickFilter(chips))
                  : CustomScrollView(
                      key: const Key('player-lib-scroll'),
                      controller: _scroll,
                      physics: const BouncingScrollPhysics(),
                      slivers: [
                        SliverToBoxAdapter(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 10),
                              Center(
                                child: Container(
                                  width: 42,
                                  height: 4,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.22),
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(22, 16, 18, 0),
                                child: Row(
                                  children: [
                                    const _PixelWordmark('NowssB'),
                                    const Spacer(),
                                    _LiquidGlass(
                                      key: const Key('player-lib-clock'),
                                      radius: 26,
                                      onTap: _onClock,
                                      padding: const EdgeInsets.symmetric(horizontal: 16),
                                      child: SizedBox(
                                        height: 62,
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(Icons.access_time_filled, size: 16, color: Colors.white),
                                            const SizedBox(width: 7),
                                            Text(
                                              _clockLabel(),
                                              style: const TextStyle(
                                                fontFamily: _kSans,
                                                color: Colors.white,
                                                fontSize: 14,
                                                fontWeight: FontWeight.w300,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    _LiquidGlass(
                                      key: const Key('player-lib-bell'),
                                      radius: 22,
                                      onTap: () {
                                        AppHaptics.light();
                                        showNotificationsSheet(context);
                                      },
                                      child: SizedBox(
                                        width: 62,
                                        height: 62,
                                        child: Icon(Icons.notifications_none_rounded, size: 24, color: Colors.white.withValues(alpha: 0.94)),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(height: height * 0.055),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(22, 0, 22, 0),
                                child: SizedBox(
                                  width: width * 0.62,
                                  child: Text(
                                    _summary(words),
                                    style: TextStyle(
                                      fontFamily: _kSans,
                                      color: Colors.white.withValues(alpha: 0.58),
                                      fontSize: 16,
                                      height: 1.28,
                                      fontWeight: FontWeight.w300,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 22),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(18, 0, 10, 0),
                                child: SizedBox(
                                  height: 292,
                                  child: Row(
                                    children: [
                                      _LiquidGlass(
                                        key: const Key('player-lib-mic'),
                                        radius: 32,
                                        faint: true,
                                        onTap: selected == null ? null : () => _play(words),
                                        child: SizedBox(
                                          width: 82,
                                          height: 82,
                                          child: Icon(Icons.mic_none_rounded, size: 28, color: Colors.white.withValues(alpha: 0.94)),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      _LiquidGlass(
                                        key: const Key('player-lib-filter'),
                                        radius: 32,
                                        faint: true,
                                        onTap: () => _pickFilter(chips),
                                        child: SizedBox(
                                          width: 82,
                                          height: 82,
                                          child: Icon(Icons.sell_outlined, size: 26, color: Colors.white.withValues(alpha: 0.94)),
                                        ),
                                      ),
                                      Expanded(
                                        child: _WordWheel(
                                          controller: _wheel,
                                          words: words,
                                          index: _index,
                                          onSelected: (i) => setState(() => _index = i),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              SizedBox(height: height * 0.22),
                              _CardStack(
                                words: words,
                                index: _index,
                                onSelect: (i) => _select(i, words.length),
                                onPlay: () => _play(words),
                                onOpen: selected == null ? null : () => _openWord(selected),
                                onMore: selected == null ? null : () => _more(selected, words),
                              ),
                              const SizedBox(height: 14),
                              _PageDots(
                                count: math.min(4, words.length),
                                index: words.length <= 4 ? _index : _index % 4,
                                onTap: (i) {
                                  if (words.length <= 4) {
                                    _select(i, words.length);
                                  } else {
                                    final base = (_index ~/ 4) * 4;
                                    _select((base + i).clamp(0, words.length - 1), words.length);
                                  }
                                },
                              ),
                              const SizedBox(height: 16),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(14, 0, 14, 28),
                                child: SizedBox(
                                  height: 312,
                                  child: Stack(
                                    clipBehavior: Clip.none,
                                    children: [
                                      Positioned(
                                        left: 0,
                                        right: 0,
                                        top: 0,
                                        bottom: 0,
                                        child: Row(
                                          children: [
                                            for (var i = 0; i < collections.length; i++) ...[
                                              if (i > 0) const SizedBox(width: 12),
                                              Expanded(
                                                child: _CollectionCard(
                                                  collection: collections[i],
                                                  words: _stripWords(all, collections[i].filter),
                                                  onTap: () {
                                                    _applyFilter(collections[i].filter);
                                                    _scrollTop();
                                                  },
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                      Positioned(
                                        left: 2,
                                        right: 2,
                                        bottom: 78,
                                        child: _LibraryNav(
                                          onHome: () {
                                            _applyFilter('All');
                                            _scrollTop();
                                          },
                                          onList: () => _push(const SoundLibraryScreen()),
                                          onClock: () {
                                            _applyFilter('Currently Playing');
                                            _scrollTop();
                                          },
                                          onChat: selected == null ? null : () => _openWord(selected),
                                          onAdd: () => _push(const RequestWordsScreen()),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Collection {
  const _Collection({required this.title, required this.count, required this.filter});
  final String title;
  final int count;
  final String filter;
}

String _titleCase(String raw) {
  return raw
      .trim()
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .map((p) => '${p[0].toUpperCase()}${p.substring(1).toLowerCase()}')
      .join(' ');
}

String _fmtClock(int seconds) {
  final s = seconds < 0 ? 0 : seconds;
  final m = (s ~/ 60).toString().padLeft(2, '0');
  final r = (s % 60).toString().padLeft(2, '0');
  return '$m:$r';
}

int _wordSeconds(Word word) {
  var hold = 0.0;
  for (final part in word.parts) {
    hold += part.hold;
  }
  return hold <= 0 ? 0 : hold.round();
}

class _EmptyLibrary extends StatelessWidget {
  const _EmptyLibrary({required this.onFilter});
  final VoidCallback onFilter;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const _PixelWordmark('NowssB'),
          const SizedBox(height: 16),
          Text('Nothing in this filter yet.', style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontFamily: _kSans)),
          const SizedBox(height: 12),
          TextButton(onPressed: onFilter, child: const Text('Choose another filter')),
        ],
      ),
    );
  }
}

class _WordWheel extends StatelessWidget {
  const _WordWheel({
    required this.controller,
    required this.words,
    required this.index,
    required this.onSelected,
  });

  final FixedExtentScrollController controller;
  final List<Word> words;
  final int index;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Expanded(
          child: ListWheelScrollView.useDelegate(
            controller: controller,
            itemExtent: 92,
            diameterRatio: 1.7,
            perspective: 0.0012,
            clipBehavior: Clip.hardEdge,
            physics: const FixedExtentScrollPhysics(),
            onSelectedItemChanged: onSelected,
            childDelegate: ListWheelChildBuilderDelegate(
              childCount: words.length,
              builder: (context, i) {
                final selected = i == index;
                final digits = (i + 1).toString().padLeft(2, '0');
                final style = TextStyle(
                  fontFamily: _kSans,
                  fontWeight: FontWeight.w200,
                  fontSize: selected ? 92 : 68,
                  height: 1,
                  letterSpacing: -2.2,
                  color: Colors.white.withValues(alpha: selected ? 0.96 : 0.82),
                );
                final text = FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(digits, style: style),
                );
                if (!selected) {
                  return Center(
                    child: ImageFiltered(
                      imageFilter: ui.ImageFilter.blur(sigmaX: 2.8, sigmaY: 2.8),
                      child: text,
                    ),
                  );
                }
                return Center(
                  child: SizedBox(
                    height: 124,
                    child: Stack(
                      alignment: Alignment.topCenter,
                      clipBehavior: Clip.none,
                      children: [
                        ShaderMask(
                          blendMode: BlendMode.dstIn,
                          shaderCallback: (rect) => const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.white, Colors.white, Color(0x00FFFFFF)],
                            stops: [0, 0.58, 1],
                          ).createShader(rect),
                          child: text,
                        ),
                        Positioned(
                          top: 78,
                          child: ImageFiltered(
                            imageFilter: ui.ImageFilter.blur(sigmaX: 3.2, sigmaY: 5.5),
                            child: Opacity(
                              opacity: 0.28,
                              child: Transform(
                                alignment: Alignment.topCenter,
                                transform: Matrix4.diagonal3Values(1, -0.34, 1),
                                child: Text(digits, style: style.copyWith(fontSize: 34, color: Colors.white)),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(width: 2),
        const _LiquidGlass(
          radius: 99,
          faint: true,
          child: SizedBox(width: 5, height: 40),
        ),
        const SizedBox(width: 8),
      ],
    );
  }
}

class _CardStack extends StatelessWidget {
  const _CardStack({
    required this.words,
    required this.index,
    required this.onSelect,
    required this.onPlay,
    required this.onOpen,
    required this.onMore,
  });

  final List<Word> words;
  final int index;
  final ValueChanged<int> onSelect;
  final VoidCallback onPlay;
  final VoidCallback? onOpen;
  final VoidCallback? onMore;

  @override
  Widget build(BuildContext context) {
    final word = words[index];
    final title = _titleCase(word.word);
    final category = word.categories.isNotEmpty ? word.categories.first : (word.origin.isNotEmpty ? word.origin : 'Library');
    final session = PlaybackSession.instance;
    final live = session.active && session.word != null && (session.word!.key == word.key || session.word!.word == word.word);
    final total = _wordSeconds(word);
    final elapsed = live ? session.listenedSeconds : 0;
    final playing = live && session.playing;

    return GestureDetector(
      onHorizontalDragEnd: (d) {
        final v = d.primaryVelocity ?? 0;
        if (v < -80 && index < words.length - 1) onSelect(index + 1);
        if (v > 80 && index > 0) onSelect(index - 1);
      },
      child: SizedBox(
        height: 372,
        child: Stack(
          alignment: Alignment.topCenter,
          children: [
            const Positioned(left: 42, right: 42, top: 0, child: _BackCard(height: 72)),
            const Positioned(left: 26, right: 26, top: 16, child: _BackCard(height: 84)),
            Positioned(
              left: 10,
              right: 10,
              top: 30,
              bottom: 0,
              child: GestureDetector(
                onTap: onOpen,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(40),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _WordPicture(word: word),
                      const _HeroHaze(),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(22, 20, 16, 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: ShaderMask(
                                    blendMode: BlendMode.dstIn,
                                    shaderCallback: (rect) => const LinearGradient(
                                      colors: [Colors.white, Colors.white, Color(0x00FFFFFF)],
                                      stops: [0, 0.78, 1],
                                    ).createShader(rect),
                                    child: Text(
                                      title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontFamily: _kSans,
                                        color: Colors.white,
                                        fontSize: 34,
                                        height: 1.02,
                                        fontWeight: FontWeight.w200,
                                      ),
                                    ),
                                  ),
                                ),
                                GestureDetector(
                                  key: const Key('player-lib-more'),
                                  onTap: onMore,
                                  behavior: HitTestBehavior.opaque,
                                  child: Padding(
                                    padding: const EdgeInsets.fromLTRB(8, 8, 4, 8),
                                    child: Row(
                                      children: [
                                        for (var d = 0; d < 3; d++)
                                          Container(
                                            width: 5.5,
                                            height: 5.5,
                                            margin: const EdgeInsets.only(left: 4),
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: Colors.white.withValues(alpha: d == 1 ? 0.95 : 0.38),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '$category  ·  ${_fmtClock(total)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: _kSans,
                                color: Colors.white.withValues(alpha: 0.62),
                                fontSize: 13,
                                fontWeight: FontWeight.w300,
                              ),
                            ),
                            const Spacer(),
                            SizedBox(
                              width: double.infinity,
                              height: 148,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  const Positioned.fill(child: CustomPaint(painter: _WaveformPainter())),
                                  _PlayLens(
                                    playing: playing,
                                    onTap: onPlay,
                                  ),
                                ],
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(4, 2, 8, 0),
                              child: Row(
                                children: [
                                  Text(_fmtClock(elapsed), style: TextStyle(fontFamily: _kSans, color: Colors.white.withValues(alpha: 0.72), fontSize: 12, fontWeight: FontWeight.w300)),
                                  const Spacer(),
                                  Text(_fmtClock(total), style: TextStyle(fontFamily: _kSans, color: Colors.white.withValues(alpha: 0.72), fontSize: 12, fontWeight: FontWeight.w300)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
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

class _BackCard extends StatelessWidget {
  const _BackCard({required this.height});
  final double height;

  @override
  Widget build(BuildContext context) {
    return _LiquidGlass(
      radius: 34,
      child: SizedBox(height: height, width: double.infinity),
    );
  }
}

class _PageDots extends StatelessWidget {
  const _PageDots({required this.count, required this.index, required this.onTap});
  final int count;
  final int index;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    if (count <= 1) return const SizedBox(height: 8);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < count; i++)
          GestureDetector(
            key: Key('player-lib-dot-$i'),
            onTap: () => onTap(i),
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
              child: Container(
                width: i == index ? 7 : 6,
                height: i == index ? 7 : 6,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: i == index ? 0.95 : 0.32),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _CollectionCard extends StatelessWidget {
  const _CollectionCard({required this.collection, required this.words, required this.onTap});
  final _Collection collection;
  final List<Word> words;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: Key('player-lib-collection-${collection.filter}'),
      onTap: onTap,
      child: _LiquidGlass(
        radius: 40,
        dark: true,
        smoked: true,
        onTap: onTap,
        child: SizedBox(
          height: 312,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (words.isNotEmpty) Positioned.fill(child: _WordPicture(word: words.first)),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0x33F4F8FC), Color(0x1A1A2430), Color(0x59080E16)],
                  ),
                ),
              ),
              Padding(
            padding: const EdgeInsets.fromLTRB(18, 20, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  collection.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontFamily: _kSans, color: Colors.white, fontSize: 26, fontWeight: FontWeight.w300),
                ),
                const SizedBox(height: 6),
                Text(
                  '${collection.count} recording${collection.count == 1 ? '' : 's'}',
                  style: TextStyle(fontFamily: _kSans, color: Colors.white.withValues(alpha: 0.58), fontSize: 14, fontWeight: FontWeight.w300),
                ),
                const Spacer(),
                SizedBox(
                  height: 140,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < words.length; i++) ...[
                        if (i > 0) const SizedBox(width: 7),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(18),
                            child: _WordPicture(word: words[i]),
                          ),
                        ),
                      ],
                    ],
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
  }
}

class _LibraryNav extends StatelessWidget {
  const _LibraryNav({
    required this.onHome,
    required this.onList,
    required this.onClock,
    required this.onChat,
    required this.onAdd,
  });

  final VoidCallback onHome;
  final VoidCallback onList;
  final VoidCallback onClock;
  final VoidCallback? onChat;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _LiquidGlass(
            radius: 42,
            sheer: true,
            child: SizedBox(
              height: 86,
              child: Row(
                children: [
                  const SizedBox(width: 8),
                  GestureDetector(
                    key: const Key('player-lib-nav-home'),
                    onTap: onHome,
                    child: Container(
                      width: 72,
                      height: 68,
                      decoration: BoxDecoration(
                        color: _kMint,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: const [
                          BoxShadow(color: Color(0x667ED9C4), blurRadius: 16, spreadRadius: 1),
                        ],
                      ),
                      child: const Icon(Icons.home_rounded, color: Color(0xFF0B1A16), size: 30),
                    ),
                  ),
                  _NavIcon(key: const Key('player-lib-nav-list'), icon: Icons.format_list_bulleted_rounded, onTap: onList),
                  _NavIcon(key: const Key('player-lib-nav-clock'), icon: Icons.schedule_rounded, onTap: onClock),
                  _NavIcon(key: const Key('player-lib-nav-chat'), icon: Icons.chat_bubble_outline_rounded, onTap: onChat),
                  const SizedBox(width: 6),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        _LiquidGlass(
          key: const Key('player-lib-nav-add'),
          radius: 99,
          sheer: true,
          onTap: onAdd,
          child: const SizedBox(
            width: 86,
            height: 86,
            child: Icon(Icons.add_rounded, color: Colors.white, size: 34),
          ),
        ),
      ],
    );
  }
}

class _NavIcon extends StatelessWidget {
  const _NavIcon({super.key, required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Icon(icon, color: Colors.white.withValues(alpha: onTap == null ? 0.28 : 0.86), size: 22),
      ),
    );
  }
}

class _LiquidGlass extends StatelessWidget {
  const _LiquidGlass({
    super.key,
    required this.child,
    this.radius = 22,
    this.onTap,
    this.padding,
    this.faint = false,
    this.dark = false,
    this.smoked = false,
    this.sheer = false,
    this.blur = true,
    this.tint,
  });

  final Widget child;
  final double radius;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? padding;
  final bool faint;
  final bool dark;
  final bool smoked;
  final bool sheer;
  final bool blur;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    final sigma = sheer ? 18.0 : (smoked ? 28.0 : (dark ? 36.0 : 34.0));
    final glass = CustomPaint(
      foregroundPainter: _SpecularRimPainter(radius: radius, faint: faint, dark: dark || smoked || sheer),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: r,
          color: tint,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: sheer
                    ? const [Color(0x33FFFFFF), Color(0x14F4F7FB), Color(0x24101820)]
                : smoked
                    ? const [Color(0x28F7FBFF), Color(0x1818202C), Color(0x40080E16)]
                    : dark
                        ? const [Color(0x59F7FAFD), Color(0x2418202C), Color(0x73101824)]
                        : [
                            Colors.white.withValues(alpha: faint ? 0.38 : 0.52),
                            Colors.white.withValues(alpha: 0.14),
                            const Color(0x40101824),
                          ],
          ),
        ),
        child: CustomPaint(
          painter: const _GlassGrainPainter(),
          child: Padding(
            padding: padding ?? EdgeInsets.zero,
            child: child,
          ),
        ),
      ),
    );
    final pane = ClipRRect(
      borderRadius: r,
      child: blur
          ? BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma, tileMode: TileMode.clamp),
              child: glass,
            )
          : glass,
    );
    if (onTap == null) return pane;
    return GestureDetector(onTap: onTap, behavior: HitTestBehavior.opaque, child: pane);
  }
}

class _SpecularRimPainter extends CustomPainter {
  const _SpecularRimPainter({required this.radius, required this.faint, required this.dark});
  final double radius;
  final bool faint;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect.deflate(0.8), Radius.circular(radius));
    final rim = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..shader = SweepGradient(
        colors: [
          Colors.white.withValues(alpha: faint ? 0.72 : 1),
          Colors.white.withValues(alpha: 0.16),
          Colors.white.withValues(alpha: dark ? 0.55 : 0.78),
          Colors.white.withValues(alpha: 0.10),
          const Color(0x66D7F4FF),
          Colors.white.withValues(alpha: faint ? 0.72 : 1),
        ],
      ).createShader(rect);
    canvas.drawRRect(rrect, rim);

    final inner = RRect.fromRectAndRadius(rect.deflate(3.2), Radius.circular(math.max(0, radius - 3)));
    canvas.drawRRect(
      inner,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = Colors.white.withValues(alpha: dark ? 0.28 : 0.42),
    );

    final highlight = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.72, -0.88),
        radius: 1.05,
        colors: [Colors.white.withValues(alpha: dark ? 0.46 : 0.62), Colors.white.withValues(alpha: 0)],
      ).createShader(rect);
    canvas.save();
    canvas.clipRRect(rrect);
    canvas.drawRect(rect, highlight);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SpecularRimPainter oldDelegate) =>
      oldDelegate.radius != radius || oldDelegate.faint != faint || oldDelegate.dark != dark;
}

class _GlassGrainPainter extends CustomPainter {
  const _GlassGrainPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    var seed = 41;
    final count = (size.width * size.height / 90).clamp(40, 280).toInt();
    for (var i = 0; i < count; i++) {
      seed = (seed * 1103515245 + 12345) & 0x7fffffff;
      final x = (seed % 1000) / 1000 * size.width;
      seed = (seed * 1103515245 + 12345) & 0x7fffffff;
      final y = (seed % 1000) / 1000 * size.height;
      paint.color = Colors.white.withValues(alpha: 0.055 + (seed % 12) / 500);
      canvas.drawRect(Rect.fromLTWH(x, y, 1, 1), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _WordPicture extends StatelessWidget {
  const _WordPicture({required this.word});
  final Word word;

  /// Full-bleed picture for this word: its own upload, published image,
  /// poster, or photograph, else the Store photograph already tied to it.
  String get _bleed {
    final src = playerLibWordImage(word);
    if (src != null && !isLivePoster(src)) return src;
    return playerLibWordFallback(word);
  }

  @override
  Widget build(BuildContext context) {
    final src = _bleed;
    final fallback = playerLibWordFallback(word);
    if (src.startsWith('http')) {
      return Image.network(
        src,
        fit: BoxFit.cover,
        filterQuality: FilterQuality.medium,
        errorBuilder: (_, __, ___) => Image.asset(fallback, fit: BoxFit.cover),
      );
    }
    return Image.asset(
      src,
      fit: BoxFit.cover,
      filterQuality: FilterQuality.medium,
      errorBuilder: (_, __, ___) => Image.asset(fallback, fit: BoxFit.cover),
    );
  }
}

class _HeroHaze extends StatelessWidget {
  const _HeroHaze();

  @override
  Widget build(BuildContext context) {
    return const Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0.1, -0.05),
              radius: 1.05,
              colors: [Color(0x00FFFFFF), Color(0x22D7EEF2), Color(0x66C5DDE4)],
              stops: [0.48, 0.82, 1],
            ),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x88081420), Color(0x18081420), Color(0x00081420), Color(0x99081420)],
              stops: [0, 0.28, 0.55, 1],
            ),
          ),
        ),
        Align(
          alignment: Alignment(0, 0.42),
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                colors: [Color(0xCCFF4F96), Color(0x88FF8A62), Color(0x00FF8A62)],
                stops: [0, 0.42, 1],
              ),
            ),
            child: SizedBox(width: 280, height: 160),
          ),
        ),
      ],
    );
  }
}

class _PlayLens extends StatelessWidget {
  const _PlayLens({required this.playing, required this.onTap});
  final bool playing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: const Key('player-lib-play'),
      onTap: onTap,
      child: Container(
        width: 86,
        height: 86,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            const BoxShadow(color: Color(0xCCFF6AA4), blurRadius: 32, spreadRadius: 3),
            BoxShadow(color: Colors.white.withValues(alpha: 0.42), blurRadius: 12),
          ],
        ),
        child: ClipOval(
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 28, sigmaY: 28, tileMode: TileMode.clamp),
            child: CustomPaint(
              foregroundPainter: const _SpecularRimPainter(radius: 99, faint: false, dark: false),
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    center: Alignment(-0.35, -0.45),
                    colors: [Color(0x2EFFFFFF), Color(0x22FFB0CC), Color(0x18E24B86)],
                  ),
                ),
                child: Icon(
                  playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  color: Colors.white,
                  size: 38,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PixelWordmark extends StatelessWidget {
  const _PixelWordmark(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _PixelPainter(text),
      size: Size(text.length * 13.2, 18),
    );
  }
}

class _PixelPainter extends CustomPainter {
  _PixelPainter(this.text);
  final String text;

  static const _glyphs = <String, List<String>>{
    'N': ['10001', '11001', '10101', '10011', '10001', '10001', '10001'],
    'O': ['01110', '10001', '10001', '10001', '10001', '10001', '01110'],
    'W': ['10001', '10001', '10001', '10101', '10101', '11011', '10001'],
    'S': ['01111', '10000', '10000', '01110', '00001', '00001', '11110'],
    'B': ['11110', '10001', '10001', '11110', '10001', '10001', '11110'],
  };

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white.withValues(alpha: 0.94);
    const cell = 1.7;
    const gap = 0.82;
    var x = 0.0;
    for (final ch in text.toUpperCase().split('')) {
      final g = _glyphs[ch];
      if (g == null) {
        x += 7;
        continue;
      }
      for (var r = 0; r < g.length; r++) {
        for (var c = 0; c < g[r].length; c++) {
          if (g[r][c] != '1') continue;
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(x + c * (cell + gap), r * (cell + gap), cell, cell),
              const Radius.circular(0.45),
            ),
            paint,
          );
        }
      }
      x += 5 * (cell + gap) + 3.6;
    }
  }

  @override
  bool shouldRepaint(covariant _PixelPainter oldDelegate) => oldDelegate.text != text;
}

class _GrainPainter extends CustomPainter {
  const _GrainPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    var seed = 23;
    for (var i = 0; i < 1100; i++) {
      seed = (seed * 1103515245 + 12345) & 0x7fffffff;
      final x = (seed % 1000) / 1000 * size.width;
      seed = (seed * 1103515245 + 12345) & 0x7fffffff;
      final y = (seed % 1000) / 1000 * size.height;
      paint.color = Colors.white.withValues(alpha: 0.018 + (seed % 18) / 1200);
      canvas.drawRect(Rect.fromLTWH(x, y, 1.05, 1.05), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _WaveformPainter extends CustomPainter {
  const _WaveformPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final midY = size.height * 0.52;
    final midX = size.width / 2;
    const bars = 42;
    final span = size.width * 0.86;
    final left = (size.width - span) / 2;
    final step = span / (bars - 1);
    for (var i = 0; i < bars; i++) {
      final t = i / (bars - 1);
      final x = left + i * step;
      final dist = (t - 0.5).abs() * 2;
      final envelope = math.pow(1 - dist, 1.15).toDouble();
      final wobble = 0.55 + 0.45 * math.sin(i * 0.85) * math.cos(i * 0.37);
      final h = 28 + envelope * 96 * wobble;
      final played = t < 0.52;
      final color = Color.lerp(
        const Color(0xFFFF2F92),
        const Color(0xFFFF7A45),
        t,
      )!;
      final paint = Paint()
        ..color = color.withValues(alpha: played ? 1 : 0.72)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, played ? 2.6 : 1.4);
      final rect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(x, midY), width: 6.2, height: h),
        const Radius.circular(99),
      );
      canvas.drawRRect(rect, paint);
    }
    final glow = Paint()
      ..shader = const RadialGradient(
        colors: [Color(0x88FF6A96), Color(0x00FF7A8A)],
      ).createShader(Rect.fromCircle(center: Offset(midX, midY), radius: 96));
    canvas.drawCircle(Offset(midX, midY), 96, glow);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
