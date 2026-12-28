/// Tablet shell chrome laid out from Instagram DaAvTqiDEq5 slide 7:
/// a light dotted canvas, a left list sidebar of pale rows (the selected
/// row a white pill), no dark purple top bar, and the compact moss mini
/// player in the bottom-right corner.
library;

import 'package:flutter/material.dart';

import '../data/app_haptics.dart';
import '../data/content.dart';
import '../screens/app_settings.dart';
import '../screens/my_routine.dart';
import '../screens/notifications_sheet.dart';
import '../screens/practice_player.dart';
import '../screens/weather/weather_screen.dart';
import 'nav_shell.dart';
import '../data/playback_session.dart';
import '../screens/mini_expand_page.dart';
import '../widgets/mini_player_pill.dart';
import '../widgets/nowssb_logo.dart';
import '../widgets/unique_orb.dart';
import '../screens/explore_concepts.dart';
import 'tablet_daav_pages.dart';
import 'tablet_frame.dart' show TabletShellGate;

class TabletDbLiqShell extends StatelessWidget {
  const TabletDbLiqShell({
    super.key,
    required this.navigatorKey,
    required this.activeTab,
    required this.child,
  });

  final GlobalKey<NavigatorState> navigatorKey;
  final int activeTab;
  final Widget child;

  void _goTab(int tab) {
    AppHaptics.selection();
    final nav = navigatorKey.currentState;
    if (nav != null) {
      nav.popUntil((r) => r.isFirst);
    }
    final ctx = nav?.context;
    if (ctx != null) {
      NavScope.goTo(ctx, tab);
    }
  }

  void _push(Widget page) {
    AppHaptics.selection();
    final nav = navigatorKey.currentState;
    if (nav == null) return;
    nav.popUntil((r) => r.isFirst);
    nav.push(MaterialPageRoute<void>(builder: (_) => page));
  }

  void _openPlayer() {
    AppHaptics.selection();
    final nav = navigatorKey.currentState;
    if (nav == null) return;
    final words = ContentStore.instance.library;
    if (words.isEmpty) {
      _goTab(1);
      return;
    }
    nav.push(
      MaterialPageRoute<void>(
        builder: (_) => PracticePlayerScreen(
          words: words.take(12).toList(),
          title: 'NowssB Player',
          showIntro: false,
        ),
      ),
    );
  }

  void _openNotifications() {
    AppHaptics.selection();
    final ctx = navigatorKey.currentContext;
    if (ctx != null) {
      showNotificationsSheet(ctx);
    }
  }

  void _onBottomLeftTap() {
    AppHaptics.selection();
    final nav = navigatorKey.currentState;
    if (nav != null && nav.canPop()) {
      nav.pop();
      return;
    }
    _push(const AppSettingsScreen());
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final topPad = mq.padding.top;
    final botPad = mq.padding.bottom;
    final railW = mq.size.width >= 1100 ? 228.0 : 164.0;

    final inner = mq.copyWith(
      size: Size(
        (mq.size.width - railW).clamp(320.0, double.infinity),
        (mq.size.height - topPad - botPad).clamp(320.0, double.infinity),
      ),
      padding: EdgeInsets.zero,
      viewPadding: EdgeInsets.zero,
    );

    return Material(
      color: const Color(0xFFE7E8EB),
      textStyle: const TextStyle(fontFamily: 'DM Sans', color: Color(0xFF1C1D21)),
      child: DefaultTextStyle(
        style: const TextStyle(fontFamily: 'DM Sans',
          color: Color(0xFF1C1D21),
          decoration: TextDecoration.none,
        ),
        child: Stack(
        fit: StackFit.expand,
        children: [
          const Positioned.fill(
            child: ColoredBox(color: Color(0xFFE7E8EB)),
          ),
          const Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _DotMatrixCanvasPainter()),
            ),
          ),
          Padding(
            padding: EdgeInsets.only(top: topPad, bottom: botPad),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: railW,
                  child: _DaavSidebar(
                    activeTab: activeTab,
                    onTab: _goTab,
                    onRoutine: () => _push(const MyRoutineScreen()),
                    onWeather: () => _push(const WeatherScreen()),
                    onExplore: () => _push(const ExploreConceptsPage()),
                    onSettings: _onBottomLeftTap,
                    onPlayer: _openPlayer,
                  ),
                ),
                Expanded(
                  key: const ValueKey('tablet-centre'),
                  child: MediaQuery(
                    data: inner,
                    child: ListenableBuilder(
                      listenable: Listenable.merge([
                        TabletShellGate.observer.top,
                        TabletShellGate.tab,
                      ]),
                      builder: (context, _) {
                        final top = TabletShellGate.observer.top.value;
                        final nav = navigatorKey.currentState;
                        final atRoot = (nav == null || !nav.canPop()) &&
                            (top == null ||
                                TabletShellGate.shellRoute == null ||
                                identical(top, TabletShellGate.shellRoute));
                        return Stack(
                          fit: StackFit.expand,
                          children: [
                            Offstage(offstage: atRoot, child: child),
                            if (atRoot)
                              Positioned.fill(
                                child: ColoredBox(
                                  color: const Color(0xFFE7E8EB),
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      const CustomPaint(
                                          painter: _DotMatrixCanvasPainter()),
                                      Column(
                                        children: [
                                          _DaavTopBar(
                                            onSearch: () => _goTab(2),
                                            onBell: _openNotifications,
                                            onPlayer: _openPlayer,
                                          ),
                                          Expanded(
                                            child: TabletDaavPages(
                                              tab: TabletShellGate.tab.value,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            right: 16,
            bottom: 16 + botPad,
            child: const _TabletMossMiniPlayer(),
          ),
        ],
      ),
      ),
    );
  }
}

class _DaavTopBar extends StatelessWidget {
  const _DaavTopBar({
    required this.onSearch,
    required this.onBell,
    required this.onPlayer,
  });

  final VoidCallback onSearch;
  final VoidCallback onBell;
  final VoidCallback onPlayer;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
        child: Row(
          children: [
            const Spacer(),
            _RoundIcon(
              key: const ValueKey('tablet-search-btn'),
              icon: Icons.search_rounded,
              tooltip: 'Search words',
              onTap: onSearch,
            ),
            const SizedBox(width: 8),
            _RoundIcon(
              key: const ValueKey('tablet-headset-btn'),
              icon: Icons.headphones_rounded,
              tooltip: 'Open Player',
              onTap: onPlayer,
            ),
            const SizedBox(width: 8),
            _RoundIcon(
              key: const ValueKey('tablet-bell-btn'),
              icon: Icons.notifications_none_rounded,
              tooltip: 'Notifications',
              onTap: onBell,
            ),
          ],
        ),
      ),
    );
  }
}

class _RoundIcon extends StatelessWidget {
  const _RoundIcon({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: tooltip,
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: const Color(0xCCFFFFFF),
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xE6FFFFFF)),
          ),
          child: Icon(icon, size: 18, color: const Color(0xFF2A2D33)),
        ),
      ),
    );
  }
}

class _DaavSidebar extends StatelessWidget {
  const _DaavSidebar({
    required this.activeTab,
    required this.onTab,
    required this.onRoutine,
    required this.onWeather,
    required this.onExplore,
    required this.onSettings,
    required this.onPlayer,
  });

  final int activeTab;
  final void Function(int tab) onTab;
  final VoidCallback onRoutine;
  final VoidCallback onWeather;
  final VoidCallback onExplore;
  final VoidCallback onSettings;
  final VoidCallback onPlayer;

  @override
  Widget build(BuildContext context) {
    final words = ContentStore.instance.library.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 14, 8, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GestureDetector(
            key: const ValueKey('tablet-brand-mark'),
            onTap: () => onTab(0),
            child: Row(
              children: [
                // The real NowssB wordmark from the phone Home header
                // (N, the headphones globe, the seated figure, ssB).
                const Flexible(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: NowssBLogo(height: 26, color: Color(0xFF1A1A1A)),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Expanded(
            child: ListView(
              key: const ValueKey('tablet-top-nav'),
              padding: EdgeInsets.zero,
              children: [
                Column(
                  key: const ValueKey('tablet-icon-rail'),
                  children: [
                    _SideRow(
                      id: 'home',
                      icon: Icons.home_outlined,
                      orb: OrbSlots.dockHome,
                      label: 'Home',
                      active: activeTab == 0,
                      onTap: () => onTab(0),
                    ),
                    _SideRow(
                      id: 'practice',
                      icon: Icons.circle_outlined,
                      orb: OrbSlots.dockPractice,
                      label: 'Practice',
                      active: activeTab == 1,
                      onTap: () => onTab(1),
                    ),
                    _SideRow(
                      id: 'library',
                      icon: Icons.library_music_outlined,
                      orb: OrbSlots.dockLibrary,
                      label: 'Library',
                      trailing: words == 0 ? null : '$words',
                      active: activeTab == 2,
                      onTap: () => onTab(2),
                    ),
                    _SideRow(
                      id: 'store',
                      icon: Icons.shopping_bag_outlined,
                      orb: OrbSlots.dockStore,
                      label: 'Store',
                      active: activeTab == 3,
                      onTap: () => onTab(3),
                    ),
                    _SideRow(
                      id: 'profile',
                      icon: Icons.person_outline_rounded,
                      orb: OrbSlots.dockProfile,
                      label: 'Profile',
                      active: activeTab == 4,
                      onTap: () => onTab(4),
                    ),
                    const SizedBox(height: 8),
                    _SideRow(
                      id: 'routine',
                      icon: Icons.schedule_rounded,
                      orb: OrbVariant.roseRing,
                      label: 'My routine',
                      active: false,
                      onTap: onRoutine,
                    ),
                    _SideRow(
                      id: 'weather',
                      icon: Icons.wb_cloudy_outlined,
                      orb: OrbVariant.sapphireCyan,
                      label: 'Weather',
                      active: false,
                      onTap: onWeather,
                    ),
                    _SideRow(
                      id: 'explore',
                      icon: Icons.explore_outlined,
                      orb: OrbVariant.indigoAurora,
                      label: 'Explore',
                      active: false,
                      onTap: onExplore,
                    ),
                    _SideRow(
                      id: 'player',
                      icon: Icons.play_arrow_rounded,
                      orb: OrbSlots.morning,
                      label: 'Player',
                      active: false,
                      onTap: onPlayer,
                    ),
                  ],
                ),
              ],
            ),
          ),
          _SideRow(
            id: 'settings',
            key: const ValueKey('tablet-bottom-action'),
            icon: Icons.settings_outlined,
            orb: OrbVariant.champagnePearl,
            label: 'Settings',
            active: false,
            onTap: onSettings,
          ),
        ],
      ),
    );
  }
}

class _SideRow extends StatelessWidget {
  const _SideRow({
    super.key,
    required this.id,
    required this.icon,
    required this.orb,
    required this.label,
    required this.active,
    required this.onTap,
    this.trailing,
  });

  final String id;
  final IconData icon;
  final OrbVariant orb;
  final String label;
  final bool active;
  final VoidCallback onTap;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: active ? const Color(0xF2FFFFFF) : const Color(0x59FFFFFF),
        borderRadius: BorderRadius.circular(16),
        elevation: active ? 2 : 0,
        shadowColor: const Color(0x22000000),
        child: InkWell(
          key: ValueKey('tablet-side-$id'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            child: Row(
              children: [
                SizedBox(
                  width: 24,
                  height: 24,
                  child: ClipOval(child: UniqueOrb(variant: orb, moving: false)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontFamily: 'DM Sans',
                      color: const Color(0xFF1C1D21),
                      fontSize: 14,
                      fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ),
                if (trailing != null)
                  Text(
                    trailing!,
                    style: const TextStyle(fontFamily: 'DM Sans', 
                      color: Color(0xFF8B8E96),
                      fontSize: 12,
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

class _DotMatrixCanvasPainter extends CustomPainter {
  const _DotMatrixCanvasPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0x14000000);
    const step = 14.0;
    for (double y = 8; y < size.height; y += step) {
      for (double x = 8; x < size.width; x += step) {
        canvas.drawCircle(Offset(x, y), 0.7, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _TabletMossMiniPlayer extends StatelessWidget {
  const _TabletMossMiniPlayer();

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: PlaybackSession.instance,
      builder: (context, _) {
        if (!PlaybackSession.instance.showPill) {
          return const SizedBox.shrink();
        }
        return MiniPlayerPill(
          moss: true,
          key: const ValueKey('tablet-mini-player'),
          onOpen: () {
            final box = context.findRenderObject() as RenderBox?;
            final anchor = (box != null && box.hasSize)
                ? box.localToGlobal(Offset.zero) & box.size
                : null;
            openMiniPlayerExpand(context, anchor: anchor);
          },
        );
      },
    );
  }
}

