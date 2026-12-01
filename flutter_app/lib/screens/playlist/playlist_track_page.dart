/// Page C — a playlist track view. Plays through [PlaybackSession] and does
/// not restyle the existing main practice player.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/app_haptics.dart';
import '../../data/models.dart';
import '../../data/playback_session.dart';
import '../../data/sound_playlists.dart';
import '../../shell/tablet.dart' show isTablet;
import '../practice_player.dart' show kPlayerShuffleKey, playerCoverArtFor;
import 'playlist_style.dart';

const _repeatKey = 'nwsb_playlist_repeat';

Future<void> openPlaylistTrackPage(
  BuildContext context, {
  required List<Word> words,
  required String title,
  int start = 0,
  bool restart = true,
}) async {
  if (words.isEmpty) return;
  AppHaptics.selection();
  final s = PlaybackSession.instance;
  final index = start.clamp(0, words.length - 1);
  final sameQueue = s.active && _sameQueue(s.words, words);
  if (restart || !sameQueue) {
    await s.start(
      words: words,
      title: title,
      index: index,
      artwork: playerCoverArtFor(words[index], index),
      autoplay: false,
    );
    unawaited(s.play());
  } else if (s.index != index) {
    s.setIndex(index);
    unawaited(s.play());
  }
  if (!context.mounted) return;
  await Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => const PlaylistTrackPage()),
  );
  if (s.active) s.minimize();
}

bool _sameQueue(List<Word> a, List<Word> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i].key != b[i].key) return false;
  }
  return true;
}

class PlaylistTrackPage extends StatefulWidget {
  const PlaylistTrackPage({super.key});

  @override
  State<PlaylistTrackPage> createState() => _PlaylistTrackPageState();
}

class _PlaylistTrackPageState extends State<PlaylistTrackPage> {
  final _pages = PageController(viewportFraction: 0.78);
  var _shuffle = false;
  var _repeat = false;
  var _liked = false;
  var _arts = <String, String>{};
  var _moving = false;
  Timer? _tick;

  PlaybackSession get _s => PlaybackSession.instance;

  @override
  void initState() {
    super.initState();
    _s.addListener(_onSession);
    _load();
    _armTick();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final liked = await loadLikedWords();
    final w = _s.word;
    _refreshArts();
    if (!mounted) return;
    setState(() {
      _shuffle = prefs.getBool(kPlayerShuffleKey) ?? false;
      _repeat = prefs.getBool(_repeatKey) ?? false;
      _liked = w != null && liked.contains(w.word);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_pages.hasClients) return;
      final i = _s.index;
      if ((_pages.page ?? 0).round() != i) _pages.jumpToPage(i);
    });
  }

  void _refreshArts() {
    final used = <String>{};
    final next = <String, String>{};
    for (final w in _s.words) {
      next[w.key] = uniqueWordArt(w, used);
    }
    _arts = next;
  }

  void _armTick() {
    _tick?.cancel();
    _tick = Timer.periodic(const Duration(milliseconds: 200), (_) {
      if (mounted && _s.playing) setState(() {});
    });
  }

  void _onSession() {
    if (!mounted) return;
    final w = _s.word;
    final i = _s.index;
    setState(() {});
    if (w != null) {
      loadLikedWords().then((liked) {
        if (mounted) setState(() => _liked = liked.contains(w.word));
      });
    }
    _syncPage(i);
  }

  void _syncPage(int i) {
    if (_moving || !_pages.hasClients) return;
    final page = _pages.page ?? 0;
    if ((page - i).abs() < 0.01) return;
    _moving = true;
    _pages
        .animateToPage(
          i,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
        )
        .whenComplete(() {
      _moving = false;
      if (mounted) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _syncPage(_s.index);
        });
      }
    });
  }

  @override
  void dispose() {
    _s.removeListener(_onSession);
    _tick?.cancel();
    _pages.dispose();
    super.dispose();
  }

  void _close() => Navigator.of(context).maybePop();

  Future<void> _toggleShuffle() async {
    AppHaptics.selection();
    final next = !_shuffle;
    setState(() => _shuffle = next);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(kPlayerShuffleKey, next);
  }

  Future<void> _toggleRepeat() async {
    AppHaptics.selection();
    final next = !_repeat;
    setState(() => _repeat = next);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_repeatKey, next);
  }

  Future<void> _toggleLike() async {
    final w = _s.word;
    if (w == null) return;
    AppHaptics.selection();
    final on = await toggleLikedWord(w.word);
    if (mounted) setState(() => _liked = on);
  }

  Future<void> _prev() async {
    AppHaptics.selection();
    if (_repeat) {
      await _jump(_s.index);
      return;
    }
    if (_shuffle && _s.words.length > 1) {
      await _jump((_s.index - 1 + _s.words.length) % _s.words.length);
      return;
    }
    await _s.previous();
  }

  Future<void> _next() async {
    AppHaptics.selection();
    if (_repeat) {
      await _jump(_s.index);
      return;
    }
    if (_shuffle && _s.words.length > 1) {
      final n = _s.words.length;
      var i = DateTime.now().microsecondsSinceEpoch % n;
      if (i == _s.index) i = (i + 1) % n;
      await _jump(i);
      return;
    }
    await _s.next();
  }

  Future<void> _jump(int i) async {
    _s.setIndex(i);
    await _s.play();
  }

  Future<void> _onPage(int i) async {
    if (_moving) return;
    if (i == _s.index) return;
    AppHaptics.selection();
    await _jump(i);
  }

  String _artFor(Word w) => _arts[w.key] ?? playerCoverArtFor(w, 0);

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _s,
      builder: (context, _) {
        final words = _s.words;
        final word = _s.word;
        final dur = _s.duration;
        final pos =
            dur != null && _s.position > dur ? dur : _s.position;
        final top = MediaQuery.paddingOf(context).top;
        final tall = isTablet(context);
        final artH = MediaQuery.sizeOf(context).height * (tall ? 0.46 : 0.42);
        return Scaffold(
          key: const ValueKey('playlist-track-page'),
          backgroundColor: kPlaylistVoid,
          body: GestureDetector(
            onVerticalDragEnd: (d) {
              final v = d.primaryVelocity ?? 0;
              if (v > 420) _close();
            },
            child: Column(
              children: [
                ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(36),
                    ),
                    child: ColoredBox(
                      color: kPlaylistInk,
                      child: Column(
                        children: [
                          Padding(
                            padding: EdgeInsets.fromLTRB(8, top + 4, 16, 0),
                            child: Row(
                              children: [
                                IconButton(
                                  onPressed: _close,
                                  icon: const Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    color: Colors.white,
                                    size: 32,
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    _s.title.isEmpty ? 'Playlist' : _s.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Color(0xB3FFFFFF),
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 48),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            height: artH,
                            child: words.isEmpty
                                ? const SizedBox()
                                : PageView.builder(
                                    controller: _pages,
                                    itemCount: words.length,
                                    onPageChanged: _onPage,
                                    itemBuilder: (context, i) {
                                      return AnimatedBuilder(
                                        animation: _pages,
                                        builder: (context, child) {
                                          var scale = 1.0;
                                          if (_pages.hasClients &&
                                              _pages.position.haveDimensions) {
                                            final page = _pages.page ??
                                                _pages.initialPage.toDouble();
                                            scale = (1 - (page - i).abs() * 0.08)
                                                .clamp(0.86, 1.0);
                                          }
                                          return Transform.scale(
                                            scale: scale,
                                            child: child,
                                          );
                                        },
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 8,
                                          ),
                                          child: ClipRRect(
                                            borderRadius:
                                                BorderRadius.circular(22),
                                            child: DecoratedBox(
                                              decoration: const BoxDecoration(
                                                color: kPlaylistPanel,
                                              ),
                                              child: Image.asset(
                                                _artFor(words[i]),
                                                fit: BoxFit.cover,
                                                errorBuilder: (_, __, ___) =>
                                                    const ColoredBox(
                                                  color: kPlaylistPanel,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                          ),
                          const SizedBox(height: 22),
                        ],
                      ),
                    ),
                  ),
                Expanded(
                  child: Padding(
                  padding: const EdgeInsets.fromLTRB(28, 0, 28, 0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        word?.word ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          height: 1.15,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        word == null ? '' : playlistArtist(word),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 22),
                      _Progress(pos: pos, dur: dur),
                      const SizedBox(height: 18),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconButton(
                            key: const ValueKey('playlist-track-prev'),
                            onPressed: _prev,
                            iconSize: 36,
                            icon: const Icon(
                              Icons.skip_previous_rounded,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 18),
                          Material(
                            color: Colors.white,
                            shape: const CircleBorder(),
                            elevation: 8,
                            shadowColor: Colors.black54,
                            child: InkWell(
                              key: const ValueKey('playlist-track-toggle'),
                              customBorder: const CircleBorder(),
                              onTap: () {
                                AppHaptics.selection();
                                _s.togglePlay();
                              },
                              child: SizedBox(
                                width: 74,
                                height: 74,
                                child: Icon(
                                  _s.playing
                                      ? Icons.pause_rounded
                                      : Icons.play_arrow_rounded,
                                  color: Colors.black,
                                  size: 40,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 18),
                          IconButton(
                            key: const ValueKey('playlist-track-next'),
                            onPressed: _next,
                            iconSize: 36,
                            icon: const Icon(
                              Icons.skip_next_rounded,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                ),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(28, 0, 28, 8),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: kPlaylistPanel,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 6,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            IconButton(
                              key: const ValueKey('playlist-track-repeat'),
                              onPressed: _toggleRepeat,
                              icon: Icon(
                                Icons.repeat_rounded,
                                color: _repeat
                                    ? Colors.white
                                    : Colors.white.withValues(alpha: 0.45),
                              ),
                            ),
                            IconButton(
                              key: const ValueKey('playlist-track-heart'),
                              onPressed: _toggleLike,
                              icon: Icon(
                                _liked
                                    ? Icons.favorite_rounded
                                    : Icons.favorite_border_rounded,
                                color: Colors.white,
                              ),
                            ),
                            IconButton(
                              key: const ValueKey('playlist-track-shuffle'),
                              onPressed: _toggleShuffle,
                              icon: Icon(
                                Icons.shuffle_rounded,
                                color: _shuffle
                                    ? Colors.white
                                    : Colors.white.withValues(alpha: 0.45),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress({required this.pos, required this.dur});

  final Duration pos;

  /// Null when the length is not known: the bar stays empty and the total
  /// reads '--:--'.
  final Duration? dur;

  @override
  Widget build(BuildContext context) {
    final d = dur;
    final t = d == null || d.inMilliseconds <= 0
        ? 0.0
        : (pos.inMilliseconds / d.inMilliseconds).clamp(0.0, 1.0);
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: SizedBox(
            height: 3,
            child: Stack(
              fit: StackFit.expand,
              children: [
                const ColoredBox(color: Color(0x33FFFFFF)),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: t,
                    child: const ColoredBox(color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Text(
              formatPlaylistTime(pos),
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.6),
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
            const Spacer(),
            Text(
              formatPlaylistTime(dur),
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.6),
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
