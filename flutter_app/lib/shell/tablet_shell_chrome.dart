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
                      // Left vertical floating icon rail (Slides 1 & 3)
                      SizedBox(
                        width: railW,
                        child: Column(
                          children: [
                            const Spacer(),
                            ClipRRect(
                              key: const ValueKey('tablet-icon-rail'),
                              borderRadius: BorderRadius.circular(999),
                              child: BackdropFilter(
                                filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                                child: Container(
                                  width: 50,
                                  padding: const EdgeInsets.symmetric(vertical: 6),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(999),
                                    color: const Color(0xCC111117),
                                    border: Border.all(
                                      color: Colors.white.withValues(alpha: 0.08),
                                    ),
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      // Royal-blue top action circle (Slides 1 & 3)
                                      _RailCircleButton(
                                        icon: Icons.arrow_back_rounded,
                                        bg: const Color(0xFF1D64F2),
                                        fg: Colors.white,
                                        tooltip: 'Player',
                                        onTap: _openPlayer,
                                      ),
                                      const SizedBox(height: 6),
                                      _RailCircleButton(
                                        icon: Icons.grid_view_rounded,
                                        bg: activeTab == 0
                                            ? Colors.white
                                            : Colors.transparent,
                                        fg: activeTab == 0
                                            ? const Color(0xFF0A0A0E)
                                            : Colors.white.withValues(alpha: 0.72),
                                        tooltip: 'Home',
                                        onTap: () => _goTab(0),
                                      ),
                                      const SizedBox(height: 4),
                                      _RailCircleButton(
                                        icon: Icons.bar_chart_rounded,
                                        bg: activeTab == 1
                                            ? Colors.white
                                            : Colors.transparent,
                                        fg: activeTab == 1
                                            ? const Color(0xFF0A0A0E)
                                            : Colors.white.withValues(alpha: 0.72),
                                        tooltip: 'Practice',
                                        onTap: () => _goTab(1),
                                      ),
                                      const SizedBox(height: 4),
                                      _RailCircleButton(
                                        icon: Icons.explore_outlined,
                                        bg: activeTab == 2
                                            ? Colors.white
                                            : Colors.transparent,
                                        fg: activeTab == 2
                                            ? const Color(0xFF0A0A0E)
                                            : Colors.white.withValues(alpha: 0.72),
                                        tooltip: 'Sound Library',
                                        onTap: () => _goTab(2),
                                      ),
                                      const SizedBox(height: 4),
                                      _RailCircleButton(
                                        icon: Icons.bolt_outlined,
                                        bg: activeTab == 3
                                            ? Colors.white
                                            : Colors.transparent,
                                        fg: activeTab == 3
                                            ? const Color(0xFF0A0A0E)
                                            : Colors.white.withValues(alpha: 0.72),
                                        tooltip: 'Store',
                                        onTap: () => _goTab(3),
                                      ),
                                      const SizedBox(height: 4),
                                      _RailCircleButton(
                                        icon: Icons.water_drop_outlined,
                                        bg: Colors.transparent,
                                        fg: Colors.white.withValues(alpha: 0.72),
                                        tooltip: 'Routines',
                                        onTap: () => _push(const MyRoutineScreen()),
                                      ),
                                      const SizedBox(height: 4),
                                      _RailCircleButton(
                                        icon: Icons.person_outline_rounded,
                                        bg: activeTab == 4
                                            ? Colors.white
                                            : Colors.transparent,
                                        fg: activeTab == 4
                                            ? const Color(0xFF0A0A0E)
                                            : Colors.white.withValues(alpha: 0.72),
                                        tooltip: 'Profile',
                                        onTap: () => _goTab(4),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const Spacer(),
                            // Bottom-left standalone dark circle button (Slides 1 & 3)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 16),
                              child: GestureDetector(
                                key: const ValueKey('tablet-bottom-action'),
                                onTap: _onBottomLeftTap,
                                child: Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: const Color(0xFF13131A),
                                    border: Border.all(
                                      color: Colors.white.withValues(alpha: 0.1),
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: Icon(
                                    Icons.undo_rounded,
                                    size: 18,
                                    color: Colors.white.withValues(alpha: 0.8),
                                  ),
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
