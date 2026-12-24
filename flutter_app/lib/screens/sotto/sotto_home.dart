/// Player Home Screen — matched dot-to-dot to Instagram DgK6VV4jS1l slide 4
/// (pure-black canvas, prismatic cobalt-and-copper aura, white dropdown circle
/// + centered title, dot-matrix percentage readout, 60-tick radial dial with
/// yellow-gold bottom equalizer spike & frosted glass sector wedge, iridescent
/// refractive glass central orb, 2x2 dark circular glass buttons with center
/// vertical axis + up-arrow + white bar, and minimal 2-line status footer)
/// with every Fashion Home & Player option wired cleanly below the fold and
/// in matching dark-glass sheets.
/// STRICT APP STORE COMPLIANCE: zero stress/calm/health/medical claims.
library;

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../data/app_haptics.dart';
import '../../data/content.dart';
import '../../data/models.dart';
import '../../data/practice_progress.dart';
import '../../data/settings.dart';
import '../../media/nwsb_video.dart';
import '../../media/video_pool.dart' show ClipPriority;
import '../../shell/nav_shell.dart' show NavClearance, NavScope;
import '../../widgets/home_menu_drawer.dart';
import '../app_settings.dart';
import '../daily_tasks.dart';
import '../music_picker_sheet.dart';
import '../my_routine.dart';
import '../personal_coach.dart';
import '../player_settings.dart';
import '../poster/poster_pages.dart' show TrendingScreen, posterPush;
import '../practice_player.dart';
import '../quotes_live.dart';
import '../sound_library.dart';
import '../store/ebooks_store.dart';
import '../store/meaning_store.dart';
import '../store/request_words.dart';
import '../store/word_atelier.dart';
import 'sotto_kit.dart';
import 'sotto_live_practice.dart';

class SottoHome extends StatefulWidget {
  const SottoHome({
    super.key,
    this.onOpenPlayer,
    this.onOpenLive,
    this.onOpenSettings,
    this.bottomInset = 0,
    this.currentWord,
    this.playing = false,
    this.stageNumber,
    this.stages = const [1, 2, 3],
    this.shuffle = false,
    this.loop = false,
    this.liked = false,
    this.volume = 1.0,
    this.learnedPercent,
    this.onTogglePlay,
    this.onPrev,
    this.onNext,
    this.onRestart,
    this.onToggleShuffle,
    this.onToggleLoop,
    this.onToggleLike,
    this.onCopyWord,
    this.onSelectStage,
    this.onOpenStages,
    this.onOpenMusicPicker,
    this.onVolumeChanged,
    this.onOpenMeaning,
    this.onOpenQueue,
    this.onOpenRoutine,
    this.onOpenSoundLibrary,
    this.onOpenStore,
    this.onMinimize,
  });

  final VoidCallback? onOpenPlayer;
  final VoidCallback? onOpenLive;
  final VoidCallback? onOpenSettings;
  final double bottomInset;

  // Live Player state bindings (all optional so standalone SottoHome works too).
  final Word? currentWord;
  final bool playing;
  final int? stageNumber;
  final List<int> stages;
  final bool shuffle;
  final bool loop;
  final bool liked;
  final double volume;
  final int? learnedPercent;

  final VoidCallback? onTogglePlay;
  final VoidCallback? onPrev;
  final VoidCallback? onNext;
  final VoidCallback? onRestart;
  final VoidCallback? onToggleShuffle;
  final VoidCallback? onToggleLoop;
  final VoidCallback? onToggleLike;
  final VoidCallback? onCopyWord;
  final ValueChanged<int>? onSelectStage;
  final VoidCallback? onOpenStages;
  final VoidCallback? onOpenMusicPicker;
  final ValueChanged<double>? onVolumeChanged;
  final VoidCallback? onOpenMeaning;
  final VoidCallback? onOpenQueue;
  final VoidCallback? onOpenRoutine;
  final VoidCallback? onOpenSoundLibrary;
  final VoidCallback? onOpenStore;
  final VoidCallback? onMinimize;

  @override
  State<SottoHome> createState() => _SottoHomeState();
}

class _SottoHomeState extends State<SottoHome>
    with SingleTickerProviderStateMixin {
  final ScrollController _scroll = ScrollController();
  final GlobalKey _optionsKey = GlobalKey();
  late final AnimationController _pulse;

  // Standalone fallbacks when SottoHome is rendered outside PracticePlayer.
  bool _localPlaying = false;
  bool _localShuffle = false;
  bool _localLoop = false;
  bool _localLiked = false;
  int _localStage = 1;
  double _localVolume = 1.0;

  @override
  void initState() {
    super.initState();
    _localPlaying = widget.playing;
    _localShuffle = widget.shuffle;
    _localLoop = widget.loop;
    _localLiked = widget.liked;
    _localStage = widget.stageNumber ?? 1;
    _localVolume = widget.volume;
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    )..repeat();
  }

  @override
  void didUpdateWidget(covariant SottoHome oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.onTogglePlay != null) _localPlaying = widget.playing;
    if (widget.onToggleShuffle != null) _localShuffle = widget.shuffle;
    if (widget.onToggleLoop != null) _localLoop = widget.loop;
    if (widget.onToggleLike != null) _localLiked = widget.liked;
    if (widget.stageNumber != null) _localStage = widget.stageNumber!;
    if (widget.onVolumeChanged != null) _localVolume = widget.volume;
  }

  @override
  void dispose() {
    _pulse.dispose();
    _scroll.dispose();
    super.dispose();
  }

  bool get _isPlaying =>
      widget.onTogglePlay != null ? widget.playing : _localPlaying;
  bool get _isShuffle =>
      widget.onToggleShuffle != null ? widget.shuffle : _localShuffle;
  bool get _isLoop => widget.onToggleLoop != null ? widget.loop : _localLoop;
  bool get _isLiked => widget.onToggleLike != null ? widget.liked : _localLiked;
  int get _activeStage => widget.stageNumber ?? _localStage;
  double get _activeVolume =>
      widget.onVolumeChanged != null ? widget.volume : _localVolume;

  Word? _resolvedWord() {
    if (widget.currentWord != null) return widget.currentWord;
    final lib = ContentStore.instance.library;
    return lib.isNotEmpty ? lib.first : null;
  }

  String _bedName() {
    final s = Settings.instance;
    if (!s.stageMusic) return 'Voice only';
    for (final b in kMusicBeds) {
      if (b.id == s.stageBed) return b.name;
    }
    return 'Soft chords';
  }

  void _push(Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  void _openPlayer({Word? word}) {
    AppHaptics.selection();
    if (widget.onOpenPlayer != null) {
      widget.onOpenPlayer!();
      return;
    }
    final all = ContentStore.instance.library;
    if (all.isEmpty) {
      NavScope.goTo(context, 1);
      return;
    }
    final startIdx = word != null
        ? all.indexWhere((w) => w.word == word.word).clamp(0, all.length - 1)
        : 0;
    final ordered = [...all.skip(startIdx), ...all.take(startIdx)];
    _push(PracticePlayerScreen(words: ordered, title: 'Daily Practice'));
  }

  void _openLive({String? wordTitle}) {
    AppHaptics.selection();
    if (widget.onOpenLive != null) {
      widget.onOpenLive!();
      return;
    }
    _push(
      SottoLivePracticeScreen(
        wordTitle: wordTitle,
        onOpenPlayer: () {
          Navigator.of(context).pop();
          _openPlayer();
        },
      ),
    );
  }

  void _openSettings() {
    AppHaptics.selection();
    if (widget.onOpenSettings != null) {
      widget.onOpenSettings!();
      return;
    }
    _push(const PlayerSettingsScreen());
  }

  void _togglePlay() {
    AppHaptics.selection();
    if (widget.onTogglePlay != null) {
      widget.onTogglePlay!();
      return;
    }
    setState(() => _localPlaying = !_localPlaying);
  }

  void _toggleShuffle() {
    AppHaptics.selection();
    if (widget.onToggleShuffle != null) {
      widget.onToggleShuffle!();
      return;
    }
    setState(() => _localShuffle = !_localShuffle);
  }

  void _toggleLoop() {
    AppHaptics.selection();
    if (widget.onToggleLoop != null) {
      widget.onToggleLoop!();
      return;
    }
    setState(() => _localLoop = !_localLoop);
  }

  void _toggleLike() {
    AppHaptics.selection();
    if (widget.onToggleLike != null) {
      widget.onToggleLike!();
      return;
    }
    setState(() => _localLiked = !_localLiked);
  }

  void _selectStage(int n) {
    AppHaptics.selection();
    if (widget.onSelectStage != null) {
      widget.onSelectStage!(n);
    } else {
      setState(() => _localStage = n);
    }
  }

  void _setVolume(double v) {
    if (widget.onVolumeChanged != null) {
      widget.onVolumeChanged!(v);
    } else {
      setState(() => _localVolume = v);
    }
  }

  void _copyWord(Word? word) {
    AppHaptics.selection();
    if (widget.onCopyWord != null) {
      widget.onCopyWord!();
      return;
    }
    if (word == null) return;
    final text =
        word.deva.isNotEmpty ? '${word.word} · ${word.deva}' : word.word;
    unawaited(Clipboard.setData(ClipboardData(text: text)));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Copied $text'),
          duration: const Duration(seconds: 1),
          backgroundColor: const Color(0xFF1A1A20),
        ),
      );
    }
  }

  void _openMusicSheet() {
    AppHaptics.selection();
    if (widget.onOpenMusicPicker != null) {
      widget.onOpenMusicPicker!();
      return;
    }
    final cur =
        Settings.instance.stageMusic ? Settings.instance.stageBed : 'voice';
    unawaited(
      showMusicPicker(
        context,
        current: cur,
        onPick: (id) async {
          await Settings.instance.setStageBed(id);
          if (mounted) setState(() {});
        },
      ),
    );
  }

  void _openMeaning() {
    AppHaptics.selection();
    if (widget.onOpenMeaning != null) {
      widget.onOpenMeaning!();
      return;
    }
    _push(const MeaningStoreScreen());
  }

  void _openSoundLibrary() {
    AppHaptics.selection();
    if (widget.onOpenSoundLibrary != null) {
      widget.onOpenSoundLibrary!();
      return;
    }
    _push(const SoundLibraryScreen());
  }

  void _openRoutine() {
    AppHaptics.selection();
    if (widget.onOpenRoutine != null) {
      widget.onOpenRoutine!();
      return;
    }
    _push(const MyRoutineScreen());
  }

  void _openStore() {
    AppHaptics.selection();
    if (widget.onOpenStore != null) {
      widget.onOpenStore!();
      return;
    }
    _push(const WordAtelierScreen());
  }

  void _scrollToOptions() {
    AppHaptics.selection();
    final ctx = _optionsKey.currentContext;
    if (ctx != null) {
      unawaited(
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 380),
          curve: Curves.easeOutCubic,
        ),
      );
    } else if (_scroll.hasClients) {
      unawaited(
        _scroll.animateTo(
          _scroll.position.maxScrollExtent * 0.5,
          duration: const Duration(milliseconds: 380),
          curve: Curves.easeOutCubic,
        ),
      );
    }
  }

  void _openStageAndQueueSheet() {
    AppHaptics.selection();
    final stages = widget.stages.isNotEmpty ? widget.stages : const [1, 2, 3];
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => _DarkGlassSheet(
        title: 'Stages & Queue',
        child: StatefulBuilder(
          builder: (ctx, setLocal) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  for (final n in stages)
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                          right: n == stages.last ? 0 : 8,
                        ),
                        child: _GlassChoicePill(
                          label: 'Stage $n',
                          active: _activeStage == n,
                          onTap: () {
                            _selectStage(n);
                            setLocal(() {});
                          },
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              _SheetActionTile(
                icon: Icons.queue_music_rounded,
                label: 'Up Next Queue',
                subtitle: 'Reorder or pick your next word',
                onTap: () {
                  Navigator.of(ctx).pop();
                  if (widget.onOpenQueue != null) {
                    widget.onOpenQueue!();
                  } else {
                    _openSoundLibrary();
                  }
                },
              ),
              _SheetActionTile(
                icon: Icons.graphic_eq_rounded,
                label: 'Sound Library',
                subtitle: 'Browse every word recording',
                onTap: () {
                  Navigator.of(ctx).pop();
                  _openSoundLibrary();
                },
              ),
              _SheetActionTile(
                icon: Icons.layers_outlined,
                label: 'All Stage Levels',
                subtitle: 'Open full stage selector',
                onTap: () {
                  Navigator.of(ctx).pop();
                  if (widget.onOpenStages != null) {
                    widget.onOpenStages!();
                  } else {
                    _openPlayer();
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openSoundMixSheet() {
    AppHaptics.selection();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => _DarkGlassSheet(
        title: 'Sound & Mix',
        child: ListenableBuilder(
          listenable: Settings.instance,
          builder: (ctx, _) {
            final curBed = Settings.instance.stageMusic
                ? Settings.instance.stageBed
                : 'voice';
            var vol = _activeVolume;
            return StatefulBuilder(
              builder: (ctx, setLocal) => Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      GestureDetector(
                        onTap: () {
                          final next = vol > 0 ? 0.0 : 1.0;
                          setLocal(() => vol = next);
                          _setVolume(next);
                        },
                        child: Icon(
                          vol > 0
                              ? Icons.volume_up_rounded
                              : Icons.volume_off_rounded,
                          color: kSottoWhite,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: SliderTheme(
                          data: SliderTheme.of(ctx).copyWith(
                            activeTrackColor: kSottoWhite,
                            inactiveTrackColor: const Color(0x2EFFFFFF),
                            thumbColor: kSottoWhite,
                            overlayColor: const Color(0x22FFFFFF),
                            trackHeight: 2.5,
                          ),
                          child: Slider(
                            value: vol.clamp(0.0, 1.0),
                            onChanged: (v) {
                              setLocal(() => vol = v);
                              _setVolume(v);
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final b in kMusicBeds)
                        _GlassChoicePill(
                          label: b.name,
                          active: curBed == b.id,
                          compact: true,
                          onTap: () async {
                            AppHaptics.selection();
                            await Settings.instance.setStageBed(b.id);
                            if (mounted) setState(() {});
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _SheetActionTile(
                    icon: Icons.music_note_rounded,
                    label: 'Preview & Pick Music Bed',
                    subtitle: 'Audition all 6 background sound beds',
                    onTap: () {
                      Navigator.of(ctx).pop();
                      _openMusicSheet();
                    },
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  void _openHeaderMenuSheet() {
    AppHaptics.selection();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0x33000000),
      builder: (ctx) => _DarkGlassSheet(
        title: 'My Player',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _SheetActionTile(
              icon: Icons.play_arrow_rounded,
              label: 'Open Player Screen',
              subtitle: 'Return to full word player',
              onTap: () {
                Navigator.of(ctx).pop();
                _openPlayer();
              },
            ),
            if (widget.onMinimize != null)
              _SheetActionTile(
                icon: Icons.keyboard_arrow_down_rounded,
                label: 'Minimize Player',
                subtitle: 'Keep listening while browsing',
                onTap: () {
                  Navigator.of(ctx).pop();
                  widget.onMinimize!();
                },
              ),
            _SheetActionTile(
              icon: Icons.tune_rounded,
              label: 'All Player & Home Options',
              subtitle: 'Jump to transport, beds, routine, store & more',
              onTap: () {
                Navigator.of(ctx).pop();
                _scrollToOptions();
              },
            ),
            _SheetActionTile(
              icon: Icons.menu_rounded,
              label: 'App Menu & Home Switcher',
              subtitle: 'Navigate across NowssB',
              onTap: () {
                Navigator.of(ctx).pop();
                unawaited(
                  showHomeMenuDrawer(
                    context,
                    goTab: (t) => NavScope.goTo(context, t),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final navClear = NavClearance.of(context);
    final bottomPad = math.max(widget.bottomInset, navClear);

    return ColoredBox(
      key: const ValueKey('sotto-home'),
      color: kSottoBg,
      child: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: Listenable.merge([
            PracticeProgress.instance,
            ContentStore.instance,
            Settings.instance,
          ]),
          builder: (context, _) {
            final prog = PracticeProgress.instance;
            final word = _resolvedWord();
            final wordName = word != null ? word.word : 'Konnichiwa';
            final practicedCount = prog.totalSessions;
            final pct = widget.learnedPercent ??
                (practicedCount > 0
                    ? (60 + practicedCount * 6).clamp(64, 99)
                    : 78);
            final timeLabel = _isPlaying
                ? 'Playing now'
                : DateFormat('h:mm a').format(DateTime.now());
            final stageList =
                widget.stages.isNotEmpty ? widget.stages : const [1, 2, 3];
            final curBed = Settings.instance.stageMusic
                ? Settings.instance.stageBed
                : 'voice';

            return LayoutBuilder(
              builder: (context, constraints) {
                final viewportH = math.max(540.0, constraints.maxHeight);
                final heroH = math.max(500.0, viewportH - bottomPad);
                final isCompact = heroH < 640;
                final dialSize = isCompact ? 196.0 : 224.0;
                final bigCircle = isCompact ? 78.0 : 88.0;
                final smallCircle = isCompact ? 58.0 : 66.0;
                final clusterH = isCompact ? 156.0 : 180.0;

                return SingleChildScrollView(
                  controller: _scroll,
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // ═══════════════════════════════════════════════════
                      // FIRST VIEWPORT — DOT-FOR-DOT DgK6VV4jS1l SLIDE 4
                      // ═══════════════════════════════════════════════════
                      SizedBox(
                        height: heroH,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            // 1. Prismatic cobalt + copper aura silhouette
                            //    (looping H.264 video with static first-frame
                            //    poster fallback on pure #000000 black).
                            Positioned(
                              top: -34,
                              left: 0,
                              right: 0,
                              height: heroH * 0.94,
                              child: IgnorePointer(
                                child: Center(
                                  child: SizedBox(
                                    width: math.min(constraints.maxWidth, 460),
                                    height: heroH * 0.90,
                                    child: const Stack(
                                      fit: StackFit.expand,
                                      children: [
                                        NwsbVideo(
                                          asset:
                                              'assets/flutter_video/player_home_aura.mp4',
                                          poster:
                                              'assets/images/player_home_aura.jpg',
                                          fit: BoxFit.cover,
                                          alignment: Alignment(0, -0.02),
                                          priority: ClipPriority.feature,
                                        ),
                                        // Seamless pure-black top & bottom dissolve
                                        DecoratedBox(
                                          decoration: BoxDecoration(
                                            gradient: LinearGradient(
                                              begin: Alignment.topCenter,
                                              end: Alignment.bottomCenter,
                                              stops: [0.0, 0.12, 0.76, 1.0],
                                              colors: [
                                                Color(0xFF000000),
                                                Color(0x00000000),
                                                Color(0x00000000),
                                                Color(0xFF000000),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),

                            // 2. Foreground UI column
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                              ),
                              child: Column(
                                children: [
                                  const SizedBox(height: 6),
                                  // Top header: white circle (▾) left, centered title
                                  SizedBox(
                                    height: 44,
                                    child: Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        Align(
                                          alignment: Alignment.centerLeft,
                                          child: Semantics(
                                            button: true,
                                            label: 'Player menu',
                                            child: GestureDetector(
                                              key: const ValueKey(
                                                'player-home-dropdown',
                                              ),
                                              onTap: _openHeaderMenuSheet,
                                              child: Container(
                                                width: 42,
                                                height: 42,
                                                decoration: const BoxDecoration(
                                                  color: Color(0xFFFFFFFF),
                                                  shape: BoxShape.circle,
                                                ),
                                                alignment: Alignment.center,
                                                child: CustomPaint(
                                                  size: const Size(10, 6),
                                                  painter:
                                                      _DownTrianglePainter(),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                        const Text(
                                          'My Player',
                                          key: ValueKey('player-home-title'),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: Color(0xFFFFFFFF),
                                            fontSize: 17.5,
                                            fontWeight: FontWeight.w500,
                                            letterSpacing: -0.2,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),

                                  SizedBox(height: isCompact ? 34 : 52),

                                  // Dot-matrix percentage readout (e.g. 78%)
                                  GestureDetector(
                                    key: const ValueKey('player-home-pct'),
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () => _openLive(wordTitle: wordName),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        SottoDotMatrixText(
                                          '$pct',
                                          dotSize: isCompact ? 4.4 : 5.2,
                                          color: const Color(0xFFFFFFFF),
                                        ),
                                        const SizedBox(width: 4),
                                        const Padding(
                                          padding: EdgeInsets.only(bottom: 1),
                                          child: Text(
                                            '%',
                                            style: TextStyle(
                                              color: Color(0xD9FFFFFF),
                                              fontSize: 14,
                                              fontWeight: FontWeight.w400,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),

                                  const Spacer(flex: 2),

                                  // Central precision radial dial + frosted wedge + iridescent orb
                                  SizedBox(
                                    width: dialSize,
                                    height: dialSize,
                                    child: AnimatedBuilder(
                                      animation: _pulse,
                                      builder: (context, child) {
                                        return Stack(
                                          alignment: Alignment.center,
                                          children: [
                                            CustomPaint(
                                              size: Size(dialSize, dialSize),
                                              painter: _PrecisionDialPainter(
                                                phase: _pulse.value,
                                                playing: _isPlaying,
                                                progress: pct / 100.0,
                                              ),
                                            ),
                                            child!,
                                          ],
                                        );
                                      },
                                      child: Semantics(
                                        button: true,
                                        label: _isPlaying
                                            ? 'Pause word'
                                            : 'Play word',
                                        child: GestureDetector(
                                          key: const ValueKey(
                                            'player-home-orb',
                                          ),
                                          onTap: _togglePlay,
                                          onLongPress: () {
                                            AppHaptics.selection();
                                            if (widget.onRestart != null) {
                                              widget.onRestart!();
                                            }
                                          },
                                          child: Container(
                                            width: isCompact ? 62 : 68,
                                            height: isCompact ? 62 : 68,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                color: const Color(0xC8FFFFFF),
                                                width: 1.0,
                                              ),
                                              boxShadow: const [
                                                BoxShadow(
                                                  color: Color(0x66FF9B52),
                                                  blurRadius: 18,
                                                  spreadRadius: 1,
                                                ),
                                              ],
                                            ),
                                            child: ClipOval(
                                              child: Stack(
                                                fit: StackFit.expand,
                                                children: [
                                                  Image.asset(
                                                    'assets/images/player_home_orb.png',
                                                    fit: BoxFit.cover,
                                                  ),
                                                  Center(
                                                    child: Icon(
                                                      _isPlaying
                                                          ? Icons.pause_rounded
                                                          : Icons
                                                              .graphic_eq_rounded,
                                                      color: const Color(
                                                        0xFFFFFFFF,
                                                      ),
                                                      size: 22,
                                                      shadows: const [
                                                        Shadow(
                                                          color: Color(
                                                            0x88000000,
                                                          ),
                                                          blurRadius: 6,
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),

                                  const Spacer(flex: 2),

                                  // 2x2 Dark Circular Glass Buttons + Center Vertical Axis
                                  SizedBox(
                                    width: math.min(
                                      constraints.maxWidth - 40,
                                      268,
                                    ),
                                    height: clusterH,
                                    child: Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        // Center vertical hairline + ↑ + white bar
                                        GestureDetector(
                                          key: const ValueKey(
                                            'player-home-more-bar',
                                          ),
                                          behavior: HitTestBehavior.opaque,
                                          onTap: _scrollToOptions,
                                          child: SizedBox(
                                            width: 28,
                                            height: clusterH,
                                            child: Column(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                Container(
                                                  width: 1,
                                                  height: isCompact ? 50 : 62,
                                                  decoration:
                                                      const BoxDecoration(
                                                    gradient: LinearGradient(
                                                      begin:
                                                          Alignment.topCenter,
                                                      end: Alignment
                                                          .bottomCenter,
                                                      colors: [
                                                        Color(
                                                          0x00FFFFFF,
                                                        ),
                                                        Color(
                                                          0x45FFFFFF,
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(height: 5),
                                                const Icon(
                                                  Icons.arrow_upward_rounded,
                                                  size: 12,
                                                  color: Color(0xFFFFFFFF),
                                                ),
                                                const SizedBox(height: 10),
                                                Container(
                                                  width: 2.0,
                                                  height: isCompact ? 42 : 50,
                                                  decoration: BoxDecoration(
                                                    color: const Color(
                                                      0xFFFFFFFF,
                                                    ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                      99,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),

                                        // Upper-Left Circle: Stages, Words & Queue
                                        Positioned(
                                          left: 16,
                                          top: 4,
                                          child: _Slide4CircleButton(
                                            key: const ValueKey(
                                              'player-home-btn-stages',
                                            ),
                                            size: bigCircle,
                                            semanticLabel:
                                                'Stages, words and queue',
                                            tint: const Color(0xBD121318),
                                            borderColor: const Color(
                                              0x1EFFFFFF,
                                            ),
                                            onTap: _openStageAndQueueSheet,
                                            child: CustomPaint(
                                              size: Size(
                                                bigCircle * 0.56,
                                                bigCircle * 0.56,
                                              ),
                                              painter: _SilverRingIconPainter(),
                                            ),
                                          ),
                                        ),

                                        // Upper-Right Circle: Live Practice (3 concentric circles + dot)
                                        Positioned(
                                          right: 16,
                                          top: 4,
                                          child: _Slide4CircleButton(
                                            key: const ValueKey(
                                              'player-home-btn-live',
                                            ),
                                            size: bigCircle,
                                            semanticLabel: 'Live practice',
                                            tint: const Color(0xA6101728),
                                            borderColor: const Color(
                                              0x28FFFFFF,
                                            ),
                                            onTap: () =>
                                                _openLive(wordTitle: wordName),
                                            child: CustomPaint(
                                              size: Size(
                                                bigCircle * 0.68,
                                                bigCircle * 0.68,
                                              ),
                                              painter:
                                                  _ConcentricTargetPainter(),
                                            ),
                                          ),
                                        ),

                                        // Lower-Left Circle: Music Beds & Volume Mix
                                        Positioned(
                                          left: 42,
                                          bottom: 4,
                                          child: _Slide4CircleButton(
                                            key: const ValueKey(
                                              'player-home-btn-music',
                                            ),
                                            size: smallCircle,
                                            semanticLabel:
                                                'Music beds and volume',
                                            tint: const Color(0xE6151519),
                                            borderColor: const Color(
                                              0x18FFFFFF,
                                            ),
                                            onTap: _openSoundMixSheet,
                                            child: CustomPaint(
                                              size: Size(
                                                smallCircle * 0.58,
                                                smallCircle * 0.58,
                                              ),
                                              painter:
                                                  _GlowPedestalIconPainter(),
                                            ),
                                          ),
                                        ),

                                        // Lower-Right Circle: All Player & Fashion Home Options
                                        Positioned(
                                          right: 42,
                                          bottom: 4,
                                          child: _Slide4CircleButton(
                                            key: const ValueKey(
                                              'player-home-btn-options',
                                            ),
                                            size: smallCircle,
                                            semanticLabel: 'All player options',
                                            tint: const Color(0xE619191E),
                                            borderColor: const Color(
                                              0x18FFFFFF,
                                            ),
                                            onTap: _scrollToOptions,
                                            child: CustomPaint(
                                              size: Size(
                                                smallCircle * 0.36,
                                                smallCircle * 0.36,
                                              ),
                                              painter:
                                                  _DoubleCheckGlyphPainter(),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),

                                  SizedBox(height: isCompact ? 10 : 14),

                                  // Bottom 2-line minimal status footer
                                  GestureDetector(
                                    key: const ValueKey('player-home-status'),
                                    behavior: HitTestBehavior.opaque,
                                    onTap: _openSoundMixSheet,
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          '$wordName // Stage $_activeStage · ${_bedName()}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            color: Color(0xFF74747C),
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w400,
                                            letterSpacing: 0.15,
                                          ),
                                        ),
                                        const SizedBox(height: 5),
                                        GestureDetector(
                                          behavior: HitTestBehavior.opaque,
                                          onTap: _openRoutine,
                                          child: FittedBox(
                                            fit: BoxFit.scaleDown,
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                const Text(
                                                  'Last Practice',
                                                  maxLines: 1,
                                                  style: TextStyle(
                                                    color: Color(0xFFF2F2F7),
                                                    fontSize: 12.5,
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                ),
                                                const SizedBox(width: 16),
                                                const Icon(
                                                  Icons.wb_sunny_outlined,
                                                  size: 13.5,
                                                  color: Color(0xFFF2F2F7),
                                                ),
                                                const SizedBox(width: 5),
                                                Text(
                                                  timeLabel,
                                                  maxLines: 1,
                                                  style: const TextStyle(
                                                    color: Color(0xFFF2F2F7),
                                                    fontSize: 12.5,
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      // ═══════════════════════════════════════════════════
                      // BELOW THE FOLD — ALL FASHION HOME & PLAYER OPTIONS
                      // (Same pure-black, dot-matrix & dark-glass language)
                      // ═══════════════════════════════════════════════════
                      Padding(
                        key: _optionsKey,
                        padding: EdgeInsets.fromLTRB(
                          18,
                          12,
                          18,
                          bottomPad + 28,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Section 1: Now Playing Transport
                            const _SectionEyebrow('NOW PLAYING'),
                            const SizedBox(height: 10),
                            _DarkGlassCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              wordName,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                color: kSottoWhite,
                                                fontSize: 18,
                                                fontWeight: FontWeight.w600,
                                                letterSpacing: -0.3,
                                              ),
                                            ),
                                            if (word != null &&
                                                word.deva.isNotEmpty)
                                              Padding(
                                                padding: const EdgeInsets.only(
                                                  top: 2,
                                                ),
                                                child: Text(
                                                  word.deva,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    color: kSottoMuted,
                                                    fontSize: 13,
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                      _MiniCircleIcon(
                                        key: const ValueKey(
                                          'player-home-opt-like',
                                        ),
                                        icon: _isLiked
                                            ? Icons.favorite_rounded
                                            : Icons.favorite_border_rounded,
                                        active: _isLiked,
                                        tooltip: 'Save word',
                                        onTap: _toggleLike,
                                      ),
                                      const SizedBox(width: 8),
                                      _MiniCircleIcon(
                                        key: const ValueKey(
                                          'player-home-opt-copy',
                                        ),
                                        icon: Icons.copy_rounded,
                                        tooltip: 'Copy word',
                                        onTap: () => _copyWord(word),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 14),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      _MiniCircleIcon(
                                        key: const ValueKey(
                                          'player-home-opt-shuffle',
                                        ),
                                        icon: Icons.shuffle_rounded,
                                        active: _isShuffle,
                                        tooltip: 'Shuffle',
                                        onTap: _toggleShuffle,
                                      ),
                                      _MiniCircleIcon(
                                        key: const ValueKey(
                                          'player-home-opt-prev',
                                        ),
                                        icon: Icons.skip_previous_rounded,
                                        tooltip: 'Previous word',
                                        onTap: () {
                                          AppHaptics.selection();
                                          if (widget.onPrev != null) {
                                            widget.onPrev!();
                                          } else {
                                            _openPlayer();
                                          }
                                        },
                                      ),
                                      GestureDetector(
                                        key: const ValueKey(
                                          'player-home-opt-play',
                                        ),
                                        onTap: _togglePlay,
                                        child: Container(
                                          width: 50,
                                          height: 50,
                                          decoration: const BoxDecoration(
                                            color: Color(0xFFFFFFFF),
                                            shape: BoxShape.circle,
                                          ),
                                          child: Icon(
                                            _isPlaying
                                                ? Icons.pause_rounded
                                                : Icons.play_arrow_rounded,
                                            color: const Color(0xFF000000),
                                            size: 26,
                                          ),
                                        ),
                                      ),
                                      _MiniCircleIcon(
                                        key: const ValueKey(
                                          'player-home-opt-next',
                                        ),
                                        icon: Icons.skip_next_rounded,
                                        tooltip: 'Next word',
                                        onTap: () {
                                          AppHaptics.selection();
                                          if (widget.onNext != null) {
                                            widget.onNext!();
                                          } else {
                                            _openPlayer();
                                          }
                                        },
                                      ),
                                      _MiniCircleIcon(
                                        key: const ValueKey(
                                          'player-home-opt-loop',
                                        ),
                                        icon: Icons.repeat_rounded,
                                        active: _isLoop,
                                        tooltip: 'Repeat',
                                        onTap: _toggleLoop,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 18),

                            // Section 2: Stage & Music Bed Mix
                            const _SectionEyebrow('STAGE & SOUND BED'),
                            const SizedBox(height: 10),
                            _DarkGlassCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    children: [
                                      for (final n in stageList)
                                        Expanded(
                                          child: Padding(
                                            padding: EdgeInsets.only(
                                              right:
                                                  n == stageList.last ? 0 : 8,
                                            ),
                                            child: _GlassChoicePill(
                                              key: ValueKey(
                                                'player-home-stage-$n',
                                              ),
                                              label: 'Stage $n',
                                              active: _activeStage == n,
                                              onTap: () => _selectStage(n),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      for (final b in kMusicBeds)
                                        _GlassChoicePill(
                                          key: ValueKey(
                                            'player-home-bed-${b.id}',
                                          ),
                                          label: b.name,
                                          active: curBed == b.id,
                                          compact: true,
                                          onTap: () async {
                                            AppHaptics.selection();
                                            await Settings.instance.setStageBed(
                                              b.id,
                                            );
                                            if (mounted) setState(() {});
                                          },
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      GestureDetector(
                                        key: const ValueKey(
                                          'player-home-opt-mute',
                                        ),
                                        onTap: () {
                                          AppHaptics.selection();
                                          _setVolume(
                                            _activeVolume > 0 ? 0.0 : 1.0,
                                          );
                                        },
                                        child: Icon(
                                          _activeVolume > 0
                                              ? Icons.volume_up_rounded
                                              : Icons.volume_off_rounded,
                                          color: kSottoWhite,
                                          size: 19,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: SliderTheme(
                                          data:
                                              SliderTheme.of(context).copyWith(
                                            activeTrackColor: kSottoWhite,
                                            inactiveTrackColor: const Color(
                                              0x2EFFFFFF,
                                            ),
                                            thumbColor: kSottoWhite,
                                            overlayColor: const Color(
                                              0x22FFFFFF,
                                            ),
                                            trackHeight: 2.5,
                                          ),
                                          child: Slider(
                                            value: _activeVolume.clamp(
                                              0.0,
                                              1.0,
                                            ),
                                            onChanged: _setVolume,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 18),

                            // Section 3: Player Tools (all PracticePlayer options)
                            const _SectionEyebrow('PLAYER TOOLS'),
                            const SizedBox(height: 10),
                            _OptionGrid(
                              items: [
                                _OptionItem(
                                  key: const ValueKey('opt-live-practice'),
                                  icon: Icons.graphic_eq_rounded,
                                  label: 'Live Practice',
                                  onTap: () => _openLive(wordTitle: wordName),
                                ),
                                _OptionItem(
                                  key: const ValueKey('opt-meaning'),
                                  icon: Icons.menu_book_outlined,
                                  label: 'Meaning',
                                  onTap: _openMeaning,
                                ),
                                _OptionItem(
                                  key: const ValueKey('opt-sound-library'),
                                  icon: Icons.library_music_outlined,
                                  label: 'Sound Library',
                                  onTap: _openSoundLibrary,
                                ),
                                _OptionItem(
                                  key: const ValueKey('opt-queue'),
                                  icon: Icons.queue_music_rounded,
                                  label: 'Up Next',
                                  onTap: () {
                                    AppHaptics.selection();
                                    if (widget.onOpenQueue != null) {
                                      widget.onOpenQueue!();
                                    } else {
                                      _openSoundLibrary();
                                    }
                                  },
                                ),
                                _OptionItem(
                                  key: const ValueKey('opt-routine'),
                                  icon: Icons.calendar_today_rounded,
                                  label: 'My Routine',
                                  onTap: _openRoutine,
                                ),
                                _OptionItem(
                                  key: const ValueKey('opt-request-word'),
                                  icon: Icons.edit_outlined,
                                  label: 'Request Word',
                                  onTap: () {
                                    AppHaptics.selection();
                                    openRequestWords(context);
                                  },
                                ),
                                _OptionItem(
                                  key: const ValueKey('opt-restart'),
                                  icon: Icons.replay_rounded,
                                  label: 'Restart',
                                  onTap: () {
                                    AppHaptics.selection();
                                    if (widget.onRestart != null) {
                                      widget.onRestart!();
                                    } else {
                                      _togglePlay();
                                    }
                                  },
                                ),
                                _OptionItem(
                                  key: const ValueKey('opt-player-settings'),
                                  icon: Icons.tune_rounded,
                                  label: 'Settings',
                                  onTap: _openSettings,
                                ),
                              ],
                            ),

                            const SizedBox(height: 18),

                            // Section 4: Fashion Home Shortcuts
                            const _SectionEyebrow('EXPLORE NOWSSB'),
                            const SizedBox(height: 10),
                            _OptionGrid(
                              items: [
                                _OptionItem(
                                  key: const ValueKey('opt-store'),
                                  icon: Icons.storefront_outlined,
                                  label: 'Store & Atelier',
                                  onTap: _openStore,
                                ),
                                _OptionItem(
                                  key: const ValueKey('opt-quotes'),
                                  icon: Icons.format_quote_rounded,
                                  label: 'Quotes',
                                  onTap: () {
                                    AppHaptics.selection();
                                    _push(const QuotesWeekScreen());
                                  },
                                ),
                                _OptionItem(
                                  key: const ValueKey('opt-daily-tasks'),
                                  icon: Icons.checklist_rounded,
                                  label: 'Daily Tasks',
                                  onTap: () {
                                    AppHaptics.selection();
                                    _push(const DailyTasksPage());
                                  },
                                ),
                                _OptionItem(
                                  key: const ValueKey('opt-trending'),
                                  icon: Icons.local_fire_department_outlined,
                                  label: 'Trending',
                                  onTap: () {
                                    AppHaptics.selection();
                                    posterPush(context, const TrendingScreen());
                                  },
                                ),
                                _OptionItem(
                                  key: const ValueKey('opt-coach'),
                                  icon: Icons.auto_awesome_outlined,
                                  label: 'Personal Coach',
                                  onTap: () {
                                    AppHaptics.selection();
                                    _push(const PersonalCoachScreen());
                                  },
                                ),
                                _OptionItem(
                                  key: const ValueKey('opt-ebooks'),
                                  icon: Icons.auto_stories_outlined,
                                  label: 'Ebooks',
                                  onTap: () {
                                    AppHaptics.selection();
                                    _push(const EbooksStoreScreen());
                                  },
                                ),
                                _OptionItem(
                                  key: const ValueKey('opt-app-settings'),
                                  icon: Icons.settings_outlined,
                                  label: 'App Settings',
                                  onTap: () {
                                    AppHaptics.selection();
                                    _push(const AppSettingsScreen());
                                  },
                                ),
                                _OptionItem(
                                  key: const ValueKey('opt-home-menu'),
                                  icon: Icons.menu_rounded,
                                  label: 'Menu',
                                  onTap: () {
                                    AppHaptics.selection();
                                    unawaited(
                                      showHomeMenuDrawer(
                                        context,
                                        goTab: (t) => NavScope.goTo(context, t),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// CUSTOM PAINTERS — DOT-FOR-DOT MATCH TO DgK6VV4jS1l SLIDE 2 / 3 / 4 / 5
// ═══════════════════════════════════════════════════════════════════════════

class _DownTrianglePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(p, Paint()..color = const Color(0xFF000000));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _PrecisionDialPainter extends CustomPainter {
  const _PrecisionDialPainter({
    required this.phase,
    required this.playing,
    required this.progress,
  });

  final double phase;
  final bool playing;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final outerR = size.width * 0.48;
    final innerR = size.width * 0.285;
    final orbR = size.width * 0.155;

    // 1. Frosted translucent wedge sector between orbR and innerR (~9:00 to ~10:45)
    final startAngle =
        math.pi * 0.96 + (playing ? math.sin(phase * 2 * math.pi) * 0.08 : 0.0);
    const sweepAngle = math.pi * 0.31;
    final wedgePath = Path()
      ..arcTo(
        Rect.fromCircle(center: c, radius: innerR),
        startAngle,
        sweepAngle,
        false,
      )
      ..arcTo(
        Rect.fromCircle(center: c, radius: orbR),
        startAngle + sweepAngle,
        -sweepAngle,
        false,
      )
      ..close();

    final wedgePaint = Paint()
      ..shader = ui.Gradient.radial(
        c + Offset(-innerR * 0.55, -innerR * 0.28),
        innerR * 0.95,
        const [Color(0xC2ECF2FF), Color(0x78C8D6F0), Color(0x2EFFFFFF)],
        const [0.0, 0.55, 1.0],
      );
    canvas.drawPath(wedgePath, wedgePaint);

    // 2. Crisp inner fine circle
    canvas.drawCircle(
      c,
      innerR,
      Paint()
        ..color = const Color(0x66FFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    // 3. Outer 60-tick radial scale + bottom 6 o'clock luminous equalizer spikes
    const tickCount = 60;
    const bottomIdx = 15; // 15/60 * 2pi = pi/2 (6 o'clock)
    final breathe =
        playing ? (0.88 + 0.18 * math.sin(phase * 4 * math.pi)) : 1.0;

    for (var i = 0; i < tickCount; i++) {
      final angle = (i / tickCount) * 2 * math.pi;
      final distFromBottom = math.min(
        (i - bottomIdx).abs(),
        tickCount - (i - bottomIdx).abs(),
      );

      double length = 5.5;
      double strokeW = 1.05;
      Color color;

      if (distFromBottom == 0) {
        // Center 6 o'clock glowing yellow-gold needle
        length = (size.width * 0.145) * breathe;
        strokeW = 2.0;
        final pOuter =
            c + Offset(math.cos(angle) * outerR, math.sin(angle) * outerR);
        final pInner = c +
            Offset(
              math.cos(angle) * (outerR - length),
              math.sin(angle) * (outerR - length),
            );
        canvas.drawLine(
          pOuter,
          pInner,
          Paint()
            ..shader = ui.Gradient.linear(
              pInner,
              pOuter,
              const [Color(0xFFFFF46A), Color(0xFFFFC13A), Color(0xCCFF8F2B)],
              const [0.0, 0.6, 1.0],
            )
            ..strokeWidth = strokeW
            ..strokeCap = StrokeCap.round,
        );
        continue;
      } else if (distFromBottom <= 3) {
        final mult = switch (distFromBottom) {
          1 => 0.105,
          2 => 0.068,
          _ => 0.042,
        };
        length = size.width * mult * (0.94 + 0.08 * breathe);
        strokeW = distFromBottom == 1 ? 1.35 : 1.15;
        color = distFromBottom == 1
            ? const Color(0xD9FFFFFF)
            : const Color(0x99FFFFFF);
      } else {
        // Subtle top ticks, brighter lower ticks
        final lowerBias = (math.sin(angle) + 1) / 2; // 0 at top, 1 at bottom
        final alpha = (0.18 + 0.42 * lowerBias).clamp(0.18, 0.62);
        color = Color.fromRGBO(255, 255, 255, alpha);
      }

      final p1 = c + Offset(math.cos(angle) * outerR, math.sin(angle) * outerR);
      final p2 = c +
          Offset(
            math.cos(angle) * (outerR - length),
            math.sin(angle) * (outerR - length),
          );
      canvas.drawLine(
        p1,
        p2,
        Paint()
          ..color = color
          ..strokeWidth = strokeW
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PrecisionDialPainter old) =>
      old.playing != playing ||
      old.progress != progress ||
      (playing && old.phase != phase);
}

/// Upper-left circle icon: soft-lit metallic silver ring with downward glow
/// (matching Slide 4 & Slide 5's upper-left circle).
class _SilverRingIconPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height * 0.48;
    final rx = size.width * 0.30;
    final ry = size.height * 0.34;

    // Soft diffused reflection glow below the tilted ring
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, cy + ry * 0.88),
        width: rx * 2.3,
        height: ry * 1.05,
      ),
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(cx, cy + ry * 0.78),
          rx * 1.15,
          const [Color(0x52FFFFFF), Color(0x00FFFFFF)],
        ),
    );

    canvas.save();
    canvas.translate(cx, cy);
    canvas.rotate(0.28);

    // Outer metallic bevel band
    final outerRect = Rect.fromCenter(
      center: Offset.zero,
      width: rx * 1.9,
      height: ry * 1.95,
    );
    canvas.drawOval(
      outerRect,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(-rx, -ry),
          Offset(rx, ry),
          const [
            Color(0xFFFFFFFF),
            Color(0xFF8C909A),
            Color(0xFFE8EAEE),
            Color(0xFF282A30),
          ],
          const [0.0, 0.32, 0.58, 1.0],
        )
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.4,
    );

    // Subtle dark inner rim for 3D thickness
    canvas.drawOval(
      outerRect.deflate(2.5),
      Paint()
        ..color = const Color(0x8808080B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    // Bottom fade-out mask so the lower edge melts into the glow like Slide 4
    canvas.drawRect(
      Rect.fromLTRB(-rx * 1.4, ry * 0.25, rx * 1.4, ry * 1.3),
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(0, ry * 0.25),
          Offset(0, ry * 1.15),
          const [Color(0x00121318), Color(0xE0121318)],
        ),
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Upper-right circle icon: 3 concentric fine circles + bright white center dot
/// (matching Slide 4 & Slide 5's upper-right circle dot-for-dot).
class _ConcentricTargetPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final radii = [size.width * 0.21, size.width * 0.34, size.width * 0.48];
    final alphas = [0x38, 0x26, 0x16];
    for (var i = 0; i < radii.length; i++) {
      canvas.drawCircle(
        c,
        radii[i],
        Paint()
          ..color = Color.fromARGB(alphas[i], 255, 255, 255)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.85,
      );
    }
    canvas.drawCircle(c, 3.8, Paint()..color = const Color(0xFFFFFFFF));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Lower-left circle icon: minimal soft-lit sound dial/pedestal with glow
/// (matching Slide 5's lower-left circle).
class _GlowPedestalIconPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height * 0.56;

    // Soft downward glow
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, cy + size.height * 0.16),
        width: size.width * 0.72,
        height: size.height * 0.38,
      ),
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(cx, cy + size.height * 0.12),
          size.width * 0.38,
          const [Color(0x52FFFFFF), Color(0x00FFFFFF)],
        ),
    );

    // Thin top stem
    canvas.drawLine(
      Offset(cx, size.height * 0.12),
      Offset(cx, cy - size.height * 0.18),
      Paint()
        ..color = const Color(0x88D0D2D8)
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round,
    );

    // Pedestal body
    final body = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(cx, cy),
        width: size.width * 0.42,
        height: size.height * 0.38,
      ),
      const Radius.circular(5),
    );
    canvas.drawRRect(
      body,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(cx, cy - size.height * 0.2),
          Offset(cx, cy + size.height * 0.2),
          const [Color(0xFF7A7C84), Color(0xFF3E4047)],
        ),
    );

    // Center knob highlight
    canvas.drawCircle(
      Offset(cx, cy - 1),
      size.width * 0.11,
      Paint()
        ..color = const Color(0xB8FFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Lower-right circle icon: crisp white layered double-check glyph
/// (matching Slide 5's lower-right circle dot-for-dot).
class _DoubleCheckGlyphPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p1 = Path()
      ..moveTo(size.width * 0.14, size.height * 0.50)
      ..lineTo(size.width * 0.42, size.height * 0.76)
      ..lineTo(size.width * 0.86, size.height * 0.24);
    final p2 = Path()
      ..moveTo(size.width * 0.26, size.height * 0.38)
      ..lineTo(size.width * 0.48, size.height * 0.58)
      ..lineTo(size.width * 0.78, size.height * 0.22);

    canvas.drawPath(
      p1,
      Paint()
        ..color = const Color(0xFFFFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.7
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(
      p2,
      Paint()
        ..color = const Color(0x99FFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ═══════════════════════════════════════════════════════════════════════════
// DARK GLASS BUILDING BLOCKS
// ═══════════════════════════════════════════════════════════════════════════

class _Slide4CircleButton extends StatelessWidget {
  const _Slide4CircleButton({
    super.key,
    required this.size,
    required this.semanticLabel,
    required this.tint,
    required this.borderColor,
    required this.onTap,
    required this.child,
  });

  final double size;
  final String semanticLabel;
  final Color tint;
  final Color borderColor;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: size,
          height: size,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Color(0x55000000),
                blurRadius: 14,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: ClipOval(
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: tint,
                  border: Border.all(color: borderColor, width: 0.75),
                ),
                alignment: Alignment.center,
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionEyebrow extends StatelessWidget {
  const _SectionEyebrow(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        text,
        style: const TextStyle(
          color: Color(0xFF72727A),
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 1.4,
        ),
      ),
    );
  }
}

class _DarkGlassCard extends StatelessWidget {
  const _DarkGlassCard({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF0E0E12),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0x1CFFFFFF), width: 0.8),
      ),
      child: child,
    );
  }
}

class _MiniCircleIcon extends StatelessWidget {
  const _MiniCircleIcon({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.active = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: active ? const Color(0x28FFFFFF) : const Color(0xFF17171C),
            border: Border.all(
              color: active ? const Color(0x55FFFFFF) : const Color(0x18FFFFFF),
              width: 0.8,
            ),
          ),
          child: Icon(
            icon,
            size: 19,
            color: active ? const Color(0xFFFFFFFF) : const Color(0xFFC2C2CA),
          ),
        ),
      ),
    );
  }
}

class _GlassChoicePill extends StatelessWidget {
  const _GlassChoicePill({
    super.key,
    required this.label,
    required this.active,
    required this.onTap,
    this.compact = false,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 12 : 10,
          vertical: compact ? 8 : 10,
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: active ? const Color(0xFFFFFFFF) : const Color(0xFF17171C),
          border: Border.all(
            color: active ? const Color(0xFFFFFFFF) : const Color(0x1CFFFFFF),
            width: 0.8,
          ),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: active ? const Color(0xFF000000) : const Color(0xFFD6D6DC),
            fontSize: 12.5,
            fontWeight: active ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _OptionItem {
  const _OptionItem({
    this.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final Key? key;
  final IconData icon;
  final String label;
  final VoidCallback onTap;
}

class _OptionGrid extends StatelessWidget {
  const _OptionGrid({required this.items});
  final List<_OptionItem> items;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = constraints.maxWidth >= 600 ? 4 : 2;
        const gap = 10.0;
        final tileW = (constraints.maxWidth - gap * (cols - 1)) / cols;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final item in items)
              SizedBox(
                width: tileW,
                child: Semantics(
                  button: true,
                  label: item.label,
                  child: GestureDetector(
                    key: item.key,
                    onTap: item.onTap,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 13,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0E0E12),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: const Color(0x1AFFFFFF),
                          width: 0.8,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            decoration: const BoxDecoration(
                              color: Color(0xFF191920),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              item.icon,
                              size: 16,
                              color: kSottoWhite,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              item.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: kSottoWhite,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Translucent liquid-glass Player sheet: the glowing Player artwork behind
/// is blurred and shines through the frosted pane, with a crisp specular
/// top-edge rim (never a flat opaque dark-grey box).
class _DarkGlassSheet extends StatelessWidget {
  const _DarkGlassSheet({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.vertical(
      top: Radius.circular(32),
      bottom: Radius.circular(32),
    );
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: radius,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.35),
                blurRadius: 30,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 28, sigmaY: 28),
              child: CustomPaint(
                foregroundPainter: const _GlassRimPainter(radius: 32),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: radius,
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color.alphaBlend(
                          Colors.white.withValues(alpha: 0.10),
                          Colors.black.withValues(alpha: 0.40),
                        ),
                        Color.alphaBlend(
                          Colors.white.withValues(alpha: 0.06),
                          Colors.black.withValues(alpha: 0.50),
                        ),
                      ],
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: Container(
                            width: 38,
                            height: 4,
                            decoration: BoxDecoration(
                              color: const Color(0x66FFFFFF),
                              borderRadius: BorderRadius.circular(99),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          title,
                          style: const TextStyle(
                            color: kSottoWhite,
                            fontSize: 16.5,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.2,
                          ),
                        ),
                        const SizedBox(height: 14),
                        child,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 1px specular rim: bright at the top edge, fading toward the bottom.
class _GlassRimPainter extends CustomPainter {
  const _GlassRimPainter({required this.radius});
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(0.5),
      Radius.circular(radius - 0.5),
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white.withValues(alpha: 0.34),
          Colors.white.withValues(alpha: 0.14),
          Colors.white.withValues(alpha: 0.06),
        ],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(rect);
    canvas.drawRRect(rrect, paint);
    // Specular highlight running along the top edge.
    final top = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..shader = LinearGradient(
        colors: [
          Colors.white.withValues(alpha: 0.0),
          Colors.white.withValues(alpha: 0.55),
          Colors.white.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, 2));
    canvas.drawLine(Offset(radius, 0.8), Offset(size.width - radius, 0.8), top);
  }

  @override
  bool shouldRepaint(covariant _GlassRimPainter oldDelegate) =>
      oldDelegate.radius != radius;
}

class _SheetActionTile extends StatelessWidget {
  const _SheetActionTile({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: GestureDetector(
        onTap: onTap,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.white.withValues(alpha: 0.11),
                    Colors.white.withValues(alpha: 0.05),
                  ],
                ),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.14),
                  width: 0.8,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.white.withValues(alpha: 0.20),
                          Colors.white.withValues(alpha: 0.07),
                        ],
                      ),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.22),
                        width: 0.8,
                      ),
                    ),
                    child: Icon(icon, color: kSottoWhite, size: 18),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: kSottoWhite,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: kSottoMuted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: kSottoMuted,
                    size: 18,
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
