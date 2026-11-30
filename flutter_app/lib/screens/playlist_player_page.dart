/// A music-style now-playing page for a Sound Library playlist.
///
/// Uses the real [PlaybackSession] engine. Does not restyle the main
/// practice player; the existing mini-player pill still opens that player.
library;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/app_haptics.dart';
import '../data/models.dart';
import '../data/playback_session.dart';
import '../data/sound_playlists.dart';
import '../shell/tablet.dart' show TabletSheet;
import 'practice_player.dart' show kPlayerShuffleKey, playerCoverArtFor;

Future<void> openPlaylistPlayer(
  BuildContext context, {
  required List<Word> words,
  required String title,
  int start = 0,
}) async {
  if (words.isEmpty) return;
  AppHaptics.selection();
  final index = start.clamp(0, words.length - 1);
  await PlaybackSession.instance.start(
    words: words,
    title: title,
    index: index,
    artwork: playerCoverArtFor(words[index], index),
  );
  if (!context.mounted) return;
  await Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => const PlaylistPlayerPage()));
  if (PlaybackSession.instance.active) {
    PlaybackSession.instance.minimize();
  }
}

class PlaylistPlayerPage extends StatefulWidget {
  const PlaylistPlayerPage({super.key});

  @override
  State<PlaylistPlayerPage> createState() => _PlaylistPlayerPageState();
}

class _PlaylistPlayerPageState extends State<PlaylistPlayerPage> {
  final _pages = PageController(viewportFraction: 0.78);
  var _shuffle = false;
  var _liked = false;
  var _arts = <String, String>{};
  var _moving = false;

  PlaybackSession get _s => PlaybackSession.instance;

  @override
  void initState() {
    super.initState();
    _s.addListener(_onSession);
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final liked = await loadLikedWords();
    final w = _s.word;
    _refreshArts();
    if (!mounted) return;
    setState(() {
      _shuffle = prefs.getBool(kPlayerShuffleKey) ?? false;
      _liked = w != null && liked.contains(w.word);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_pages.hasClients) return;
      final i = _s.index;
      if ((_pages.page ?? 0).round() != i) {
        _pages.jumpToPage(i);
      }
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
    if (!_moving && _pages.hasClients && (_pages.page ?? 0).round() != i) {
      _moving = true;
      _pages
          .animateToPage(
            i,
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
          )
          .whenComplete(() => _moving = false);
    }
  }

  @override
  void dispose() {
    _s.removeListener(_onSession);
    _pages.dispose();
    super.dispose();
  }

  void _close() {
    Navigator.of(context).maybePop();
  }

  Future<void> _toggleShuffle() async {
    AppHaptics.selection();
    final next = !_shuffle;
    setState(() => _shuffle = next);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(kPlayerShuffleKey, next);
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
    if (_shuffle && _s.words.length > 1) {
      await _jump((_s.index - 1 + _s.words.length) % _s.words.length);
      return;
    }
    await _s.previous();
  }

  Future<void> _next() async {
    AppHaptics.selection();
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
        final dur = word == null ? Duration.zero : playlistDurationOf(word);
        final pos = _s.position > dur ? dur : _s.position;
        final top = MediaQuery.paddingOf(context).top;
        return Scaffold(
          key: const ValueKey('playlist-player-page'),
          backgroundColor: const Color(0xFF07080C),
          body: GestureDetector(
            onVerticalDragEnd: (d) {
              final v = d.primaryVelocity ?? 0;
              if (v > 420) _close();
            },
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
                      const Spacer(),
                      Text(
                        _s.title.isEmpty ? 'Now playing' : _s.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xB3FFFFFF),
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      const SizedBox(width: 48),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  height: MediaQuery.sizeOf(context).height * 0.42,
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
                                  final page =
                                      _pages.page ??
                                      _pages.initialPage.toDouble();
                                  scale = (1 - (page - i).abs() * 0.08).clamp(
                                    0.86,
                                    1.0,
                                  );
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
                                  borderRadius: BorderRadius.circular(22),
                                  child: DecoratedBox(
                                    decoration: const BoxDecoration(
                                      color: Color(0xFF14151C),
                                    ),
                                    child: Image.asset(
                                      _artFor(words[i]),
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) =>
                                          const ColoredBox(
                                            color: Color(0xFF14151C),
                                          ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
                const SizedBox(height: 18),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: Column(
                    children: [
                      Text(
                        word?.word ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 24,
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
                        style: const TextStyle(
                          color: Color(0x99FFFFFF),
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 18),
                      SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          trackHeight: 3,
                          thumbShape: const RoundSliderThumbShape(
                            enabledThumbRadius: 6,
                          ),
                          overlayShape: const RoundSliderOverlayShape(
                            overlayRadius: 14,
                          ),
                          activeTrackColor: Colors.white,
                          inactiveTrackColor: const Color(0x33FFFFFF),
                          thumbColor: Colors.white,
                        ),
                        child: Slider(
                          value: dur.inMilliseconds <= 0
                              ? 0
                              : (pos.inMilliseconds / dur.inMilliseconds).clamp(
                                  0.0,
                                  1.0,
                                ),
                          onChanged: (_) {},
                        ),
                      ),
                      Row(
                        children: [
                          Text(
                            formatPlaylistTime(pos),
                            style: const TextStyle(
                              color: Color(0x99FFFFFF),
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            formatPlaylistTime(dur),
                            style: const TextStyle(
                              color: Color(0x99FFFFFF),
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconButton(
                            onPressed: words.length < 2 && word == null
                                ? null
                                : _prev,
                            icon: const Icon(
                              Icons.skip_previous_rounded,
                              color: Colors.white,
                              size: 42,
                            ),
                          ),
                          const SizedBox(width: 18),
                          GestureDetector(
                            key: const ValueKey('playlist-player-play'),
                            onTap: () {
                              AppHaptics.selection();
                              _s.togglePlay();
                            },
                            child: Container(
                              width: 76,
                              height: 76,
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                _s.playing
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                                color: const Color(0xFF0B0B10),
                                size: 44,
                              ),
                            ),
                          ),
                          const SizedBox(width: 18),
                          IconButton(
                            onPressed: words.length < 2 && word == null
                                ? null
                                : _next,
                            icon: const Icon(
                              Icons.skip_next_rounded,
                              color: Colors.white,
                              size: 42,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(36, 0, 36, 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          key: const ValueKey('playlist-player-repeat'),
                          onPressed: () {
                            AppHaptics.selection();
                            _s.setLoop(!_s.loop);
                          },
                          icon: Icon(
                            Icons.repeat_rounded,
                            color: _s.loop
                                ? Colors.white
                                : const Color(0x66FFFFFF),
                            size: 26,
                          ),
                        ),
                        IconButton(
                          key: const ValueKey('playlist-player-heart'),
                          onPressed: _toggleLike,
                          icon: Icon(
                            _liked
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            color: Colors.white,
                            size: 26,
                          ),
                        ),
                        IconButton(
                          key: const ValueKey('playlist-player-shuffle'),
                          onPressed: _toggleShuffle,
                          icon: Icon(
                            Icons.shuffle_rounded,
                            color: _shuffle
                                ? Colors.white
                                : const Color(0x66FFFFFF),
                            size: 26,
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
      },
    );
  }
}

/// Track-row overflow menu: Play, open the playlist, save. Closes on an
/// outside tap, a swipe and the back button.
Future<void> showPlaylistTrackMenu(
  BuildContext context, {
  required Word word,
  required List<Word> queue,
  required String playlistName,
  VoidCallback? onOpenPlaylist,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isDismissible: true,
    enableDrag: true,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0x99000000),
    builder: (ctx) => TabletSheet(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0xFF121318),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0x1AFFFFFF)),
          ),
          child: Material(
            color: Colors.transparent,
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                const SizedBox(height: 8),
                Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0x33FFFFFF),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
                const SizedBox(height: 8),
                _MenuRow(
                  icon: Icons.play_arrow_rounded,
                  label: 'Play',
                  onTap: () {
                    Navigator.pop(ctx);
                    openPlaylistPlayer(
                      context,
                      words: queue,
                      title: playlistName,
                      start: queue.indexOf(word).clamp(0, queue.length - 1),
                    );
                  },
                ),
                if (onOpenPlaylist != null)
                  _MenuRow(
                    icon: Icons.queue_music_rounded,
                    label: 'Open playlist',
                    onTap: () {
                      Navigator.pop(ctx);
                      onOpenPlaylist();
                    },
                  ),
                _MenuRow(
                  icon: Icons.favorite_border_rounded,
                  label: 'Save',
                  onTap: () async {
                    await toggleLikedWord(word.word);
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
          ),
        ),
      ),
    ),
  );
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: Colors.white),
      title: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
        ),
      ),
      onTap: () {
        AppHaptics.selection();
        onTap();
      },
    );
  }
}
