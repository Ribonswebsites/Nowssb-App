import 'package:flutter/foundation.dart';

import '../../data/content.dart';
import '../../data/word_audio_resolver.dart';
import '../../pronunciation/shabda/shabda_features.dart';
import '../../pronunciation/shabda/shabda_practice.dart';
import 'stage_pack.dart';

/// The recordings of every other word in the library, ready to score
/// against. A take is checked against them too, so another word said well
/// is never taken for this one (see `kLibraryLeeway`).
///
/// Worked out once per session in the background, the first time a word
/// is practised; each word then uses all of them except its own stages.
class OtherWordRecordings {
  OtherWordRecordings._();
  static final instance = OtherWordRecordings._();

  Future<Map<String, List<ShabdaFeatures>>>? _all;
  Map<String, List<ShabdaFeatures>>? _ready;

  /// Starts loading (safe to call often).
  void warmUp() => _all ??= _load()..then((m) => _ready = m, onError: (_) {});

  /// The other words' recordings for [wordKey] if they are loaded already,
  /// else empty (and loading starts): a take is never kept waiting for
  /// them; it is then scored on its own recording only, as before.
  List<ShabdaFeatures> readyFor(String wordKey) {
    warmUp();
    final all = _ready;
    if (all == null) return const [];
    return [
      for (final e in all.entries)
        if (e.key != wordKey) ...e.value,
    ];
  }

  /// The other words' recordings for [wordKey]; empty if they could not
  /// be read.
  Future<List<ShabdaFeatures>> forWord(String wordKey) async {
    warmUp();
    try {
      final all = await _all!;
      return [
        for (final e in all.entries)
          if (e.key != wordKey) ...e.value,
      ];
    } catch (_) {
      return const [];
    }
  }

  Future<Map<String, List<ShabdaFeatures>>> _load() async {
    final wavs = <String, List<Uint8List>>{};
    for (final key in ContentStore.instance.clientWordKeys) {
      final pack = StagePack.forKey(key);
      if (pack == null) continue;
      for (final s in pack.stages) {
        try {
          final b = await WordAudioResolver.instance.loadBytesIfLocal(s.reference);
          if (b != null) (wavs[key] ??= []).add(b);
        } catch (_) {}
      }
    }
    return compute(_features, wavs);
  }
}

Map<String, List<ShabdaFeatures>> _features(Map<String, List<Uint8List>> wavs) => {
      for (final e in wavs.entries) e.key: [for (final b in e.value) referenceFeatures(b)],
    };
