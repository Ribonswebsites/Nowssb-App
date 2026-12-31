/// Sound library home: warm dark summary, photo tiles, frosted panel, mix pad.
library;

import 'dart:ui' show ImageFilter;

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
  String _query = '';
  String _view = 'Collections';
  String? _category;
  int _tab = 0;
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

  int get _listenedPercent {
    final total = _all.length;
    if (total == 0) return 0;
    final heard = PracticeProgress.instance.totalSessions.clamp(0, total);
    return ((heard / total) * 100).round().clamp(0, 100);
  }

  String get _clutch {
    final streak = PracticeProgress.instance.streak;
    if (streak >= 7) return 'High';
    if (streak >= 3) return 'Mid';
    return 'Low';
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
            radius: 28,
            fill: const Color(0xE61C1410),
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
            child: ListenableBuilder(
              listenable: PlaybackSession.instance,
              builder: (_, __) {
                final session = PlaybackSession.instance;
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Sound output',
                        style: soundText(size: 20, weight: FontWeight.w500)),
                    const SizedBox(height: 6),
                    Text('Volume and loop for the current session.',
                        style: soundText(size: 13, color: SoundLook.mute)),
                    const SizedBox(height: 14),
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
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Text(
                              session.loop ? 'Loop on' : 'Loop off',
                              textAlign: TextAlign.center,
                              style: soundText(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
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
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Text('Player settings',
                                textAlign: TextAlign.center,
                                style: soundText()),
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

  void _openMore() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: SoundGlass(
            radius: 28,
            fill: const Color(0xE61C1410),
            padding: const EdgeInsets.fromLTRB(8, 10, 8, 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  title: Text('Mix pad', style: soundText()),
                  onTap: () {
                    Navigator.pop(ctx);
                    setState(() => _tab = 1);
                  },
                ),
                ListTile(
                  title: Text('Saved sounds', style: soundText()),
                  onTap: () {
                    Navigator.pop(ctx);
                    setState(() {
                      _tab = 3;
                      _view = 'All sounds';
                    });
                  },
                ),
                ListTile(
                  title: Text('Settings', style: soundText()),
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
    return Scaffold(
      backgroundColor: SoundLook.bg,
      body: Stack(
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF3A2218), Color(0xFF1A100C), Color(0xFF0E0A08)],
              ),
            ),
            child: SizedBox.expand(),
          ),
          const Align(
            alignment: Alignment(0.15, -0.55),
            child: IgnorePointer(
              child: SizedBox(
                width: 340,
                height: 340,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [Color(0x66E4572E), Color(0x00E4572E)],
                    ),
                  ),
                ),
              ),
            ),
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
                : _HomePane(
                    search: _search,
                    query: _query,
                    view: _view,
                    category: _category,
                    categories: _categories,
                    words: _visible,
                    minutes: PracticeProgress.instance.totalMinutes,
                    percent: _listenedPercent,
                    clutch: _clutch,
                    sessions: PracticeProgress.instance.totalSessions,
                    savedOnly: _tab == 3,
                    bottomPad: bottom + 92,
                    onQuery: (v) => setState(() => _query = v),
                    onView: (v) => setState(() {
                      _view = v;
                      if (v == 'All sounds') _category = null;
                    }),
                    onCategory: (c) => setState(() {
                      _category = c;
                      _view = 'All sounds';
                      _tab = 0;
                    }),
                    onClearCategory: () => setState(() => _category = null),
                    onOpen: (words, i) => _openPreview(words, i),
                    onPlus: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                            builder: (_) => const StoreScreen()),
                      );
                    },
                    onMic: () => setState(() {
                      _view = 'All sounds';
                      _tab = 0;
                    }),
                    onRain: () {
                      final words = _all;
                      if (words.isNotEmpty) _openPreview(words, 0);
                    },
                    onMore: _openMore,
                    onBack: () => Navigator.of(context).maybePop(),
                  ),
          ),
          Positioned(
            left: 22,
            right: 22,
            bottom: 12 + bottom,
            child: SoundGlass(
              radius: 32,
              blur: 26,
              fill: const Color(0x3314100E),
              border: const Color(0x33FFFFFF),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _NavIcon(
                    icon: Icons.grid_view_rounded,
                    label: 'Library',
                    on: _tab == 0,
                    onTap: () => setState(() => _tab = 0),
                  ),
                  _NavIcon(
                    icon: Icons.blur_on_rounded,
                    label: 'Mix',
                    on: _tab == 1,
                    onTap: () => setState(() => _tab = 1),
                  ),
                  _NavIcon(
                    icon: Icons.play_circle_outline_rounded,
                    label: 'Now playing',
                    on: false,
                    onTap: () {
                      final session = PlaybackSession.instance;
                      final words =
                          session.words.isNotEmpty ? session.words : _visible;
                      _openPreview(
                          words, session.words.isEmpty ? 0 : session.index);
                    },
                  ),
                  _NavIcon(
                    icon: Icons.favorite_border_rounded,
                    label: 'Saved',
                    on: _tab == 3,
                    onTap: () => setState(() {
                      _tab = 3;
                      _view = 'All sounds';
                    }),
                  ),
                  _NavIcon(
                    icon: Icons.tune_rounded,
                    label: 'Settings',
                    on: false,
                    onTap: _openSettings,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavIcon extends StatelessWidget {
  const _NavIcon({
    required this.icon,
    required this.label,
    required this.on,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      child: SoundGlass(
        radius: 22,
        blur: 18,
        fill: on ? const Color(0xE6FFFFFF) : const Color(0x14FFFFFF),
        onTap: onTap,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Icon(icon,
              color: on ? SoundLook.bg : SoundLook.white, size: 20),
        ),
      ),
    );
  }
}

class _HomePane extends StatelessWidget {
  const _HomePane({
    required this.search,
    required this.query,
    required this.view,
    required this.category,
    required this.categories,
    required this.words,
    required this.minutes,
    required this.percent,
    required this.clutch,
    required this.sessions,
    required this.savedOnly,
    required this.bottomPad,
    required this.onQuery,
    required this.onView,
    required this.onCategory,
    required this.onClearCategory,
    required this.onOpen,
    required this.onPlus,
    required this.onMic,
    required this.onRain,
    required this.onMore,
    required this.onBack,
  });

  final TextEditingController search;
  final String query;
  final String view;
  final String? category;
  final List<String> categories;
  final List<Word> words;
  final int minutes;
  final int percent;
  final String clutch;
  final int sessions;
  final bool savedOnly;
  final double bottomPad;
  final ValueChanged<String> onQuery;
  final ValueChanged<String> onView;
  final ValueChanged<String> onCategory;
  final VoidCallback onClearCategory;
  final void Function(List<Word> words, int index) onOpen;
  final VoidCallback onPlus;
  final VoidCallback onMic;
  final VoidCallback onRain;
  final VoidCallback onMore;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final showList =
        view == 'All sounds' || category != null || query.isNotEmpty || savedOnly;
    return ListView(
      padding: EdgeInsets.fromLTRB(18, 6, 18, bottomPad),
      children: [
        SizedBox(
          height: 46,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: SoundGlass(
                  radius: 22,
                  onTap: onBack,
                  child: const SizedBox(
                    width: 42,
                    height: 42,
                    child:
                        Icon(Icons.arrow_back_rounded, color: SoundLook.white),
                  ),
                ),
              ),
              Text(
                savedOnly ? 'Saved sounds' : 'Sound Library',
                style: soundText(size: 17, weight: FontWeight.w300),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: SoundGlass(
                  radius: 22,
                  onTap: onMore,
                  child: const SizedBox(
                    width: 42,
                    height: 42,
                    child:
                        Icon(Icons.more_horiz_rounded, color: SoundLook.white),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _PhotoTile(
                plus: true,
                onTap: onPlus,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _PhotoTile(
                asset: SoundLibraryAssets.mic,
                onTap: onMic,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _PhotoTile(
                asset: SoundLibraryAssets.rain,
                onTap: onRain,
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            _Stat(value: '$minutes', label: 'Minutes'),
            _Stat(value: '$percent%', label: 'Listened', center: true),
            _Stat(value: clutch, label: 'Streak', end: true),
          ],
        ),
        const SizedBox(height: 12),
        _TickBar(
          value: sessions == 0 ? 0.22 : ((sessions % 12) / 12).clamp(0.12, 1.0),
        ),
        const SizedBox(height: 10),
        const Row(
          children: [
            _Legend(color: SoundLook.orange, label: 'Listened'),
            Spacer(),
            _Legend(color: SoundLook.white, label: 'Library'),
          ],
        ),
        const SizedBox(height: 18),
        SoundGlass(
          radius: 28,
          blur: 26,
          fill: const Color(0x12FFFFFF),
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      savedOnly
                          ? 'Saved'
                          : (category ?? (showList ? 'All sounds' : 'This week')),
                      style: soundText(size: 18, weight: FontWeight.w400),
                    ),
                  ),
                  SoundGlass(
                    radius: 18,
                    blur: 16,
                    fill: const Color(0x14FFFFFF),
                    padding: const EdgeInsets.all(3),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final label in ['Collections', 'All sounds'])
                          GestureDetector(
                            onTap: () => onView(label),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 7),
                              decoration: BoxDecoration(
                                color: view == label
                                    ? SoundLook.white
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Text(
                                label,
                                style: soundText(
                                  size: 12,
                                  weight: FontWeight.w400,
                                  color: view == label
                                      ? SoundLook.bg
                                      : SoundLook.white,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (!showList)
                _GlowBody(
                  categories: categories,
                  count: words.length,
                  onCategory: onCategory,
                  onPlay: () {
                    if (words.isNotEmpty) onOpen(words, 0);
                  },
                )
              else ...[
                SoundGlass(
                  radius: 16,
                  blur: 16,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: TextField(
                    controller: search,
                    onChanged: onQuery,
                    style: soundText(size: 14),
                    cursorColor: SoundLook.glow,
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      hintText: 'Search sounds',
                      hintStyle: soundText(size: 14, color: SoundLook.mute),
                      icon: const Icon(Icons.search_rounded,
                          color: SoundLook.mute, size: 18),
                    ),
                  ),
                ),
                if (category != null)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: onClearCategory,
                      child:
                          Text('Clear', style: soundText(color: SoundLook.glow)),
                    ),
                  ),
                const SizedBox(height: 8),
                if (words.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    child: Text(
                      savedOnly
                          ? 'No saved sounds yet. Open a preview and tap the heart.'
                          : 'No sounds match this search.',
                      style: soundText(color: SoundLook.mute),
                    ),
                  )
                else
                  for (var i = 0; i < words.length; i++)
                    _SoundRow(
                      word: words[i],
                      onTap: () => onOpen(words, i),
                    ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _PhotoTile extends StatelessWidget {
  const _PhotoTile({required this.onTap, this.asset, this.plus = false});

  final VoidCallback onTap;
  final String? asset;
  final bool plus;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: AspectRatio(
          aspectRatio: 1,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (plus)
                ImageFiltered(
                  imageFilter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                  child: const SoundArt(asset: SoundLibraryAssets.vinyl),
                )
              else
                SoundArt(asset: asset!),
              if (plus)
                BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x33FFFFFF), Color(0x14FFFFFF)],
                      ),
                      border: Border.fromBorderSide(
                        BorderSide(color: Color(0x2EFFFFFF)),
                      ),
                    ),
                  ),
                ),
              if (plus)
                const Center(
                  child: SoundGlass(
                    radius: 22,
                    blur: 22,
                    fill: Color(0x1AFFFFFF),
                    border: Color(0x33FFFFFF),
                    child: SizedBox(
                      width: 44,
                      height: 44,
                      child: Icon(Icons.add_rounded,
                          color: SoundLook.white, size: 26),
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

class _Stat extends StatelessWidget {
  const _Stat({
    required this.value,
    required this.label,
    this.center = false,
    this.end = false,
  });

  final String value;
  final String label;
  final bool center;
  final bool end;

  @override
  Widget build(BuildContext context) {
    final align = end
        ? CrossAxisAlignment.end
        : center
            ? CrossAxisAlignment.center
            : CrossAxisAlignment.start;
    return Expanded(
      child: Column(
        crossAxisAlignment: align,
        children: [
          Text(value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: soundText(size: 32, weight: FontWeight.w300)),
          Text(label, style: soundText(size: 12, color: SoundLook.mute)),
        ],
      ),
    );
  }
}

class _TickBar extends StatelessWidget {
  const _TickBar({required this.value});
  final double value;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 14,
      child: CustomPaint(painter: _BarPainter(value.clamp(0.0, 1.0))),
    );
  }
}

class _BarPainter extends CustomPainter {
  const _BarPainter(this.value);
  final double value;

  @override
  void paint(Canvas canvas, Size size) {
    const n = 36;
    final paint = Paint()..strokeCap = StrokeCap.round;
    for (var i = 0; i < n; i++) {
      final x = size.width * (i / (n - 1));
      final t = i / (n - 1);
      final orange = t <= value && i % 5 != 0;
      final white = t <= value && i % 5 == 0;
      paint
        ..color = orange
            ? SoundLook.orange
            : white
                ? SoundLook.white
                : const Color(0x44FFFFFF)
        ..strokeWidth = white ? 2.4 : 1.6;
      canvas.drawLine(Offset(x, 2), Offset(x, size.height - 2), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _BarPainter oldDelegate) =>
      oldDelegate.value != value;
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label, style: soundText(size: 12, color: SoundLook.mute)),
      ],
    );
  }
}

class _GlowBody extends StatelessWidget {
  const _GlowBody({
    required this.categories,
    required this.count,
    required this.onCategory,
    required this.onPlay,
  });

  final List<String> categories;
  final int count;
  final ValueChanged<String> onCategory;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPlay,
      child: Container(
        height: 280,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: const RadialGradient(
            center: Alignment(0.05, 0.2),
            radius: 0.95,
            colors: [Color(0xCCE4572E), Color(0x66C44A28), Color(0x22120C09)],
          ),
        ),
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              count == 0
                  ? 'Sounds will appear here when the library loads.'
                  : '$count sounds ready to play.',
              style: soundText(size: 13, color: SoundLook.mute),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: ListView(
                children: [
                  for (final c in categories.take(6))
                    GestureDetector(
                      onTap: () => onCategory(c),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Text(c, style: soundText(size: 15)),
                      ),
                    ),
                ],
              ),
            ),
            Text('Play the first sound',
                style: soundText(size: 13, color: SoundLook.glow)),
          ],
        ),
      ),
    );
  }
}

class _SoundRow extends StatelessWidget {
  const _SoundRow({required this.word, required this.onTap});
  final Word word;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: SoundGlass(
        onTap: onTap,
        radius: 16,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                color: SoundLook.orange,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(word.word, style: soundText(size: 15)),
                  Text(
                    word.meaning.isEmpty ? 'NowssB sound' : word.meaning,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: soundText(size: 12, color: SoundLook.mute),
                  ),
                ],
              ),
            ),
            const Icon(Icons.play_arrow_rounded, color: SoundLook.white),
          ],
        ),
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
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SoundGlass(
                radius: 22,
                onTap: onBack,
                child: const SizedBox(
                  width: 42,
                  height: 42,
                  child: Icon(Icons.arrow_back_rounded, color: SoundLook.white),
                ),
              ),
              const SizedBox(width: 12),
              Text('Mix pad',
                  style: soundText(size: 20, weight: FontWeight.w300)),
            ],
          ),
          const SizedBox(height: 14),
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
          const SizedBox(height: 12),
          SoundGlass(
            radius: 24,
            fill: const Color(0x33E4572E),
            onTap: onPlay,
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Center(
              child: Text('Play this mix', style: soundText(size: 16)),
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
      RRect.fromRectAndRadius(rect, const Radius.circular(28)),
      Paint()..color = const Color(0xFF141210),
    );
    final dot = Paint()..color = const Color(0x55FFFFFF);
    const step = 16.0;
    for (var x = 22.0; x < size.width - 16; x += step) {
      for (var y = 22.0; y < size.height - 16; y += step) {
        canvas.drawCircle(Offset(x, y), 1.5, dot);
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
      ..strokeWidth = playing ? 26 : 20
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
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
    canvas.drawCircle(c, 18, Paint()..color = const Color(0x66E4572E));
    canvas.drawCircle(c, 9, Paint()..color = SoundLook.orange);

    final label = TextPainter(textDirection: TextDirection.ltr);
    void drawLabel(String text, Offset at) {
      label.text = TextSpan(
        text: text,
        style: const TextStyle(
          color: Color(0xCCFFFFFF),
          fontSize: 12,
          fontFamily: 'Inter',
        ),
      );
      label.layout();
      label.paint(canvas, at);
    }

    drawLabel('X', Offset(size.width / 2 - 4, 8));
    drawLabel('Y', const Offset(10, 10));
    drawLabel('Z', Offset(size.width / 2 - 4, size.height - 22));
    drawLabel('YL', Offset(8, size.height / 2 - 8));
    drawLabel('YR', Offset(size.width - 24, size.height / 2 - 8));
  }

  @override
  bool shouldRepaint(covariant _PadPainter oldDelegate) =>
      oldDelegate.pad != pad || oldDelegate.playing != playing;
}
