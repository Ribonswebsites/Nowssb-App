/// DbLiqvgDL5F Tablet Shell Chrome — deep OLED dot-matrix canvas, indigo top
/// glow, top horizontal nav bar with white active pill, and floating left
/// vertical icon rail (royal-blue top action + white active circle + outline
/// icons + bottom-left back/settings button).
library;

import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../data/app_haptics.dart';
import '../data/content.dart';
import '../screens/app_settings.dart';
import '../screens/my_routine.dart';
import '../screens/notifications_sheet.dart';
import '../screens/practice_player.dart';
import '../screens/ultra/ultra_quotes.dart';
import 'nav_shell.dart';
import '../data/playback_session.dart';
import '../screens/mini_expand_page.dart';
import '../widgets/mini_player_pill.dart';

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
    const headerH = 60.0;
    const railW = 68.0;

    final inner = mq.copyWith(
      size: Size(
        (mq.size.width - railW).clamp(320.0, double.infinity),
        (mq.size.height - topPad - botPad - headerH).clamp(320.0, double.infinity),
      ),
      padding: EdgeInsets.zero,
      viewPadding: EdgeInsets.zero,
    );

    return Material(
      color: const Color(0xFF06060A),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Deep OLED dot-matrix grid + top ambient indigo-violet radial glow
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Color(0xFF06060A),
                gradient: RadialGradient(
                  center: Alignment(0.18, -1.05),
                  radius: 1.15,
                  colors: [
                    Color(0xFF3A18C4),
                    Color(0xFF1F0C6E),
                    Color(0xFF0B071C),
                    Color(0xFF06060A),
                  ],
                  stops: [0.0, 0.28, 0.56, 1.0],
                ),
              ),
            ),
          ),
          const Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _DotMatrixCanvasPainter()),
            ),
          ),


          // Main Shell Layout: Top Header + (Left Icon Rail | Content Stage)
          Padding(
            padding: EdgeInsets.only(top: topPad, bottom: botPad),
            child: Column(
              children: [
                // ── TOP HEADER BAR (Slides 1 & 9) ─────────────────────────
                SizedBox(
                  height: headerH,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Row(
                      children: [
                        // Brand logo circle (top-left)
                        GestureDetector(
                          key: const ValueKey('tablet-brand-mark'),
                          onTap: () => _goTab(0),
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: const Color(0xFF13131A),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.12),
                              ),
                            ),
                            alignment: Alignment.center,
                            child: const Icon(
                              Icons.graphic_eq_rounded,
                              size: 19,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),

                        // Center horizontal nav pills
                        Expanded(
                          child: Center(
                            child: SingleChildScrollView(
                              key: const ValueKey('tablet-top-nav'),
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _TopNavPill(
                                    label: 'Home',
                                    active: activeTab == 0,
                                    onTap: () => _goTab(0),
                                  ),
                                  _TopNavPill(
                                    label: 'Practice',
                                    active: activeTab == 1,
                                    onTap: () => _goTab(1),
                                  ),
                                  _TopNavPill(
                                    label: 'Sound Library',
                                    active: activeTab == 2,
                                    onTap: () => _goTab(2),
                                  ),
                                  _TopNavPill(
                                    label: 'Store',
                                    active: activeTab == 3,
                                    onTap: () => _goTab(3),
                                  ),
                                  _TopNavPill(
                                    label: 'Routines',
                                    active: false,
                                    onTap: () => _push(const MyRoutineScreen()),
                                  ),
                                  _TopNavPill(
                                    label: 'Quotes',
                                    active: false,
                                    onTap: () => _push(const UltraQuotesPage()),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),

                        // Top-right Headphones + Notifications Bell (Slide 9)
                        _HeaderGlassCircle(
                          key: const ValueKey('tablet-headset-btn'),
                          icon: Icons.headphones_rounded,
                          tooltip: 'Open Player',
                          onTap: _openPlayer,
                        ),
                        const SizedBox(width: 8),
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            _HeaderGlassCircle(
                              key: const ValueKey('tablet-bell-btn'),
                              icon: Icons.notifications_none_rounded,
                              tooltip: 'Notifications',
                              onTap: _openNotifications,
                            ),
                            Positioned(
                              right: -1,
                              top: -1,
                              child: Container(
                                width: 16,
                                height: 16,
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Color(0xFFFF2D20),
                                ),
                                alignment: Alignment.center,
                                child: const Text(
                                  '2',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                // ── BODY: LEFT FLOATING ICON RAIL + MAIN STAGE ────────────
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Left sidebar of the tab, dot-to-dot from Instagram
                      // DWmR_wUAvmN: separate floating circles, pale glass
                      // with a thin dark glyph, the active one a black disc
                      // with a white ring. No shared capsule.
                      SizedBox(
                        width: railW,
                        child: Column(
                          children: [
                            const Spacer(),
                            Column(
                              key: const ValueKey('tablet-icon-rail'),
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _DwmrRailCircle(
                                  tooltip: 'Player',
                                  active: false,
                                  onTap: _openPlayer,
                                  child: const Icon(
                                    Icons.play_arrow_outlined,
                                    size: 20,
                                    color: Color(0xFF2A2D33),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                _DwmrRailCircle(
                                  tooltip: 'Home',
                                  active: activeTab == 0,
                                  onTap: () => _goTab(0),
                                  child: Icon(
                                    Icons.home_outlined,
                                    size: 18,
                                    color: activeTab == 0
                                        ? Colors.white
                                        : const Color(0xFF2A2D33),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                _DwmrRailCircle(
                                  tooltip: 'Practice',
                                  active: activeTab == 1,
                                  onTap: () => _goTab(1),
                                  child: Icon(
                                    Icons.circle_outlined,
                                    size: 18,
                                    color: activeTab == 1
                                        ? Colors.white
                                        : const Color(0xFF2A2D33),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                _DwmrRailCircle(
                                  tooltip: 'Sound Library',
                                  active: activeTab == 2,
                                  onTap: () => _goTab(2),
                                  child: Icon(
                                    Icons.crop_square_rounded,
                                    size: 18,
                                    color: activeTab == 2
                                        ? Colors.white
                                        : const Color(0xFF2A2D33),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                _DwmrRailCircle(
                                  tooltip: 'Store',
                                  active: activeTab == 3,
                                  onTap: () => _goTab(3),
                                  child: Icon(
                                    Icons.grid_view_rounded,
                                    size: 16,
                                    color: activeTab == 3
                                        ? Colors.white
                                        : const Color(0xFF2A2D33),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                _DwmrRailCircle(
                                  tooltip: 'Profile',
                                  active: activeTab == 4,
                                  onTap: () => _goTab(4),
                                  child: Icon(
                                    Icons.person_outline_rounded,
                                    size: 18,
                                    color: activeTab == 4
                                        ? Colors.white
                                        : const Color(0xFF2A2D33),
                                  ),
                                ),
                              ],
                            ),
                            const Spacer(),
                            Padding(
                              padding: const EdgeInsets.only(bottom: 16),
                              child: _DwmrRailCircle(
                                key: const ValueKey('tablet-bottom-action'),
                                tooltip: 'Back',
                                active: false,
                                onTap: _onBottomLeftTap,
                                child: const Icon(
                                  Icons.undo_rounded,
                                  size: 16,
                                  color: Color(0xFF2A2D33),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Main viewport
                      Expanded(
                        key: const ValueKey('tablet-centre'),
                        child: MediaQuery(
                          data: inner,
                          child: child,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          Positioned(
            right: 18,
            bottom: 22 + botPad,
            child: const _TabletMossMiniPlayer(),
          ),
        ],
      ),
    );
  }
}

class _TopNavPill extends StatelessWidget {
  const _TopNavPill({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: active ? Colors.white : Colors.transparent,
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active
                ? const Color(0xFF0A0A0E)
                : Colors.white.withValues(alpha: 0.7),
            fontSize: 13,
            fontWeight: active ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ),
    );
  }
}

class _HeaderGlassCircle extends StatelessWidget {
  const _HeaderGlassCircle({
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
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: 0.08),
            border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: 18, color: Colors.white),
        ),
      ),
    );
  }
}

class _RailCircleButton extends StatelessWidget {
  const _RailCircleButton({
    required this.icon,
    required this.bg,
    required this.fg,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final Color bg;
  final Color fg;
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
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: bg,
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: 18, color: fg),
        ),
      ),
    );
  }
}

class _DotMatrixCanvasPainter extends CustomPainter {
  const _DotMatrixCanvasPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0x18FFFFFF);
    const step = 16.0;
    for (double y = 8; y < size.height; y += step) {
      for (double x = 8; x < size.width; x += step) {
        canvas.drawCircle(Offset(x, y), 0.75, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}


/// Floating circle from the DWmR_wUAvmN left rail.
class _DwmrRailCircle extends StatelessWidget {
  const _DwmrRailCircle({
    super.key,
    required this.tooltip,
    required this.active,
    required this.onTap,
    required this.child,
  });

  final String tooltip;
  final bool active;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: tooltip,
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 42,
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: active ? const Color(0xFF0B0B0D) : const Color(0xE6F3F4F6),
            border: Border.all(
              color: active ? const Color(0xFFF7F7F8) : const Color(0x66FFFFFF),
              width: active ? 2 : 1,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x22000000),
                blurRadius: 10,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: active
              ? Container(
                  width: 30,
                  height: 30,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xE6FFFFFF), width: 1.4),
                  ),
                  child: child,
                )
              : child,
        ),
      ),
    );
  }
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
