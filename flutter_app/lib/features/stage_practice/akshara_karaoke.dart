// The word in Devanagari with the akshara being voiced lit up, in step with
// the teacher's recording as it plays. Timings come from the recording
// (tool/audio/akshara_times.py → "akshara" on each practice stage).
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../data/word_devanagari.dart';
import '../../data/word_voice.dart';
import 'stage_pack.dart';

const kDevaFontFallback = ['Noto Sans Devanagari', 'NotoSansDevanagari'];

const _virama = 0x094D;

/// Splits Devanagari into aksharas: a consonant with any virama-joined
/// consonants and its vowel signs, or an independent vowel.
List<String> devaAksharas(String s) {
  final out = <String>[];
  for (final r in s.runes) {
    if (r == 0x20) continue;
    final ch = String.fromCharCode(r);
    final dependent = (r >= 0x093A && r <= 0x094F) ||
        (r >= 0x0900 && r <= 0x0903) ||
        (r >= 0x0955 && r <= 0x0957) ||
        (r >= 0x0962 && r <= 0x0963);
    if (out.isNotEmpty && (dependent || out.last.runes.last == _virama)) {
      out[out.length - 1] += ch;
    } else {
      out.add(ch);
    }
  }
  return out;
}

/// The hyphen between two parts of a word is written but has its own timing
/// in only some recordings. When the recording's timings leave the hyphens
/// out, each hyphen stays with the akshara before it.
List<String> _timedAksharas(String s, int timingCount) {
  final parts = devaAksharas(s);
  if (parts.length == timingCount || !s.contains('-')) return parts;
  final merged = <String>[];
  for (final p in parts) {
    if (p == '-' && merged.isNotEmpty) {
      merged[merged.length - 1] += p;
    } else {
      merged.add(p);
    }
  }
  return merged.length == timingCount ? merged : parts;
}

/// Seconds the voice starts at in [asset]: the music versions put 2.5 s of
/// music before the teacher's voice.
double voiceOffsetFor(String? asset) =>
    asset != null && RegExp(r'_music\d?\.m4a$').hasMatch(asset) ? 2.5 : 0;

/// Which akshara is being voiced at [pos] seconds into [asset], or -1.
int aksharaAt(List<List<double>> times, double pos, String? asset) {
  final t = pos - voiceOffsetFor(asset);
  for (var i = 0; i < times.length; i++) {
    if (t >= times[i][0] && t < times[i][1]) return i;
  }
  return -1;
}

/// True when [stage] has Devanagari and timings to light up.
bool hasKaraoke(PackStage? stage, String fallbackDeva) {
  if (stage == null) return false;
  final deva = stage.deva.isNotEmpty ? stage.deva : fallbackDeva;
  return deva.isNotEmpty &&
      stage.akshara.length ==
          _timedAksharas(deva, stage.akshara.length).length;
}

class AksharaKaraoke extends StatelessWidget {
  const AksharaKaraoke({
    super.key,
    required this.deva,
    required this.times,
    this.size = 34,
    this.english,
    this.onlyWhilePlaying = false,
    this.clock,
    this.lineStyle,
    this.stage,
  });

  /// Keeps the surrounding line's own typography; null keeps the original look.
  final TextStyle? lineStyle;

  /// When set, only this stage's own recordings light the letters.
  final PackStage? stage;

  /// Drives the light instead of the teacher's recording: seconds into the
  /// stage's timings (no music lead-in). Practice uses it to follow the
  /// user's own voice while they say the word.
  final ValueListenable<Duration?>? clock;

  final String deva;
  final List<List<double>> times;
  final double size;
  final String? english;

  /// Hidden (zero size) unless a recording is playing.
  final bool onlyWhilePlaying;

  @override
  Widget build(BuildContext context) {
    final parts = _timedAksharas(deva, times.length);
    final voice = WordVoice.instance;
    return ValueListenableBuilder<Duration?>(
      valueListenable: clock ?? voice.position,
      builder: (_, pos, __) {
        final st = stage;
        final asset = voice.currentAsset;
        final ours = st == null ||
            clock != null ||
            (asset != null &&
                (asset == st.audio ||
                    (st.music.isNotEmpty &&
                        RegExp(r'_music\d?\.m4a$').hasMatch(asset) &&
                        asset.replaceFirst(RegExp(r'_music\d?\.m4a$'), '') ==
                            st.music.replaceFirst(
                                RegExp(r'_music\d?\.m4a$'), ''))));
        final playing = pos != null && ours;
        if (onlyWhilePlaying && !playing)
          return const SizedBox.shrink(key: ValueKey('akshara-hidden'));
        final on = playing && times.length == parts.length
            ? aksharaAt(times, pos.inMilliseconds / 1000,
                clock != null ? null : voice.currentAsset)
            : -1;
        final base = DefaultTextStyle.of(context).style;
        // Keep the client's spaces between words; they are not timed aksharas.
        final shown = lineStyle == null ? parts : _withSpaces(deva, parts);
        final line = lineStyle;
        return Column(
            key: const ValueKey('akshara-karaoke'),
            mainAxisSize: MainAxisSize.min,
            children: [
              // A long word (five letters or more) shrinks to fit the width instead of overflowing.
              FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    for (var i = 0; i < parts.length; i++)
                      AnimatedDefaultTextStyle(
                        key: ValueKey(i == on ? 'akshara-on-$i' : 'akshara-$i'),
                        duration: const Duration(milliseconds: 140),
                        curve: Curves.easeOut,
                        style: base
                            .merge(line ??
                                TextStyle(
                                    fontSize: size,
                                    height: 1.25,
                                    fontWeight: FontWeight.w600))
                            .merge(TextStyle(
                              fontFamilyFallback: [
                                ...?line?.fontFamilyFallback,
                                for (final f in kDevaFontFallback)
                                  if (!(line?.fontFamilyFallback ??
                                          const <String>[])
                                      .contains(f))
                                    f,
                              ],
                              color: !playing
                                  ? (line?.color ?? const Color(0xF2FFFFFF))
                                  : (i == on
                                      ? Colors.white
                                      : const Color(0x59FFFFFF)),
                              shadows: i == on
                                  ? const [
                                      Shadow(
                                          color: Color(0xCCFFFFFF),
                                          blurRadius: 14),
                                      Shadow(
                                          color: Color(0x66FFFFFF),
                                          blurRadius: 28),
                                    ]
                                  : const [],
                            )),
                        child:
                            Text(shown[i], maxLines: line == null ? null : 1),
                      ),
                  ])),
              if (english != null && english!.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(english!,
                    key: const ValueKey('akshara-english'),
                    style: const TextStyle(
                        color: Color(0xB3FFFFFF),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 2.2)),
              ],
            ]);
      },
    );
  }
}

List<String> _withSpaces(String deva, List<String> parts) {
  if (!deva.contains(' ') || parts.isEmpty) return parts;
  final out = <String>[];
  var at = 0;
  var pending = '';
  for (final part in parts) {
    final b = StringBuffer(pending);
    pending = '';
    var got = '';
    while (at < deva.length && got.length < part.length) {
      final c = deva[at++];
      b.write(c);
      if (c != ' ') got += c;
    }
    while (at < deva.length && deva[at] == ' ') {
      pending += deva[at++];
    }
    out.add(b.toString() + pending);
    pending = '';
  }
  return out;
}

/// The selected stage's client spelling, directly below the English word.
class StageDevaLine extends StatelessWidget {
  const StageDevaLine({
    super.key,
    required this.stage,
    required this.style,
    this.fallback = '',
    this.voiceClock,
  });

  StageDevaLine.forWord({
    Key? key,
    required Word word,
    required int stageNumber,
    required TextStyle style,
  }) : this(
          key: key,
          stage: _stageOf(StagePack.forWord(word), stageNumber),
          fallback: wordDevanagari(word) ?? '',
          style: style,
        );

  final PackStage? stage;
  final String fallback;
  final TextStyle style;

  /// Practice: follows the user's own voice while they speak.
  final ValueListenable<Duration?>? voiceClock;

  static PackStage? _stageOf(StagePack? pack, int n) {
    if (pack == null) return null;
    for (final s in pack.stages) {
      if (s.number == n) return s;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final st = stage;
    final own = st != null && st.deva.isNotEmpty;
    final deva = own ? st.deva : fallback;
    if (deva.isEmpty) return const SizedBox.shrink();
    final times = st != null && hasKaraoke(st, fallback)
        ? st.akshara
        : const <List<double>>[];
    Widget karaoke(bool said) => Semantics(
          label: deva,
          excludeSemantics: true,
          child: AksharaKaraoke(
            key: ValueKey(said ? 'stage-deva-voice' : 'stage-deva-recording'),
            deva: deva,
            times: times,
            size: style.fontSize ?? 20,
            lineStyle: style,
            stage: st,
            clock: said ? voiceClock : null,
          ),
        );
    final clock = voiceClock;
    if (clock == null) return karaoke(false);
    return ValueListenableBuilder<Duration?>(
      valueListenable: clock,
      builder: (_, said, __) => karaoke(said != null),
    );
  }
}
