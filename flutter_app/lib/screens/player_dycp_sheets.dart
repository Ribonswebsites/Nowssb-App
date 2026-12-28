/// The Player's DYCp1ScDMvB sheets (Ribon, Dec 28): Library / Up next,
/// Stage & Sound, and Meaning. Each is the reel's dark dotted canvas with the
/// blue edge glow, the "← Title ○" header, light + bold titles, soft dark
/// tiles, the ticked dial and the glowing blue pill. All of them close on an
/// outside tap, a swipe down on the handle, or back.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/app_haptics.dart';
import '../data/models.dart';
import '../data/settings.dart';
import 'music_picker_sheet.dart' show kMusicBeds;
import 'player_dycp_kit.dart';

/// Opens [child] as a bottom DYCp sheet (outside tap / back close it).
Future<void> showDycpSheet(BuildContext context, Widget child) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close',
    barrierColor: const Color(0x99000000),
    transitionDuration: const Duration(milliseconds: 300),
    pageBuilder: (ctx, _, __) => child,
    transitionBuilder: (ctx, anim, _, child) {
      final c = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
      return SlideTransition(
        position: Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero).animate(c),
        child: child,
      );
    },
  );
}

/// The sheet body: rounded dotted canvas with the blue rim, a grab handle
/// (tap or swipe down to close) and [child] below it.
class DycpSheetFrame extends StatefulWidget {
  const DycpSheetFrame({
    super.key,
    required this.child,
    this.heightFactor = .9,
    this.maxHeight = 760,
    this.handleKey,
    this.frameKey,
  });

  final Widget child;
  final double heightFactor;
  final double maxHeight;
  final Key? handleKey;
  final Key? frameKey;

  @override
  State<DycpSheetFrame> createState() => _DycpSheetFrameState();
}

class _DycpSheetFrameState extends State<DycpSheetFrame> {
  double _drag = 0;
  bool _closing = false;

  void _close() {
    if (_closing || !mounted) return;
    _closing = true;
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final h = math.min(media.size.height * widget.heightFactor, widget.maxHeight);
    return Align(
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: EdgeInsets.fromLTRB(10, 0, 10, 10 + media.padding.bottom),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 560, maxHeight: h),
          child: Material(
            color: Colors.transparent,
            child: Container(
              key: widget.frameKey,
              height: h,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(40),
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x2EFFFFFF), Color(0x8C2A6BB3), kDycpBlue],
                  stops: [0, .6, 1],
                ),
                boxShadow: [BoxShadow(color: kDycpBlue.withOpacity(.28), blurRadius: 30)],
              ),
              padding: const EdgeInsets.all(1.3),
              child: DycpBackdrop(
                radius: BorderRadius.circular(38.7),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    GestureDetector(
                      key: widget.handleKey,
                      behavior: HitTestBehavior.opaque,
                      onTap: _close,
                      onVerticalDragStart: (_) => _drag = 0,
                      onVerticalDragUpdate: (d) => _drag += d.delta.dy,
                      onVerticalDragEnd: (d) {
                        if ((d.primaryVelocity ?? 0) > 160 || _drag > 50) _close();
                      },
                      child: SizedBox(
                        height: 22,
                        child: Center(
                          child: Container(
                            width: 38,
                            height: 4,
                            decoration: BoxDecoration(
                              color: const Color(0x52FFFFFF),
                              borderRadius: BorderRadius.circular(99),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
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
                        child: widget.child,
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

// ═══════════════════════════════════════════════════════════════════════
// Library / Up next
// ═══════════════════════════════════════════════════════════════════════

class PlayerDycpLibrarySheet extends StatelessWidget {
  const PlayerDycpLibrarySheet({
    super.key,
    required this.label,
    required this.words,
    required this.currentKey,
    required this.playing,
    required this.onPlay,
    required this.onOpenSoundLibrary,
    required this.subtitleFor,
    required this.artFor,
    this.minutes = const {},
  });

  final String label;
  final List<Word> words;
  final Map<String, int> minutes;
  final String? currentKey;
  final bool playing;
  final ValueChanged<Word> onPlay;
  final VoidCallback onOpenSoundLibrary;
  final String Function(Word) subtitleFor;
  final String Function(Word, int) artFor;

  @override
  Widget build(BuildContext context) {
    final at = words.indexWhere((w) => w.key == currentKey);
    final current = at >= 0 ? words[at] : (words.isEmpty ? null : words.first);
    final pos = at >= 0 ? at + 1 : (words.isEmpty ? 0 : 1);
    return DycpSheetFrame(
      frameKey: const ValueKey('routine-upnext-sheet'),
      handleKey: const ValueKey('queue-grab-handle'),
      child: CustomScrollView(
        key: const ValueKey('routine-upnext-list'),
        physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                DycpHeader(
                  title: 'Library',
                  onBack: () => Navigator.of(context).maybePop(),
                  backKey: const ValueKey('routine-upnext-back'),
                  trailing: Semantics(
                    button: true,
                    label: 'Sound Library',
                    child: GestureDetector(
                      key: const ValueKey('routine-upnext-sound-library'),
                      behavior: HitTestBehavior.opaque,
                      onTap: onOpenSoundLibrary,
                      child: const SizedBox(
                        width: 44,
                        height: 44,
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: Icon(Icons.library_music_outlined, size: 21, color: kDycpInk),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                DycpHeroTitle(light: 'Up next in', bold: label.isEmpty ? 'your routine' : label, size: 30),
                const SizedBox(height: 22),
                if (current != null) ...[
                  DycpGoalVisual(
                    height: 132,
                    lens: DycpLens(
                      size: 84,
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: FittedBox(
                          child: Text('$pos/${words.length}', style: dycpText(26, weight: FontWeight.w400)),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Word $pos of ${words.length} · ${current.word}\nTap any word to play it',
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: dycpText(12.5, weight: FontWeight.w300, color: kDycpMuted, height: 1.45),
                  ),
                  const SizedBox(height: 20),
                ],
              ]),
            ),
          ),
          if (words.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(28, 40, 28, 40),
                child: Text(
                  'No words for today yet. Add words to your routine.',
                  textAlign: TextAlign.center,
                  style: dycpText(14, weight: FontWeight.w300, color: kDycpMuted),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  childCount: words.length,
                  (context, i) {
                    final w = words[i];
                    final isCurrent = w.key == currentKey;
                    final mins = minutes[w.key];
                    final sub = mins == null ? subtitleFor(w) : '$mins min  ·  ${subtitleFor(w)}';
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: DycpTile(
                        key: ValueKey('routine-upnext-row-$i'),
                        height: 76,
                        radius: 30,
                        selected: isCurrent,
                        semanticLabel: 'Play ${w.word}',
                        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                        onTap: () => onPlay(w),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 52,
                              height: 52,
                              child: DycpLens(
                                size: 52,
                                underGlow: isCurrent ? null : const Color(0x00000000),
                                child: Text((i + 1).toString().padLeft(2, '0'),
                                    style: dycpText(14, weight: isCurrent ? FontWeight.w500 : FontWeight.w300)),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(w.word,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: dycpText(15.5, weight: isCurrent ? FontWeight.w600 : FontWeight.w400)),
                                  const SizedBox(height: 2),
                                  Text(sub,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: dycpText(12, weight: FontWeight.w300, color: kDycpMuted)),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            if (isCurrent && playing)
                              const SizedBox(
                                width: 44,
                                height: 44,
                                child: Icon(Icons.graphic_eq_rounded, size: 20, color: kDycpInk),
                              )
                            else
                              const IgnorePointer(
                                child: DycpCircleButton(icon: Icons.play_arrow_rounded, size: 44, iconSize: 20),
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
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// Stage & Sound
// ═══════════════════════════════════════════════════════════════════════

class PlayerDycpStageSoundSheet extends StatefulWidget {
  const PlayerDycpStageSoundSheet({
    super.key,
    required this.stages,
    required this.currentStage,
    required this.onSelectStage,
    required this.volume,
    required this.onVolumeChanged,
    this.onOpenAllStages,
  });

  final List<int> stages;
  final int? currentStage;
  final ValueChanged<int> onSelectStage;
  final double volume;
  final ValueChanged<double> onVolumeChanged;
  final VoidCallback? onOpenAllStages;

  @override
  State<PlayerDycpStageSoundSheet> createState() => _PlayerDycpStageSoundSheetState();
}

class _PlayerDycpStageSoundSheetState extends State<PlayerDycpStageSoundSheet> {
  late double _volume = widget.volume.clamp(0.0, 1.0);
  late int _stage = widget.currentStage ?? (widget.stages.isEmpty ? 1 : widget.stages.first);

  List<int> get _stages => widget.stages.isEmpty ? const [1] : widget.stages;

  void _setVolume(double v) {
    final next = (v * 10).round() / 10;
    AppHaptics.selection();
    setState(() => _volume = next.clamp(0.0, 1.0));
    widget.onVolumeChanged(_volume);
  }

  void _pickStage(int n) {
    if (!_stages.contains(n)) return;
    AppHaptics.selection();
    setState(() => _stage = n);
    widget.onSelectStage(n);
  }

  void _stepStage(int by) {
    final i = _stages.indexOf(_stage);
    final next = (i + by).clamp(0, _stages.length - 1);
    _pickStage(_stages[next]);
  }

  Future<void> _pickBed(String id) async {
    AppHaptics.selection();
    await Settings.instance.setStageBed(id);
    if (!mounted) return;
    setState(() {});
    widget.onSelectStage(_stage);
  }

  @override
  Widget build(BuildContext context) {
    final s = Settings.instance;
    final bed = s.stageMusic ? s.stageBed : 'voice';
    final pct = (_volume * 100).round();
    return DycpSheetFrame(
      frameKey: const ValueKey('player-stage-sound-sheet'),
      handleKey: const ValueKey('player-stage-sound-handle'),
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DycpHeader(
              title: 'Stage & Sound',
              onBack: () => Navigator.of(context).maybePop(),
              backKey: const ValueKey('player-stage-sound-back'),
            ),
            const SizedBox(height: 14),
            const DycpHeroTitle(light: 'Shape your', bold: 'stage & sound', size: 30),
            const SizedBox(height: 26),
            Center(
              child: FittedBox(
                child: Text('$pct%',
                    key: const ValueKey('player-stage-sound-volume'),
                    style: dycpText(58, weight: FontWeight.w400, height: 1, letterSpacing: 1)),
              ),
            ),
            const SizedBox(height: 10),
            Text('Player volume. Step it down or up.',
                textAlign: TextAlign.center,
                style: dycpText(12.5, weight: FontWeight.w300, color: kDycpMuted)),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: DycpTile(
                    key: const ValueKey('player-stage-sound-vol-down'),
                    height: 72,
                    radius: 34,
                    semanticLabel: 'Volume down',
                    onTap: () => _setVolume(_volume - .1),
                    child: Center(child: Text('−10%', maxLines: 1, style: dycpText(14, weight: FontWeight.w300))),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DycpTile(
                    key: const ValueKey('player-stage-sound-vol-up'),
                    height: 72,
                    radius: 34,
                    semanticLabel: 'Volume up',
                    onTap: () => _setVolume(_volume + .1),
                    child: Center(child: Text('+10%', maxLines: 1, style: dycpText(14, weight: FontWeight.w300))),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 30),
            Text('Stage', textAlign: TextAlign.center, style: dycpText(17)),
            const SizedBox(height: 14),
            DycpDial(
              value: '$_stage',
              leftLabel: '${_stages.first}',
              rightLabel: '${_stages.last}',
              valueKey: const ValueKey('player-stage-sound-stage'),
              leftKey: const ValueKey('player-stage-sound-first'),
              rightKey: const ValueKey('player-stage-sound-last'),
              prevKey: const ValueKey('player-stage-sound-prev'),
              nextKey: const ValueKey('player-stage-sound-next'),
              onValueTap: () => _pickStage(_stage),
              onLeft: () => _pickStage(_stages.first),
              onRight: () => _pickStage(_stages.last),
              onPrev: () => _stepStage(-1),
              onNext: () => _stepStage(1),
            ),
            const SizedBox(height: 28),
            Text('Sound bed', textAlign: TextAlign.center, style: dycpText(17)),
            const SizedBox(height: 16),
            for (var i = 0; i < kMusicBeds.length; i += 2) ...[
              Row(
                children: [
                  for (var j = i; j < i + 2; j++) ...[
                    if (j > i) const SizedBox(width: 12),
                    Expanded(
                      child: j >= kMusicBeds.length
                          ? const SizedBox.shrink()
                          : _bedTile(kMusicBeds[j].id, kMusicBeds[j].name, kMusicBeds[j].line, bed == kMusicBeds[j].id),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 12),
            ],
            if (widget.onOpenAllStages != null) ...[
              const SizedBox(height: 14),
              DycpGlowButton(
                key: const ValueKey('player-stage-sound-all-stages'),
                label: 'All stages',
                onTap: () {
                  Navigator.of(context).maybePop();
                  widget.onOpenAllStages!();
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _bedTile(String id, String name, String line, bool selected) {
    return DycpTile(
      key: ValueKey('player-stage-sound-bed-$id'),
      height: 92,
      radius: 28,
      selected: selected,
      semanticLabel: name,
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
      onTap: () => unawaited(_pickBed(id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: dycpText(14, weight: selected ? FontWeight.w500 : FontWeight.w400)),
              ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? Colors.white : const Color(0x24FFFFFF),
                  boxShadow: selected ? [BoxShadow(color: kDycpBlue.withOpacity(.8), blurRadius: 10)] : null,
                ),
              ),
            ],
          ),
          const Spacer(),
          Text(line,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: dycpText(12, weight: FontWeight.w300, color: kDycpMuted)),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// Meaning
// ═══════════════════════════════════════════════════════════════════════

class PlayerDycpMeaningSheet extends StatelessWidget {
  const PlayerDycpMeaningSheet({
    super.key,
    required this.word,
    required this.title,
    required this.onPracticeLive,
    this.onListen,
    this.onOpenNotes,
    this.art = '',
  });

  final Word? word;
  final String title;
  final String art;
  final VoidCallback onPracticeLive;
  final VoidCallback? onListen;
  final VoidCallback? onOpenNotes;

  @override
  Widget build(BuildContext context) {
    final w = word;
    final meaning = (w?.meaning ?? '').trim();
    final extra = <String>[
      for (final m in w?.meanings ?? const <String>[])
        if (m.trim().isNotEmpty && m.trim() != meaning) m.trim(),
    ].take(3).toList();
    final deva = (w?.deva ?? '').trim();
    final translit = (w?.translit ?? '').trim();
    return DycpSheetFrame(
      frameKey: const ValueKey('player-meaning-sheet'),
      handleKey: const ValueKey('player-meaning-handle'),
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DycpHeader(
              title: 'Meaning',
              onBack: () => Navigator.of(context).maybePop(),
              backKey: const ValueKey('player-meaning-back'),
              trailing: onOpenNotes == null
                  ? null
                  : DycpRingButton(
                      key: const ValueKey('player-meaning-notes'),
                      label: 'My notes',
                      onTap: () {
                        Navigator.of(context).maybePop();
                        onOpenNotes!();
                      },
                    ),
            ),
            const SizedBox(height: 14),
            DycpHeroTitle(light: 'The meaning of', bold: title, size: 30),
            const SizedBox(height: 22),
            DycpGlowCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(translit.isEmpty ? title : translit,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: dycpText(17)),
                  const SizedBox(height: 16),
                  DycpGoalVisual(
                    height: 132,
                    lens: DycpLens(
                      size: 84,
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: FittedBox(
                          child: Text(deva.isEmpty ? title.characters.take(2).toString() : deva,
                              style: const TextStyle(color: kDycpInk, fontSize: 26)),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    meaning.isEmpty ? 'A word to listen to and say.' : meaning,
                    key: const ValueKey('player-meaning-text'),
                    textAlign: TextAlign.center,
                    style: dycpText(13.5, weight: FontWeight.w300, color: const Color(0xC7FFFFFF), height: 1.5),
                  ),
                  if (extra.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    for (final m in extra)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: DycpTile(
                          radius: 24,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          child: Text(m,
                              textAlign: TextAlign.center,
                              style: dycpText(12.5, weight: FontWeight.w300, color: kDycpMuted)),
                        ),
                      ),
                  ],
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      DycpCircleButton(
                        key: const ValueKey('player-meaning-listen'),
                        icon: Icons.volume_up_outlined,
                        label: 'Listen',
                        onTap: onListen,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DycpGlowButton(
                          key: const ValueKey('player-meaning-practice'),
                          label: 'Practice live',
                          onTap: () {
                            Navigator.of(context).maybePop();
                            onPracticeLive();
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      DycpCircleButton(
                        key: const ValueKey('player-meaning-notes-btn'),
                        icon: Icons.edit_note_rounded,
                        label: 'My notes',
                        onTap: onOpenNotes == null
                            ? null
                            : () {
                                Navigator.of(context).maybePop();
                                onOpenNotes!();
                              },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
