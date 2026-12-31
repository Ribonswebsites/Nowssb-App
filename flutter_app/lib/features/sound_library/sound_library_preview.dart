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

  Word? get _word =>
      widget.words.isEmpty ? null : widget.words[_index.clamp(0, widget.words.length - 1)];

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
      artwork: soundArtFor(words[_index].key),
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
      artwork: soundArtFor(widget.words[_index].key),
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

  @override
  Widget build(BuildContext context) {
    final word = _word;
    final session = PlaybackSession.instance;
    final playing = session.playing && session.word?.key == word?.key;
    final duration = word == null ? 90 : soundDurationSeconds(word);
    final heard = session.listenedSeconds.clamp(0, duration);
    final progress = duration == 0 ? 0.0 : heard / duration;

    return Scaffold(
      backgroundColor: SoundLook.bg,
      body: word == null
          ? Center(
              child: Text('No sound to preview.',
                  style: soundText(color: SoundLook.mute)),
            )
          : SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                    child: Row(
                      children: [
                        SoundGlass(
                          radius: 22,
                          onTap: () => Navigator.of(context).maybePop(),
                          child: const SizedBox(
                            width: 44,
                            height: 44,
                            child: Icon(Icons.arrow_back_rounded,
                                color: SoundLook.white),
                          ),
                        ),
                        Expanded(
                          child: Text('Preview',
                              textAlign: TextAlign.center,
                              style: soundText(
                                  size: 16, weight: FontWeight.w600)),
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
                            width: 44,
                            height: 44,
                            child: Icon(Icons.grid_view_rounded,
                                color: SoundLook.white),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(32),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            SoundArt(asset: soundArtFor(word.key)),
                            const DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Color(0x66000000),
                                    Color(0x22000000),
                                    Color(0xCC120E0C),
                                  ],
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                children: [
                                  Row(
                                    children: [
                                      SoundGlass(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 12, vertical: 8),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(word.word,
                                                style: soundText(
                                                    size: 14,
                                                    weight: FontWeight.w600)),
                                            Text(soundClock(duration),
                                                style: soundText(
                                                    size: 12,
                                                    color: SoundLook.mute)),
                                          ],
                                        ),
                                      ),
                                      const Spacer(),
                                      SoundGlass(
                                        radius: 22,
                                        onTap: () => _share(word),
                                        child: const SizedBox(
                                          width: 42,
                                          height: 42,
                                          child: Icon(Icons.ios_share_rounded,
                                              color: SoundLook.white, size: 20),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      ListenableBuilder(
                                        listenable: SoundLibraryStore.instance,
                                        builder: (_, __) {
                                          final on = SoundLibraryStore.instance
                                              .isFav(word.key);
                                          return SoundGlass(
                                            key: const ValueKey('sound-fav'),
                                            radius: 22,
                                            onTap: () => SoundLibraryStore
                                                .instance
                                                .toggle(word.key),
                                            child: SizedBox(
                                              width: 42,
                                              height: 42,
                                              child: Icon(
                                                on
                                                    ? Icons.favorite_rounded
                                                    : Icons
                                                        .favorite_border_rounded,
                                                color: on
                                                    ? SoundLook.orange
                                                    : SoundLook.white,
                                                size: 20,
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    ],
                                  ),
                                  const Spacer(),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      SoundGlass(
                                        radius: 26,
                                        onTap: () async {
                                          final next = (_index - 1) < 0
                                              ? widget.words.length - 1
                                              : _index - 1;
                                          await _playIndex(next);
                                        },
                                        child: const SizedBox(
                                          width: 52,
                                          height: 52,
                                          child: Icon(
                                              Icons.skip_previous_rounded,
                                              color: SoundLook.white),
                                        ),
                                      ),
                                      const SizedBox(width: 14),
                                      SoundGlass(
                                        key: const ValueKey('sound-play'),
                                        radius: 32,
                                        fill: const Color(0x66FFFFFF),
                                        onTap: () => session.togglePlay(),
                                        child: SizedBox(
                                          width: 68,
                                          height: 68,
                                          child: Icon(
                                            playing
                                                ? Icons.pause_rounded
                                                : Icons.play_arrow_rounded,
                                            color: SoundLook.white,
                                            size: 34,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 14),
                                      SoundGlass(
                                        key: const ValueKey('sound-next'),
                                        radius: 26,
                                        onTap: () async {
                                          final next =
                                              (_index + 1) % widget.words.length;
                                          await _playIndex(next);
                                        },
                                        child: const SizedBox(
                                          width: 52,
                                          height: 52,
                                          child: Icon(Icons.skip_next_rounded,
                                              color: SoundLook.white),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 18),
                                  _TickScrubber(
                                    progress: progress,
                                    label: soundClock(heard),
                                    onSeek: (value) async {
                                      if (value > 0.72) {
                                        await session.next();
                                        setState(() => _index =
                                            session.index.clamp(
                                                0, widget.words.length - 1));
                                      } else {
                                        await _playIndex(_index);
                                      }
                                    },
                                  ),
                                  const SizedBox(height: 14),
                                  SizedBox(
                                    height: 64,
                                    child: ListView.separated(
                                      scrollDirection: Axis.horizontal,
                                      itemCount: widget.words.length,
                                      separatorBuilder: (_, __) =>
                                          const SizedBox(width: 8),
                                      itemBuilder: (context, i) {
                                        final item = widget.words[i];
                                        return GestureDetector(
                                          onTap: () => _playIndex(i),
                                          child: ClipRRect(
                                            borderRadius:
                                                BorderRadius.circular(12),
                                            child: SizedBox(
                                              width: 64,
                                              child: Stack(
                                                fit: StackFit.expand,
                                                children: [
                                                  SoundArt(
                                                      asset: soundArtFor(
                                                          item.key)),
                                                  if (i == _index)
                                                    const DecoratedBox(
                                                      decoration: BoxDecoration(
                                                        border: Border.fromBorderSide(
                                                          BorderSide(
                                                              color: SoundLook
                                                                  .glow,
                                                              width: 2),
                                                        ),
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
                                  const SizedBox(height: 12),
                                  SoundGlass(
                                    radius: 22,
                                    onTap: _addMusic,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 16, vertical: 12),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.library_music_rounded,
                                            color: SoundLook.white, size: 18),
                                        const SizedBox(width: 8),
                                        Text('Click to add music',
                                            style: soundText(size: 14)),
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
          radius: 14,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          child: Text(label, style: soundText(size: 12)),
        ),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, box) {
            return GestureDetector(
              onTapDown: (d) =>
                  onSeek((d.localPosition.dx / box.maxWidth).clamp(0.0, 1.0)),
              onHorizontalDragUpdate: (d) =>
                  onSeek((d.localPosition.dx / box.maxWidth).clamp(0.0, 1.0)),
              child: SizedBox(
                height: 28,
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
    const ticks = 42;
    final paint = Paint()..strokeCap = StrokeCap.round;
    for (var i = 0; i < ticks; i++) {
      final x = size.width * (i / (ticks - 1));
      final on = i / (ticks - 1) <= progress;
      paint
        ..color = on ? SoundLook.white : const Color(0x66FFFFFF)
        ..strokeWidth = on ? 2 : 1.2;
      final h = on ? 18.0 : 10.0;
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
