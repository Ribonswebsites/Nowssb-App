/// The native counterpart to www/nowssb-player.js.
///
/// The center box plays the neon rings film at the same size as before.
/// The page behind it stays on [kPlayerPageFilm]. Speech remains native
/// text-to-speech and completed words are recorded locally.
library;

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
import 'package:flutter_tts/flutter_tts.dart';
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
import '../widgets/how_it_works_card.dart';
import '../theme/tokens.dart';
import '../theme/player_aura.dart';
import 'sound_library.dart';
import 'aura_sound_library.dart';
import 'sound_settings_sheet.dart';
import 'player_settings.dart';
import 'my_routine.dart';
import 'select_level.dart';
export '../data/word_devanagari.dart' show wordDevanagari;
import 'player_intro.dart';
import 'player_guide.dart';
import 'practice_overlay.dart';
import '../widgets/pronunciation_survey.dart';
import '../data/settings.dart';
import '../data/playback_session.dart';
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

/// "Stage 2 of 3" (or just "Stage 1" when the word has one stage). Counts
/// whatever the teacher recorded, so it reads right for any number of stages.
String stageLabel(int number, int total) => total > 1 ? 'Stage $number of $total' : 'Stage $number';

/// "ABU DHABI" → "Abu Dhabi", "AMERICA" → "America".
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

  final FlutterTts _tts = FlutterTts();
  late final PageController _bottomPageController;
  Timer? _bottomAutoTimer;
  late final AnimationController _marqueeController;
  var _index = 0;
  var _playing = false;
  var _completed = false;
  var _liked = false;
  var _loop = false;
  var _repTarget = 7;
  var _shuffle = false;
  var _volume = 1.0;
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
      await _tts.stop();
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
      await _tts.stop();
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
      if (!mounted) return;
      // Decode the setup pages' pictures before they are shown. Normally the
      // splash already did; this covers an evicted cache.
      if (!guideSeen) unawaited(OnboardingWarmup.playerGuide(context));
      if (!introSeen) unawaited(OnboardingWarmup.playerIntro(context));
      setState(() {
        _guideDone = guideSeen;
        _introDone = introSeen;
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
      unawaited(_tts.stop());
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
      unawaited(_tts.stop());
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
    if (_playing || widget.words.isEmpty) return;
    // Paid words need a purchase or a plan (free words and admins pass).
    if (!await ensureWordOpen(context, _word) || !mounted || _playing) return;
    final unlocked = await WordPrivateStore.instance.resolve(_word);
    if (!mounted || _playing) return;
    if (!WordVoice.hasVoice(_word)) {
      // Only the client's own recordings are played (never a synthetic
      // voice). Until one is uploaded the word says so instead.
      setState(() {
        _paidOverride = unlocked;
        _completed = false;
        _error = 'The recording for ${_word.word} has not been added yet. It will play here as soon as it is.';
      });
      return;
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
      final prefs = Settings.instance;
      var rate = (0.34 * prefs.speed).clamp(0.2, 0.85);
      var pitch = 1.0;
      // EQ / bass / tone presets are no longer offered in Player settings,
      // so an old saved choice must not colour the voice either.
      var volume = _effectiveVolume(_volume);
      await _tts.awaitSpeakCompletion(true);
      await _tts.setLanguage('en-US');
      final voiceStore = await SharedPreferences.getInstance();
      final voicePref = voiceStore.getString('ss_voice') ?? 'Female';
      if (voicePref == 'Male') {
        pitch = (pitch * 0.72).clamp(0.5, 2.0);
        rate = (rate * 0.92).clamp(0.2, 0.85);
      }
      await _tts.setSpeechRate(rate);
      await _tts.setPitch(pitch.clamp(0.5, 2.0));
      final startVol = fadeInSeconds > 0 ? 0.0 : volume;
      await _tts.setVolume(startVol.clamp(0.0, 1.0));
      await _tts.stop();
      unawaited(WordVoice.instance.stop());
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
    try {
      await _tts.stop();
    } catch (_) {}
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
      await _tts.stop();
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
      await _tts.stop();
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
    await _tts.stop();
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
                                'Sounds Equalizer',
                                Icons.graphic_eq_rounded,
                                () {
                                  Navigator.of(ctx).pop();
                                  showSoundSettingsSheet(context);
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
                Icon(icon, color: const Color(0xFFE8D5A3), size: 18),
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

  void _openQueueSheet(BuildContext context) {
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Player',
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (ctx, _, __) => TabletSheet(child: _QueueSheet(
        words: widget.words,
        index: _index,
        themes: _playerThemes,
        mixTitle: widget.title,
        playing: _playing,
        onTogglePlay: () {
          unawaited(_togglePlay());
        },
        onPlayAt: (i) async {
          Navigator.of(context).pop();
          if (i == _index) {
            await _prepareAndPlay();
            return;
          }
          await _tts.stop();
          unawaited(WordVoice.instance.stop());
          setState(() {
            _index = i;
            _liked = false;
            _completed = false;
            _error = null;
          });
          await _loadLiked();
          await _prepareAndPlay();
        },
        onReorderQueue: (ordered) {
          unawaited(_persistQueueOrder(ordered));
        },
      )),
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
    final effective = _effectiveVolume(v);
    unawaited(_tts.setVolume(effective));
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
        await _tts.setVolume(0);
        await WordVoice.instance.setVolume(0);
        return;
      }
      final v = (target * (i / steps)).clamp(0.0, 1.0);
      await _tts.setVolume(v);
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
    await _tts.stop();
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
    await _tts.stop();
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
      unawaited(_tts.stop());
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

  void _openInfo() {
    showModalBottomSheet<void>(
      context: context,
      isDismissible: true,
      enableDrag: true,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      barrierColor: Colors.transparent,
      builder: (sheetContext) => _PlayerInfoSheet(
        word: _word,
        accent: _theme.accent,
      ),
    );
  }

  void _openHowItWorks() {
    showHowItWorks(context);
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
      unawaited(_tts.stop());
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
      _practiceOpen = false;
    });
  }

  Future<void> _handlePracticeTap() async {
    if (!mounted || _practiceOpen) return;
    if (!await ensureWordOpen(context, _word) || !mounted) return;
    final unlocked2 = await WordPrivateStore.instance.resolve(_word);
    if (!mounted) return;
    setState(() => _paidOverride = unlocked2);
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

  void _openSettingsLegacy() {
    showDialog<void>(
      context: context,
      barrierColor: const Color(0xB8060C18),
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 28),
        child: SizedBox(
          width: 360,
          height: 560,
          child: Stack(
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: const Color(0xE6060C18),
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: const Color(0x44C8E8F5)),
                    boxShadow: [
                      BoxShadow(
                        color: _theme.accent.withOpacity(.26),
                        blurRadius: 42,
                      ),
                    ],
                  ),
                  child: CustomPaint(
                    painter: _AuraSettingsPainter(accent: _theme.accent),
                  ),
                ),
              ),
              Positioned(
                top: 18,
                left: 22,
                right: 22,
                child: Row(
                  children: [
                    IconButton(
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints.tightFor(
                        width: 36,
                        height: 36,
                      ),
                      onPressed: () => Navigator.of(dialogContext).pop(),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: Colors.white70,
                        size: 22,
                      ),
                    ),
                    const Expanded(
                      child: EditableLabel(
                        'practice_player.PracticePlayerScreen',
                        'NowssB Player',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          letterSpacing: .2,
                        ),
                      ),
                    ),
                    const SizedBox(width: 36),
                  ],
                ),
              ),
              Center(
                child: Container(
                  width: 112,
                  height: 112,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0x331D3448),
                    border: Border.all(
                      color: _theme.accent.withOpacity(.75),
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _theme.accent.withOpacity(.18),
                        blurRadius: 26,
                      ),
                    ],
                  ),
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.settings_rounded,
                        color: Colors.white,
                        size: 30,
                      ),
                      SizedBox(height: 5),
                      EditableLabel(
                        'practice_player.PracticePlayerScreen',
                        'SETTINGS',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.8,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              _RadialOption(
                alignment: const Alignment(0, -.62),
                label: 'VOICE',
                value: 'Device',
                icon: Icons.record_voice_over_rounded,
                accent: _theme.accent,
                onTap: () => ScaffoldMessenger.of(this.context).showSnackBar(
                  const SnackBar(
                    content: EditableLabel(
                      'practice_player.PracticePlayerScreen',
                      'NowssB uses your selected device voice.',
                    ),
                  ),
                ),
              ),
              _RadialOption(
                alignment: const Alignment(.72, -.2),
                label: 'LOOP',
                value: _loop ? 'On' : 'Off',
                icon: Icons.all_inclusive_rounded,
                accent: _theme.accent,
                onTap: () => setState(() => _loop = !_loop),
              ),
              _RadialOption(
                alignment: const Alignment(.45, .62),
                label: 'REPS',
                value: '${_repTarget}×',
                icon: Icons.repeat_rounded,
                accent: _theme.accent,
                onTap: () => setState(
                  () => _repTarget = _repTarget == 3
                      ? 7
                      : _repTarget == 7
                      ? 11
                      : _repTarget == 11
                      ? 21
                      : 3,
                ),
              ),
              _RadialOption(
                alignment: const Alignment(-.45, .62),
                label: 'LIBRARY',
                value: 'Open',
                icon: Icons.library_music_rounded,
                accent: _theme.accent,
                onTap: () {
                  Navigator.of(dialogContext).pop();
                  showModalBottomSheet<void>(
                    context: this.context,
                    isDismissible: true,
                    enableDrag: true,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (_) => const FractionallySizedBox(
                      heightFactor: .96,
                      child: AuraSoundLibraryScreen(),
                    ),
                  );
                },
              ),
              _RadialOption(
                alignment: const Alignment(-.72, -.2),
                label: 'REPLAY',
                value: 'Word',
                icon: Icons.replay_rounded,
                accent: _theme.accent,
                onTap: _prepareAndPlay,
              ),
              const Positioned(
                left: 24,
                right: 24,
                bottom: 20,
                child: EditableLabel(
                  'practice_player.PracticePlayerScreen',
                  'Choose a player control',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white38,
                    fontSize: 10,
                    letterSpacing: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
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

    if (!_guideDone) {
      return PlayerGuideScreen(onDone: () => setState(() => _guideDone = true));
    }

    if (!_introDone) {
      return PlayerIntroScreen(
        sessionTitle: widget.title,
        wordCount: widget.words.length,
        onBack: () => Navigator.of(context).maybePop(),
        onSettings: _openSettings,
        onBegin: () {
          unawaited(_markIntroSeen());
          setState(() => _introDone = true);
          _rewardPlayerOpen();
        },
      );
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
            Positioned.fill(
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
            const Positioned.fill(child: ColoredBox(color: Color(0x55000000))),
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
                                  onInfo: _openInfo,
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
                                  onSyllable: (part) async {
                                    // No synthetic voice: syllables have no
                                    // recordings of their own yet.
                                    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(
                                      content: Text('Syllable recordings for ${part.roman.isNotEmpty ? part.roman : part.deva} have not been added yet.'),
                                    ));
                                  },
                                ),
                              ),
                            );
                    final header = _PlayerHeader(
                              onBack: _minimizeToPill,
                              onSettings: _openSettings,
                              onHowItWorks: _openHowItWorks,
                            );
                    final titleRow = Row(
                              children: [
                                const AppThinkingLoader(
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
                                    child: Icon(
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
                    final tagStage = _packStage;
                    final titleBlock = tagStage == null
                        ? titleRow
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              titleRow,
                              const SizedBox(height: 2),
                              // Lines up under the title (orb 72 + gap 12).
                              Padding(
                                padding: const EdgeInsets.only(left: 84),
                                child: PlayerStageTag(
                                  number: tagStage.number,
                                  total: _pack!.stages.length,
                                  onTap: _openLevel,
                                ),
                              ),
                            ],
                          );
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
                    return SingleChildScrollView(
                      controller: _pageScroll,
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: math.max(0, constraints.maxHeight - 28),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            header,
                            const SizedBox(height: 12),
                            stageAt(stageWidth),
                            const SizedBox(height: 18),
                            titleBlock,
                            const SizedBox(height: 6),
                            subtitle,
                            const SizedBox(height: 16),
                            progress,
                            const SizedBox(height: 8),
                            transport,
                            const SizedBox(height: 16),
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
                    );
                  },
                ),
              ),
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
    required this.onHowItWorks,
  });
  final VoidCallback onBack;
  final VoidCallback onSettings;
  final VoidCallback onHowItWorks;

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
        Align(
          alignment: Alignment.centerRight,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                button: true,
                label: 'How it works',
                child: _BareIconButton(
                  key: const ValueKey('player-how-it-works-btn'),
                  icon: Icons.info_outline_rounded,
                  onTap: onHowItWorks,
                ),
              ),
            ],
          ),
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
              'assets/frames/word-acts-tab.webp',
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
        Icon(icon, color: const Color(0xFFE8D5A3), size: 16),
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
                'Healer',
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
                'Healing through words',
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
                            child: Icon(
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
                              child: const Icon(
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

/// YTM continuous scroll-driven Up Next — NestedScrollView / slivers.
/// Collapse t from FlexibleSpaceBarSettings; plain icons only (no glass tube).
/// Large art shrinks + pins top-left; controls fade; filters stick; mini-bar
/// shows play (no Cast). Queue icon on the peek card still opens Sound Library.
class _QueueSheet extends StatefulWidget {
  const _QueueSheet({
    required this.words,
    required this.index,
    required this.themes,
    required this.mixTitle,
    required this.playing,
    required this.onTogglePlay,
    required this.onPlayAt,
    required this.onReorderQueue,
  });

  final List<Word> words;
  final int index;
  final List<_PlayerTheme> themes;
  final String mixTitle;
  final bool playing;
  final VoidCallback onTogglePlay;
  final ValueChanged<int> onPlayAt;
  final ValueChanged<List<String>> onReorderQueue;

  @override
  State<_QueueSheet> createState() => _QueueSheetState();
}

enum _QueueFilter { all, familiar, popular, discover, deepCuts }

class _QueueSheetState extends State<_QueueSheet> {
  static const _savedMixKey = 'nwsb_saved_upnext';
  static const _likedWordsKey = 'nwsb_liked_words';

  final _scrollCtrl = ScrollController();
  var _dismissing = false;
  var _handleDrag = 0.0;
  var _filter = _QueueFilter.all;
  late List<int> _order; // indices into widget.words
  var _saved = false;
  var _collapse = 0.0; // 0 expanded → 1 fully collapsed mini-header
  Set<String> _liked = {};
  Map<String, int> _playCounts = {};

  // Full YTM hero budget (below status pad): chrome + art + title + progress +
  // plain transport + ≥4px slack. Collapsed bar is toolbarHeight mini-row.
  static const _expandExtent = 528.0;
  static const _collapseExtent = 64.0;
  static const _heroArtMax = 300.0;

  @override
  void initState() {
    super.initState();
    _order = List<int>.generate(widget.words.length, (i) => i);
    _scrollCtrl.addListener(_onScroll);
    WordArt.instance.addListener(_onArt);
    unawaited(_hydrate());
  }

  void _onArt() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _scrollCtrl.removeListener(_onScroll);
    WordArt.instance.removeListener(_onArt);
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollCtrl.hasClients) return;
    if (_scrollCtrl.offset < -48) {
      _scrollCtrl.jumpTo(0);
      Navigator.of(context).maybePop();
      return;
    }
    final range = (_expandExtent - _collapseExtent).clamp(1.0, 9999.0);
    final next = (_scrollCtrl.offset / range).clamp(0.0, 1.0);
    if ((next - _collapse).abs() > 0.04) {
      setState(() => _collapse = next);
    }
  }

  Future<void> _hydrate() async {
    final prefs = await SharedPreferences.getInstance();
    final liked = prefs.getStringList(_likedWordsKey) ?? const <String>[];
    final counts = <String, int>{};
    for (final session in PracticeProgress.instance.sessionsSnapshot) {
      final w = '${session['word'] ?? ''}';
      if (w.isEmpty) continue;
      counts[w] = (counts[w] ?? 0) + 1;
    }
    if (!mounted) return;
    setState(() {
      _liked = liked.toSet();
      _playCounts = counts;
      _saved =
          (prefs.getStringList(_savedMixKey) ?? const <String>[]).isNotEmpty;
    });
  }

  String get _mixLabel {
    final t = widget.mixTitle.trim();
    if (t.isEmpty) return 'NowssB Mix';
    if (t.toLowerCase().endsWith(' mix')) return t;
    return '$t Mix';
  }

  List<int> get _filtered {
    bool practiced(Word w) => (_playCounts[w.word] ?? 0) > 0;
    final all = List<int>.from(_order);
    switch (_filter) {
      case _QueueFilter.all:
        return all;
      case _QueueFilter.familiar:
        return all.where((i) {
          final w = widget.words[i];
          return practiced(w) || _liked.contains(w.word);
        }).toList();
      case _QueueFilter.popular:
        final scored = all.toList()
          ..sort((a, b) {
            final ca = _playCounts[widget.words[a].word] ?? 0;
            final cb = _playCounts[widget.words[b].word] ?? 0;
            if (cb != ca) return cb.compareTo(ca);
            return a.compareTo(b);
          });
        if (scored.isEmpty) return scored;
        final keep = math.max(1, (scored.length * 0.45).ceil());
        final top = scored.take(keep).toSet();
        return all.where(top.contains).toList();
      case _QueueFilter.discover:
        return all.where((i) => !practiced(widget.words[i])).toList();
      case _QueueFilter.deepCuts:
        return all.where((i) {
          final w = widget.words[i];
          final plays = _playCounts[w.word] ?? 0;
          final long = _wordSecs(w) >= 16 || w.parts.length >= 4;
          return plays <= 1 && long;
        }).toList();
    }
  }

  Future<void> _saveMix() async {
    final prefs = await SharedPreferences.getInstance();
    final ordered = _order.map((i) => widget.words[i].word).toList();
    await prefs.setStringList(_savedMixKey, ordered);
    final liked = (prefs.getStringList(_likedWordsKey) ?? const <String>[])
        .toSet();
    for (final w in ordered) {
      liked.add(w);
    }
    await prefs.setStringList(_likedWordsKey, liked.toList()..sort());
    widget.onReorderQueue(ordered);
    if (!mounted) return;
    setState(() => _saved = true);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: EditableLabel(
          'practice_player.QueueSheet',
          'Saved to your library',
        ),
        duration: Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Word? get _currentWord => widget.words.isEmpty
      ? null
      : widget.words[widget.index.clamp(0, widget.words.length - 1)];

  _PlayerTheme get _currentTheme =>
      widget.themes[widget.index % math.max(widget.themes.length, 1)];

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final filtered = _filtered;
    final word = _currentWord;
    final theme = _currentTheme;
    final art = playerCoverArtFor(word, widget.index);

    final heroVideo = kPlayerBoxFilms[widget.index % kPlayerBoxFilms.length];

    return NotificationListener<ScrollNotification>(
      onNotification: (n) {
        // Swipe down at the top dismisses, like a music app's now-playing
        // sheet. The list uses bouncing physics, so a pull past the top shows
        // up as negative scroll pixels (not an OverscrollNotification) on
        // iOS-style physics, and as overscroll on clamping physics.
        if (_dismissing || n.metrics.axis != Axis.vertical) return false;
        final pulled = (n is OverscrollNotification &&
                n.overscroll < -16 &&
                n.metrics.pixels <= n.metrics.minScrollExtent + 1) ||
            (n is ScrollUpdateNotification &&
                n.dragDetails != null &&
                n.metrics.pixels < n.metrics.minScrollExtent - 64);
        if (pulled) {
          _dismissing = true;
          Navigator.of(context).maybePop();
        }
        return false;
      },
      child: PopScope(
        canPop: true,
        child: Material(
          color: Colors.transparent,
          child: Stack(
            children: [
              const Positioned.fill(
                child: IgnorePointer(
                  child: NwsbVideo(
                    asset: kPlayerPageFilm,
                    fit: BoxFit.cover,
                    priority: ClipPriority.decoration,
                    autoplay: true,
                    loop: true,
                    slot: 'practice_player.QueueSheet',
                  ),
                ),
              ),
              // Dimmed player backdrop — continuous with sheet rise
              Positioned.fill(
                child: GestureDetector(
                  onTap: () => Navigator.of(context).maybePop(),
                  child: ColoredBox(color: Color.fromRGBO(0, 0, 0, 0.18)),
                ),
              ),
              // Continuous NestedScrollView / CustomScrollView (YTM)
              Positioned.fill(
                child: NestedScrollView(
                  controller: _scrollCtrl,
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  headerSliverBuilder: (context, innerBoxIsScrolled) {
                    return [
                      SliverOverlapAbsorber(
                        handle: NestedScrollView.sliverOverlapAbsorberHandleFor(
                          context,
                        ),
                        sliver: SliverAppBar(
                          pinned: true,
                          stretch: true,
                          primary: true,
                          automaticallyImplyLeading: false,
                          backgroundColor: const Color(0xFF000000),
                          elevation: 0,
                          scrolledUnderElevation: 0,
                          // Collapsed height = sticky mini row (thumb + title + play).
                          toolbarHeight: _collapseExtent,
                          collapsedHeight: media.padding.top + _collapseExtent,
                          expandedHeight: media.padding.top + _expandExtent,
                          flexibleSpace: ClipRect(
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                // Source of truth: FlexibleSpaceBarSettings every frame.
                                final settings = context
                                    .dependOnInheritedWidgetOfExactType<
                                      FlexibleSpaceBarSettings
                                    >();
                                double localT;
                                if (settings != null) {
                                  final range =
                                      (settings.maxExtent - settings.minExtent)
                                          .clamp(1.0, 10000.0);
                                  localT =
                                      ((settings.maxExtent -
                                                  settings.currentExtent) /
                                              range)
                                          .clamp(0.0, 1.0);
                                } else {
                                  final maxH =
                                      media.padding.top + _expandExtent;
                                  final minH =
                                      media.padding.top + _collapseExtent;
                                  final h = constraints.maxHeight.clamp(
                                    minH,
                                    maxH,
                                  );
                                  localT = ((maxH - h) / (maxH - minH)).clamp(
                                    0.0,
                                    1.0,
                                  );
                                }
                                return _YtmCollapsingHero(
                                  topPad: media.padding.top,
                                  collapse: localT,
                                  maxHeight: constraints.maxHeight,
                                  art: art,
                                  wordName: word?.word,
                                  video: heroVideo,
                                  title: word?.word ?? 'NowssB',
                                  subtitle: 'NowssB',
                                  playing: widget.playing,
                                  durationSec: word == null
                                      ? 12.0
                                      : _wordSecs(word),
                                  shuffle: false,
                                  loop: false,
                                  artMax: _heroArtMax,
                                  // Shuffle = jump to a random word in the
                                  // queue; repeat = play this word again.
                                  onShuffle: () {
                                    if (widget.words.length < 2) return;
                                    var i = widget.index;
                                    while (i == widget.index) {
                                      i = math.Random().nextInt(
                                        widget.words.length,
                                      );
                                    }
                                    widget.onPlayAt(i);
                                  },
                                  onRepeat: () {
                                    if (widget.words.isEmpty) return;
                                    widget.onPlayAt(widget.index);
                                  },
                                  onPlay: widget.onTogglePlay,
                                  onPrevious: () {
                                    if (widget.words.isEmpty) return;
                                    final i =
                                        (widget.index - 1) %
                                        widget.words.length;
                                    widget.onPlayAt(
                                      i < 0 ? widget.words.length - 1 : i,
                                    );
                                  },
                                  onNext: () {
                                    if (widget.words.isEmpty) return;
                                    widget.onPlayAt(
                                      (widget.index + 1) % widget.words.length,
                                    );
                                  },
                                  onClose: () =>
                                      Navigator.of(context).maybePop(),
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                      SliverPersistentHeader(
                        pinned: true,
                        delegate: _QueueStickyHeadDelegate(
                          mixLabel: _mixLabel,
                          saved: _saved,
                          filter: _filter,
                          onSave: _saveMix,
                          onFilter: (f) => setState(() => _filter = f),
                        ),
                      ),
                    ];
                  },
                  body: Builder(
                    builder: (context) {
                      return CustomScrollView(
                        slivers: [
                          SliverOverlapInjector(
                            handle:
                                NestedScrollView.sliverOverlapAbsorberHandleFor(
                                  context,
                                ),
                          ),
                          if (filtered.isEmpty)
                            const SliverFillRemaining(
                              hasScrollBody: false,
                              child: Center(
                                child: EditableLabel(
                                  'practice_player.QueueSheet',
                                  'No tracks in this filter',
                                  style: TextStyle(
                                    color: Color(0xFF8E8E93),
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            )
                          else
                            SliverPadding(
                              padding: EdgeInsets.fromLTRB(
                                10,
                                4,
                                10,
                                28 + media.padding.bottom,
                              ),
                              sliver: SliverReorderableList(
                                itemCount: filtered.length,
                                onReorderItem: (oldIndex, newIndex) {
                                  final vis = List<int>.from(filtered);
                                  final item = vis.removeAt(oldIndex);
                                  vis.insert(
                                    newIndex.clamp(0, vis.length),
                                    item,
                                  );
                                  setState(() {
                                    final visSet = vis.toSet();
                                    final out = <int>[];
                                    var vi = 0;
                                    final base = List<int>.from(_order);
                                    for (final idx in base) {
                                      if (visSet.contains(idx)) {
                                        if (vi < vis.length) out.add(vis[vi++]);
                                      } else {
                                        out.add(idx);
                                      }
                                    }
                                    while (vi < vis.length) {
                                      out.add(vis[vi++]);
                                    }
                                    final seen = <int>{};
                                    _order = [
                                      for (final i in out)
                                        if (seen.add(i)) i,
                                    ];
                                  });
                                },
                                itemBuilder: (context, i) {
                                  final orig = filtered[i];
                                  final w = widget.words[orig];
                                  final rowArt = playerCoverArtFor(w, orig);
                                  final isCurrent = orig == widget.index;
                                  return ReorderableDelayedDragStartListener(
                                    key: ValueKey('q-$orig-${w.word}'),
                                    index: i,
                                    child: Material(
                                      color: isCurrent
                                          ? const Color(0x28FFFFFF)
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(12),
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(12),
                                        onTap: () => widget.onPlayAt(orig),
                                        child: Padding(
                                          padding: const EdgeInsets.fromLTRB(
                                            8,
                                            8,
                                            4,
                                            8,
                                          ),
                                          child: Row(
                                            children: [
                                              ClipRRect(
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                                child: SizedBox(
                                                  width: 48,
                                                  height: 48,
                                                  child: Stack(
                                                    fit: StackFit.expand,
                                                    children: [
                                                      rowArt.startsWith('http')
                                                          ? EditableImage.network(
                                                              rowArt,
                                                              fit: BoxFit.cover,
                                                              word: w.word,
                                                              errorBuilder:
                                                                  (
                                                                    _,
                                                                    __,
                                                                    ___,
                                                                  ) => const ColoredBox(
                                                                    color: Color(
                                                                      0xFF111111,
                                                                    ),
                                                                  ),
                                                              slot: 'practice_player.QueueSheet',
                                                            )
                                                          : EditableImage.asset(
                                                              rowArt,
                                                              fit: BoxFit.cover,
                                                              word: w.word,
                                                              errorBuilder:
                                                                  (
                                                                    _,
                                                                    __,
                                                                    ___,
                                                                  ) => const ColoredBox(
                                                                    color: Color(
                                                                      0xFF111111,
                                                                    ),
                                                                  ),
                                                              slot: 'practice_player.QueueSheet',
                                                            ),
                                                      if (isCurrent)
                                                        const Align(
                                                          alignment: Alignment
                                                              .bottomRight,
                                                          child: Padding(
                                                            padding:
                                                                EdgeInsets.all(
                                                                  3,
                                                                ),
                                                            child: Icon(
                                                              Icons
                                                                  .equalizer_rounded,
                                                              color: Color(
                                                                0xFFF5F5F7,
                                                              ),
                                                              size: 16,
                                                            ),
                                                          ),
                                                        ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      w.word,
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: TextStyle(
                                                        color: const Color(
                                                          0xFFF5F5F7,
                                                        ),
                                                        fontSize: 15,
                                                        fontWeight: isCurrent
                                                            ? FontWeight.w700
                                                            : FontWeight.w600,
                                                        letterSpacing: -0.15,
                                                      ),
                                                    ),
                                                    const SizedBox(height: 2),
                                                    Text(
                                                      _queueSub(w),
                                                      style: const TextStyle(
                                                        color: Color(
                                                          0xFF8E8E93,
                                                        ),
                                                        fontSize: 12,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              const Padding(
                                                padding: EdgeInsets.symmetric(
                                                  horizontal: 10,
                                                  vertical: 10,
                                                ),
                                                child: Icon(
                                                  Icons.drag_handle_rounded,
                                                  color: Color(0xFF8E8E93),
                                                  size: 22,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ),
              // Grab affordance at mid open
              Positioned(
                top: media.padding.top + 6,
                left: 0,
                right: 0,
                child: GestureDetector(
                  key: const ValueKey('queue-grab-handle'),
                  behavior: HitTestBehavior.opaque,
                  onVerticalDragStart: (_) => _handleDrag = 0,
                  onVerticalDragUpdate: (d) => _handleDrag += d.delta.dy,
                  onVerticalDragEnd: (d) {
                    if ((d.primaryVelocity ?? 0) > 160 || _handleDrag > 60) {
                      Navigator.of(context).maybePop();
                    }
                  },
                  onTap: () => Navigator.of(context).maybePop(),
                  child: SizedBox(
                    height: 28,
                    child: Center(
                      child: Container(
                        width: 42,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0x7AFFFFFF),
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    ),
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

/// Continuous YTM Up Next hero — one collapse t ∈ [0,1] every frame.
/// t≈0: full-width art/video, title+artist below (untruncated), progress, plain
///       Material transport (large white circular play) — NO glass tube.
/// t≈1: sticky mini row — small thumb + title + artist + play (no Cast).
/// Mid: geometry/opacity lerp only (Curves.easeInOutCubic). No stage jump-cuts.
class _YtmCollapsingHero extends StatelessWidget {
  const _YtmCollapsingHero({
    required this.topPad,
    required this.collapse,
    required this.maxHeight,
    required this.art,
    this.wordName,
    required this.video,
    required this.title,
    required this.subtitle,
    required this.playing,
    required this.durationSec,
    required this.shuffle,
    required this.loop,
    required this.onPlay,
    required this.onPrevious,
    required this.onNext,
    required this.onClose,
    this.artMax = 300.0,
    this.onShuffle,
    this.onRepeat,
  });

  final VoidCallback? onShuffle;
  final VoidCallback? onRepeat;

  final double topPad;
  final double collapse;
  final double maxHeight;
  final String art;
  final String? wordName;
  final String video;
  final String title;
  final String subtitle;
  final bool playing;
  final double durationSec;
  final bool shuffle;
  final bool loop;
  final VoidCallback onPlay;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onClose;
  final double artMax;

  @override
  Widget build(BuildContext context) {
    final t = collapse.clamp(0.0, 1.0);
    final et = Curves.easeInOutCubic.transform(t);
    final w = MediaQuery.sizeOf(context).width;
    final h = maxHeight;

    // Continuous crossfades — overlapping, no hard dead-zones / stage cuts.
    final fullOpacity = (1.0 - (t / 0.72)).clamp(0.0, 1.0);
    final miniOpacity = ((t - 0.38) / 0.62).clamp(0.0, 1.0);

    return SizedBox.expand(
      child: Stack(
        fit: StackFit.expand,
        clipBehavior: Clip.hardEdge,
        children: [
          if (fullOpacity > 0.01)
            Positioned.fill(
              child: IgnorePointer(
                ignoring: fullOpacity < 0.12,
                child: Opacity(
                  opacity: fullOpacity,
                  child: _buildFull(context, w, h, t, et),
                ),
              ),
            ),
          if (miniOpacity > 0.01)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: topPad + 64,
              child: IgnorePointer(
                ignoring: miniOpacity < 0.12,
                child: Opacity(
                  opacity: miniOpacity,
                  child: Padding(
                    padding: EdgeInsets.only(top: topPad),
                    child: _buildMini(w),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _artBox(double size, {required double radius}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: Color(0xFF050505)),
            if (video.isNotEmpty)
              NwsbVideo(
                asset: video,
                poster: art,
                fit: BoxFit.cover,
                alignment: const Alignment(0, -0.2),
                priority: ClipPriority.feature,
                autoplay: true,
                loop: true,
                showPoster: true,
                obeyMotion: false,
                slot: 'practice_player.YtmCollapsingHero',
              )
            else if (art.startsWith('http'))
              EditableImage.network(
                art,
                fit: BoxFit.cover,
                word: wordName,
                errorBuilder: (_, __, ___) =>
                    const ColoredBox(color: Color(0xFF111111)),
                slot: 'practice_player.YtmCollapsingHero',
              )
            else
              EditableImage.asset(
                art,
                fit: BoxFit.cover,
                word: wordName,
                errorBuilder: (_, __, ___) =>
                    const ColoredBox(color: Color(0xFF111111)),
                slot: 'practice_player.YtmCollapsingHero',
              ),
          ],
        ),
      ),
    );
  }

  /// Expanded column sized to [h] so content never exceeds flexibleSpace
  /// (kills BOTTOM OVERFLOW). Fixed sections lerp down with et; art takes rest.
  Widget _buildFull(
    BuildContext context,
    double w,
    double h,
    double t,
    double et,
  ) {
    final chromeH = lerpDouble(44.0, 0.0, et)!;
    final titleBlockH = lerpDouble(58.0, 0.0, et)!;
    final progressH = lerpDouble(38.0, 0.0, et)!;
    final transportH = lerpDouble(60.0, 0.0, et)!;
    final slack = lerpDouble(8.0, 0.0, et)!; // ≥4px when expanded
    final gapAfterChrome = lerpDouble(6.0, 0.0, et)!;
    final gapAfterArt = lerpDouble(10.0, 0.0, et)!;
    final gapAfterTitle = lerpDouble(6.0, 0.0, et)!;
    final gapAfterProgress = lerpDouble(4.0, 0.0, et)!;

    final reserved =
        topPad +
        chromeH +
        gapAfterChrome +
        titleBlockH +
        gapAfterArt +
        progressH +
        gapAfterTitle +
        transportH +
        gapAfterProgress +
        slack;
    final artBudget = math.max(0.0, h - reserved);
    final artSize = math.min(math.min(w - 48.0, artMax), artBudget);
    final radius = lerpDouble(18.0, 8.0, et)!;
    final controlsFade = (1.0 - et * 1.15).clamp(0.0, 1.0);

    return SizedBox(
      height: h,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: topPad),
              if (chromeH > 0.5)
                SizedBox(
                  height: chromeH,
                  child: Opacity(
                    opacity: controlsFade,
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: onClose,
                          icon: const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: Color(0xFFCFCFD2),
                            size: 28,
                          ),
                        ),
                        const Spacer(),
                        const AppThinkingLoader(
                          size: 36,
                          state: OrbState.composing,
                          blackCircle: true,
                        ),
                        const SizedBox(width: 8),
                      ],
                    ),
                  ),
                ),
              if (gapAfterChrome > 0.5) SizedBox(height: gapAfterChrome),
              SizedBox(
                height: artBudget,
                child: Center(
                  child: artSize > 1
                      ? GlassWrap(
                          margin: EdgeInsets.zero,
                          padding: const EdgeInsets.all(8),
                          radius: 22,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: SizedBox(
                              width: artSize,
                              height: artSize,
                              child: video.isNotEmpty
                                  ? NwsbVideo(
                                      asset: video,
                                      poster: art,
                                      fit: BoxFit.cover,
                                      priority: ClipPriority.feature,
                                      autoplay: true,
                                      loop: true,
                                      obeyMotion: false,
                                      slot: 'practice_player.YtmCollapsingHero',
                                    )
                                  : const ColoredBox(color: Color(0xFF111111)),
                            ),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ),
              if (gapAfterArt > 0.5) SizedBox(height: gapAfterArt),
              if (titleBlockH > 0.5)
                SizedBox(
                  height: titleBlockH,
                  child: Opacity(
                    opacity: controlsFade,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          EditableLabel(
                            'practice_player.YtmCollapsingHero',
                            title,
                            maxLines: 2,
                            overflow: TextOverflow.fade,
                            softWrap: true,
                            style: TextStyle(
                              color: const Color(0xFFF5F5F7),
                              fontSize: lerpDouble(24, 16, et)!,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.2,
                              height: 1.15,
                            ),
                          ),
                          const SizedBox(height: 2),
                          EditableLabel(
                            'practice_player.YtmCollapsingHero',
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: const Color(0xFF8E8E93),
                              fontSize: lerpDouble(14, 12, et)!,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              if (gapAfterTitle > 0.5) SizedBox(height: gapAfterTitle),
              if (progressH > 0.5)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: SizedBox(
                    height: progressH,
                    child: Opacity(
                      opacity: controlsFade,
                      child: ClipRect(
                        child: _ProgressBar(
                          playing: playing,
                          durationSec: durationSec,
                        ),
                      ),
                    ),
                  ),
                ),
              if (gapAfterProgress > 0.5) SizedBox(height: gapAfterProgress),
              if (transportH > 0.5)
                SizedBox(
                  height: transportH,
                  child: Opacity(
                    opacity: controlsFade,
                    child: ClipRect(
                      child: _PlainTransportRow(
                        playing: playing,
                        shuffle: shuffle,
                        loop: loop,
                        onShuffle: onShuffle ?? () {},
                        onPrevious: onPrevious,
                        onPlay: onPlay,
                        onNext: onNext,
                        onRepeat: onRepeat ?? () {},
                      ),
                    ),
                  ),
                ),
              if (slack > 0.5) SizedBox(height: slack),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMini(double w) {
    return SizedBox(
      height: 64,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
        child: Row(
          children: [
            _artBox(44, radius: 6),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  EditableLabel(
                    'practice_player.YtmCollapsingHero',
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFFF5F5F7),
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.15,
                    ),
                  ),
                  const SizedBox(height: 2),
                  EditableLabel(
                    'practice_player.YtmCollapsingHero',
                    subtitle,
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
            IconButton(
              onPressed: onPlay,
              icon: Icon(
                playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                color: const Color(0xFFF5F5F7),
                size: 28,
              ),
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
      ),
    );
  }
}

class _QueueStickyHeadDelegate extends SliverPersistentHeaderDelegate {
  _QueueStickyHeadDelegate({
    required this.mixLabel,
    required this.saved,
    required this.filter,
    required this.onSave,
    required this.onFilter,
  });

  final String mixLabel;
  final bool saved;
  final _QueueFilter filter;
  final VoidCallback onSave;
  final ValueChanged<_QueueFilter> onFilter;

  @override
  double get minExtent => 108;
  @override
  double get maxExtent => 108;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Material(
      color: const Color(0xF0101014),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 14, 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const EditableLabel(
                        'practice_player.QueueStickyHeadDelegate',
                        'Playing from',
                        style: TextStyle(
                          color: Color(0xFF9A9AA0),
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        mixLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFFF5F5F7),
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Material(
                  color: saved
                      ? const Color(0x33E8D5A3)
                      : const Color(0x33FFFFFF),
                  borderRadius: BorderRadius.circular(99),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(99),
                    onTap: onSave,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            saved
                                ? Icons.playlist_add_check_rounded
                                : Icons.playlist_add_rounded,
                            color: const Color(0xFFF5F5F7),
                            size: 18,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            saved ? 'Saved' : '+ Save',
                            style: const TextStyle(
                              color: Color(0xFFF5F5F7),
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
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
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 6),
              children: [
                for (final entry in const [
                  (_QueueFilter.all, 'All'),
                  (_QueueFilter.familiar, 'Familiar'),
                  (_QueueFilter.popular, 'Popular'),
                  (_QueueFilter.discover, 'Discover'),
                  (_QueueFilter.deepCuts, 'Deep cuts'),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _QueueFilterPill(
                      label: entry.$2,
                      selected: filter == entry.$1,
                      onTap: () => onFilter(entry.$1),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _QueueStickyHeadDelegate oldDelegate) =>
      oldDelegate.mixLabel != mixLabel ||
      oldDelegate.saved != saved ||
      oldDelegate.filter != filter;
}

class _StoreGlassVideoBox extends StatelessWidget {
  const _StoreGlassVideoBox({required this.onTap, this.size = 84});
  final VoidCallback onTap;
  final double size;

  static const _asset = 'assets/store/nowssb-bag-headphones.webp';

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
    required this.onInfo,
    required this.onLevel,
    required this.onStore,
    required this.onSyllable,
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
  final VoidCallback onInfo;
  final VoidCallback onLevel;
  final VoidCallback onStore;
  final ValueChanged<WordPart> onSyllable;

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
                              const AppThinkingLoader(size: 132, state: OrbState.composing),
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
                        builder: (_, __) => _StageGlassChip(onSettings: onSettings, onInfo: onInfo, onMusic: onMusic),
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
                  onSyllable: onSyllable,
                  embedded: true,
                  karaoke: karaoke,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// "Stage 2 of 3", in words, under the word's name in the Player. Black and
/// white glass like the rest; tap opens the stage list.
class PlayerStageTag extends StatelessWidget {
  const PlayerStageTag({super.key, required this.number, required this.total, this.onTap});
  final int number;
  final int total;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: GestureDetector(
        key: const ValueKey('player-stage-tag'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              padding: const EdgeInsets.fromLTRB(10, 5, 12, 5),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                color: const Color(0x14FFFFFF),
                border: Border.all(color: const Color(0x2EFFFFFF)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const NwsbIcon(NwsbMarks.stages, size: 13, color: Color(0xFFF4F4F5)),
                  const SizedBox(width: 6),
                  Text(
                    stageLabel(number, total),
                    key: const ValueKey('player-stage-label'),
                    style: const TextStyle(
                      color: Color(0xFFF4F4F5),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.1,
                      height: 1.1,
                    ),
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
          padding: EdgeInsets.fromLTRB(8, all.isEmpty ? 6 : 4, all.isEmpty ? 12 : 5, all.isEmpty ? 6 : 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const NwsbIcon(NwsbMarks.stages, size: 14, color: Color(0xFFE8D5A3)),
              const SizedBox(width: 6),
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
  const _StageGlassChip({required this.onSettings, required this.onInfo, this.onMusic});
  final VoidCallback onSettings;
  final VoidCallback onInfo;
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
                  child: const Icon(Icons.music_note_rounded, size: 18, color: Colors.black),
                ),
              ),
            ),
          _StageGlassBtn(
            icon: Icons.settings_rounded,
            label: 'Settings',
            onTap: onSettings,
          ),
          _StageGlassBtn(
            icon: Icons.help_outline_rounded,
            label: 'Word info',
            onTap: onInfo,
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
        child: Icon(icon, color: const Color(0xFFF4F4F5), size: 16),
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
            icon: Icon(
              Icons.shuffle_rounded,
              color: shuffle ? Colors.white : const Color(0xFFCFCFD2),
              size: 22,
            ),
          ),
          IconButton(
            onPressed: onPrevious,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            icon: const Icon(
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
              child: Icon(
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
            icon: const Icon(
              Icons.skip_next_rounded,
              color: Color(0xFFF5F5F7),
              size: 32,
            ),
          ),
          IconButton(
            onPressed: onRepeat,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
            icon: Icon(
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
      'https://media.nowssb.com/migrated-images/19432211f0f348fc_file_0000000016bc71fab1ae5a054ac772af_gwttc6.png';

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
                    child: Icon(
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
        child: Icon(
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
          child: Icon(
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
    icon: Icon(icon),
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
    this.onSyllable,
    this.embedded = false,
    this.karaoke,
  });
  final Word word;
  final Color accent;
  final bool playing;
  final bool liked;
  final VoidCallback onReplay;
  final VoidCallback onNotes;
  final VoidCallback onLike;
  final ValueChanged<WordPart>? onSyllable;
  final bool embedded;
  final Widget? karaoke;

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
      child: Icon(icon, color: color ?? Colors.white, size: 20),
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
      'https://media.nowssb.com/migrated-images/19432211f0f348fc_file_0000000016bc71fab1ae5a054ac772af_gwttc6.png';
  static const _play =
      'https://media.nowssb.com/migrated-images/74d38b3c7b69b30b_e06d2880-7389-11f1-8c74-0593c060acc9_jy24tl.png';
  static const _pause =
      'https://media.nowssb.com/migrated-images/f073aa60452e1cb9_e0723190-7389-11f1-8c74-0593c060acc9_e0lcl6.png';
  static const _prev =
      'https://media.nowssb.com/migrated-images/2f091c1083cd0b65_ad77f630-7389-11f1-8c74-0593c060acc9_pe0zco.png';
  static const _next =
      'https://media.nowssb.com/migrated-images/71a2d8954b5e6209_c5576970-7389-11f1-8c74-0593c060acc9_c4epec.png';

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
            child: Icon(
              Icons.fast_rewind_rounded,
              color: Color(0xFFF5F5F7),
              size: 22,
            ),
          ),
        ),
        _ImageControl(
          asset: 'assets/player/lgp-prev.png',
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
                  ? 'assets/player/lgp-pause.png'
                  : 'assets/player/lgp-play.png',
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) =>
                  Image.network(playing ? _pause : _play, fit: BoxFit.contain),
              slot: 'practice_player.TransportTube',
            ),
          ),
        ),
        _ImageControl(
          asset: 'assets/player/lgp-next.png',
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
            child: Icon(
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

class _QueueFilterPill extends StatelessWidget {
  const _QueueFilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // Custom pill — Material 3 ChoiceChip ignored selectedColor/backgroundColor
    // under the app light theme and painted white-on-white for unselected chips.
    return Material(
      color: selected ? const Color(0xFFF5F5F7) : const Color(0x38FFFFFF),
      borderRadius: BorderRadius.circular(99),
      child: InkWell(
        borderRadius: BorderRadius.circular(99),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: EditableLabel(
            'practice_player.QueueFilterPill',
            label,
            style: TextStyle(
              color: selected
                  ? const Color(0xFF0A0A0C)
                  : const Color(0xFFF5F5F7),
              fontSize: 13,
              fontWeight: FontWeight.w600,
              height: 1.1,
            ),
          ),
        ),
      ),
    );
  }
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
        child: Icon(icon, color: Colors.white, size: size * .48),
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
      child: Icon(icon, color: Colors.white, size: 26),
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
        Icon(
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
                    errorBuilder: (_, __, ___) => Icon(
                      label == 'Play'
                          ? Icons.play_arrow_rounded
                          : Icons.circle_outlined,
                      color: Colors.white,
                      size: size * .68,
                    ),
                  )
                : Icon(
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

class _RadialOption extends StatelessWidget {
  const _RadialOption({
    required this.alignment,
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
    required this.onTap,
  });
  final Alignment alignment;
  final String label;
  final String value;
  final IconData icon;
  final Color accent;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Align(
    alignment: alignment,
    child: InkResponse(
      onTap: onTap,
      customBorder: const CircleBorder(),
      radius: 48,
      child: SizedBox(
        width: 86,
        height: 86,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0x241D3448),
            border: Border.all(color: accent.withOpacity(.62)),
            boxShadow: [
              BoxShadow(color: accent.withOpacity(.10), blurRadius: 16),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: accent, size: 20),
              const SizedBox(height: 4),
              EditableLabel(
                'practice_player.RadialOption',
                label,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 8,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1,
                ),
              ),
              Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _AuraSettingsPainter extends CustomPainter {
  const _AuraSettingsPainter({required this.accent});
  final Color accent;
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide * .34;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (var i = 0; i < 4; i++) {
      paint.color = accent.withOpacity(.12 - i * .02);
      canvas.drawCircle(center, radius + i * 27, paint);
    }
    paint.color = accent.withOpacity(.32);
    paint.strokeWidth = 2;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius + 82),
      -.8,
      1.35,
      false,
      paint,
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius + 82),
      2.4,
      1.05,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _AuraSettingsPainter oldDelegate) =>
      oldDelegate.accent != accent;
}

class _PlayerInfoSheet extends StatelessWidget {
  const _PlayerInfoSheet({required this.word, required this.accent});
  final Word word;
  final Color accent;
  @override
  Widget build(BuildContext context) {
    final r = const BorderRadius.vertical(top: Radius.circular(28));
    return SafeArea(
      top: false,
      child: ClipRRect(
        borderRadius: r,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 13, sigmaY: 13),
          child: Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * .78,
            ),
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 30),
            decoration: BoxDecoration(
              color: const Color(0xCC0B1321),
              borderRadius: r,
              border: Border.all(color: const Color(0x24FFFFFF)),
            ),
            child: ListView(
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white38,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        word.word,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Container(
                      width: 42,
                      height: 42,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.info_outline_rounded,
                        color: accent,
                        size: 20,
                      ),
                    ),
                  ],
                ),
                if (word.phonetic.isNotEmpty)
                  Text(
                    word.phonetic,
                    style: const TextStyle(color: Colors.white60),
                  ),
                const SizedBox(height: 20),
                if (word.origin.isNotEmpty)
                  _InfoFact(
                    label: 'ORIGIN',
                    value: word.origin,
                    accent: accent,
                  ),
                _InfoFact(
                  label: "WHAT'S HAPPENING",
                  value: word.benefit.isEmpty
                      ? 'Listen, then repeat at your own pace.'
                      : word.benefit,
                  accent: accent,
                ),
                if (word.description.isNotEmpty)
                  _InfoFact(
                    label: 'SCIENCE',
                    value: word.description,
                    accent: accent,
                  ),
                if (word.organ.isNotEmpty)
                  _InfoFact(
                    label: 'TARGET ORGAN',
                    value: word.organ,
                    accent: accent,
                  ),
                if (word.resonance.isNotEmpty)
                  _InfoFact(
                    label: 'RESONANCE POINT',
                    value: word.resonance,
                    accent: accent,
                  ),
                if (word.mouthPos.isNotEmpty)
                  _InfoFact(
                    label: 'MOUTH POSITION',
                    value: word.mouthPos,
                    accent: accent,
                  ),
                const SizedBox(height: 4),
                Material(
                  color: const Color(0x28000000),
                  borderRadius: BorderRadius.circular(18),
                  child: InkWell(
                    key: const ValueKey('player-how-it-works'),
                    borderRadius: BorderRadius.circular(18),
                    onTap: () {
                      final nav = Navigator.of(context, rootNavigator: true);
                      Navigator.of(context).pop();
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (nav.context.mounted) showHowItWorks(nav.context);
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: const Color(0x28FFFFFF)),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.help_outline_rounded, color: Colors.white, size: 18),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'How it works',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Text(
                            'Five steps',
                            style: TextStyle(
                              color: Color(0xB3FFFFFF),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                ColoredSplitPromoBanner(
                  spec: const SplitPromoSpec(
                    title: 'Shop the word\nthat heals.',
                    cta: 'Open Store',
                    leftColor: Color(0xFF3A2410),
                    rightColor: Color(0xFFC47B2B),
                    art: SplitPromoArts.pose06,
                  ),
                  margin: EdgeInsets.zero,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoFact extends StatelessWidget {
  const _InfoFact({
    required this.label,
    required this.value,
    required this.accent,
  });
  final String label;
  final String value;
  final Color accent;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: const Color(0x28000000),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0x28FFFFFF)),
      boxShadow: const [
        BoxShadow(
          color: Color(0x40000000),
          blurRadius: 18,
          offset: Offset(0, 8),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        EditableLabel(
          'practice_player.InfoFact',
          label,
          style: TextStyle(
            color: accent,
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            height: 1.35,
          ),
        ),
      ],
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
    image: 'assets/player/player-box-bloom.jpg',
    video: kPlayerBoxFilm,
    accent: Color(0xFF9BB8FF),
  ),
  _PlayerTheme(
    image: 'assets/player/player-box-peak.jpg',
    video: kPlayerBoxWaveFilm,
    accent: Color(0xFF7FE9DA),
  ),
  _PlayerTheme(
    image: 'assets/rails/gen-73.jpg',
    video: kPlayerBoxFilm,
    accent: Color(0xFFBD7BFF),
  ),
  _PlayerTheme(
    image: 'assets/rails/gen-74.jpg',
    video: kPlayerBoxWaveFilm,
    accent: Color(0xFFA6DCFF),
  ),
  _PlayerTheme(
    image: 'assets/rails/gen-75.jpg',
    video: kPlayerBoxFilm,
    accent: Color(0xFFB9A6FF),
  ),
  _PlayerTheme(
    image: 'assets/rails/gen-76.jpg',
    video: kPlayerBoxWaveFilm,
    accent: Color(0xFFA6C8FF),
  ),
  _PlayerTheme(
    image: 'assets/rails/gen-77.jpg',
    video: kPlayerBoxFilm,
    accent: Color(0xFFB9A6FF),
  ),
  _PlayerTheme(
    image: 'assets/rails/gen-78.jpg',
    video: kPlayerBoxWaveFilm,
    accent: Color(0xFFE8D5A3),
  ),
  _PlayerTheme(
    image: 'assets/rails/gen-79.jpg',
    video: kPlayerBoxFilm,
    accent: Color(0xFFF0D9A8),
  ),
  _PlayerTheme(
    image: 'assets/rails/gen-80.jpg',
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
  final poster = wordPosterFor(word.word);
  if (poster != null) return poster;
  final own = WordArt.instance.imageFor(word.word, word.img).trim();
  if (own.isNotEmpty && !kPlayerThemeImages.contains(own)) return own;
  return kNowssbPoster;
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
                          child: const Icon(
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
                      _noteBlock('BODY FOCUS', word.organ),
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
                          Icon(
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
                      padding: const EdgeInsets.fromLTRB(16, 2, 16, 4),
                      decoration: BoxDecoration(
                        color: const Color(0xE6222226),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: AksharaKaraoke(deva: deva, times: times, size: 22),
                    ),
                  ),
                ),
        ),
      );
}
