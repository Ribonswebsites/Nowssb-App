/// Shared Playlist cards and track rows (home, playlist page, menus).
library;

import 'package:flutter/material.dart';

import '../../data/app_haptics.dart';
import '../../data/models.dart';
import '../../data/sound_playlists.dart';

/// Unique cover paths for [words], never repeating when another picture exists.
Map<String, String> playlistArtMap(List<Word> words) {
  final used = <String>{};
  return {for (final w in words) w.key: uniqueWordArt(w, used)};
}

/// Recently Played / playlist-page row: thumbnail, title, category · type,
/// and a three-dot menu.
class PlaylistTrackRow extends StatelessWidget {
  const PlaylistTrackRow({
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
    return InkWell(
      key: ValueKey('playlist-track-${word.key}'),
      onTap: () {
        AppHaptics.selection();
        onPlay();
      },
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                width: 52,
                height: 52,
                child: art.isEmpty
                    ? const ColoredBox(color: Color(0xFF14151C))
                    : Image.asset(
                        art,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) =>
                            const ColoredBox(color: Color(0xFF14151C)),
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
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    playlistTrackSub(word),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0x99FFFFFF),
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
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
                padding: EdgeInsets.fromLTRB(10, 8, 4, 8),
                child: Icon(
                  Icons.more_vert_rounded,
                  size: 20,
                  color: Color(0x99FFFFFF),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
