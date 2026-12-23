/// Playlist cards, track rows, menus and the mini-player pill for Pages B/C.
library;

import 'package:nowssb/widgets/nowssb_icon.dart';
import 'dart:ui';

import 'package:flutter/material.dart';

import '../../data/app_haptics.dart';
import '../../data/models.dart';
import '../../data/playback_session.dart';
import '../../data/sound_playlists.dart';
import 'playlist_style.dart';
import 'playlist_open.dart';
import '../../data/word_posters.dart';
import '../../widgets/word_poster_art.dart';

/// Unique cover paths for [words], never repeating when another picture exists.
Map<String, String> playlistArtMap(List<Word> words) {
  final used = <String>{};
  return {for (final w in words) w.key: uniqueWordArt(w, used)};
}

class PlaylistSquareCard extends StatelessWidget {
  const PlaylistSquareCard({
    super.key,
    required this.playlist,
    required this.size,
    required this.onOpen,
    required this.onPlay,
  });

  final SoundPlaylist playlist;
  final double size;
  final VoidCallback onOpen;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    const radius = 20.0;
    return SizedBox(
      width: size,
      height: size,
      child: Material(
        color: kPlaylistInk,
        borderRadius: BorderRadius.circular(radius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey('playlist-card-${playlist.name}'),
          onTap: () {
            AppHaptics.selection();
            onOpen();
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              WordCoverImage(
                playlist.cover,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) =>
                    const ColoredBox(color: kPlaylistInk),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: ClipRRect(
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                    child: ColoredBox(
                      color: Colors.black.withValues(alpha: 0.42),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(10, 8, 44, 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              playlist.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                height: 1.05,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              playlist.tracksLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.8),
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                height: 1.05,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 10,
                bottom: 10,
                child: GestureDetector(
                  key: ValueKey('playlist-card-play-${playlist.name}'),
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    AppHaptics.selection();
                    onPlay();
                  },
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Color(0x33000000),
                          blurRadius: 8,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const IconlyIcon(
                      Icons.play_arrow_rounded,
                      color: Colors.black,
                      size: 22,
                    ),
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

/// Track row on the light Playlist sheet: thumbnail, bold title, subtext,
/// three-dot menu.
class PlaylistSheetTrackRow extends StatelessWidget {
  const PlaylistSheetTrackRow({
    super.key,
    required this.word,
    required this.art,
    required this.onPlay,
    required this.onMenu,
  });

  final Word word;
  final String art;
  final VoidCallback onPlay;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        key: ValueKey('playlist-recent-${word.key}'),
        onTap: () {
          AppHaptics.selection();
          onPlay();
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 2),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 52,
                  height: 52,
                  child: art.isEmpty
                      ? const ColoredBox(color: Color(0xFFE6E7ED))
                      : WordCoverImage(
                          art,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                              const ColoredBox(color: Color(0xFFE6E7ED)),
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      word.word,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: kPlaylistTitle,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _rowSub(word),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: kPlaylistMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        height: 1.15,
                      ),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                key: ValueKey('playlist-track-menu-${word.key}'),
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  AppHaptics.selection();
                  onMenu();
                },
                child: const Padding(
                  padding: EdgeInsets.fromLTRB(10, 8, 2, 8),
                  child: IconlyIcon(
                    Icons.more_vert_rounded,
                    size: 20,
                    color: kPlaylistMuted,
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

/// "Artist · category" line under a track title. A word with no category
/// or time says Word, not a made-up label.
String _rowSub(Word word) {
  final artist = playlistArtist(word);
  final kind = word.categories.isNotEmpty
      ? word.categories.first.trim()
      : (word.time.trim().isNotEmpty ? word.time.trim() : 'Word');
  if (kind.isEmpty) return artist;
  return '$artist  ·  $kind';
}

Future<void> showPlaylistTrackMenu(
  BuildContext context, {
  required Word word,
  required VoidCallback onPlay,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            clipBehavior: Clip.antiAlias,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 8),
                Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: kPlaylistHair,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 8),
                ListTile(
                  leading: const IconlyIcon(Icons.play_arrow_rounded),
                  title: Text('Play ${word.word}'),
                  onTap: () {
                    Navigator.pop(ctx);
                    onPlay();
                  },
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class PlaylistMiniPill extends StatelessWidget {
  const PlaylistMiniPill({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: PlaybackSession.instance,
      builder: (context, _) {
        final s = PlaybackSession.instance;
        final word = s.word;
        if (!s.active || word == null) return const SizedBox.shrink();
        // The playing word's poster, same as the mini player.
        final art = wordPosterPath(word.word);
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
            child: Material(
              key: const ValueKey('playlist-mini-pill'),
              color: kPlaylistPanel,
              borderRadius: BorderRadius.circular(28),
              elevation: 0,
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () {
                  AppHaptics.selection();
                  openPlaylistInPlayer(
                    context,
                    words: s.words,
                    title: s.title,
                    start: s.index,
                    fromPill: true,
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: SizedBox(
                          width: 44,
                          height: 44,
                          child: WordCoverImage(
                            art,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                                const ColoredBox(color: kPlaylistInk),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              word.word,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                height: 1.15,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              playlistArtist(word),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.7),
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                height: 1.1,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        key: const ValueKey('playlist-mini-toggle'),
                        onPressed: () {
                          AppHaptics.selection();
                          s.togglePlay();
                        },
                        icon: IconlyIcon(
                          s.playing
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
