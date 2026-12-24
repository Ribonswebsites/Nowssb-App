/// The native counterpart to www/nowssb-player.js.
///
/// The center box plays the neon rings film at the same size as before.
/// The page behind it stays on [kPlayerPageFilm]. Speech remains native
/// text-to-speech and completed words are recorded locally.
library;

import 'package:nowssb/widgets/nowssb_icon.dart';
import '../features/stage_practice/akshara_karaoke.dart';
import 'music_picker_sheet.dart';
import '../shell/tablet.dart';
import '../shell/tablet_frame.dart'
    show TabletShellGate, TabletSheet, TabletPlayerPanel, TabletPlayerState, isTablet;
import '../features/stage_practice/stage_pack.dart';
import '../features/stage_practice/stage_progress.dart';
import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter, lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter_thinking_orbs/flutter_thinking_orbs.dart';
import 'package:flutter/services.dart';
import '../data/entitlements.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/earn_wallet.dart';
import '../features/economy/economy_api.dart';
import '../data/models.dart';
import '../data/word_art.dart';
import '../data/word_posters.dart';
import '../data/practice_progress.dart';
import '../media/nwsb_video.dart';
import '../media/onboarding_warmup.dart';
import '../media/video_pool.dart';
import '../widgets/app_thinking_loader.dart';
import '../widgets/tv_frame.dart';
import '../widgets/glass_wrap.dart';
import '../widgets/nwsb_icon.dart';
import '../widgets/black_glass_banner.dart';
import '../widgets/colored_split_promo_banner.dart';
import '../theme/tokens.dart';
import '../theme/player_aura.dart';
import 'sound_library.dart';
import 'aura_sound_library.dart';
import 'player_settings.dart';
import 'my_routine.dart';
import '../data/content.dart';
import '../data/today_ritual.dart';
import '../data/day_part.dart';
import '../features/routine/routine_store.dart';
import 'select_level.dart';
export '../data/word_devanagari.dart' show wordDevanagari;
import 'player_intro.dart';
import 'player_pre_entry_screen.dart';
import 'player_sotto.dart';
import 'player_suite.dart';
import 'sotto/sotto_home.dart';
import 'sotto/sotto_live_practice.dart';
import 'player_guide.dart';
import 'practice_overlay.dart';
import '../widgets/pronunciation_survey.dart';
import '../data/settings.dart';
import '../data/playback_session.dart';
import '../data/word_audio_resolver.dart';
import '../data/word_voice.dart';
import '../shell/nav_shell.dart';
import 'store/request_words.dart';
import '../admin/template/editable.dart';
import '../player/frequency_ritual.dart';
import '../widgets/content_lock.dart';
import '../data/word_private.dart';
import 'daily_tasks.dart' show DailyTasks;

String _fmtClock(num sec) {
  final s = sec.round().clamp(0, 24 * 3600);
  final m = s ~/ 60;
  final r = s % 60;
  return '${m.toString().padLeft(2, '0')}:${r.toString().padLeft(2, '0')}';
}

double _wordSecs(Word word) {
  var sec = 0.0;
  for (final part in word.parts) {
    sec += part.hold;
  }
  if (sec < 8) sec = 12;
  return sec;
}

String _wordClock(Word word) => _fmtClock(_wordSecs(word));

/// The second line of a queue row. A teacher-recorded word says how many
/// stages it has ("3 stages"); any other word keeps the NowssB line.
String _queueSub(Word word) {
  final n = StagePack.forWord(word)?.stages.length ?? 0;
  if (n == 0) return 'NowssB  ·  ${_wordClock(word)}';
  return '$n ${n == 1 ? 'stage' : 'stages'}  ·  ${_wordClock(word)}';
}

/// "ABU DHABI" → "Abu Dhabi", "AMERICA" → "America".
/// The grey half of the Player's quote pill: the meaning's first clause.
String _quoteRest(Word w) {
  var m = w.meaning.trim();
  final cut = m.indexOf(RegExp(r'[.;:(]'));
  if (cut > 0) m = m.substring(0, cut).trim();
  if (m.length > 40) m = '${m.substring(0, 38).trimRight()}\u2026';
  return m;
}

String _prettyTitle(String title) => title
    .trim()
    .split(RegExp(r'\s+'))
    .where((w) => w.isNotEmpty)
    .map((w) => '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}')
    .join(' ');

const _kPlayerBoxFilm = kPlayerBoxFilm;

class PracticePlayerScreen extends StatefulWidget {
  const PracticePlayerScreen({
    super.key,
    required this.words,
    required this.title,
    this.showIntro = true,
    this.routineName,
    this.routineMinutes,
  });

  final List<Word> words;
  final String title;
  final bool showIntro;

  /// My routine: [words] play in this order (shuffle is ignored), each one
  /// repeating for its minutes in [routineMinutes], then the next starts.
  final String? routineName;
  final List<int>? routineMinutes;

  @override
  State<PracticePlayerScreen> createState() => _PracticePlayerScreenState();
}

class _PracticePlayerScreenState extends State<PracticePlayerScreen>
    with TickerProviderStateMixin {
  static const _likedWordsKey = 'nwsb_liked_words';
  static const _shuffleKey = kPlayerShuffleKey;
  static const _actionsTabVideo = 'assets/video/player-actions-tab.mp4';
  static const _marqueeLines = <String>[
    'NowssB · Words Without Dictionary',
    'NowssB · The future of Meditation',
    'NowssB · The new way to meditate',
  ];

  static bool? _cachedGuideSeen;
  static bool? _cachedIntroSeen;
  var _playOpening = false;
  late final PageController _bottomPageController;
  Timer? _bottomAutoTimer;
  late final AnimationController _marqueeController;
  var _index = 0;
  var _playing = false;
  var _completed = false;
  var _liked = false;
  var _loop = false;
  var _shuffle = false;
  var _volume = Settings.instance.practiceVolume;
  var _fadeToken = 0;
  var _pull = 0.0;
  var _pullStamp = 0;

  /// Bumped at the start of every run, so the seek bar restarts from 0:00.
  var _runId = 0;
  final _pageScroll = ScrollController();
  final _bottomStripKey = GlobalKey();
  var _handingOff = false;
  var _practiceOpen = false;
  var _bottomPage = 0;
  var _guideDone = false;
  var _introDone = false;
  var _flagsReady = false;
  Timer? _sleepTimer;
  Timer? _listenTimer;
  var _listenedSec = 0;
  DateTime? _startedAt;
  String? _error;
  var _playGen = 0;
  RitualFrame? _ritual;

  /// Paid fields fetched from /api/content/word for the current index.
  Word? _paidOverride;
  // ── Teacher-recorded stages: the stage the Player plays and practises ──
  String _stageKey = '';
  int _stageSel = 1;

  StagePack? get _pack => widget.words.isEmpty ? null : StagePack.forWord(_word);

  /// The stage in play: the one picked in Stages, else Stage 1. Every
  /// recorded stage is open; only a stage with no recording yet is locked.
  PackStage? get _packStage {
    final p = _pack;
    if (p == null || p.stages.isEmpty) return null;
    final n = _stageKey == _word.key ? _stageSel : p.stages.first.number;
    return p.stages.firstWhere((s) => s.number == n, orElse: () => p.stages.first);
  }

  /// True during speaking / practising / recording stages (Stage 2, Stage 3,
  /// or while the Practice Lab speaking sheet is open); false during Stage 1
  /// listening.
  bool? _speakingOverride;

  /// Player tab suite: 0 Player, 1 Home, 2 Live, 3 Settings.
  int _suiteTab = 0;

  void _selectSuiteTab(int t) {
    if (_suiteTab == t) return;
    setState(() => _suiteTab = t);
  }

  bool get _isSpeakingStage =>
      _speakingOverride ?? ((_packStage?.number ?? 1) >= 2 || _practiceOpen);

  void _setPlayerMode(bool practising) {
    setState(() => _speakingOverride = practising);
  }

  /// The edited recording for the stage in play: over the ducked music, or
  /// the cleaned voice alone when stage music is off.
  String? get _stageAsset {
    final st = _packStage;
    if (st == null) return null;
    if (!Settings.instance.stageMusic || st.music.isEmpty) return st.audio;
    return switch (Settings.instance.stageBed) {
      'pad' => st.music.replaceFirst('_music.m4a', '_music2.m4a'),
      'bowl' => st.music.replaceFirst('_music.m4a', '_music3.m4a'),
      'bansuri' => st.music.replaceFirst('_music.m4a', '_music4.m4a'),
      'tanpura' => st.music.replaceFirst('_music.m4a', '_music5.m4a'),
      'chords' => st.music.replaceFirst('_music.m4a', '_music6.m4a'),
      _ => st.music,
    };
  }

  /// Music under the teacher's recordings: six beds or the voice only.
  void _openMusicPicker() {
    final cur = Settings.instance.stageMusic ? Settings.instance.stageBed : 'voice';
    unawaited(showMusicPicker(
      context,
      current: cur,
      previewSeconds: _stageSeconds ?? 9,
      onPick: (id) async {
        await Settings.instance.setStageBed(id);
        if (!mounted || _packStage == null) return;
        unawaited(_selectStage(_packStage!.number));
      },
    ));
  }

  /// How long the stage in play's recording runs (what the seek bar shows).
  double? get _stageSeconds {
    final st = _packStage;
    final asset = _stageAsset;
    if (st == null || asset == null) return null;
    if (asset != st.audio && st.musicSeconds > 0) return st.musicSeconds;
    return st.seconds;
  }

  /// Store from the Player: drop to the mini player, then show the Store.
  void _goStore() {
    NavScope.goTo(context, 3);
    if (!mounted) return;
    final route = ModalRoute.of(context);
    if (route != null && route.isCurrent) unawaited(_minimizeToPill());
  }

  /// The artwork's replay button: always starts the word (or stage) again
  /// from the top, even mid-play.
  Future<void> _restart() async {
    final st = _packStage;
    if (st != null) return _selectStage(st.number);
    _playGen++;
    try {
      await PlayerRitual.stop();
    } catch (_) {}
    unawaited(WordVoice.instance.stop());
    if (!mounted) return;
    setState(() {
      _playing = false;
      _ritual = null;
      _completed = false;
      _error = null;
    });
    await _prepareAndPlay();
  }

  /// Picked in Stages: stop what is playing and play stage [n] here.
  Future<void> _selectStage(int n) async {
    _playGen++;
    _fadeToken++;
    try {
      await PlayerRitual.stop();
    } catch (_) {}
    unawaited(WordVoice.instance.stop());
    if (!mounted) return;
    setState(() {
      _stageKey = _word.key;
      _stageSel = n;
      _playing = false;
      _ritual = null;
      _completed = false;
      _error = null;
    });
    await _prepareAndPlay();
  }

  Word get _word {
    final base = widget.words[_index];
    if (_paidOverride != null && _paidOverride!.key == base.key) return _paidOverride!;
    return WordPrivateStore.instance.apply(base);
  }
  _PlayerTheme get _theme => _playerThemes[_index % _playerThemes.length];

  @override
  void initState() {
    super.initState();
    _bottomPageController = PageController();
    // The tablet's now-playing card can switch repeat on before the player
    // opens (the session's loop). On a phone nothing sets it, so it is off.
    _loop = PlaybackSession.instance.loop;
    _marqueeController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    )..repeat();
    _kickBottomAuto();
    PracticeProgress.instance.addListener(_onProgress);
    WordArt.instance.addListener(_onProgress);
    Settings.instance.addListener(_onSettings);
    _armSleep();
    // Your essentials: opening the player is the "Open the player" step, and
    // a set time of real listening here counts as "Sit with one word".
    unawaited(DailyTasks.markEvent('player'));
    _listenTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!_playing) return;
      if (++_listenedSec >= DailyTasks.sitListenSeconds) {
        t.cancel();
        unawaited(DailyTasks.markEvent('word'));
      }
    });
    unawaited(PracticeProgress.instance.start());
    unawaited(_loadLiked());
    unawaited(_loadShuffle());
    if (widget.words.isNotEmpty) {
      final w0 = _word;
      unawaited(WordVoice.prefetch(w0));
      final stage0 = _stageAsset;
      if (stage0 != null) unawaited(WordAudioResolver.instance.prefetch(stage0));
      if (w0.price > 0 && Entitlements.instance.canOpenWord(w0)) {
        unawaited(WordPrivateStore.instance.prefetch(w0));
      }
    }
    if (!widget.showIntro) {
      _introDone = true;
      _guideDone = true;
      _flagsReady = true;
      _rewardPlayerOpen();
      if (_inRoutine) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _startRoutine();
        });
      }
    } else if (_cachedGuideSeen != null && _cachedIntroSeen != null) {
      _guideDone = _cachedGuideSeen!;
      _introDone = false;
      _flagsReady = true;
    } else {
      unawaited(_loadIntroFlags());
    }
  }

  void _rewardPlayerOpen() {
    unawaited(EarnWallet.instance.onPlayerOpened());
    unawaited(
      EconomyApi.call('reportPractice', {
        'openedPlayer': true,
      }).catchError((_) => <String, dynamic>{}),
    );
  }

  Future<void> _loadIntroFlags() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final guideSeen = prefs.getBool(kPlayerGuideSeenKey) ?? false;
      final introSeen = prefs.getBool(kPlayerIntroSeenKey) ?? false;
      _cachedGuideSeen = guideSeen;
      _cachedIntroSeen = introSeen;
      if (!mounted) return;
      // Decode the setup pages' pictures before they are shown. Normally the
      // splash already did; this covers an evicted cache.
      if (!guideSeen) unawaited(OnboardingWarmup.playerGuide(context));
      if (!introSeen) unawaited(OnboardingWarmup.playerIntro(context));
      setState(() {
        _guideDone = guideSeen;
        _introDone = false;
        _flagsReady = true;
      });
      if (_introDone && _guideDone) {
        _rewardPlayerOpen();
      } else if (_introDone && !_guideDone) {
        // Guide still pending; do not start playback yet.
      } else if (!_introDone && _guideDone) {
        // Intro pending after guide already seen.
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _flagsReady = true);
    }
  }

  Future<void> _markIntroSeen() async {
    _cachedIntroSeen = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(kPlayerIntroSeenKey, true);
    } catch (_) {}
  }

  void _kickBottomAuto() {
    _bottomAutoTimer?.cancel();
    _bottomAutoTimer = Timer.periodic(const Duration(milliseconds: 5200), (_) {
      if (!mounted || !_bottomPageController.hasClients) return;
      final next = _bottomPage == 0 ? 1 : 0;
      _bottomPageController.animateToPage(
        next,
        duration: const Duration(milliseconds: 480),
        curve: Curves.easeOutCubic,
      );
    });
  }

  void _openSoundLibrary(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isDismissible: true,
      enableDrag: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const FractionallySizedBox(
        heightFactor: .96,
        child: AuraSoundLibraryScreen(),
      ),
    );
  }

  @override
  void deactivate() {
    if (_tabletRoute != null) TabletShellGate.dropPlayer(_tabletRoute);
    super.deactivate();
  }

  @override
  void dispose() {
    _bottomAutoTimer?.cancel();
    _sleepTimer?.cancel();
    _listenTimer?.cancel();
    _routineTimer?.cancel();
    _bottomPageController.dispose();
    _pageScroll.dispose();
    _marqueeController.dispose();
    PracticeProgress.instance.removeListener(_onProgress);
    WordArt.instance.removeListener(_onProgress);
    Settings.instance.removeListener(_onSettings);
    // When minimizing to the floating pill, PlaybackSession owns audio.
    if (!_handingOff) {
      unawaited(WordVoice.instance.stop());
    }
    super.dispose();
  }

  void _onProgress() {
    if (mounted) setState(() {});
  }

  String? _armedSleep;

  void _onSettings() {
    // Only a new Sleep Timer choice restarts the countdown; any other setting
    // change (EQ, volume, view) used to silently reset it.
    if (Settings.instance.sleepTimer != _armedSleep) _armSleep();
    if (mounted) setState(() {});
  }

  void _armSleep() {
    _sleepTimer?.cancel();
    _armedSleep = Settings.instance.sleepTimer;
    final mins = switch (Settings.instance.sleepTimer) {
      '15 Min' => 15,
      '30 Min' => 30,
      '45 Min' => 45,
      '1 Hour' => 60,
      _ => 0,
    };
    if (mins <= 0) return;
    _sleepTimer = Timer(Duration(minutes: mins), () {
      _playGen++;
      unawaited(WordVoice.instance.stop());
      unawaited(PlayerRitual.stop());
      if (mounted) {
        setState(() {
          _playing = false;
          _ritual = null;
        });
      }
    });
  }

  Future<void> _loadShuffle() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) setState(() => _shuffle = prefs.getBool(_shuffleKey) ?? false);
  }

  Future<void> _toggleShuffle() async {
    final next = !_shuffle;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_shuffleKey, next);
    if (mounted) setState(() => _shuffle = next);
  }

  Future<void> _loadLiked() async {
    final prefs = await SharedPreferences.getInstance();
    final liked = prefs.getStringList(_likedWordsKey) ?? const <String>[];
    if (widget.words.isEmpty) return;
    if (mounted) setState(() => _liked = liked.contains(_word.word));
  }

  Future<void> _toggleLike() async {
    final prefs = await SharedPreferences.getInstance();
    final liked = (prefs.getStringList(_likedWordsKey) ?? const <String>[])
        .toSet();
    if (liked.contains(_word.word)) {
      liked.remove(_word.word);
    } else {
      liked.add(_word.word);
    }
    await prefs.setStringList(_likedWordsKey, liked.toList()..sort());
    if (mounted) setState(() => _liked = liked.contains(_word.word));
  }

  Future<void> _prepareAndPlay({int fadeInSeconds = 0}) async {
    if (_playing || _playOpening || widget.words.isEmpty) return;
    // Fast path: when this account can already open the word, start
    // synchronously without blocking on any network call or TTS setup.
    if (!Entitlements.instance.canOpenWord(_word)) {
      _playOpening = true;
      try {
        if (!await ensureWordOpen(context, _word) || !mounted || _playing) return;
      } finally {
        _playOpening = false;
      }
    }
    var unlocked = WordPrivateStore.instance.apply(_word);
    final stageAssetNow = _stageAsset;
    if (stageAssetNow == null && !WordVoice.hasVoice(unlocked)) {
      if (unlocked.price > 0) {
        _playOpening = true;
        try {
          unlocked = await WordPrivateStore.instance.resolve(unlocked);
        } finally {
          _playOpening = false;
        }
        if (!mounted || _playing) return;
      }
      if (!WordVoice.hasVoice(unlocked)) {
        setState(() {
          _paidOverride = unlocked;
          _completed = false;
          _error = 'This word is not ready to play yet.';
        });
        return;
      }
    } else if (unlocked.price > 0) {
      unawaited(WordPrivateStore.instance.prefetch(unlocked));
    }
    final gen = ++_playGen;
    setState(() {
      _paidOverride = unlocked;
      _playing = true;
      _completed = false;
      _error = null;
      _startedAt = DateTime.now();
      _ritual = null;
      _runId++;
    });
    bool alive() => mounted && _playing && _playGen == gen;
    var repeatAgain = false;
    try {
      final volume = _effectiveVolume(_volume);
      final startVol = fadeInSeconds > 0 ? 0.0 : volume;
      final started = DateTime.now();
      if (fadeInSeconds > 0 && volume > 0) {
        unawaited(_fadeInVolume(volume, fadeInSeconds));
      }
      final stageAsset = _stageAsset;
      final stage = _packStage;
      final line = stage != null
          ? 'Stage ${stage.number}${stage.deva.isNotEmpty ? ' · ${stage.deva}' : ''}'
          : frequencyLine(_word, PracticeProgress.instance.level);
      var voiceFailed = false;
      if (stageAsset != null) {
        // A teacher stage: its edited recording plays straight away over
        // the word's own artwork (the small stage badge says which one).
        if (!await WordVoice.instance.play(_word, volume: startVol, speed: Settings.instance.speed, asset: stageAsset)) {
          voiceFailed = true;
        }
      } else {
      await PlayerRitual.run(
        alive: alive,
        line: line,
        onFrame: (frame) {
          if (!alive()) return;
          setState(() => _ritual = frame);
        },
        say: (text, asset) async {
          if (!alive()) return;
          // Recorded cue, or the caption alone for a moment — no synthetic voice.
          if (!await PlayerRitual.playAsset(asset, volume: startVol)) {
            await Future<void>.delayed(const Duration(milliseconds: 1400));
          }
        },
        sayWord: (text) async {
          if (!alive()) return;
          if (!await WordVoice.instance.play(_word, volume: startVol, speed: Settings.instance.speed)) voiceFailed = true;
        },
      );
      }
      if (mounted && _playGen == gen) setState(() => _ritual = null);
      if (!alive()) return;
      if (voiceFailed) {
        setState(() => _error = 'The recording for ${_word.word} could not be loaded. Check your connection and try again.');
        return;
      }
      // A recorded stage just ends; tapping it (or Play) plays it again.
      final again = (_inRoutine || stageAsset != null) ? false : await _askHearAgain();
      if (again && alive()) {
        if (mounted) setState(() => _ritual = RitualFrame(caption: line));
        if (!await WordVoice.instance.play(_word, volume: startVol, speed: Settings.instance.speed, asset: stageAsset)) voiceFailed = true;
        if (mounted && _playGen == gen) setState(() => _ritual = null);
      }
      if (!alive()) return;
      final elapsed = DateTime.now().difference(started).inSeconds;
      await PracticeProgress.instance.recordCompletedWord(
        _word,
        durationSec: elapsed > 0 ? elapsed : 1,
      );
      if (mounted && alive()) {
        setState(() => _completed = true);
        // Repeat is on: the same word starts again once this run ends.
        if (_loop || (_inRoutine && !_routineDone)) repeatAgain = true;
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'This recording could not be played. Please try again.',
        );
      }
    } finally {
      // A newer run (Next, a routine's next word) owns the state now; this
      // older one ending late must not stop it.
      if (mounted && _playGen == gen) {
        setState(() {
          _playing = false;
          _ritual = null;
        });
      }
    }
    if (repeatAgain && mounted && !_practiceOpen && (_loop || (_inRoutine && !_routineDone)) && _playGen == gen) {
      await _prepareAndPlay();
    }
  }

  Future<bool> _askHearAgain() async {
    if (!mounted) return false;
    final answer = await showModalBottomSheet<bool>(
      context: context,
      isDismissible: true,
      enableDrag: true,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0x99000000),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: const Color(0xF0000000),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: const Color(0x33FFFFFF)),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Do you want to hear it again?',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700, height: 1.25),
                      ),
                      const SizedBox(height: 18),
                      GestureDetector(
                        onTap: () => Navigator.of(ctx).pop(true),
                        child: Container(
                          height: 48,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(99)),
                          child: const Text('Hear it again', style: TextStyle(color: Colors.black, fontWeight: FontWeight.w800)),
                        ),
                      ),
                      const SizedBox(height: 8),
                      GestureDetector(
                        onTap: () => Navigator.of(ctx).pop(false),
                        child: Container(
                          height: 44,
                          alignment: Alignment.center,
                          child: const Text('Not now', style: TextStyle(color: Color(0xB3FFFFFF), fontWeight: FontWeight.w600)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
    return answer == true;
  }

  var _minimizing = false;

  Future<void> _minimizeToPill() async {
    if (_minimizing) return;
    _minimizing = true;
    final theme = _theme;
    final wasPlaying = _playing;
    _handingOff = true;
    _playGen++;
    unawaited(WordVoice.instance.stop());
    unawaited(PlayerRitual.stop());
    try {
      await PlaybackSession.instance
          .adoptFromPlayer(
            words: widget.words,
            title: widget.title,
            index: _index,
            wasPlaying: wasPlaying,
            artwork: theme.image,
          )
          .timeout(const Duration(seconds: 2));
    } catch (_) {}
    if (!mounted) return;
    // Down chevron / swipe down / back: the Player always closes, like a
    // music app's now-playing screen dropping to its mini player.
    final nav = Navigator.of(context);
    final route = ModalRoute.of(context);
    if (route != null && route.isCurrent) {
      nav.pop();
    } else if (route != null && route.isActive) {
      nav.removeRoute(route);
    }
  }

  Future<void> _togglePlay() async {
    if (_playing) {
      _playGen++;
      unawaited(WordVoice.instance.stop());
      await PlayerRitual.stop();
      if (mounted) {
        setState(() {
          _playing = false;
          _ritual = null;
        });
      }
      return;
    }
    await _prepareAndPlay();
  }

  Future<void> _skipPrev() async {
    final elapsed = _startedAt == null
        ? 0.0
        : DateTime.now().difference(_startedAt!).inMilliseconds / 1000;
    if (elapsed > 1.5) {
      _playGen++;
      unawaited(WordVoice.instance.stop());
      await PlayerRitual.stop();
      if (mounted)
        setState(() {
          _playing = false;
          _ritual = null;
          _completed = false;
        });
      await _prepareAndPlay();
      return;
    }
    await _move(-1);
  }

  Future<void> _playRandom() async {
    if (widget.words.length < 2) {
      await _prepareAndPlay();
      return;
    }
    var next = _index;
    var guard = 0;
    while (next == _index && guard++ < 24) {
      next = math.Random().nextInt(widget.words.length);
    }
    _playGen++;
    unawaited(WordVoice.instance.stop());
    await PlayerRitual.stop();
    if (!mounted) return;
    setState(() {
      _index = next;
      _routineReset();
      _playing = false;
      _ritual = null;
      _liked = false;
      _completed = false;
      _error = null;
    });
    await _loadLiked();
    await _prepareAndPlay();
  }

  Future<void> _copyWord() async {
    _openQuickDrawer();
  }

  void _openQuickDrawer() {
    var volume = _volume;
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Player tools',
      barrierColor: const Color(0x66040812),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (ctx, _, __) {
        return StatefulBuilder(
          builder: (ctx, setLocal) {
            return SafeArea(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                      child: Material(
                        color: const Color(0xE6141418),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const EditableLabel(
                                'practice_player.PracticePlayerScreen',
                                'Quick tools',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 10),
                              _quickBtn(
                                'Know the meaning',
                                Icons.menu_book_outlined,
                                () {
                                  Navigator.of(ctx).pop();
                                  _openNotes();
                                },
                              ),
                              _quickBtn(
                                volume > 0
                                    ? 'Volume · tap to mute'
                                    : 'Muted · tap for sound',
                                volume > 0
                                    ? Icons.volume_up_outlined
                                    : Icons.volume_off_outlined,
                                () {
                                  final v = volume > 0 ? 0.0 : 1.0;
                                  setLocal(() => volume = v);
                                  _setVolumeLive(v);
                                },
                              ),
                              Slider(
                                value: volume,
                                activeColor: Colors.white,
                                inactiveColor: const Color(0x33FFFFFF),
                                onChanged: (v) {
                                  setLocal(() => volume = v);
                                  _setVolumeLive(v);
                                },
                              ),
                              _quickBtn(
                                'Request a word',
                                Icons.edit_outlined,
                                () {
                                  Navigator.of(ctx).pop();
                                  openRequestWords(context);
                                },
                              ),
                              _quickBtn(
                                _liked ? 'Saved word' : 'Save this word',
                                Icons.bookmark_border,
                                () {
                                  Navigator.of(ctx).pop();
                                  unawaited(_toggleLike());
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
      transitionBuilder: (context, anim, _, child) {
        return FadeTransition(
          opacity: anim,
          child: BackdropFilter(
            filter: ImageFilter.blur(
              sigmaX: 8 * anim.value,
              sigmaY: 8 * anim.value,
            ),
            child: child,
          ),
        );
      },
    );
  }

  Widget _quickBtn(String label, IconData icon, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: const Color(0xFF0B0B12),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                IconlyIcon(icon, color: const Color(0xFFE8D5A3), size: 18),
                const SizedBox(width: 10),
                Expanded(
                  child: EditableLabel(
                    'practice_player.PracticePlayerScreen',
                    label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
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

  /// The words of that day for the user's routine, for the swipe-up panel.
  ///
  /// 1. Playing a My routine: that routine's own words, in its order.
  /// 2. Otherwise the routines set for today (by time), their words in order.
  /// 3. With no routine for today, today's words for this part of the day
  ///    (the same list the Today / ritual card uses).
  Future<_RoutineDay> _routineDayWords() async {
    try {
      await RoutineStore.instance.start();
    } catch (_) {}
    final lib = ContentStore.instance.library;
    final minutes = <String, int>{};
    if (_inRoutine) {
      for (var i = 0; i < widget.words.length; i++) {
        minutes[widget.words[i].key] = widget.routineMinutes![i];
      }
      return _RoutineDay(
        label: widget.routineName ?? 'My routine',
        words: List<Word>.of(widget.words),
        minutes: minutes,
      );
    }
    final today = DayClock.now().weekday;
    final todays = RoutineStore.instance.routines
        .where((r) => r.days.contains(today) && r.items.isNotEmpty)
        .toList()
      ..sort((a, b) => a.minuteOfDay.compareTo(b.minuteOfDay));
    final words = <Word>[];
    final seen = <String>{};
    for (final r in todays) {
      for (final (w, item) in RoutineStore.resolve(r, lib)) {
        if (seen.add(w.key)) {
          words.add(w);
          minutes[w.key] = item.minutes;
        }
      }
    }
    if (words.isNotEmpty) {
      return _RoutineDay(
        label: todays.length == 1 ? todays.first.name : "Today's routine",
        words: words,
        minutes: minutes,
      );
    }
    final part = dayPartFor(DayClock.now());
    var ritual = TodayRitual.wordsFor(lib, part);
    if (ritual.isEmpty) ritual = List<Word>.of(widget.words);
    return _RoutineDay(
      label: "Today's words",
      words: ritual,
      minutes: minutes,
    );
  }

  Future<void> _openQueueSheet(BuildContext context) async {
    final day = await _routineDayWords();
    if (!mounted || !context.mounted) return;
    final current = widget.words.isEmpty
        ? null
        : widget.words[_index.clamp(0, widget.words.length - 1)].key;
    unawaited(showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close',
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (ctx, _, __) => TabletSheet(
        child: _RoutineUpNextSheet(
          day: day,
          currentKey: current,
          playing: _playing,
          onOpenSoundLibrary: () {
            Navigator.of(ctx).pop();
            _openSoundLibrary(context);
          },
          onPlay: (w) {
            Navigator.of(ctx).pop();
            unawaited(_playRoutineWord(w, day.words));
          },
        ),
      ),
      transitionBuilder: (ctx, anim, _, child) {
        final curved = CurvedAnimation(
          parent: anim,
          curve: Curves.easeOutCubic,
        );
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 1),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        );
      },
    ));
;
  }

  /// Plays [w] from the swipe-up routine list. A word already in this
  /// Player's list jumps there; any other word opens in the Player with the
  /// rest of today's routine words after it.
  Future<void> _playRoutineWord(Word w, List<Word> dayWords) async {
    final i = widget.words.indexWhere((x) => x.key == w.key);
    if (i >= 0) {
      if (i == _index) {
        if (!_playing) await _prepareAndPlay();
        return;
      }
      await _playAt(i);
      return;
    }
    final at = dayWords.indexWhere((x) => x.key == w.key);
    if (at < 0 || !mounted) return;
    unawaited(WordVoice.instance.stop());
    if (!mounted) return;
    await Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => PracticePlayerScreen(
          words: [...dayWords.skip(at), ...dayWords.take(at)],
          title: widget.title,
          showIntro: false,
        ),
      ),
    );
  }


  /// Playback volume from the user slider, with Low softening only.
  /// Never forces full volume for Lossless (that overrode mute).
  // The old Quality / Bass boost options are gone (they only made the
  // teacher's recording quieter or did nothing): the user's volume is final.
  double _effectiveVolume(double userVol) {
    final volume = userVol;
    return volume.clamp(0.0, 1.0);
  }

  void _setVolumeLive(double v) {
    _fadeToken++; // stop crossfade ramp from fighting the slider
    setState(() => _volume = v);
    unawaited(Settings.instance.setPracticeVolume(v));
    final effective = _effectiveVolume(v);
    unawaited(WordVoice.instance.setVolume(effective));
  }

  Future<void> _fadeInVolume(double target, int seconds) async {
    if (seconds <= 0 || target <= 0) return;
    final token = ++_fadeToken;
    const steps = 12;
    final stepMs = ((seconds * 1000) / steps).round().clamp(16, 1000);
    for (var i = 1; i <= steps; i++) {
      if (!mounted || token != _fadeToken) return;
      // Respect mute / live slider changes mid-fade.
      if (_volume <= 0) {
        await WordVoice.instance.setVolume(0);
        return;
      }
      final v = (target * (i / steps)).clamp(0.0, 1.0);
      await WordVoice.instance.setVolume(v);
      await Future<void>.delayed(Duration(milliseconds: stepMs));
    }
  }

  Future<void> _persistQueueOrder(List<String> orderedWords) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('nwsb_saved_upnext', orderedWords);
  }

  Future<void> _move(int direction) async {
    if (widget.words.isEmpty) return;
    int next;
    if (_shuffle && !_inRoutine && direction > 0 && widget.words.length > 1) {
      next = _index;
      var guard = 0;
      while (next == _index && guard++ < 24) {
        next = math.Random().nextInt(widget.words.length);
      }
    } else {
      next = (_index + direction) % widget.words.length;
      if (next < 0) next += widget.words.length;
    }
    // Next/Prev while playing: end the current word's run, otherwise
    // _prepareAndPlay saw _playing == true and returned, so the new word
    // never started and the old ritual kept going.
    _playGen++;
    unawaited(WordVoice.instance.stop());
    await PlayerRitual.stop();
    _fadeToken++; // cancel any in-flight fade-in
    // No crossfade: a fade-in would swallow most of a 2–3 s recording.
    const fade = 0;
    // Switch immediately (no silent wait).
    if (!mounted) return;
    setState(() {
      _index = next;
      _routineReset();
      _playing = false;
      _ritual = null;
      _liked = false;
      _completed = false;
      _error = null;
    });
    await _loadLiked();
    await _prepareAndPlay(fadeInSeconds: fade);
  }

  /// Plays word [i] (the Up next card).
  Future<void> _playAt(int i) async {
    if (widget.words.isEmpty || i < 0 || i >= widget.words.length) return;
    if (i == _index) return;
    _playGen++;
    unawaited(WordVoice.instance.stop());
    await PlayerRitual.stop();
    _fadeToken++;
    if (!mounted) return;
    setState(() {
      _index = i;
      _routineReset();
      _playing = false;
      _ritual = null;
      _liked = false;
      _completed = false;
      _error = null;
    });
    await _loadLiked();
    await _prepareAndPlay();
  }

  void _openLevel() {
    showModalBottomSheet<void>(
      context: context,
      isDismissible: true,
      enableDrag: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withOpacity(.62),
      builder: (_) => FractionallySizedBox(
        heightFactor: .96,
        child: SelectLevelScreen(
          initialLevel: PracticeProgress.instance.level,
          word: _word,
          currentStage: _packStage?.number ?? 1,
          onStage: (n) {
            Navigator.of(context).pop();
            unawaited(_selectStage(n));
          },
        ),
      ),
    );
  }

  void _openRoutine() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const MyRoutineScreen()),
    );
  }

  // ── My routine playback ──
  bool get _inRoutine =>
      widget.routineMinutes != null && widget.routineMinutes!.length == widget.words.length;
  Timer? _routineTimer;
  var _routineLeft = 0;
  var _routineDone = false;
  var _routineStuck = 0;
  var _routineMoving = false;

  void _routineReset() {
    if (!_inRoutine) return;
    _routineLeft = widget.routineMinutes![_index] * 60;
    _routineStuck = 0;
    _routineMoving = false;
  }

  void _startRoutine() {
    _routineReset();
    _routineTimer?.cancel();
    _routineTimer = Timer.periodic(const Duration(seconds: 1), (_) => _routineTick());
    unawaited(_prepareAndPlay());
  }

  void _routineTick() {
    if (!mounted || _routineDone) return;
    if (_playing) {
      _routineStuck = 0;
      if (_routineLeft > 0) setState(() => _routineLeft--);
    } else if (_error != null) {
      // This word cannot play (no recording, no connection): move on.
      if (++_routineStuck >= 4) _routineLeft = 0;
    }
    if (_routineLeft > 0 || _routineMoving) return;
    if (_index < widget.words.length - 1) {
      // _move switches the word, then keeps playing it; the switch itself
      // (_routineReset) clears the flag.
      _routineMoving = true;
      unawaited(_move(1));
    } else {
      _playGen++;
      unawaited(WordVoice.instance.stop());
      unawaited(PlayerRitual.stop());
      _routineTimer?.cancel();
      setState(() {
        _routineDone = true;
        _playing = false;
        _ritual = null;
        _completed = true;
      });
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(
        content: Text('${widget.routineName ?? 'Your routine'} is complete'),
        behavior: SnackBarBehavior.floating,
      ));
    }
  }

  String get _routineLine {
    if (_routineDone) return '${widget.routineName ?? 'My routine'} · Complete';
    final m = _routineLeft ~/ 60, sec = _routineLeft % 60;
    return '${widget.routineName ?? 'My routine'} · ${_index + 1} of ${widget.words.length} · '
        '$m:${sec.toString().padLeft(2, '0')} left';
  }

  void _openNotes() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      isDismissible: true,
      enableDrag: true,
      barrierColor: Colors.transparent,
      builder: (sheetContext) => _PracticeNotesSheet(
        word: _word,
        accent: _theme.accent,
        onClose: () => Navigator.of(sheetContext).pop(),
      ),
    );
  }

  void _openPracticeLab() {
    if (!mounted || _practiceOpen) return;
    _practiceOpen = true;
    // Whatever the Player was doing ends here, for good: a recording still
    // playing (or about to repeat, with Repeat on) would play into the
    // microphone, hold the phone's audio and leave the Player "playing", so
    // Replay inside practice did nothing. Listening first or not, practice
    // starts from the same quiet state every time.
    if (_playing || _ritual != null) {
      _playGen++;
      unawaited(PlayerRitual.stop());
      setState(() {
        _playing = false;
        _ritual = null;
      });
    }
    unawaited(WordVoice.instance.stop());
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Practice',
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 80),
      pageBuilder: (ctx, _, __) => TabletSheet(child: PracticeLabSheet(
        word: _word,
        // A teacher-recorded word: scored against the stage in play.
        pack: _pack,
        stage: _packStage,
        onStage: (n) {
          Navigator.of(ctx).pop();
          unawaited(_selectStage(n).then((_) {}));
        },
        accent: _theme.accent,
        video: _theme.video,
        onSpeak: _prepareAndPlay,
        onClose: () => Navigator.of(ctx).pop(),
      )),
      transitionBuilder: (context, anim, _, child) {
        return FadeTransition(
          opacity: CurvedAnimation(parent: anim, curve: Curves.easeOutCubic),
          child: child,
        );
      },
    ).whenComplete(() {
      if (mounted) {
        setState(() => _practiceOpen = false);
      } else {
        _practiceOpen = false;
      }
    });
  }

  Future<void> _handlePracticeTap() async {
    if (!mounted || _practiceOpen) return;
    if (!Entitlements.instance.canOpenWord(_word)) {
      if (!await ensureWordOpen(context, _word) || !mounted) return;
    }
    final applied = WordPrivateStore.instance.apply(_word);
    if (applied.price > 0) {
      unawaited(WordPrivateStore.instance.prefetch(applied));
    }
    _paidOverride = applied;
    if (_completed) {
      await showPronunciationSurveyIfNeeded(context);
      if (!mounted) return;
    }
    _openPracticeLab();
  }

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const PlayerSettingsScreen()),
    );
  }

  Route<dynamic>? _tabletRoute;
  double _pullStartY = 0;

  /// Tablet: tell the frame's right panel what this player is playing.
  void _publishTablet() {
    if (!mounted || !isTablet(context) || widget.words.isEmpty) return;
    _tabletRoute = ModalRoute.of(context);
    TabletShellGate.publishPlayer(
      _tabletRoute,
      widget.words,
      _index.clamp(0, widget.words.length - 1),
      _playing,
      _jumpTo,
      () => unawaited(_togglePlay()),
      (d) => unawaited(_move(d)),
    );
  }

  /// Play the word at [i] (the tablet's Up next list).
  void _jumpTo(int i) {
    if (!mounted || i == _index || i < 0 || i >= widget.words.length) return;
    final shuffle = _shuffle;
    _shuffle = false; // _move reads it before its first await
    final f = _move(i - _index);
    _shuffle = shuffle;
    unawaited(f);
  }

  /// The reference's first screen: top bar, the dotted field taking the
  /// free height, then title, quote pill and the Listening / orb / Learned
  /// row near the bottom edge (as on slide 2). Short screens just stack.
  Widget _firstScreen(double height, List<Widget> kids) {
    if (height < 560 || kids.length < 3) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: kids);
    }
    return SizedBox(
      height: height,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          kids[0],
          kids[1],
          Expanded(child: kids[2]),
          ...kids.sublist(3),
          const SizedBox(height: 18),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isTablet(context)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _publishTablet());
    }
    if (widget.words.isEmpty) {
      return Scaffold(
        backgroundColor: NwsbColors.deep,
        appBar: AppBar(
          backgroundColor: NwsbColors.deep,
          foregroundColor: Colors.white,
        ),
        body: const Center(
          child: EditableLabel(
            'practice_player.PracticePlayerScreen',
            'Choose words for your routine before starting a session.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white70),
          ),
        ),
      );
    }

    if (!_flagsReady) {
      return const Scaffold(
        backgroundColor: Color(0xFF000000),
        body: SizedBox.expand(),
      );
    }

    // Pre-entry hub shown before entering the Player (replaces legacy PlayerIntroScreen).
    if (!_introDone) {
      return PlayerPreEntryScreen(
        onBack: () => Navigator.of(context).maybePop(),
        onOpenRoutine: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const MyRoutineScreen()),
        ),
        onOpenReminder: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const MyRoutineScreen()),
        ),
        onSelectFocus: (focus) {
          final key = focus.id;
          final idx = widget.words.indexWhere((w) {
            final hay = '${w.word} ${w.meaning} ${w.benefit} ${w.time} ${w.categories.join(' ')}'.toLowerCase();
            if (key == 'evening') {
              return hay.contains('evening') || hay.contains('night') || hay.contains('rest') || hay.contains('calm');
            }
            if (key == 'clarity') {
              return hay.contains('clarity') || hay.contains('clear') || hay.contains('peace') || hay.contains('breath');
            }
            return hay.contains('calm') || hay.contains('relax') || hay.contains('quiet') || hay.contains('balance');
          });
          unawaited(_markIntroSeen());
          _cachedGuideSeen = true;
          setState(() {
            if (idx >= 0) _index = idx;
            _introDone = true;
            _guideDone = true;
          });
          _rewardPlayerOpen();
        },
        onEnterPlayer: () {
          unawaited(_markIntroSeen());
          _cachedGuideSeen = true;
          setState(() {
            _introDone = true;
            _guideDone = true;
          });
          _rewardPlayerOpen();
        },
      );
    }

    if (!_guideDone) {
      return PlayerGuideScreen(onDone: () {
        _cachedGuideSeen = true;
        setState(() => _guideDone = true);
      });
    }

    final theme = _theme;
    final pageBackgroundVideo = 'assets/video/player-bg-loop.mp4';
    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) {
        if (didPop) return;
        unawaited(_minimizeToPill());
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF000000),
        body: Stack(
          children: [
            // Phones: the reference's plain black canvas; the film stays
            // behind the tablet dashboard only.
            if (isTablet(context)) Positioned.fill(
              child: IgnorePointer(
                child: Opacity(
                  opacity: .78,
                  child: NwsbVideo(
                    asset: pageBackgroundVideo,
                    fit: BoxFit.cover,
                    priority: ClipPriority.feature,
                    autoplay: true,
                    loop: true,
                    showPoster: false,
                    slot: 'practice_player.PracticePlayerScreen',
                  ),
                ),
              ),
            ),
            if (isTablet(context)) const Positioned.fill(child: ColoredBox(color: Color(0x55000000))),
            SafeArea(
              child: Listener(
                onPointerDown: (e) {
                  _pull = 0;
                  _pullStartY = e.localPosition.dy;
                  _pullStamp = DateTime.now().millisecondsSinceEpoch;
                },
                onPointerMove: (e) => _pull += e.delta.dy,
                onPointerUp: (_) {
                  final ms = DateTime.now().millisecondsSinceEpoch - _pullStamp;
                  // Swipe down from the top of the page collapses the player
                  // to the mini pill, like a music app's now-playing screen.
                  final atTop = !_pageScroll.hasClients || _pageScroll.offset <= 0;
                  // Tablet: only a pull that starts at the header, so
                  // scrolling the queue panel never closes the player.
                  final fromTop = !isTablet(context) || _pullStartY < 160;
                  if (atTop && fromTop && _pull > 140 && ms < 700) unawaited(_minimizeToPill());
                  _pull = 0;
                },
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final stageWidth = math.min(
                      constraints.maxWidth - 24,
                      340.0,
                    );
                    Widget stageAt(double stageWidth) => Center(
                              child: SizedBox(
                                width: stageWidth,
                                child: _VisualStage(
                                  word: _word,
                                  video: _theme.video,
                                  playing: _playing,
                                  ritual: _ritual,
                                  accent: theme.accent,
                                  onReplay: _restart,
                                  onCopy: _copyWord,
                                  liked: _liked,
                                  onLike: _toggleLike,
                                  onSettings: _openSettings,
                                  onLevel: _openLevel,
                                  onMusic: _pack == null ? null : _openMusicPicker,
                                  karaoke: hasKaraoke(_packStage, _pack?.deva ?? '')
                                      ? _KaraokePill(
                                          deva: _packStage!.deva.isNotEmpty ? _packStage!.deva : _pack!.deva,
                                          times: _packStage!.akshara,
                                        )
                                      : null,
                                  stage: _packStage?.number,
                                  stageNumbers: [
                                    ...?_pack?.stages.map((st) => st.number),
                                  ],
                                  comingSoon: _pack?.comingSoon ?? const [],
                                  onStore: _goStore,
                                ),
                              ),
                            );
                    final header = _PlayerHeader(
                              onBack: _minimizeToPill,
                              onSettings: _openSettings,
                            );
                    final titleRow = Row(
                              children: [
                                const AppThinkingLoader(orb: true,
                                  size: 72,
                                  state: OrbState.composing,
                                  blackCircle: true,
                                  circlePad: 8,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    _prettyTitle(_word.word),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Color(0xFFF4F4F5),
                                      fontSize: 28,
                                      fontWeight: FontWeight.w800,
                                      height: 1.1,
                                      letterSpacing: -0.6,
                                    ),
                                  ),
                                ),
                                GestureDetector(
                                  onTap: _toggleLike,
                                  child: SizedBox(
                                    width: 44,
                                    height: 44,
                                    child: IconlyIcon(
                                      _liked
                                          ? Icons.favorite_rounded
                                          : Icons.favorite_border_rounded,
                                      color: _liked
                                          ? const Color(0xFFF5F5F7)
                                          : const Color(0xFF8B8B90),
                                      size: 22,
                                    ),
                                  ),
                                ),
                              ],
                            );
                    // The stage lives only in the "Stage 1 2 3" chip inside the
                    // artwork box; no second "Stage 1 of 3" pill under the title
                    // (Ribon, Dec 18).
                    final titleBlock = titleRow;
                    final subtitle = ClipRect(
                              child: SizedBox(
                                height: 20,
                                width: double.infinity,
                                child: _inRoutine
                                    ? Text(
                                        _routineLine,
                                        key: const ValueKey('routine-status'),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Color(0xFFB8B8BD),
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      )
                                    : _SubtitleMarquee(
                                        lines: _marqueeLines,
                                        animation: _marqueeController,
                                      ),
                              ),
                            );
                    final progress = _ProgressBar(
                              key: ValueKey('player-seek-$_runId'),
                              playing: _playing,
                              durationSec: _stageSeconds ?? _wordSecs(_word),
                            );
                    final transport = _PlainTransportRow(
                              playing: _playing,
                              shuffle: _shuffle,
                              loop: _loop,
                              onShuffle: _toggleShuffle,
                              onPrevious: _skipPrev,
                              onPlay: _togglePlay,
                              onNext: () => _move(1),
                              onRepeat: () => setState(() => _loop = !_loop),
                            );
                    final status = <Widget>[
                      if (_completed || _error != null) ...[
                              const SizedBox(height: 8),
                              Text(
                                _error ??
                                    'Completed and added to your progress.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: _error == null
                                      ? Colors.white70
                                      : const Color(0xFFFFB4B4),
                                  fontSize: 12,
                                  height: 1.4,
                                ),
                              ),
                            ],
                    ];
                    // Tablet: a dashboard that uses the whole screen (big
                    // artwork, then the controls, the actions and the
                    // queue in glass panels beside or below it) instead
                    // of the phone column with an empty half page.
                    if (isTablet(context) && constraints.maxWidth >= 600) {
                      return _TabletPlayerDashboard(
                        constraints: constraints,
                        scroll: _pageScroll,
                        header: header,
                        stageAt: stageAt,
                        title: titleBlock,
                        subtitle: subtitle,
                        progress: progress,
                        transport: transport,
                        status: status,
                        actions: _WordActionStrip(
                                    accent: theme.accent,
                                    video: _actionsTabVideo,
                                    onRoutine: _openRoutine,
                                    onPractice: () =>
                                        unawaited(_handlePracticeTap()),
                                    onStore: _goStore,
                                  ),
                        // One queue on a tablet: the full list (current
                        // row lit, tap to play). Its head keeps the small
                        // Up Next card's two buttons (Sound Library and
                        // the full queue sheet), so nothing is lost.
                        queueCount: widget.words.length,
                        queue: TabletPlayerPanel(
                          embedded: true,
                          onOpenSoundLibrary: () => _openSoundLibrary(context),
                          onOpenQueue: () => _openQueueSheet(context),
                          state: TabletPlayerState(
                            _tabletRoute ?? ModalRoute.of(context)!,
                            widget.words,
                            _index.clamp(0, widget.words.length - 1),
                            _playing,
                            _jumpTo,
                            () => unawaited(_togglePlay()),
                            (d) => unawaited(_move(d)),
                          ),
                        ),
                      );
                    }
                    return Padding(
                      // Keep the scrolled content (seek, transport, tools)
                      // from peeking out under the floating tab dock.
                      padding: const EdgeInsets.only(bottom: kPlayerSuiteDockSpace - 6),
                      child: SingleChildScrollView(
                      controller: _pageScroll,
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: math.max(0, constraints.maxHeight - 28),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Dot-to-dot with Ribon's reference (Instagram
                            // DhDj3aHDZyu, slide 2): back · dashes · Skip, the
                            // dotted field with the earbud orb, the big white
                            // title, the glass quote pill, then Listening /
                            // orb / Learned. Seek, transport and the tools sit
                            // under it, then the actions / Up next strip.
                            _firstScreen(constraints.maxHeight - 8 - kPlayerSuiteDockSpace, [
                            SottoTopBar(
                              onBack: () => unawaited(_minimizeToPill()),
                              onSkip: () => unawaited(_move(1)),
                              onStages: _openLevel,
                              stages: [...?_pack?.stages.map((st) => st.number)],
                              comingSoon: _pack?.comingSoon ?? const [],
                              current: _packStage?.number,
                              queueLength: widget.words.length,
                              queueIndex: _index,
                            ),
                            const SizedBox(height: 6),
                            SottoVisual(
                              playing: _playing,
                              onOrb: () => unawaited(_restart()),
                              isSpeakingStage: _isSpeakingStage,
                              stage: _packStage?.number,
                              caption: _ritual?.caption,
                              fill: constraints.maxHeight - 28 >= 560,
                            ),
                            const SizedBox(height: 4),
                            Padding(
                              padding: const EdgeInsets.only(left: 8),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _prettyTitle(_word.word),
                                    key: const ValueKey('player-title'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(color: kSottoInk, fontSize: 36, fontWeight: FontWeight.w500, height: 1.06, letterSpacing: -0.8),
                                  ),
                                  Text(
                                    'Normal Voice',
                                    key: const ValueKey('player-title-sub'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(color: kSottoInk, fontSize: 36, fontWeight: FontWeight.w500, height: 1.06, letterSpacing: -0.8),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 18),
                            if (Settings.instance.playerCaptions) SottoQuotePill(
                              lead: _word.deva.isNotEmpty
                                  ? _word.deva
                                  : _prettyTitle(_word.word),
                              rest: _quoteRest(_word),
                              karaokeDeva: hasKaraoke(_packStage, _pack?.deva ?? '')
                                  ? (_packStage!.deva.isNotEmpty ? _packStage!.deva : _pack!.deva)
                                  : null,
                              karaokeTimes: _packStage?.akshara,
                              onTap: () => unawaited(_copyWord()),
                            ),
                            const SizedBox(height: 12),
                            SottoModePill(
                              isPractising: _isSpeakingStage,
                              onSelectPractising: _setPlayerMode,
                            ),
                            const SizedBox(height: 12),
                            SottoBottomRow(
                              playing: _playing,
                              onPlay: () => unawaited(_togglePlay()),
                              learnedPercent: widget.words.isEmpty
                                  ? 0
                                  : ((_index + (_completed ? 1 : 0)) * 100 /
                                          widget.words.length)
                                      .round()
                                      .clamp(0, 100),
                            ),
                            ]),
                            const SizedBox(height: 28),
                            subtitle,
                            const SizedBox(height: 10),
                            progress,
                            const SizedBox(height: 8),
                            transport,
                            const SizedBox(height: 8),
                            Row(
                              key: const ValueKey('player-tools-row'),
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                _ActBtn(
                                  icon: _liked
                                      ? Icons.favorite_rounded
                                      : Icons.favorite_border_rounded,
                                  color: _liked ? kSottoInk : kSottoGrey,
                                  onTap: _toggleLike,
                                ),
                                _ActBtn(icon: Icons.replay_rounded, color: kSottoGrey, onTap: () => unawaited(_restart())),
                                _ActBtn(icon: Icons.dashboard_customize_outlined, color: kSottoGrey, onTap: () => unawaited(_copyWord())),
                                ListenableBuilder(
                                  listenable: Settings.instance,
                                  builder: (_, __) => _StageGlassChip(
                                    onSettings: _openSettings,
                                    onMusic: _pack == null ? null : _openMusicPicker,
                                  ),
                                ),
                              ],
                            ),
                            ...status,
                            const SizedBox(height: 10),
                            SizedBox(
                              key: _bottomStripKey,
                              width: stageWidth,
                              height: 128,
                              child: PageView(
                                controller: _bottomPageController,
                                physics: const BouncingScrollPhysics(),
                                onPageChanged: (p) {
                                  setState(() => _bottomPage = p);
                                  _kickBottomAuto();
                                },
                                children: [
                                  _WordActionStrip(
                                    accent: theme.accent,
                                    video: _actionsTabVideo,
                                    onRoutine: _openRoutine,
                                    onPractice: () =>
                                        unawaited(_handlePracticeTap()),
                                    onStore: _goStore,
                                  ),
                                  _NextUpCard(
                                    words: widget.words,
                                    index: _index,
                                    themes: _playerThemes,
                                    onPlayAt: (i) async {
                                      if (i == _index) {
                                        if (_playing) return;
                                        await _prepareAndPlay();
                                        return;
                                      }
                                      await _playAt(i);
                                    },
                                    onOpenSoundLibrary: () =>
                                        _openSoundLibrary(context),
                                    onOpenQueue: () => _openQueueSheet(context),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                _BottomDot(active: _bottomPage == 0),
                                const SizedBox(width: 6),
                                _BottomDot(active: _bottomPage == 1),
                              ],
                            ),
                          ],
                        ),
                      ),
                      ),
                    );
                  },
                ),
              ),
            ),
            if (!isTablet(context) && _suiteTab != 0)
              Positioned.fill(
                child: ColoredBox(
                  color: const Color(0xFF000000),
                  child: switch (_suiteTab) {
                    1 => SottoHome(
                        bottomInset: kPlayerSuiteDockSpace,
                        onOpenPlayer: () => _selectSuiteTab(0),
                        onOpenLive: () => _selectSuiteTab(2),
                        onOpenSettings: () => _selectSuiteTab(3),
                        currentWord: _word,
                        playing: _playing,
                        stageNumber: _packStage?.number,
                        stages: [...?_pack?.stages.map((st) => st.number)],
                        shuffle: _shuffle,
                        loop: _loop,
                        liked: _liked,
                        volume: _volume,
                        learnedPercent: widget.words.isEmpty
                            ? 78
                            : ((_index + (_completed ? 1 : 0)) * 100 /
                                    widget.words.length)
                                .round()
                                .clamp(0, 100),
                        onTogglePlay: () => unawaited(_togglePlay()),
                        onPrev: () => unawaited(_skipPrev()),
                        onNext: () => unawaited(_move(1)),
                        onRestart: () => unawaited(_restart()),
                        onToggleShuffle: _toggleShuffle,
                        onToggleLoop: () => setState(() {
                          _loop = !_loop;
                          PlaybackSession.instance.setLoop(_loop);
                        }),
                        onToggleLike: () => unawaited(_toggleLike()),
                        onCopyWord: () => unawaited(_copyWord()),
                        onSelectStage: (n) => unawaited(_selectStage(n)),
                        onOpenStages: _openLevel,
                        onOpenMusicPicker:
                            _pack == null ? null : _openMusicPicker,
                        onVolumeChanged: _setVolumeLive,
                        onOpenMeaning: _openNotes,
                        onOpenQueue: () =>
                            unawaited(_openQueueSheet(context)),
                        onOpenRoutine: _openRoutine,
                        onOpenSoundLibrary: () => _openSoundLibrary(context),
                        onOpenStore: _goStore,
                        onMinimize: () => unawaited(_minimizeToPill()),
                      ),
                    2 => SottoLivePracticeScreen(
                        wordTitle: _prettyTitle(_word.word),
                        bottomInset: kPlayerSuiteDockSpace,
                        onBack: () => _selectSuiteTab(0),
                        onOpenPlayer: () => _selectSuiteTab(0),
                      ),
                    _ => PlayerSuiteSettings(
                        loop: _loop,
                        onLoop: (v) => setState(() {
                          _loop = v;
                          PlaybackSession.instance.setLoop(v);
                        }),
                        shuffle: _shuffle,
                        onShuffle: (_) => _toggleShuffle(),
                        onOpenStages: _openLevel,
                        stageLabel: _packStage?.number != null ? 'Stage ${_packStage!.number}' : null,
                        bottomInset: kPlayerSuiteDockSpace,
                      ),
                  },
                ),
              ),
            if (!isTablet(context))
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: PlayerSuiteDock(active: _suiteTab, onSelect: _selectSuiteTab),
              ),
          ],
        ),
      ),
    );
  }

}

/// The player on a tablet: one dashboard that fills the screen.
///
///   landscape   header
///               [ big artwork ]  [ title · line · seek · transport ]
///               [ actions     ]  [ Up next: the whole queue ········ ]
///   portrait    header, the artwork sized so everything fits, the
///               controls, the actions pill, then the queue filling the
///               rest of the height.
///
/// There is one queue on a tablet (the full list, current row lit); the
/// phone keeps its small Up Next card. Every piece is the phone player's own
/// widget (same buttons, same handlers); only where they sit changes.
class _TabletPlayerDashboard extends StatelessWidget {
  const _TabletPlayerDashboard({
    required this.constraints,
    required this.scroll,
    required this.header,
    required this.stageAt,
    required this.title,
    required this.subtitle,
    required this.progress,
    required this.transport,
    required this.status,
    required this.actions,
    required this.queue,
    required this.queueCount,
  });

  final BoxConstraints constraints;
  final ScrollController scroll;
  final Widget header;
  final Widget Function(double width) stageAt;
  final Widget title;
  final Widget subtitle;
  final Widget progress;
  final Widget transport;
  final List<Widget> status;
  final Widget actions;
  final Widget queue;

  /// Rows in the queue: a short queue lets the artwork grow instead of
  /// leaving an empty panel.
  final int queueCount;

  static const _gap = 16.0;
  static const _headerH = 46.0 + 12;

  /// Rough height of the controls panel (title row, line, seek, transport).
  static const _controlsH = 240.0;

  /// The queue shows its head and its rows (at least three, at most six,
  /// before it scrolls inside its panel).
  double get _queueH => 60 + 54.0 * queueCount.clamp(3, 6);

  Widget _panel(Widget child, {EdgeInsets padding = const EdgeInsets.all(14), Key? key}) => RepaintBoundary(
        child: DecoratedBox(
          key: key,
          decoration: BoxDecoration(
            color: const Color(0x14FFFFFF),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0x1FFFFFFF)),
          ),
          child: Padding(padding: padding, child: child),
        ),
      );

  Widget _controls() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          title,
          const SizedBox(height: 6),
          subtitle,
          const SizedBox(height: 16),
          progress,
          const SizedBox(height: 8),
          transport,
          ...status,
        ],
      );

  /// The actions pill is drawn for a ~340 wide phone strip: it keeps that
  /// size (never squeezed or stretched).
  Widget _card(Widget child) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: SizedBox(height: 128, child: child),
        ),
      );

  Widget _queue({double? minHeight}) => _panel(
        minHeight == null ? queue : ConstrainedBox(constraints: BoxConstraints(minHeight: minHeight), child: queue),
        key: const ValueKey('player-tablet-queue'),
        padding: const EdgeInsets.fromLTRB(6, 4, 6, 4),
      );

  @override
  Widget build(BuildContext context) {
    // The Admin pill and Edit pencil sit in the side menu on a tablet
    // (edit_fab.dart), so the dashboard keeps the full width.
    const gutter = 0.0;
    final w = constraints.maxWidth - gutter;
    final h = constraints.maxHeight;
    final landscape = w >= h * 1.05;
    final pad = EdgeInsets.fromLTRB(20, 8, 20 + gutter, 16);
    if (landscape) {
      // Artwork as big as the height allows (the actions pill sits under
      // it); controls and the whole queue on the right.
      final art = math.min(w * 0.5, h - _headerH - pad.vertical - 128 - _gap);
      return Padding(
        key: const ValueKey('player-tablet-landscape'),
        padding: pad,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            header,
            const SizedBox(height: 12),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: art,
                    child: Column(children: [
                      stageAt(art),
                      const SizedBox(height: _gap),
                      _card(actions),
                    ]),
                  ),
                  const SizedBox(width: 24),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _panel(_controls(), padding: const EdgeInsets.fromLTRB(18, 16, 18, 10)),
                        const SizedBox(height: _gap),
                        Expanded(child: _queue()),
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
    // Portrait: the artwork gets what is left once the controls, the
    // actions pill and at least three queue rows fit on the screen, so the
    // queue is never pushed off it; the queue then fills the rest.
    final fixed = _headerH + pad.vertical + _gap + _controlsH + _gap + 128 + _gap + _queueH;
    final art = (h - fixed).clamp(260.0, math.min(w - 40, h * 0.55)).toDouble();
    final fits = h >= fixed + art;
    final children = <Widget>[
      header,
      const SizedBox(height: 12),
      Center(child: SizedBox(width: art, child: stageAt(art))),
      const SizedBox(height: _gap),
      _panel(_controls(), padding: const EdgeInsets.fromLTRB(18, 16, 18, 10)),
      const SizedBox(height: _gap),
      _card(actions),
      const SizedBox(height: _gap),
    ];
    if (fits) {
      return Padding(
        key: const ValueKey('player-tablet-portrait'),
        padding: pad,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [...children, Expanded(child: _queue())],
        ),
      );
    }
    return SingleChildScrollView(
      key: const ValueKey('player-tablet-portrait'),
      controller: scroll,
      padding: pad,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [...children, _queue()],
      ),
    );
  }
}

class _PlayerThemeArtwork extends StatelessWidget {
  const _PlayerThemeArtwork({required this.theme});
  final _PlayerTheme theme;

  @override
  Widget build(BuildContext context) {
    if (theme.image.startsWith('http')) {
      return Image.network(
        theme.image,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const ColoredBox(color: NwsbColors.deep),
      );
    }
    return EditableImage.asset(
      theme.image,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => const ColoredBox(color: NwsbColors.deep),
      slot: 'practice_player.PlayerThemeArtwork',
    );
  }
}

class _PlayerHeader extends StatelessWidget {
  const _PlayerHeader({
    required this.onBack,
    required this.onSettings,
  });
  final VoidCallback onBack;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 46,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: _BareIconButton(
            icon: Icons.keyboard_arrow_down_rounded,
            onTap: onBack,
          ),
        ),
        const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            EditableLabel(
              'practice_player.PlayerHeader',
              'NOW PLAYING',
              style: TextStyle(
                color: Color(0xFF9A9A9E),
                fontSize: 10,
                fontWeight: FontWeight.w500,
                letterSpacing: 3.8,
              ),
            ),
            SizedBox(height: 6),
            SizedBox(
              width: 28,
              height: 1,
              child: ColoredBox(color: Color(0x8CF4F4F5)),
            ),
          ],
        ),
      ],
    ),
  );
}

class _StatsRow extends StatelessWidget {
  const _StatsRow();

  @override
  Widget build(BuildContext context) {
    final progress = PracticeProgress.instance;
    return TabletAspectRatio(
      aspectRatio: 1371 / 317,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: Colors.black),
          IgnorePointer(
            child: EditableImage.asset(
              'assets/store/nowssb-store-mark.png',
              fit: BoxFit.fill,
              slot: 'practice_player.StatsRow',
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
            child: Row(
              children: [
                _StatCell(
                  icon: Icons.local_fire_department_outlined,
                  value: '${progress.streak}',
                  label: 'Days Streak',
                ),
                _statDivider(),
                _StatCell(
                  icon: Icons.graphic_eq_rounded,
                  value: '${progress.totalSessions}',
                  label: 'Sessions',
                ),
                _statDivider(),
                _StatCell(
                  icon: Icons.schedule_rounded,
                  value: progress.timeLabel,
                  label: 'Time Meditated',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statDivider() =>
      Container(width: 1, height: 28, color: const Color(0x24FFFFFF));
}

class _StatCell extends StatelessWidget {
  const _StatCell({
    required this.icon,
    required this.value,
    required this.label,
  });
  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      children: [
        IconlyIcon(icon, color: const Color(0xFFE8D5A3), size: 16),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label.toUpperCase(),
          style: const TextStyle(
            color: Color(0x80FFFFFF),
            fontSize: 8.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 1,
          ),
        ),
      ],
    ),
  );
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.onLevel, this.compact = false});
  final VoidCallback onLevel;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final progress = PracticeProgress.instance;
    final avatar = compact ? 56.0 : 72.0;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: avatar,
          height: avatar,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              colors: [Color(0xFFE8D5A3), Color(0xFFC8E8F5)],
            ),
            border: Border.all(color: const Color(0xB3E8D5A3), width: 2),
            boxShadow: const [
              BoxShadow(color: Color(0x6BE8D5A3), blurRadius: 22),
              BoxShadow(
                color: Color(0x66000000),
                blurRadius: 18,
                offset: Offset(0, 8),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: EditableLabel(
            'practice_player.ProfileHeader',
            'H',
            style: TextStyle(
              color: const Color(0xFF0A0A12),
              fontSize: compact ? 18 : 22,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        SizedBox(width: compact ? 10 : 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              EditableLabel(
                'practice_player.ProfileHeader',
                'Listener',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: compact ? 18 : 22,
                  fontWeight: FontWeight.w700,
                  height: 1.15,
                  shadows: const [
                    Shadow(color: Color(0xCC000000), blurRadius: 10),
                  ],
                ),
              ),
              const SizedBox(height: 2),
              EditableLabel(
                'practice_player.ProfileHeader',
                'Learning through words',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: const Color(0xB8FFFFFF),
                  fontSize: compact ? 11 : 12,
                  fontWeight: FontWeight.w500,
                  shadows: const [
                    Shadow(color: Color(0xCC000000), blurRadius: 8),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              GestureDetector(
                onTap: onLevel,
                child: Container(
                  height: 26,
                  padding: const EdgeInsets.fromLTRB(10, 0, 12, 0),
                  decoration: BoxDecoration(
                    color: const Color(0x29E8D5A3),
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: const Color(0x73E8D5A3)),
                    boxShadow: const [
                      BoxShadow(color: Color(0x47E8D5A3), blurRadius: 12),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const NwsbIcon(
                        NwsbMarks.stages,
                        size: 14,
                        color: Color(0xFFE8D5A3),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Stages  ›',
                        style: const TextStyle(
                          color: Color(0xFFE8D5A3),
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LevelList extends StatelessWidget {
  const _LevelList();

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: PracticeProgress.instance,
      builder: (context, _) {
        final current = PracticeProgress.instance.level.clamp(1, 10);
        return ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360, maxHeight: 440),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0xFF000000),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0x24FFFFFF)),
            ),
            child: ListView.separated(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: 10,
              separatorBuilder: (_, __) => const Padding(
                padding: EdgeInsets.symmetric(horizontal: 14),
                child: ColoredBox(
                  color: Color(0x1FFFFFFF),
                  child: SizedBox(height: 1, width: double.infinity),
                ),
              ),
              itemBuilder: (context, index) {
                final n = index + 1;
                final on = n == current;
                return GestureDetector(
                  onTap: () async {
                    await PracticeProgress.instance.setLevel(n);
                    if (context.mounted) Navigator.of(context).pop();
                  },
                  behavior: HitTestBehavior.opaque,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        NwsbIcon(
                          NwsbMarks.stages,
                          size: 16,
                          color: on
                              ? const Color(0xFFE8D5A3)
                              : const Color(0xFFF4F4F5),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Frequency · ${frequencyName(n)}',
                          style: TextStyle(
                            color: on ? const Color(0xFFE8D5A3) : Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            letterSpacing: .2,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}

class _NextUpCard extends StatelessWidget {
  const _NextUpCard({
    required this.words,
    required this.index,
    required this.themes,
    required this.onPlayAt,
    required this.onOpenQueue,
    required this.onOpenSoundLibrary,
  });

  final List<Word> words;
  final int index;
  final List<_PlayerTheme> themes;
  final ValueChanged<int> onPlayAt;
  final VoidCallback onOpenQueue;
  final VoidCallback onOpenSoundLibrary;

  @override
  Widget build(BuildContext context) {
    final nextIndex = words.isEmpty ? 0 : (index + 1) % words.length;
    final next = words.isEmpty ? null : words[nextIndex];
    final art = next == null ? null : playerCoverArtFor(next, nextIndex);

    return GestureDetector(
      onVerticalDragEnd: (details) {
        if ((details.primaryVelocity ?? 0) < -250) {
          onOpenQueue();
        }
      },
      child: Container(
        height: double.infinity,
        decoration: BoxDecoration(
          color: const Color(0xD1161618),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0x14FFFFFF)),
        ),
        clipBehavior: Clip.hardEdge,
        child: next == null
            ? const Center(
                child: EditableLabel(
                  'practice_player.NextUpCard',
                  'End of queue',
                  style: TextStyle(color: Color(0xFF8E8E93), fontSize: 12),
                ),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 6),
                  Center(
                    child: Container(
                      width: 36,
                      height: 3,
                      decoration: BoxDecoration(
                        color: const Color(0x66FFFFFF),
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 6, 6, 0),
                    child: Row(
                      children: [
                        const Expanded(
                          child: EditableLabel(
                            'practice_player.NextUpCard',
                            'UP NEXT',
                            style: TextStyle(
                              color: Color(0xFF8D8D92),
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                              letterSpacing: 2.4,
                            ),
                          ),
                        ),
                        GestureDetector(
                          onTap: onOpenSoundLibrary,
                          child: const SizedBox(
                            width: 32,
                            height: 32,
                            child: IconlyIcon(
                              Icons.queue_music_rounded,
                              color: Color(0xFFCFCFD2),
                              size: 18,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(14, 4, 14, 0),
                    child: ColoredBox(
                      color: Color(0x1AFFFFFF),
                      child: SizedBox(width: double.infinity, height: 1),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                      child: GestureDetector(
                        onTap: () => onPlayAt(nextIndex),
                        behavior: HitTestBehavior.opaque,
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: SizedBox(
                                width: 44,
                                height: 44,
                                child: art != null && art.isNotEmpty
                                    ? (art.startsWith('http')
                                          ? EditableImage.network(
                                              art,
                                              fit: BoxFit.cover,
                                              word: next.word,
                                              errorBuilder: (_, __, ___) =>
                                                  const ColoredBox(
                                                    color: Color(0xFF111111),
                                                  ),
                                              slot:
                                                  'practice_player.NextUpCard',
                                            )
                                          : EditableImage.asset(
                                              art,
                                              fit: BoxFit.cover,
                                              word: next.word,
                                              errorBuilder: (_, __, ___) =>
                                                  const ColoredBox(
                                                    color: Color(0xFF111111),
                                                  ),
                                              slot:
                                                  'practice_player.NextUpCard',
                                            ))
                                    : const ColoredBox(
                                        color: Color(0xFF111111),
                                      ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    next.word,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Color(0xFFF5F5F7),
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: -0.15,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _queueSub(next),
                                    style: const TextStyle(
                                      color: Color(0xFF8E8E93),
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              width: 34,
                              height: 34,
                              decoration: const BoxDecoration(
                                color: Color(0xFFF5F5F7),
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Color(0x59000000),
                                    blurRadius: 12,
                                    offset: Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: const IconlyIcon(
                                Icons.play_arrow_rounded,
                                color: Color(0xFF0A0A0C),
                                size: 20,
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
    );
  }
}


/// Player swipe-up: today's routine words, in the Up next card's own style.
///
/// Ribon (Dec 18): the old slide-up (the copied player with "Playing from",
/// "+ Save" and the All / Familiar / Popular / Discover / Deep cuts chips)
/// is gone. Swiping up on the Up next card now raises a panel that looks
/// like that card (same glass, handle, UP NEXT label and word rows) and
/// lists the words of that day for the user's routine.
class _RoutineDay {
  const _RoutineDay({required this.label, required this.words, required this.minutes});
  final String label;
  final List<Word> words;
  final Map<String, int> minutes;
}

class _RoutineUpNextSheet extends StatefulWidget {
  const _RoutineUpNextSheet({
    required this.day,
    required this.currentKey,
    required this.playing,
    required this.onPlay,
    required this.onOpenSoundLibrary,
  });

  final _RoutineDay day;
  final String? currentKey;
  final bool playing;
  final ValueChanged<Word> onPlay;
  final VoidCallback onOpenSoundLibrary;

  @override
  State<_RoutineUpNextSheet> createState() => _RoutineUpNextSheetState();
}

class _RoutineUpNextSheetState extends State<_RoutineUpNextSheet> {
  var _drag = 0.0;
  var _closing = false;

  void _close() {
    if (_closing || !mounted) return;
    _closing = true;
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final words = widget.day.words;
    final maxH = math.min(media.size.height * 0.62, 560.0);
    return Align(
      alignment: Alignment.bottomCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxH),
        child: Padding(
          padding: EdgeInsets.fromLTRB(12, 0, 12, 12 + media.padding.bottom),
          child: Material(
            color: Colors.transparent,
            child: NotificationListener<ScrollNotification>(
              onNotification: (n) {
                if (n.metrics.axis != Axis.vertical) return false;
                final pulled = (n is OverscrollNotification &&
                        n.overscroll < -12 &&
                        n.metrics.pixels <= n.metrics.minScrollExtent + 1) ||
                    (n is ScrollUpdateNotification &&
                        n.dragDetails != null &&
                        n.metrics.pixels < n.metrics.minScrollExtent - 56);
                if (pulled) _close();
                return false;
              },
              child: Container(
                key: const ValueKey('routine-upnext-sheet'),
                decoration: BoxDecoration(
                  color: const Color(0xF2161618),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0x14FFFFFF)),
                ),
                clipBehavior: Clip.hardEdge,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    GestureDetector(
                      key: const ValueKey('queue-grab-handle'),
                      behavior: HitTestBehavior.opaque,
                      onVerticalDragStart: (_) => _drag = 0,
                      onVerticalDragUpdate: (d) => _drag += d.delta.dy,
                      onVerticalDragEnd: (d) {
                        if ((d.primaryVelocity ?? 0) > 160 || _drag > 50) {
                          _close();
                        }
                      },
                      onTap: _close,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SizedBox(height: 6),
                          Center(
                            child: Container(
                              width: 36,
                              height: 3,
                              decoration: BoxDecoration(
                                color: const Color(0x66FFFFFF),
                                borderRadius: BorderRadius.circular(99),
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(14, 6, 6, 0),
                            child: Row(
                              children: [
                                const EditableLabel(
                                  'practice_player.NextUpCard',
                                  'UP NEXT',
                                  style: TextStyle(
                                    color: Color(0xFF8D8D92),
                                    fontSize: 10,
                                    fontWeight: FontWeight.w500,
                                    letterSpacing: 2.4,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    widget.day.label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.right,
                                    style: const TextStyle(
                                      color: Color(0xFF8E8E93),
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                                GestureDetector(
                                  key: const ValueKey('routine-upnext-sound-library'),
                                  behavior: HitTestBehavior.opaque,
                                  onTap: widget.onOpenSoundLibrary,
                                  child: const SizedBox(
                                    width: 32,
                                    height: 32,
                                    child: IconlyIcon(
                                      Icons.queue_music_rounded,
                                      color: Color(0xFFCFCFD2),
                                      size: 18,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Padding(
                            padding: EdgeInsets.fromLTRB(14, 4, 14, 0),
                            child: ColoredBox(
                              color: Color(0x1AFFFFFF),
                              child: SizedBox(width: double.infinity, height: 1),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (words.isEmpty)
                      const Padding(
                        padding: EdgeInsets.fromLTRB(16, 28, 16, 32),
                        child: Text(
                          'No words for today yet. Add words to your routine.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Color(0xFF8E8E93), fontSize: 13),
                        ),
                      )
                    else
                      Flexible(
                        child: ListView.builder(
                          key: const ValueKey('routine-upnext-list'),
                          shrinkWrap: true,
                          physics: const BouncingScrollPhysics(
                            parent: AlwaysScrollableScrollPhysics(),
                          ),
                          padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
                          itemCount: words.length,
                          itemBuilder: (context, i) {
                            final w = words[i];
                            final art = playerCoverArtFor(w, i);
                            final current = w.key == widget.currentKey;
                            final mins = widget.day.minutes[w.key];
                            final sub = mins == null
                                ? _queueSub(w)
                                : '$mins min  ·  ' + _queueSub(w);
                            return Material(
                              key: ValueKey('routine-upnext-row-$i'),
                              color: current
                                  ? const Color(0x1FFFFFFF)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(12),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () => widget.onPlay(w),
                                child: Padding(
                                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
                                  child: Row(
                                    children: [
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(10),
                                        child: SizedBox(
                                          width: 44,
                                          height: 44,
                                          child: art.isEmpty
                                              ? const ColoredBox(
                                                  color: Color(0xFF111111),
                                                )
                                              : art.startsWith('http')
                                              ? EditableImage.network(
                                                  art,
                                                  fit: BoxFit.cover,
                                                  word: w.word,
                                                  errorBuilder: (_, __, ___) =>
                                                      const ColoredBox(
                                                        color: Color(0xFF111111),
                                                      ),
                                                  slot: 'practice_player.NextUpCard',
                                                )
                                              : EditableImage.asset(
                                                  art,
                                                  fit: BoxFit.cover,
                                                  word: w.word,
                                                  errorBuilder: (_, __, ___) =>
                                                      const ColoredBox(
                                                        color: Color(0xFF111111),
                                                      ),
                                                  slot: 'practice_player.NextUpCard',
                                                ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              w.word,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                color: const Color(0xFFF5F5F7),
                                                fontSize: 15,
                                                fontWeight: current
                                                    ? FontWeight.w700
                                                    : FontWeight.w600,
                                                letterSpacing: -0.15,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              sub,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                color: Color(0xFF8E8E93),
                                                fontSize: 12,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      if (current && widget.playing)
                                        const Padding(
                                          padding: EdgeInsets.only(right: 6),
                                          child: IconlyIcon(
                                            Icons.equalizer_rounded,
                                            color: Color(0xFFF5F5F7),
                                            size: 18,
                                          ),
                                        )
                                      else
                                        Container(
                                          width: 34,
                                          height: 34,
                                          decoration: const BoxDecoration(
                                            color: Color(0xFFF5F5F7),
                                            shape: BoxShape.circle,
                                            boxShadow: [
                                              BoxShadow(
                                                color: Color(0x59000000),
                                                blurRadius: 12,
                                                offset: Offset(0, 4),
                                              ),
                                            ],
                                          ),
                                          child: const IconlyIcon(
                                            Icons.play_arrow_rounded,
                                            color: Color(0xFF0A0A0C),
                                            size: 20,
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
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StoreGlassVideoBox extends StatelessWidget {
  const _StoreGlassVideoBox({required this.onTap, this.size = 84});
  final VoidCallback onTap;
  final double size;

  static const _asset = 'assets/store/nowssb-store-mark.png';

  @override
  Widget build(BuildContext context) {
    // Small video-box style frame inside a glass wrapper (Store strip companion).
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: size,
        height: size,
        child: GlassWrap(
          margin: EdgeInsets.zero,
          padding: const EdgeInsets.all(6),
          radius: 14,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Stack(
              fit: StackFit.expand,
              children: [
                const ColoredBox(color: Color(0xFF050505)),
                EditableImage.asset(
                  _asset,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) =>
                      const ColoredBox(color: Color(0xFF111111)),
                  slot: 'practice_player.StoreGlassVideoBox',
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(color: const Color(0x33FFFFFF)),
                    borderRadius: BorderRadius.circular(10),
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

class _VisualStage extends StatelessWidget {
  const _VisualStage({
    required this.word,
    required this.video,
    required this.playing,
    this.ritual,
    required this.accent,
    required this.onReplay,
    required this.onCopy,
    required this.onSettings,
    required this.onLevel,
    required this.onStore,
    this.liked = false,
    this.onLike,
    this.stage,
    this.stageNumbers = const [],
    this.comingSoon = const [],
    this.onMusic,
    this.karaoke,
  });

  /// The Devanagari pill over the replay pill, lit in step with playback.
  final Widget? karaoke;

  /// Teacher-recorded words: the music choice under the recording.
  final VoidCallback? onMusic;

  /// A teacher-recorded word: the stage in play, its recorded stages and the
  /// ones still to come. Shown as a small 1 / 2 / 3 badge on the artwork.
  final int? stage;
  final List<int> stageNumbers;
  final List<int> comingSoon;

  /// Saved to the Saved words list (same store as the heart button).
  final bool liked;
  final VoidCallback? onLike;

  final Word word;
  final String video;
  final bool playing;
  final RitualFrame? ritual;
  final Color accent;
  final VoidCallback onReplay;
  final VoidCallback onCopy;
  final VoidCallback onSettings;
  final VoidCallback onLevel;
  final VoidCallback onStore;

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: 1,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(34),
        border: Border.all(color: const Color(0x38FFFFFF)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x8C000000),
            blurRadius: 28,
            offset: Offset(0, 18),
          ),
          BoxShadow(color: Color(0x24FFFFFF), blurRadius: 0, spreadRadius: 1),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(34),
        child: Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: Colors.black),
            NwsbVideo(
              asset: video,
              fit: BoxFit.cover,
              alignment: Alignment.center,
              priority: ClipPriority.feature,
              autoplay: true,
              loop: true,
              showPoster: true,
              obeyMotion: false,
              slot: 'practice_player.VisualStage',
            ),
            if (ritual != null)
              Positioned.fill(
                child: ClipRect(
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                    child: ColoredBox(
                      color: const Color(0x66101014),
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: Colors.black,
                            borderRadius: const BorderRadius.all(Radius.circular(26)),
                            border: Border.all(color: const Color(0x33FFFFFF)),
                          ),
                          child: Column(
                            children: [
                              const Spacer(flex: 3),
                              const AppThinkingLoader(orb: true, size: 132, state: OrbState.composing),
                              const SizedBox(height: 18),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 22),
                                child: Text(
                                  ritual!.caption,
                                  textAlign: TextAlign.center,
                                  maxLines: 4,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(color: Colors.white, fontSize: 22, height: 1.25, fontWeight: FontWeight.w600),
                                ),
                              ),
                              const Spacer(flex: 4),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            if (ritual == null)
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0x00000000),
                      Color(0x00000000),
                      Color(0xD9000000),
                    ],
                    stops: [0, 0.42, 1],
                  ),
                ),
              ),
            if (ritual == null)
              Positioned(
              top: 10,
              left: 10,
              right: 10,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      AnimatedBuilder(
                        animation: PracticeProgress.instance,
                        builder: (context, _) => _LevelPill(
                          level: PracticeProgress.instance.level.clamp(1, 10),
                          onTap: onLevel,
                          stage: stage,
                          stageNumbers: stageNumbers,
                          comingSoon: comingSoon,
                        ),
                      ),
                      const Spacer(),
                      ListenableBuilder(
                        listenable: Settings.instance,
                        builder: (_, __) => _StageGlassChip(onSettings: onSettings, onMusic: onMusic),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: _StoreGlassVideoBox(onTap: onStore, size: 56),
                  ),
                ],
              ),
            ),
            if (ritual == null)
              Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 40, 16, 14),
                child: _WordOverlay(
                  word: word,
                  accent: accent,
                  playing: playing,
                  liked: liked,
                  onReplay: onReplay,
                  onNotes: onCopy,
                  onLike: onLike ?? () {},
                  embedded: true,
                  karaoke: karaoke,
                  stage: stage,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _LevelPill extends StatelessWidget {
  const _LevelPill({
    required this.level,
    required this.onTap,
    this.stage,
    this.stageNumbers = const [],
    this.comingSoon = const [],
  });
  final int level;
  final VoidCallback onTap;
  final int? stage;
  final List<int> stageNumbers;
  final List<int> comingSoon;

  static const _deco = BoxDecoration(
    borderRadius: BorderRadius.all(Radius.circular(999)),
    gradient: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0x8C46464E), Color(0xB80C0C0E)],
    ),
    boxShadow: [
      BoxShadow(color: Color(0x59000000), blurRadius: 18, offset: Offset(0, 8)),
      BoxShadow(color: Color(0x29FFFFFF), blurRadius: 0, spreadRadius: 1),
    ],
  );

  Widget _num(int n) {
    final on = n == stage;
    final soon = comingSoon.contains(n) && !stageNumbers.contains(n);
    return Container(
      key: ValueKey('player-stage-badge-$n'),
      width: 22,
      height: 22,
      margin: const EdgeInsets.only(left: 3),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: on ? const Color(0xFFF4F4F5) : const Color(0x00000000),
        border: Border.all(color: on ? const Color(0xFFF4F4F5) : const Color(0x40FFFFFF)),
      ),
      child: Text(
        '$n',
        style: TextStyle(
          color: on ? Colors.black : (soon ? const Color(0x59FFFFFF) : const Color(0xFFF4F4F5)),
          fontSize: 11,
          fontWeight: FontWeight.w700,
          height: 1,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final all = {...stageNumbers, ...comingSoon}.toList()..sort();
    return GestureDetector(
      key: const ValueKey('player-stages-chip'),
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: DecoratedBox(
        decoration: _deco,
        child: Padding(
          padding: EdgeInsets.fromLTRB(all.isEmpty ? 12 : 11, all.isEmpty ? 6 : 4, all.isEmpty ? 12 : 5, all.isEmpty ? 6 : 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // No target icon in the chip (Ribon, Dec 18: "svg ... put it normally").
              if (all.isEmpty)
                const Text(
                  'Stages',
                  style: TextStyle(color: Color(0xFFF4F4F5), fontSize: 12, fontWeight: FontWeight.w500),
                )
              else ...[
                if (all.length <= 5)
                  const Text(
                    'Stage',
                    key: ValueKey('player-pill-stage-word'),
                    style: TextStyle(color: Color(0xFFF4F4F5), fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                for (final n in all) _num(n),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _StageGlassChip extends StatelessWidget {
  const _StageGlassChip({required this.onSettings, this.onMusic});
  final VoidCallback onSettings;
  final VoidCallback? onMusic;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(999),
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0x8C46464E), Color(0xB80C0C0E)],
      ),
      boxShadow: const [
        BoxShadow(
          color: Color(0x59000000),
          blurRadius: 18,
          offset: Offset(0, 8),
        ),
        BoxShadow(color: Color(0x29FFFFFF), blurRadius: 0, spreadRadius: 1),
      ],
    ),
    child: Padding(
      padding: const EdgeInsets.all(4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (onMusic != null)
            Semantics(
              button: true,
              label: 'Sound',
              child: GestureDetector(
                key: const ValueKey('player-music-btn'),
                behavior: HitTestBehavior.opaque,
                onTap: onMusic,
                child: Container(
                  width: 32,
                  height: 32,
                  margin: const EdgeInsets.only(right: 2),
                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  child: const IconlyIcon(Icons.music_note_rounded, size: 18, color: Colors.black),
                ),
              ),
            ),
          _StageGlassBtn(
            icon: Icons.settings_rounded,
            label: 'Settings',
            onTap: onSettings,
          ),
        ],
      ),
    ),
  );
}

class _StageGlassBtn extends StatelessWidget {
  const _StageGlassBtn({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 32,
        height: 32,
        child: IconlyIcon(icon, color: const Color(0xFFF4F4F5), size: 16),
      ),
    ),
  );
}

class _ArtWavePainter extends CustomPainter {
  const _ArtWavePainter({required this.active});
  final bool active;

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 320;
    final sy = size.height / 36;
    final path = Path()
      ..moveTo(0 * sx, 22 * sy)
      ..cubicTo(18 * sx, 22 * sy, 22 * sx, 16 * sy, 32 * sx, 16 * sy)
      ..cubicTo(48 * sx, 16 * sy, 52 * sx, 28 * sy, 68 * sx, 20 * sy)
      ..cubicTo(84 * sx, 12 * sy, 92 * sx, 8 * sy, 108 * sx, 14 * sy)
      ..cubicTo(128 * sx, 22 * sy, 132 * sx, 30 * sy, 152 * sx, 18 * sy)
      ..cubicTo(168 * sx, 8 * sy, 176 * sx, 4 * sy, 192 * sx, 12 * sy)
      ..cubicTo(208 * sx, 20 * sy, 214 * sx, 26 * sy, 232 * sx, 18 * sy)
      ..cubicTo(248 * sx, 10 * sy, 260 * sx, 16 * sy, 276 * sx, 20 * sy)
      ..cubicTo(292 * sx, 24 * sy, 304 * sx, 22 * sy, 320 * sx, 22 * sy);
    final paint = Paint()
      ..color = const Color(0xD1FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.15
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 0.4);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _ArtWavePainter oldDelegate) =>
      oldDelegate.active != active;
}

class _ProgressBar extends StatefulWidget {
  const _ProgressBar({
    super.key,
    required this.playing,
    required this.durationSec,
    this.startedAt,
  });
  final bool playing;
  final double durationSec;

  /// When the current run began. A bar built mid-run (the swipe-up view)
  /// starts at the real elapsed time instead of zero.
  final DateTime? startedAt;

  @override
  State<_ProgressBar> createState() => _ProgressBarState();
}

class _ProgressBarState extends State<_ProgressBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: Duration(
        milliseconds: (widget.durationSec * 1000).round().clamp(400, 120000),
      ),
    );
    final began = widget.startedAt;
    if (widget.playing && began != null && widget.durationSec > 0) {
      final secs = DateTime.now().difference(began).inMilliseconds / 1000;
      _c.value = (secs / widget.durationSec).clamp(0.0, 1.0);
    }
    if (widget.playing) _c.forward();
  }

  @override
  void didUpdateWidget(covariant _ProgressBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    _c.duration = Duration(
      milliseconds: (widget.durationSec * 1000).round().clamp(400, 120000),
    );
    if (widget.playing && !oldWidget.playing) {
      _c.forward(from: 0);
    } else if (!widget.playing && oldWidget.playing) {
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, _) {
      final t = _c.value.clamp(0.0, 1.0);
      // Fixed 38px envelope — matches hero progressH, no overflow.
      return SizedBox(
        height: 38,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              height: 14,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final x = t * constraints.maxWidth;
                  return Stack(
                    alignment: Alignment.centerLeft,
                    children: [
                      Container(
                        height: 3,
                        decoration: BoxDecoration(
                          color: const Color(0xFF2C2C2E),
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                      Container(
                        width: x,
                        height: 3,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF5F5F7),
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                      Positioned(
                        left: (x - 5.5).clamp(
                          0.0,
                          math.max(0.0, constraints.maxWidth - 11),
                        ),
                        child: Container(
                          width: 12,
                          height: 12,
                          decoration: const BoxDecoration(
                            color: Color(0xFFF5F5F7),
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Color(0xFF050505),
                                blurRadius: 0,
                                spreadRadius: 3,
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
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _fmtClock(widget.durationSec * t),
                  style: const TextStyle(
                    color: Color(0xFF8E8E93),
                    fontSize: 11,
                    height: 1.1,
                  ),
                ),
                Text(
                  _fmtClock(widget.durationSec),
                  style: const TextStyle(
                    color: Color(0xFF8E8E93),
                    fontSize: 11,
                    height: 1.1,
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    },
  );
}

/// Expanded YTM transport — plain Material icons, NO glass pill/tube.
class _PlainTransportRow extends StatelessWidget {
  const _PlainTransportRow({
    required this.playing,
    required this.shuffle,
    required this.loop,
    required this.onShuffle,
    required this.onPrevious,
    required this.onPlay,
    required this.onNext,
    required this.onRepeat,
  });
  final bool playing;
  final bool shuffle;
  final bool loop;
  final VoidCallback onShuffle;
  final VoidCallback onPrevious;
  final VoidCallback onPlay;
  final VoidCallback onNext;
  final VoidCallback onRepeat;

  @override
  Widget build(BuildContext context) {
    // Height 60 + play 56 → no BOTTOM OVERFLOW (old 56/58 spilled by ~2–3px).
    return SizedBox(
      height: 60,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          IconButton(
            onPressed: onShuffle,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
            icon: IconlyIcon(
              Icons.shuffle_rounded,
              color: shuffle ? Colors.white : const Color(0xFFCFCFD2),
              size: 22,
            ),
          ),
          IconButton(
            onPressed: onPrevious,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            icon: const IconlyIcon(
              Icons.skip_previous_rounded,
              color: Color(0xFFF5F5F7),
              size: 32,
            ),
          ),
          GestureDetector(
            onTap: onPlay,
            child: Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFFF5F5F7),
              ),
              child: IconlyIcon(
                playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                color: const Color(0xFF0A0A0C),
                size: 34,
              ),
            ),
          ),
          IconButton(
            onPressed: onNext,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            icon: const IconlyIcon(
              Icons.skip_next_rounded,
              color: Color(0xFFF5F5F7),
              size: 32,
            ),
          ),
          IconButton(
            onPressed: onRepeat,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
            icon: IconlyIcon(
              Icons.repeat_rounded,
              color: loop ? Colors.white : const Color(0xFFCFCFD2),
              size: 22,
            ),
          ),
        ],
      ),
    );
  }
}

class _TransportRow extends StatelessWidget {
  const _TransportRow({
    required this.playing,
    required this.shuffle,
    required this.loop,
    required this.onShuffle,
    required this.onPrevious,
    required this.onPlay,
    required this.onNext,
    required this.onRepeat,
    this.tubeHeight = 118,
  });
  final bool playing;
  final bool shuffle;
  final bool loop;
  final double tubeHeight;
  final VoidCallback onShuffle;
  final VoidCallback onPrevious;
  final VoidCallback onPlay;
  final VoidCallback onNext;
  final VoidCallback onRepeat;

  @override
  Widget build(BuildContext context) => _GlassTube(
    playing: playing,
    shuffle: shuffle,
    loop: loop,
    height: tubeHeight,
    onShuffle: onShuffle,
    onPrevious: onPrevious,
    onPlay: onPlay,
    onNext: onNext,
    onRepeat: onRepeat,
  );
}

class _GlassTube extends StatelessWidget {
  const _GlassTube({
    required this.playing,
    required this.shuffle,
    required this.loop,
    required this.onShuffle,
    required this.onPrevious,
    required this.onPlay,
    required this.onNext,
    required this.onRepeat,
    this.height = 72,
  });
  final bool playing;
  final bool shuffle;
  final bool loop;
  final double height;
  final VoidCallback onShuffle;
  final VoidCallback onPrevious;
  final VoidCallback onPlay;
  final VoidCallback onNext;
  final VoidCallback onRepeat;

  static const _tube =
      'https://nowssb.com/assets/store/nowssb-store-mark.png';

  @override
  Widget build(BuildContext context) {
    final playSize = height >= 110 ? 58.0 : 50.0;
    return SizedBox(
      height: height,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          borderRadius: BorderRadius.all(Radius.circular(999)),
          image: DecorationImage(image: NetworkImage(_tube), fit: BoxFit.fill),
          boxShadow: [
            BoxShadow(
              color: Color(0x8C000000),
              blurRadius: 40,
              offset: Offset(0, 18),
            ),
          ],
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            8,
            height >= 110 ? 8 : 4,
            8,
            height >= 110 ? 10 : 6,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _TubeIcon(
                icon: Icons.shuffle_rounded,
                on: shuffle,
                onTap: onShuffle,
                label: 'Shuffle',
              ),
              _TubeIcon(
                icon: Icons.skip_previous_rounded,
                onTap: onPrevious,
                label: 'Previous',
              ),
              // Center play — simple circular Material icon (no headphone image assets).
              Semantics(
                button: true,
                label: playing ? 'Pause' : 'Play',
                child: GestureDetector(
                  onTap: onPlay,
                  child: Container(
                    width: playSize,
                    height: playSize,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(0xFFF5F5F7),
                      boxShadow: [
                        BoxShadow(
                          color: Color(0x66000000),
                          blurRadius: 12,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: IconlyIcon(
                      playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                      color: const Color(0xFF0A0A0C),
                      size: playSize * 0.55,
                    ),
                  ),
                ),
              ),
              _TubeIcon(
                icon: Icons.skip_next_rounded,
                onTap: onNext,
                label: 'Next',
              ),
              _TubeIcon(
                icon: Icons.repeat_rounded,
                on: loop,
                onTap: onRepeat,
                label: 'Repeat',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TubeIcon extends StatelessWidget {
  const _TubeIcon({
    required this.icon,
    required this.onTap,
    required this.label,
    this.on = false,
  });
  final IconData icon;
  final VoidCallback onTap;
  final String label;
  final bool on;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 44,
        height: 44,
        child: IconlyIcon(
          icon,
          color: on ? const Color(0xFFFFFFFF) : const Color(0xFFF4F4F5),
          size: 22,
          shadows: on
              ? const [Shadow(color: Color(0x8CDCE6FF), blurRadius: 12)]
              : const [Shadow(color: Color(0x8C000000), blurRadius: 8)],
        ),
      ),
    ),
  );
}

class _GlassOrb extends StatelessWidget {
  const _GlassOrb({
    required this.icon,
    required this.onTap,
    required this.label,
    this.on = false,
    this.filled = false,
    this.play = false,
  });
  final IconData icon;
  final VoidCallback onTap;
  final String label;
  final bool on;
  final bool filled;
  final bool play;

  @override
  Widget build(BuildContext context) {
    final size = play ? 58.0 : 44.0;
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              begin: Alignment(-0.4, -0.6),
              end: Alignment(0.4, 0.8),
              colors: [Color(0xB346464E), Color(0xE60A0A0C)],
            ),
            boxShadow: [
              const BoxShadow(
                color: Color(0x59000000),
                blurRadius: 14,
                offset: Offset(0, 6),
              ),
              BoxShadow(
                color: on ? const Color(0x47DCE6FF) : const Color(0x1FFFFFFF),
                blurRadius: on ? 16 : 0,
                spreadRadius: 1,
              ),
            ],
          ),
          child: IconlyIcon(
            icon,
            color: const Color(0xFFF4F4F5),
            size: play ? 26 : 18,
          ),
        ),
      ),
    );
  }
}

class _ModeBtn extends StatelessWidget {
  const _ModeBtn({required this.icon, required this.on, required this.onTap});
  final IconData icon;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => IconButton(
    onPressed: onTap,
    iconSize: 22,
    color: on ? const Color(0xFFF5F5F7) : const Color(0xFFCFCFD2),
    icon: IconlyIcon(icon),
  );
}

class _WordOverlay extends StatelessWidget {
  const _WordOverlay({
    required this.word,
    required this.accent,
    required this.playing,
    required this.liked,
    required this.onReplay,
    required this.onNotes,
    required this.onLike,
    this.embedded = false,
    this.karaoke,
    this.stage,
  });
  final Word word;
  final Color accent;
  final bool playing;
  final bool liked;
  final VoidCallback onReplay;
  final VoidCallback onNotes;
  final VoidCallback onLike;
  final bool embedded;
  final Widget? karaoke;

  /// Teacher-recorded words: the stage in play, written as plain text
  /// ("Stage 1") inside the artwork box, right above the Devanagari pill.
  final int? stage;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: embedded
        ? EdgeInsets.zero
        : const EdgeInsets.fromLTRB(14, 16, 14, 14),
    decoration: embedded
        ? null
        : BoxDecoration(
            color: const Color(0xD1161618),
            borderRadius: BorderRadius.circular(23),
            border: Border.all(color: const Color(0x14FFFFFF)),
          ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // No English syllable pills and no Devanagari over the art: the
        // Devanagari sits only under the English title on the Practice card.
        if (word.organ.isNotEmpty) ...[
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(
                width: 28,
                height: 1,
                child: ColoredBox(color: Color(0x2EFFFFFF)),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  word.organ.toUpperCase(),
                  style: const TextStyle(
                    color: Color(0xFF8B8B90),
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 4.2,
                  ),
                ),
              ),
              const SizedBox(
                width: 28,
                height: 1,
                child: ColoredBox(color: Color(0x2EFFFFFF)),
              ),
            ],
          ),
        ],
        // Plain "Stage 1" / "Stage 2" / "Stage 3" inside the artwork box where
        // the girl is: normal white text, no icon, no "of 3", no pill around
        // it (Ribon, Dec 18: "put stage one in the box where the girl is").
        if (stage != null) ...[
          Text(
            'Stage $stage',
            key: const ValueKey('player-artwork-stage'),
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2,
              height: 1.2,
              shadows: [
                Shadow(color: Color(0xE6000000), blurRadius: 6, offset: Offset(0, 1)),
                Shadow(color: Color(0x99000000), blurRadius: 14),
              ],
            ),
          ),
          const SizedBox(height: 2),
        ],
        if (karaoke != null) karaoke!,
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            color: const Color(0xE6222226),
            borderRadius: BorderRadius.circular(99),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _ActBtn(icon: Icons.replay_rounded, onTap: onReplay),
              Container(width: 1, height: 16, color: const Color(0x2EFFFFFF)),
              _ActBtn(icon: Icons.dashboard_customize_outlined, onTap: onNotes),
            ],
          ),
        ),
      ],
    ),
  );
}

class _ActBtn extends StatelessWidget {
  const _ActBtn({required this.icon, required this.onTap, this.color});
  final IconData icon;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: SizedBox(
      width: 40,
      height: 40,
      child: IconlyIcon(icon, color: color ?? Colors.white, size: 20),
    ),
  );
}

class _PronunciationChip extends StatelessWidget {
  const _PronunciationChip({
    required this.part,
    required this.accent,
    this.compact = false,
  });
  final WordPart part;
  final Color accent;
  final bool compact;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.symmetric(
      horizontal: compact ? 13 : 13,
      vertical: compact ? 8 : 8,
    ),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(99),
      boxShadow: const [
        BoxShadow(
          color: Color(0x47000000),
          blurRadius: 16,
          offset: Offset(0, 6),
        ),
      ],
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (part.deva.isNotEmpty)
          Text(
            part.deva,
            style: TextStyle(
              color: const Color(0xFF0A0A12),
              fontSize: compact ? 12 : 16,
              height: 1.2,
            ),
          ),
        Text(
          part.roman.isEmpty ? part.deva : part.roman,
          style: TextStyle(
            color: const Color(0xFF0A0A12),
            fontSize: compact ? 10 : 13,
            fontWeight: FontWeight.w800,
            letterSpacing: .4,
          ),
        ),
        if (!compact)
          Text(
            '${part.hold.toStringAsFixed(part.hold.truncateToDouble() == part.hold ? 0 : 1)}s',
            style: const TextStyle(
              color: Color(0x8C0A0A12),
              fontSize: 9,
              fontWeight: FontWeight.w800,
            ),
          ),
      ],
    ),
  );
}

class _TransportTube extends StatelessWidget {
  const _TransportTube({
    required this.playing,
    required this.hasPrevious,
    required this.hasNext,
    required this.durationLabel,
    required this.onLibrary,
    required this.onPrevious,
    required this.onPlay,
    required this.onNext,
    required this.onReplay,
    required this.onRewind,
  });
  final bool playing;
  final bool hasPrevious;
  final bool hasNext;
  final String durationLabel;
  final VoidCallback onLibrary;
  final VoidCallback onPrevious;
  final VoidCallback onPlay;
  final VoidCallback onNext;
  final VoidCallback onReplay;
  final VoidCallback onRewind;

  static const _tube =
      'https://nowssb.com/assets/store/nowssb-store-mark.png';
  static const _play =
      'https://nowssb.com/assets/store/nowssb-store-mark.png';
  static const _pause =
      'https://nowssb.com/assets/store/nowssb-store-mark.png';
  static const _prev =
      'https://nowssb.com/assets/store/nowssb-store-mark.png';
  static const _next =
      'https://nowssb.com/assets/store/nowssb-store-mark.png';

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 88, maxWidth: 268),
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    decoration: const BoxDecoration(
      image: DecorationImage(image: NetworkImage(_tube), fit: BoxFit.fill),
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        GestureDetector(
          onTap: onRewind,
          child: const SizedBox(
            width: 32,
            height: 32,
            child: IconlyIcon(
              Icons.fast_rewind_rounded,
              color: Color(0xFFF5F5F7),
              size: 22,
            ),
          ),
        ),
        _ImageControl(
          asset: 'assets/store/nowssb-store-mark.png',
          network: _prev,
          label: 'Previous',
          onTap: hasPrevious ? onPrevious : null,
          size: 44,
        ),
        GestureDetector(
          onTap: onPlay,
          child: SizedBox(
            width: 58,
            height: 58,
            child: EditableImage.asset(
              playing
                  ? 'assets/store/nowssb-store-mark.png'
                  : 'assets/store/nowssb-store-mark.png',
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) =>
                  Image.network(playing ? _pause : _play, fit: BoxFit.contain),
              slot: 'practice_player.TransportTube',
            ),
          ),
        ),
        _ImageControl(
          asset: 'assets/store/nowssb-store-mark.png',
          network: _next,
          label: 'Next',
          onTap: hasNext ? onNext : null,
          size: 44,
        ),
        GestureDetector(
          onTap: onReplay,
          child: const SizedBox(
            width: 32,
            height: 32,
            child: IconlyIcon(
              Icons.replay_rounded,
              color: Color(0xFFF5F5F7),
              size: 22,
            ),
          ),
        ),
      ],
    ),
  );
}

class _WordActionStrip extends StatelessWidget {
  const _WordActionStrip({
    required this.accent,
    required this.video,
    required this.onRoutine,
    required this.onPractice,
    required this.onStore,
  });
  final Color accent;
  final String video;
  final VoidCallback onRoutine;
  final VoidCallback onPractice;
  final VoidCallback onStore;

  Widget _sep() => const Center(
    child: SizedBox(
      width: 1.5,
      height: 34,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Color(0xB8FFFFFF),
          borderRadius: BorderRadius.all(Radius.circular(1)),
          boxShadow: [BoxShadow(color: Color(0x59FFFFFF), blurRadius: 5)],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    // Match WebView `.lgp-pr-glass`: word-acts-tab is an OPAQUE background;
    // the looping tab film paints ON TOP in the aperture (DeviceFrame.wordActs
    // opaqueAperture). Stacking the bezel over the video hid it as a dark blur.
    return TvFrame(
      asset: video,
      frame: DeviceFrame.wordActs,
      priority: ClipPriority.feature,
      autoplay: true,
      obeyMotion: false,
      overlay: ColoredBox(
        color: Colors.transparent,
        child: Row(
          children: [
            Expanded(
              child: _WordAction(
                svg: kRoutineMark,
                label: 'My routine',
                onTap: onRoutine,
              ),
            ),
            _sep(),
            Expanded(
              child: PracticeDockOrb(onTap: onPractice, accent: accent),
            ),
            _sep(),
            Expanded(
              child: _WordAction(
                svg: NwsbMarks.bag,
                label: 'Store',
                onTap: onStore,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WordAction extends StatelessWidget {
  const _WordAction({
    required this.svg,
    required this.label,
    required this.onTap,
    this.accent,
  });
  final String svg;
  final String label;
  final VoidCallback onTap;
  final Color? accent;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          NwsbIcon(svg, size: 22, color: Colors.white, strokeWidth: 1.7),
          const SizedBox(height: 2),
          Text(
            label.toUpperCase(),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 8,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.0,
            ),
          ),
        ],
      ),
    ),
  );
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({
    required this.icon,
    required this.onTap,
    this.size = 42,
  });
  final IconData icon;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0x2EFFFFFF),
    shape: const CircleBorder(side: BorderSide(color: Color(0x66FFFFFF))),
    child: InkWell(
      customBorder: const CircleBorder(),
      onTap: onTap,
      child: SizedBox(
        width: size,
        height: size,
        child: IconlyIcon(icon, color: Colors.white, size: size * .48),
      ),
    ),
  );
}

class _BareIconButton extends StatelessWidget {
  const _BareIconButton({super.key, required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    behavior: HitTestBehavior.opaque,
    child: SizedBox(
      width: 42,
      height: 42,
      child: IconlyIcon(icon, color: Colors.white, size: 26),
    ),
  );
}

class _Equalizer extends StatelessWidget {
  const _Equalizer({required this.active, required this.accent});
  final bool active;
  final Color accent;
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: List.generate(
      4,
      (i) => AnimatedContainer(
        duration: Duration(milliseconds: active ? 300 + i * 90 : 180),
        curve: Curves.easeInOut,
        width: 2.5,
        height: active ? 8.0 + (i.isEven ? 8 : 3) : 7.0 + i * 2,
        margin: const EdgeInsets.symmetric(horizontal: 1),
        decoration: BoxDecoration(
          color: accent,
          borderRadius: BorderRadius.circular(3),
          boxShadow: [BoxShadow(color: accent.withOpacity(.7), blurRadius: 5)],
        ),
      ),
    ),
  );
}

class _VolumeRail extends StatelessWidget {
  const _VolumeRail({required this.value, required this.onChanged});
  final double value;
  final ValueChanged<double> onChanged;
  @override
  Widget build(BuildContext context) => Container(
    width: 36,
    height: 128,
    decoration: BoxDecoration(
      color: const Color(0x2BFFFFFF),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0x55FFFFFF)),
    ),
    child: Column(
      children: [
        const SizedBox(height: 4),
        Expanded(
          child: RotatedBox(
            quarterTurns: 3,
            child: Slider(
              value: value,
              onChanged: onChanged,
              activeColor: Colors.white,
              inactiveColor: const Color(0x55FFFFFF),
            ),
          ),
        ),
        IconlyIcon(
          value == 0 ? Icons.volume_off_rounded : Icons.volume_up_rounded,
          color: Colors.white,
          size: 17,
        ),
        const SizedBox(height: 8),
      ],
    ),
  );
}

class _ImageControl extends StatelessWidget {
  const _ImageControl({
    required this.asset,
    required this.label,
    required this.onTap,
    required this.size,
    this.network,
  });
  final String asset;
  final String label;
  final VoidCallback? onTap;
  final double size;
  final String? network;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: Opacity(
      opacity: onTap == null ? .35 : 1,
      child: InkResponse(
        onTap: onTap,
        radius: size * .62,
        child: SizedBox(
          width: size,
          height: size,
          child: EditableImage.asset(
            asset,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => network != null
                ? Image.network(
                    network!,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => IconlyIcon(
                      label == 'Play'
                          ? Icons.play_arrow_rounded
                          : Icons.circle_outlined,
                      color: Colors.white,
                      size: size * .68,
                    ),
                  )
                : IconlyIcon(
                    label == 'Play'
                        ? Icons.play_arrow_rounded
                        : Icons.circle_outlined,
                    color: Colors.white,
                    size: size * .68,
                  ),
            slot: 'practice_player.ImageControl',
          ),
        ),
      ),
    ),
  );
}

class _PlayerTheme {
  const _PlayerTheme({
    required this.image,
    required this.video,
    required this.accent,
  });
  final String image;
  final String video;
  final Color accent;
}

class _BottomDot extends StatelessWidget {
  const _BottomDot({required this.active});
  final bool active;
  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: const Duration(milliseconds: 220),
    width: 5,
    height: 5,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: active ? const Color(0xFFF5F5F7) : const Color(0x47FFFFFF),
      boxShadow: active
          ? const [BoxShadow(color: Color(0x59FFFFFF), blurRadius: 8)]
          : null,
    ),
  );
}

class _SubtitleMarquee extends StatelessWidget {
  const _SubtitleMarquee({required this.lines, required this.animation});
  final List<String> lines;
  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        if (lines.isEmpty) return const SizedBox.shrink();
        final i = (animation.value * lines.length).floor() % lines.length;
        return Text(
          lines[i],
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Color(0xFF8B8B90),
            fontSize: 14,
            height: 1.2,
          ),
        );
      },
    );
  }
}

const _playerThemes = <_PlayerTheme>[
  _PlayerTheme(
    image: 'assets/store/nowssb-store-mark.png',
    video: kPlayerBoxFilm,
    accent: Color(0xFF9BB8FF),
  ),
  _PlayerTheme(
    image: 'assets/store/nowssb-store-mark.png',
    video: kPlayerBoxWaveFilm,
    accent: Color(0xFF7FE9DA),
  ),
  _PlayerTheme(
    image: 'assets/store/nowssb-store-mark.png',
    video: kPlayerBoxFilm,
    accent: Color(0xFFBD7BFF),
  ),
  _PlayerTheme(
    image: 'assets/store/nowssb-store-mark.png',
    video: kPlayerBoxWaveFilm,
    accent: Color(0xFFA6DCFF),
  ),
  _PlayerTheme(
    image: 'assets/store/nowssb-store-mark.png',
    video: kPlayerBoxFilm,
    accent: Color(0xFFB9A6FF),
  ),
  _PlayerTheme(
    image: 'assets/store/nowssb-store-mark.png',
    video: kPlayerBoxWaveFilm,
    accent: Color(0xFFA6C8FF),
  ),
  _PlayerTheme(
    image: 'assets/store/nowssb-store-mark.png',
    video: kPlayerBoxFilm,
    accent: Color(0xFFB9A6FF),
  ),
  _PlayerTheme(
    image: 'assets/store/nowssb-store-mark.png',
    video: kPlayerBoxWaveFilm,
    accent: Color(0xFFE8D5A3),
  ),
  _PlayerTheme(
    image: 'assets/store/nowssb-store-mark.png',
    video: kPlayerBoxFilm,
    accent: Color(0xFFF0D9A8),
  ),
  _PlayerTheme(
    image: 'assets/store/nowssb-store-mark.png',
    video: kPlayerBoxWaveFilm,
    accent: Color(0xFF8FE6FF),
  ),
];

/// Default cover stills the practice player uses when a word has no
/// WordArt upload and no word image of its own, in queue order.
List<String> get kPlayerThemeImages =>
    [for (final t in _playerThemes) t.image];

/// The cover the practice player shows for [word] at queue [index].
///
/// The word's own poster first (black, the word three times, a model in
/// NowssB headphones, a ribbon in the word's colour). A word without a
/// bundled poster uses its WordArt upload or own image; anything else gets
/// the NowssB poster. Never a generic theme still and never a letter tile.
/// [index] is kept so callers stay in queue order.
/// Where the player saves its shuffle switch (the tablet now-playing card
/// flips the same one).
const kPlayerShuffleKey = 'nwsb_player_shuffle';

String playerCoverArtFor(Word? word, int index) {
  if (word == null) return kNowssbPoster;
  // Every word shows a poster in Ribon's official styling: its own bundled
  // poster, or one drawn live in the same styling. Never a photo, a
  // collection banner or an upload.
  return wordPosterPath(word.word);
}


class _PracticeNotesSheet extends StatelessWidget {
  const _PracticeNotesSheet({
    required this.word,
    required this.accent,
    required this.onClose,
  });

  final Word word;
  final Color accent;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(34),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 32, sigmaY: 32),
            child: Container(
              constraints: const BoxConstraints(maxHeight: 650),
              decoration: BoxDecoration(
                color: const Color(0xCC080A0E),
                borderRadius: BorderRadius.circular(34),
                border: Border.all(color: Colors.white.withOpacity(.16)),
                boxShadow: [
                  BoxShadow(color: accent.withOpacity(.16), blurRadius: 70),
                ],
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 38,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(.24),
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        const Expanded(
                          child: EditableLabel(
                            'practice_player.PracticeNotesSheet',
                            'NOTES',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 2.4,
                            ),
                          ),
                        ),
                        GestureDetector(
                          onTap: onClose,
                          child: const IconlyIcon(
                            Icons.close_rounded,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      word.word,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 34,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      word.meaning.isEmpty
                          ? 'Meaning notes for this word.'
                          : word.meaning,
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 13,
                      ),
                    ),
                    if (word.meanings.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        word.meanings.join(' · '),
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                          height: 1.4,
                        ),
                      ),
                    ],
                    if (word.notes.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(
                        word.notes,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                          height: 1.45,
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    ColoredSplitPromoBanner(
                      spec: const SplitPromoSpec(
                        title: 'Unlock every\ntone and plan.',
                        cta: 'View plans',
                        leftColor: Color(0xFF1A2744),
                        rightColor: Color(0xFFC9A227),
                        art: SplitPromoArts.pose09,
                      ),
                      margin: EdgeInsets.zero,
                    ),
                    const SizedBox(height: 14),
                    _noteBlock(
                      'PRONUNCIATION',
                      word.tip.isEmpty
                          ? 'Follow the reference sound slowly and keep the resonance steady through the hold.'
                          : word.tip,
                    ),
                    if (word.organ.isNotEmpty)
                      _noteBlock('SOUND TYPE', word.organ),
                    if (word.parts.isNotEmpty)
                      _noteBlock(
                        'SOUND MAP',
                        word.parts
                            .map((p) => p.roman.isNotEmpty ? p.roman : p.deva)
                            .join('  ·  '),
                      ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(.045),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: Colors.white.withOpacity(.08),
                        ),
                      ),
                      child: Row(
                        children: [
                          IconlyIcon(
                            Icons.auto_awesome_rounded,
                            color: accent,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: EditableLabel(
                              'practice_player.PracticeNotesSheet',
                              'Play the reference. Speak naturally. The practice engine compares your spoken word with the target sound.',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                                height: 1.45,
                              ),
                            ),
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
    );
  }

  Widget _noteBlock(String title, String body) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(.035),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Colors.white.withOpacity(.075)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            EditableLabel(
              'practice_player.PracticeNotesSheet',
              title,
              style: const TextStyle(
                color: Colors.white54,
                fontSize: 10,
                letterSpacing: 1.8,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 7),
            EditableLabel(
              'practice_player.PracticeNotesSheet',
              body,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shown only while a teacher recording plays: the word in Devanagari in a
/// small glass pill (same look as the replay pill) with the akshara being
/// voiced lit up.
class _KaraokePill extends StatelessWidget {
  const _KaraokePill({required this.deva, required this.times});
  final String deva;
  final List<List<double>> times;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<Duration?>(
        valueListenable: WordVoice.instance.position,
        builder: (_, pos, __) => AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          transitionBuilder: (c, a) => FadeTransition(
            opacity: a,
            child: SizeTransition(sizeFactor: a, axisAlignment: 1, child: c),
          ),
          child: pos == null
              ? const SizedBox(key: ValueKey('player-karaoke-off'), width: double.infinity)
              : Padding(
                  key: const ValueKey('player-karaoke-pill'),
                  padding: const EdgeInsets.only(top: 8),
                  // Centred straight above the replay / grid pill.
                  child: Center(
                    child: Container(
                      // Devanagari sits high in its line box: the tall upper
                      // matras (ो ी ै ँ) reach the top of the box while the
                      // font keeps empty descent space below, so even padding
                      // left the ink pushed up. More room above than below
                      // puts the visible ink dead-centre, with breathing room
                      // for upper and lower matras (Ribon, Dec 18).
                      padding: const EdgeInsets.fromLTRB(18, 8, 18, 3),
                      decoration: BoxDecoration(
                        color: const Color(0xE6222226),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: DefaultTextHeightBehavior(
                        textHeightBehavior: const TextHeightBehavior(
                          leadingDistribution: TextLeadingDistribution.even,
                        ),
                        child: AksharaKaraoke(deva: deva, times: times, size: 22),
                      ),
                    ),
                  ),
                ),
        ),
      );
}
