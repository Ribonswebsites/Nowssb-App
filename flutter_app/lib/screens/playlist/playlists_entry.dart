/// A Playlists row on the Normal home, sitting with the Sound Library card.
/// Opens the Playlist home (Page B).
library;

import 'package:nowssb/widgets/nowssb_icon.dart';
import 'package:flutter/material.dart';

import '../../data/app_haptics.dart';
import '../../theme/tokens.dart';
import '../normal/home_v4.dart';
import 'playlist_home_page.dart';

class PlaylistsEntry extends StatelessWidget {
  const PlaylistsEntry({super.key, this.onOpen});

  /// Tests or a custom open. Defaults to pushing [PlaylistHomePage].
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    return V4Card(
      key: const ValueKey('playlists-entry'),
      onTap: () {
        AppHaptics.selection();
        if (onOpen != null) {
          onOpen!();
          return;
        }
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const PlaylistHomePage()),
        );
      },
      child: const Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('PLAYLISTS', style: _eyebrow),
                SizedBox(height: 6),
                Text('Open your playlists.', style: _h),
              ],
            ),
          ),
          SizedBox(width: 10),
          IconlyIcon(Icons.chevron_right_rounded, color: NwsbColors.ink, size: 28),
        ],
      ),
    );
  }
}

const _eyebrow = TextStyle(
  fontSize: 11,
  fontWeight: FontWeight.w800,
  letterSpacing: 1.5,
  color: Color(0xFF8A8D96),
);
const _h = TextStyle(
  fontSize: 19,
  fontWeight: FontWeight.w700,
  height: 1.2,
  letterSpacing: -.2,
  color: NwsbColors.ink,
);
