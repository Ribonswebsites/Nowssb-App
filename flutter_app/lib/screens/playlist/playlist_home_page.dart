/// Page B — Playlist home, with Page A (side menu) opening from the
/// hamburger. The page behind the menu tilts away as stacked cards.
library;

import 'package:nowssb/widgets/nowssb_icon.dart';
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../data/app_haptics.dart';
import '../../data/content.dart';
import '../../data/models.dart';
import '../../data/sound_playlists.dart';
import '../../shell/tablet.dart' show isTablet;
import '../fashion/header.dart' show showDestinationSearchSheet;
import 'playlist_menu.dart';
import 'playlist_style.dart';
import 'playlist_tiles.dart';
import 'playlist_open.dart';

class PlaylistHomePage extends StatefulWidget {
  const PlaylistHomePage({super.key, this.words, this.startWithMenu = false});

  /// Tests: a fixed library. Defaults to the Sound Library.
  final List<Word>? words;

  /// Tests: open with the side menu showing.
  final bool startWithMenu;

  @override
  State<PlaylistHomePage> createState() => _PlaylistHomePageState();
}

class _PlaylistHomePageState extends State<PlaylistHomePage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _menu = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
    value: widget.startWithMenu ? 1 : 0,
  );
  var _name = 'Listener';
  var _allLists = false;
  var _allRecent = false;

  @override
  void initState() {
    super.initState();
    unawaited(RecentlyPlayed.instance.ensureLoaded());
    loadPlaylistUserName().then((n) {
      if (mounted) setState(() => _name = n);
    });
  }

  @override
  void dispose() {
    _menu.dispose();
    super.dispose();
  }

  bool get _menuOpen => _menu.value > 0.5;

  void _openMenu() {
    AppHaptics.selection();
    _menu.forward();
  }

  void _closeMenu() => _menu.reverse();

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_menuOpen) {
          _closeMenu();
        } else {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        key: const ValueKey('playlist-home'),
        backgroundColor: kPlaylistVoid,
        body: LayoutBuilder(
          builder: (context, box) {
            final w = box.maxWidth;
            final menuW = math.min(300.0, w * 0.68);
            return AnimatedBuilder(
              animation: _menu,
              builder: (context, _) {
                final t = Curves.easeOutCubic.transform(_menu.value);
                return Stack(
                  children: [
                    // Page A
                    if (t > 0)
                    Positioned(
                      left: 14,
                      top: MediaQuery.paddingOf(context).top + 18,
                      bottom: MediaQuery.paddingOf(context).bottom + 18,
                      width: menuW,
                      child: IgnorePointer(
                        ignoring: t < 0.5,
                        child: Opacity(
                          opacity: t,
                          child: Transform.translate(
                            offset: Offset(-40 * (1 - t), 0),
                            child: PlaylistMenu(name: _name, onHome: _closeMenu),
                          ),
                        ),
                      ),
                    ),
                    // Stacked tilted cards behind the page.
                    for (final layer in const [2, 1])
                      if (t > 0)
                        _Tilted(
                          t: t,
                          dx: w * 0.62 - layer * 22,
                          scale: 0.78 - layer * 0.05,
                          angle: -0.10 - layer * 0.02,
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(
                                alpha: layer == 2 ? 0.10 : 0.22,
                              ),
                              borderRadius: BorderRadius.circular(32),
                            ),
                          ),
                        ),
                    _Tilted(
                      t: t,
                      dx: w * 0.62,
                      scale: 0.82,
                      angle: -0.10,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(32 * t),
                        child: Stack(
                          children: [
                            AbsorbPointer(
                              absorbing: t > 0,
                              child: _page(context),
                            ),
                            if (t > 0)
                              Positioned.fill(
                                child: GestureDetector(
                                  key: const ValueKey('playlist-menu-scrim'),
                                  behavior: HitTestBehavior.opaque,
                                  onTap: _closeMenu,
                                  onHorizontalDragEnd: (d) {
                                    if ((d.primaryVelocity ?? 0) < -200) {
                                      _closeMenu();
                                    }
                                  },
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _page(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return ColoredBox(
      color: kPlaylistInk,
      child: Stack(
        children: [
          Column(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(8, top + 4, 8, 0),
                child: Row(
                  children: [
                    IconButton(
                      key: const ValueKey('playlist-hamburger'),
                      onPressed: _openMenu,
                      icon: const IconlyIcon(Icons.menu_rounded, color: Colors.white),
                    ),
                    const Spacer(),
                    IconButton(
                      key: const ValueKey('playlist-search'),
                      onPressed: () {
                        AppHaptics.selection();
                        showDestinationSearchSheet(context);
                      },
                      icon: const IconlyIcon(Icons.search_rounded, color: Colors.white),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Text(
                playlistGreeting(),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.75),
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  firstNameOf(_name),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                  ),
                ),
              ),
              const SizedBox(height: 22),
              Expanded(child: _sheet(context)),
            ],
          ),
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: PlaylistMiniPill(),
          ),
        ],
      ),
    );
  }

  Widget _sheet(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([ContentStore.instance, RecentlyPlayed.instance]),
      builder: (context, _) {
        final lib = widget.words ?? ContentStore.instance.library;
        final lists = soundPlaylists(lib, limit: 12);
        final allRecents = RecentlyPlayed.instance.wordsFrom(lib, limit: 30);
        final recents =
            _allRecent ? allRecents : allRecents.take(4).toList();
        final arts = playlistArtMap(recents);
        final tablet = isTablet(context);
        return DecoratedBox(
          key: const ValueKey('playlist-sheet'),
          decoration: const BoxDecoration(
            color: kPlaylistSheet,
            borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
          ),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(0, 10, 0, 110),
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: kPlaylistHair,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _Head(
                title: 'Playlist',
                more: _allLists ? 'Show less' : 'See more',
                moreKey: const ValueKey('playlist-see-more'),
                onMore: () => setState(() => _allLists = !_allLists),
              ),
              const SizedBox(height: 12),
              LayoutBuilder(
                builder: (context, box) {
                  final perRow = tablet ? 4.2 : 2.2;
                  final size = (box.maxWidth - 20 - 12 * perRow.floor()) / perRow;
                  if (_allLists) {
                    final cols = tablet ? 4 : 2;
                    final gs = (box.maxWidth - 40 - 12 * (cols - 1)) / cols;
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          for (final l in lists) _card(context, l, gs),
                        ],
                      ),
                    );
                  }
                  return SizedBox(
                    height: size,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: lists.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (context, i) => _card(context, lists[i], size),
                    ),
                  );
                },
              ),
              const SizedBox(height: 24),
              _Head(
                title: 'Recently Played',
                // Only when there is more than the first four to show.
                more: allRecents.length <= 4
                    ? null
                    : _allRecent
                        ? 'Show less'
                        : 'See more',
                moreKey: const ValueKey('playlist-recent-more'),
                onMore: () => setState(() => _allRecent = !_allRecent),
              ),
              const SizedBox(height: 6),
              if (recents.isEmpty)
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 8, 20, 0),
                  child: Text(
                    'Tracks you play show up here.',
                    style: TextStyle(color: kPlaylistMuted, fontSize: 13),
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Column(
                    children: [
                      for (var i = 0; i < recents.length; i++)
                        PlaylistSheetTrackRow(
                          word: recents[i],
                          art: arts[recents[i].key] ?? '',
                          onPlay: () => openPlaylistInPlayer(
                            context,
                            words: recents,
                            title: 'Recently Played',
                            start: i,
                          ),
                          onMenu: () => showPlaylistTrackMenu(
                            context,
                            word: recents[i],
                            onPlay: () => openPlaylistInPlayer(
                              context,
                              words: recents,
                              title: 'Recently Played',
                              start: i,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _card(BuildContext context, SoundPlaylist l, double size) {
    void open() => openPlaylistInPlayer(context, words: l.words, title: l.name);
    return PlaylistSquareCard(
      playlist: l,
      size: size,
      onOpen: open,
      onPlay: open,
    );
  }
}

class _Head extends StatelessWidget {
  const _Head({
    required this.title,
    required this.more,
    required this.moreKey,
    required this.onMore,
  });

  final String title;

  /// Null hides the link (nothing more to show).
  final String? more;
  final Key moreKey;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: kPlaylistTitle,
                fontSize: 19,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          if (more != null)
          GestureDetector(
            key: moreKey,
            behavior: HitTestBehavior.opaque,
            onTap: () {
              AppHaptics.selection();
              onMore();
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
              child: Text(
                more!,
                style: const TextStyle(
                  color: kPlaylistMuted,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Tilted extends StatelessWidget {
  const _Tilted({
    required this.t,
    required this.dx,
    required this.scale,
    required this.angle,
    required this.child,
  });

  final double t;
  final double dx;
  final double scale;
  final double angle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final s = 1 - (1 - scale) * t;
    return Positioned.fill(
      child: Transform(
        alignment: Alignment.centerLeft,
        transform: Matrix4.identity()
          ..translateByDouble(dx * t, 0, 0, 1)
          ..rotateZ(angle * t)
          ..scaleByDouble(s, s, 1, 1),
        child: child,
      ),
    );
  }
}
