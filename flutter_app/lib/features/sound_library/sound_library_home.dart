/// Rebuilt Sound library home: collections, stats, mix pad, preview.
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
  String _query = '';
  String _view = 'Collections';
  String? _category;
  int _tab = 0;
  Offset _pad = const Offset(0.62, 0.38);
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
    for (final asset in kSoundArts) {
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

  String get _favCategory {
    final counts = <String, int>{};
    for (final s in PracticeProgress.instance.sessionsSnapshot) {
      final name = '${s['word'] ?? ''}';
      Word? match;
      for (final w in _all) {
        if (w.word == name) {
          match = w;
          break;
        }
      }
      final cat = (match == null || match.categories.isEmpty)
          ? 'Daily'
          : match.categories.first;
      counts[cat] = (counts[cat] ?? 0) + 1;
    }
    if (counts.isEmpty) {
      return _categories.isEmpty ? 'Daily' : _categories.first;
    }
    final ranked = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return ranked.first.key;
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
                        style: soundText(size: 20, weight: FontWeight.w600)),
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

  @override
  Widget build(BuildContext context) {
    final bottom = widget.embedded
        ? MediaQuery.paddingOf(context).bottom + 108
        : MediaQuery.paddingOf(context).bottom + 18;
    return Scaffold(
      backgroundColor: SoundLook.bg,
      body: Stack(
        children: [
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
                    streak: PracticeProgress.instance.streak,
                    sessions: PracticeProgress.instance.totalSessions,
                    favCategory: _favCategory,
                    savedOnly: _tab == 3,
                    bottomPad: bottom + 72,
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
                    onSettings: _openSettings,
                    onBack: widget.embedded
                        ? null
                        : () => Navigator.of(context).maybePop(),
                  ),
          ),
          Positioned(
            left: 18,
            right: 18,
            bottom: bottom > 80 ? bottom - 64 : 16,
            child: SoundGlass(
              radius: 32,
              fill: const Color(0x40FFFFFF),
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
                    on: _tab == 2,
                    onTap: () {
                      final session = PlaybackSession.instance;
                      final words = session.words.isNotEmpty
                          ? session.words
                          : _visible;
                      _openPreview(words, session.words.isEmpty ? 0 : session.index);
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
        fill: on ? const Color(0xF2FFFFFF) : const Color(0x22FFFFFF),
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
    required this.streak,
    required this.sessions,
    required this.favCategory,
    required this.savedOnly,
    required this.bottomPad,
    required this.onQuery,
    required this.onView,
    required this.onCategory,
    required this.onClearCategory,
    required this.onOpen,
    required this.onPlus,
    required this.onSettings,
    required this.onBack,
  });

  final TextEditingController search;
  final String query;
  final String view;
  final String? category;
  final List<String> categories;
  final List<Word> words;
  final int minutes;
  final int streak;
  final int sessions;
  final String favCategory;
  final bool savedOnly;
  final double bottomPad;
  final ValueChanged<String> onQuery;
  final ValueChanged<String> onView;
  final ValueChanged<String> onCategory;
  final VoidCallback onClearCategory;
  final void Function(List<Word> words, int index) onOpen;
  final VoidCallback onPlus;
  final VoidCallback onSettings;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final tiles = categories.take(4).toList();
    return ListView(
      padding: EdgeInsets.fromLTRB(16, 8, 16, bottomPad),
      children: [
        Row(
          children: [
            if (onBack != null)
              SoundGlass(
                radius: 22,
                onTap: onBack,
                child: const SizedBox(
                  width: 42,
                  height: 42,
                  child: Icon(Icons.arrow_back_rounded, color: SoundLook.white),
                ),
              ),
            if (onBack != null) const SizedBox(width: 10),
            Expanded(
              child: Text(savedOnly ? 'Saved sounds' : 'Sound Library',
                  style: soundText(size: 26, weight: FontWeight.w600)),
            ),
            SoundGlass(
              radius: 22,
              onTap: onSettings,
              child: const SizedBox(
                width: 42,
                height: 42,
                child: Icon(Icons.tune_rounded, color: SoundLook.white),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        SoundGlass(
          radius: 18,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: TextField(
            controller: search,
            onChanged: onQuery,
            style: soundText(),
            cursorColor: SoundLook.glow,
            decoration: InputDecoration(
              border: InputBorder.none,
              hintText: 'Search sounds',
              hintStyle: soundText(color: SoundLook.mute),
              icon: const Icon(Icons.search_rounded, color: SoundLook.mute),
            ),
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 92,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final c in tiles) ...[
                _CatTile(
                  label: c,
                  asset: soundArtFor(c),
                  selected: category == c,
                  onTap: () => onCategory(c),
                ),
                const SizedBox(width: 10),
              ],
              _CatTile(
                label: 'Add',
                asset: 'assets/daily_life/orb.jpg',
                plus: true,
                onTap: onPlus,
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            _Stat(value: '$minutes', label: 'Minutes'),
            _Stat(value: '$streak', label: 'Streak'),
            _Stat(value: favCategory, label: 'Top group'),
          ],
        ),
        const SizedBox(height: 12),
        _TickBar(value: sessions == 0 ? 0.18 : (sessions % 20) / 20),
        const SizedBox(height: 8),
        Row(
          children: [
            _Legend(color: SoundLook.orange, label: 'Listened'),
            const SizedBox(width: 14),
            _Legend(color: SoundLook.white, label: 'Library'),
          ],
        ),
        const SizedBox(height: 16),
        SoundGlass(
          radius: 22,
          padding: const EdgeInsets.all(4),
          child: Row(
            children: [
              for (final label in ['Collections', 'All sounds'])
                Expanded(
                  child: GestureDetector(
                    onTap: () => onView(label),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: view == label
                            ? SoundLook.white
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Text(
                        label,
                        textAlign: TextAlign.center,
                        style: soundText(
                          size: 13,
                          weight: FontWeight.w600,
                          color: view == label ? SoundLook.bg : SoundLook.white,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (view == 'Collections' && category == null && query.isEmpty && !savedOnly)
          _GlowPanel(
            title: 'This week',
            body: words.isEmpty
                ? 'Sounds will appear here when the library loads.'
                : '${words.length} sounds ready to play.',
            onTap: () {
              if (words.isNotEmpty) onOpen(words, 0);
            },
          )
        else ...[
          if (category != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(category!,
                        style: soundText(size: 18, weight: FontWeight.w600)),
                  ),
                  TextButton(
                    onPressed: onClearCategory,
                    child: Text('Clear', style: soundText(color: SoundLook.glow)),
                  ),
                ],
              ),
            ),
          if (words.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 28),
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
    );
  }
}

class _CatTile extends StatelessWidget {
  const _CatTile({
    required this.label,
    required this.asset,
    required this.onTap,
    this.selected = false,
    this.plus = false,
  });

  final String label;
  final String asset;
  final VoidCallback onTap;
  final bool selected;
  final bool plus;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: SizedBox(
          width: 92,
          height: 92,
          child: Stack(
            fit: StackFit.expand,
            children: [
              SoundArt(asset: asset),
              const ColoredBox(color: Color(0x66000000)),
              Center(
                child: plus
                    ? const Icon(Icons.add_rounded,
                        color: SoundLook.white, size: 32)
                    : Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Text(label,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: soundText(size: 11, weight: FontWeight.w600)),
                      ),
              ),
              if (selected)
                const DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.fromBorderSide(
                      BorderSide(color: SoundLook.glow, width: 2),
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
  const _Stat({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: soundText(size: 26, weight: FontWeight.w600)),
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
      height: 16,
      child: CustomPaint(painter: _BarPainter(value.clamp(0.0, 1.0))),
    );
  }
}

class _BarPainter extends CustomPainter {
  const _BarPainter(this.value);
  final double value;

  @override
  void paint(Canvas canvas, Size size) {
    const n = 28;
    final paint = Paint()..strokeCap = StrokeCap.round;
    for (var i = 0; i < n; i++) {
      final x = size.width * (i / (n - 1));
      final on = i / (n - 1) <= value;
      paint
        ..color = on ? SoundLook.orange : const Color(0x55FFFFFF)
        ..strokeWidth = 2;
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
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label, style: soundText(size: 12, color: SoundLook.mute)),
      ],
    );
  }
}

class _GlowPanel extends StatelessWidget {
  const _GlowPanel({
    required this.title,
    required this.body,
    required this.onTap,
  });

  final String title;
  final String body;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 180,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: const RadialGradient(
            center: Alignment(0, 0.2),
            radius: 0.9,
            colors: [Color(0x88E4572E), Color(0xFF1C1410)],
          ),
          border: Border.all(color: const Color(0x33FFFFFF)),
        ),
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: soundText(size: 20, weight: FontWeight.w600)),
            const SizedBox(height: 8),
            Text(body, style: soundText(color: SoundLook.mute)),
            const Spacer(),
            Text('Play the first sound',
                style: soundText(color: SoundLook.glow)),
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
      padding: const EdgeInsets.only(bottom: 10),
      child: SoundGlass(
        onTap: onTap,
        padding: const EdgeInsets.all(10),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                width: 54,
                height: 54,
                child: SoundArt(asset: soundArtFor(word.key)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(word.word,
                      style: soundText(size: 16, weight: FontWeight.w600)),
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
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 160),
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
                  style: soundText(size: 24, weight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 8),
          Text('Drag the orange dot to choose the blend, then play.',
              style: soundText(color: SoundLook.mute)),
          const SizedBox(height: 16),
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
            fill: const Color(0x66E4572E),
            onTap: onPlay,
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Center(
              child: Text('Play this mix',
                  style: soundText(size: 16, weight: FontWeight.w600)),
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
    final bg = Paint()..color = const Color(0xFF161210);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(28)),
      bg,
    );
    final dot = Paint()..color = const Color(0x33FFFFFF);
    const step = 18.0;
    for (var x = 16.0; x < size.width - 8; x += step) {
      for (var y = 16.0; y < size.height - 8; y += step) {
        canvas.drawCircle(Offset(x, y), 1.4, dot);
      }
    }
    final ribbon = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0x00FD8D40), Color(0xCCFD8D40), Color(0x00FFFFFF)],
      ).createShader(Offset.zero & size)
      ..strokeWidth = playing ? 10 : 6
      ..style = PaintingStyle.stroke;
    final path = Path()
      ..moveTo(size.width * 0.1, size.height * 0.8)
      ..quadraticBezierTo(
        size.width * pad.dx,
        size.height * pad.dy,
        size.width * 0.9,
        size.height * 0.2,
      );
    canvas.drawPath(path, ribbon);
    final c = Offset(size.width * pad.dx, size.height * pad.dy);
    canvas.drawCircle(c, 16, Paint()..color = const Color(0x55E4572E));
    canvas.drawCircle(c, 8, Paint()..color = SoundLook.orange);
  }

  @override
  bool shouldRepaint(covariant _PadPainter oldDelegate) =>
      oldDelegate.pad != pad || oldDelegate.playing != playing;
}
