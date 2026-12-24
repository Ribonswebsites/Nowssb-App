/// The Player's own tab suite (Ribon, Dec 24): the dark DhDj3aHDZyu iOS 26
/// Liquid Glass Player / Home / Live / Settings tabs live inside the Player,
/// switched by a floating Liquid Glass dock. Not an app theme.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/app_haptics.dart';
import '../data/settings.dart';
import '../data/word_voice.dart';
import 'player_settings.dart';
import 'sotto/sotto_kit.dart';

/// Height the floating dock takes at the bottom of the Player.
const double kPlayerSuiteDockSpace = 78;

class PlayerSuiteDock extends StatelessWidget {
  const PlayerSuiteDock({super.key, required this.active, required this.onSelect});

  final int active;
  final ValueChanged<int> onSelect;

  static const _items = <(IconData, String)>[
    (Icons.play_circle_outline_rounded, 'Player'),
    (Icons.home_rounded, 'Home'),
    (Icons.graphic_eq_rounded, 'Live'),
    (Icons.tune_rounded, 'Settings'),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(22, 0, 22, 10),
      child: LiquidGlassSurface(
        key: const ValueKey('player-suite-dock'),
        radius: 999,
        blur: 28,
        tint: const Color(0x73121418),
        sheenOpacity: 0.18,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
        child: SizedBox(
          height: 50,
          child: Row(
            children: [
              for (var i = 0; i < _items.length; i++)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: active == i,
                    label: _items[i].$2,
                    child: GestureDetector(
                      key: ValueKey('player-suite-tab-${_items[i].$2.toLowerCase()}'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        if (active != i) AppHaptics.selection();
                        onSelect(i);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutCubic,
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          color: active == i ? const Color(0x2EFFFFFF) : Colors.transparent,
                          border: Border.all(
                            color: active == i ? const Color(0x40FFFFFF) : Colors.transparent,
                            width: 0.8,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(_items[i].$1, size: 21, color: active == i ? kSottoWhite : kSottoMuted),
                            const SizedBox(height: 2),
                            Text(
                              _items[i].$2,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textScaler: TextScaler.linear(
                                MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.15),
                              ),
                              style: TextStyle(
                                fontSize: 10.5,
                                height: 1.1,
                                fontWeight: active == i ? FontWeight.w600 : FontWeight.w400,
                                color: active == i ? kSottoWhite : kSottoMuted,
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
        ),
      ),
    );
  }
}

/// Dark Liquid Glass Player Settings tab. Every control writes to a real
/// Player setting.
class PlayerSuiteSettings extends StatefulWidget {
  const PlayerSuiteSettings({
    super.key,
    required this.loop,
    required this.onLoop,
    required this.shuffle,
    required this.onShuffle,
    required this.onOpenStages,
    required this.bottomInset,
    this.stageLabel,
  });

  final bool loop;
  final ValueChanged<bool> onLoop;
  final bool shuffle;
  final ValueChanged<bool> onShuffle;
  final VoidCallback onOpenStages;
  final double bottomInset;
  final String? stageLabel;

  @override
  State<PlayerSuiteSettings> createState() => _PlayerSuiteSettingsState();
}

class _PlayerSuiteSettingsState extends State<PlayerSuiteSettings> {
  bool _haptics = AppHaptics.soundOn;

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

  static const _speeds = <double>[0.75, 1.0, 1.25, 1.5];
  static const _boosts = <int>[0, 6, 12];

  Future<void> _setSpeed(double v) async {
    AppHaptics.selection();
    await Settings.instance.setSpeed(v);
    await WordVoice.instance.setSpeed(v);
  }

  @override
  Widget build(BuildContext context) {
    final s = Settings.instance;
    return ColoredBox(
      key: const ValueKey('player-suite-settings'),
      color: kSottoBg,
      child: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: s,
          builder: (context, _) => ListView(
            padding: EdgeInsets.fromLTRB(20, 14, 20, widget.bottomInset + 24),
            children: [
              const Text('Player Settings',
                  style: TextStyle(color: kSottoWhite, fontSize: 28, fontWeight: FontWeight.w600, letterSpacing: -0.6)),
              const SizedBox(height: 4),
              const Text('Voice, stages and sound for this session',
                  style: TextStyle(color: kSottoMuted, fontSize: 13)),
              const SizedBox(height: 22),
              _card('Voice pace', Icons.speed_rounded, [
                _Segmented<double>(
                  keyPrefix: 'player-suite-speed',
                  values: _speeds,
                  current: _speeds.reduce((a, b) => (a - s.speed).abs() < (b - s.speed).abs() ? a : b),
                  label: (v) => '${v == v.roundToDouble() ? v.toStringAsFixed(v == 1 ? 0 : 1) : v.toString()}x',
                  onPick: (v) => unawaited(_setSpeed(v)),
                ),
              ]),
              const SizedBox(height: 14),
              _card('Stages & repeat', Icons.layers_outlined, [
                _row(
                  'Stage',
                  widget.stageLabel ?? 'Choose stage',
                  key: const ValueKey('player-suite-stage'),
                  onTap: widget.onOpenStages,
                  trailing: const Icon(Icons.chevron_right_rounded, color: kSottoMuted),
                ),
                _toggle('Repeat this word', widget.loop, (v) {
                  AppHaptics.selection();
                  widget.onLoop(v);
                }, key: const ValueKey('player-suite-repeat')),
                _toggle('Shuffle words', widget.shuffle, (v) {
                  AppHaptics.selection();
                  widget.onShuffle(v);
                }, key: const ValueKey('player-suite-shuffle'), last: true),
              ]),
              const SizedBox(height: 14),
              _card('Sound & feel', Icons.graphic_eq_rounded, [
                const Padding(
                  padding: EdgeInsets.only(top: 2, bottom: 8),
                  child: Text('Voice boost', style: TextStyle(color: kSottoMuted, fontSize: 13)),
                ),
                _Segmented<int>(
                  keyPrefix: 'player-suite-boost',
                  values: _boosts,
                  current: s.voiceBoost,
                  label: (v) => v == 0 ? 'Off' : '+${v} dB',
                  onPick: (v) {
                    AppHaptics.selection();
                    unawaited(s.setVoiceBoost(v));
                    unawaited(WordVoice.instance.applyBoost(v));
                  },
                ),
                const SizedBox(height: 6),
                _toggle('Stage music', s.stageMusic, (v) {
                  AppHaptics.selection();
                  unawaited(s.setStageMusic(v));
                }, key: const ValueKey('player-suite-stage-music')),
                _toggle('Haptics', _haptics, (v) => unawaited(_setHaptics(v)),
                    key: const ValueKey('player-suite-haptics')),
                _toggle('Captions & quote', s.playerCaptions, (v) {
                  AppHaptics.selection();
                  unawaited(s.setPlayerCaptions(v));
                }, key: const ValueKey('player-suite-captions'), last: true),
              ]),
              const SizedBox(height: 14),
              _card('More', Icons.more_horiz_rounded, [
                _row('Sleep timer', s.sleepTimer, key: const ValueKey('player-suite-more'), onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const PlayerSettingsScreen()),
                  );
                }, trailing: const Icon(Icons.chevron_right_rounded, color: kSottoMuted), last: true),
              ]),
            ],
          ),
        ),
      ),
    );
  }

  Widget _card(String title, IconData icon, List<Widget> children) => LiquidGlassSurface(
        radius: 26,
        blur: 26,
        tint: const Color(0x6614161D),
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              Icon(icon, size: 17, color: kSottoMuted),
              const SizedBox(width: 8),
              Expanded(
                child: Text(title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: kSottoWhite, fontSize: 15, fontWeight: FontWeight.w600)),
              ),
            ]),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      );

  Widget _row(String label, String value, {Key? key, VoidCallback? onTap, Widget? trailing, bool last = false}) =>
      GestureDetector(
        key: key,
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 13),
          decoration: BoxDecoration(
            border: last ? null : const Border(bottom: BorderSide(color: Color(0x14FFFFFF), width: 0.8)),
          ),
          child: Row(children: [
            Expanded(
              child: Text(label,
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: kSottoWhite, fontSize: 15)),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(value,
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: kSottoMuted, fontSize: 14)),
            ),
            if (trailing != null) trailing,
          ]),
        ),
      );

  Widget _toggle(String label, bool value, ValueChanged<bool> onChanged, {Key? key, bool last = false}) => Container(
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          border: last ? null : const Border(bottom: BorderSide(color: Color(0x14FFFFFF), width: 0.8)),
        ),
        child: Row(children: [
          Expanded(
            child: Text(label,
                maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: kSottoWhite, fontSize: 15)),
          ),
          Switch.adaptive(
            key: key,
            value: value,
            onChanged: onChanged,
            activeTrackColor: const Color(0xFF5AA7EC),
          ),
        ]),
      );
}

class _Segmented<T> extends StatelessWidget {
  const _Segmented({
    required this.keyPrefix,
    required this.values,
    required this.current,
    required this.label,
    required this.onPick,
  });

  final String keyPrefix;
  final List<T> values;
  final T current;
  final String Function(T) label;
  final ValueChanged<T> onPick;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: const Color(0x1FFFFFFF),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0x22FFFFFF), width: 0.8),
      ),
      child: Row(
        children: [
          for (final v in values)
            Expanded(
              child: GestureDetector(
                key: ValueKey('$keyPrefix-$v'),
                behavior: HitTestBehavior.opaque,
                onTap: () => onPick(v),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    color: v == current ? const Color(0x33FFFFFF) : Colors.transparent,
                    border: Border.all(color: v == current ? const Color(0x55FFFFFF) : Colors.transparent, width: 0.8),
                  ),
                  child: Text(
                    label(v),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: v == current ? kSottoWhite : kSottoMuted,
                      fontSize: 13.5,
                      fontWeight: v == current ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
