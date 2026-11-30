/// The microphone for stage practice: a WAV take at 16 kHz mono with the
/// phone's own processing off (no auto-gain, echo cancel or noise
/// suppression — they reshape the voice the scorer compares). The scorer
/// still reads whatever rate/format the phone actually wrote, resamples it
/// to 16 kHz and does its own gentle noise gate.
library;

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

abstract class StageMic {
  Future<bool> hasPermission();

  /// Starts a take. [level] gets dBFS (≈ -60 … 0) about 20 times a second.
  Future<void> start(String name, void Function(double dbfs) level);

  /// Stops and returns the WAV bytes (null when nothing was written).
  Future<Uint8List?> stop();

  Future<void> cancel();

  /// Path of the last take on disk (for "Hear my attempt"), if any.
  String? get lastPath;

  void dispose();
}

/// The phone's microphone for stage practice.
///
/// ONE recorder for the whole app ([shared]), and every start / stop /
/// cancel runs strictly after the one before it. Each practice sheet used to
/// make (and dispose) its own recorder, and closing a sheet left its stop
/// still running while the next sheet opened the mic: on Android the second
/// recorder then got silence or failed to start, and the sheet just sat
/// there — "practice doesn't open every time".
class RecordStageMic implements StageMic {
  RecordStageMic({AudioRecorder Function()? recorder}) : _make = recorder ?? AudioRecorder.new;

  /// The app-wide mic every practice sheet uses.
  static final RecordStageMic shared = RecordStageMic();

  final AudioRecorder Function() _make;
  AudioRecorder? _recInst;
  AudioRecorder get _rec => _recInst ??= _make();
  StreamSubscription<Amplitude>? _amp;
  String? _path;
  Future<void> _last = Future<void>.value();

  /// Runs [op] after every earlier mic operation has finished (or failed).
  Future<T> _serial<T>(Future<T> Function() op) {
    final run = _last.then((_) => op(), onError: (_) => op());
    _last = run.then((_) {}, onError: (_) {});
    return run;
  }

  @override
  String? get lastPath => _path;

  @override
  Future<bool> hasPermission() => _serial(() => _rec.hasPermission());

  @override
  Future<void> start(String name, void Function(double dbfs) level) => _serial(() async {
        // A take that was never stopped (sheet closed mid-take) is ended first.
        await _amp?.cancel();
        _amp = null;
        try {
          if (await _rec.isRecording() || await _rec.isPaused()) await _rec.stop();
        } catch (_) {}
        final dir = await getTemporaryDirectory();
        _path = '${dir.path}/$name.wav';
        try {
          final f = File(_path!);
          if (await f.exists()) await f.delete();
        } catch (_) {}
        const config = RecordConfig(
          encoder: AudioEncoder.wav,
          sampleRate: 16000,
          numChannels: 1,
          autoGain: false,
          echoCancel: false,
          noiseSuppress: false,
          // Android: the voice-recognition source is tuned for clean speech
          // capture without the call-style processing of the default source.
          androidConfig: AndroidRecordConfig(audioSource: AndroidAudioSource.voiceRecognition),
        );
        try {
          await _rec.start(config, path: _path!);
        } catch (_) {
          // The phone's audio was still busy (the Player just let go of it,
          // or another recorder was closing): give it a moment, once, with a
          // fresh recorder.
          await Future<void>.delayed(const Duration(milliseconds: 250));
          try {
            await _recInst?.dispose();
          } catch (_) {}
          _recInst = null;
          await _rec.start(config, path: _path!);
        }
        _amp = _rec.onAmplitudeChanged(const Duration(milliseconds: 50)).listen((a) => level(a.current));
      });

  @override
  Future<Uint8List?> stop() => _serial(() async {
        await _amp?.cancel();
        _amp = null;
        String? out;
        try {
          out = await _rec.stop();
        } catch (_) {}
        final p = out ?? _path;
        if (p == null) return null;
        try {
          final f = File(p);
          if (!await f.exists()) return null;
          final b = await f.readAsBytes();
          return b.length > 44 ? b : null;
        } catch (_) {
          return null;
        }
      });

  @override
  Future<void> cancel() => _serial(() async {
        await _amp?.cancel();
        _amp = null;
        try {
          if (await _rec.isRecording() || await _rec.isPaused()) await _rec.stop();
        } catch (_) {}
      });

  /// The shared mic is never disposed (the next sheet needs it); a private
  /// one is, after anything still running on it.
  @override
  void dispose() {
    if (identical(this, shared)) {
      unawaited(cancel());
      return;
    }
    unawaited(_serial(() async {
      await _amp?.cancel();
      _amp = null;
      try {
        await _recInst?.dispose();
      } catch (_) {}
      _recInst = null;
    }));
  }
}
