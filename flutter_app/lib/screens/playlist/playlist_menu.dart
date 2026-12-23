/// Page A — the Playlist side menu. A tall dark rounded panel with a
/// rounded-square avatar, a Hi! greeting, the name on two bold lines, and
/// a nav list mapped to real NowssB destinations.
library;

import 'package:nowssb/widgets/nowssb_icon.dart';
import 'package:flutter/material.dart';

import '../../data/app_haptics.dart';
import '../../widgets/user_avatar.dart';
import '../library.dart';
import '../poster/poster_pages.dart' show TrendingScreen;
import '../sound_library.dart';
import 'playlist_style.dart';

class PlaylistMenu extends StatelessWidget {
  const PlaylistMenu({
    super.key,
    required this.name,
    required this.onHome,
  });

  final String name;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    final lines = splitDisplayName(name);
    return Material(
      key: const ValueKey('playlist-menu'),
      color: kPlaylistPanel,
      elevation: 18,
      shadowColor: Colors.black54,
      borderRadius: BorderRadius.circular(32),
      clipBehavior: Clip.antiAlias,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(32),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white.withValues(alpha: 0.06),
              Colors.white.withValues(alpha: 0.0),
            ],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              UserAvatar(
                size: 68,
                openProfile: false,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.18),
                  width: 1,
                ),
              ),
              const SizedBox(height: 22),
              const Text(
                'Hi!',
                style: TextStyle(
                  color: Color(0xB3FFFFFF),
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 6),
              for (final line in lines)
                Text(
                  line,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                    letterSpacing: -0.4,
                  ),
                ),
              const SizedBox(height: 36),
              _Item(
                icon: Icons.home_rounded,
                label: 'Home',
                onTap: onHome,
              ),
              _Item(
                icon: Icons.graphic_eq_rounded,
                label: 'Words',
                onTap: () => _push(context, const LibraryScreen()),
              ),
              _Item(
                icon: Icons.local_fire_department_rounded,
                label: 'Popular',
                onTap: () => _push(context, const TrendingScreen()),
              ),
              _Item(
                icon: Icons.library_music_rounded,
                label: 'My Library',
                onTap: () => _push(context, const SoundLibraryScreen()),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _push(BuildContext context, Widget page) {
    onHome();
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }
}

class _Item extends StatelessWidget {
  const _Item({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          key: ValueKey('playlist-menu-$label'),
          onTap: () {
            AppHaptics.selection();
            onTap();
          },
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
            child: Row(
              children: [
                IconlyIcon(icon, color: Colors.white, size: 24),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      height: 1.15,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
