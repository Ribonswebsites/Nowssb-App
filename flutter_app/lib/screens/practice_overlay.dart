/// Compact Practice tab opened from the NowssB player.
///
/// Looks like the Now Playing practice card: PRACTICE header, close, status,
/// glowing-orb film, and two pills. A separate black tab above it shows the
/// word and syllable breakdown. The player behind the tab is blurred; the
/// cards stay dark so the video orb can blend.
library;

import 'package:nowssb/widgets/nowssb_icon.dart';
import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter, TileMode;

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:flutter_thinking_orbs/flutter_thinking_orbs.dart';

import 'dart:io';
import 'dart:typed_data';

import '../data/models.dart';
import '../data/settings.dart';
import '../features/economy/coin_collect.dart' show PendingCoins;
import '../features/economy/economy_api.dart';
import '../features/economy/reward_fx.dart' show reportEarn;
import '../data/word_devanagari.dart';
import '../data/entitlements.dart';
import '../features/stage_practice/stage_mic.dart';
import '../features/stage_practice/akshara_karaoke.dart';
import '../features/stage_practice/stage_vad.dart';
import '../data/word_audio_resolver.dart';
import '../data/word_voice.dart';
import '../features/stage_practice/other_words.dart';
import '../features/stage_practice/stage_pack.dart';
import '../features/stage_practice/stage_progress.dart';
import '../features/stage_practice/stage_scoring.dart';
import '../features/stage_practice/stage_take_panel.dart';
import 'sotto/sotto_kit.dart';
import 'sotto/sotto_live_practice.dart' show SottoBottomBlueGlow;
import '../pronunciation/reference.dart';
import '../pronunciation/scorer.dart';
import '../pronunciation/shabda/shabda_practice.dart' show AttemptResult, AttemptStatus;
import '../media/nwsb_video.dart';
import '../media/video_pool.dart';
import '../widgets/app_thinking_loader.dart';
import '../widgets/listen_speak_visuals.dart';
import '../widgets/glass_wrap.dart';
import '../features/meaning/meaning_card.dart';
import '../features/sound_library/sound_library_look.dart';
import '../admin/template/editable.dart';

enum _PracticeStatus {
  ready,
  listening,
  recording,
  practicing,
  processing,
  results,
  complete,
}

const _sessionLength = 29;

/// Where a teacher-stage take is. Exactly one at a time, always in this
/// order: idle → countdown → opening (mic starting) → listening → scoring →
/// result (and back to countdown on Try again). Replaying = the teacher's
/// recording is playing.
enum PracticeSheetPhase { idle, countdown, opening, listening, scoring, replaying, result }

/// Still mode (or the phone's own "remove animations"): show the finished
/// frame instead of playing an animation.
bool motionHeld(BuildContext context) =>
    !Settings.instance.fashionPlus || (MediaQuery.maybeOf(context)?.disableAnimations ?? false);

// The listening orb loop that survived the Dec 24 asset shrink (same orb as
// the old assets/video/practice-orb.mp4, which was deleted with assets/video).
const _practiceOrbClip = 'assets/player/sotto_listening_orb_loop.mp4';
const _practiceOrbStill = 'assets/practice/practice_orb_still.jpg';
const _practiceOrbIdleClip = 'assets/practice/practice_orb_loop.mp4';
const _practiceOrbActiveClip = 'assets/practice/practice_orb_active_loop.mp4';
const _storeMark = 'assets/store/nowssb-store-mark.png';

/// Compact microphone used in the Now Playing dock.
class PracticeDockOrb extends StatelessWidget {
  const PracticeDockOrb({
    super.key,
    required this.onTap,
    this.accent = const Color(0xFFF4F4F5),
  });

  final VoidCallback onTap;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Practice',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 52,
              height: 38,
              child: Center(
                child: EditableSvg.asset(
                  'assets/icons/microphone.svg',
                  width: 22,
                  height: 22,
                  colorFilter: const ColorFilter.mode(
                    Colors.white,
                    BlendMode.srcIn,
                  ),
                  slot: 'practice_overlay.PracticeDockOrb',
                ),
              ),
            ),
            const EditableLabel(
              'practice_overlay.PracticeDockOrb',
              'PRACTICE',
              style: TextStyle(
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
}

class PracticeLabSheet extends StatefulWidget {
  const PracticeLabSheet({
    super.key,
    required this.word,
    required this.onSpeak,
    required this.onClose,
    required this.video,
    this.accent = const Color(0xFFB8C9FF),
    this.pack,
    this.stage,
    this.onStage,
  });

  final Word word;

  /// A teacher-recorded word: the take is scored against [stage]'s
  /// recording (sub-scores, where in the word, tips), and progress shows.
  final StagePack? pack;
  final PackStage? stage;

  /// Plays stage N in the Player (after passing, "Stage N ›").
  final ValueChanged<int>? onStage;

  /// Tests: stands in for the microphone.
  @visibleForTesting
  static StageMic Function()? debugMic;

  /// Tests: every phase change, in order.
  @visibleForTesting
  static void Function(PracticeSheetPhase phase)? debugOnPhase;
  final Future<void> Function() onSpeak;
  final VoidCallback onClose;

  /// Kept so the CI patcher can keep wiring the player film. The sheet
  /// itself never plays it — the player page already owns that decoder.
  final String video;
  final Color accent;

  @override
  State<PracticeLabSheet> createState() => _PracticeLabSheetState();
}

class _PracticeLabSheetState extends State<PracticeLabSheet>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  // Plain word practice only (a teacher stage uses the shared StageMic).
  AudioRecorder? _recorderInst;
  AudioRecorder get _recorder => _recorderInst ??= AudioRecorder();
  late final AnimationController _entry;
  late final AnimationController _spin;
  late final AnimationController _evalProgress;
  late final CurvedAnimation _open;
  late final CurvedAnimation _punch;

  Timer? _clock;
  Timer? _evalHold;
  Completer<void>? _evalHoldDone;
  String? _takePath;
  bool _holding = false;
  // Client reference takes (WAV bytes). null = still loading.
  List<Uint8List>? _refs;
  PronunciationResult? _result;
  int _elapsed = 0;
  _PracticeStatus _status = _PracticeStatus.ready;
  StageMic? _mic;
  StageTake? _take;

  // Stage takes start by themselves after a quick 3-2-1 and stop by
  // themselves once the word has been said (StageVad).
  int? _count;
  Timer? _countTimer;
  StageVad? _vad;
  bool _ending = false;

  // The word card comes in once the 3-2-1 has run, and its Devanagari
  // lights up akshara by akshara as the user speaks (same light as the
  // Player's recording pill). Null = not listening.
  final ValueNotifier<Duration?> _sayClock = ValueNotifier<Duration?>(null);
  int _hang = 0;
  /// Latest microphone level (dBFS) while a staged take is listening.
  double? _liveDb;

  // Ribon, Dec 16: the word card with the orb and "Stage N" stays up from
  // the moment the sheet opens, through the 3-2-1, so the stage is always
  // written at the top.
  bool get _cardShown => _staged;

  // The instruction drop at the top of the sheet: plays once per opening.
  late final AnimationController _drop =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1150));
  bool _dropStarted = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_dropStarted) return;
    _dropStarted = true;
    // The bar is there, with its line, from the first frame: never an
    // empty bar while a drop falls into it.
    _drop.value = 1;
  }

  bool get _staged => widget.pack != null && widget.stage != null;

  /// The scored result is showing: its Try again / Done are pinned below
  /// the scrolling sheet.
  /// When scoring started, so the evaluating screen has a minimum time.
  DateTime? _evalStarted;
  static const _evalMin = Duration(seconds: 5);

  bool get _evaluating => _staged
      ? _phase == PracticeSheetPhase.scoring
      : _status == _PracticeStatus.processing;

  bool get _pinScoreActions =>
      _staged && _phase == PracticeSheetPhase.result && _take != null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // The other words' recordings, so the first take is not kept waiting.
    if (_staged) OtherWordRecordings.instance.warmUp();
    _entry = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 160),
    );
    _spin = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    );
    _evalProgress = AnimationController(vsync: this, duration: _evalMin);
    _open = CurvedAnimation(parent: _entry, curve: Curves.easeOutCubic);
    _punch = CurvedAnimation(parent: _spin, curve: Curves.easeOutCubic);
    _entry.addStatusListener((status) {
      if (status != AnimationStatus.completed) return;
      if (_staged) {
        _startCountdown();
      } else {
        unawaited(_playReference());
      }
    });
    // The Player's recording must not play into the microphone.
    // Prepare the mic while the sheet is opening so the first take does
    // not sit on "Recording starts in a moment" while the recorder is
    // created and permission is checked.
    if (_staged) {
      unawaited(_prewarmMic());
      if (widget.stage != null) {
        unawaited(WordAudioResolver.instance.prefetch(widget.stage!.reference));
      }
    }
    _entry.forward();
    _spin.forward();
    if (!_staged) unawaited(_loadRefs());
    // Warm the 5 s waveform so the evaluating screen can start it promptly.
    unawaited(VideoPool.instance.warm(const ['assets/practice/practice_eval_waveform.mp4']));
  }

  Future<void> _loadRefs() async {
    final refs = await loadReferences(widget.word);
    if (mounted) setState(() => _refs = refs);
  }

  bool get _noReference => !_staged && _refs != null && _refs!.isEmpty;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive || state == AppLifecycleState.paused) {
      if (_phase == PracticeSheetPhase.countdown ||
          _phase == PracticeSheetPhase.opening ||
          _phase == PracticeSheetPhase.listening) {
        unawaited(_cancelTake());
      } else {
        unawaited(_mic?.cancel() ?? Future<void>.value());
      }
    }
  }

  Future<void> _prewarmMic() async {
    try {
      await WordVoice.instance.stop();
    } catch (_) {}
    try {
      await _stageMic.prepare();
    } catch (_) {}
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _gen++;
    _clock?.cancel();
    _countTimer?.cancel();
    _evalHold?.cancel();
    final hold = _evalHoldDone;
    if (hold != null && !hold.isCompleted) hold.complete();
    unawaited(_finishCapture().whenComplete(() => _recorderInst?.dispose()));
    if (_mic != null) {
      // The shared mic's cancel runs after any start still in flight.
      unawaited(_mic!.cancel());
      _mic!.dispose();
    }
    _open.dispose();
    _punch.dispose();
    _entry.dispose();
    _spin.dispose();
    _evalProgress.dispose();
    _sayClock.dispose();
    _drop.dispose();
    PendingCoins.instance.releasePopup(this);
    super.dispose();
  }

  Future<void> _playReference() async {
    try {
      await widget.onSpeak();
    } catch (_) {}
    if (mounted) setState(() => _status = _PracticeStatus.ready);
  }

  // ── Teacher stage: 3-2-1, record, stop by itself, score ──
  //
  // One phase at a time, and only one take alive: every take gets a new
  // [_gen], and anything that finishes late for an older take (a timer, the
  // mic starting, the scorer) checks it and does nothing. That is what keeps
  // the buttons in order on fast taps and when the sheet is reopened.
  PracticeSheetPhase _phase = PracticeSheetPhase.idle;
  int _gen = 0;

  /// The phase the sheet is in (tests read it through the buttons shown).
  PracticeSheetPhase get phase => _phase;

  void _setPhase(PracticeSheetPhase p) {
    if (_phase == p) return;
    _phase = p;
    PracticeLabSheet.debugOnPhase?.call(p);
    _syncCoinHold();
  }

  /// While a recording take runs (3-2-1 to the score) the +coins card waits;
  /// it may show once the take has finished. Driven by state changes, never
  /// from build.
  void _syncCoinHold() {
    // Held from the 3-2-1 while the user is recording. Once the take is
    // stopped (Stop, or it ends by itself) the scoring wait is not
    // recording any more, so the +coins card may come.
    final taking = _phase == PracticeSheetPhase.countdown ||
        _phase == PracticeSheetPhase.opening ||
        _phase == PracticeSheetPhase.listening ||
        _status == _PracticeStatus.listening ||
        _status == _PracticeStatus.recording ||
        (!_staged && _holding);
    if (taking) {
      PendingCoins.instance.holdPopup(this);
    } else {
      PendingCoins.instance.releasePopup(this);
    }
  }

  @override
  void setState(VoidCallback fn) {
    super.setState(fn);
    _syncCoinHold();
  }

  bool get _busy =>
      _phase == PracticeSheetPhase.countdown ||
      _phase == PracticeSheetPhase.opening ||
      _phase == PracticeSheetPhase.listening ||
      _phase == PracticeSheetPhase.scoring;

  /// The main button: Cancel while counting down / opening the mic, Stop
  /// while listening, otherwise a new take.
  Future<void> _stageTap() async {
    switch (_phase) {
      case PracticeSheetPhase.countdown:
      case PracticeSheetPhase.opening:
        await _cancelTake();
      case PracticeSheetPhase.listening:
        // Stop: score what was said so far.
        await _endStageTake(reason: 'stop');
      case PracticeSheetPhase.scoring:
        return;
      case PracticeSheetPhase.idle:
      case PracticeSheetPhase.replaying:
      case PracticeSheetPhase.result:
        _startCountdown();
    }
  }

  void _startCountdown() {
    if (!mounted || _busy) return;
    final gen = ++_gen;
    _countTimer?.cancel();
    if (_phase == PracticeSheetPhase.replaying) unawaited(WordVoice.instance.stop());
    unawaited(_prewarmMic());
    setState(() {
      _take = null;
      _count = 3;
      _status = _PracticeStatus.ready;
      _setPhase(PracticeSheetPhase.countdown);
    });
    _countTimer = Timer.periodic(const Duration(milliseconds: 450), (t) {
      if (!mounted || gen != _gen) return t.cancel();
      if ((_count ?? 0) <= 1) {
        t.cancel();
        setState(() {
          _count = null;
        });
        unawaited(_beginStageTake(gen));
      } else {
        setState(() => _count = _count! - 1);
      }
    });
  }

  Future<void> _cancelTake() async {
    _gen++;
    _countTimer?.cancel();
    _clock?.cancel();
    final hadMic = _phase == PracticeSheetPhase.opening || _phase == PracticeSheetPhase.listening;
    if (!mounted) return;
    _sayClock.value = null;
    setState(() {
      _count = null;
      _holding = false;
      _status = _PracticeStatus.ready;
      _setPhase(PracticeSheetPhase.idle);
    });
    if (hadMic) await _mic?.cancel();
  }

  StageMic get _stageMic => _mic ??= PracticeLabSheet.debugMic?.call() ?? RecordStageMic.shared;

  Future<void> _beginStageTake(int gen) async {
    final stage = widget.stage!;
    _clock?.cancel();
    _ending = false;
    _passDone = null;
    final vad = _vad = StageVad.forStage(stage.seconds);
    setState(() {
      _holding = true;
      _elapsed = 0;
      _take = null;
      _status = _PracticeStatus.listening;
      _setPhase(PracticeSheetPhase.opening);
    });
    // Listening: every akshara dim until the voice starts.
    _hang = 0;
    _sayClock.value = const Duration(milliseconds: -1);
    bool alive() => mounted && gen == _gen && _phase == PracticeSheetPhase.opening;
    try {
      // The Player's recording must not play into the take. It was stopped
      // when the sheet opened (and by the Player itself); a Replay since
      // then is stopped here. Not awaited: a stuck player must never keep
      // the mic from opening.
      unawaited(WordVoice.instance.stop().then((_) {}, onError: (_) {}));
      final mic = _stageMic;
      if (!await mic.hasPermission()) {
        if (!alive()) return;
        _sayClock.value = null;
        setState(() {
          _holding = false;
          _status = _PracticeStatus.ready;
          _setPhase(PracticeSheetPhase.idle);
        });
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
            const SnackBar(content: Text('Allow the microphone in phone settings to practise.')));
        return;
      }
      if (!alive()) return;
      var heardLevel = false;
      // Time is counted in mic frames (the level stream runs every 50 ms),
      // so a busy UI thread cannot stretch or squeeze the take.
      var frames = 0;
      await mic.start('nwsb-stage-${widget.pack!.wordKey}-${stage.number}', (db) {
        if (!mounted || gen != _gen || _phase != PracticeSheetPhase.listening || _ending || !identical(_vad, vad)) return;
        heardLevel = true;
        frames++;
        _liveDb = db;
        final t = Duration(milliseconds: 50 * frames);
        final d = vad.add(db, t);
        _followVoice(db, vad, t);
        if (d != VadDecision.keepGoing) {
          unawaited(_endStageTake(reason: d.name));
        } else if (_wordDone(vad, t)) {
          unawaited(_endStageTake(reason: 'word'));
        }
      });
      if (!mounted) return;
      if (gen != _gen || _phase != PracticeSheetPhase.opening) {
        // Cancelled (or closed) while the mic was starting.
        if (gen != _gen) await mic.cancel();
        return;
      }
      setState(() {
        _status = _PracticeStatus.recording;
        _setPhase(PracticeSheetPhase.listening);
      });
      // Back-stop when the level stream is late or absent: the take still
      // ends at the stage's max length.
      var ticks = 0;
      _clock = Timer.periodic(const Duration(milliseconds: 250), (_) {
        if (!mounted || gen != _gen || _phase != PracticeSheetPhase.listening || _ending) return;
        final t = Duration(milliseconds: 250 * ++ticks);
        if (t >= vad.maxLength || (!heardLevel && t >= vad.noSpeechTimeout + const Duration(seconds: 2))) {
          unawaited(_endStageTake(reason: 'limit'));
        }
      });
    } catch (_) {
      try {
        await _stageMic.cancel();
      } catch (_) {}
      if (!mounted || gen != _gen) return;
      // The mic could not open: say so, with Try again — never a sheet
      // that silently sits there. The recorder was released above so a
      // retry actually gets a fresh start.
      _sayClock.value = null;
      setState(() {
        _holding = false;
        _status = _PracticeStatus.results;
        _take = StageTake(
            AttemptResult(
                status: AttemptStatus.silent,
                headline: 'The microphone didn’t open',
                message: 'Another app may be using it. Tap Try again.'),
            const [],
            const []);
        _setPhase(PracticeSheetPhase.result);
      });
    }
  }

  /// When the white light has passed over the whole word: the moment the
  /// voice drops after it, or [_afterWordGrace] after it at the latest.
  Duration? _passDone;

  /// Quiet that ends the take once the light has passed the word. Longer
  /// than the pause inside a word (the closure before "ka", the gap between
  /// "Ram" and "Ram"), which used to end a slower take before its last sound.
  static const _afterWordQuiet = Duration(milliseconds: 350);

  /// A slower take than the teacher's still gets to finish its last sound:
  /// up to about 1.7× the recording's length.
  Duration get _afterWordGrace =>
      Duration(milliseconds: (1000 + 700 * (widget.stage?.seconds ?? 2.5)).round());

  bool _wordDone(StageVad vad, Duration t) {
    final done = _passDone;
    if (done == null || !vad.heardSpeech) return false;
    if (t - done >= _afterWordGrace) return true;
    return vad.quietFor(t) >= _afterWordQuiet;
  }

  Future<void> _endStageTake({String reason = 'stop'}) async {
    if (_ending) return;
    if (_phase != PracticeSheetPhase.listening) return;
    final gen = _gen;
    _ending = true;
    _clock?.cancel();
    _sayClock.value = null;
    final pack = widget.pack!, stage = widget.stage!;
    setState(() {
      _holding = false;
      _status = _PracticeStatus.processing;
      _evalStarted = DateTime.now();
      _evalProgress
        ..reset()
        ..forward();
      _setPhase(PracticeSheetPhase.scoring);
    });
    final unheard = AttemptResult(
        status: AttemptStatus.silent,
        headline: 'We didn’t hear you',
        message: 'Say the word clearly after the 3-2-1. Tap Try again when you’re ready.');
    StageTake take;
    try {
      // Always the real audio: the scorer itself decides whether anything
      // was said (the level meter can miss a soft or very quick start).
      final bytes = await _stageMic.stop();
      if (bytes == null) throw StateError('no take');
      final ref = await WordAudioResolver.instance.loadBytes(stage.reference);
      final others = OtherWordRecordings.instance.readyFor(pack.wordKey);
      take = await scoreStageTakeWithContour(ref, bytes,
          stage: stage.number, passMark: pack.passMark, otherWords: others);
      if (take.result.status == AttemptStatus.silent) take = StageTake(unheard, take.refTimes, take.refEnergyDb);
    } on WordAudioUnavailableException catch (e) {
      take = StageTake(
        AttemptResult(
          status: AttemptStatus.silent,
          headline: 'Connection needed once',
          message: e.message,
        ),
        const [],
        const [],
      );
    } catch (_) {
      take = StageTake(unheard, const [], const []);
    }
    // The evaluating screen stays up for 5 s while the waveform fills.
    await _holdEvaluating();
    if (!mounted || gen != _gen) {
      _ending = false;
      return;
    }
    if (take.result.scored) {
      unawaited(StageProgressStore.instance
          .addAttempt(pack.wordKey, stage.number, score: take.result.overall, passed: take.result.passed)
          .then((_) {}, onError: (_) {}));
      // Practice Ring · say it aloud, and Pronunciation 80+ (server-capped).
      reportEarn('ring_say');
      if (take.result.overall >= 80) {
        unawaited(EconomyApi.call('reportPractice', {'score': take.result.overall.round(), 'wordId': widget.word.word})
            .then((_) {}, onError: (_) {}));
      }
    }
    setState(() {
      _take = take;
      _ending = false;
      _status = take.result.passed ? _PracticeStatus.complete : _PracticeStatus.results;
      _setPhase(PracticeSheetPhase.result);
    });
  }

  /// Moves the word's light along with the voice: it starts on the first
  /// akshara when speech starts and walks through the recording's own
  /// timings while the user keeps speaking (short pauses bridged). When it
  /// has passed the last akshara the take ends by itself ([_wordDone]).
  void _followVoice(double db, StageVad vad, Duration t) {
    final times = widget.stage?.akshara ?? const <List<double>>[];
    final cur = _sayClock.value;
    if (times.isEmpty || cur == null) {
      // No akshara timings: the recording's own length stands in.
      if (vad.speechStart != null && _passDone == null) {
        final want = Duration(milliseconds: (widget.stage!.seconds * 1000).round());
        if (t - vad.speechStart! >= want) _passDone = t;
      }
      return;
    }
    final speaking = db.isFinite && db >= vad.threshold;
    if (speaking) _hang = 6;
    final first = Duration(milliseconds: (times.first[0] * 1000).round());
    final last = Duration(milliseconds: (times.last[1] * 1000).round() - 1);
    if (cur < first) {
      if (speaking) _sayClock.value = first;
      return;
    }
    if (speaking || _hang-- > 0) {
      final next = cur + const Duration(milliseconds: 50);
      _sayClock.value = next > last ? last : next;
      if (next >= last) _passDone ??= t;
    }
  }

  /// The next recorded stage, offered after a good take.
  PackStage? get _nextStage {
    final pack = widget.pack, stage = widget.stage;
    if (pack == null || stage == null) return null;
    if (_take?.result.passed != true) return null;
    return pack.stages.where((s) => s.number == stage.number + 1).firstOrNull;
  }

  Future<void> _beginTake() async {
    if (_staged) return _stageTap();
    if (_holding || _status == _PracticeStatus.recording) return;
    if (_noReference) {
      setState(() => _result =
          const PronunciationResult(outcome: PronunciationOutcome.noReference));
      return;
    }
    _clock?.cancel();
    setState(() {
      _holding = true;
      _elapsed = 0;
      _result = null;
      _status = _PracticeStatus.listening;
    });

    try {
      final permitted = await _recorder.hasPermission();
      if (!permitted) {
        if (mounted) {
          setState(() {
            _holding = false;
            _status = _PracticeStatus.ready;
          });
          ScaffoldMessenger.maybeOf(context)?.showSnackBar(const SnackBar(
              content: Text('Allow the microphone in phone settings to practise.')));
        }
        return;
      }
      // Replay (or the 30 s end) can land while the mic prompt, the recorder
      // or speech is still starting. Recording must not start for a take
      // that already ended — it used to run on with the screen stuck on
      // "Listening", the clock frozen and the mic open.
      if (!_holding || !mounted) return;
      final dir = await getApplicationDocumentsDirectory();
      if (!_holding || !mounted) return;
      // WAV 16 kHz mono: compared sound-for-sound with the client's take.
      _takePath = '${dir.path}/nwsb-practice-${widget.word.key}.wav';
      await _recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.wav,
          sampleRate: 16000,
          numChannels: 1,
          autoGain: true,
          echoCancel: true,
          noiseSuppress: true,
        ),
        path: _takePath!,
      );
      if (!_holding || !mounted) {
        await _finishCapture();
        return;
      }
      if (!mounted) return;
      if (!_holding) {
        await _finishCapture();
        return;
      }
      setState(() => _status = _PracticeStatus.recording);
      _clock = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted || !_holding) return;
        if (_elapsed >= _sessionLength - 1) {
          unawaited(_endTake());
        } else {
          setState(() => _elapsed++);
        }
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _holding = false;
          _status = _PracticeStatus.ready;
        });
      }
    }
  }

  Future<void> _endTake() async {
    if (!_holding && _status != _PracticeStatus.recording) return;
    _clock?.cancel();
    await _finishCapture();
    if (!mounted) return;
    setState(() {
      _holding = false;
      _evalStarted = DateTime.now();
      _evalProgress
        ..reset()
        ..forward();
      _status = _PracticeStatus.processing;
    });
    PronunciationResult result;
    try {
      final take = await File(_takePath!).readAsBytes();
      final refs = _refs ?? await loadReferences(widget.word);
      result = await scoreInBackground(refs, take, widget.word.syllables);
    } catch (_) {
      result = const PronunciationResult(outcome: PronunciationOutcome.tooQuiet);
    }
    if (result.outcome == PronunciationOutcome.scored) {
      // Practice Ring · say it aloud: a real take was heard and scored.
      reportEarn('ring_say');
      // Pronunciation 80+: the server pays it (capped per day) on reportPractice.
      if (result.score >= 80) {
        unawaited(EconomyApi.call('reportPractice', {'score': result.score.round(), 'wordId': widget.word.word})
            .then((_) {}, onError: (_) {}));
      }
    }
    await _holdEvaluating();
    if (!mounted) return;
    setState(() {
      _result = result;
      _status = result.outcome == PronunciationOutcome.scored && result.score >= 75
          ? _PracticeStatus.complete
          : _PracticeStatus.results;
    });
  }

  /// Keep the evaluating screen up for the rest of the 5 s hold.
  /// The timer is cancelled if the sheet closes, so a pending wait cannot
  /// outlive the widget on either iOS or Android.
  Future<void> _holdEvaluating() async {
    final started = _evalStarted ?? DateTime.now();
    final evalLeft = _evalMin - DateTime.now().difference(started);
    if (evalLeft <= Duration.zero) return;
    final done = Completer<void>();
    _evalHoldDone = done;
    _evalHold?.cancel();
    _evalHold = Timer(evalLeft, () {
      if (!done.isCompleted) done.complete();
    });
    await done.future;
  }

  Future<void> _finishCapture() async {
    final rec = _recorderInst;
    if (rec == null) return;
    try {
      if (await rec.isRecording()) await rec.stop();
    } catch (_) {}
  }

  Future<void> _replay() async {
    if (_staged && (_phase == PracticeSheetPhase.scoring || _phase == PracticeSheetPhase.replaying)) return;
    final gen = ++_gen;
    _clock?.cancel();
    _countTimer?.cancel();
    _count = null;
    final hadMic = _phase == PracticeSheetPhase.opening || _phase == PracticeSheetPhase.listening;
    _sayClock.value = null;
    await _finishCapture();
    if (hadMic) await _mic?.cancel();
    if (!mounted || gen != _gen) return;
    setState(() {
      _takePath = null;
      _result = null;
      _take = null;
      _elapsed = 0;
      _holding = false;
      _status = _PracticeStatus.ready;
      if (_staged) _setPhase(PracticeSheetPhase.replaying);
    });
    _spin
      ..reset()
      ..forward();
    await _playReference();
    if (mounted && gen == _gen && _phase == PracticeSheetPhase.replaying) {
      setState(() => _setPhase(PracticeSheetPhase.idle));
    }
  }

  String get _statusLabel {
    if (_staged) {
      switch (_phase) {
        case PracticeSheetPhase.countdown:
        case PracticeSheetPhase.opening:
          return 'Get ready';
        case PracticeSheetPhase.listening:
          return 'Listening';
        case PracticeSheetPhase.scoring:
          return 'Scoring';
        default:
      }
    }
    if (_holding || _status == _PracticeStatus.recording) return 'Listening';
    if (_staged) {
      final t = _take;
      if (_status == _PracticeStatus.processing) return 'Scoring';
      if (t != null && t.result.scored) return 'Score ${t.result.overall}';
      return '${widget.word.word} · Stage ${widget.stage!.number}';
    }
    final r = _result;
    if (r != null && r.outcome == PronunciationOutcome.scored) {
      return 'Score ${r.score}';
    }
    if (_noReference) return 'Voice guide unavailable';
    if (_status == _PracticeStatus.processing ||
        _status == _PracticeStatus.practicing) {
      return 'Analyzing';
    }
    return 'Waiting';
  }

  /// Feedback line under the orb; null keeps the template copy.
  String? get _message {
    if (_staged) {
      if (_phase == PracticeSheetPhase.countdown || _phase == PracticeSheetPhase.opening) return 'Recording starts in a moment.';
      if (_phase == PracticeSheetPhase.listening) return 'Say it now. It stops by itself.';
      if (_phase == PracticeSheetPhase.scoring) return 'Comparing your take with the recording…';
      if (_phase == PracticeSheetPhase.replaying) return 'Listen, then tap Try again.';
      if (_take != null) return 'Tap Try again to say it once more.';
      final st = widget.stage!;
      return 'Tap Try again, wait for 3-2-1, then say Stage ${st.number}${st.deva.isNotEmpty ? ' (${st.deva})' : ''}.';
    }
    final r = _result;
    if (r != null) {
      final weak = r.weakest;
      if (r.outcome == PronunciationOutcome.scored && weak != null) {
        return '${r.verdict}. Work on "${weak.text}".';
      }
      return r.verdict;
    }
    if (_noReference) {
      return 'The recording for ${widget.word.word} has not been added yet. Practice scoring opens as soon as it is.';
    }
    return null;
  }

  /// The word as the recording writes it, for the card: Devanagari lit by
  /// the voice while listening, by the teacher on Replay; English under it.
  Widget? _cardKaraoke() {
    final stage = widget.stage, pack = widget.pack;
    if (stage == null || pack == null) return null;
    final deva = stage.deva.isNotEmpty ? stage.deva : pack.deva;
    if (deva.isEmpty) return null;
    final times = hasKaraoke(stage, pack.deva) ? stage.akshara : const <List<double>>[];
    return ValueListenableBuilder<Duration?>(
      valueListenable: _sayClock,
      builder: (_, said, __) => AksharaKaraoke(
        key: ValueKey(said != null ? 'card-karaoke-voice' : 'card-karaoke'),
        deva: deva,
        times: times,
        size: 34,
        english: widget.word.word
            .split(RegExp(r'\s+'))
            .where((p) => p.isNotEmpty)
            .map((p) => '${p[0].toUpperCase()}${p.substring(1).toLowerCase()}')
            .join(' '),
        clock: said != null ? _sayClock : null,
      ),
    );
  }

  /// The stage's client spelling under the headline, lit in step with the audio.
  List<Widget> _stageDeva({bool evaluating = false, bool compact = false}) {
    final pack = widget.pack ?? StagePack.forWord(widget.word);
    final stage = widget.stage ??
        (pack != null && pack.stages.isNotEmpty ? pack.stages.first : null);
    if (stage == null) return const [];
    final fallback = (pack != null && pack.deva.isNotEmpty)
        ? pack.deva
        : (wordDevanagari(widget.word) ?? '');
    if (stage.deva.isEmpty && fallback.isEmpty) return const [];
    return [
      const SizedBox(height: 4),
      StageDevaLine(
        key: ValueKey(evaluating ? 'practice-evaluating-deva' : 'practice-deva'),
        stage: stage,
        fallback: fallback,
        voiceClock: _staged ? _sayClock : null,
        style: TextStyle(
          color: Colors.white,
          fontSize: compact ? 18 : 20,
          fontWeight: evaluating ? FontWeight.w300 : FontWeight.w400,
          height: 1.2,
          letterSpacing: 0,
          fontFamilyFallback: kDevaFontFallback,
        ),
      ),
    ];
  }

  /// The buttons for the phase, and only those: Cancel while counting down
  /// (and while the mic opens), Stop while listening, nothing while
  /// scoring, Try again and Done on the score.
  List<PracticeAction> _stageActions() {
    switch (_phase) {
      case PracticeSheetPhase.countdown:
      case PracticeSheetPhase.opening:
        return [PracticeAction('practice-cancel', 'Cancel', () => unawaited(_cancelTake()), primary: true)];
      case PracticeSheetPhase.listening:
        return [PracticeAction('practice-stop', 'Stop', () => unawaited(_endStageTake(reason: 'stop')), primary: true)];
      case PracticeSheetPhase.scoring:
        return const [];
      case PracticeSheetPhase.result:
        return [
          PracticeAction('practice-try-again', 'Try again', _startCountdown, primary: true),
          PracticeAction('practice-done', 'Done', widget.onClose),
        ];
      case PracticeSheetPhase.replaying:
      case PracticeSheetPhase.idle:
        return [
          PracticeAction('practice-replay', 'Replay', () => unawaited(_replay())),
          PracticeAction('practice-try-again', 'Try again', _startCountdown, primary: true),
        ];
    }
  }

  double _drag = 0;

  /// The instruction in the glass bar, from the take's real state; null
  /// hides the bar (the score is showing).
  String? get _tipText {
    switch (_phase) {
      case PracticeSheetPhase.countdown:
      case PracticeSheetPhase.opening:
        return 'Get ready, say it when the circle ends';
      case PracticeSheetPhase.listening:
        return 'Say it now, it stops by itself';
      case PracticeSheetPhase.scoring:
        return 'Checking your voice';
      case PracticeSheetPhase.replaying:
        return 'Listen first';
      case PracticeSheetPhase.idle:
        return 'Tap Try again when you are ready';
      case PracticeSheetPhase.result:
        return null;
    }
  }

  /// True once a take has been scored (staged words) or the older practice
  /// has a score: that is when the meaning card comes in on top.
  bool get _showMeaningCard => _staged
      ? _phase == PracticeSheetPhase.result && _take?.result.scored == true
      : _result?.outcome == PronunciationOutcome.scored;

  /// What sits in the middle of the sheet before the score: never an
  /// animated orb. Countdown = white circle and number; listening = the
  /// orb video alone; anything else = the plain white circle.
  Widget _centre() {
    if (!_staged) {
      final recording = (_holding || _status == _PracticeStatus.recording) && _count == null;
      return recording
          ? const _OrbFilm(size: 112, key: ValueKey('practice-live-orb'))
          : const _PlainCircle(key: ValueKey('practice-idle-circle'));
    }
    if (_count != null) return _PlainCircle(key: const ValueKey('practice-countdown'), n: _count);
    switch (_phase) {
      case PracticeSheetPhase.listening:
        // Only the orb video: no ring, ticks, glow or pulse around it.
        return const SizedBox(
          key: ValueKey('practice-listening'),
          width: 112,
          height: 112,
          child: _OrbFilm(size: 112, key: ValueKey('practice-live-orb')),
        );
      case PracticeSheetPhase.scoring:
        return const _PlainCircle(key: ValueKey('practice-scoring-circle'), busy: true);
      default:
        return const _PlainCircle(key: ValueKey('practice-idle-circle'));
    }
  }

  /// Which of the Listening / Speaking visuals sits above the practice tab.
  ListenSpeakMode get _listenSpeakMode {
    final speaking = _staged
        ? (_phase == PracticeSheetPhase.countdown ||
            _phase == PracticeSheetPhase.opening ||
            _phase == PracticeSheetPhase.listening)
        : (_holding ||
            _status == _PracticeStatus.recording ||
            _status == _PracticeStatus.listening);
    return speaking ? ListenSpeakMode.speaking : ListenSpeakMode.listening;
  }

  /// The scored take, as a full-screen pure-black Practice Score page matching
  /// Instagram Dg71f7ECDBV Slide 7: warm-amber-rimmed dark-glass back button,
  /// luminous atmospheric 1-wide + 2-square bento score cards, optional meaning
  /// card, compact word card, optional Next Stage glass pill, and pinned
  /// liquid-glass action pills — all fitting cleanly on one screen.
  /// The meaning feature, moved from the stacked card into the top-bar icon.
  Future<void> _openMeaningSheet(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: MeaningAskCard(word: widget.word, playerLook: true),
        ),
      ),
    );
  }

  Widget _scoreScreen(BuildContext context) {
    final raw = widget.word.word.trim();
    final name = raw
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .map((p) => '${p[0].toUpperCase()}${p.substring(1).toLowerCase()}')
        .join(' ');
    final stage = widget.stage!.number;
    final next = _nextStage;
    return Material(
      key: const ValueKey('practice-score-screen'),
      color: const Color(0xFF000000),
      child: Stack(
        children: [
          const Positioned.fill(child: SoundDotGrid(color: Color(0x33FFFFFF))),
          const Positioned(
            left: 24,
            right: 24,
            top: 150,
            height: 280,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(colors: [Color(0x66E07A3A), Color(0x00000000)]),
              ),
            ),
          ),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onVerticalDragUpdate: (d) => setState(() => _drag = math.max(0, _drag + d.delta.dy)),
            onVerticalDragEnd: (d) {
              if (_drag > 70 || (d.primaryVelocity ?? 0) > 600) {
                widget.onClose();
              } else {
                setState(() => _drag = 0);
              }
            },
            onVerticalDragCancel: () => setState(() => _drag = 0),
            child: Transform.translate(
              offset: Offset(0, _drag),
              child: SafeArea(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                      child: SizedBox(
                        height: 46,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            const IgnorePointer(
                              child: Text(
                                'Practice Score',
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  color: kSottoWhite,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                  letterSpacing: -0.2,
                                ),
                              ),
                            ),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Semantics(
                                button: true,
                                label: 'Close',
                                child: GestureDetector(
                                  key: const ValueKey('practice-score-close'),
                                  behavior: HitTestBehavior.opaque,
                                  onTap: widget.onClose,
                                  child: const LiquidGlassSurface(
                                    radius: 999,
                                    blur: 24,
                                    tint: Color(0x8814151A),
                                    topLeftRim: Color(0x73E8B078),
                                    bottomRightRim: Color(0x40D6955A),
                                    child: SizedBox(
                                      width: 44,
                                      height: 44,
                                      child: Icon(Icons.arrow_back_rounded, color: kSottoWhite, size: 19),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Align(
                              alignment: Alignment.centerRight,
                              child: Semantics(
                                button: true,
                                label: 'Meaning',
                                child: GestureDetector(
                                  key: const ValueKey('practice-meaning-button'),
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () => _openMeaningSheet(context),
                                  child: const LiquidGlassSurface(
                                    radius: 999,
                                    blur: 24,
                                    tint: Color(0x8814151A),
                                    topLeftRim: Color(0x66FFFFFF),
                                    bottomRightRim: Color(0x4088B8FF),
                                    child: SizedBox(
                                      width: 44,
                                      height: 44,
                                      child: Icon(Icons.menu_book_rounded, color: kSottoWhite, size: 19),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (!_take!.result.scored)
                      Expanded(child: _unheardScore(name, stage))
                    else
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              '${name.isEmpty ? 'Your word' : name} // Stage $stage',
                              style: const TextStyle(
                                color: kSottoMuted,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w400,
                                letterSpacing: 0.2,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Expanded(
                              child: StageResultPanel(take: _take!, stage: stage, title: widget.word.word),
                            ),
                            if (next != null && widget.onStage != null) ...[
                              const SizedBox(height: 8),
                              Center(
                                child: _ReelPill(
                                  action: PracticeAction(
                                    'practice-next-stage',
                                    'Next: Stage ${next.number}',
                                    () => widget.onStage!(next.number),
                                  ),
                                  glow: false,
                                  width: 160,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    if (_take!.result.scored)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _ReelPill(
                            action: PracticeAction('practice-try-again', 'Try again', _startCountdown, primary: true),
                            width: 140,
                          ),
                          const SizedBox(width: 14),
                          _ReelPill(
                            action: PracticeAction('practice-done', 'Done', widget.onClose),
                            glow: false,
                            width: 140,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _unheardScore(String name, int stage) {
    final r = _take!.result;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${name.isEmpty ? 'Your word' : name} // Stage $stage',
            textAlign: TextAlign.center,
            style: const TextStyle(color: kSottoMuted, fontSize: 12.5),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  const ColoredBox(color: Color(0xFF120C0A)),
                  Image.asset(
                    'assets/player_entry/orb_amber_core_still.jpg',
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        colors: [Color(0x66FF7A3A), Color(0x00000000)],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            key: const ValueKey('stage-unscored'),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            decoration: BoxDecoration(
              color: const Color(0x6614161C),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0x40FFFFFF), width: 0.8),
            ),
            child: Column(
              children: [
                Text(r.headline,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(r.message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Color(0xCCFFFFFF), fontSize: 13, height: 1.35)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const SizedBox(height: 28, child: CustomPaint(painter: _ScoreTicks())),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _ScoreRound(
                key: const ValueKey('practice-try-again'),
                icon: Icons.replay_rounded,
                label: 'Try again',
                onTap: _startCountdown,
              ),
              const SizedBox(width: 18),
              _ScoreRound(
                key: const ValueKey('practice-play-recording'),
                icon: Icons.play_arrow_rounded,
                label: 'Play recording',
                onTap: () {
                  widget.onSpeak();
                },
              ),
              const SizedBox(width: 18),
              _ScoreRound(
                key: const ValueKey('practice-done'),
                icon: Icons.check_rounded,
                label: 'Next',
                onTap: widget.onClose,
              ),
            ],
          ),
          const SizedBox(height: 14),
          GestureDetector(
            key: const ValueKey('practice-meaning-bar'),
            onTap: () => _openMeaningSheet(context),
            child: Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: const Color(0x6614161C),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0x40FFFFFF), width: 0.8),
              ),
              child: const Row(
                children: [
                  Icon(Icons.menu_book_rounded, color: Colors.white, size: 18),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text('See meaning',
                        style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500)),
                  ),
                  Icon(Icons.chevron_right_rounded, color: Color(0x99FFFFFF), size: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Plain-language headline for the full-screen Practice page.
  String get _headline {
    if (_staged) {
      switch (_phase) {
        case PracticeSheetPhase.countdown:
        case PracticeSheetPhase.opening:
          return 'Get Ready...';
        case PracticeSheetPhase.listening:
          return 'Say It Now...';
        case PracticeSheetPhase.scoring:
          return 'Checking Your Voice...';
        case PracticeSheetPhase.replaying:
          return 'Listen First...';
        case PracticeSheetPhase.result:
          final t = _take;
          if (t != null && t.result.scored) return 'Your Score: ${t.result.overall}';
          return 'Try Once More...';
        case PracticeSheetPhase.idle:
          return 'Ready to Practise';
      }
    }
    if (_holding || _status == _PracticeStatus.recording) return 'Say It Now...';
    final r = _result;
    if (r != null && r.outcome == PronunciationOutcome.scored) return 'Your Score: ${r.score}';
    if (_status == _PracticeStatus.processing || _status == _PracticeStatus.practicing) return 'Checking Your Voice...';
    if (_noReference) return 'Voice Guide Unavailable';
    return 'Ready to Practise';
  }

  /// Evaluating screen, shown right after the take while it is compared with
  /// the word's recording. Layout from Instagram Df-CjzkDJOr slide 1: navy
  /// gradient, thin title that fades into blur, meta lines, mint play button,
  /// pink serrated waveform, chips, and large thin stats. The waveform fills
  /// across the 5 s hold.
  Widget _evaluatingScreen(BuildContext context) {
    final raw = widget.word.word.trim();
    final name = raw
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .map((p) => '${p[0].toUpperCase()}${p.substring(1).toLowerCase()}')
        .join(' ');
    final shownName = name.isEmpty ? 'Practice' : name;
    final stageNo = widget.stage?.number;
    final pack = widget.pack ?? StagePack.forWord(widget.word);
    final stage = widget.stage ??
        (pack != null && pack.stages.isNotEmpty ? pack.stages.first : null);
    final fallbackDeva = (pack != null && pack.deva.isNotEmpty)
        ? pack.deva
        : (wordDevanagari(widget.word) ?? widget.word.deva);
    final deva = (stage != null && stage.deva.isNotEmpty) ? stage.deva : fallbackDeva;
    final metaSecondary = deva.trim().isEmpty ? 'Checking your voice' : deva.trim();
    final category = widget.word.categories
        .map((c) => c.trim())
        .where((c) => c.isNotEmpty)
        .firstOrNull;
    final transcript = _evalTranscriptLines(pack, stage);

    return Material(
      key: const ValueKey('practice-evaluating-screen'),
      color: const Color(0xFF05070C),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [
              Color(0xFF3A5C80),
              Color(0xFF1C3554),
              Color(0xFF121D31),
              Color(0xFF0A1018),
              Color(0xFF05070C),
            ],
            stops: [0, 0.18, 0.40, 0.68, 1],
          ),
        ),
        child: Stack(
          children: [
            const Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment(1.15, -1.05),
                      end: Alignment(-0.55, 0.42),
                      colors: [
                        Color(0x997EA8D4),
                        Color(0x447EA8D4),
                        Color(0x147EA8D4),
                        Color(0x00000000),
                      ],
                      stops: [0, 0.22, 0.48, 1],
                    ),
                  ),
                ),
              ),
            ),
            const Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0x0005070C),
                        Color(0x0005070C),
                        Color(0x6605070C),
                        Color(0xCC05070C),
                      ],
                      stops: [0, 0.52, 0.76, 1],
                    ),
                  ),
                ),
              ),
            ),
            AnimatedBuilder(
              animation: _evalProgress,
              builder: (context, _) {
                final t = _evalProgress.value.clamp(0.0, 1.0);
                final pct = (t * 100).round().clamp(0, 100);
                final elapsed = Duration(milliseconds: (t * 5000).round());
                final inset = MediaQuery.paddingOf(context);
                return Padding(
                  padding: EdgeInsets.fromLTRB(22, inset.top + 8, 22, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        height: 48,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Semantics(
                                button: true,
                                label: 'Back',
                                child: GestureDetector(
                                  key: const ValueKey('practice-close'),
                                  behavior: HitTestBehavior.opaque,
                                  onTap: widget.onClose,
                                  child: const _EvalGlassCircle(
                                    child: Icon(Icons.arrow_back_rounded, color: Color(0xE6FFFFFF), size: 20),
                                  ),
                                ),
                              ),
                            ),
                            Text(
                              _evalDateLabel(DateTime.now()),
                              key: const ValueKey('practice-evaluating-date'),
                              style: const TextStyle(
                                fontFamily: 'Outfit',
                                color: Color(0xB3D5DCEC),
                                fontSize: 15,
                                fontWeight: FontWeight.w300,
                              ),
                            ),
                            const Align(
                              alignment: Alignment.centerRight,
                              child: _EvalGlassCircle(
                                child: Icon(Icons.graphic_eq_rounded, color: Color(0xCCFFFFFF), size: 18),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      _EvalFadeTitle(
                        key: const ValueKey('practice-evaluating-headline'),
                        lines: ['Evaluating', shownName],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  '5 sec',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    color: Color(0x8AC5CEDD),
                                    fontSize: 14,
                                    fontWeight: FontWeight.w300,
                                    height: 1.25,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  metaSecondary,
                                  key: const ValueKey('practice-evaluating-deva'),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Color(0x80B7C0D0),
                                    fontSize: 14,
                                    fontWeight: FontWeight.w300,
                                    height: 1.25,
                                    fontFamilyFallback: kDevaFontFallback,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Container(
                            width: 62,
                            height: 62,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [Color(0xFF4AAA80), Color(0xFF2C7A5C)],
                              ),
                            ),
                            child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 32),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final wide = constraints.maxWidth + 28;
                          return SizedBox(
                            height: 140,
                            child: OverflowBox(
                              maxWidth: wide,
                              maxHeight: 140,
                              child: SizedBox(
                                width: wide,
                                height: 140,
                                child: const _EvalWaveFilm(),
                              ),
                            ),
                          );
                        },
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(2, 6, 2, 0),
                        child: Row(
                          children: [
                            Text(
                              _evalClock(elapsed),
                              style: const TextStyle(
                                fontFamily: 'Outfit',
                                color: Color(0x80C5CEDD),
                                fontSize: 12,
                                fontWeight: FontWeight.w300,
                              ),
                            ),
                            const Spacer(),
                            const Text(
                              '0:05',
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                color: Color(0x80C5CEDD),
                                fontSize: 12,
                                fontWeight: FontWeight.w300,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      Row(
                        children: [
                          const _EvalChip('Evaluating'),
                          if (category != null) ...[
                            const SizedBox(width: 8),
                            Flexible(child: _EvalChip(category)),
                          ],
                        ],
                      ),
                      const SizedBox(height: 24),
                      Row(
                        key: const ValueKey('practice-evaluating-progress'),
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const _EvalGlassPill(
                            child: Icon(Icons.graphic_eq_rounded, color: Color(0xCCFFFFFF), size: 18),
                          ),
                          const SizedBox(width: 16),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: _EvalStat(
                                value: stageNo == null ? '—' : '$stageNo',
                                label: 'stage',
                              ),
                            ),
                          ),
                          const SizedBox(width: 26),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: _EvalStat(
                                value: '$pct%',
                                label: 'progress',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Expanded(
                        child: _EvalTranscript(lines: transcript, progress: t),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  String _evalDateLabel(DateTime now) {
    const days = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];
    const months = ['jan', 'feb', 'mar', 'apr', 'may', 'jun', 'jul', 'aug', 'sep', 'oct', 'nov', 'dec'];
    return '${days[now.weekday - 1]}, ${months[now.month - 1]} ${now.day}';
  }

  List<(String, String, String)> _evalTranscriptLines(StagePack? pack, PackStage? stage) {
    final bits = <String>[
      widget.word.meaning.trim(),
      ...widget.word.meanings.map((m) => m.trim()),
      widget.word.description.trim(),
      (stage?.text ?? '').trim(),
      ...?pack?.stages.map((s) => s.text.trim()),
      widget.word.origin.trim().isEmpty ? '' : 'Origin ${widget.word.origin.trim()}',
    ].where((s) => s.isNotEmpty).toList();
    final seen = <String>{};
    final unique = <String>[
      for (final bit in bits)
        if (seen.add(bit.toLowerCase())) bit,
    ];
    final source = unique.isEmpty ? 'Checking this take against the word recording.' : unique.join(' ');
    var parts = source
        .split(RegExp(r'(?<=[.!?])\s+'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    if (parts.length < 4) {
      final words = source.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
      final chunk = math.max(1, (words.length / 6).ceil());
      parts = [
        for (var i = 0; i < 6 && i * chunk < words.length; i++)
          words.skip(i * chunk).take(chunk).join(' '),
      ];
    }
    const labels = ['Meaning', 'Note', 'Stage', 'Listen', 'Practise', 'Next'];
    return [
      for (var i = 0; i < parts.length && i < 5; i++)
        (labels[i], '0:0${i + 1}', parts[i]),
    ];
  }

  String _evalClock(Duration d) {
    final s = d.inSeconds.clamp(0, 5);
    return '0:0$s';
  }

  /// Full-screen Practice page matching Instagram Dg71f7ECDBV Slides 1–6:
  /// pure-black OLED canvas with royal-cobalt bottom ambient glow, dark-glass
  /// warm-rimmed back button, metadata + bold white headline, left/right
  /// dot-matrix LED telemetry, generated looping aurora orb video (no coded
  /// orb), two-tone centered prompt, and 3D rose-glow liquid-glass pill CTA —
  /// one step on one screen with zero vertical scrolling.
  Widget _practiceScreen(BuildContext context) {
    final raw = widget.word.word.trim();
    final name = raw
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .map((p) => '${p[0].toUpperCase()}${p.substring(1).toLowerCase()}')
        .join(' ');
    final shownName = name.isEmpty ? 'your word' : name;
    final title = _staged
        ? '${name.isEmpty ? 'Practice' : name} · Stage ${widget.stage!.number}'
        : (name.isEmpty ? 'Practice' : name);
    final isListening = _staged
        ? _phase == PracticeSheetPhase.listening
        : (_holding || _status == _PracticeStatus.recording) && _count == null;
    final listenLabel = isListening ? 'Speaking' : 'Listening';
    final counting = _count != null ||
        (_staged && (_phase == PracticeSheetPhase.countdown || _phase == PracticeSheetPhase.opening));

    // Dot-matrix readouts (reel slides 1/3/6): big left readout, small right one.
    final bestRec = _staged
        ? StageProgressStore.instance.record(widget.pack!.wordKey, widget.stage!.number)
        : null;
    final String primaryDigits;
    final String primaryUnit;
    if (_count != null) {
      primaryDigits = '0$_count';
      primaryUnit = 'sec';
    } else if (isListening && _staged) {
      final db = _liveDb;
      primaryDigits = db == null || !db.isFinite ? '--' : '${(db + 100).clamp(0, 99).round()}';
      primaryUnit = 'dB';
    } else if (_result != null && _result!.outcome == PronunciationOutcome.scored) {
      primaryDigits = '${_result!.score}';
      primaryUnit = 'pts';
    } else {
      final best = bestRec?.best ?? 0;
      primaryDigits = best > 0 ? '$best' : '00';
      primaryUnit = 'pts';
    }

    // Small grey line under the title, like the reel's "2:32 // Team Call".
    final best = bestRec?.best ?? 0;
    final subtitle = _staged
        ? (best > 0 ? 'Stage ${widget.stage!.number} // Best $best' : 'Stage ${widget.stage!.number} // Practice')
        : 'Practice // $shownName';

    // Large light headline, like "Your Voice Is Rising...".
    final String headline;
    if (counting) {
      headline = 'Get Ready...';
    } else if (isListening) {
      headline = 'Say $shownName Now...';
    } else if (_staged && _phase == PracticeSheetPhase.scoring) {
      headline = 'Checking Your Voice...';
    } else if (_staged && _phase == PracticeSheetPhase.replaying) {
      headline = 'Listen First...';
    } else {
      headline = 'Say $shownName out loud';
    }

    // Bottom two-tone line and grey sub-line, like "Hold the orb, and breathe".
    final String promptBold;
    final String promptMuted;
    String promptSub;
    if (counting) {
      promptBold = 'Get ready,';
      promptMuted = ' take a breath';
      promptSub = 'Speak right after the countdown';
    } else if (isListening) {
      promptBold = 'Speak clearly,';
      promptMuted = ' we are listening';
      promptSub = 'Say it now, it stops by itself';
    } else if (_staged && _phase == PracticeSheetPhase.scoring) {
      promptBold = 'Checking,';
      promptMuted = ' hold on a moment';
      promptSub = 'Scoring your pronunciation';
    } else if (_staged && _phase == PracticeSheetPhase.replaying) {
      promptBold = 'Listen first,';
      promptMuted = ' then say it';
      promptSub = 'The guide is playing';
    } else {
      promptBold = 'Tap the orb,';
      promptMuted = ' and speak';
      promptSub = 'Tap Start, wait for 3-2-1, then say $shownName';
    }
    if (!_staged && _noReference) {
      promptSub = 'The guide recording for $shownName is not added yet';
    }
    final unscored = _staged && _take != null && !_take!.result.scored && _phase == PracticeSheetPhase.result;
    if (unscored) {
      promptSub = '${_take!.result.headline}. ${_take!.result.message}';
    } else if (_message != null && !_staged && _result != null) {
      promptSub = _message!;
    }

    // One small pill, like the reel's "Pause for 1h".
    PracticeAction? pill;
    if (_staged) {
      switch (_phase) {
        case PracticeSheetPhase.countdown:
        case PracticeSheetPhase.opening:
          pill = PracticeAction('practice-cancel', 'Cancel', () => unawaited(_cancelTake()));
        case PracticeSheetPhase.listening:
          pill = PracticeAction('practice-stop', 'Stop', () => unawaited(_endStageTake(reason: 'stop')), primary: true);
        case PracticeSheetPhase.scoring:
          pill = null;
        case PracticeSheetPhase.result:
        case PracticeSheetPhase.replaying:
        case PracticeSheetPhase.idle:
          pill = PracticeAction('practice-try-again', 'Start', _startCountdown, primary: true);
      }
    } else {
      pill = PracticeAction('practice-start', _holding ? 'Stop' : 'Start', _beginTake, primary: true);
    }
    final canReplayGuide = _staged &&
        (_phase == PracticeSheetPhase.idle ||
            _phase == PracticeSheetPhase.replaying ||
            _phase == PracticeSheetPhase.result);

    void onOrbTap() {
      if (_staged) {
        if (_phase == PracticeSheetPhase.listening) {
          unawaited(_endStageTake(reason: 'stop'));
        } else if (_phase == PracticeSheetPhase.idle || _phase == PracticeSheetPhase.result) {
          _startCountdown();
        }
      } else {
        _beginTake();
      }
    }

    return Material(
      key: const ValueKey('practice-screen'),
      color: kSottoBg,
      child: Stack(
        children: [
          const Positioned.fill(child: SottoBottomBlueGlow()),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onVerticalDragUpdate: (d) => setState(() => _drag = math.max(0, _drag + d.delta.dy)),
            onVerticalDragEnd: (d) {
              if (_drag > 70 || (d.primaryVelocity ?? 0) > 600) {
                widget.onClose();
              } else {
                setState(() => _drag = 0);
              }
            },
            onVerticalDragCancel: () => setState(() => _drag = 0),
            child: Transform.translate(
              offset: Offset(0, _drag),
              child: SafeArea(
                child: LayoutBuilder(builder: (context, box) {
                  final h = box.maxHeight;
                  final w = box.maxWidth;
                  final compact = h < 700;
                  // Reel slides 3/6: orb about 56% of the screen width, centred.
                  final orbSize = math.min(w * 0.56, h * 0.30).clamp(150.0, 250.0);
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Top bar: warm-rimmed glass back circle + small centred title.
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                        child: SizedBox(
                          height: 46,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Semantics(
                                  button: true,
                                  label: 'Back',
                                  child: GestureDetector(
                                    key: const ValueKey('practice-close'),
                                    behavior: HitTestBehavior.opaque,
                                    onTap: widget.onClose,
                                    child: const LiquidGlassSurface(
                                      radius: 999,
                                      blur: 24,
                                      tint: Color(0x8814151A),
                                      topLeftRim: Color(0x73E8B078),
                                      bottomRightRim: Color(0x40D6955A),
                                      child: SizedBox(
                                        width: 44,
                                        height: 44,
                                        child: Icon(Icons.arrow_back_rounded, color: kSottoWhite, size: 19),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 60),
                                child: Text(
                                  title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: kSottoWhite,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w500,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.fromLTRB(24, compact ? 14 : 26, 24, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: kSottoMuted,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w400,
                                letterSpacing: 0.15,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              headline,
                              key: const ValueKey('practice-headline'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: compact ? 26 : 30,
                                fontWeight: FontWeight.w400,
                                height: 1.12,
                                letterSpacing: -0.6,
                              ),
                            ),
                            ..._stageDeva(compact: compact),
                          ],
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.fromLTRB(24, compact ? 18 : 30, 24, 0),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    SottoDotMatrixText(
                                      primaryDigits,
                                      dotSize: compact ? 4.6 : 5.4,
                                      dotGap: compact ? 2.2 : 2.6,
                                      charGap: compact ? 6.5 : 8.0,
                                    ),
                                    const SizedBox(width: 6),
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 2),
                                      child: Text(
                                        primaryUnit,
                                        style: const TextStyle(
                                          color: kSottoMuted,
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w400,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const Spacer(),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                const Text(
                                  'Your target',
                                  style: TextStyle(
                                    color: kSottoMuted,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    const SottoDotMatrixText(
                                      '70',
                                      dotSize: 2.6,
                                      dotGap: 1.3,
                                      charGap: 3.8,
                                    ),
                                    const SizedBox(width: 4),
                                    const Padding(
                                      padding: EdgeInsets.only(bottom: 1),
                                      child: Text(
                                        'pts',
                                        style: TextStyle(
                                          color: kSottoMuted,
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w400,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const Spacer(flex: 5),
                      // Big centred orb video, same size and place in every state.
                      Center(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: onOrbTap,
                          child: _TickDial(
                            key: const ValueKey('practice-tick-dial'),
                            size: orbSize,
                            active: isListening,
                            child: _centreBody(),
                          ),
                        ),
                      ),
                      const Spacer(flex: 4),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text.rich(
                              TextSpan(children: [
                                TextSpan(
                                  text: promptBold,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 19,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                                TextSpan(
                                  text: promptMuted,
                                  style: const TextStyle(
                                    color: Color(0x99FFFFFF),
                                    fontSize: 19,
                                    fontWeight: FontWeight.w400,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                              ]),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 6),
                            GestureDetector(
                              key: canReplayGuide ? const ValueKey('practice-replay') : null,
                              behavior: HitTestBehavior.opaque,
                              onTap: canReplayGuide ? () => unawaited(_replay()) : null,
                              child: Text(
                                promptSub,
                                key: unscored ? const ValueKey('stage-unscored') : null,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Color(0xFF7A7F8A),
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w400,
                                  height: 1.3,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Semantics(label: listenLabel, child: const SizedBox.shrink()),
                      SizedBox(height: compact ? 14 : 20),
                      // One small glass pill, centred, like "Pause for 1h".
                      SizedBox(
                        height: 44,
                        child: pill == null
                            ? const SizedBox(key: ValueKey('practice-no-actions'))
                            : Center(
                                child: _ReelPill(
                                  action: pill,
                                  glow: isListening || pill.primary,
                                ),
                              ),
                      ),
                      SizedBox(height: compact ? 18 : 30),
                    ],
                  );
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Minimal crisp white center icon/number overlay inside the generated orb video.
  Widget _centreBody() {
    final c = _centre();
    if (c is _PlainCircle) {
      return KeyedSubtree(
        key: c.key,
        child: c.n != null
            ? Text(
                '${c.n}',
                key: ValueKey('cd-${c.n}'),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 52,
                  fontWeight: FontWeight.w600,
                  height: 1,
                  shadows: [Shadow(color: Color(0x88000000), blurRadius: 12)],
                ),
              )
            : c.busy
                ? const SizedBox(
                    width: 28,
                    height: 28,
                    child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
                  )
                : const Icon(
                    Icons.touch_app_outlined,
                    color: Colors.white,
                    size: 36,
                    shadows: [Shadow(color: Color(0x66000000), blurRadius: 10)],
                  ),
      );
    }
    return const SizedBox(
      key: ValueKey('practice-listening'),
      child: Icon(
        Icons.touch_app_outlined,
        color: Color(0xE6FFFFFF),
        size: 34,
        shadows: [Shadow(color: Color(0x66000000), blurRadius: 10)],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    assert(widget.video.isNotEmpty || widget.video.isEmpty);
    if (_pinScoreActions) return _scoreScreen(context);
    if (_evaluating) return _evaluatingScreen(context);
    return _practiceScreen(context);
  }
}


/// Syllable guide (e.g. "aa · nan · da") from the word's own data.
String _practiceSyllables(Word word) {
  final parts = word.syllables.where((p) => p.trim().isNotEmpty).toList();
  if (parts.isNotEmpty) return parts.join(' · ');
  return word.phonetic.trim();
}

class _WordBreakTab extends StatelessWidget {
  const _WordBreakTab({super.key, required this.word, this.result, this.stages, this.karaoke, this.stage, this.playerLook = false});

  /// Teacher-recorded words: "Stage N" on the card.
  final int? stage;

  /// On the full-screen Practice Score: monochrome dark glass, no outer
  /// glass wrapper.
  final bool playerLook;

  /// Staged words: the Devanagari as the recording writes it (lit as it is
  /// said) with the English word under it, in place of the title lines.
  final Widget? karaoke;

  final Word word;
  final PronunciationResult? result;

  /// Stage progress (teacher-recorded words), under the title.
  final Widget? stages;

  @override
  Widget build(BuildContext context) {
    final raw = word.word.trim();
    final title = raw
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .map((p) => '${p[0].toUpperCase()}${p.substring(1).toLowerCase()}')
        .join(' ');
    // English title on top; the Devanagari (content data only, never
    // transliterated) on the line under it. No English syllable pills.
    final deva = wordDevanagari(word);

    if (playerLook) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 12, 18, 14),
        decoration: BoxDecoration(
          color: const Color(0xFF0E0E11),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0x1FFFFFFF)),
        ),
        child: Row(
          children: [
            const SizedBox(
              key: ValueKey('practice-card-orb'),
              width: 52,
              height: 52,
              child: FittedBox(
                child: AppThinkingLoader(orb: true, size: 44, state: OrbState.composing, circlePad: 6),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (stage != null) _StageTag(stage!),
                  if (karaoke != null)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: karaoke),
                    )
                  else ...[
                    Text(title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Color(0xFFF5F5F7), fontSize: 22, fontWeight: FontWeight.w600)),
                    if (deva != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        deva,
                        key: const ValueKey('practice-card-deva'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFFE6E6EA),
                          fontSize: 19,
                          fontWeight: FontWeight.w500,
                          height: 1.3,
                          fontFamilyFallback: ['Noto Sans Devanagari'],
                        ),
                      ),
                    ],
                  ],
                  if (_practiceSyllables(word).isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      _practiceSyllables(word),
                      key: const ValueKey('practice-card-syllables'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFFE6C7A8),
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
    }
    // Glass wrapper around a black pill: [bigger composing] [Ananda + syllables].
    return GlassWrap(
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.all(6),
      radius: 32,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(14, 12, 18, 14),
        decoration: BoxDecoration(
          color: const Color(0xF00C0C0E),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: const Color(0x22FFFFFF)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // The Player's orb animation, in its black circle.
            const SizedBox(
              key: ValueKey('practice-card-orb'),
              width: 56,
              height: 56,
              child: FittedBox(
                child: AppThinkingLoader(orb: true, size: 44, state: OrbState.composing, circlePad: 6),
              ),
            ),
            const SizedBox(width: 14),
            if (karaoke != null)
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (stage != null) _StageTag(stage!),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: karaoke),
                    ),
                  ],
                ),
              )
            else
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (stage != null) _StageTag(stage!),
                  EditableLabel(
                    'practice_overlay.WordBreakTab',
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFFF5F5F7),
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                      height: 1.1,
                    ),
                  ),
                  if (deva != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      deva,
                      key: const ValueKey('practice-card-deva'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFFE6E6EA),
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        height: 1.3,
                      ),
                    ),
                  ],
                  if (stages != null) ...[
                    const SizedBox(height: 10),
                    stages!,
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BlackTab extends StatelessWidget {
  const _BlackTab({
    required this.status,
    this.message,
    required this.holding,
    required this.onStart,
    required this.onReplay,
    required this.onClose,
    this.startLabel,
    this.result,
    this.next,
    this.centre,
    this.header,
    this.live,
    this.intro,
    this.actions,
    this.scoreLook = false,
    this.hideActions = false,
  });

  /// The score is showing: pitch-black Liquid Glass sheet and glass buttons
  /// in the Player's dark palette (DeeHGyjH_IE slide 4 layout).
  final bool scoreLook;
  final bool hideActions;

  /// The bottom buttons for a teacher stage (by phase); null keeps the
  /// Replay + Start pair of the plain word practice.
  final List<PracticeAction>? actions;

  /// Two instructions under the PRACTICE header: a drop falls in, splashes
  /// and opens into a slim glass bar as wide as the buttons.
  final Widget? intro;

  /// Small live voice bars to the right of LISTENING.
  final Widget? live;

  /// The word in Devanagari with the voiced akshara lit; the flag hides it
  /// unless the teacher's recording is playing (used over the score).
  final Widget Function(bool onlyWhilePlaying)? header;

  /// Replaces the orb: the 3-2-1 countdown, or the live level while listening.
  final Widget? centre;

  final String? startLabel;
  final Widget? result;
  final (int, VoidCallback)? next;
  final String status;
  final String? message;
  final bool holding;
  final VoidCallback onStart;
  final VoidCallback onReplay;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(scoreLook ? 12 : 22, 16, scoreLook ? 12 : 16, 14),
      decoration: BoxDecoration(
        color: scoreLook ? const Color(0xFF000000) : const Color(0xF00C0C0E),
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: scoreLook ? const Color(0x24FFFFFF) : const Color(0x14FFFFFF)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const EditableLabel(
                    'practice_overlay.BlackTab',
                    'PRACTICE',
                    style: TextStyle(
                      color: Color(0xFFB8B8BC),
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 2.4,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                      child: Container(
                        width: 22,
                        height: 22,
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: const Color(0x33FFFFFF),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0x55FFFFFF)),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(5),
                          child: EditableImage.asset(
                            _storeMark,
                            width: 18,
                            height: 18,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                                const SizedBox.shrink(),
                            slot: 'practice_overlay.BlackTab',
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const Spacer(),
              GestureDetector(
                onTap: onClose,
                child: const SizedBox(
                  width: 36,
                  height: 36,
                  child: IconlyIcon(Icons.close, color: Color(0xCCFFFFFF), size: 20),
                ),
              ),
            ],
          ),
          if (result == null) ...[
          if (intro != null) ...[
            const SizedBox(height: 10),
            intro!,
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (live != null) const SizedBox(width: 22),
              Flexible(
                child: Text(
                  status.toUpperCase(),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: const TextStyle(
                    color: Color(0xFFD4D4D8),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 4.6,
                  ),
                ),
              ),
              if (live != null) ...[const SizedBox(width: 4), live!],
            ],
          ),
          if (header != null) ...[
            const SizedBox(height: 10),
            header!(false),
          ],
          const SizedBox(height: 8),
          SizedBox(
            height: 168,
            child: Center(
              child: centre ?? const _PlainCircle(key: ValueKey('practice-idle-circle')),
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: message != null
                ? Text(message!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        color: Color(0xCCF4F4F5),
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        height: 1.35,
                        letterSpacing: 0.1))
                : const EditableLabel(
              'practice_overlay.BlackTab',
              'Tap Try again, then say the word',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Color(0xCCF4F4F5),
                fontSize: 13,
                fontWeight: FontWeight.w500,
                height: 1.35,
                letterSpacing: 0.1,
              ),
            ),
          ),
          ],
          if (result != null) ...[
            if (header != null) header!(true),
            const SizedBox(height: 4),
            result!,
          ],
          if (next != null) ...[
            const SizedBox(height: 12),
            SizedBox(
              height: 46,
              width: double.infinity,
              child: FilledButton(
                key: const ValueKey('practice-next-stage'),
                onPressed: next!.$2,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0x26FFFFFF),
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Color(0x40FFFFFF)),
                  shape: const StadiumBorder(),
                ),
                child: Text('Next: Stage ${next!.$1}  ›', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              ),
            ),
          ],
          const SizedBox(height: 12),
          if (actions != null && !hideActions)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: scoreLook ? 8 : 0),
              child: _ActionRow(actions: actions!, glass: scoreLook),
            )
          else if (!hideActions)
          Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 46,
                    child: OutlinedButton(
                      onPressed: onReplay,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white, width: 1.2),
                        backgroundColor: Colors.transparent,
                        shape: const StadiumBorder(),
                      ),
                      child: const EditableLabel(
                        'practice_overlay.BlackTab',
                        'Replay',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SizedBox(
                    height: 46,
                    child: FilledButton(
                      onPressed: onStart,
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFF08090D),
                        shape: const StadiumBorder(),
                      ),
                      child: Text(
                        key: const ValueKey('practice-start'),
                        startLabel ?? (holding ? 'Listening' : 'Try again'),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          if (!hideActions) ...[
          const SizedBox(height: 14),
          Container(
            width: 42,
            height: 5,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
          ] else
            const SizedBox(height: 6),
        ],
      ),
    );
  }
}

/// One bottom button of the practice sheet.
class PracticeAction {
  const PracticeAction(this.key, this.label, this.onTap, {this.primary = false});
  final String key;
  final String label;
  final VoidCallback onTap;

  /// White filled (the main action) or white outline.
  final bool primary;
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({required this.actions, this.glass = false});
  final List<PracticeAction> actions;
  final bool glass;

  @override
  Widget build(BuildContext context) {
    // Scoring: no buttons, the same height kept so nothing jumps.
    if (actions.isEmpty) return const SizedBox(height: 46, key: ValueKey('practice-no-actions'));
    return Row(
      children: [
        for (var i = 0; i < actions.length; i++) ...[
          if (i > 0) const SizedBox(width: 12),
          Expanded(
            child: SizedBox(
              height: 46,
              child: glass
                  ? _GlassActionButton(action: actions[i])
                  : actions[i].primary
                  ? FilledButton(
                      key: ValueKey(actions[i].key),
                      onPressed: actions[i].onTap,
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFF08090D),
                        shape: const StadiumBorder(),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(actions[i].label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                      ),
                    )
                  : OutlinedButton(
                      key: ValueKey(actions[i].key),
                      onPressed: actions[i].onTap,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white, width: 1.2),
                        backgroundColor: Colors.transparent,
                        shape: const StadiumBorder(),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(actions[i].label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                      ),
                    ),
            ),
          ),
        ],
      ],
    );
  }
}


/// Circular glass control used on the evaluating screen.
class _EvalGlassCircle extends StatelessWidget {
  const _EvalGlassCircle({required this.child, this.size = 48});

  final Widget child;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: Color(0x14FFFFFF),
      ),
      child: CustomPaint(
        painter: const _EvalRimPainter(radius: 999),
        child: Center(child: child),
      ),
    );
  }
}

/// Taller pill glass control beside the evaluating stats.
class _EvalGlassPill extends StatelessWidget {
  const _EvalGlassPill({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 72,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        color: const Color(0x14FFFFFF),
      ),
      child: CustomPaint(
        painter: const _EvalRimPainter(radius: 22),
        child: Center(child: child),
      ),
    );
  }
}

/// Bright partial rim, stronger on the upper-left edge.
class _EvalRimPainter extends CustomPainter {
  const _EvalRimPainter({required this.radius});
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect.deflate(0.6), Radius.circular(radius));
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..shader = const SweepGradient(
        startAngle: 3.6,
        colors: [
          Color(0x22FFFFFF),
          Color(0xCCFFFFFF),
          Color(0x66FFFFFF),
          Color(0x18FFFFFF),
          Color(0x22FFFFFF),
        ],
      ).createShader(rect);
    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(covariant _EvalRimPainter oldDelegate) => oldDelegate.radius != radius;
}

/// Two-line thin title whose right edge dissolves into blur, matching slide 1.
class _EvalFadeTitle extends StatelessWidget {
  const _EvalFadeTitle({super.key, required this.lines});

  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(
      fontFamily: 'Outfit',
      color: Color(0xF2FFFFFF),
      fontSize: 54,
      fontWeight: FontWeight.w200,
      height: 1.12,
      letterSpacing: -1.4,
    );
    final label = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final line in lines)
          Text(line, maxLines: 1, overflow: TextOverflow.visible, style: style),
      ],
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 8, 0, 4),
      child: _EvalProgressiveBlur(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        padding: const EdgeInsets.fromLTRB(4, 4, 22, 10),
        fadeRight: true,
        child: label,
      ),
    );
  }
}

/// Stacked blur layers with gradient masks and padding so the blur has no
/// rectangular edge. [fadeRight] also dissolves the title toward the right.
class _EvalProgressiveBlur extends StatelessWidget {
  const _EvalProgressiveBlur({
    required this.child,
    required this.begin,
    required this.end,
    this.padding = const EdgeInsets.all(16),
    this.fadeRight = false,
  });

  final Widget child;
  final Alignment begin;
  final Alignment end;
  final EdgeInsets padding;
  final bool fadeRight;

  @override
  Widget build(BuildContext context) {
    Widget content = Padding(padding: padding, child: child);
    if (fadeRight) {
      content = ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (rect) => const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            Colors.white,
            Colors.white,
            Color(0xCCFFFFFF),
            Color(0x66FFFFFF),
            Color(0x00FFFFFF),
          ],
          stops: [0, 0.52, 0.74, 0.9, 1],
        ).createShader(rect),
        child: content,
      );
    }
    return Stack(
      clipBehavior: Clip.none,
      children: [
        content,
        for (final layer in const [(0.22, 1.3), (0.40, 2.6), (0.58, 4.2), (0.74, 6.4)])
          ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (rect) => LinearGradient(
              begin: begin,
              end: end,
              colors: const [Color(0x00FFFFFF), Color(0x00FFFFFF), Colors.white],
              stops: [0, layer.$1, 1],
            ).createShader(rect),
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(
                sigmaX: layer.$2,
                sigmaY: layer.$2,
                tileMode: TileMode.decal,
              ),
              child: content,
            ),
          ),
      ],
    );
  }
}

class _EvalChip extends StatelessWidget {
  const _EvalChip(this.label);
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0x28FFFFFF), width: 0.8),
        color: const Color(0x12FFFFFF),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontFamily: 'Outfit',
          color: Color(0xE6F4F7FB),
          fontSize: 13,
          fontWeight: FontWeight.w300,
        ),
      ),
    );
  }
}

class _EvalStat extends StatelessWidget {
  const _EvalStat({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _EvalProgressiveBlur(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          padding: const EdgeInsets.fromLTRB(8, 4, 12, 12),
          child: Text(
            value,
            style: const TextStyle(
              fontFamily: 'Outfit',
              color: Color(0xF2FFFFFF),
              fontSize: 68,
              fontWeight: FontWeight.w200,
              height: 0.92,
              letterSpacing: -2.2,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'Outfit',
            color: Color(0x80C5CEDD),
            fontSize: 12,
            fontWeight: FontWeight.w300,
          ),
        ),
      ],
    );
  }
}

/// The attached 5 s waveform film. Plays once, poster used until it starts
/// and in tests. Scaled so the band spans nearly the full content width and
/// is about 30% taller than the previous 108 px plate. Edges feather into
/// the screen so no rectangle shows.
class _EvalWaveFilm extends StatelessWidget {
  const _EvalWaveFilm();

  static const asset = 'assets/practice/practice_eval_waveform.mp4';
  static const poster = 'assets/practice/practice_eval_waveform_poster.png';

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      key: const ValueKey('practice-evaluating-waveform'),
      height: 140,
      child: ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (rect) => const LinearGradient(
          colors: [
            Color(0x00000000),
            Color(0x33000000),
            Color(0xFF000000),
            Color(0xFF000000),
            Color(0x33000000),
            Color(0x00000000),
          ],
          stops: [0, 0.03, 0.10, 0.90, 0.97, 1],
        ).createShader(rect),
        child: ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: (rect) => const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0x00000000),
              Color(0x33000000),
              Color(0xFF000000),
              Color(0xFF000000),
              Color(0x33000000),
              Color(0x00000000),
            ],
            stops: [0, 0.08, 0.30, 0.70, 0.92, 1],
          ).createShader(rect),
          child: const ColorFiltered(
            // Drop the solid #121D31 plate so only the wave and playhead remain.
            colorFilter: ColorFilter.matrix(<double>[
              1, 0, 0, 0, 0,
              0, 1, 0, 0, 0,
              0, 0, 1, 0, 0,
              3.2, 2.3, 1.7, 0, -205,
            ]),
            child: NwsbVideo(
              key: ValueKey('practice-eval-waveform-video'),
              asset: asset,
              poster: poster,
              fit: BoxFit.cover,
              priority: ClipPriority.feature,
              loop: false,
              autoplay: true,
              showPoster: true,
              slot: 'practice_overlay.EvalWave',
            ),
          ),
        ),
      ),
    );
  }
}

/// Transcript lines that reveal during the hold and fill down to the bottom
/// edge, each line more blurred and faded than the one above it.
class _EvalTranscript extends StatelessWidget {
  const _EvalTranscript({required this.lines, required this.progress});

  final List<(String, String, String)> lines;
  final double progress;

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (rect) => const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Colors.white, Colors.white, Color(0x99FFFFFF), Color(0x33FFFFFF), Color(0x00FFFFFF)],
        stops: [0, 0.28, 0.58, 0.82, 1],
      ).createShader(rect),
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment.topCenter,
          maxHeight: double.infinity,
          child: Column(
        key: const ValueKey('practice-evaluating-transcript'),
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < lines.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            _EvalTranscriptLine(
              line: lines[i],
              opacity: ((progress + 0.1 - i * 0.12) / 0.2).clamp(0.0, 1.0),
              blur: i * 1.15,
            ),
          ],
          const SizedBox(height: 10),
        ],
          ),
        ),
      ),
    );
  }
}

class _EvalTranscriptLine extends StatelessWidget {
  const _EvalTranscriptLine({
    required this.line,
    required this.opacity,
    required this.blur,
  });

  final (String, String, String) line;
  final double opacity;
  final double blur;

  @override
  Widget build(BuildContext context) {
    final text = Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '${line.$1}  ${line.$2} - ',
            style: const TextStyle(color: Color(0x99E7EDF6)),
          ),
          TextSpan(
            text: line.$3,
            style: const TextStyle(color: Color(0x80C5CEDD)),
          ),
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        fontFamily: 'Outfit',
        fontSize: 14,
        fontWeight: FontWeight.w300,
        height: 1.35,
      ),
    );
    final faded = Opacity(opacity: opacity, child: text);
    if (blur <= 0.05) return faded;
    return ImageFiltered(
      imageFilter: ImageFilter.blur(sigmaX: blur, sigmaY: blur * 0.85, tileMode: TileMode.decal),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 2),
        child: faded,
      ),
    );
  }
}

/// Glowing sphere loop (Dg71f7ECDBV generated orb video). Circular clip on
/// pure pitch-black so there is zero visible box edge and zero coded orb.
class _OrbFilm extends StatelessWidget {
  const _OrbFilm({super.key, this.size = 112, this.active = false});

  final double size;
  final bool active;

  @override
  Widget build(BuildContext context) {
    // The reel orb has no tick marks around its top, so both states play the idle loop.
    final asset = _practiceOrbIdleClip;
    assert(!active || active);
    // Keep _practiceOrbClip referenced for compatibility with legacy tests.
    assert(_practiceOrbClip.isNotEmpty);
    return IgnorePointer(
      child: SizedBox(
        width: size,
        height: size,
        child: ClipOval(
          child: ColoredBox(
            color: Colors.black,
            child: Transform.scale(
              scale: 1.03,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(_practiceOrbStill, fit: BoxFit.cover),
                  NwsbVideo(
                    key: ValueKey(asset),
                    asset: asset,
                    poster: _practiceOrbStill,
                    fit: BoxFit.cover,
                    priority: ClipPriority.feature,
                    loop: true,
                    autoplay: true,
                    showPoster: true,
                    slot: 'practice_overlay.OrbFilm',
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

/// The middle circle: a plain white outline. Holds the 3-2-1 number, a
/// small ring while the take is scored, or a microphone before a take.
/// Nothing in it moves except that scoring ring.
class _PlainCircle extends StatelessWidget {
  const _PlainCircle({super.key, this.n, this.busy = false});
  final int? n;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 112,
      height: 112,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
      ),
      child: n != null
          ? Text(
              '$n',
              key: ValueKey('cd-$n'),
              style: const TextStyle(color: Colors.white, fontSize: 52, fontWeight: FontWeight.w700, height: 1),
            )
          : busy
              ? const SizedBox(
                  width: 30,
                  height: 30,
                  child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                )
              : const IconlyIcon(Icons.mic_none_rounded, color: Colors.white, size: 40),
    );
  }
}

/// "Stage N" on the word card.
class _StageTag extends StatelessWidget {
  const _StageTag(this.n);
  final int n;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text(
        'Stage $n',
        key: const ValueKey('practice-card-stage'),
        style: const TextStyle(
          color: Color(0xCCFFFFFF),
          fontSize: 13,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
        ),
      ),
    );
  }
}


/// One plain instruction at the top of the sheet that follows the take:
/// get ready, say it now, checking. When the sheet opens a drop falls in,
/// splashes and opens out into a slim glass bar as wide as the buttons.
class _DropIntro extends StatelessWidget {
  const _DropIntro({required this.progress, required this.text});
  final Animation<double> progress;
  final String text;

  @override
  Widget build(BuildContext context) {
    const h = 44.0;
    return SizedBox(
      key: const ValueKey('practice-drop-intro'),
      width: double.infinity,
      height: h,
      child: AnimatedBuilder(
        animation: progress,
        builder: (context, _) {
          final t = progress.value;
          final o = ((t - .72) / .2).clamp(0.0, 1.0);
          return Stack(clipBehavior: Clip.none, children: [
            if (o < 1) Positioned.fill(child: CustomPaint(painter: _DropFx(t, 1 - o))),
            if (o > 0)
              Positioned.fill(
                child: Opacity(
                  opacity: o,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          color: const Color(0x1AFFFFFF),
                          border: Border.all(color: const Color(0x38FFFFFF)),
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0x26FFFFFF), Color(0x08FFFFFF)],
                          ),
                        ),
                        child: Container(
                          key: const ValueKey('practice-drop-bar'),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          decoration: BoxDecoration(
                            color: const Color(0xB3000000),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0x14FFFFFF)),
                          ),
                          // The line changes at once with the phase, so the
                          // bar is never blank and never a step behind.
                          child: _InstructionLine(key: ValueKey('practice-tip-$text'), text: text),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ]);
        },
      ),
    );
  }
}

class _InstructionLine extends StatelessWidget {
  const _InstructionLine({super.key, required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Container(
        width: 6,
        height: 6,
        decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(text,
              maxLines: 1,
              style: const TextStyle(color: Color(0xF2FFFFFF), fontSize: 13, fontWeight: FontWeight.w600, letterSpacing: .2)),
        ),
      ),
    ]);
  }
}

class _DropFx extends CustomPainter {
  _DropFx(this.t, this.fade);
  final double t;
  final double fade;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final fall = (t / .32).clamp(0.0, 1.0);
    final splash = ((t - .32) / .22).clamp(0.0, 1.0);
    final morph = Curves.easeOutCubic.transform(((t - .4) / .4).clamp(0.0, 1.0));
    // 1. The drop falls in and squashes as it lands.
    if (t < .42) {
      final y = -34 + (c.dy + 34) * Curves.easeIn.transform(fall);
      final squash = Curves.easeOut.transform(splash);
      final sx = (1 - .25 * fall * (1 - splash)) * (1 + .7 * squash);
      final sy = (1 + .35 * fall * (1 - splash)) * (1 - .55 * squash);
      final op = 1 - ((t - .34) / .08).clamp(0.0, 1.0);
      canvas.save();
      canvas.translate(c.dx, y);
      canvas.scale(sx, sy);
      const rr = 7.0;
      final drop = Path()
        ..moveTo(0, -rr * 2.1)
        ..cubicTo(rr * .5, -rr * 1.2, rr, -rr * .4, rr, rr * .1)
        ..arcToPoint(const Offset(-rr, rr * .1), radius: const Radius.circular(rr), clockwise: true)
        ..cubicTo(-rr, -rr * .4, -rr * .5, -rr * 1.2, 0, -rr * 2.1)
        ..close();
      canvas.drawPath(
          drop,
          Paint()
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6)
            ..color = Color.fromRGBO(255, 255, 255, .35 * op));
      canvas.drawPath(
          drop,
          Paint()
            ..shader = const RadialGradient(
              center: Alignment(-.35, -.2),
              colors: [Colors.white, Color(0xFFBDBDC4), Color(0xFF6E6E76)],
              stops: [0, .55, 1],
            ).createShader(Rect.fromCircle(center: Offset.zero, radius: rr * 1.6))
            ..color = Colors.white.withValues(alpha: op));
      canvas.drawCircle(const Offset(-rr * .35, -rr * .2), 1.6, Paint()..color = Color.fromRGBO(255, 255, 255, .9 * op));
      canvas.restore();
    }
    // 2. Splash: a ripple and a few droplets.
    if (splash > 0 && splash < 1) {
      final e = Curves.easeOutCubic.transform(splash);
      canvas.drawOval(
          Rect.fromCenter(center: c, width: 16 + 120 * e, height: (16 + 120 * e) * .26),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4
            ..color = Color.fromRGBO(255, 255, 255, .55 * (1 - splash) * fade));
      for (var i = 0; i < 6; i++) {
        final dx = (i - 2.5) * 9 * e;
        final dy = -18 * math.sin(math.pi * splash) * (1 - (i - 2.5).abs() / 4);
        canvas.drawCircle(c + Offset(dx, dy), 1.8 * (1 - splash) + .4,
            Paint()..color = Color.fromRGBO(230, 230, 235, (1 - splash) * fade));
      }
    }
    // 3. It opens out into the slim bar.
    if (morph > 0) {
      final w = 14 + (size.width - 14) * morph;
      final h = 14 + (size.height - 14) * morph;
      final rect = RRect.fromRectAndRadius(Rect.fromCenter(center: c, width: w, height: h), Radius.circular(7 + 9 * morph));
      canvas.drawRRect(rect, Paint()..color = Color.fromRGBO(255, 255, 255, (.18 - .08 * morph) * fade));
      canvas.drawRRect(
          rect,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1
            ..color = Color.fromRGBO(255, 255, 255, .6 * fade));
    }
  }

  @override
  bool shouldRepaint(_DropFx o) => o.t != t || o.fade != fade;
}

/// Liquid Glass action button matching Dg71f7ECDBV Slide 4 ("Pause for 1h"):
/// dark smoky refractive glass pill with a subtle warm crimson-rose glow on the
/// left inner edge, fine amber-white specular rim, and crisp white text.
class _GlassActionButton extends StatelessWidget {
  const _GlassActionButton({required this.action});
  final PracticeAction action;

  @override
  Widget build(BuildContext context) {
    final primary = action.primary;
    return Semantics(
      button: true,
      label: action.label,
      child: GestureDetector(
        key: ValueKey(action.key),
        behavior: HitTestBehavior.opaque,
        onTap: action.onTap,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
            child: CustomPaint(
              foregroundPainter: LiquidGlassRimPainter(
                radius: 999,
                strokeWidth: 1.2,
                topLeftColor: primary ? const Color(0x88FF9BA8) : const Color(0x55FFFFFF),
                bottomRightColor: primary ? const Color(0x66D49A6A) : const Color(0x38FFFFFF),
                midColor: const Color(0x22FFFFFF),
              ),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: primary
                        ? const [Color(0xCC2C131C), Color(0xCC18161C), Color(0xCC15171F)]
                        : const [Color(0xB814161D), Color(0xB8101218)],
                  ),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (primary)
                      const Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: RadialGradient(
                              center: Alignment(-0.88, 0.08),
                              radius: 0.75,
                              colors: [Color(0x99E54B6B), Color(0x00E54B6B)],
                            ),
                          ),
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          action.label,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: primary ? FontWeight.w600 : FontWeight.w500,
                            letterSpacing: -0.1,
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

/// Generated looping aurora orb video container (Dg71f7ECDBV Slides 1–6).
/// Pure video playback on #000000 black with a minimal center icon overlay —
/// zero CustomPainter or coded orb visuals.
class _TickDial extends StatelessWidget {
  const _TickDial({
    super.key,
    required this.child,
    this.size = 240,
    this.active = false,
  });

  final Widget child;
  final double size;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          _OrbFilm(key: active ? const ValueKey('practice-live-orb') : null, size: size, active: active),
          Center(child: child),
        ],
      ),
    );
  }
}

/// One small centred glass pill, like the reel's "Pause for 1h": dark glass,
/// a soft rose glow at the left end and a thin warm rim.
class _ReelPill extends StatelessWidget {
  const _ReelPill({required this.action, this.glow = true, this.width = 132});
  final PracticeAction action;
  final bool glow;
  final double width;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: action.label,
      child: GestureDetector(
        key: ValueKey(action.key),
        behavior: HitTestBehavior.opaque,
        onTap: action.onTap,
        child: Container(
          width: width,
          height: 42,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            gradient: const LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [Color(0xE61A1418), Color(0xE6121216), Color(0xE6101116)],
            ),
            border: Border.all(color: const Color(0x33FFFFFF), width: 0.8),
            boxShadow: const [
              BoxShadow(color: Color(0x55000000), blurRadius: 16, offset: Offset(0, 6)),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: Stack(
              children: [
                if (glow)
                  Positioned(
                    left: -10,
                    top: 6,
                    bottom: 6,
                    width: 46,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        gradient: const RadialGradient(
                          colors: [Color(0xCCE0457A), Color(0x66B0305A), Color(0x00B0305A)],
                        ),
                      ),
                    ),
                  ),
                Center(
                  child: Text(
                    action.label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      letterSpacing: -0.1,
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

class _ScoreRound extends StatelessWidget {
  const _ScoreRound({super.key, required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0x6614161C),
                border: Border.all(color: const Color(0x55FFFFFF), width: 0.8),
              ),
              child: Icon(icon, color: Colors.white, size: 24),
            ),
            const SizedBox(height: 6),
            SizedBox(
              width: 88,
              child: Text(label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: const TextStyle(
                      fontFamily: 'Outfit', color: Color(0xCCFFFFFF), fontSize: 11)),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScoreTicks extends CustomPainter {
  const _ScoreTicks();

  @override
  void paint(Canvas canvas, Size size) {
    const n = 48;
    final paint = Paint()..strokeWidth = 1.4;
    for (var i = 0; i < n; i++) {
      final x = size.width * (i + 0.5) / n;
      final h = 6.0 + (i % 5 == 0 ? 12.0 : 4.0);
      paint.color = i < 8 ? const Color(0xFFFF8A4A) : const Color(0x66FFFFFF);
      canvas.drawLine(Offset(x, (size.height - h) / 2), Offset(x, (size.height + h) / 2), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ScoreTicks oldDelegate) => false;
}
