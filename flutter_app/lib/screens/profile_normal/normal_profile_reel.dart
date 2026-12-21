/// Normal-home Profile screen matched dot-to-dot to Instagram reel Dg_zn6wgHAV.
///
/// Soft tactile sage-gray (#DFE4E0) sculpted neumorphic cards with glowing
/// coral-orange (#FF6D3F) accents, zero background video, smooth animations,
/// and 100% real NowssB data and working destinations.
library;

import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../data/app_haptics.dart';
import '../../data/cart_bag.dart';
import '../../data/earn_wallet.dart';
import '../../data/entitlements.dart';
import '../../data/firebase.dart';
import '../../data/practice_progress.dart';
import '../../features/account/complete_profile_page.dart';
import '../../features/economy/economy_api.dart';
import '../../features/economy/money.dart';
import '../../features/notifications/inbox_screen.dart';
import '../../features/programs/program_router.dart';
import '../../shell/nav_shell.dart';
import '../app_settings.dart';
import '../saved_words.dart';
import '../store/normal_store/normal_store_theme.dart'
    show NormalStoreFilmGuard, NormalStoreScope;
import '../subscription.dart';
import 'normal_profile_neu.dart';

/// Optional explicit override for Normal-home Profile UI.
/// Falls back to [NormalStoreScope.of] (provided by [NormalStoreHost] in
/// main.dart whenever Settings.instance.fashionHome is false).
class NormalProfileScope extends InheritedWidget {
  const NormalProfileScope({
    super.key,
    required this.active,
    required super.child,
  });

  final bool active;

  static bool? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<NormalProfileScope>()?.active;

  @override
  bool updateShouldNotify(NormalProfileScope old) => old.active != active;
}

bool isNormalProfile(BuildContext context) =>
    NormalProfileScope.maybeOf(context) ?? NormalStoreScope.of(context);

class NormalProfileReelBody extends StatefulWidget {
  const NormalProfileReelBody({
    super.key,
    required this.displayName,
    required this.photo,
    required this.avatarUrl,
    required this.soundOn,
    required this.durationMinutes,
    required this.durationText,
    required this.reminderText,
    required this.memberSince,
    required this.onEditName,
    required this.onOpenPhotoChoices,
    required this.onToggleSound,
    required this.onStepDuration,
    required this.onPickReminder,
    required this.onOpenShop,
    required this.onSignOut,
  });

  final String displayName;
  final File? photo;
  final String? avatarUrl;
  final bool soundOn;
  final int durationMinutes;
  final String durationText;
  final String reminderText;
  final String memberSince;
  final VoidCallback onEditName;
  final VoidCallback onOpenPhotoChoices;
  final ValueChanged<bool> onToggleSound;
  final ValueChanged<int> onStepDuration;
  final VoidCallback onPickReminder;
  final ValueChanged<String> onOpenShop;
  final VoidCallback onSignOut;

  @override
  State<NormalProfileReelBody> createState() => _NormalProfileReelBodyState();
}

class _NormalProfileReelBodyState extends State<NormalProfileReelBody>
    with TickerProviderStateMixin {
  late final AnimationController _entranceCtrl;
  late final AnimationController _ambientCtrl;
  late final AnimationController _focusFillCtrl;
  late final AnimationController _breatheCtrl;

  bool _focusActive = false;
  bool _breatheRunning = true;
  int _extraFocusSeconds = 0;
  int _breatheCycle = 3;
  double _ambienceLevel = 0.64;
  Timer? _focusTimer;

  @override
  void initState() {
    super.initState();
    _ambienceLevel = widget.soundOn ? 0.64 : 0.22;

    _entranceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 560),
    )..forward();

    _ambientCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 7),
    )..repeat();

    _focusFillCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 460),
    );

    // 4s inhale + 7s hold + 8s exhale = 19s rhythm
    _breatheCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 19),
    )
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          setState(() {
            _breatheCycle = _breatheCycle >= 6 ? 1 : _breatheCycle + 1;
          });
          _breatheCtrl.forward(from: 0);
        }
      })
      ..forward(from: 0.12);
  }

  @override
  void didUpdateWidget(covariant NormalProfileReelBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.soundOn != widget.soundOn) {
      if (!widget.soundOn && _ambienceLevel > 0.25) {
        _ambienceLevel = 0.20;
      } else if (widget.soundOn && _ambienceLevel < 0.30) {
        _ambienceLevel = 0.64;
      }
    }
  }

  @override
  void dispose() {
    _focusTimer?.cancel();
    _entranceCtrl.dispose();
    _ambientCtrl.dispose();
    _focusFillCtrl.dispose();
    _breatheCtrl.dispose();
    super.dispose();
  }

  void _toggleFocus() {
    AppHaptics.selection();
    setState(() {
      _focusActive = !_focusActive;
    });
    if (_focusActive) {
      _focusFillCtrl.forward();
      _focusTimer?.cancel();
      _focusTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() => _extraFocusSeconds++);
      });
    } else {
      _focusFillCtrl.reverse();
      _focusTimer?.cancel();
    }
  }

  void _toggleBreathe() {
    AppHaptics.selection();
    setState(() {
      _breatheRunning = !_breatheRunning;
      if (_breatheRunning) {
        _breatheCtrl.forward();
      } else {
        _breatheCtrl.stop();
      }
    });
  }

  String _breathePhaseLabel(double t) {
    if (t < 4 / 19) return 'inhale';
    if (t < 11 / 19) return 'hold';
    return 'exhale';
  }

  double _breatheOrbScale(double t) {
    if (t < 4 / 19) {
      final p = Curves.easeInOutSine.transform(t / (4 / 19));
      return 0.72 + 0.34 * p;
    }
    if (t < 11 / 19) {
      return 1.06;
    }
    final p = Curves.easeInOutSine.transform((t - 11 / 19) / (8 / 19));
    return 1.06 - 0.34 * p;
  }

  String _formatDateLine(DateTime now) {
    final d = now.day.toString().padLeft(2, '0');
    final m = now.month.toString().padLeft(2, '0');
    return '$d/$m';
  }

  String _formatClockLine(DateTime now) {
    final h12 = now.hour % 12 == 0 ? 12 : now.hour % 12;
    final min = now.minute.toString().padLeft(2, '0');
    final ampm = now.hour >= 12 ? 'PM' : 'AM';
    return '$h12:$min $ampm';
  }

  String _formatMmSs(int totalSeconds) {
    final m = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  void _openQuickSheet() {
    AppHaptics.selection();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: kNeuBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      builder: (ctx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4.5,
                  decoration: BoxDecoration(
                    color: kNeuRecessDark,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Quick Actions',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: kNeuInk,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 14),
              _sheetRow(
                icon: Icons.graphic_eq_rounded,
                title: 'Start Practice Session',
                subtitle: 'Jump right into Practice',
                onTap: () {
                  Navigator.pop(ctx);
                  NavScope.goTo(context, 1);
                },
              ),
              const SizedBox(height: 10),
              _sheetRow(
                icon: Icons.bookmark_border_rounded,
                title: 'Saved Words',
                subtitle: 'Your bookmarked origins',
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const SavedWordsScreen(),
                    ),
                  );
                },
              ),
              const SizedBox(height: 10),
              _sheetRow(
                icon: Icons.person_outline_rounded,
                title: 'Edit Name or Photo',
                subtitle: widget.displayName,
                onTap: () {
                  Navigator.pop(ctx);
                  widget.onEditName();
                },
              ),
              const SizedBox(height: 10),
              _sheetRow(
                icon: Icons.tune_rounded,
                title: 'App Settings',
                subtitle: 'Theme, playback & notifications',
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const AppSettingsScreen(),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sheetRow({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: () {
        AppHaptics.selection();
        onTap();
      },
      child: NeuRaisedBox(
        radius: 20,
        depth: 0.65,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: kNeuCoral.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 19, color: kNeuCoral),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: kNeuInk,
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: kNeuMuted,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, size: 20, color: kNeuMuted),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return NormalStoreFilmGuard(
      child: Theme(
        data: ThemeData.light(useMaterial3: true).copyWith(
          scaffoldBackgroundColor: kNeuBg,
          colorScheme: const ColorScheme.light(
            primary: kNeuCoral,
            onPrimary: Colors.white,
            surface: kNeuBg,
            onSurface: kNeuInk,
          ),
          splashFactory: NoSplash.splashFactory,
          textTheme:
              ThemeData.light().textTheme.apply(fontFamily: 'SF Pro Display'),
        ),
        child: Scaffold(
          key: const ValueKey('normal-profile-reel-scaffold'),
          backgroundColor: kNeuBg,
          body: SafeArea(
            bottom: false,
            child: ListenableBuilder(
              listenable: Listenable.merge([
                PracticeProgress.instance,
                EconomyMirror.instance,
                EarnWallet.instance,
                CartBag.instance,
                Entitlements.instance,
              ]),
              builder: (context, _) {
                final streak = EconomyMirror.instance.live
                    ? EconomyMirror.instance.streak
                    : PracticeProgress.instance.streak;
                final level = PracticeProgress.instance.level;
                final coins = EconomyMirror.instance.coins;
                final goalMin =
                    widget.durationMinutes > 0 ? widget.durationMinutes : 25;
                final baseSec = PracticeProgress.instance.totalMinutes > 0
                    ? (PracticeProgress.instance.totalMinutes % goalMin) * 60
                    : 0;
                final elapsedSec = baseSec + _extraFocusSeconds;
                final dialProgress = _focusActive
                    ? ((elapsedSec / (goalMin * 60)).clamp(0.06, 1.0))
                    : (baseSec > 0
                        ? (baseSec / (goalMin * 60)).clamp(0.05, 1.0)
                        : 0.0);

                return SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 0.025),
                    end: Offset.zero,
                  ).animate(
                    CurvedAnimation(
                      parent: _entranceCtrl,
                      curve: Curves.easeOutCubic,
                    ),
                  ),
                  child: ListView(
                    key: const ValueKey('normal-profile-reel-scroll'),
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      18,
                      14,
                      18,
                      132 + MediaQuery.paddingOf(context).bottom,
                    ),
                    children: [
                      _buildHeroCard(
                        streak: streak,
                        level: level,
                        coins: coins,
                        goalMin: goalMin,
                        elapsedSec: elapsedSec,
                        dialProgress: dialProgress,
                      ),
                      const SizedBox(height: 18),
                      _buildFocusCapsule(),
                      const SizedBox(height: 20),
                      _buildThreeColumnBento(streak: streak),
                      const SizedBox(height: 24),
                      _buildWeekRhythmCard(),
                      const SizedBox(height: 18),
                      _buildQuickHubGrid(coins: coins),
                      const SizedBox(height: 18),
                      _buildAccountPrefsCard(),
                      const SizedBox(height: 16),
                      _buildSignOutPill(),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeroCard({
    required int streak,
    required int level,
    required int coins,
    required int goalMin,
    required int elapsedSec,
    required double dialProgress,
  }) {
    final now = DateTime.now();
    final initial = widget.displayName.trim().isNotEmpty
        ? widget.displayName.trim()[0].toUpperCase()
        : 'P';
    final levelCode = 'L${level.toString().padLeft(2, '0')}';
    final streakCode = streak.toString().padLeft(2, '0');
    final activeTier = Entitlements.instance.activeTier;
    final tierTag = activeTier != null
        ? activeTier.toUpperCase()
        : (coins > 0 ? '$coins COINS' : 'DEEP');

    return NeuRaisedBox(
      key: const ValueKey('normal-profile-hero-card'),
      radius: 34,
      depth: 1.05,
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: widget.onEditName,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.7,
                          height: 1.08,
                          color: kNeuInk,
                        ),
                      ),
                      const SizedBox(height: 3),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '${_formatDateLine(now)} · ${_formatClockLine(now)}',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.5,
                            height: 1.15,
                            color: kNeuInk,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildAvatarCircleBadge(initial),
                  const SizedBox(width: 6),
                  GestureDetector(
                    onTap: () {
                      AppHaptics.selection();
                      NavScope.goTo(context, 1);
                    },
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: kNeuSurface,
                        border: Border.all(color: kNeuRingOutline, width: 1.1),
                      ),
                      alignment: Alignment.center,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          streakCode,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: kNeuInk,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),

          NeuRecessedWell(
            radius: 24,
            depth: 0.9,
            padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      AppHaptics.selection();
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const SubscriptionScreen(),
                        ),
                      );
                    },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Current block',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: kNeuMuted,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              levelCode,
                              style: const TextStyle(
                                fontSize: 21,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.5,
                                color: kNeuInk,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: kNeuRecessDark.withValues(alpha: 0.45),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  tierTag,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.6,
                                    color: kNeuMuted,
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
                const SizedBox(width: 8),
                NeuCircleButton(
                  size: 40,
                  tooltip: 'Inbox',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const InboxScreen(),
                    ),
                  ),
                  child: neuSvg(svgBellMuted(kNeuInk), size: 17),
                ),
                const SizedBox(width: 8),
                NeuCircleButton(
                  size: 40,
                  tooltip: 'Settings',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const AppSettingsScreen(),
                    ),
                  ),
                  child: neuSvg(svgMenuSliders(kNeuInk), size: 17),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          LayoutBuilder(
            builder: (context, constraints) {
              final w = constraints.maxWidth;
              final dialSize = math.min(w * 0.52, 168.0);
              final mediaWidth = math.max(112.0, w - dialSize - 14);
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GestureDetector(
                    key: const ValueKey('normal-profile-dial'),
                    onTap: () => widget.onStepDuration(15),
                    child: SizedBox(
                      width: dialSize,
                      height: dialSize,
                      child: NeuRaisedBox(
                        circle: true,
                        depth: 0.9,
                        color: kNeuSurfaceLight,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            CustomPaint(
                              painter: NeuDialPainter(
                                progress: dialProgress,
                                active: _focusActive,
                              ),
                            ),
                            Align(
                              alignment: const Alignment(0, 0.44),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                ),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        _formatMmSs(elapsedSec),
                                        style: const TextStyle(
                                          fontSize: 17,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: -0.3,
                                          color: kNeuInk,
                                          fontFeatures: [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                      Text(
                                        'of $goalMin min',
                                        style: const TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w500,
                                          color: kNeuMuted,
                                        ),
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
                  const SizedBox(width: 14),
                  SizedBox(
                    width: mediaWidth,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        GestureDetector(
                          onTap: () {
                            AppHaptics.selection();
                            NavScope.goTo(context, 1);
                          },
                          child: AspectRatio(
                            aspectRatio: 1.05,
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(22),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x40161A18),
                                    offset: Offset(4, 6),
                                    blurRadius: 12,
                                  ),
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(22),
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    AnimatedBuilder(
                                      animation: _ambientCtrl,
                                      builder: (_, __) => CustomPaint(
                                        painter: OrganicBlobPainter(
                                          phase: _ambientCtrl.value,
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      top: 8,
                                      right: 8,
                                      child: Container(
                                        width: 24,
                                        height: 24,
                                        decoration: const BoxDecoration(
                                          color: Colors.white,
                                          shape: BoxShape.circle,
                                        ),
                                        alignment: Alignment.center,
                                        child: neuSvg(
                                          svgFlameDrop(kNeuCoral),
                                          size: 13,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        GestureDetector(
                          onTap: () {
                            AppHaptics.selection();
                            NavScope.goTo(context, 1);
                          },
                          child: const FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'Practice / NowssB',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: kNeuInk,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        NeuPeanutControl(
                          playing: _focusActive,
                          onLeftTap: () => NavScope.goTo(context, 1),
                          onRightTap: _toggleFocus,
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildAvatarCircleBadge(String initial) {
    Widget inner;
    if (widget.photo != null) {
      inner = ClipOval(
        child: Image.file(
          widget.photo!,
          width: 34,
          height: 34,
          fit: BoxFit.cover,
        ),
      );
    } else if (widget.avatarUrl != null &&
        widget.avatarUrl!.startsWith('http')) {
      inner = ClipOval(
        child: CachedNetworkImage(
          imageUrl: widget.avatarUrl!,
          width: 34,
          height: 34,
          fit: BoxFit.cover,
          errorWidget: (_, __, ___) => Center(
            child: Text(
              initial,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: kNeuInk,
              ),
            ),
          ),
        ),
      );
    } else {
      inner = Center(
        child: Text(
          initial,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: kNeuInk,
          ),
        ),
      );
    }

    return GestureDetector(
      key: const ValueKey('normal-profile-avatar-badge'),
      onTap: () {
        AppHaptics.selection();
        widget.onOpenPhotoChoices();
      },
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: kNeuSurface,
          border: Border.all(color: kNeuRingOutline, width: 1.1),
        ),
        child: inner,
      ),
    );
  }

  Widget _buildFocusCapsule() {
    return NeuRaisedBox(
      key: const ValueKey('normal-profile-focus-capsule'),
      radius: 34,
      depth: 0.95,
      padding: const EdgeInsets.all(10),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              key: const ValueKey('normal-profile-focus-toggle'),
              onTap: _toggleFocus,
              child: SizedBox(
                height: 54,
                child: NeuRecessedWell(
                  radius: 27,
                  depth: 0.9,
                  child: AnimatedBuilder(
                    animation: _focusFillCtrl,
                    builder: (context, _) {
                      final fill = Curves.easeOutCubic.transform(
                        _focusFillCtrl.value,
                      );
                      return Stack(
                        fit: StackFit.expand,
                        children: [
                          if (fill > 0.005)
                            FractionallySizedBox(
                              alignment: Alignment.centerLeft,
                              widthFactor: fill,
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(27),
                                  gradient: const LinearGradient(
                                    begin: Alignment.centerLeft,
                                    end: Alignment.centerRight,
                                    colors: [
                                      kNeuCoral,
                                      kNeuCoralMid,
                                      kNeuCoralSoft,
                                    ],
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: kNeuCoralGlow,
                                      blurRadius: 14,
                                      spreadRadius: 1,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                              ),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: fill > 0.55
                                    ? Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Container(
                                            width: 6,
                                            height: 6,
                                            decoration: const BoxDecoration(
                                              color: Colors.white,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          const Text(
                                            'focusing · deep practice',
                                            style: TextStyle(
                                              fontSize: 14.5,
                                              fontWeight: FontWeight.w600,
                                              letterSpacing: -0.2,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ],
                                      )
                                    : Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          neuSvg(
                                            svgSparkle(kNeuMuted),
                                            size: 14,
                                          ),
                                          const SizedBox(width: 8),
                                          const Text(
                                            'start focus',
                                            style: TextStyle(
                                              fontSize: 14.5,
                                              fontWeight: FontWeight.w600,
                                              letterSpacing: -0.2,
                                              color: kNeuMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 54,
            height: 54,
            child: NeuRecessedWell(
              circle: true,
              depth: 0.75,
              padding: const EdgeInsets.all(6),
              child: NeuCircleButton(
                size: 42,
                tooltip: 'Quick actions',
                onTap: _openQuickSheet,
                child: const Icon(
                  Icons.add_rounded,
                  size: 20,
                  color: kNeuInk,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildThreeColumnBento({required int streak}) {
    const bentoHeight = 258.0;
    return SizedBox(
      height: bentoHeight,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 10,
            child: _buildAmbiencePill(),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 11,
            child: _buildBreathePill(),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 10,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _buildReminderSquircle()),
                const SizedBox(height: 12),
                Expanded(child: _buildStreakSquircle(streak: streak)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAmbiencePill() {
    final pct = (_ambienceLevel * 100).round();
    return NeuRaisedBox(
      key: const ValueKey('normal-profile-ambience-pill'),
      radius: 44,
      depth: 0.95,
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 14),
      child: Column(
        children: [
          neuSvg(svgCloudDrop(kNeuInk), size: 18),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '$pct%',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
                color: kNeuInk,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const Text(
            'ambience',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w500,
              color: kNeuMuted,
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                void updateFromDy(double dy) {
                  final next =
                      (1.0 - (dy / constraints.maxHeight)).clamp(0.10, 1.0);
                  setState(() => _ambienceLevel = next);
                  final wantSound = next >= 0.25;
                  if (wantSound != widget.soundOn) {
                    widget.onToggleSound(wantSound);
                  }
                }

                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (d) {
                    AppHaptics.selection();
                    updateFromDy(d.localPosition.dy);
                  },
                  onVerticalDragUpdate: (d) => updateFromDy(d.localPosition.dy),
                  child: SizedBox(
                    width: 46,
                    child: NeuRecessedWell(
                      radius: 23,
                      depth: 0.9,
                      child: AnimatedBuilder(
                        animation: _ambientCtrl,
                        builder: (_, __) => CustomPaint(
                          painter: LiquidWavePainter(
                            level: _ambienceLevel,
                            phase: _ambientCtrl.value,
                          ),
                        ),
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

  Widget _buildBreathePill() {
    return GestureDetector(
      key: const ValueKey('normal-profile-breathe-pill'),
      onTap: _toggleBreathe,
      child: NeuRaisedBox(
        radius: 44,
        depth: 0.95,
        padding: const EdgeInsets.fromLTRB(10, 18, 10, 16),
        child: AnimatedBuilder(
          animation: _breatheCtrl,
          builder: (context, _) {
            final t = _breatheCtrl.value;
            final phase = _breathePhaseLabel(t);
            final orbScale = _breatheOrbScale(t);
            return Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Text(
                      'Breathe',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: kNeuInk,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      '4 · 7 · 8 rhythm',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w500,
                        color: kNeuMuted,
                      ),
                    ),
                  ],
                ),
                SizedBox(
                  width: 84,
                  height: 84,
                  child: NeuRecessedWell(
                    circle: true,
                    depth: 0.95,
                    child: Center(
                      child: Transform.scale(
                        scale: orbScale,
                        child: SizedBox(
                          width: 48,
                          height: 48,
                          child: NeuRaisedBox(
                            circle: true,
                            depth: 0.7,
                            color: kNeuSurfaceLight,
                            child: Center(
                              child: Container(
                                width: 20,
                                height: 20,
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: RadialGradient(
                                    colors: [
                                      Color(0xFFFFB296),
                                      kNeuCoral,
                                      Color(0x00FF6D3F),
                                    ],
                                    stops: [0.0, 0.55, 1.0],
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: kNeuCoralGlow,
                                      blurRadius: 10,
                                      spreadRadius: 2,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      phase,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: kNeuInk,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      'cycle $_breatheCycle of 6',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w500,
                        color: kNeuMuted,
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildReminderSquircle() {
    return NeuRaisedBox(
      key: const ValueKey('normal-profile-reminder-squircle'),
      radius: 28,
      depth: 0.9,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          GestureDetector(
            onTap: widget.onPickReminder,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Sound',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: kNeuInk,
                  ),
                ),
                Text(
                  'daily ${widget.reminderText}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w500,
                    color: kNeuMuted,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: NeuCoralSwitch(
                value: widget.soundOn,
                onChanged: widget.onToggleSound,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStreakSquircle({required int streak}) {
    final progress = (streak / 14).clamp(0.14, 1.0);
    return NeuRaisedBox(
      key: const ValueKey('normal-profile-streak-squircle'),
      radius: 28,
      depth: 0.9,
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Center(
              child: AspectRatio(
                aspectRatio: 1,
                child: SizedBox(
                  width: 68,
                  height: 68,
                  child: NeuRecessedWell(
                    circle: true,
                    depth: 0.85,
                    child: CustomPaint(
                      painter: StreakRingPainter(progress: progress),
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(11),
                          child: NeuRaisedBox(
                            circle: true,
                            depth: 0.55,
                            color: kNeuSurfaceLight,
                            child: Center(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  '$streak',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: kNeuInk,
                                    fontFeatures: [FontFeature.tabularFigures()],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'day streak',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w500,
              color: kNeuMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWeekRhythmCard() {
    const letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final week = PracticeProgress.instance.thisWeekDays;
    final pct = PracticeProgress.instance.weekConsistencyPercent;

    return NeuRaisedBox(
      key: const ValueKey('normal-profile-week-card'),
      radius: 28,
      depth: 0.9,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'This Week',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                    color: kNeuInk,
                  ),
                ),
              ),
              Text(
                '$pct% rhythm',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: kNeuCoral,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              for (var i = 0; i < 7; i++) ...[
                if (i > 0) const SizedBox(width: 7),
                Expanded(
                  child: Builder(builder: (_) {
                    final done = week[i].done;
                    final isToday = week[i].isToday;
                    return AspectRatio(
                    aspectRatio: 1,
                    child: done || isToday
                        ? Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: done
                                  ? const LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [kNeuCoralMid, kNeuCoral],
                                    )
                                  : null,
                              color: done ? null : kNeuSurfaceLight,
                              border: !done && isToday
                                  ? Border.all(color: kNeuCoral, width: 1.8)
                                  : null,
                              boxShadow: done
                                  ? const [
                                      BoxShadow(
                                        color: kNeuCoralGlow,
                                        blurRadius: 8,
                                        offset: Offset(0, 3),
                                      ),
                                    ]
                                  : null,
                            ),
                            alignment: Alignment.center,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                letters[i],
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: done ? Colors.white : kNeuInk,
                                ),
                              ),
                            ),
                          )
                        : NeuRecessedWell(
                            circle: true,
                            depth: 0.7,
                            child: Center(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  letters[i],
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: kNeuMuted,
                                  ),
                                ),
                              ),
                            ),
                          ),
                  );
                  }),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickHubGrid({required int coins}) {
    final earned = EconomyMirror.instance.live
        ? FxBook.instance.formatCents(EconomyMirror.instance.lifetimeCents)
        : '$coins coins';
    final cartCount = CartBag.instance.cartCount;
    final ownedCount = Entitlements.instance.owned.length;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _hubTile(
                icon: Icons.bookmark_border_rounded,
                title: 'Saved Words',
                subtitle: 'Bookmarked list',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const SavedWordsScreen(),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _hubTile(
                icon: Icons.account_balance_wallet_outlined,
                title: 'NowssB Earn',
                subtitle: earned,
                accent: true,
                onTap: () => Programmes.open(context, Programme.earn),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _hubTile(
                icon: Icons.shopping_bag_outlined,
                title: 'Cart & Orders',
                subtitle: cartCount > 0
                    ? '$cartCount in cart'
                    : '$ownedCount owned',
                onTap: () => widget.onOpenShop(cartCount > 0 ? 'Cart' : 'Orders'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _hubTile(
                icon: Icons.auto_awesome_outlined,
                title: 'NowssB Plus',
                subtitle:
                    Entitlements.instance.activeTier != null ? 'Active' : 'All origins',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const SubscriptionScreen(),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _hubTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    bool accent = false,
  }) {
    return GestureDetector(
      onTap: () {
        AppHaptics.selection();
        onTap();
      },
      child: NeuRaisedBox(
        radius: 24,
        depth: 0.85,
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: accent
                    ? kNeuCoral.withValues(alpha: 0.16)
                    : kNeuRecessDark.withValues(alpha: 0.32),
              ),
              child: Icon(
                icon,
                size: 18,
                color: accent ? kNeuCoral : kNeuInk,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: kNeuInk,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: accent ? kNeuCoral : kNeuMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAccountPrefsCard() {
    return NeuRaisedBox(
      key: const ValueKey('normal-profile-prefs-card'),
      radius: 28,
      depth: 0.9,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Account & Preferences',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
              color: kNeuInk,
            ),
          ),
          const SizedBox(height: 10),
          _prefNavRow(
            label: 'Complete Profile',
            value: widget.memberSince,
            onTap: () {
              final uid = NwsbFirebase.ready
                  ? (FirebaseAuth.instance.currentUser?.uid ?? '')
                  : '';
              if (uid.isEmpty) {
                widget.onEditName();
                return;
              }
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => CompleteProfilePage(
                    uid: uid,
                    editing: true,
                    onDone: () => Navigator.of(context).maybePop(),
                  ),
                ),
              );
            },
          ),
          _divider(),
          _prefNavRow(
            label: 'Edit Name & Photo',
            value: widget.displayName,
            onTap: widget.onEditName,
          ),
          _divider(),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Practice Duration',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: kNeuInk,
                    ),
                  ),
                ),
                NeuCircleButton(
                  size: 30,
                  onTap: () => widget.onStepDuration(-15),
                  child: const Icon(Icons.remove_rounded, size: 15, color: kNeuInk),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 62,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      widget.durationText,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: kNeuInk,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                NeuCircleButton(
                  size: 30,
                  onTap: () => widget.onStepDuration(15),
                  child: const Icon(Icons.add_rounded, size: 15, color: kNeuInk),
                ),
              ],
            ),
          ),
          _divider(),
          _prefNavRow(
            label: 'Daily Reminder',
            value: widget.reminderText,
            onTap: widget.onPickReminder,
          ),
          _divider(),
          _prefNavRow(
            label: 'App Settings',
            value: 'Preferences',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const AppSettingsScreen(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _prefNavRow({
    required String label,
    required String value,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        AppHaptics.selection();
        onTap();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 11),
        child: Row(
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: kNeuInk,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.right,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: kNeuMuted,
                ),
              ),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right_rounded, size: 18, color: kNeuFaint),
          ],
        ),
      ),
    );
  }

  Widget _divider() => Container(
        height: 1,
        color: kNeuRecessDark.withValues(alpha: 0.4),
      );

  Widget _buildSignOutPill() {
    return GestureDetector(
      key: const ValueKey('normal-profile-signout'),
      onTap: widget.onSignOut,
      child: NeuRaisedBox(
        radius: 22,
        depth: 0.75,
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: const Center(
          child: Text(
            'Sign Out',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Color(0xFFB33A2B),
            ),
          ),
        ),
      ),
    );
  }
}
