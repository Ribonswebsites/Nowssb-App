/// Now-playing preview inside the Sound library.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../../data/models.dart';
import '../../data/playback_session.dart';
import '../../data/settings.dart';
import '../../screens/music_picker_sheet.dart';
import '../../screens/practice_player.dart';
import 'sound_library_look.dart';
import 'sound_library_store.dart';

int soundDurationSeconds(Word word) {
  if (word.parts.isEmpty) return 90;
  final hold = word.parts.fold<double>(0, (n, p) => n + p.hold);
  return hold.round().clamp(20, 600);
}

String soundClock(int seconds) {
  final s = seconds.clamp(0, 35999);
  final m = (s ~/ 60).toString().padLeft(2, '0');
  final r = (s % 60).toString().padLeft(2, '0');
  return '$m:$r';
}

@visibleForTesting
bool debugSoundPreviewAutoplay = true;

class SoundPreviewScreen extends StatefulWidget {
  const SoundPreviewScreen({
    super.key,
    required this.words,
    required this.index,
  });

  final List<Word> words;
  final int index;

  @override
  State<SoundPreviewScreen> createState() => _SoundPreviewScreenState();
}

class _SoundPreviewScreenState extends State<SoundPreviewScreen> {
  late int _index = widget.words.isEmpty
      ? 0
      : widget.index.clamp(0, widget.words.length - 1);
  String _mode = 'Voice';

  Word? get _word => widget.words.isEmpty
      ? null
      : widget.words[_index.clamp(0, widget.words.length - 1)];

  @override
  void initState() {
    super.initState();
    SoundLibraryStore.instance.load();
    PlaybackSession.instance.addListener(_tick);
    _start();
  }

  @override
  void dispose() {
    PlaybackSession.instance.removeListener(_tick);
    super.dispose();
  }

  void _tick() {
    if (mounted) setState(() {});
  }

  Future<void> _start() async {
    final words = widget.words;
    if (words.isEmpty) return;
    await PlaybackSession.instance.start(
      words: words,
      title: words[_index].word,
      index: _index,
      artwork: SoundLibraryAssets.silhouette,
      autoplay: false,
    );
    if (debugSoundPreviewAutoplay) {
      unawaited(PlaybackSession.instance.play());
    }
  }

  Future<void> _playIndex(int i) async {
    if (widget.words.isEmpty) return;
    setState(() => _index = i.clamp(0, widget.words.length - 1));
    await PlaybackSession.instance.start(
      words: widget.words,
      title: widget.words[_index].word,
      index: _index,
      artwork: SoundLibraryAssets.silhouette,
      autoplay: false,
    );
    if (debugSoundPreviewAutoplay) {
      unawaited(PlaybackSession.instance.play());
    }
  }

  Future<void> _share(Word word) async {
    final text = '${word.word} — ${word.meaning}'.trim();
    try {
      await SharePlus.instance.share(ShareParams(text: text));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(text)),
      );
    }
  }

  Future<void> _addMusic() async {
    await showMusicPicker(
      context,
      current: Settings.instance.stageBed,
      onPick: (id) async {
        await Settings.instance.setStageBed(id);
        await Settings.instance.setStageMusic(id != 'voice');
      },
    );
  }

  Future<void> _setMode(String mode) async {
    setState(() => _mode = mode);
    if (mode == 'Music') {
      await Settings.instance.setStageMusic(true);
    } else {
      await Settings.instance.setStageMusic(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final word = _word;
    final session = PlaybackSession.instance;
    final playing = session.playing && session.word?.key == word?.key;
    final duration = word == null ? 90 : soundDurationSeconds(word);
    final heard = session.listenedSeconds.clamp(0, duration);
    final progress = duration == 0 ? 0.0 : heard / duration;

    return Scaffold(
      backgroundColor: const Color(0xFF0B0B0C),
      body: word == null
          ? Center(
              child: Text('No sound to preview.',
                  style: soundText(color: SoundLook.mute)),
            )
          : Stack(
              children: [
                const SoundDotGrid(color: Color(0x55FFFFFF)),
                SafeArea(
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                        child: Row(
                          children: [
                            SoundGlass(
                              key: const ValueKey('sound-preview-back'),
                              radius: 22,
                              onTap: () => Navigator.of(context).maybePop(),
                              child: const SizedBox(
                                width: 42,
                                height: 42,
                                child: Icon(Icons.arrow_back_rounded,
                                    color: SoundLook.white),
                              ),
                            ),
                            Expanded(
                              child: Text('Preview',
                                  textAlign: TextAlign.center,
                                  style: soundText(
                                      size: 16, weight: FontWeight.w300)),
                            ),
                            SoundGlass(
                              radius: 22,
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => PracticePlayerScreen(
                                      words: widget.words,
                                      title: word.word,
                                      showIntro: false,
                                    ),
                                  ),
                                );
                              },
                              child: const SizedBox(
                                width: 42,
                                height: 42,
                                child: Icon(Icons.grid_view_rounded,
                                    color: SoundLook.white),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
                        child: SoundGlass(
                          radius: 18,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          child: Row(
                            children: [
                              for (final mode in ['Voice', 'Music']) ...[
                                GestureDetector(
                                  onTap: () => _setMode(mode),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 14,
                                        height: 14,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                              color: SoundLook.white, width: 1.2),
                                          color: _mode == mode
                                              ? SoundLook.white
                                              : Colors.transparent,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(mode,
                                          style: soundText(
                                              size: 13,
                                              weight: FontWeight.w300)),
                                    ],
                                  ),
                                ),
                                if (mode == 'Voice') const SizedBox(width: 18),
                              ],
                            ],
                          ),
                        ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(12, 0, 12, 72),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(28),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                const SoundArt(
                                  asset: SoundLibraryAssets.silhouette,
                                  alignment: Alignment(0, -0.1),
                                ),
                                const DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Color(0x22000000),
                                        Color(0x00000000),
                                        Color(0x66000000),
                                      ],
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                      14, 14, 14, 12),
                                  child: Column(
                                    children: [
                                      Row(
                                        children: [
                                          SoundGlass(
                                            radius: 16,
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 10, vertical: 7),
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(word.word,
                                                    style: soundText(
                                                        size: 13,
                                                        weight:
                                                            FontWeight.w400)),
                                                Text(soundClock(duration),
                                                    style: soundText(
                                                        size: 11,
                                                        color:
                                                            SoundLook.mute)),
                                              ],
                                            ),
                                          ),
                                          const Spacer(),
                                          SoundGlass(
                                            radius: 20,
                                            onTap: () => _share(word),
                                            child: const SizedBox(
                                              width: 38,
                                              height: 38,
                                              child: Icon(
                                                  Icons.ios_share_rounded,
                                                  color: SoundLook.white,
                                                  size: 18),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          ListenableBuilder(
                                            listenable:
                                                SoundLibraryStore.instance,
                                            builder: (_, __) {
                                              final on = SoundLibraryStore
                                                  .instance
                                                  .isFav(word.key);
                                              return SoundGlass(
                                                key: const ValueKey(
                                                    'sound-fav'),
                                                radius: 20,
                                                onTap: () => SoundLibraryStore
                                                    .instance
                                                    .toggle(word.key),
                                                child: SizedBox(
                                                  width: 38,
                                                  height: 38,
                                                  child: Icon(
                                                    on
                                                        ? Icons
                                                            .favorite_rounded
                                                        : Icons
                                                            .favorite_border_rounded,
                                                    color: on
                                                        ? SoundLook.orange
                                                        : SoundLook.white,
                                                    size: 18,
                                                  ),
                                                ),
                                              );
                                            },
                                          ),
                                        ],
                                      ),
                                      const Spacer(),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          _SquareControl(
                                            icon: Icons.skip_previous_rounded,
                                            onTap: () async {
                                              final next = (_index - 1) < 0
                                                  ? widget.words.length - 1
                                                  : _index - 1;
                                              await _playIndex(next);
                                            },
                                          ),
                                          const SizedBox(width: 12),
                                          _SquareControl(
                                            key: const ValueKey('sound-play'),
                                            icon: playing
                                                ? Icons.pause_rounded
                                                : Icons.play_arrow_rounded,
                                            large: true,
                                            onTap: () => session.togglePlay(),
                                          ),
                                          const SizedBox(width: 12),
                                          _SquareControl(
                                            key: const ValueKey('sound-next'),
                                            icon: Icons.skip_next_rounded,
                                            onTap: () async {
                                              final next = (_index + 1) %
                                                  widget.words.length;
                                              await _playIndex(next);
                                            },
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 14),
                                      _TickScrubber(
                                        progress: progress,
                                        label: soundClock(heard),
                                        onSeek: (value) async {
                                          if (value > 0.72) {
                                            await session.next();
                                            setState(() => _index = session
                                                .index
                                                .clamp(0,
                                                    widget.words.length - 1));
                                          } else {
                                            await _playIndex(_index);
                                          }
                                        },
                                      ),
                                      const SizedBox(height: 10),
                                      SizedBox(
                                        height: 58,
                                        child: Row(
                                          children: [
                                            SoundGlass(
                                              radius: 16,
                                              onTap: () {
                                                final next = (_index - 1) < 0
                                                    ? widget.words.length - 1
                                                    : _index - 1;
                                                _playIndex(next);
                                              },
                                              child: const SizedBox(
                                                width: 28,
                                                height: 42,
                                                child: Icon(
                                                    Icons.chevron_left_rounded,
                                                    color: SoundLook.white),
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Expanded(
                                              child: ListView.separated(
                                                scrollDirection:
                                                    Axis.horizontal,
                                                itemCount: widget.words.length,
                                                separatorBuilder: (_, __) =>
                                                    const SizedBox(width: 6),
                                                itemBuilder: (context, i) {
                                                  final item =
                                                      widget.words[i];
                                                  final on = i == _index;
                                                  return GestureDetector(
                                                    onTap: () =>
                                                        _playIndex(i),
                                                    child: _FilmThumb(
                                                      seed: item.word.hashCode,
                                                      selected: on,
                                                    ),
                                                  );
                                                },
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            SoundGlass(
                                              radius: 16,
                                              onTap: () {
                                                final next = (_index + 1) %
                                                    widget.words.length;
                                                _playIndex(next);
                                              },
                                              child: const SizedBox(
                                                width: 28,
                                                height: 42,
                                                child: Icon(
                                                    Icons
                                                        .chevron_right_rounded,
                                                    color: SoundLook.white),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      SoundGlass(
                                        radius: 20,
                                        onTap: _addMusic,
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 14, vertical: 11),
                                        child: Row(
                                          children: [
                                            const Icon(
                                                Icons.library_music_rounded,
                                                color: SoundLook.white,
                                                size: 16),
                                            const SizedBox(width: 8),
                                            Text('Click to add music',
                                                style: soundText(size: 13)),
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
                Positioned(
                  left: 22,
                  right: 22,
                  bottom: 12 + MediaQuery.paddingOf(context).bottom,
                  child: SoundGlass(
                    radius: 30,
                    blur: 26,
                    fill: const Color(0x44101012),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _PreviewTab(
                            icon: Icons.grid_view_rounded,
                            on: true,
                            onTap: () => Navigator.of(context).maybePop(),
                          ),
                          _PreviewTab(
                            icon: Icons.blur_on_rounded,
                            onTap: () => Navigator.of(context).maybePop(),
                          ),
                          _PreviewTab(
                            icon: Icons.play_circle_outline_rounded,
                            onTap: () => session.togglePlay(),
                          ),
                          _PreviewTab(
                            icon: Icons.favorite_border_rounded,
                            onTap: () =>
                                SoundLibraryStore.instance.toggle(word.key),
                          ),
                          _PreviewTab(
                            icon: Icons.tune_rounded,
                            onTap: _addMusic,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _FilmThumb extends StatelessWidget {
  const _FilmThumb({required this.seed, required this.selected});

  final int seed;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 52,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: selected ? SoundLook.glow : const Color(0x33FFFFFF),
          width: selected ? 1.6 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: CustomPaint(painter: _FilmThumbPainter(seed)),
    );
  }
}

class _FilmThumbPainter extends CustomPainter {
  const _FilmThumbPainter(this.seed);
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final warm = Color.lerp(
      const Color(0xFF4A2218),
      const Color(0xFFE08A4A),
      ((seed.abs() % 7) / 6),
    )!;
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [warm, const Color(0xFF1A100C)],
        ).createShader(rect),
    );
    final bar = Paint()
      ..color = const Color(0x66FFFFFF)
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;
    const n = 7;
    for (var i = 0; i < n; i++) {
      final x = 8.0 + i * ((size.width - 16) / (n - 1));
      final h = 6.0 + ((seed.abs() >> (i % 8)) % 10);
      canvas.drawLine(
        Offset(x, size.height / 2 - h / 2),
        Offset(x, size.height / 2 + h / 2),
        bar,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _FilmThumbPainter oldDelegate) =>
      oldDelegate.seed != seed;
}

class _SquareControl extends StatelessWidget {
  const _SquareControl({
    super.key,
    required this.icon,
    required this.onTap,
    this.large = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final size = large ? 58.0 : 46.0;
    return SoundGlass(
      radius: 14,
      fill: large ? const Color(0x28FFFFFF) : const Color(0x14FFFFFF),
      onTap: onTap,
      child: SizedBox(
        width: size,
        height: size,
        child: Icon(icon, color: SoundLook.white, size: large ? 30 : 22),
      ),
    );
  }
}

class _PreviewTab extends StatelessWidget {
  const _PreviewTab({
    required this.icon,
    required this.onTap,
    this.on = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final bool on;

  @override
  Widget build(BuildContext context) {
    return SoundGlass(
      radius: 20,
      fill: on ? const Color(0xE6FFFFFF) : const Color(0x14FFFFFF),
      onTap: onTap,
      child: SizedBox(
        width: 40,
        height: 40,
        child: Icon(icon,
            color: on ? SoundLook.bg : SoundLook.white, size: 18),
      ),
    );
  }
}

class _TickScrubber extends StatelessWidget {
  const _TickScrubber({
    required this.progress,
    required this.label,
    required this.onSeek,
  });

  final double progress;
  final String label;
  final ValueChanged<double> onSeek;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SoundGlass(
          radius: 12,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          child: Text(label, style: soundText(size: 11)),
        ),
        const SizedBox(height: 6),
        LayoutBuilder(
          builder: (context, box) {
            return GestureDetector(
              onTapDown: (d) =>
                  onSeek((d.localPosition.dx / box.maxWidth).clamp(0.0, 1.0)),
              onHorizontalDragUpdate: (d) =>
                  onSeek((d.localPosition.dx / box.maxWidth).clamp(0.0, 1.0)),
              child: SizedBox(
                height: 22,
                width: box.maxWidth,
                child: CustomPaint(
                  painter: _TickPainter(progress.clamp(0.0, 1.0)),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _TickPainter extends CustomPainter {
  const _TickPainter(this.progress);
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    const ticks = 48;
    final paint = Paint()..strokeCap = StrokeCap.round;
    for (var i = 0; i < ticks; i++) {
      final x = size.width * (i / (ticks - 1));
      final on = i / (ticks - 1) <= progress;
      paint
        ..color = on ? SoundLook.white : const Color(0x66FFFFFF)
        ..strokeWidth = on ? 1.6 : 1.1;
      final h = on ? 14.0 : 8.0;
      canvas.drawLine(
        Offset(x, (size.height - h) / 2),
        Offset(x, (size.height + h) / 2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TickPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
