/// The microphone for stage practice: a WAV take at 16 kHz mono with the
/// phone's own processing off (no auto-gain, echo cancel or noise
/// suppression — they reshape the voice the scorer compares). The scorer
/// still reads whatever rate/format the phone actually wrote, resamples it
/// to 16 kHz and does its own gentle noise gate.
///
/// One owner for the whole app. Every start, stop, cancel and prepare runs
/// strictly after the one before it. The recorder itself is created for a
/// take and thrown away when the take ends: on Android, keeping the same
/// recorder after stop is what made the second take fail with "the
/// microphone didn't open", and creating the recorder plus asking for the
/// folder only when the countdown ended is what made the first take sit
/// there. [prepare] does that work when the sheet opens, so start is just
/// "open the mic".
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

  /// Warm the recorder: permission and the temp folder, so the first start
  /// is just opening the mic. Safe to call more than once.
  Future<void> prepare() async {}

  void dispose();
}

class StageMicException implements Exception {
  StageMicException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// The phone's microphone for stage practice.
class RecordStageMic implements StageMic {
  RecordStageMic({AudioRecorder Function()? recorder}) : _make = recorder ?? AudioRecorder.new;

  /// The app-wide mic every practice sheet uses.
  static final RecordStageMic shared = RecordStageMic();

  final AudioRecorder Function() _make;
  AudioRecorder? _rec;
  StreamSubscription<Amplitude>? _amp;
  String? _path;
  String? _dir;
  bool? _perm;
  Future<void> _last = Future<void>.value();

  Future<T> _serial<T>(Future<T> Function() op) {
    final run = _last.then((_) => op(), onError: (_) => op());
    _last = run.then((_) {}, onError: (_) {});
    return run;
  }

  Future<T> _within<T>(Future<T> work, Duration limit, String what) async {
    try {
      return await work.timeout(limit);
    } on TimeoutException {
      throw StageMicException('The microphone $what took too long.');
    }
  }

  Future<void> _dropRecorder() async {
    await _amp?.cancel();
    _amp = null;
    final rec = _rec;
    _rec = null;
    if (rec == null) return;
    try {
      await rec.stop().timeout(const Duration(milliseconds: 800));
    } catch (_) {}
    try {
      await rec.dispose().timeout(const Duration(milliseconds: 800));
    } catch (_) {}
  }

  AudioRecorder _fresh() {
    final rec = _make();
    _rec = rec;
    return rec;
  }

  static const _config = RecordConfig(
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

  @override
  String? get lastPath => _path;

  @override
  Future<void> prepare() => _serial(() async {
        _dir ??= (await getTemporaryDirectory()).path;
        final rec = _rec ?? _fresh();
        try {
          _perm = await _within(rec.hasPermission(), const Duration(seconds: 4), 'permission check');
        } catch (_) {
          _perm = null;
        }
        // A warm recorder must not sit holding the mic. Permission is
        // remembered; the instance is dropped so a take gets a fresh one.
        if (identical(_rec, rec) && !await () async {
          try {
            return await rec.isRecording();
          } catch (_) {
            return false;
          }
        }()) {
          // Keep a constructed recorder around? On Android a leftover
          // instance can block the next start. Drop it; prepare already
          // did the slow work (permission, temp folder).
          try {
            await rec.dispose().timeout(const Duration(milliseconds: 800));
          } catch (_) {}
          if (identical(_rec, rec)) _rec = null;
        }
      });

  @override
  Future<bool> hasPermission() => _serial(() async {
        if (_perm == true) return true;
        final rec = _rec ?? _fresh();
        try {
          _perm = await _within(rec.hasPermission(), const Duration(seconds: 4), 'permission check');
        } catch (_) {
          _perm = false;
        }
        return _perm == true;
      });

  @override
  Future<void> start(String name, void Function(double dbfs) level) => _serial(() async {
        await _dropRecorder();
        _dir ??= (await getTemporaryDirectory()).path;
        _path = '$_dir/$name.wav';
        try {
          final f = File(_path!);
          if (await f.exists()) await f.delete();
        } catch (_) {}

        Future<void> open(AudioRecorder rec) async {
          if (_perm != true) {
            _perm = await _within(rec.hasPermission(), const Duration(seconds: 4), 'permission check');
            if (_perm != true) {
              throw StageMicException('Microphone permission is off.');
            }
          }
          await _within(rec.start(_config, path: _path!), const Duration(seconds: 6), 'start');
          await _amp?.cancel();
          _amp = rec.onAmplitudeChanged(const Duration(milliseconds: 50)).listen((a) => level(a.current));
        }

        var rec = _fresh();
        try {
          await open(rec);
        } catch (e) {
          // The phone's audio was still busy (the Player just let go of it,
          // or the previous take was still releasing): drop everything,
          // wait a beat, and try once with a brand-new recorder.
          await _dropRecorder();
          await Future<void>.delayed(const Duration(milliseconds: 200));
          rec = _fresh();
          try {
            await open(rec);
          } catch (_) {
            await _dropRecorder();
            throw e is StageMicException ? e : StageMicException('The microphone didn’t open.');
          }
        }
      });

  @override
  Future<Uint8List?> stop() => _serial(() async {
        await _amp?.cancel();
        _amp = null;
        String? out;
        final rec = _rec;
        try {
          if (rec != null) out = await rec.stop().timeout(const Duration(seconds: 2));
        } catch (_) {}
        final p = out ?? _path;
        Uint8List? bytes;
        if (p != null) {
          try {
            final f = File(p);
            if (await f.exists()) {
              final b = await f.readAsBytes();
              if (b.length > 44) bytes = b;
            }
          } catch (_) {}
        }
        // Always let the mic go: the next take gets a new recorder.
        try {
          await rec?.dispose().timeout(const Duration(milliseconds: 800));
        } catch (_) {}
        if (identical(_rec, rec)) _rec = null;
        return bytes;
      });

  @override
  Future<void> cancel() => _serial(_dropRecorder);

  /// The shared mic is never disposed as an object (the next sheet needs
  /// it); a private one is, after anything still running on it. Both
  /// release the recorder so a later start is not blocked.
  @override
  void dispose() {
    if (identical(this, shared)) {
      unawaited(cancel());
      return;
    }
    unawaited(_serial(() async {
      await _dropRecorder();
    }));
  }
}
