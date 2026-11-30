/// A playlist (or the full Recently Played list) in the same track-row style
/// as the phone home section.
library;

import 'package:flutter/material.dart';

import '../data/app_haptics.dart';
import '../data/content.dart';
import '../data/models.dart';
import '../data/sound_playlists.dart';
import 'normal/playlist_widgets.dart';
import 'playlist_player_page.dart';

class PlaylistTracksPage extends StatelessWidget {
  const PlaylistTracksPage({
    super.key,
    required this.title,
    required this.words,
    this.cover,
  });

  /// The Sound Library category as a playlist.
  factory PlaylistTracksPage.fromPlaylist(SoundPlaylist list) =>
      PlaylistTracksPage(
        title: list.name,
        words: list.words,
        cover: list.cover,
      );

  final String title;
  final List<Word> words;
  final String? cover;

  @override
  Widget build(BuildContext context) {
    final arts = playlistArtMap(words);
    final top = MediaQuery.paddingOf(context).top;
    final n = words.length;
    return Scaffold(
      key: ValueKey('playlist-tracks-$title'),
      backgroundColor: const Color(0xFF07080C),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(8, top + 4, 16, 12),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(
                      Icons.arrow_back_rounded,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (words.isNotEmpty)
                    GestureDetector(
                      onTap: () => openPlaylistPlayer(
                        context,
                        words: words,
                        title: title,
                      ),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.play_arrow_rounded,
                          color: Color(0xFF0B0B10),
                          size: 26,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (cover != null)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: SizedBox(
                        width: 72,
                        height: 72,
                        child: Image.asset(
                          cover!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                              const ColoredBox(color: Color(0xFF14151C)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        n == 1 ? '1 Track' : '$n Tracks',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0x99FFFFFF),
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (words.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Text(
                    'Nothing here yet.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Color(0x99FFFFFF), fontSize: 15),
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 32),
              sliver: SliverList.builder(
                itemCount: words.length,
                itemBuilder: (context, i) {
                  final w = words[i];
                  return PlaylistTrackRow(
                    word: w,
                    art: arts[w.key] ?? cover ?? '',
                    onPlay: () => openPlaylistPlayer(
                      context,
                      words: words,
                      title: title,
                      start: i,
                    ),
                    onMenu: () => showPlaylistTrackMenu(
                      context,
                      word: w,
                      queue: words,
                      playlistName: title,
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

/// Full Recently Played list, saved per account.
class RecentlyPlayedPage extends StatelessWidget {
  const RecentlyPlayedPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        RecentlyPlayed.instance,
        ContentStore.instance,
      ]),
      builder: (context, _) {
        final words = RecentlyPlayed.instance.wordsFrom(
          ContentStore.instance.library,
          limit: 30,
        );
        return PlaylistTracksPage(title: 'Recently Played', words: words);
      },
    );
  }
}
