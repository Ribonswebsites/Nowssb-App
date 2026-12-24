/// NowssB Player Pre-Entry Screen.
///
/// Shown before entering the Practice Player so the user can choose a focus
/// orb (Calm, Clarity, Evening), review today's real Daily Goal progress, jump
/// directly to Routine, or enter the Player.
library;

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/app_haptics.dart';
import '../data/firebase.dart';
import '../data/practice_progress.dart';
import '../shell/nav_shell.dart';
import '../widgets/home_menu_drawer.dart';
import 'my_routine.dart';

/// Focus modes represented by the three luminous frosted glass orbs.
enum PlayerEntryFocus {
  calm(
    id: 'calm',
    label: 'Calm',
    asset: 'assets/player_entry/orb_calm.png',
    loopAsset: 'assets/player_entry/orb_calm_loop.mp4',
    glowColor: Color(0xFFE86C51),
    rimColor: Color(0xFFF6A08C),
  ),
  clarity(
    id: 'clarity',
    label: 'Clarity',
    asset: 'assets/player_entry/orb_clarity.png',
    loopAsset: 'assets/player_entry/orb_clarity_loop.mp4',
    glowColor: Color(0xFF8C92EB),
    rimColor: Color(0xFFBFC4FA),
  ),
  evening(
    id: 'evening',
    label: 'Evening',
    asset: 'assets/player_entry/orb_evening.png',
    loopAsset: 'assets/player_entry/orb_evening_loop.mp4',
    glowColor: Color(0xFF42B5C4),
    rimColor: Color(0xFF8BE0EB),
  );

  const PlayerEntryFocus({
    required this.id,
    required this.label,
    required this.asset,
    required this.loopAsset,
    required this.glowColor,
    required this.rimColor,
  });

  final String id;
  final String label;
  final String asset;
  final String loopAsset;
  final Color glowColor;
  final Color rimColor;
}

class PlayerPreEntryScreen extends StatefulWidget {
  const PlayerPreEntryScreen({
    super.key,
    required this.onEnterPlayer,
    this.onOpenRoutine,
    this.onOpenReminder,
    this.onOpenMenu,
    this.onSelectFocus,
    this.onBack,
    this.userNameOverride,
    this.completedTodayOverride,
    this.dailyGoalOverride,
  });

  /// Enters the Practice Player directly.
  final VoidCallback onEnterPlayer;

  /// Opens My Routine. Defaults to pushing [MyRoutineScreen].
  final VoidCallback? onOpenRoutine;

  /// Opens Routine / Reminder setup. Defaults to pushing [MyRoutineScreen].
  final VoidCallback? onOpenReminder;

  /// Opens the app hamburger menu drawer. Defaults to [showHomeMenuDrawer].
  final VoidCallback? onOpenMenu;

  /// Called when the user taps one of the 3 focus orbs (Calm, Clarity, Evening).
  final void Function(PlayerEntryFocus focus)? onSelectFocus;

  /// Optional back action.
  final VoidCallback? onBack;

  /// Optional overrides (primarily for deterministic widget tests / previews).
  final String? userNameOverride;
  final int? completedTodayOverride;
  final int? dailyGoalOverride;

  @override
  State<PlayerPreEntryScreen> createState() => _PlayerPreEntryScreenState();
}

class _PlayerPreEntryScreenState extends State<PlayerPreEntryScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ambientCtrl;
  PlayerEntryFocus? _selectedFocus;

  /// The name saved on the Profile / first-setup screen (`nowssb_name`).
  String? _profileName;

  @override
  void initState() {
    super.initState();
    unawaited(_loadProfileName());
    _ambientCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat();
    PracticeProgress.instance.addListener(_onProgress);
    unawaited(PracticeProgress.instance.start());
  }

  @override
  void dispose() {
    PracticeProgress.instance.removeListener(_onProgress);
    _ambientCtrl.dispose();
    super.dispose();
  }

  void _onProgress() {
    if (mounted) setState(() {});
  }

  Future<void> _loadProfileName() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString('nowssb_name')?.trim() ?? '';
      if (saved.isNotEmpty && mounted) {
        setState(() => _profileName = saved);
      }
    } catch (_) {}
  }

  /// Real first name: an explicit override, then the name saved on Profile,
  /// then the signed-in account name. Null when signed out / no name, in
  /// which case the greeting falls back to "Welcome back / Ready to practise".
  String? _resolveFirstName() {
    final override = _firstToken(widget.userNameOverride);
    if (override != null) return override;
    final profile = _firstToken(_profileName);
    if (profile != null) return profile;
    try {
      if (NwsbFirebase.ready) {
        return _firstToken(FirebaseAuth.instance.currentUser?.displayName);
      }
    } catch (_) {}
    return null;
  }

  String? _firstToken(String? name) {
    final t = name?.trim() ?? '';
    if (t.isEmpty) return null;
    final first = t.split(RegExp(r'\s+')).first;
    // Never greet with a studio / placeholder label or an email address.
    final lower = first.toLowerCase();
    if (lower.contains('pixelskits') ||
        lower.contains('pixelkits') ||
        first.contains('@') ||
        lower == 'there' ||
        lower == 'practitioner' ||
        lower == 'user' ||
        lower == 'guest') {
      return null;
    }
    return first;
  }

  int get _dailyGoal =>
      (widget.dailyGoalOverride ?? PracticeProgress.dailyPracticeGoal)
          .clamp(1, 20);

  int get _completedToday =>
      (widget.completedTodayOverride ?? PracticeProgress.instance.todaySessions)
          .clamp(0, 99);

  void _handleOpenRoutine() {
    AppHaptics.light();
    if (widget.onOpenRoutine != null) {
      widget.onOpenRoutine!();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const MyRoutineScreen()),
    );
  }

  void _handleOpenReminder() {
    AppHaptics.light();
    if (widget.onOpenReminder != null) {
      widget.onOpenReminder!();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const MyRoutineScreen()),
    );
  }

  void _handleOpenMenu() {
    AppHaptics.light();
    if (widget.onOpenMenu != null) {
      widget.onOpenMenu!();
      return;
    }
    final navScope = context.dependOnInheritedWidgetOfExactType<NavScope>();
    showHomeMenuDrawer(
      context,
      goTab: (tab) {
        if (navScope != null) {
          Navigator.of(context).popUntil((r) => r.isFirst);
          navScope.go(tab);
        } else {
          Navigator.of(context).maybePop();
        }
      },
    );
  }

  void _handleOrbTap(PlayerEntryFocus focus) {
    AppHaptics.light();
    setState(() => _selectedFocus = focus);
    if (widget.onSelectFocus != null) {
      widget.onSelectFocus!(focus);
    } else {
      widget.onEnterPlayer();
    }
  }

  void _handleEnterPlayer() {
    AppHaptics.medium();
    widget.onEnterPlayer();
  }

  @override
  Widget build(BuildContext context) {
    final firstName = _resolveFirstName();
    final done = _completedToday;
    final goal = _dailyGoal;

    return Scaffold(
      backgroundColor: const Color(0xFF000000),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Pitch-dark OLED base + subtle micro dot-grid texture
          const Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(painter: _OledDotGridPainter()),
            ),
          ),

          // 1b. The Player's own prism artwork on pure black, dimmed so the
          // canvas stays OLED black while the glass card refracts its glow.
          Positioned.fill(
            child: IgnorePointer(
              child: Opacity(
                opacity: 0.62,
                child: Image.asset(
                  'assets/images/player_home_aura.jpg',
                  fit: BoxFit.cover,
                  alignment: const Alignment(0, 0.1),
                  filterQuality: FilterQuality.high,
                ),
              ),
            ),
          ),

          // 2. Soft top fade so the greeting stays crisp on pure black.
          const Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: 220,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xB3000000), Color(0x00000000)],
                  ),
                ),
              ),
            ),
          ),

          // 3. Foreground content
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final maxW = constraints.maxWidth;
                final maxH = constraints.maxHeight;
                final isWide = maxW > 520;
                final contentWidth = isWide ? 420.0 : maxW;
                final compact = maxH < 700;

                return Center(
                  child: SizedBox(
                    width: contentWidth,
                    height: maxH,
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        18,
                        compact ? 10 : 16,
                        18,
                        compact ? 12 : 18,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Top Greeting + Minimal Hamburger
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        firstName == null
                                            ? 'Welcome back'
                                            : 'Hello',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.dmSans(
                                          fontSize: compact ? 26 : 31,
                                          fontWeight: FontWeight.w300,
                                          color: const Color(0xBFD9DFE9),
                                          height: 1.06,
                                          letterSpacing: -0.5,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        firstName ?? 'Ready to practise',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.dmSans(
                                          fontSize: compact ? 30 : 35,
                                          fontWeight: FontWeight.w700,
                                          color: const Color(0xFFF6F8FC),
                                          height: 1.06,
                                          letterSpacing: -0.8,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: _HamburgerButton(
                                    key: const ValueKey('pre_entry_menu_btn'),
                                    onTap: _handleOpenMenu,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          SizedBox(height: compact ? 14 : 22),

                          // 3 Circular Luminous Frosted Glass Orbs in subtle dark pill track
                          _FocusOrbStrip(
                            selected: _selectedFocus,
                            onSelect: _handleOrbTap,
                          ),

                          SizedBox(height: compact ? 14 : 18),

                          // Hero Daily Goal Cobalt-Blue Rimmed Dark Glass Card
                          Expanded(
                            child: _DailyGoalGlassCard(
                              done: done,
                              goal: goal,
                              ambient: _ambientCtrl,
                              compact: compact,
                              onOpenRoutine: _handleOpenRoutine,
                              onEnterPlayer: _handleEnterPlayer,
                              onOpenReminder: _handleOpenReminder,
                            ),
                          ),
                        ],
                      ),
                    ),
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

class _HamburgerButton extends StatelessWidget {
  const _HamburgerButton({super.key, required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Menu',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: const SizedBox(
          width: 44,
          height: 44,
          child: Center(
            child: CustomPaint(
              size: Size(20, 14),
              painter: _HamburgerPainter(),
            ),
          ),
        ),
      ),
    );
  }
}

class _HamburgerPainter extends CustomPainter {
  const _HamburgerPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xD9FFFFFF)
      ..strokeWidth = 1.65
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(0, 1), Offset(size.width, 1), p);
    canvas.drawLine(
      Offset(0, size.height / 2),
      Offset(size.width, size.height / 2),
      p,
    );
    canvas.drawLine(
      Offset(0, size.height - 1),
      Offset(size.width, size.height - 1),
      p,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _FocusOrbStrip extends StatelessWidget {
  const _FocusOrbStrip({
    required this.selected,
    required this.onSelect,
  });

  final PlayerEntryFocus? selected;
  final ValueChanged<PlayerEntryFocus> onSelect;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.white.withValues(alpha: 0.09),
                Colors.white.withValues(alpha: 0.035),
              ],
            ),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.16),
              width: 0.9,
            ),
          ),
          child: Row(
            children: [
              for (var i = 0; i < PlayerEntryFocus.values.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: _FrostedFocusOrb(
                    focus: PlayerEntryFocus.values[i],
                    selected: selected == PlayerEntryFocus.values[i],
                    onTap: () => onSelect(PlayerEntryFocus.values[i]),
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

class _FrostedFocusOrb extends StatefulWidget {
  const _FrostedFocusOrb({
    required this.focus,
    required this.selected,
    required this.onTap,
  });

  final PlayerEntryFocus focus;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_FrostedFocusOrb> createState() => _FrostedFocusOrbState();
}

class _FrostedFocusOrbState extends State<_FrostedFocusOrb> {
  var _pressed = false;

  @override
  Widget build(BuildContext context) {
    final f = widget.focus;
    return Semantics(
      button: true,
      label: '${f.label} focus',
      child: GestureDetector(
        key: ValueKey('pre_entry_orb_${f.id}'),
        onTapDown: (_) => setState(() => _pressed = true),
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: (_) => setState(() => _pressed = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _pressed ? 0.94 : 1.0,
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOut,
          child: AspectRatio(
            aspectRatio: 1,
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: f.glowColor
                        .withValues(alpha: widget.selected ? 0.48 : 0.24),
                    blurRadius: widget.selected ? 22 : 14,
                    spreadRadius: widget.selected ? 1 : -2,
                  ),
                ],
              ),
              child: ClipOval(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      f.asset,
                      fit: BoxFit.cover,
                      filterQuality: FilterQuality.high,
                    ),
                    Positioned.fill(
                      child: _LoopingOrbVideo(asset: f.loopAsset),
                    ),
                    // Subtle inner frosted glass depth + bottom readability vignette
                    DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.white.withValues(alpha: 0.08),
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.34),
                          ],
                          stops: const [0.0, 0.56, 1.0],
                        ),
                      ),
                    ),
                    // Crisp luminous glass rim
                    DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: widget.selected
                              ? Colors.white.withValues(alpha: 0.78)
                              : f.rimColor.withValues(alpha: 0.52),
                          width: widget.selected ? 1.8 : 1.15,
                        ),
                      ),
                    ),
                    // Label near the bottom inside the orb
                    Align(
                      alignment: const Alignment(0, 0.68),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Text(
                          f.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.dmSans(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            color: const Color(0xF5FFFFFF),
                            letterSpacing: 0.1,
                            shadows: const [
                              Shadow(
                                color: Color(0x99000000),
                                blurRadius: 8,
                                offset: Offset(0, 1),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DailyGoalGlassCard extends StatelessWidget {
  const _DailyGoalGlassCard({
    required this.done,
    required this.goal,
    required this.ambient,
    required this.compact,
    required this.onOpenRoutine,
    required this.onEnterPlayer,
    required this.onOpenReminder,
  });

  final int done;
  final int goal;
  final Animation<double> ambient;
  final bool compact;
  final VoidCallback onOpenRoutine;
  final VoidCallback onEnterPlayer;
  final VoidCallback onOpenReminder;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(36);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.45),
            blurRadius: 36,
            spreadRadius: -6,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
          child: CustomPaint(
            foregroundPainter: const _LiquidGlassRimPainter(radius: 36),
            painter: const _LiquidGlassFillPainter(radius: 36),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                18,
                compact ? 20 : 28,
                18,
                compact ? 16 : 20,
              ),
              child: Column(
                children: [
                  Text(
                    'Daily Goal',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.dmSans(
                      fontSize: compact ? 18 : 20,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFFF3F6FB),
                      letterSpacing: -0.2,
                    ),
                  ),

                  // Glowing progress ring + Player orb, showing done/goal.
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, box) {
                        final side = math
                            .min(box.maxWidth * 0.78, box.maxHeight * 0.92)
                            .clamp(120.0, 250.0);
                        return Center(
                          child: _GoalRing(
                            side: side,
                            done: done,
                            goal: goal,
                            ambient: ambient,
                          ),
                        );
                      },
                    ),
                  ),

                  // Muted caption
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      'Practice NowssB $goal times to mark your\nday as complete',
                      textAlign: TextAlign.center,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.dmSans(
                        fontSize: compact ? 12 : 13,
                        height: 1.4,
                        fontWeight: FontWeight.w400,
                        color: const Color(0x8C9BAEC6),
                      ),
                    ),
                  ),

                  SizedBox(height: compact ? 14 : 20),

                  // Bottom 3-Control Row: Routine | Enter Player | Reminder/Routine
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _CircleGlassAction(
                        key: const ValueKey('pre_entry_routine_btn'),
                        tooltip: 'My Routine',
                        onTap: onOpenRoutine,
                        iconPainter: const _CalendarIconPainter(),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _CobaltPrimaryPillButton(
                          key: const ValueKey('pre_entry_enter_player_btn'),
                          label: 'Enter Player',
                          onTap: onEnterPlayer,
                        ),
                      ),
                      const SizedBox(width: 12),
                      _CircleGlassAction(
                        key: const ValueKey('pre_entry_reminder_btn'),
                        tooltip: 'Routine & Reminder',
                        onTap: onOpenReminder,
                        iconPainter: const _TimerClockIconPainter(),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CircleGlassAction extends StatefulWidget {
  const _CircleGlassAction({
    super.key,
    required this.tooltip,
    required this.onTap,
    required this.iconPainter,
  });

  final String tooltip;
  final VoidCallback onTap;
  final CustomPainter iconPainter;

  @override
  State<_CircleGlassAction> createState() => _CircleGlassActionState();
}

class _CircleGlassActionState extends State<_CircleGlassAction> {
  var _pressed = false;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: widget.tooltip,
      child: Semantics(
        button: true,
        label: widget.tooltip,
        child: GestureDetector(
          onTapDown: (_) => setState(() => _pressed = true),
          onTapCancel: () => setState(() => _pressed = false),
          onTapUp: (_) => setState(() => _pressed = false),
          onTap: widget.onTap,
          child: AnimatedScale(
            scale: _pressed ? 0.93 : 1.0,
            duration: const Duration(milliseconds: 120),
            child: Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.white.withValues(alpha: 0.16),
                    Colors.white.withValues(alpha: 0.06),
                  ],
                ),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.26),
                  width: 1.0,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.45),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Center(
                child: CustomPaint(
                  size: const Size(21, 21),
                  painter: widget.iconPainter,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CobaltPrimaryPillButton extends StatefulWidget {
  const _CobaltPrimaryPillButton({
    super.key,
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  State<_CobaltPrimaryPillButton> createState() =>
      _CobaltPrimaryPillButtonState();
}

class _CobaltPrimaryPillButtonState extends State<_CobaltPrimaryPillButton> {
  var _pressed = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: widget.label,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: (_) => setState(() => _pressed = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _pressed ? 0.96 : 1.0,
          duration: const Duration(milliseconds: 120),
          child: Container(
            height: 60,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFFFFFFFF),
                  Color(0xFFF1F1F4),
                ],
              ),
              border: Border.all(
                color: const Color(0xFFFFFFFF),
                width: 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.white.withValues(alpha: 0.16),
                  blurRadius: 26,
                  spreadRadius: -4,
                  offset: const Offset(0, 6),
                ),
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.40),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Subtle luminous glass sheen along top edge
                DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(30),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.center,
                      colors: [
                        Colors.white.withValues(alpha: 0.0),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      widget.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.dmSans(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF0A0A0C),
                        letterSpacing: 0.1,
                      ),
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

/// Subtle micro dot-grid OLED background texture matching DYCp1ScDMvB slide 9.
class _OledDotGridPainter extends CustomPainter {
  const _OledDotGridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0x10FFFFFF)
      ..style = PaintingStyle.fill;
    const step = 18.0;
    for (var y = 10.0; y < size.height; y += step) {
      for (var x = 10.0; x < size.width; x += step) {
        canvas.drawCircle(Offset(x, y), 0.9, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Translucent frosted fill for the Daily Goal liquid-glass card: a faint
/// white frost over a soft black tint, so the Player prism artwork behind
/// stays visible through the blur.
class _LiquidGlassFillPainter extends CustomPainter {
  const _LiquidGlassFillPainter({required this.radius});
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));
    canvas.drawRRect(
      rrect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.alphaBlend(
              Colors.white.withValues(alpha: 0.09),
              Colors.black.withValues(alpha: 0.34),
            ),
            Color.alphaBlend(
              Colors.white.withValues(alpha: 0.04),
              Colors.black.withValues(alpha: 0.46),
            ),
          ],
        ).createShader(rect),
    );
    // Gentle top sheen.
    canvas.save();
    canvas.clipRRect(rrect);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height * 0.35),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: 0.07),
            Colors.white.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height * 0.35)),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _LiquidGlassFillPainter oldDelegate) =>
      oldDelegate.radius != radius;
}

/// 1px specular rim, brightest along the top edge.
class _LiquidGlassRimPainter extends CustomPainter {
  const _LiquidGlassRimPainter({required this.radius});
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(0.6),
      Radius.circular(radius - 0.6),
    );
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: 0.42),
            Colors.white.withValues(alpha: 0.16),
            Colors.white.withValues(alpha: 0.07),
          ],
          stops: const [0.0, 0.4, 1.0],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _LiquidGlassRimPainter oldDelegate) =>
      oldDelegate.radius != radius;
}

/// Player-style tick ring around the glowing listening orb, with the real
/// daily progress (done / goal) in the middle.
class _GoalRing extends StatelessWidget {
  const _GoalRing({
    required this.side,
    required this.done,
    required this.goal,
    required this.ambient,
  });

  final double side;
  final int done;
  final int goal;
  final Animation<double> ambient;

  @override
  Widget build(BuildContext context) {
    final orbSide = side * 0.66;
    return Semantics(
      label: 'Daily goal, $done of $goal practices done today',
      child: SizedBox(
        width: side,
        height: side,
        child: AnimatedBuilder(
          animation: ambient,
          builder: (context, _) => Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _GoalTickRingPainter(
                    progress: goal <= 0 ? 0 : (done / goal).clamp(0.0, 1.0),
                    goal: goal,
                    phase: ambient.value,
                  ),
                ),
              ),
              // Glowing orb
              Container(
                width: orbSide,
                height: orbSide,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const RadialGradient(
                    center: Alignment(-0.2, -0.25),
                    colors: [
                      Color(0xFF3A2A2E),
                      Color(0xFF15121A),
                      Color(0xFF050507),
                    ],
                    stops: [0.0, 0.6, 1.0],
                  ),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.22),
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFFF9A5C).withValues(alpha: 0.22),
                      blurRadius: 34,
                      spreadRadius: -4,
                    ),
                    BoxShadow(
                      color: const Color(0xFF5C8CFF).withValues(alpha: 0.20),
                      blurRadius: 40,
                      spreadRadius: -2,
                      offset: const Offset(-6, 4),
                    ),
                  ],
                ),
                child: ClipOval(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(
                        'assets/player/sotto_listening_orb_still.jpg',
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                      ),
                      const _LoopingOrbVideo(
                        asset: 'assets/player/sotto_listening_orb_loop.mp4',
                      ),
                      // Dark veil keeps the progress readout legible.
                      DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              Colors.black.withValues(alpha: 0.62),
                              Colors.black.withValues(alpha: 0.30),
                              Colors.black.withValues(alpha: 0.05),
                            ],
                            stops: const [0.0, 0.6, 1.0],
                          ),
                        ),
                      ),
                      Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '$done/$goal',
                              key: const ValueKey('pre_entry_goal_count'),
                              style: GoogleFonts.dmSans(
                                fontSize: orbSide * 0.26,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                                height: 1.0,
                                letterSpacing: -0.5,
                              ),
                            ),
                            SizedBox(height: orbSide * 0.04),
                            Text(
                              'today',
                              style: GoogleFonts.dmSans(
                                fontSize: math.max(10.0, orbSide * 0.085),
                                fontWeight: FontWeight.w500,
                                color: Colors.white.withValues(alpha: 0.62),
                                letterSpacing: 1.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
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

class _GoalTickRingPainter extends CustomPainter {
  const _GoalTickRingPainter({
    required this.progress,
    required this.goal,
    required this.phase,
  });

  final double progress;
  final int goal;
  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final outer = size.shortestSide / 2 - 2;
    const ticks = 60;
    final lit = (ticks * progress).round();
    for (var i = 0; i < ticks; i++) {
      final a = -math.pi / 2 + (i / ticks) * math.pi * 2;
      final major = i % 5 == 0;
      final len = outer * (major ? 0.075 : 0.045);
      final on = i < lit;
      final p1 = c + Offset(math.cos(a), math.sin(a)) * (outer - len);
      final p2 = c + Offset(math.cos(a), math.sin(a)) * outer;
      canvas.drawLine(
        p1,
        p2,
        Paint()
          ..strokeCap = StrokeCap.round
          ..strokeWidth = major ? 1.8 : 1.2
          ..color = on
              ? Colors.white.withValues(alpha: 0.95)
              : Colors.white.withValues(alpha: major ? 0.34 : 0.18),
      );
    }
    // Thin progress arc inside the ticks.
    final arcR = outer * 0.86;
    final arcRect = Rect.fromCircle(center: c, radius: arcR);
    canvas.drawCircle(
      c,
      arcR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = Colors.white.withValues(alpha: 0.10),
    );
    if (progress > 0) {
      canvas.drawArc(
        arcRect,
        -math.pi / 2,
        math.pi * 2 * progress,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 2.4
          ..shader = SweepGradient(
            startAngle: -math.pi / 2,
            endAngle: math.pi * 1.5,
            colors: const [
              Color(0xFF8FB8FF),
              Color(0xFFFFD2A8),
              Color(0xFFFFFFFF),
            ],
            transform: const GradientRotation(-math.pi / 2),
          ).createShader(arcRect),
      );
    }
    // Goal segment markers.
    final segs = goal.clamp(1, 12);
    for (var k = 0; k < segs; k++) {
      final a = -math.pi / 2 + (k / segs) * math.pi * 2;
      final p = c + Offset(math.cos(a), math.sin(a)) * arcR;
      canvas.drawCircle(
        p,
        2.2,
        Paint()..color = Colors.black.withValues(alpha: 0.85),
      );
      canvas.drawCircle(
        p,
        1.4,
        Paint()..color = Colors.white.withValues(alpha: 0.7),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GoalTickRingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.goal != goal ||
      oldDelegate.phase != phase;
}

class _CalendarIconPainter extends CustomPainter {
  const _CalendarIconPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = const Color(0xE6F4F7FC)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final w = size.width;
    final h = size.height;
    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.14, h * 0.22, w * 0.72, h * 0.64),
      const Radius.circular(3.5),
    );
    canvas.drawRRect(body, stroke);
    canvas.drawLine(
        Offset(w * 0.34, h * 0.12), Offset(w * 0.34, h * 0.27), stroke);
    canvas.drawLine(
        Offset(w * 0.66, h * 0.12), Offset(w * 0.66, h * 0.27), stroke);
    canvas.drawLine(
        Offset(w * 0.14, h * 0.42), Offset(w * 0.86, h * 0.42), stroke);
    final dot = Paint()..color = const Color(0xE6F4F7FC);
    canvas.drawCircle(Offset(w * 0.36, h * 0.58), 1.1, dot);
    canvas.drawCircle(Offset(w * 0.52, h * 0.58), 1.1, dot);
    canvas.drawCircle(Offset(w * 0.68, h * 0.58), 1.1, dot);
    canvas.drawCircle(Offset(w * 0.36, h * 0.72), 1.1, dot);
    canvas.drawCircle(Offset(w * 0.52, h * 0.72), 1.1, dot);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Crisp thin-stroke timer/clock icon matching DYCp1ScDMvB slide 9 bottom-right button.
class _TimerClockIconPainter extends CustomPainter {
  const _TimerClockIconPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = const Color(0xE6F4F7FC)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width * 0.38;
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r),
      -math.pi * 0.38,
      math.pi * 1.82,
      false,
      stroke,
    );
    canvas.drawLine(c, Offset(c.dx + r * 0.48, c.dy + r * 0.32), stroke);
    canvas.drawLine(c, Offset(c.dx, c.dy - r * 0.42), stroke);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Muted, looping orb video layered over its crisp static texture.
///
/// Renders nothing until the platform decoder has a frame, so the static PNG /
/// painted core underneath is always the instant zero-flash fallback (and the
/// only thing shown in widget tests, where video never initialises).
class _LoopingOrbVideo extends StatefulWidget {
  const _LoopingOrbVideo({required this.asset});
  final String asset;

  @override
  State<_LoopingOrbVideo> createState() => _LoopingOrbVideoState();
}

class _LoopingOrbVideoState extends State<_LoopingOrbVideo> {
  VideoPlayerController? _controller;
  var _ready = false;

  @override
  void initState() {
    super.initState();
    // Widget tests run on the VM without a video platform; skip there.
    final inTest = WidgetsBinding.instance.runtimeType
        .toString()
        .contains('TestWidgetsFlutterBinding');
    if (!inTest) unawaited(_init());
  }

  Future<void> _init() async {
    VideoPlayerController? c;
    try {
      c = VideoPlayerController.asset(
        widget.asset,
        videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
      );
      await c.initialize();
      await c.setVolume(0);
      await c.setLooping(true);
      await c.play();
      if (!mounted) {
        await c.dispose();
        return;
      }
      setState(() {
        _controller = c;
        _ready = true;
      });
    } catch (_) {
      try {
        await c?.dispose();
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    final c = _controller;
    _controller = null;
    if (c != null) unawaited(c.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    if (!_ready || c == null || !c.value.isInitialized) {
      return const SizedBox.shrink();
    }
    return AnimatedOpacity(
      opacity: 1,
      duration: const Duration(milliseconds: 240),
      child: FittedBox(
        fit: BoxFit.cover,
        clipBehavior: Clip.hardEdge,
        child: SizedBox(
          width: c.value.size.width,
          height: c.value.size.height,
          child: VideoPlayer(c),
        ),
      ),
    );
  }
}
