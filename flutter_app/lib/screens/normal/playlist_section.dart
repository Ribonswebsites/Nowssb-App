/// Playlist on the Normal home: four equal cards on a tablet, a horizontal
/// row plus Recently Played on a phone. Replaces the Sound Library featured
/// card (V4SoundLibrary) in the routineCards block.
library;

import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../data/app_haptics.dart';
import '../../data/content.dart';
import '../../data/sound_playlists.dart';
import '../../shell/tablet.dart' show isTablet;
import '../../screens/playlist_player_page.dart';
import '../../screens/playlist_tracks_page.dart';
import '../../screens/sound_library.dart';
import 'playlist_widgets.dart';

class HomePlaylistSection extends StatefulWidget {
  const HomePlaylistSection({super.key, this.onSeeMorePlaylists});

  /// Opens the full Sound Library. Defaults to pushing [SoundLibraryScreen].
  final VoidCallback? onSeeMorePlaylists;

  @override
  State<HomePlaylistSection> createState() => _HomePlaylistSectionState();
}

class _HomePlaylistSectionState extends State<HomePlaylistSection> {
  @override
  void initState() {
    super.initState();
    ContentStore.instance.addListener(_tick);
    RecentlyPlayed.instance.addListener(_tick);
    RecentlyPlayed.instance.ensureLoaded();
  }

  @override
  void dispose() {
    ContentStore.instance.removeListener(_tick);
    RecentlyPlayed.instance.removeListener(_tick);
    super.dispose();
  }

  void _tick() {
    if (mounted) setState(() {});
  }

  void _seeMorePlaylists() {
    AppHaptics.selection();
    if (widget.onSeeMorePlaylists != null) {
      widget.onSeeMorePlaylists!();
      return;
    }
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const SoundLibraryScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final lists = soundPlaylists(ContentStore.instance.library, limit: 4);
    if (lists.isEmpty) return const SizedBox.shrink();
    final tablet = isTablet(context);
    final recent = RecentlyPlayed.instance.wordsFrom(
      ContentStore.instance.library,
      limit: 8,
    );
    final arts = playlistArtMap(recent);

    return Padding(
      key: const ValueKey('home-playlist'),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0xFF0B0C10),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: const Color(0x14FFFFFF)),
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(16, tablet ? 16 : 10, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!tablet) ...[
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0x33FFFFFF),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              _SectionHead('Playlist', onMore: _seeMorePlaylists),
              const SizedBox(height: 12),
              if (tablet)
                _TabletPlaylistRow(lists: lists)
              else
                _PhonePlaylistRow(lists: lists),
              if (!tablet) ...[
                const SizedBox(height: 20),
                _SectionHead(
                  'Recently Played',
                  onMore: () {
                    AppHaptics.selection();
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const RecentlyPlayedPage(),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 8),
                if (recent.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 10, horizontal: 2),
                    child: Text(
                      'Words you play will show up here.',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Color(0x99FFFFFF),
                        fontSize: 13,
                        height: 1.3,
                      ),
                    ),
                  )
                else
                  for (final w in recent)
                    PlaylistTrackRow(
                      word: w,
                      art: arts[w.key] ?? '',
                      onPlay: () => openPlaylistPlayer(
                        context,
                        words: recent,
                        title: 'Recently Played',
                        start: recent.indexOf(w),
                      ),
                      onMenu: () => showPlaylistTrackMenu(
                        context,
                        word: w,
                        queue: recent,
                        playlistName: 'Recently Played',
                        onOpenPlaylist: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const RecentlyPlayedPage(),
                            ),
                          );
                        },
                      ),
                    ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHead extends StatelessWidget {
  const _SectionHead(this.title, {required this.onMore});
  final String title;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onMore,
          child: const Padding(
            padding: EdgeInsets.symmetric(vertical: 4, horizontal: 2),
            child: Text(
              'See More',
              maxLines: 1,
              style: TextStyle(
                color: Color(0x99FFFFFF),
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _TabletPlaylistRow extends StatelessWidget {
  const _TabletPlaylistRow({required this.lists});
  final List<SoundPlaylist> lists;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < 4; i++) ...[
          if (i > 0) const SizedBox(width: 12),
          Expanded(
            child: i < lists.length
                ? PlaylistCoverCard(list: lists[i])
                : const SizedBox(),
          ),
        ],
      ],
    );
  }
}

class _PhonePlaylistRow extends StatelessWidget {
  const _PhonePlaylistRow({required this.lists});
  final List<SoundPlaylist> lists;

  @override
  Widget build(BuildContext context) {
    // About 2.2 cards visible at once, including the page padding of the
    // black card (16) and the home inset (16) on each side.
    final width = MediaQuery.sizeOf(context).width;
    final card = ((width - 32 - 32 - 12) / 2.2).clamp(132.0, 200.0);
    return SizedBox(
      height: card,
      child: ListView.separated(
        key: const ValueKey('home-playlist-scroll'),
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: lists.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, i) => SizedBox(
          width: card,
          child: PlaylistCoverCard(list: lists[i]),
        ),
      ),
    );
  }
}

/// Square playlist card: full-bleed picture, frosted strip, title, music
/// icon + track count, and a round white play button.
class PlaylistCoverCard extends StatelessWidget {
  const PlaylistCoverCard({super.key, required this.list});
  final SoundPlaylist list;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: ValueKey('playlist-card-${list.name}'),
      behavior: HitTestBehavior.opaque,
      onTap: () {
        AppHaptics.selection();
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => PlaylistTracksPage.fromPlaylist(list),
          ),
        );
      },
      child: AspectRatio(
        aspectRatio: 1,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Stack(
            fit: StackFit.expand,
            children: [
              DecoratedBox(
                decoration: const BoxDecoration(color: Color(0xFF14151C)),
                child: Image.asset(
                  list.cover,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) =>
                      const ColoredBox(color: Color(0xFF14151C)),
                ),
              ),
              const Align(
                alignment: Alignment.bottomCenter,
                child: SizedBox(
                  height: 64,
                  width: double.infinity,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x00000000), Color(0x66000000)],
                      ),
                    ),
                  ),
                ),
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: ClipRect(
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
                      color: const Color(0x99000000),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  list.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                    height: 1.15,
                                  ),
                                ),
                                const SizedBox(height: 1),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.music_note_rounded,
                                      size: 11,
                                      color: Color(0xCCFFFFFF),
                                    ),
                                    const SizedBox(width: 3),
                                    Flexible(
                                      child: Text(
                                        list.tracksLabel,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Color(0xCCFFFFFF),
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          GestureDetector(
                            key: ValueKey('playlist-play-${list.name}'),
                            behavior: HitTestBehavior.opaque,
                            onTap: () => openPlaylistPlayer(
                              context,
                              words: list.words,
                              title: list.name,
                            ),
                            child: Container(
                              width: 28,
                              height: 28,
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.play_arrow_rounded,
                                size: 18,
                                color: Color(0xFF0B0B10),
                              ),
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
      ),
    );
  }
}
