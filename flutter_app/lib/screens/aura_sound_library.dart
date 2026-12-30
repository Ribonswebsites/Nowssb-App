/// Player-sheet Sound Library.
///
/// Layout from Instagram Df-CjzkDJOr slides 10 and 8: deep navy with a
/// steel-blue bloom, dotted wordmark, liquid-glass header controls, a thin
/// rolling numeral, stacked hero cards, then collection cards and a floating
/// glass nav. Image slots are constants so the portraits can be swapped
/// without touching layout. The main Library tab still uses [SoundLibraryScreen].
library;

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../data/app_haptics.dart';
import '../data/content.dart';
import '../data/models.dart';
import '../data/playback_session.dart';
import '../data/practice_progress.dart';
import 'notifications_sheet.dart';
import 'practice.dart';
import 'practice_player.dart';
import 'sound_library.dart';
import 'store/request_words.dart';
import 'word_detail.dart';

/// Swappable hero portraits. Close, hazy, motion-blurred chest-up stills.
const kPlayerLibHeroArts = <String>[
  'assets/images/player_lib_hero_coral.jpg',
  'assets/images/player_lib_hero_pink.jpg',
  'assets/images/player_lib_hero_magenta.jpg',
];

/// Swappable collage stills for the lower collection cards.
const kPlayerLibCollageArts = <String>[
  'assets/images/player_lib_collage_a.jpg',
  'assets/images/player_lib_collage_b.jpg',
  'assets/images/player_lib_collage_c.jpg',
  'assets/images/player_lib_collage_d.jpg',
  'assets/images/player_lib_collage_e.jpg',
  'assets/images/player_lib_collage_f.jpg',
];

const kPlayerLibBg = 'assets/images/player_lib_bg_navy.jpg';

const _kSans = 'Outfit';
const _kMint = Color(0xFF7ED9C4);
const _kNavy = Color(0xFF07101C);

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
  }

  @override
  void dispose() {
    ContentStore.instance.removeListener(_onData);
    PracticeProgress.instance.removeListener(_onData);
    PlaybackSession.instance.removeListener(_onData);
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
              child: Image(
                image: AssetImage(kPlayerLibBg),
                fit: BoxFit.cover,
                alignment: Alignment.topRight,
                filterQuality: FilterQuality.medium,
              ),
            ),
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(0.86, -0.92),
                    radius: 1.05,
                    colors: [Color(0x669BB6D4), Color(0x223A5C82), Color(0x0007090F)],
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
                                      radius: 22,
                                      onTap: _onClock,
                                      padding: const EdgeInsets.symmetric(horizontal: 14),
                                      child: SizedBox(
                                        height: 50,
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
                                      radius: 18,
                                      onTap: () {
                                        AppHaptics.light();
                                        showNotificationsSheet(context);
                                      },
                                      child: SizedBox(
                                        width: 50,
                                        height: 50,
                                        child: Icon(Icons.notifications_none_rounded, size: 20, color: Colors.white.withValues(alpha: 0.94)),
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
                                  height: 268,
                                  child: Row(
                                    children: [
                                      _LiquidGlass(
                                        key: const Key('player-lib-mic'),
                                        radius: 36,
                                        faint: true,
                                        onTap: selected == null ? null : () => _play(words),
                                        child: SizedBox(
                                          width: 72,
                                          height: 72,
                                          child: Icon(Icons.mic_none_rounded, size: 22, color: Colors.white.withValues(alpha: 0.9)),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      _LiquidGlass(
                                        key: const Key('player-lib-filter'),
                                        radius: 36,
                                        faint: true,
                                        onTap: () => _pickFilter(chips),
                                        child: SizedBox(
                                          width: 72,
                                          height: 72,
                                          child: Icon(Icons.sell_outlined, size: 20, color: Colors.white.withValues(alpha: 0.9)),
                                        ),
                                      ),
                                      Expanded(
                                        child: _WordWheel(
                                          controller: _wheel,
                                          words: words,
                                          index: _index,
                                          chip: _chip,
                                          onSelected: (i) => setState(() => _index = i),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              SizedBox(height: height * 0.18),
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
                                padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                                child: SizedBox(
                                  height: 236,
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
                                                  arts: [
                                                    kPlayerLibCollageArts[(i * 3) % kPlayerLibCollageArts.length],
                                                    kPlayerLibCollageArts[(i * 3 + 1) % kPlayerLibCollageArts.length],
                                                    kPlayerLibCollageArts[(i * 3 + 2) % kPlayerLibCollageArts.length],
                                                  ],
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
                                        left: 0,
                                        right: 0,
                                        bottom: 52,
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
    required this.chip,
    required this.onSelected,
  });

  final FixedExtentScrollController controller;
  final List<Word> words;
  final int index;
  final String chip;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final label = chip == 'All'
        ? (words[index].categories.isEmpty ? 'All' : words[index].categories.first)
        : chip;
    final short = label.split(RegExp(r'\s+')).first;
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Text(
          short,
          style: TextStyle(
            fontFamily: _kSans,
            color: Colors.white.withValues(alpha: 0.48),
            fontSize: 13,
            fontWeight: FontWeight.w300,
          ),
        ),
        const SizedBox(width: 4),
        SizedBox(
          width: 132,
          child: ListWheelScrollView.useDelegate(
            controller: controller,
            itemExtent: 78,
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
                  fontSize: selected ? 98 : 70,
                  height: 1,
                  letterSpacing: -2.2,
                  color: Colors.white.withValues(alpha: selected ? 0.96 : 0.82),
                );
                final text = Text(digits, style: style);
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
                    height: 108,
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
                          top: 70,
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
    final art = kPlayerLibHeroArts[index % kPlayerLibHeroArts.length];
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
        height: 392,
        child: Stack(
          alignment: Alignment.topCenter,
          children: [
            const Positioned(left: 46, right: 46, top: 0, child: _BackCard(opacity: 0.28, height: 54)),
            const Positioned(left: 28, right: 28, top: 12, child: _BackCard(opacity: 0.42, height: 62)),
            Positioned(
              left: 12,
              right: 12,
              top: 26,
              bottom: 0,
              child: GestureDetector(
                onTap: onOpen,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(36),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(
                        art,
                        fit: BoxFit.cover,
                        alignment: const Alignment(0.18, -0.08),
                        filterQuality: FilterQuality.medium,
                      ),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0x66081420), Color(0x14081420), Color(0x00081420), Color(0x99081420)],
                            stops: [0, 0.28, 0.52, 1],
                          ),
                        ),
                      ),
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
                              height: 96,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  const Positioned.fill(child: CustomPaint(painter: _WaveformPainter())),
                                  _LiquidGlass(
                                    key: const Key('player-lib-play'),
                                    radius: 99,
                                    tint: const Color(0x66FF8AA8),
                                    onTap: onPlay,
                                    child: SizedBox(
                                      width: 64,
                                      height: 64,
                                      child: Icon(
                                        playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                                        color: Colors.white,
                                        size: 32,
                                      ),
                                    ),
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
  const _BackCard({required this.opacity, required this.height});
  final double opacity;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFF1A3354).withValues(alpha: opacity),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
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
  const _CollectionCard({required this.collection, required this.arts, required this.onTap});
  final _Collection collection;
  final List<String> arts;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: Key('player-lib-collection-${collection.filter}'),
      onTap: onTap,
      child: Container(
        height: 236,
        padding: const EdgeInsets.fromLTRB(16, 16, 12, 14),
        decoration: BoxDecoration(
          color: const Color(0xCC0C1422),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              collection.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontFamily: _kSans, color: Colors.white, fontSize: 16, fontWeight: FontWeight.w300),
            ),
            const SizedBox(height: 2),
            Text(
              '${collection.count} recording${collection.count == 1 ? '' : 's'}',
              style: TextStyle(fontFamily: _kSans, color: Colors.white.withValues(alpha: 0.48), fontSize: 12, fontWeight: FontWeight.w300),
            ),
            const Spacer(),
            SizedBox(
              height: 64,
              child: Row(
                children: [
                  for (var i = 0; i < arts.length; i++) ...[
                    if (i > 0) const SizedBox(width: 6),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.asset(arts[i], height: 64, fit: BoxFit.cover, filterQuality: FilterQuality.low),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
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
            radius: 32,
            dark: true,
            child: SizedBox(
              height: 64,
              child: Row(
                children: [
                  const SizedBox(width: 8),
                  GestureDetector(
                    key: const Key('player-lib-nav-home'),
                    onTap: onHome,
                    child: Container(
                      width: 52,
                      height: 48,
                      decoration: BoxDecoration(
                        color: _kMint,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Icon(Icons.home_rounded, color: Color(0xFF0B1A16), size: 24),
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
          dark: true,
          onTap: onAdd,
          child: const SizedBox(
            width: 64,
            height: 64,
            child: Icon(Icons.add_rounded, color: Colors.white, size: 28),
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
    this.tint,
  });

  final Widget child;
  final double radius;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? padding;
  final bool faint;
  final bool dark;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    final pane = ClipRRect(
      borderRadius: r,
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: dark ? 22 : 26, sigmaY: dark ? 22 : 26),
        child: CustomPaint(
          foregroundPainter: _SpecularRimPainter(radius: radius, faint: faint),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: r,
              color: tint ?? (dark ? const Color(0x99101824) : Colors.white.withValues(alpha: faint ? 0.05 : 0.08)),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withValues(alpha: dark ? 0.16 : (faint ? 0.18 : 0.28)),
                  Colors.white.withValues(alpha: 0.03),
                  Colors.white.withValues(alpha: dark ? 0.06 : 0.02),
                ],
              ),
            ),
            child: Padding(
              padding: padding ?? EdgeInsets.zero,
              child: child,
            ),
          ),
        ),
      ),
    );
    if (onTap == null) return pane;
    return GestureDetector(onTap: onTap, behavior: HitTestBehavior.opaque, child: pane);
  }
}

class _SpecularRimPainter extends CustomPainter {
  const _SpecularRimPainter({required this.radius, required this.faint});
  final double radius;
  final bool faint;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect.deflate(0.7), Radius.circular(radius));
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.15
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withValues(alpha: faint ? 0.42 : 0.72),
          Colors.white.withValues(alpha: 0.16),
          Colors.white.withValues(alpha: faint ? 0.10 : 0.22),
        ],
      ).createShader(rect);
    canvas.drawRRect(rrect, paint);

    final highlight = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.75, -0.85),
        radius: 0.9,
        colors: [Colors.white.withValues(alpha: faint ? 0.16 : 0.28), Colors.white.withValues(alpha: 0)],
      ).createShader(rect);
    canvas.save();
    canvas.clipRRect(rrect);
    canvas.drawRect(rect, highlight);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SpecularRimPainter oldDelegate) => oldDelegate.radius != radius || oldDelegate.faint != faint;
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
      final h = 14 + envelope * 46 * wobble;
      final played = t < 0.52;
      final color = Color.lerp(
        const Color(0xFFFF4F9A),
        const Color(0xFFFF8A62),
        t,
      )!;
      final paint = Paint()
        ..color = color.withValues(alpha: played ? 0.98 : 0.42)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, played ? 2.4 : 1.1);
      final rect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(x, midY), width: 4.2, height: h),
        const Radius.circular(99),
      );
      canvas.drawRRect(rect, paint);
    }
    final glow = Paint()
      ..shader = const RadialGradient(
        colors: [Color(0x66FF7A8A), Color(0x00FF7A8A)],
      ).createShader(Rect.fromCircle(center: Offset(midX, midY), radius: 54));
    canvas.drawCircle(Offset(midX, midY), 54, glow);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
