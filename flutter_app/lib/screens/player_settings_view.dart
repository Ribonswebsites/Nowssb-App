/// Player Settings tab, drawn dot-to-dot in the DYCp1ScDMvB style (Ribon,
/// Dec 28): "← Settings ○" header, a light + bold two-line title, a big pace
/// readout with "−/+" tiles, the ticked Voice Boost dial over a dark dome,
/// soft dark toggle tiles and the blue-rimmed stage card with its glowing
/// pill button. Every control is wired to the real persisted Player settings.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/app_haptics.dart';
import '../data/settings.dart';
import '../data/word_voice.dart';
import 'player_dycp_kit.dart';
import 'player_settings.dart';

class PlayerSettingsView extends StatefulWidget {
  const PlayerSettingsView({
    super.key,
    required this.loop,
    required this.onLoop,
    required this.shuffle,
    required this.onShuffle,
    required this.onOpenStages,
    required this.bottomInset,
    this.stageLabel,
    this.onBack,
  });

  final bool loop;
  final ValueChanged<bool> onLoop;
  final bool shuffle;
  final ValueChanged<bool> onShuffle;
  final VoidCallback onOpenStages;
  final double bottomInset;
  final String? stageLabel;

  /// Back arrow in the header (returns to the Player Home tab).
  final VoidCallback? onBack;

  @override
  State<PlayerSettingsView> createState() => _PlayerSettingsViewState();
}

class _PlayerSettingsViewState extends State<PlayerSettingsView> {
  bool _haptics = AppHaptics.soundOn;

  static const _speeds = <double>[0.75, 1.0, 1.25, 1.5];
  static const _boosts = <int>[0, 6, 12];

  @override
  void initState() {
    super.initState();
    unawaited(_loadHaptics());
  }

  Future<void> _loadHaptics() async {
    try {
      final p = await SharedPreferences.getInstance();
      AppHaptics.syncFromPrefs(p);
      if (mounted) setState(() => _haptics = AppHaptics.soundOn);
    } catch (_) {}
  }

  Future<void> _setHaptics(bool on) async {
    setState(() => _haptics = on);
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(AppHaptics.soundPrefKey, on ? 'on' : 'off');
      AppHaptics.syncFromPrefs(p);
    } catch (_) {}
    if (on) AppHaptics.selection();
  }

  Future<void> _setSpeed(double v) async {
    AppHaptics.selection();
    await Settings.instance.setSpeed(v);
    await WordVoice.instance.setSpeed(v);
  }

  void _setBoost(int v) {
    AppHaptics.selection();
    unawaited(Settings.instance.setVoiceBoost(v));
    unawaited(WordVoice.instance.applyBoost(v));
  }

  void _stepBoost(int current, int by) {
    final idx = _boosts.indexOf(current);
    final next = (idx + by).clamp(0, _boosts.length - 1);
    if (next != idx) _setBoost(_boosts[next]);
  }

  void _cycleBoost(int current) {
    final idx = _boosts.indexOf(current);
    _setBoost(_boosts[(idx + 1) % _boosts.length]);
  }

  static String _speedText(double v) {
    if (v == 0.75 || v == 1.25) return '${v.toStringAsFixed(2)}x';
    return '${v.toStringAsFixed(1)}x';
  }

  static String _stageDigits(String? label) {
    if (label == null || label.isEmpty) return '1';
    final match = RegExp(r'\d+').firstMatch(label);
    return match?.group(0) ?? '1';
  }

  void _openFullSettings(BuildContext context) {
    AppHaptics.selection();
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const PlayerSettingsScreen()),
    );
  }

  Widget _toggleTile(String label, bool value, Key key, ValueChanged<bool> onChanged) {
    return DycpTile(
      key: key,
      height: 96,
      radius: 30,
      padding: const EdgeInsets.fromLTRB(18, 14, 14, 14),
      semanticLabel: label,
      selected: value,
      onTap: () => onChanged(!value),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: dycpText(14, weight: FontWeight.w400)),
          const Spacer(),
          Row(
            children: [
              Expanded(
                child: Text(value ? 'On' : 'Off',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: dycpText(13, weight: FontWeight.w300, color: kDycpMuted)),
              ),
              DycpToggle(value: value, onChanged: onChanged),
            ],
          ),
        ],
      ),
    );
  }

  Widget _valueTile(String label, String value, Key key, IconData icon, VoidCallback onTap) {
    return DycpTile(
      key: key,
      height: 96,
      radius: 30,
      padding: const EdgeInsets.fromLTRB(18, 14, 14, 14),
      semanticLabel: '$label $value',
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: dycpText(14, weight: FontWeight.w400)),
          const Spacer(),
          Row(
            children: [
              Expanded(
                child: Text(value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: dycpText(13, weight: FontWeight.w300, color: kDycpMuted)),
              ),
              Icon(icon, size: 20, color: kDycpInk),
            ],
          ),
        ],
      ),
    );
  }

  Widget _pair(Widget a, Widget b) => Row(
        children: [Expanded(child: a), const SizedBox(width: 12), Expanded(child: b)],
      );

  @override
  Widget build(BuildContext context) {
    final s = Settings.instance;
    final bottomPad = widget.bottomInset + MediaQuery.paddingOf(context).bottom + 36;
    return KeyedSubtree(
      key: const ValueKey('player-suite-settings'),
      child: DycpBackdrop(
        child: SafeArea(
          bottom: false,
          child: ListenableBuilder(
            listenable: s,
            builder: (context, _) {
              final speed = _speeds.reduce(
                (a, b) => (a - s.speed).abs() < (b - s.speed).abs() ? a : b,
              );
              final speedIdx = _speeds.indexOf(speed).clamp(0, _speeds.length - 1);
              final boost = _boosts.contains(s.voiceBoost) ? s.voiceBoost : 0;
              final boostIdx = _boosts.indexOf(boost);
              final stageDigits = _stageDigits(widget.stageLabel);
              return Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(22, 4, 22, bottomPad),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        DycpHeader(
                          title: 'Settings',
                          onBack: widget.onBack,
                          backKey: const ValueKey('player-suite-settings-back'),
                          trailing: DycpRingButton(
                            key: const ValueKey('player-suite-more-top'),
                            label: 'All settings',
                            onTap: () => _openFullSettings(context),
                          ),
                        ),
                        const SizedBox(height: 22),
                        const DycpHeroTitle(light: 'Tune your', bold: 'Player sound'),
                        const SizedBox(height: 30),
                        // ── Pace readout (the reel's "04:00") ─────────────
                        Center(
                          child: FittedBox(
                            child: Text(
                              _speedText(speed),
                              key: const ValueKey('player-suite-pace-readout'),
                              style: dycpText(60, weight: FontWeight.w400, height: 1, letterSpacing: 1),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'How fast each word is spoken.\nPick a pace, or step it down and up.',
                          textAlign: TextAlign.center,
                          style: dycpText(12.5, weight: FontWeight.w300, color: kDycpMuted, height: 1.45),
                        ),
                        const SizedBox(height: 20),
                        _pair(
                          DycpTile(
                            key: const ValueKey('player-suite-pace-down'),
                            height: 74,
                            radius: 34,
                            semanticLabel: 'Slower pace',
                            onTap: () {
                              if (speedIdx > 0) unawaited(_setSpeed(_speeds[speedIdx - 1]));
                            },
                            child: Center(
                              child: Text('−0.25x', maxLines: 1, style: dycpText(14, weight: FontWeight.w300)),
                            ),
                          ),
                          DycpTile(
                            key: const ValueKey('player-suite-pace-up'),
                            height: 74,
                            radius: 34,
                            semanticLabel: 'Faster pace',
                            onTap: () {
                              if (speedIdx < _speeds.length - 1) {
                                unawaited(_setSpeed(_speeds[speedIdx + 1]));
                              }
                            },
                            child: Center(
                              child: Text('+0.25x', maxLines: 1, style: dycpText(14, weight: FontWeight.w300)),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            for (var i = 0; i < _speeds.length; i++)
                              Expanded(
                                child: Semantics(
                                  button: true,
                                  selected: i == speedIdx,
                                  label: 'Pace ${_speedText(_speeds[i])}',
                                  child: GestureDetector(
                                    key: ValueKey('player-suite-speed-${_speeds[i]}'),
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () => unawaited(_setSpeed(_speeds[i])),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 8),
                                      child: Column(
                                        children: [
                                          FittedBox(
                                            child: Text(
                                              _speedText(_speeds[i]),
                                              style: dycpText(
                                                15,
                                                weight: i == speedIdx ? FontWeight.w500 : FontWeight.w300,
                                                color: i == speedIdx ? kDycpInk : kDycpFaint,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          AnimatedContainer(
                                            duration: const Duration(milliseconds: 200),
                                            width: i == speedIdx ? 5 : 3,
                                            height: i == speedIdx ? 5 : 3,
                                            decoration: BoxDecoration(
                                              color: i == speedIdx ? kDycpInk : kDycpFaint,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 30),
                        // ── Voice Boost dial (the reel's "Intensity") ─────
                        Text('Voice Boost', textAlign: TextAlign.center, style: dycpText(17)),
                        const SizedBox(height: 14),
                        DycpDial(
                          value: '$boost',
                          unit: 'dB',
                          leftLabel: '${_boosts.first}',
                          rightLabel: '${_boosts.last}',
                          valueKey: const ValueKey('player-suite-boost-card'),
                          leftKey: const ValueKey('player-suite-boost-0'),
                          rightKey: const ValueKey('player-suite-boost-12'),
                          prevKey: const ValueKey('player-suite-boost-down'),
                          nextKey: const ValueKey('player-suite-boost-up'),
                          onValueTap: () => _cycleBoost(boost),
                          onLeft: () => _setBoost(_boosts.first),
                          onRight: () => _setBoost(_boosts.last),
                          onPrev: () => _stepBoost(boost, -1),
                          onNext: () => _stepBoost(boost, 1),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          boostIdx == 0
                              ? 'The teacher\'s voice plays as recorded.'
                              : 'The teacher\'s voice plays $boost dB louder.',
                          textAlign: TextAlign.center,
                          style: dycpText(12.5, weight: FontWeight.w300, color: kDycpMuted),
                        ),
                        const SizedBox(height: 30),
                        // ── Playback tiles (the reel's "Scan / Off ⬤") ────
                        Text('Playback', textAlign: TextAlign.center, style: dycpText(17)),
                        const SizedBox(height: 16),
                        _pair(
                          _toggleTile('Repeat word', widget.loop, const ValueKey('player-suite-repeat'), (v) {
                            AppHaptics.selection();
                            widget.onLoop(v);
                          }),
                          _toggleTile('Shuffle', widget.shuffle, const ValueKey('player-suite-shuffle'), (v) {
                            AppHaptics.selection();
                            widget.onShuffle(v);
                          }),
                        ),
                        const SizedBox(height: 12),
                        _pair(
                          _toggleTile('Stage music', s.stageMusic, const ValueKey('player-suite-stage-music'), (v) {
                            AppHaptics.selection();
                            unawaited(s.setStageMusic(v));
                          }),
                          _toggleTile('Captions', s.playerCaptions, const ValueKey('player-suite-captions'), (v) {
                            AppHaptics.selection();
                            unawaited(s.setPlayerCaptions(v));
                          }),
                        ),
                        const SizedBox(height: 12),
                        _pair(
                          _toggleTile('Haptics', _haptics, const ValueKey('player-suite-haptics'), (v) => unawaited(_setHaptics(v))),
                          _valueTile('Sleep timer', s.sleepTimer, const ValueKey('player-suite-more'), Icons.timer_outlined,
                              () => _openFullSettings(context)),
                        ),
                        const SizedBox(height: 30),
                        // ── Stage card (the reel's "Daily Goal") ───────────
                        DycpGlowCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text('Stage', textAlign: TextAlign.center, style: dycpText(17)),
                              const SizedBox(height: 18),
                              DycpGoalVisual(
                                height: 140,
                                lens: DycpLens(
                                  size: 90,
                                  child: Padding(
                                    padding: const EdgeInsets.all(14),
                                    child: FittedBox(
                                      child: Text(stageDigits, style: dycpText(30, weight: FontWeight.w400)),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 18),
                              Text(
                                widget.stageLabel == null
                                    ? 'Choose a stage to play\nwith this word'
                                    : 'Playing ${widget.stageLabel}.\nTap below to pick another stage.',
                                textAlign: TextAlign.center,
                                style: dycpText(12.5, weight: FontWeight.w300, color: kDycpMuted, height: 1.45),
                              ),
                              const SizedBox(height: 22),
                              Row(
                                children: [
                                  DycpCircleButton(
                                    key: const ValueKey('player-suite-settings-all'),
                                    icon: Icons.tune_rounded,
                                    label: 'All settings',
                                    onTap: () => _openFullSettings(context),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: DycpGlowButton(
                                      key: const ValueKey('player-suite-stage'),
                                      label: 'Choose stage',
                                      onTap: () {
                                        AppHaptics.selection();
                                        widget.onOpenStages();
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  DycpCircleButton(
                                    key: const ValueKey('player-suite-settings-timer'),
                                    icon: Icons.timer_outlined,
                                    label: 'Sleep timer',
                                    onTap: () => _openFullSettings(context),
                                  ),
                                ],
                              ),
                            ],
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
      ),
    );
  }
}
