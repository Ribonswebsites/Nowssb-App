/// Glass sidebar — Ribon's reel (Instagram DhJWOLwIhDp, "Glass Music
/// Sidebar UI"), copied for NowssB's Ultra Simple look.
///
/// One floating frosted-glass panel with two states:
///   * expanded: logo + name, ⋯, search, MENU (the five tabs) with a green
///     bar on the active tab, PLAYLISTS (gradient icon tiles, green "Now
///     playing"), PAGES and SETTINGS (Menu and Settings in one place),
///     Night mode switch and the mini player with a green volume slider;
///   * collapsed: an icon rail with the same order and tooltips.
/// A white circle chevron on the right edge flips between them.
///
/// Phones open it from the Ultra Simple Menu button ([showGlassSidebar]);
/// tablets use it as the frame's sidebar / rail (tablet_frame.dart).
library;

import 'package:nowssb/widgets/nowssb_icon.dart';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/app_haptics.dart';
import '../data/cart_bag.dart';
import '../data/content.dart';
import '../data/models.dart';
import '../data/notifications.dart';
import '../data/playback_session.dart';
import '../data/sound_playlists.dart';
import '../screens/practice_player.dart';
import '../shell/tablet_frame.dart'
    show TabletShellGate, TabletArt, tabletSessionWords;
import 'app_destinations.dart';

/// Colours measured off the reel's frames.
abstract final class GS {
  static const green = Color(0xFF22C55E);
  static const greenDeep = Color(0xFF16A34A);
  static const glassLight = Color(0xFF747477);
  static const glassDark = Color(0xFF19191C);
  static const ink = Color(0xFFFFFFFF);
  static const ink2 = Color(0xE6FFFFFF);
  static const muted = Color(0xA6FFFFFF);
  static const faint = Color(0x73FFFFFF);
  static const line = Color(0x26FFFFFF);
  static const field = Color(0x1FFFFFFF);
  static const press = Color(0x24FFFFFF);
  static const tip = Color(0xFF2B2B2F);
  static const knobInk = Color(0xFF1B1B1F);
  static const radius = 28.0;
  static const railPanel = 64.0;
  static const gutter = 14.0;

  static TextStyle t(double size, FontWeight w,
          {Color color = ink, double? spacing, double? height}) =>
      GoogleFonts.dmSans(
        fontSize: size,
        fontWeight: w,
        color: color,
        letterSpacing: spacing,
        height: height,
      );
}

/// Night mode and the tablet's collapsed state, kept per device.
class GlassSidebarPrefs extends ChangeNotifier {
  GlassSidebarPrefs._();
  static final instance = GlassSidebarPrefs._();

  static const _kNight = 'glass_sidebar_night';
  static const _kCollapsed = 'glass_sidebar_collapsed';

  bool _night = false;
  bool _collapsed = false;
  bool _loaded = false;

  bool get night => _night;
  bool get collapsed => _collapsed;

  Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final p = await SharedPreferences.getInstance();
      _night = p.getBool(_kNight) ?? false;
      _collapsed = p.getBool(_kCollapsed) ?? false;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> setNight(bool v) async {
    if (v == _night) return;
    _night = v;
    notifyListeners();
    try {
      (await SharedPreferences.getInstance()).setBool(_kNight, v);
    } catch (_) {}
  }

  Future<void> setCollapsed(bool v) async {
    if (v == _collapsed) return;
    _collapsed = v;
    notifyListeners();
    try {
      (await SharedPreferences.getInstance()).setBool(_kCollapsed, v);
    } catch (_) {}
  }
}

/// One tab in the MENU section.
class _Tab {
  const _Tab(this.tab, this.label, this.icon);
  final int tab;
  final String label;
  final IconData icon;
}

const _tabs = <_Tab>[
  _Tab(0, 'Home', Icons.home_outlined),
  _Tab(1, 'Practice', Icons.graphic_eq_rounded),
  _Tab(2, 'Library', Icons.library_music_outlined),
  _Tab(3, 'Store', Icons.shopping_bag_outlined),
  _Tab(4, 'Profile', Icons.person_outline_rounded),
];

/// The reel's three playlist tiles: orange flame, violet moon, teal spark.
const _tileFills = <List<Color>>[
  [Color(0xFFFFA24C), Color(0xFFF2552C)],
  [Color(0xFF8B7CFF), Color(0xFF5B3FE0)],
  [Color(0xFF34D3B4), Color(0xFF0F9D84)],
];
const _tileIcons = <IconData>[
  Icons.local_fire_department_rounded,
  Icons.nightlight_round,
  Icons.auto_awesome_rounded,
];

/// Store compliance: no health, healing, fitness or benefit wording may
/// show in the app, so a Sound Library category whose name carries any of
/// it is listed under a neutral collection name instead.
final _claimWords = RegExp(
  r'health|heal|medic|muscle|fitness|heart|clarity|mental|benefit|wellness|'
  r'well-being|wellbeing|therap|cure|immun|pain|stress|anxiety|sleep|'
  r'detox|energy|vital|body|mind|brain|focus|calm|recovery|strength|'
  r'organ|blood|breath|disease|symptom|weight|fat|digest',
  caseSensitive: false,
);
const _neutralNames = <String>[
  'Featured Sounds',
  'Daily Words',
  'Origin Collection',
  'Sound Library',
  'Word Collection',
];

/// True when [name] reads as a health or benefit claim.
bool isClaimName(String name) => _claimWords.hasMatch(name);

/// The sidebar's three Sound Library playlists, with neutral names.
List<SoundPlaylist> sidebarPlaylists(List<Word> lib) {
  final raw = soundPlaylists(lib, limit: 3);
  final used = <String>{};
  final out = <SoundPlaylist>[];
  var next = 0;
  for (final p in raw) {
    var name = p.name.trim();
    if (name.isEmpty || isClaimName(name) || used.contains(name)) {
      while (next < _neutralNames.length && used.contains(_neutralNames[next])) {
        next++;
      }
      name = next < _neutralNames.length ? _neutralNames[next++] : 'Collection';
    }
    used.add(name);
    out.add(SoundPlaylist(name: name, words: p.words, cover: p.cover));
  }
  return out;
}

AppDest? _destById(String id) {
  for (final d in [...menuDestinations, ...settingsDestinations]) {
    if (d.id == id) return d;
  }
  return null;
}

/// Pages (not tabs) for the PAGES section.
List<AppDest> _pageDests() => [
      for (final d in menuDestinations)
        if (d.tab == null && !d.overline.startsWith('Settings')) d,
    ];

/// Everything you can change, for the SETTINGS section.
List<AppDest> _settingDests() => [
      for (final d in menuDestinations)
        if (d.tab == null && d.overline.startsWith('Settings')) d,
      ...settingsDestinations,
    ];

// ───────────────────────────── phone ─────────────────────────────

/// Ultra Simple's Menu button: the glass sidebar slides in from the left.
/// Closes on an outside tap, a swipe to the left or back.
Future<void> showGlassSidebar(
  BuildContext context, {
  required void Function(int tab) goTab,
}) {
  AppHaptics.light();
  GlassSidebarPrefs.instance.load();
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Menu',
    barrierColor: const Color(0x8C000000),
    transitionDuration: const Duration(milliseconds: 340),
    pageBuilder: (ctx, anim, secondary) => _PhoneSidebar(goTab: goTab),
    transitionBuilder: (ctx, anim, secondary, child) {
      final curved = CurvedAnimation(
        parent: anim,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: Tween<double>(begin: 0.4, end: 1).animate(curved),
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(-1.05, 0),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

class _PhoneSidebar extends StatefulWidget {
  const _PhoneSidebar({required this.goTab});
  final void Function(int tab) goTab;

  @override
  State<_PhoneSidebar> createState() => _PhoneSidebarState();
}

class _PhoneSidebarState extends State<_PhoneSidebar> {
  bool _expanded = true;
  bool _focusSearch = false;

  void _tab(int i) {
    final nav = Navigator.of(context);
    nav.pop();
    widget.goTab(i);
  }

  void _dest(AppDest d) {
    AppHaptics.selection();
    openDest(context, d, goTab: widget.goTab, replace: d.action == null);
  }

  void _player() {
    final nav = Navigator.of(context);
    final session = PlaybackSession.instance;
    if (session.active && session.words.isNotEmpty) {
      session.expand();
      nav.pushReplacement(MaterialPageRoute<void>(
        builder: (_) => PracticePlayerScreen(
          words: session.words,
          title: session.title.isEmpty ? 'NowssB' : session.title,
          showIntro: false,
        ),
      ));
      return;
    }
    final words = tabletSessionWords();
    if (words.isEmpty) return;
    nav.pushReplacement(MaterialPageRoute<void>(
      builder: (_) => PracticePlayerScreen(words: words, title: 'Practice'),
    ));
  }

  void _playlist(SoundPlaylist p) {
    if (p.words.isEmpty) return;
    Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
      builder: (_) => PracticePlayerScreen(words: p.words, title: p.name),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final full = math.min(316.0, mq.size.width - 44) + GS.gutter;
    const rail = GS.railPanel + GS.gutter;
    final width = _expanded ? full : rail;
    return Align(
      alignment: Alignment.centerLeft,
      child: GestureDetector(
        onHorizontalDragEnd: (d) {
          if ((d.primaryVelocity ?? 0) < -250) Navigator.of(context).maybePop();
        },
        child: Padding(
          padding: EdgeInsets.fromLTRB(
              10, mq.padding.top + 10, 0, mq.padding.bottom + 10),
          child: AnimatedContainer(
            key: const ValueKey('glass-sidebar-phone'),
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            width: width,
            child: LayoutBuilder(builder: (context, box) {
              final showFull = _expanded && box.maxWidth >= full - 0.5;
              // Only the new layout stays on screen (the old one would be
              // squeezed by the width animation); it fades in.
              return AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                layoutBuilder: (current, previous) =>
                    current ?? const SizedBox.shrink(),
                child: GlassSidebar(
                  key: ValueKey(showFull),
                  expanded: showFull,
                  activeTab: TabletShellGate.tab.value,
                  autofocusSearch: _focusSearch,
                  onToggle: () => setState(() {
                    _expanded = !_expanded;
                    _focusSearch = false;
                  }),
                  onSearch: () => setState(() {
                    _expanded = true;
                    _focusSearch = true;
                  }),
                  onTab: _tab,
                  onDest: _dest,
                  onPlayer: _player,
                  onPlaylist: _playlist,
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

// ───────────────────────────── the sidebar ─────────────────────────────

class GlassSidebar extends StatefulWidget {
  const GlassSidebar({
    super.key,
    required this.expanded,
    required this.activeTab,
    required this.onTab,
    required this.onDest,
    required this.onPlayer,
    required this.onPlaylist,
    this.onToggle,
    this.onSearch,
    this.autofocusSearch = false,
    this.showPlayer = true,
  });

  final bool expanded;
  final int activeTab;
  final void Function(int tab) onTab;
  final void Function(AppDest d) onDest;
  final VoidCallback onPlayer;
  final void Function(SoundPlaylist p) onPlaylist;

  /// Chevron on the right edge; null hides it (a tablet in rail width).
  final VoidCallback? onToggle;

  /// The rail's search tile; null falls back to [onToggle].
  final VoidCallback? onSearch;
  final bool autofocusSearch;

  /// False on a wide tablet whose right glass panel already carries the
  /// Now Playing card, so the player is never shown twice.
  final bool showPlayer;

  @override
  State<GlassSidebar> createState() => _GlassSidebarState();
}

class _GlassSidebarState extends State<GlassSidebar> {
  final _search = TextEditingController();
  String _q = '';
  bool _listsOpen = true;
  double _lastVolume = 0.6;

  late final Listenable _deps = Listenable.merge([
    GlassSidebarPrefs.instance,
    PlaybackSession.instance,
    ContentStore.instance,
    CartBag.instance,
    NotifStore.instance,
    TabletShellGate.tab,
  ]);

  @override
  void initState() {
    super.initState();
    GlassSidebarPrefs.instance.load();
    _search.addListener(() {
      final q = _search.text.trim();
      if (q != _q) setState(() => _q = q);
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _toggleNight() {
    GlassSidebarPrefs.instance.setNight(!GlassSidebarPrefs.instance.night);
  }

  void _toggleMute() {
    AppHaptics.selection();
    final s = PlaybackSession.instance;
    if (s.volume > 0.01) {
      _lastVolume = s.volume;
      s.setVolume01(0);
    } else {
      s.setVolume01(_lastVolume <= 0.01 ? 0.6 : _lastVolume);
    }
  }

  void _openId(String id) {
    final d = _destById(id);
    if (d != null) widget.onDest(d);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _deps,
      builder: (context, _) {
        final night = GlassSidebarPrefs.instance.night;
        final active = widget.activeTab;
        final panel = _Glass(
          night: night,
          child: widget.expanded ? _full(context, active) : _rail(context, active),
        );
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              right: GS.gutter,
              child: KeyedSubtree(
                key: ValueKey(widget.expanded
                    ? 'glass-sidebar-expanded'
                    : 'glass-sidebar-rail'),
                child: panel,
              ),
            ),
            if (widget.onToggle != null)
              Positioned(
                right: 0,
                top: 26,
                child: _Chevron(
                  key: const ValueKey('glass-sidebar-toggle'),
                  expanded: widget.expanded,
                  onTap: () {
                    AppHaptics.selection();
                    widget.onToggle!();
                  },
                ),
              ),
          ],
        );
      },
    );
  }

  // ── expanded ──

  Widget _full(BuildContext context, int active) {
    final lib = ContentStore.instance.library;
    final lists = sidebarPlaylists(lib);
    final results = _q.isEmpty
        ? const <AppDest>[]
        : [...menuDestinations, ...settingsDestinations]
            .where((d) => d.matches(_q))
            .toList();
    return Material(
      type: MaterialType.transparency,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 18),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 24, 0),
            child: Row(
              children: [
                const _Logo(size: 44),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('NowssB',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GS.t(19, FontWeight.w700, spacing: -0.2)),
                      Text('Words, beautifully',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GS.t(12.5, FontWeight.w400, color: GS.muted)),
                    ],
                  ),
                ),
                _Tap(
                  key: const ValueKey('glass-sidebar-more'),
                  label: 'Settings',
                  onTap: () => _openId('settings'),
                  child: const SizedBox(
                    width: 34,
                    height: 34,
                    child: IconlyIcon(Icons.more_horiz_rounded, color: GS.ink, size: 22),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: _SearchField(
              controller: _search,
              autofocus: widget.autofocusSearch,
              onTune: () => _openId('player'),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ShaderMask(
              shaderCallback: (r) => const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.transparent, Colors.white, Colors.white, Colors.transparent],
                stops: [0, 0.03, 0.95, 1],
              ).createShader(r),
              blendMode: BlendMode.dstIn,
              child: ListView(
                key: const ValueKey('glass-sidebar-list'),
                padding: const EdgeInsets.fromLTRB(0, 6, 0, 10),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                children: _q.isNotEmpty
                    ? [
                        _Eyebrow(results.isEmpty ? 'NOTHING FOUND' : 'RESULTS'),
                        for (final d in results)
                          _Row(
                            key: ValueKey('glass-result-${d.id}'),
                            icon: d.icon,
                            label: d.title,
                            onTap: () => widget.onDest(d),
                          ),
                      ]
                    : [
                        const _Eyebrow('MENU'),
                        _MenuTabs(
                          active: active,
                          onTab: widget.onTab,
                          trailing: _tabTrailing,
                        ),
                        _Eyebrow(
                          'PLAYLISTS',
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _MiniCircle(
                                key: const ValueKey('glass-playlists-add'),
                                icon: Icons.add_rounded,
                                label: 'Sound Library',
                                onTap: () => _openId('sound'),
                              ),
                              const SizedBox(width: 6),
                              _MiniCircle(
                                key: const ValueKey('glass-playlists-fold'),
                                icon: _listsOpen
                                    ? Icons.keyboard_arrow_down_rounded
                                    : Icons.keyboard_arrow_right_rounded,
                                label: _listsOpen ? 'Hide playlists' : 'Show playlists',
                                onTap: () => setState(() => _listsOpen = !_listsOpen),
                              ),
                            ],
                          ),
                        ),
                        AnimatedSize(
                          duration: const Duration(milliseconds: 240),
                          curve: Curves.easeOutCubic,
                          alignment: Alignment.topCenter,
                          child: _listsOpen
                              ? Column(
                                  children: [
                                    for (var i = 0; i < lists.length; i++)
                                      _PlaylistRow(
                                        key: ValueKey('glass-playlist-$i'),
                                        list: lists[i],
                                        index: i,
                                        onTap: () => widget.onPlaylist(lists[i]),
                                      ),
                                  ],
                                )
                              : const SizedBox(width: double.infinity),
                        ),
                        const _Eyebrow('PAGES'),
                        for (final d in _pageDests())
                          _Row(
                            key: ValueKey('glass-page-${d.id}'),
                            icon: d.icon,
                            label: d.title,
                            onTap: () => widget.onDest(d),
                          ),
                        const _Eyebrow('SETTINGS'),
                        for (final d in _settingDests())
                          _Row(
                            key: ValueKey('glass-setting-${d.id}'),
                            icon: d.icon,
                            label: d.title,
                            onTap: () => widget.onDest(d),
                          ),
                      ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 2, 14, 8),
            child: _Tap(
              key: const ValueKey('glass-night-row'),
              label: 'Night mode',
              onTap: _toggleNight,
              child: SizedBox(
                height: 40,
                child: Row(
                  children: [
                    IconlyIcon(
                        GlassSidebarPrefs.instance.night
                            ? Icons.dark_mode_outlined
                            : Icons.light_mode_outlined,
                        size: 19,
                        color: GS.ink2),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text('Night mode',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GS.t(15.5, FontWeight.w500, color: GS.ink2)),
                    ),
                    _Switch(on: GlassSidebarPrefs.instance.night),
                  ],
                ),
              ),
            ),
          ),
          if (widget.showPlayer)
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 6, 10, 10),
              child: GlassBlackWrap(
                child: _MiniPlayer(onOpen: widget.onPlayer, onMute: _toggleMute),
              ),
            )
          else
            const SizedBox(height: 10),
        ],
      ),
    );
  }

  Widget? _tabTrailing(int tab) {
    switch (tab) {
      case 1:
        return PlaybackSession.instance.playing
            ? const _Pill('LIVE', green: true)
            : null;
      case 2:
        final n = ContentStore.instance.library.length;
        return n > 0 ? _Pill('$n') : null;
      case 3:
        final n = CartBag.instance.cartCount;
        return n > 0 ? _Pill('$n in bag') : null;
      case 4:
        return NotifStore.instance.unreadCount > 0 ? const _Dot() : null;
    }
    return null;
  }

  // ── collapsed rail ──

  Widget _rail(BuildContext context, int active) {
    final lists = sidebarPlaylists(ContentStore.instance.library);
    final night = GlassSidebarPrefs.instance.night;
    final s = PlaybackSession.instance;
    final top = <Widget>[
      const SizedBox(height: 18),
      const _Logo(size: 44),
      const SizedBox(height: 14),
      _RailTip(
        label: 'Search',
        child: _Tap(
          key: const ValueKey('glass-rail-search'),
          label: 'Search',
          onTap: widget.onSearch ?? widget.onToggle ?? () {},
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: GS.field,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: GS.line),
            ),
            child: const IconlyIcon(Icons.search_rounded, color: GS.ink2, size: 20),
          ),
        ),
      ),
      const _RailRule(),
      for (final t in _tabs)
        _RailTab(
          key: ValueKey('glass-rail-tab-${t.tab}'),
          icon: t.icon,
          label: t.label,
          active: active == t.tab,
          onTap: () => widget.onTab(t.tab),
        ),
      const _RailRule(),
      for (var i = 0; i < lists.length; i++)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: _RailTip(
            label: lists[i].name,
            child: _Tap(
              key: ValueKey('glass-rail-playlist-$i'),
              label: lists[i].name,
              onTap: () => widget.onPlaylist(lists[i]),
              child: _Tile(index: i, size: 34),
            ),
          ),
        ),
      const SizedBox(height: 18),
    ];
    final bottom = <Widget>[
      _RailTip(
        label: 'Night mode',
        child: _Tap(
          key: const ValueKey('glass-rail-night'),
          label: 'Night mode',
          onTap: _toggleNight,
          child: SizedBox(
            width: 44,
            height: 40,
            child: IconlyIcon(
                night ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
                color: GS.ink2,
                size: 20),
          ),
        ),
      ),
      if (widget.showPlayer) ...[
      const _RailRule(),
      _RailTip(
        label: s.active && s.word != null ? s.word!.word : 'Play',
        child: _Tap(
          key: const ValueKey('glass-rail-player'),
          label: 'Player',
          onTap: widget.onPlayer,
          child: _Vinyl(size: 44, art: s.active ? s.artwork : ''),
        ),
      ),
      const SizedBox(height: 8),
      _RailTip(
        label: 'Volume',
        child: _Tap(
          key: const ValueKey('glass-rail-mute'),
          label: 'Mute',
          onTap: _toggleMute,
          child: SizedBox(
            width: 44,
            height: 36,
            child: IconlyIcon(
                s.volume > 0.01
                    ? Icons.volume_up_outlined
                    : Icons.volume_off_outlined,
                color: GS.ink2,
                size: 19),
          ),
        ),
      ),
      ],
      const SizedBox(height: 14),
    ];
    return Material(
      type: MaterialType.transparency,
      child: LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight),
            child: IntrinsicHeight(
              child: Column(
                children: [...top, const Spacer(), ...bottom],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ───────────────────────────── pieces ─────────────────────────────

class _Glass extends StatelessWidget {
  const _Glass({required this.night, required this.child});
  final bool night;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    const r = BorderRadius.all(Radius.circular(GS.radius));
    return ClipRRect(
      borderRadius: r,
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 28, sigmaY: 28),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOut,
          decoration: BoxDecoration(
            color: (night ? GS.glassDark : GS.glassLight)
                .withValues(alpha: night ? 0.9 : 0.86),
            borderRadius: r,
            border: Border.all(
                color: Colors.white.withValues(alpha: night ? 0.10 : 0.22)),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // The reel's soft green glow in the middle of the glass.
              IgnorePointer(
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 320),
                  opacity: night ? 0.55 : 0.8,
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: Alignment(0.0, 0.12),
                        radius: 0.8,
                        colors: [Color(0xB322C55E), Color(0x0022C55E)],
                      ),
                    ),
                  ),
                ),
              ),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

/// The sidebar's frosted glass, for other columns that must match it (the
/// tablet's right panel). Follows the sidebar's Night mode.
class GlassPanel extends StatelessWidget {
  const GlassPanel({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: GlassSidebarPrefs.instance,
        builder: (context, _) =>
            _Glass(night: GlassSidebarPrefs.instance.night, child: child),
      );
}

/// The crisp pure-black rounded wrapper the mini player sits in.
class GlassBlackWrap extends StatelessWidget {
  const GlassBlackWrap({super.key, required this.child, this.padding = EdgeInsets.zero});
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
        key: const ValueKey('glass-black-wrap'),
        padding: padding,
        decoration: BoxDecoration(
          color: const Color(0xFF000000),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0x24FFFFFF)),
          boxShadow: const [
            BoxShadow(color: Color(0x59000000), blurRadius: 18, offset: Offset(0, 6)),
          ],
        ),
        child: child,
      );
}

/// The sidebar's mini player, black-wrapped, for a column that shows the
/// player instead of the sidebar.
class GlassMiniPlayerCard extends StatefulWidget {
  const GlassMiniPlayerCard({super.key, required this.onOpen});
  final VoidCallback onOpen;
  @override
  State<GlassMiniPlayerCard> createState() => _GlassMiniPlayerCardState();
}

class _GlassMiniPlayerCardState extends State<GlassMiniPlayerCard> {
  double _last = 0.6;
  void _mute() {
    AppHaptics.selection();
    final s = PlaybackSession.instance;
    if (s.volume > 0.01) {
      _last = s.volume;
      s.setVolume01(0);
    } else {
      s.setVolume01(_last <= 0.01 ? 0.6 : _last);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: PlaybackSession.instance,
        builder: (context, _) => GlassBlackWrap(
          child: Material(
            type: MaterialType.transparency,
            child: _MiniPlayer(onOpen: widget.onOpen, onMute: _mute),
          ),
        ),
      );
}

class _Logo extends StatelessWidget {
  const _Logo({required this.size});
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        key: const ValueKey('glass-logo'),
        width: size,
        height: size,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.black,
          boxShadow: [
            BoxShadow(color: Color(0x40000000), blurRadius: 10, offset: Offset(0, 3)),
          ],
        ),
        // The real NowssB logo, never a stand-in mark.
        child: ClipOval(
          child: Image.asset(
            'assets/store/nowssb-store-mark.png',
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const SizedBox.shrink(),
          ),
        ),
      );
}

class _Chevron extends StatelessWidget {
  const _Chevron({super.key, required this.expanded, required this.onTap});
  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: expanded ? 'Collapse menu' : 'Expand menu',
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: Container(
            width: 28,
            height: 28,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(color: Color(0x40000000), blurRadius: 10, offset: Offset(0, 3)),
              ],
            ),
            child: AnimatedRotation(
              turns: expanded ? 0.5 : 0,
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOutCubic,
              child: const IconlyIcon(Icons.chevron_right_rounded,
                  size: 20, color: GS.knobInk),
            ),
          ),
        ),
      );
}

/// A tap target with the reel's soft pressed pill.
class _Tap extends StatefulWidget {
  const _Tap(
      {super.key, required this.child, required this.onTap, required this.label});
  final Widget child;
  final VoidCallback onTap;
  final String label;

  @override
  State<_Tap> createState() => _TapState();
}

class _TapState extends State<_Tap> {
  bool _down = false;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: widget.label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => setState(() => _down = true),
          onTapCancel: () => setState(() => _down = false),
          onTapUp: (_) => setState(() => _down = false),
          onTap: () {
            AppHaptics.selection();
            widget.onTap();
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            decoration: BoxDecoration(
              color: _down ? GS.press : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: widget.child,
          ),
        ),
      );
}

class _SearchField extends StatelessWidget {
  const _SearchField(
      {required this.controller, required this.autofocus, required this.onTune});
  final TextEditingController controller;
  final bool autofocus;
  final VoidCallback onTune;

  @override
  Widget build(BuildContext context) => Container(
        height: 46,
        decoration: BoxDecoration(
          color: GS.field,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: GS.line),
        ),
        padding: const EdgeInsets.only(left: 14, right: 4),
        child: Row(
          children: [
            const IconlyIcon(Icons.search_rounded, color: GS.ink2, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                key: const ValueKey('glass-sidebar-search'),
                controller: controller,
                autofocus: autofocus,
                cursorColor: GS.green,
                style: GS.t(15, FontWeight.w400),
                decoration: InputDecoration(
                  isDense: true,
                  border: InputBorder.none,
                  hintText: 'Search',
                  hintStyle: GS.t(15, FontWeight.w400, color: GS.muted),
                ),
              ),
            ),
            _Tap(
              label: 'Player Settings',
              onTap: onTune,
              child: const SizedBox(
                width: 36,
                height: 36,
                child: IconlyIcon(Icons.tune_rounded, color: GS.muted, size: 18),
              ),
            ),
          ],
        ),
      );
}

class _Eyebrow extends StatelessWidget {
  const _Eyebrow(this.text, {this.trailing});
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(26, 14, 16, 6),
        child: Row(
          children: [
            Expanded(
              child: Text(text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GS.t(10.5, FontWeight.w600, color: GS.faint, spacing: 1.8)),
            ),
            if (trailing != null) trailing!,
          ],
        ),
      );
}

class _MiniCircle extends StatelessWidget {
  const _MiniCircle(
      {super.key, required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            AppHaptics.selection();
            onTap();
          },
          child: Container(
            width: 26,
            height: 26,
            decoration: const BoxDecoration(color: GS.field, shape: BoxShape.circle),
            child: IconlyIcon(icon, size: 17, color: GS.ink2),
          ),
        ),
      );
}

const _rowH = 44.0;

/// MENU: the five tabs, with the green bar sliding to the active one.
class _MenuTabs extends StatelessWidget {
  const _MenuTabs(
      {required this.active, required this.onTab, required this.trailing});
  final int active;
  final void Function(int tab) onTab;
  final Widget? Function(int tab) trailing;

  @override
  Widget build(BuildContext context) {
    final i = _tabs.indexWhere((t) => t.tab == active);
    return Stack(
      children: [
        Column(
          children: [
            for (final t in _tabs)
              _Row(
                key: ValueKey('glass-tab-${t.tab}'),
                icon: t.icon,
                label: t.label,
                active: t.tab == active,
                trailing: trailing(t.tab),
                onTap: () => onTab(t.tab),
              ),
          ],
        ),
        if (i >= 0)
          AnimatedPositioned(
            key: const ValueKey('glass-active-bar'),
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            left: 0,
            top: i * _rowH + (_rowH - 24) / 2,
            child: Container(
              width: 3,
              height: 24,
              decoration: const BoxDecoration(
                color: GS.green,
                borderRadius: BorderRadius.horizontal(right: Radius.circular(3)),
                boxShadow: [BoxShadow(color: Color(0x8822C55E), blurRadius: 8)],
              ),
            ),
          ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
    this.trailing,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool active;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: _Tap(
          label: label,
          onTap: onTap,
          child: SizedBox(
            height: _rowH,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 10, 0),
              child: Row(
                children: [
                  IconlyIcon(icon, size: 20, color: active ? GS.ink : GS.ink2),
                  const SizedBox(width: 16),
                  Expanded(
                    child: AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 200),
                      style: GS.t(15.5, active ? FontWeight.w700 : FontWeight.w400,
                          color: active ? GS.ink : GS.ink2),
                      child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                  ),
                  if (trailing != null) ...[const SizedBox(width: 8), trailing!],
                ],
              ),
            ),
          ),
        ),
      );
}

class _Pill extends StatelessWidget {
  const _Pill(this.text, {this.green = false});
  final String text;
  final bool green;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(
          color: green ? GS.green : GS.field,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(text,
            maxLines: 1,
            style: GS.t(10.5, FontWeight.w700,
                color: green ? const Color(0xFF07210F) : GS.ink2,
                spacing: green ? 0.6 : 0.1)),
      );
}

class _Dot extends StatelessWidget {
  const _Dot();
  @override
  Widget build(BuildContext context) => Container(
        width: 7,
        height: 7,
        margin: const EdgeInsets.only(right: 4),
        decoration: const BoxDecoration(
          color: GS.green,
          shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: Color(0xAA22C55E), blurRadius: 6)],
        ),
      );
}

class _Tile extends StatelessWidget {
  const _Tile({required this.index, required this.size});
  final int index;
  final double size;

  @override
  Widget build(BuildContext context) {
    final i = index % _tileFills.length;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.28),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: _tileFills[i],
        ),
        boxShadow: [
          BoxShadow(
              color: _tileFills[i].last.withValues(alpha: 0.35),
              blurRadius: 8,
              offset: const Offset(0, 3)),
        ],
      ),
      child: IconlyIcon(_tileIcons[i], color: Colors.white, size: size * 0.5),
    );
  }
}

class _PlaylistRow extends StatelessWidget {
  const _PlaylistRow(
      {super.key, required this.list, required this.index, required this.onTap});
  final SoundPlaylist list;
  final int index;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = PlaybackSession.instance;
    final now = s.active && s.title == list.name;
    final n = list.trackCount;
    final words = n == 1 ? '1 word' : '$n words';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: _Tap(
        label: list.name,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 6, 10, 6),
          child: Row(
            children: [
              _Tile(index: index, size: 36),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(list.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GS.t(15, FontWeight.w600)),
                    const SizedBox(height: 1),
                    Text(now ? 'Now playing · $words' : '$words · Sound Library',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GS.t(11.5, FontWeight.w400,
                            color: now ? GS.green : GS.muted)),
                  ],
                ),
              ),
              if (now)
                const IconlyIcon(Icons.equalizer_rounded, color: GS.green, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _Switch extends StatelessWidget {
  const _Switch({required this.on});
  final bool on;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
        key: const ValueKey('glass-night-switch'),
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
        width: 46,
        height: 27,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: on ? GS.green : Colors.white.withValues(alpha: 0.28),
          borderRadius: BorderRadius.circular(14),
        ),
        alignment: on ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          width: 21,
          height: 21,
          decoration: const BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            boxShadow: [BoxShadow(color: Color(0x33000000), blurRadius: 4)],
          ),
        ),
      );
}

class _Vinyl extends StatelessWidget {
  const _Vinyl({required this.size, required this.art});
  final double size;
  final String art;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [Color(0xFF2A2A2E), Color(0xFF0B0B0D), Color(0xFF1E1E22), Color(0xFF0B0B0D)],
            stops: [0.2, 0.55, 0.8, 1],
          ),
          boxShadow: [BoxShadow(color: Color(0x55000000), blurRadius: 8, offset: Offset(0, 3))],
        ),
        alignment: Alignment.center,
        child: ClipOval(
          child: SizedBox(
            width: size * 0.42,
            height: size * 0.42,
            child: art.isEmpty
                ? const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        colors: [Color(0xFF1B1B1F), Color(0xFFF59E0B), Color(0xFFF97316)],
                        stops: [0.18, 0.22, 1],
                      ),
                    ),
                  )
                : TabletArt(art),
          ),
        ),
      );
}

class _MiniPlayer extends StatelessWidget {
  const _MiniPlayer({required this.onOpen, required this.onMute});
  final VoidCallback onOpen;
  final VoidCallback onMute;

  @override
  Widget build(BuildContext context) {
    final s = PlaybackSession.instance;
    final w = s.active ? s.word : null;
    final title = w?.word ?? "Today's words";
    final sub = w != null
        ? (s.title.isEmpty ? 'NowssB' : s.title)
        : 'Tap play to begin';
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _Tap(
            key: const ValueKey('glass-mini-player'),
            label: 'Open player',
            onTap: onOpen,
            child: Row(
              children: [
                _Vinyl(size: 46, art: s.active ? s.artwork : ''),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GS.t(16, FontWeight.w700)),
                      Text(sub,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GS.t(12.5, FontWeight.w400, color: GS.muted)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Semantics(
                  button: true,
                  label: s.playing ? 'Pause' : 'Play',
                  child: GestureDetector(
                    key: const ValueKey('glass-mini-play'),
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      AppHaptics.selection();
                      if (s.active) {
                        s.togglePlay();
                      } else {
                        onOpen();
                      }
                    },
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [BoxShadow(color: Color(0x33000000), blurRadius: 8, offset: Offset(0, 2))],
                      ),
                      child: IconlyIcon(
                          s.active && s.playing
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          color: GS.knobInk,
                          size: 22),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              GestureDetector(
                key: const ValueKey('glass-mute'),
                behavior: HitTestBehavior.opaque,
                onTap: onMute,
                child: SizedBox(
                  width: 28,
                  height: 28,
                  child: IconlyIcon(
                      s.volume > 0.01
                          ? Icons.volume_up_outlined
                          : Icons.volume_off_outlined,
                      size: 18,
                      color: GS.ink2),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(child: _Volume(value: s.volume, onChanged: s.setVolume01)),
              const SizedBox(width: 10),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onOpen,
                child: const SizedBox(
                  width: 28,
                  height: 28,
                  child: IconlyIcon(Icons.queue_music_rounded, size: 19, color: GS.ink2),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Volume extends StatelessWidget {
  const _Volume({required this.value, required this.onChanged});
  final double value;
  final Future<void> Function(double) onChanged;

  @override
  Widget build(BuildContext context) => SliderTheme(
        data: SliderThemeData(
          trackHeight: 3.5,
          activeTrackColor: GS.green,
          inactiveTrackColor: Colors.white.withValues(alpha: 0.25),
          thumbColor: Colors.white,
          overlayColor: GS.green.withValues(alpha: 0.18),
          thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8, elevation: 2),
          overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
          trackShape: const RoundedRectSliderTrackShape(),
        ),
        child: SizedBox(
          height: 28,
          child: Slider(
            key: const ValueKey('glass-volume'),
            value: value.clamp(0.0, 1.0),
            onChanged: (v) => onChanged(v),
          ),
        ),
      );
}

class _RailRule extends StatelessWidget {
  const _RailRule();
  @override
  Widget build(BuildContext context) => Container(
        width: 26,
        height: 1,
        margin: const EdgeInsets.symmetric(vertical: 14),
        color: GS.line,
      );
}

class _RailTip extends StatelessWidget {
  const _RailTip({required this.label, required this.child});
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => (Overlay.maybeOf(context) == null ||
          context.getInheritedWidgetOfExactType<_NoTips>() != null)
      // The tablet frame sits above the navigator's overlay; its own small
      // overlay would clip a tooltip, so the label is spoken instead.
      ? Semantics(tooltip: label, child: child)
      : Tooltip(
        message: label,
        preferBelow: false,
        verticalOffset: 0,
        margin: const EdgeInsets.only(left: 70),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: GS.tip,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: GS.line),
        ),
        textStyle: GS.t(13, FontWeight.w500),
        child: child,
      );
}

class _RailTab extends StatelessWidget {
  const _RailTab({
    super.key,
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 46,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned(
              left: 0,
              top: 11,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 240),
                opacity: active ? 1 : 0,
                child: Container(
                  width: 3,
                  height: 24,
                  decoration: const BoxDecoration(
                    color: GS.green,
                    borderRadius: BorderRadius.horizontal(right: Radius.circular(3)),
                    boxShadow: [BoxShadow(color: Color(0x8822C55E), blurRadius: 8)],
                  ),
                ),
              ),
            ),
            _RailTip(
              label: label,
              child: _Tap(
                label: label,
                onTap: onTap,
                child: SizedBox(
                  width: 44,
                  height: 40,
                  child: IconlyIcon(icon, size: 21, color: active ? GS.ink : GS.ink2),
                ),
              ),
            ),
          ],
        ),
      );
}

/// The tablet frame sits above the navigator, so the sidebar brings its own
/// overlay for the search field (text selection) and keeps it in step with
/// the frame's rebuilds.
class GlassOverlayHost extends StatefulWidget {
  const GlassOverlayHost({super.key, required this.child});
  final Widget child;

  @override
  State<GlassOverlayHost> createState() => _GlassOverlayHostState();
}

class _GlassOverlayHostState extends State<GlassOverlayHost> {
  late final OverlayEntry _entry =
      OverlayEntry(builder: (_) => _NoTips(child: widget.child));

  @override
  void didUpdateWidget(GlassOverlayHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    _entry.markNeedsBuild();
  }

  @override
  Widget build(BuildContext context) =>
      Overlay(clipBehavior: Clip.none, initialEntries: [_entry]);
}

class _NoTips extends InheritedWidget {
  const _NoTips({required super.child});
  @override
  bool updateShouldNotify(_NoTips oldWidget) => false;
}
