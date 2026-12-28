/// Normal-home Profile screen matched dot-to-dot to the tactile neumorphic
/// sage-gray (#DFE4E0) + glowing coral-orange (#FF6D3F) aesthetic.
///
/// Zero background video, smooth animations, and 100% real NowssB features:
/// active word selector & Player launcher, today's practice dial, persisted
/// audio volume slider, word mastery card, daily reminder switch, streak ring,
/// weekly rhythm, Earn, Cart, Plus, and account preferences.
library;

import 'package:nowssb/widgets/nowssb_icon.dart';
import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../weather/weather_screen.dart';

import '../../data/app_haptics.dart';
import '../../data/profile_photo.dart';
import '../../data/cart_bag.dart';
import '../../data/content.dart';
import '../../data/earn_wallet.dart';
import '../../data/entitlements.dart';
import '../../data/firebase.dart';
import '../../data/models.dart';
import '../../data/practice_progress.dart';
import '../../data/settings.dart';
import '../../features/account/complete_profile_page.dart';
import '../../features/economy/economy_api.dart';
import '../../features/economy/money.dart';
import '../../features/notifications/notif_categories.dart';
import '../../features/notifications/notif_prefs.dart';
import '../../features/notifications/notif_scheduler.dart';
import '../../features/programs/program_router.dart';
import '../../widgets/earn_tier_svg.dart';
import '../../shell/nav_shell.dart';
import '../app_settings.dart';
import '../practice_player.dart';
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
  late final AnimationController _launchFillCtrl;
  late final AnimationController _orbPulseCtrl;

  int _wordIndex = 0;
  bool _launching = false;

  @override
  void initState() {
    super.initState();

    _entranceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 560),
    )..forward();

    _ambientCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 7),
    )..repeat();

    _launchFillCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );

    _orbPulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _entranceCtrl.dispose();
    _ambientCtrl.dispose();
    _launchFillCtrl.dispose();
    _orbPulseCtrl.dispose();
    super.dispose();
  }

  /// Real words available to practice from [ContentStore.instance.library].
  /// Prefers unlocked/owned words first, falling back to the full library.
  List<Word> _availableWords() {
    final all = ContentStore.instance.library;
    if (all.isEmpty) return const [];
    final unlocked =
        all.where((w) => Entitlements.instance.canOpenWord(w)).toList();
    return unlocked.isNotEmpty ? unlocked : all;
  }

  Word? _activeWord(List<Word> words) {
    if (words.isEmpty) return null;
    final idx = ((_wordIndex % words.length) + words.length) % words.length;
    return words[idx];
  }

  void _cycleWord(int delta, List<Word> words) {
    AppHaptics.selection();
    if (words.isEmpty) {
      NavScope.goTo(context, 1);
      return;
    }
    setState(() {
      _wordIndex = ((_wordIndex + delta) % words.length + words.length) %
          words.length;
    });
  }

  void _openWordInPlayer(Word? word) {
    AppHaptics.selection();
    if (word == null) {
      NavScope.goTo(context, 1);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PracticePlayerScreen(
          words: [word],
          title: word.word,
          showIntro: false,
        ),
      ),
    );
  }

  Future<void> _startPracticeCapsule(Word? word) async {
    if (_launching) return;
    AppHaptics.selection();
    setState(() => _launching = true);
    await _launchFillCtrl.forward();
    if (!mounted) return;
    if (word != null) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => PracticePlayerScreen(
            words: [word],
            title: word.word,
            showIntro: false,
          ),
        ),
      );
    } else {
      NavScope.goTo(context, 1);
    }
    if (!mounted) return;
    setState(() => _launching = false);
    unawaited(_launchFillCtrl.reverse());
  }

  Future<void> _toggleDailyReminder(bool enabled) async {
    AppHaptics.selection();
    await NotifPrefs.instance.setOn(NotifCategories.wordOfDay, enabled);
    try {
      await NotifScheduler.instance.replan();
    } catch (e) {
      debugPrint('NowssB reminder toggle replan: $e');
    }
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
                ContentStore.instance,
                Settings.instance,
                NotifPrefs.instance,
              ]),
              builder: (context, _) {
                final streak = EconomyMirror.instance.live
                    ? EconomyMirror.instance.streak
                    : PracticeProgress.instance.streak;
                final coins = EconomyMirror.instance.coins;
                final words = _availableWords();
                final activeWord = _activeWord(words);
                final todayCount = PracticeProgress.instance.todaySessions;
                const dailyGoal = PracticeProgress.dailyPracticeGoal;
                final dialProgress =
                    (todayCount / dailyGoal).clamp(0.0, 1.0);
                final unlockedCount = words.isNotEmpty
                    ? words.length
                    : Entitlements.instance.owned.length;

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
                      136 + MediaQuery.paddingOf(context).bottom,
                    ),
                    children: [
                      _buildHeroCard(
                        streak: streak,
                        words: words,
                        activeWord: activeWord,
                        todayCount: todayCount,
                        dailyGoal: dailyGoal,
                        dialProgress: dialProgress,
                      ),
                      const SizedBox(height: 18),
                      _buildPracticeCapsule(activeWord: activeWord),
                      const SizedBox(height: 20),
                      _buildThreeColumnBento(
                        streak: streak,
                        unlockedCount: unlockedCount,
                        practicedWords: PracticeProgress.instance.uniqueWords,
                      ),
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
    required List<Word> words,
    required Word? activeWord,
    required int todayCount,
    required int dailyGoal,
    required double dialProgress,
  }) {
    final now = DateTime.now();
    final initial = widget.displayName.trim().isNotEmpty
        ? widget.displayName.trim()[0].toUpperCase()
        : 'P';
    final streakCode = streak.toString().padLeft(2, '0');
    final wordTitle = activeWord?.word.isNotEmpty == true
        ? activeWord!.word
        : 'Ohayo';
    final stageCount = activeWord?.stages.length ?? 0;
    final stagePill =
        stageCount > 1 ? '$stageCount STAGES' : 'STAGE 1';
    final stageSub =
        stageCount > 1 ? '$wordTitle · $stageCount stages' : '$wordTitle · Stage 1';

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

          // Current word & practice stage recessed well
          NeuRecessedWell(
            key: const ValueKey('normal-profile-current-word-well'),
            radius: 24,
            depth: 0.9,
            padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _openWordInPlayer(activeWord),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Current word',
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
                            Flexible(
                              child: Text(
                                wordTitle.toUpperCase(),
                                key: const ValueKey('normal-profile-active-word'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.5,
                                  color: kNeuInk,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: kNeuRecessDark.withValues(alpha: 0.45),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                stagePill,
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
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                NeuCircleButton(
                  size: 40,
                  tooltip: 'Daily Reminder',
                  onTap: widget.onPickReminder,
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
                    onTap: () => _openWordInPlayer(activeWord),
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
                                active: todayCount > 0,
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
                                        '$todayCount / $dailyGoal',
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
                                      const Text(
                                        'words today',
                                        style: TextStyle(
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
                          key: const ValueKey('normal-profile-word-orb'),
                          onTap: () => _openWordInPlayer(activeWord),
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
                          onTap: () => _openWordInPlayer(activeWord),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              stageSub,
                              maxLines: 1,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: kNeuInk,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        NeuPeanutControl(
                          playing: false,
                          leftKey: const ValueKey('normal-profile-word-prev'),
                          rightKey: const ValueKey('normal-profile-word-next'),
                          onLeftTap: () => _cycleWord(-1, words),
                          onRightTap: () => _cycleWord(1, words),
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
    final bundled = ProfilePhoto.instance.filePath;
    if (widget.photo != null) {
      inner = ClipOval(
        child: Image.file(
          widget.photo!,
          width: 34,
          height: 34,
          fit: BoxFit.cover,
        ),
      );
    } else if (bundled != null && bundled.startsWith('assets/')) {
      inner = ClipOval(
        child: Image.asset(
          bundled,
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
      inner = ClipOval(
        child: Image.asset(
          'assets/avatars/figurine_headphones.webp',
          width: 34,
          height: 34,
          fit: BoxFit.cover,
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

  Widget _buildPracticeCapsule({required Word? activeWord}) {
    return NeuRaisedBox(
      key: const ValueKey('normal-profile-practice-capsule'),
      radius: 34,
      depth: 0.95,
      padding: const EdgeInsets.all(10),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              key: const ValueKey('normal-profile-start-practice'),
              onTap: () => _startPracticeCapsule(activeWord),
              child: SizedBox(
                height: 54,
                child: NeuRecessedWell(
                  radius: 27,
                  depth: 0.9,
                  child: AnimatedBuilder(
                    animation: _launchFillCtrl,
                    builder: (context, _) {
                      final fill = Curves.easeOutCubic.transform(
                        _launchFillCtrl.value,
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
                                          Text(
                                            'Opening ${activeWord?.word ?? 'Practice'}…',
                                            style: const TextStyle(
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
                                          neuSvg(svgSparkle(kNeuInk), size: 16),
                                          const SizedBox(width: 8),
                                          const Text(
                                            'Start Practice',
                                            style: TextStyle(
                                              fontSize: 14.5,
                                              fontWeight: FontWeight.w600,
                                              letterSpacing: -0.2,
                                              color: kNeuInk,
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
          NeuCircleButton(
            key: const ValueKey('normal-profile-open-store'),
            size: 54,
            tooltip: 'Word Store',
            onTap: () => NavScope.goTo(context, 3),
            child: const IconlyIcon(
              Icons.add_rounded,
              size: 24,
              color: kNeuInk,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildThreeColumnBento({
    required int streak,
    required int unlockedCount,
    required int practicedWords,
  }) {
    const bentoHeight = 258.0;
    return SizedBox(
      height: bentoHeight,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 10,
            child: _buildAudioVolumePill(),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 11,
            child: _buildMasteryPill(
              unlockedCount: unlockedCount,
              practicedWords: practicedWords,
            ),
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

  Widget _buildAudioVolumePill() {
    final vol = Settings.instance.practiceVolume;
    final pct = (vol * 100).round();
    return NeuRaisedBox(
      key: const ValueKey('normal-profile-volume-pill'),
      radius: 44,
      depth: 0.95,
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 14),
      child: Column(
        children: [
          neuSvg(svgVolumeWave(kNeuInk), size: 18),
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
            'audio',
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
                      (1.0 - (dy / constraints.maxHeight)).clamp(0.0, 1.0);
                  unawaited(Settings.instance.setPracticeVolume(next));
                }

                return GestureDetector(
                  key: const ValueKey('normal-profile-volume-slider'),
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
                            level: vol.clamp(0.08, 1.0),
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

  Widget _buildMasteryPill({
    required int unlockedCount,
    required int practicedWords,
  }) {
    return GestureDetector(
      key: const ValueKey('normal-profile-mastery-pill'),
      onTap: () {
        AppHaptics.selection();
        NavScope.goTo(context, 2);
      },
      child: NeuRaisedBox(
        radius: 44,
        depth: 0.95,
        padding: const EdgeInsets.fromLTRB(10, 18, 10, 16),
        child: AnimatedBuilder(
          animation: _orbPulseCtrl,
          builder: (context, _) {
            final pulse = Curves.easeInOutSine.transform(_orbPulseCtrl.value);
            final scale = 0.88 + 0.14 * pulse;
            return Column(
              children: [
                const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'Your Words',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                      color: kNeuInk,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '$unlockedCount unlocked',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                      color: kNeuMuted,
                    ),
                  ),
                ),
                Expanded(
                  child: Center(
                    child: SizedBox(
                      width: 80,
                      height: 80,
                      child: NeuRecessedWell(
                        circle: true,
                        depth: 0.9,
                        child: Center(
                          child: Transform.scale(
                            scale: scale,
                            child: Container(
                              width: 50,
                              height: 50,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: kNeuSurfaceLight,
                                boxShadow: [
                                  BoxShadow(
                                    color: kNeuHighlight,
                                    offset: Offset(-3, -3),
                                    blurRadius: 6,
                                  ),
                                  BoxShadow(
                                    color: kNeuShadow,
                                    offset: Offset(4, 4),
                                    blurRadius: 8,
                                  ),
                                ],
                              ),
                              child: Center(
                                child: Container(
                                  width: 24,
                                  height: 24,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: const RadialGradient(
                                      colors: [
                                        kNeuCoral,
                                        kNeuCoralMid,
                                        Color(0x00FF6D3F),
                                      ],
                                      stops: [0.0, 0.55, 1.0],
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: kNeuCoral.withValues(
                                          alpha: 0.48 + 0.16 * pulse,
                                        ),
                                        blurRadius: 10 + 4 * pulse,
                                        spreadRadius: 1.5,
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
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '$practicedWords',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                      color: kNeuInk,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                const SizedBox(height: 1),
                const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'practiced',
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w500,
                      color: kNeuMuted,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildReminderSquircle() {
    final reminderOn = NotifPrefs.instance.isOn(NotifCategories.wordOfDay);
    return NeuRaisedBox(
      key: const ValueKey('normal-profile-reminder-card'),
      radius: 28,
      depth: 0.9,
      padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onPickReminder,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Reminder',
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                      color: kNeuInk,
                    ),
                  ),
                ),
                const SizedBox(height: 1),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'daily ${widget.reminderText}',
                    maxLines: 1,
                    style: const TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w500,
                      color: kNeuMuted,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          Center(
            child: NeuCoralSwitch(
              key: const ValueKey('normal-profile-reminder-switch'),
              value: reminderOn,
              onChanged: (v) => unawaited(_toggleDailyReminder(v)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStreakSquircle({required int streak}) {
    final progress = streak <= 0 ? 0.14 : (streak / 30).clamp(0.14, 1.0);
    return NeuRaisedBox(
      key: const ValueKey('normal-profile-streak-card'),
      radius: 28,
      depth: 0.9,
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 9),
      child: Column(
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
              child: Builder(
                builder: (context) {
                  final tierSpec = earnTierSpecFor(
                    title: EconomyMirror.instance.live
                        ? EconomyMirror.instance.sellerTier
                        : null,
                    wordsSold: EconomyMirror.instance.wordsSold,
                  );
                  return _hubTile(
                    icon: Icons.account_balance_wallet_outlined,
                    leadingWidget: const AnimatedEarnCoinsSvg(
                      size: 38,
                      borderRadius: 12,
                    ),
                    titleBadge: EarnVerificationBadgeSvg(
                      tier: tierSpec,
                      size: 14,
                    ),
                    title: 'NowssB Earn',
                    subtitle: earned,
                    accent: true,
                    onTap: () => Programmes.open(context, Programme.earn),
                  );
                },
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
    Widget? leadingWidget,
    Widget? titleBadge,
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
            leadingWidget ??
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: accent
                        ? kNeuCoral.withValues(alpha: 0.16)
                        : kNeuRecessDark.withValues(alpha: 0.32),
                  ),
                  child: IconlyIcon(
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
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: kNeuInk,
                          ),
                        ),
                      ),
                      if (titleBadge != null) ...[
                        const SizedBox(width: 4),
                        titleBadge,
                      ],
                    ],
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
                  child: const IconlyIcon(Icons.remove_rounded, size: 15, color: kNeuInk),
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
                  child: const IconlyIcon(Icons.add_rounded, size: 15, color: kNeuInk),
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
            label: 'Weather',
            value: 'Routine for today',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const WeatherScreen()),
            ),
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
            const IconlyIcon(Icons.chevron_right_rounded, size: 18, color: kNeuFaint),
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

