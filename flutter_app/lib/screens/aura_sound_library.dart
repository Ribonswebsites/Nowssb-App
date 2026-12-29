/// Player-sheet Sound Library.
///
/// Layout from Instagram Df-CjzkDJOr slide 10: steel-blue light from the top
/// right, dotted wordmark, glass pills, summary line, two round glass buttons,
/// a thin vertical wheel with blurred neighbours, and stacked photo cards.
/// The main Library tab still uses [SoundLibraryScreen].
library;

import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../data/content.dart';
import '../data/models.dart';
import '../data/playback_session.dart';
import '../data/practice_progress.dart';
import 'notifications_sheet.dart';
import 'practice.dart';
import 'practice_player.dart';
import 'sound_library.dart';
import 'store.dart';
import 'word_detail.dart';

const _kCardArts = <String>[
  'assets/images/player_lib_card_teal_pink.jpg',
  'assets/images/player_lib_card_teal_rose.jpg',
  'assets/images/player_lib_card_teal_magenta.jpg',
];

const _kSans = 'Outfit';

class AuraSoundLibraryScreen extends StatefulWidget {
  const AuraSoundLibraryScreen({super.key});

  @override
  State<AuraSoundLibraryScreen> createState() => _AuraSoundLibraryScreenState();
}

class _AuraSoundLibraryScreenState extends State<AuraSoundLibraryScreen> {
  String _chip = 'All';
  int _index = 0;
  late final FixedExtentScrollController _wheel;

  @override
  void initState() {
    super.initState();
    _wheel = FixedExtentScrollController();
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
        return live.isNotEmpty ? live.take(8).toList() : all.take(1).toList();
      case 'My Words':
        return practiced();
      case 'Purchased':
        return all.where((w) => w.price == 0).toList();
      default:
        return all.where((w) => w.categories.contains(_chip)).toList();
    }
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

  void _play(List<Word> words) {
    if (words.isEmpty) return;
    final i = _index.clamp(0, words.length - 1);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PracticePlayerScreen(
          words: words.sublist(i),
          title: words[i].word,
        ),
      ),
    );
  }

  void _openWord(Word w) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => WordDetail(word: w)));
  }

  Future<void> _pickFilter(List<String> chips) async {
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
              title: const Text('Open Store', style: TextStyle(fontFamily: _kSans, color: Colors.white70)),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const StoreScreen()));
              },
            ),
            ListTile(
              title: const Text('Practice', style: TextStyle(fontFamily: _kSans, color: Colors.white70)),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const PracticeScreen()));
              },
            ),
            ListTile(
              title: const Text('Full library list', style: TextStyle(fontFamily: _kSans, color: Colors.white70)),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SoundLibraryScreen()));
              },
            ),
          ],
        ),
      ),
    );
    if (chosen == null || !mounted) return;
    setState(() {
      _chip = chosen;
      _index = 0;
    });
    if (_wheel.hasClients) _wheel.jumpToItem(0);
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

  String _clockLabel(List<Word> words) {
    final session = PlaybackSession.instance;
    if (session.playing && session.word != null) return 'Playing';
    final mins = PracticeProgress.instance.totalMinutes;
    if (mins > 0) return PracticeProgress.instance.timeLabel;
    return '${words.length} words';
  }

  @override
  Widget build(BuildContext context) {
    final all = _all;
    final words = _chosen(all);
    if (_index >= words.length) _index = words.isEmpty ? 0 : words.length - 1;
    final chips = _chips(all);
    final selected = words.isEmpty ? null : words[_index];
    final width = MediaQuery.sizeOf(context).width;

    return Material(
      color: Colors.transparent,
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        child: Stack(
          fit: StackFit.expand,
          children: [
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [
                    Color(0xFF6E8FB4),
                    Color(0xFF2C4A70),
                    Color(0xFF122038),
                    Color(0xFF07090F),
                  ],
                  stops: [0, 0.28, 0.62, 1],
                ),
              ),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0.92, -0.95),
                  radius: 1.15,
                  colors: [Color(0xCC9BB6D4), Color(0x553A5C82), Color(0x0007090F)],
                  stops: [0, 0.42, 1],
                ),
              ),
            ),
            SafeArea(
              top: false,
              bottom: false,
              child: words.isEmpty
                  ? _EmptyLibrary(onFilter: () => _pickFilter(chips))
                  : Column(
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
                          padding: const EdgeInsets.fromLTRB(22, 18, 18, 0),
                          child: Row(
                            children: [
                              const _PixelWordmark('NowssB'),
                              const Spacer(),
                              _GlassPill(
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.access_time_filled, size: 16, color: Colors.white),
                                    const SizedBox(width: 7),
                                    Text(
                                      _clockLabel(words),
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
                              const SizedBox(width: 8),
                              _GlassCircle(
                                size: 50,
                                onTap: () => showNotificationsSheet(context),
                                child: Icon(Icons.notifications_none_rounded, size: 18, color: Colors.white.withValues(alpha: 0.92)),
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(22, 0, 22, 18),
                          child: SizedBox(
                            width: width * 0.60,
                            child: Text(
                              _summary(words),
                              style: TextStyle(
                                fontFamily: _kSans,
                                color: Colors.white.withValues(alpha: 0.62),
                                fontSize: 16,
                                height: 1.28,
                                fontWeight: FontWeight.w300,
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(18, 0, 8, 8),
                          child: SizedBox(
                            height: 196,
                            child: Row(
                              children: [
                                Row(
                                  children: [
                                    _GlassCircle(
                                      size: 74,
                                      faint: true,
                                      onTap: selected == null ? null : () => _play(words),
                                      child: Icon(Icons.mic_none_rounded, size: 22, color: Colors.white.withValues(alpha: 0.88)),
                                    ),
                                    const SizedBox(width: 12),
                                    _GlassCircle(
                                      size: 74,
                                      faint: true,
                                      onTap: () => _pickFilter(chips),
                                      child: Icon(Icons.sell_outlined, size: 20, color: Colors.white.withValues(alpha: 0.88)),
                                    ),
                                  ],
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
                        _CardStack(
                          words: words,
                          index: _index,
                          onSelect: (i) => _select(i, words.length),
                          onPlay: () => _play(words),
                          onOpen: selected == null ? null : () => _openWord(selected),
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

String _titleCase(String raw) {
  return raw
      .trim()
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .map((p) => '${p[0].toUpperCase()}${p.substring(1).toLowerCase()}')
      .join(' ');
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
    final short = label.length <= 3 ? label : label.substring(0, 3);
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Text(
          short,
          style: TextStyle(
            fontFamily: _kSans,
            color: Colors.white.withValues(alpha: 0.5),
            fontSize: 13,
            fontWeight: FontWeight.w300,
          ),
        ),
        const SizedBox(width: 6),
        SizedBox(
          width: 132,
          child: ListWheelScrollView.useDelegate(
            controller: controller,
            itemExtent: 92,
            diameterRatio: 1.35,
            perspective: 0.0024,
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
                  fontSize: selected ? 118 : 92,
                  height: 0.9,
                  letterSpacing: -2,
                  color: Colors.white.withValues(alpha: selected ? 0.96 : 0.26),
                );
                if (!selected) {
                  return Center(
                    child: ImageFiltered(
                      imageFilter: ui.ImageFilter.blur(sigmaX: 6, sigmaY: 6),
                      child: Text(digits, style: style),
                    ),
                  );
                }
                return Center(
                  child: SizedBox(
                    height: 118,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Text(digits, style: style),
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          height: 52,
                          child: ClipRect(
                            child: ImageFiltered(
                              imageFilter: ui.ImageFilter.blur(sigmaX: 7, sigmaY: 8),
                              child: Align(
                                alignment: Alignment.bottomCenter,
                                child: Text(digits, style: style),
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
        const SizedBox(width: 4),
        Container(
          width: 4,
          height: 26,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: Colors.white.withValues(alpha: 0.5)),
          ),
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
  });

  final List<Word> words;
  final int index;
  final ValueChanged<int> onSelect;
  final VoidCallback onPlay;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final word = words[index];
    final art = _kCardArts[index % _kCardArts.length];
    final title = _titleCase(word.word);
    final second = word.meaning.trim().isEmpty ? _titleCase(word.deva.isEmpty ? 'Listen' : word.deva) : _titleCase(word.meaning.split(RegExp(r'[.!]')).first);
    final meta = word.origin.isNotEmpty ? word.origin : (word.organ.isNotEmpty ? word.organ : 'NowssB');
    return SizedBox(
      height: 312,
      child: GestureDetector(
        onHorizontalDragEnd: (d) {
          final v = d.primaryVelocity ?? 0;
          if (v < -80 && index < words.length - 1) onSelect(index + 1);
          if (v > 80 && index > 0) onSelect(index - 1);
        },
        onTap: onOpen,
        child: Stack(
          alignment: Alignment.bottomCenter,
          children: [
            const Positioned(
              left: 42,
              right: 42,
              top: 0,
              child: _BackCard(opacity: 0.38),
            ),
            const Positioned(
              left: 24,
              right: 24,
              top: 12,
              child: _BackCard(opacity: 0.55),
            ),
            Positioned(
              left: 10,
              right: 10,
              top: 26,
              bottom: 0,
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(36)),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(art, fit: BoxFit.cover, alignment: Alignment.bottomCenter),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x22081420), Color(0x00081420), Color(0x66081420)],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(22, 20, 16, 18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: 210,
                                child: ShaderMask(
                                  blendMode: BlendMode.dstIn,
                                  shaderCallback: (rect) => const LinearGradient(
                                    colors: [Colors.white, Colors.white, Color(0x00FFFFFF)],
                                    stops: [0, 0.62, 1],
                                  ).createShader(rect),
                                  child: Text(
                                    '$title\n$second',
                                    maxLines: 2,
                                    overflow: TextOverflow.clip,
                                    style: const TextStyle(
                                      fontFamily: _kSans,
                                      color: Colors.white,
                                      fontSize: 32,
                                      height: 1.02,
                                      fontWeight: FontWeight.w200,
                                    ),
                                  ),
                                ),
                              ),
                              const Spacer(),
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Row(
                                  children: [
                                    for (var d = 0; d < 3; d++)
                                      Container(
                                        width: 6,
                                        height: 6,
                                        margin: const EdgeInsets.only(left: 4),
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: Colors.white.withValues(alpha: d == index % 3 ? 0.95 : 0.35),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            width: 150,
                            child: Text(
                              meta,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: _kSans,
                                color: Colors.white.withValues(alpha: 0.58),
                                fontSize: 13,
                                fontWeight: FontWeight.w300,
                              ),
                            ),
                          ),
                          const Spacer(),
                          SizedBox(
                            width: double.infinity,
                            height: 78,
                            child: Stack(
                              alignment: Alignment.bottomCenter,
                              children: [
                                const Positioned.fill(child: CustomPaint(painter: _LensGlowPainter())),
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: _GlassCircle(
                                    size: 56,
                                    onTap: onPlay,
                                    child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 30),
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
            ),
          ],
        ),
      ),
    );
  }
}

class _BackCard extends StatelessWidget {
  const _BackCard({required this.opacity});
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 250,
      decoration: BoxDecoration(
        color: const Color(0xFF1A3354).withValues(alpha: opacity),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
      ),
    );
  }
}

class _GlassPill extends StatelessWidget {
  const _GlassPill({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          height: 50,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.07),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.white.withValues(alpha: 0.28),
                Colors.white.withValues(alpha: 0.04),
              ],
            ),
          ),
          alignment: Alignment.center,
          child: child,
        ),
      ),
    );
  }
}

class _GlassCircle extends StatelessWidget {
  const _GlassCircle({required this.size, required this.child, this.onTap, this.faint = false});
  final double size;
  final Widget child;
  final VoidCallback? onTap;
  final bool faint;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: ClipOval(
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.06),
              border: Border.all(color: Colors.white.withValues(alpha: faint ? 0.16 : 0.28)),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.white.withValues(alpha: faint ? 0.16 : 0.34),
                  Colors.white.withValues(alpha: 0.03),
                ],
              ),
            ),
            child: child,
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
      size: Size(text.length * 16.5, 24),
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
    final paint = Paint()..color = Colors.white;
    const cell = 2.2;
    const gap = 1.05;
    var x = 0.0;
    for (final ch in text.toUpperCase().split('')) {
      final g = _glyphs[ch];
      if (g == null) {
        x += 8;
        continue;
      }
      for (var r = 0; r < g.length; r++) {
        for (var c = 0; c < g[r].length; c++) {
          if (g[r][c] != '1') continue;
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(x + c * (cell + gap), r * (cell + gap), cell, cell),
              const Radius.circular(0.6),
            ),
            paint,
          );
        }
      }
      x += 5 * (cell + gap) + 4.4;
    }
  }

  @override
  bool shouldRepaint(covariant _PixelPainter oldDelegate) => oldDelegate.text != text;
}

class _LensGlowPainter extends CustomPainter {
  const _LensGlowPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final cy = size.height * 0.72;
    final mid = size.width / 2;
    for (var i = -7; i <= 7; i++) {
      final x = mid + i * 11.0;
            final h = 16.0 + (7 - i.abs()) * 3.2;
            final rect = Rect.fromCenter(center: Offset(x, cy), width: 12, height: h);
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFF8A78).withValues(alpha: 0.85 - i.abs() * 0.08),
            const Color(0x00FF8A78),
          ],
        ).createShader(rect);
      canvas.drawOval(rect, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
