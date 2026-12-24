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
      (widget.dailyGoalOverride ?? PracticeProgress.dailyPracticeGoal).clamp(1, 20);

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
      backgroundColor: const Color(0xFF06080D),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Pitch-dark OLED base + subtle micro dot-grid texture
          const Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(painter: _OledDotGridPainter()),
            ),
          ),

          // 1b. Atmospheric cobalt/amber light backdrop behind the Daily Goal
          // liquid-glass plane, so the card's BackdropFilter visibly refracts
          // real glowing contours (strongest around the card, fading at top).
          Positioned.fill(
            child: IgnorePointer(
              child: ShaderMask(
                blendMode: BlendMode.dstIn,
                shaderCallback: (rect) => const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x00000000), Color(0x66000000), Color(0xFF000000)],
                  stops: [0.16, 0.30, 0.46],
                ).createShader(rect),
                child: Image.asset(
                  'assets/player_entry/pre_entry_glass_backdrop.jpg',
                  fit: BoxFit.cover,
                  alignment: const Alignment(0, 0.35),
                  filterQuality: FilterQuality.high,
                ),
              ),
            ),
          ),

          // 2. Soft ambient cobalt radial glow behind the Daily Goal card
          Positioned(
            left: -40,
            right: -40,
            bottom: -60,
            height: 460,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0, 0.25),
                    radius: 0.92,
                    colors: [
                      const Color(0xFF1D62B5).withValues(alpha: 0.22),
                      const Color(0xFF0E2C56).withValues(alpha: 0.10),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.55, 1.0],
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
                                    crossAxisAlignment: CrossAxisAlignment.start,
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0x8C0D1118),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: const Color(0x0EFFFFFF),
          width: 0.8,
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
    final radius = BorderRadius.circular(38);
    return Container(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1F6AC2).withValues(alpha: 0.30),
            blurRadius: 38,
            spreadRadius: -8,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 26, sigmaY: 26),
          child: CustomPaint(
            painter: const _CobaltGlassCardPainter(borderRadius: 38),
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

                  // Center Dual-Dial Graphic
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, box) {
                        final maxDialByW = (box.maxWidth - 20) / 1.98;
                        final maxDialByH = box.maxHeight * 0.86;
                        final dialSize =
                            math.min(maxDialByW, maxDialByH).clamp(92.0, 148.0);
                        return Center(
                          child: AnimatedBuilder(
                            animation: ambient,
                            builder: (context, _) {
                              final w = dialSize * 1.98;
                              final h = dialSize * 1.12;
                              final r = dialSize / 2;
                              final rightCx = w / 2 + r * 0.96;
                              final coreR = r * 0.56;
                              // The amber video's ring spans ~76% of its frame.
                              final videoSide = coreR * 2 / 0.76;
                              return SizedBox(
                                width: w,
                                height: h,
                                child: Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    Positioned.fill(
                                      child: CustomPaint(
                                        painter: _DailyGoalDualDialPainter(
                                          done: done,
                                          goal: goal,
                                          phase: ambient.value,
                                          dialDiameter: dialSize,
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      left: rightCx - coreR,
                                      top: h / 2 - coreR,
                                      width: coreR * 2,
                                      height: coreR * 2,
                                      child: IgnorePointer(
                                        child: ClipOval(
                                          child: OverflowBox(
                                            maxWidth: videoSide,
                                            maxHeight: videoSide,
                                            child: SizedBox(
                                              width: videoSide,
                                              height: videoSide,
                                              child: const _LoopingOrbVideo(
                                                asset:
                                                    'assets/player_entry/orb_amber_core_loop.mp4',
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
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
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xD9121C2C),
                    Color(0xE60B111C),
                  ],
                ),
                border: Border.all(
                  color: const Color(0x286FA6DF),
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
              borderRadius: BorderRadius.circular(24),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF2B6BB0),
                  Color(0xFF1F538C),
                  Color(0xFF163D6A),
                ],
                stops: [0.0, 0.55, 1.0],
              ),
              border: Border.all(
                color: const Color(0x886AB3FA),
                width: 1.15,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF2574CC).withValues(alpha: 0.44),
                  blurRadius: 22,
                  spreadRadius: -2,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Subtle luminous glass sheen along top edge
                DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.center,
                      colors: [
                        Colors.white.withValues(alpha: 0.22),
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
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFFF6F9FF),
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

/// Cobalt-blue luminous inner/outer rimmed dark glass card painter.
class _CobaltGlassCardPainter extends CustomPainter {
  const _CobaltGlassCardPainter({required this.borderRadius});
  final double borderRadius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(borderRadius));

    // 1. Deep dark navy-black glass interior
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0x5C0A1424),
          Color(0x78070C15),
          Color(0x5C081222),
        ],
        stops: [0.0, 0.52, 1.0],
      ).createShader(rect);
    canvas.drawRRect(rrect, bgPaint);

    // 2. Clipped luminous cobalt-blue inner bezel aura (thick glowing glass edge)
    canvas.save();
    canvas.clipRRect(rrect);

    final innerGlowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 22
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18)
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xCC4B9CF2),
          Color(0x882468B8),
          Color(0xAA2973C7),
        ],
        stops: [0.0, 0.52, 1.0],
      ).createShader(rect);
    canvas.drawRRect(rrect.deflate(2), innerGlowPaint);

    // Extra soft top-edge cyan-cobalt highlight reflection
    final topArcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8)
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xBB7BC2FF),
          Color(0x001E5EA8),
        ],
        stops: [0.0, 0.35],
      ).createShader(rect);
    canvas.drawRRect(rrect.deflate(1), topArcPaint);

    canvas.restore();

    // 3. Crisp outer cobalt glass border stroke
    final strokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xCC6BB5FA),
          Color(0x662768B2),
          Color(0x88357EC9),
        ],
      ).createShader(rect);
    canvas.drawRRect(rrect.deflate(0.7), strokePaint);
  }

  @override
  bool shouldRepaint(covariant _CobaltGlassCardPainter oldDelegate) =>
      oldDelegate.borderRadius != borderRadius;
}

/// Dual-dial progress graphic:
/// - Left: metallic silver-white conic sweep progress disc with square ticks.
/// - Right: fine dotted circular orbit ring surrounding a molten-amber rimmed
///   dark glass core displaying done/goal.
class _DailyGoalDualDialPainter extends CustomPainter {
  const _DailyGoalDualDialPainter({
    required this.done,
    required this.goal,
    required this.phase,
    required this.dialDiameter,
  });

  final int done;
  final int goal;
  final double phase;
  final double dialDiameter;

  @override
  void paint(Canvas canvas, Size size) {
    final r = dialDiameter / 2;
    final cy = size.height / 2;
    final leftCenter = Offset(size.width / 2 - r * 0.96, cy);
    final rightCenter = Offset(size.width / 2 + r * 0.96, cy);

    // 1. Very faint outer dotted ring around the left disc
    _drawDottedCircle(
      canvas,
      leftCenter,
      r + 7,
      dotCount: 56,
      dotRadius: 0.75,
      color: const Color(0x22A8BBD4),
    );

    // 2. Left metallic silver-white conic sweep disc
    final leftRect = Rect.fromCircle(center: leftCenter, radius: r);
    final rawRatio = goal > 0 ? (done / goal).clamp(0.0, 1.0) : 0.0;
    final visualProgress = rawRatio == 0 ? 0.18 : rawRatio.clamp(0.18, 1.0);

    canvas.save();
    canvas.clipPath(Path()..addOval(leftRect));

    canvas.drawCircle(leftCenter, r, Paint()..color = const Color(0xFF151920));

    const sweepStart = 0.18;
    final metallicPaint = Paint()
      ..shader = SweepGradient(
        startAngle: 0,
        endAngle: math.pi * 2,
        transform: const GradientRotation(sweepStart),
        colors: const [
          Color(0xFFFFFFFF),
          Color(0xFFE7EBF0),
          Color(0xFFB5BDC8),
          Color(0xFF6B7380),
          Color(0xFF2B303A),
          Color(0xFF0C0F14),
          Color(0xFF0A0D12),
        ],
        stops: [
          0.0,
          (visualProgress * 0.38).clamp(0.08, 0.42),
          (visualProgress * 0.75).clamp(0.18, 0.72),
          (visualProgress * 1.05).clamp(0.30, 0.86),
          (visualProgress * 1.30).clamp(0.45, 0.94),
          0.96,
          1.0,
        ],
      ).createShader(leftRect);
    canvas.drawCircle(leftCenter, r, metallicPaint);

    final seamEnd = Offset(
      leftCenter.dx + math.cos(sweepStart) * r,
      leftCenter.dy + math.sin(sweepStart) * r,
    );
    canvas.drawLine(
      leftCenter,
      seamEnd,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.55)
        ..strokeWidth = 0.9,
    );

    canvas.drawCircle(
      leftCenter,
      r - 0.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = Colors.white.withValues(alpha: 0.14),
    );
    canvas.restore();

    // 3. Right dotted circular orbit ring
    _drawDottedCircle(
      canvas,
      rightCenter,
      r,
      dotCount: 68,
      dotRadius: 1.05,
      color: const Color(0x8CC4D2E6),
    );
    _drawDottedCircle(
      canvas,
      rightCenter,
      r + 7,
      dotCount: 56,
      dotRadius: 0.75,
      color: const Color(0x22A8BBD4),
    );

    // 4. Right inner dark glass core with molten-amber fiery rim glow
    final coreR = r * 0.56;
    final coreRect = Rect.fromCircle(center: rightCenter, radius: coreR);
    final pulse = 0.92 + 0.08 * math.sin(phase * math.pi * 2);

    canvas.drawCircle(
      rightCenter,
      coreR + 3,
      Paint()
        ..color = const Color(0xFFEA7428).withValues(alpha: 0.24 * pulse)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
    );

    canvas.drawCircle(
      rightCenter,
      coreR,
      Paint()
        ..shader = const RadialGradient(
          colors: [
            Color(0xFF141822),
            Color(0xFF0A0D13),
          ],
        ).createShader(coreRect),
    );

    canvas.save();
    canvas.clipPath(Path()..addOval(coreRect.inflate(6)));

    final fireRimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.2
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.5)
      ..shader = SweepGradient(
        transform: GradientRotation(phase * 0.35),
        colors: const [
          Color(0xFFFFD8A6),
          Color(0xFFFF8833),
          Color(0x33B04512),
          Color(0xFFFF9840),
          Color(0xFFFFE6C2),
          Color(0x44A03D10),
          Color(0xFFFF7A26),
          Color(0xFFFFD8A6),
        ],
        stops: const [0.0, 0.14, 0.30, 0.48, 0.58, 0.74, 0.88, 1.0],
      ).createShader(coreRect);
    canvas.drawCircle(rightCenter, coreR - 1.5, fireRimPaint);

    final hotArc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFFFFEED6).withValues(alpha: 0.88 * pulse)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2);
    canvas.drawArc(
      Rect.fromCircle(center: rightCenter, radius: coreR - 1.2),
      2.35,
      1.15,
      false,
      hotArc,
    );
    canvas.drawArc(
      Rect.fromCircle(center: rightCenter, radius: coreR - 1.2),
      -0.35,
      1.15,
      false,
      hotArc,
    );

    canvas.restore();

    canvas.drawCircle(
      rightCenter,
      coreR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..color = const Color(0x66FFBA78),
    );

    final label = '$done/$goal';
    final tp = TextPainter(
      text: TextSpan(
        text: label,
        style: GoogleFonts.dmSans(
          fontSize: (coreR * 0.56).clamp(17.0, 24.0),
          fontWeight: FontWeight.w400,
          color: const Color(0xFFF8FAFF),
          letterSpacing: 1.0,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(
      canvas,
      Offset(rightCenter.dx - tp.width / 2, rightCenter.dy - tp.height / 2),
    );

    // 5. Three crisp tiny white square endpoint ticks
    _drawSquareTick(canvas, Offset(leftCenter.dx - r, cy));
    _drawSquareTick(canvas, Offset(size.width / 2, cy));
    _drawSquareTick(canvas, Offset(rightCenter.dx + r, cy));
  }

  void _drawDottedCircle(
    Canvas canvas,
    Offset center,
    double radius, {
    required int dotCount,
    required double dotRadius,
    required Color color,
  }) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    for (var i = 0; i < dotCount; i++) {
      final a = (i / dotCount) * math.pi * 2;
      canvas.drawCircle(
        Offset(center.dx + math.cos(a) * radius, center.dy + math.sin(a) * radius),
        dotRadius,
        p,
      );
    }
  }

  void _drawSquareTick(Canvas canvas, Offset center) {
    const s = 5.4;
    final rect = Rect.fromCenter(center: center, width: s, height: s);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(1.0)),
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant _DailyGoalDualDialPainter oldDelegate) =>
      oldDelegate.done != done ||
      oldDelegate.goal != goal ||
      oldDelegate.phase != phase ||
      oldDelegate.dialDiameter != dialDiameter;
}

/// Crisp thin-stroke calendar icon matching DYCp1ScDMvB slide 9 bottom-left button.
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
    canvas.drawLine(Offset(w * 0.34, h * 0.12), Offset(w * 0.34, h * 0.27), stroke);
    canvas.drawLine(Offset(w * 0.66, h * 0.12), Offset(w * 0.66, h * 0.27), stroke);
    canvas.drawLine(Offset(w * 0.14, h * 0.42), Offset(w * 0.86, h * 0.42), stroke);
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
