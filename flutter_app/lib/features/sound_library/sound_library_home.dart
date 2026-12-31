/// Sound library page: stacked media cards, collection grid, floating nav.
library;

import 'package:flutter/material.dart';

import '../../data/content.dart';
import '../../data/models.dart';
import '../../data/playback_session.dart';
import '../../data/practice_progress.dart';
import '../../screens/player_settings.dart';
import '../../screens/store.dart';
import 'sound_library_look.dart';
import 'sound_library_preview.dart';
import 'sound_library_store.dart';

class SoundLibraryHome extends StatefulWidget {
  const SoundLibraryHome({super.key, this.embedded = false});

  final bool embedded;

  @override
  State<SoundLibraryHome> createState() => _SoundLibraryHomeState();
}

class _SoundLibraryHomeState extends State<SoundLibraryHome> {
  final _search = TextEditingController();
  final _scroll = ScrollController();
  String _query = '';
  String _view = 'Collections';
  String? _category;
  int _tab = 0;
  int _card = 0;
  Offset _pad = const Offset(0.38, 0.36);
  bool _warmed = false;

  @override
  void initState() {
    super.initState();
    ContentStore.instance.addListener(_refresh);
    PracticeProgress.instance.addListener(_refresh);
    PlaybackSession.instance.addListener(_refresh);
    SoundLibraryStore.instance.addListener(_refresh);
    SoundLibraryStore.instance.load();
    PracticeProgress.instance.start();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_warmed) return;
    _warmed = true;
    for (final asset in SoundLibraryAssets.all) {
      precacheImage(AssetImage(asset), context, onError: (_, __) {});
    }
  }

  @override
  void dispose() {
    ContentStore.instance.removeListener(_refresh);
    PracticeProgress.instance.removeListener(_refresh);
    PlaybackSession.instance.removeListener(_refresh);
    SoundLibraryStore.instance.removeListener(_refresh);
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  List<Word> get _all => ContentStore.instance.library;

  List<String> get _categories {
    final cats = <String>{};
    for (final w in _all) {
      cats.addAll(w.categories.where((c) => c.trim().isNotEmpty));
    }
    final list = cats.toList()..sort();
    return list;
  }

  List<Word> get _visible {
    Iterable<Word> words = _all;
    if (_tab == 3) {
      words = words.where((w) => SoundLibraryStore.instance.isFav(w.key));
    } else if (_category != null) {
      words = words.where((w) => w.categories.contains(_category));
    }
    final q = _query.trim().toLowerCase();
    if (q.isNotEmpty) {
      words = words.where((w) =>
          w.word.toLowerCase().contains(q) ||
          w.meaning.toLowerCase().contains(q) ||
          w.categories.any((c) => c.toLowerCase().contains(q)));
    }
    return words.toList();
  }

  void _openPreview(List<Word> words, int index) {
    if (words.isEmpty) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SoundPreviewScreen(words: words, index: index),
      ),
    );
  }

  Future<void> _playMix() async {
    final words = _all;
    if (words.isEmpty) return;
    final i = (_pad.dx * (words.length - 1)).round().clamp(0, words.length - 1);
    final j = (_pad.dy * (words.length - 1)).round().clamp(0, words.length - 1);
    final mix = <Word>[words[i], if (j != i) words[j], ...words.take(4)];
    final unique = <Word>[];
    for (final w in mix) {
      if (!unique.any((u) => u.key == w.key)) unique.add(w);
    }
    _openPreview(unique, 0);
  }

  void _openSettings() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: SoundGlass(
            radius: 24,
            fill: const Color(0xE61C1410),
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
            child: ListenableBuilder(
              listenable: PlaybackSession.instance,
              builder: (_, __) {
                final session = PlaybackSession.instance;
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Sound output',
                        style: soundText(size: 18, weight: FontWeight.w400)),
                    const SizedBox(height: 4),
                    Text('Volume and loop for the current session.',
                        style: soundText(size: 12, color: SoundLook.mute)),
                    Slider(
                      value: session.volume.clamp(0.0, 1.0),
                      activeColor: SoundLook.glow,
                      onChanged: (v) => session.setVolume01(v),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: SoundGlass(
                            onTap: () => session.setLoop(!session.loop),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Text(
                              session.loop ? 'Loop on' : 'Loop off',
                              textAlign: TextAlign.center,
                              style: soundText(size: 13),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: SoundGlass(
                            onTap: () {
                              Navigator.pop(ctx);
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const PlayerSettingsScreen(),
                                ),
                              );
                            },
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Text('Player settings',
                                textAlign: TextAlign.center,
                                style: soundText(size: 13)),
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }

  void _openMore(Word? word) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: SoundGlass(
            radius: 24,
            fill: const Color(0xE61C1410),
            padding: const EdgeInsets.fromLTRB(6, 8, 6, 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (word != null)
                  ListTile(
                    title: Text('Play ${word.word}', style: soundText(size: 14)),
                    onTap: () {
                      Navigator.pop(ctx);
                      _openPreview(_visible.isEmpty ? _all : _visible, _card);
                    },
                  ),
                ListTile(
                  title: Text('All sounds', style: soundText(size: 14)),
                  onTap: () {
                    Navigator.pop(ctx);
                    setState(() {
                      _view = 'All sounds';
                      _tab = 0;
                    });
                  },
                ),
                ListTile(
                  title: Text('Saved sounds', style: soundText(size: 14)),
                  onTap: () {
                    Navigator.pop(ctx);
                    setState(() {
                      _tab = 3;
                      _view = 'All sounds';
                    });
                  },
                ),
                ListTile(
                  title: Text('Settings', style: soundText(size: 14)),
                  onTap: () {
                    Navigator.pop(ctx);
                    _openSettings();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    final words = _visible;
    return Scaffold(
      backgroundColor: SoundLook.bg,
      body: Stack(
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF2A1C16), Color(0xFF120C09), Color(0xFF0C0908)],
              ),
            ),
            child: SizedBox.expand(),
          ),
          SafeArea(
            bottom: false,
            child: _tab == 1
                ? _MixPane(
                    pad: _pad,
                    playing: PlaybackSession.instance.playing,
                    onPad: (v) => setState(() => _pad = v),
                    onPlay: _playMix,
                    onBack: () => setState(() => _tab = 0),
                  )
                : _LibraryScroll(
                    scroll: _scroll,
                    search: _search,
                    view: _view,
                    category: _category,
                    categories: _categories,
                    words: words,
                    card: _card.clamp(0, words.isEmpty ? 0 : words.length - 1),
                    minutes: PracticeProgress.instance.totalMinutes,
                    soundCount: _all.length,
                    savedOnly: _tab == 3,
                    embedded: widget.embedded,
                    bottomPad: bottom + 78,
                    onQuery: (v) => setState(() => _query = v),
                    onView: (v) => setState(() {
                      _view = v;
                      if (v == 'All sounds') _category = null;
                    }),
                    onCard: (i) => setState(() => _card = i),
                    onCategory: (c) => setState(() {
                      _category = c;
                      _view = 'All sounds';
                      _tab = 0;
                      _card = 0;
                    }),
                    onOpen: _openPreview,
                    onMore: () => _openMore(words.isEmpty ? null : words[_card.clamp(0, words.length - 1)]),
                    onBack: () => Navigator.of(context).maybePop(),
                  ),
          ),
          if (_tab != 1)
            Positioned(
              left: 16,
              right: 16,
              bottom: 10 + bottom,
              child: Row(
                children: [
                  Expanded(
                    child: SoundGlass(
                      radius: 28,
                      blur: 22,
                      fill: const Color(0x3314100E),
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _NavDot(
                            icon: Icons.home_rounded,
                            label: 'Library',
                            active: _tab == 0 && _view == 'Collections',
                            onTap: () => setState(() {
                              _tab = 0;
                              _view = 'Collections';
                              _category = null;
                            }),
                          ),
                          _NavDot(
                            icon: Icons.graphic_eq_rounded,
                            label: 'All sounds',
                            active: _view == 'All sounds' && _tab == 0,
                            onTap: () => setState(() {
                              _tab = 0;
                              _view = 'All sounds';
                            }),
                          ),
                          _NavDot(
                            icon: Icons.blur_on_rounded,
                            label: 'Mix',
                            active: false,
                            onTap: () => setState(() => _tab = 1),
                          ),
                          _NavDot(
                            icon: Icons.favorite_border_rounded,
                            label: 'Saved',
                            active: _tab == 3,
                            onTap: () => setState(() {
                              _tab = 3;
                              _view = 'All sounds';
                            }),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SoundGlass(
                    radius: 24,
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const StoreScreen(),
                        ),
                      );
                    },
                    child: const SizedBox(
                      width: 46,
                      height: 46,
                      child: Icon(Icons.add_rounded, color: SoundLook.white),
                    ),
                  ),
                ],
              ),
            ),
          Positioned(
            right: 16,
            bottom: (_tab == 1 ? 16 : 64) + bottom,
            child: SoundGlass(
              radius: 18,
              onTap: _openSettings,
              child: const Tooltip(
                message: 'Settings',
                child: SizedBox(
                  width: 36,
                  height: 36,
                  child: Icon(Icons.tune_rounded, color: SoundLook.white, size: 18),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavDot extends StatelessWidget {
  const _NavDot({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: active ? const Color(0xFF7DDBC8) : Colors.transparent,
          ),
          child: Icon(
            icon,
            size: 18,
            color: active ? const Color(0xFF10211C) : SoundLook.white,
          ),
        ),
      ),
    );
  }
}

class _LibraryScroll extends StatelessWidget {
  const _LibraryScroll({
    required this.scroll,
    required this.search,
    required this.view,
    required this.category,
    required this.categories,
    required this.words,
    required this.card,
    required this.minutes,
    required this.soundCount,
    required this.savedOnly,
    required this.embedded,
    required this.bottomPad,
    required this.onQuery,
    required this.onView,
    required this.onCard,
    required this.onCategory,
    required this.onOpen,
    required this.onMore,
    required this.onBack,
  });

  final ScrollController scroll;
  final TextEditingController search;
  final String view;
  final String? category;
  final List<String> categories;
  final List<Word> words;
  final int card;
  final int minutes;
  final int soundCount;
  final bool savedOnly;
  final bool embedded;
  final double bottomPad;
  final ValueChanged<String> onQuery;
  final ValueChanged<String> onView;
  final ValueChanged<int> onCard;
  final ValueChanged<String> onCategory;
  final void Function(List<Word> words, int index) onOpen;
  final VoidCallback onMore;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final showList = view == 'All sounds' || category != null || savedOnly;
    return CustomScrollView(
      key: const ValueKey('sound-library-scroll'),
      controller: scroll,
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 4, 14, 0),
            child: SizedBox(
              height: 40,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: SoundGlass(
                      radius: 18,
                      onTap: onBack,
                      child: const SizedBox(
                        width: 36,
                        height: 36,
                        child: Icon(Icons.arrow_back_rounded,
                            color: SoundLook.white, size: 18),
                      ),
                    ),
                  ),
                  Text(
                    savedOnly ? 'Saved sounds' : 'Sound Library',
                    style: soundText(size: 15, weight: FontWeight.w300),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: SoundGlass(
                      radius: 18,
                      onTap: onMore,
                      child: const SizedBox(
                        width: 36,
                        height: 36,
                        child: Icon(Icons.more_horiz_rounded,
                            color: SoundLook.white, size: 18),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text(
              'You listened $minutes min across $soundCount sounds.',
              style: soundText(size: 13, weight: FontWeight.w300, color: SoundLook.mute),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
            child: Row(
              children: [
                Flexible(
                  child: _ModeChip(
                    label: 'Collections',
                    on: view == 'Collections' && !savedOnly,
                    onTap: () => onView('Collections'),
                  ),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: _ModeChip(
                    label: 'All sounds',
                    on: view == 'All sounds' || savedOnly,
                    onTap: () => onView('All sounds'),
                  ),
                ),
                const SizedBox(width: 8),
                Text('Minutes', style: soundText(size: 11, color: SoundLook.mute)),
                const SizedBox(width: 4),
                Text('$minutes', style: soundText(size: 13, weight: FontWeight.w300)),
              ],
            ),
          ),
        ),
        if (words.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
              child: Text(
                savedOnly
                    ? 'No saved sounds yet. Open a preview and tap the heart.'
                    : 'No sounds match this search.',
                style: soundText(size: 13, color: SoundLook.mute),
              ),
            ),
          )
        else ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: 10),
              child: _CardStack(
                words: words,
                index: card,
                onCard: onCard,
                onPlay: () => onOpen(words, card),
                onOpenCard: (i) => onOpen(words, i),
                onMore: onMore,
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < words.length.clamp(0, 5); i++)
                    Container(
                      width: i == card.clamp(0, 4) ? 6 : 5,
                      height: i == card.clamp(0, 4) ? 6 : 5,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i == card
                            ? SoundLook.white
                            : const Color(0x55FFFFFF),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
        if (!showList)
          SliverPadding(
            padding: EdgeInsets.fromLTRB(14, 4, 14, bottomPad),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 1.35,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, i) {
                  final cats = categories.isEmpty ? const ['Library'] : categories;
                  final name = cats[i % cats.length];
                  return _CollectionCard(
                    title: name,
                    asset: SoundLibraryAssets.all[i % SoundLibraryAssets.all.length],
                    onTap: () => onCategory(name),
                  );
                },
                childCount: (categories.isEmpty ? 4 : categories.length).clamp(4, 12),
              ),
            ),
          )
        else ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 8),
              child: SoundGlass(
                radius: 14,
                blur: 16,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: TextField(
                  controller: search,
                  onChanged: onQuery,
                  style: soundText(size: 13),
                  cursorColor: SoundLook.glow,
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    hintText: 'Search sounds',
                    hintStyle: soundText(size: 13, color: SoundLook.mute),
                    icon: const Icon(Icons.search_rounded,
                        color: SoundLook.mute, size: 16),
                  ),
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(14, 0, 14, bottomPad),
            sliver: SliverList.builder(
              itemCount: words.length,
              itemBuilder: (context, i) {
                final word = words[i];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: SoundGlass(
                    onTap: () => onOpen(words, i),
                    radius: 14,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    child: Row(
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(
                            color: SoundLook.orange,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(word.word, style: soundText(size: 14)),
                              Text(
                                word.meaning.isEmpty ? 'NowssB sound' : word.meaning,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: soundText(size: 11, color: SoundLook.mute),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.play_arrow_rounded,
                            color: SoundLook.white, size: 18),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );
  }
}

class _ModeChip extends StatelessWidget {
  const _ModeChip({required this.label, required this.on, required this.onTap});
  final String label;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: on ? SoundLook.white : const Color(0x14FFFFFF),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0x2EFFFFFF)),
        ),
        child: Text(
          label,
          style: soundText(
            size: 12,
            color: on ? SoundLook.bg : SoundLook.white,
          ),
        ),
      ),
    );
  }
}

class _CardStack extends StatelessWidget {
  const _CardStack({
    required this.words,
    required this.index,
    required this.onCard,
    required this.onPlay,
    required this.onOpenCard,
    required this.onMore,
  });

  final List<Word> words;
  final int index;
  final ValueChanged<int> onCard;
  final VoidCallback onPlay;
  final ValueChanged<int> onOpenCard;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final word = words[index];
    final duration = soundDurationSeconds(word);
    return SizedBox(
      height: 248,
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          Positioned(
            left: 28,
            right: 28,
            top: 0,
            child: Container(
              height: 18,
              decoration: BoxDecoration(
                color: const Color(0x33241812),
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          Positioned(
            left: 18,
            right: 18,
            top: 8,
            child: Container(
              height: 18,
              decoration: BoxDecoration(
                color: const Color(0x55241812),
                borderRadius: BorderRadius.circular(18),
              ),
            ),
          ),
          Positioned.fill(
            top: 16,
            child: PageView.builder(
              itemCount: words.length,
              controller: PageController(viewportFraction: 0.92),
              onPageChanged: onCard,
              itemBuilder: (context, i) {
                final item = words[i];
                final asset = SoundLibraryAssets.all[i % SoundLibraryAssets.all.length];
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: GestureDetector(
                    onTap: () => onOpenCard(i),
                    child: ClipRRect(
                    borderRadius: BorderRadius.circular(26),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        SoundArt(asset: asset),
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Color(0x66000000),
                                Color(0x14000000),
                                Color(0x99000000),
                              ],
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(14, 12, 12, 10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.word,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: soundText(
                                            size: 24,
                                            weight: FontWeight.w300,
                                          ),
                                        ),
                                        Text(
                                          '${soundClock(soundDurationSeconds(item))}  ·  ${item.categories.isEmpty ? 'Library' : item.categories.first}',
                                          style: soundText(
                                            size: 11,
                                            color: SoundLook.mute,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  GestureDetector(
                                    onTap: onMore,
                                    child: Text('···',
                                        style: soundText(size: 18)),
                                  ),
                                ],
                              ),
                              const Spacer(),
                              Center(
                                child: GestureDetector(
                                  onTap: i == index ? onPlay : () => onCard(i),
                                  child: SizedBox(
                                    width: 120,
                                    height: 54,
                                    child: Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        CustomPaint(
                                          size: const Size(120, 28),
                                          painter: _WavePainter(),
                                        ),
                                        SoundGlass(
                                          radius: 22,
                                          blur: 16,
                                          fill: const Color(0x33FFFFFF),
                                          child: const SizedBox(
                                            width: 44,
                                            height: 44,
                                            child: Icon(Icons.play_arrow_rounded,
                                                color: SoundLook.white),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const Spacer(),
                              Row(
                                children: [
                                  Text('00:00',
                                      style: soundText(
                                          size: 11, color: SoundLook.mute)),
                                  const Spacer(),
                                  Text(soundClock(duration),
                                      style: soundText(
                                          size: 11, color: SoundLook.mute)),
                                ],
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
            ),
          ),
        ],
      ),
    );
  }
}

class _WavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0x00E4572E), Color(0xFFE4572E), Color(0x00FD8D40)],
      ).createShader(Offset.zero & size)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    final mid = size.height / 2;
    for (var i = 0; i < 18; i++) {
      final x = size.width * (i / 17);
      final h = 4.0 + (i % 5) * 2.2;
      canvas.drawLine(Offset(x, mid - h), Offset(x, mid + h), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _CollectionCard extends StatelessWidget {
  const _CollectionCard({
    required this.title,
    required this.asset,
    required this.onTap,
  });

  final String title;
  final String asset;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SoundGlass(
      radius: 18,
      blur: 18,
      fill: const Color(0x1414100E),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 6),
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: soundText(size: 13, weight: FontWeight.w300),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SoundArt(asset: asset),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MixPane extends StatelessWidget {
  const _MixPane({
    required this.pad,
    required this.playing,
    required this.onPad,
    required this.onPlay,
    required this.onBack,
  });

  final Offset pad;
  final bool playing;
  final ValueChanged<Offset> onPad;
  final VoidCallback onPlay;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SoundGlass(
                radius: 18,
                onTap: onBack,
                child: const SizedBox(
                  width: 36,
                  height: 36,
                  child: Icon(Icons.arrow_back_rounded,
                      color: SoundLook.white, size: 18),
                ),
              ),
              const SizedBox(width: 10),
              Text('Mix pad', style: soundText(size: 18, weight: FontWeight.w300)),
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) {
                return GestureDetector(
                  onPanUpdate: (d) {
                    onPad(Offset(
                      (d.localPosition.dx / box.maxWidth).clamp(0.0, 1.0),
                      (d.localPosition.dy / box.maxHeight).clamp(0.0, 1.0),
                    ));
                  },
                  onTapDown: (d) {
                    onPad(Offset(
                      (d.localPosition.dx / box.maxWidth).clamp(0.0, 1.0),
                      (d.localPosition.dy / box.maxHeight).clamp(0.0, 1.0),
                    ));
                  },
                  child: CustomPaint(
                    painter: _PadPainter(pad, playing),
                    child: const SizedBox.expand(),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          SoundGlass(
            radius: 20,
            fill: const Color(0x33E4572E),
            onTap: onPlay,
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Center(
              child: Text('Play this mix', style: soundText(size: 14)),
            ),
          ),
        ],
      ),
    );
  }
}

class _PadPainter extends CustomPainter {
  const _PadPainter(this.pad, this.playing);
  final Offset pad;
  final bool playing;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(24)),
      Paint()..color = const Color(0xFF141210),
    );
    final dot = Paint()..color = const Color(0x55FFFFFF);
    const step = 14.0;
    for (var x = 18.0; x < size.width - 12; x += step) {
      for (var y = 18.0; y < size.height - 12; y += step) {
        canvas.drawCircle(Offset(x, y), 1.3, dot);
      }
    }
    final ribbon = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.bottomLeft,
        end: Alignment.topRight,
        colors: [
          Color(0x003A7BFF),
          Color(0xF2FFFFFF),
          Color(0x99A8D4FF),
          Color(0x00FFFFFF),
        ],
      ).createShader(rect)
      ..strokeWidth = playing ? 22 : 16
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    final path = Path()
      ..moveTo(size.width * 0.18, size.height * 0.92)
      ..cubicTo(
        size.width * 0.28,
        size.height * 0.62,
        size.width * 0.55,
        size.height * 0.48,
        size.width * 0.82,
        size.height * 0.08,
      );
    canvas.drawPath(path, ribbon);
    final c = Offset(size.width * pad.dx, size.height * pad.dy);
    canvas.drawCircle(c, 14, Paint()..color = const Color(0x66E4572E));
    canvas.drawCircle(c, 7, Paint()..color = SoundLook.orange);
    final label = TextPainter(textDirection: TextDirection.ltr);
    void drawLabel(String text, Offset at) {
      label.text = TextSpan(
        text: text,
        style: const TextStyle(
          color: Color(0xCCFFFFFF),
          fontSize: 11,
          fontFamily: 'Inter',
        ),
      );
      label.layout();
      label.paint(canvas, at);
    }

    drawLabel('X', Offset(size.width / 2 - 4, 6));
    drawLabel('Y', const Offset(8, 8));
    drawLabel('Z', Offset(size.width / 2 - 4, size.height - 18));
    drawLabel('YL', Offset(6, size.height / 2 - 6));
    drawLabel('YR', Offset(size.width - 22, size.height / 2 - 6));
  }

  @override
  bool shouldRepaint(covariant _PadPainter oldDelegate) =>
      oldDelegate.pad != pad || oldDelegate.playing != playing;
}
