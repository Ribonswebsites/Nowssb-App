/// The Player's own tab suite (Ribon, Dec 24): the dark DhDj3aHDZyu iOS 26
/// Liquid Glass Player / Home / Live / Settings tabs live inside the Player,
/// switched by a floating Liquid Glass dock. Not an app theme.
library;

import 'dart:async';

import 'dart:ui' as ui;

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
/// Player setting. Styled to match the Player / Home / Live tabs
/// (DhDj3aHDZyu): pitch black, dot-matrix readouts, luminous glass cards and
/// custom iOS 26 Liquid Glass toggles and segmented pills — no Material
/// switches.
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

  static String _speedLabel(double v) =>
      '${v == v.roundToDouble() ? v.toStringAsFixed(v == 1 ? 0 : 1) : v.toString()}x';

  static String _speedReadout(double v) => '${v.toStringAsFixed(v == 0.75 || v == 1.25 ? 2 : 1)}x';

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
          builder: (context, _) {
            final speed = _speeds.reduce((a, b) => (a - s.speed).abs() < (b - s.speed).abs() ? a : b);
            final boost = _boosts.contains(s.voiceBoost) ? s.voiceBoost : 0;
            return ListView(
              padding: EdgeInsets.fromLTRB(20, 10, 20, widget.bottomInset + 44),
              children: [
                Row(
                  children: [
                    LiquidGlassSurface(
                      radius: 999,
                      blur: 24,
                      tint: const Color(0x8814161D),
                      child: const SizedBox(
                        width: 40,
                        height: 40,
                        child: Icon(Icons.tune_rounded, color: kSottoWhite, size: 19),
                      ),
                    ),
                    const Expanded(
                      child: Text(
                        'Player Settings',
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: kSottoWhite,
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                    LiquidGlassSurface(
                      radius: 999,
                      blur: 24,
                      tint: const Color(0x8814161D),
                      child: SizedBox(
                        width: 40,
                        height: 40,
                        child: GestureDetector(
                          key: const ValueKey('player-suite-more-top'),
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            AppHaptics.selection();
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(builder: (_) => const PlayerSettingsScreen()),
                            );
                          },
                          child: const Icon(Icons.more_horiz_rounded, color: kSottoWhite, size: 20),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                const Text(
                  'Voice, stages and sound',
                  style: TextStyle(color: kSottoMuted, fontSize: 13, letterSpacing: 0.2),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Tune this session',
                  style: TextStyle(
                    color: kSottoWhite,
                    fontSize: 29,
                    fontWeight: FontWeight.w600,
                    height: 1.12,
                    letterSpacing: -0.6,
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _Readout(value: _speedReadout(speed), caption: 'Voice pace'),
                    const Spacer(),
                    _Readout(
                      value: boost == 0 ? '+0' : '+$boost',
                      unit: 'dB',
                      caption: 'Voice boost',
                      alignEnd: true,
                      dim: boost == 0,
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                _GlowCard(
                  title: 'Voice pace',
                  icon: Icons.speed_rounded,
                  glow: const Color(0xFF6B7CFF),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF171C66), Color(0xFF12152E), Color(0xFF07070B)],
                    stops: [0.0, 0.55, 1.0],
                  ),
                  children: [
                    _LiquidSegmented<double>(
                      keyPrefix: 'player-suite-speed',
                      values: _speeds,
                      current: speed,
                      label: _speedLabel,
                      onPick: (v) => unawaited(_setSpeed(v)),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _GlowCard(
                  title: 'Stages & repeat',
                  icon: Icons.layers_outlined,
                  glow: kSottoRose,
                  gradient: const LinearGradient(
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                    colors: [Color(0xFF4A1230), Color(0xFF1C0D17), Color(0xFF07070A)],
                    stops: [0.0, 0.5, 1.0],
                  ),
                  children: [
                    _row(
                      'Stage',
                      widget.stageLabel ?? 'Choose stage',
                      key: const ValueKey('player-suite-stage'),
                      onTap: widget.onOpenStages,
                      trailing: const Icon(Icons.chevron_right_rounded, color: kSottoMuted),
                    ),
                    _toggleRow('Repeat this word', widget.loop, (v) {
                      AppHaptics.selection();
                      widget.onLoop(v);
                    }, key: const ValueKey('player-suite-repeat')),
                    _toggleRow('Shuffle words', widget.shuffle, (v) {
                      AppHaptics.selection();
                      widget.onShuffle(v);
                    }, key: const ValueKey('player-suite-shuffle'), last: true),
                  ],
                ),
                const SizedBox(height: 14),
                _GlowCard(
                  title: 'Sound & feel',
                  icon: Icons.graphic_eq_rounded,
                  glow: kSottoAmber,
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF4A2E0C), Color(0xFF1E1A16), Color(0xFF07070A)],
                    stops: [0.0, 0.5, 1.0],
                  ),
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 2, bottom: 10),
                      child: Text('Voice boost', style: TextStyle(color: Color(0xCCFFFFFF), fontSize: 13.5)),
                    ),
                    _LiquidSegmented<int>(
                      keyPrefix: 'player-suite-boost',
                      values: _boosts,
                      current: boost,
                      label: (v) => v == 0 ? 'Off' : '+$v dB',
                      onPick: (v) {
                        AppHaptics.selection();
                        unawaited(s.setVoiceBoost(v));
                        unawaited(WordVoice.instance.applyBoost(v));
                      },
                    ),
                    const SizedBox(height: 8),
                    _toggleRow('Stage music', s.stageMusic, (v) {
                      AppHaptics.selection();
                      unawaited(s.setStageMusic(v));
                    }, key: const ValueKey('player-suite-stage-music')),
                    _toggleRow('Haptics', _haptics, (v) => unawaited(_setHaptics(v)),
                        key: const ValueKey('player-suite-haptics')),
                    _toggleRow('Captions & quote', s.playerCaptions, (v) {
                      AppHaptics.selection();
                      unawaited(s.setPlayerCaptions(v));
                    }, key: const ValueKey('player-suite-captions'), last: true),
                  ],
                ),
                const SizedBox(height: 14),
                _GlowCard(
                  title: 'More',
                  icon: Icons.more_horiz_rounded,
                  glow: const Color(0xFF9AA3B8),
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFF1C1E26), Color(0xFF0C0D11), Color(0xFF050506)],
                  ),
                  children: [
                    _row('Sleep timer', s.sleepTimer, key: const ValueKey('player-suite-more'), onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(builder: (_) => const PlayerSettingsScreen()),
                      );
                    }, trailing: const Icon(Icons.chevron_right_rounded, color: kSottoMuted), last: true),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }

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

  Widget _toggleRow(String label, bool value, ValueChanged<bool> onChanged, {Key? key, bool last = false}) =>
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(!value),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            border: last ? null : const Border(bottom: BorderSide(color: Color(0x14FFFFFF), width: 0.8)),
          ),
          child: Row(children: [
            Expanded(
              child: Text(label,
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: kSottoWhite, fontSize: 15)),
            ),
            const SizedBox(width: 10),
            _LiquidGlassToggle(key: key, value: value, onChanged: onChanged, label: label),
          ]),
        ),
      );
}

/// Dot-matrix live readout (pace / boost) like the Live tab's dB figures.
class _Readout extends StatelessWidget {
  const _Readout({
    required this.value,
    required this.caption,
    this.unit,
    this.alignEnd = false,
    this.dim = false,
  });

  final String value;
  final String caption;
  final String? unit;
  final bool alignEnd;
  final bool dim;

  @override
  Widget build(BuildContext context) {
    final cross = alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start;
    return Column(
      crossAxisAlignment: cross,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (alignEnd) ...[
          Text(caption, style: const TextStyle(color: kSottoMuted, fontSize: 11.5)),
          const SizedBox(height: 6),
        ],
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            SottoDotMatrixText(
              value,
              dotSize: alignEnd ? 2.6 : 4.2,
              dotGap: alignEnd ? 1.3 : 2.0,
              charGap: alignEnd ? 4 : 6.5,
              color: dim ? const Color(0xB3FFFFFF) : Colors.white,
              glow: !dim,
            ),
            if (unit != null) ...[
              const SizedBox(width: 5),
              Padding(
                padding: const EdgeInsets.only(bottom: 1),
                child: Text(unit!, style: const TextStyle(color: kSottoMuted, fontSize: 12, fontWeight: FontWeight.w500)),
              ),
            ],
          ],
        ),
        if (!alignEnd) ...[
          const SizedBox(height: 6),
          Text(caption, style: const TextStyle(color: kSottoMuted, fontSize: 11.5)),
        ],
      ],
    );
  }
}

/// Dark luminous glass card: deep colour gradient fading into black, with a
/// tinted specular Liquid Glass rim.
class _GlowCard extends StatelessWidget {
  const _GlowCard({
    required this.title,
    required this.icon,
    required this.glow,
    required this.gradient,
    required this.children,
  });

  final String title;
  final IconData icon;
  final Color glow;
  final Gradient gradient;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    const radius = 28.0;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(color: glow.withOpacity(0.16), blurRadius: 26, spreadRadius: -8, offset: const Offset(0, 12)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: CustomPaint(
          foregroundPainter: LiquidGlassRimPainter(
            radius: radius,
            strokeWidth: 1.2,
            topLeftColor: Colors.white.withOpacity(0.42),
            bottomRightColor: glow.withOpacity(0.45),
            midColor: Colors.white.withOpacity(0.10),
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(radius), gradient: gradient),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(radius),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0.0, 0.3, 1.0],
                  colors: [Colors.white.withOpacity(0.07), Colors.white.withOpacity(0.015), Colors.transparent],
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(children: [
                      Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0x1FFFFFFF),
                          border: Border.all(color: Colors.white.withOpacity(0.18), width: 0.8),
                        ),
                        child: Icon(icon, size: 14, color: Colors.white.withOpacity(0.92)),
                      ),
                      const SizedBox(width: 9),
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
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// iOS 26 Liquid Glass toggle: frosted capsule track with a specular rim,
/// a luminous white glass thumb with a soft amber aura when ON, smoked
/// glass when OFF.
class _LiquidGlassToggle extends StatelessWidget {
  const _LiquidGlassToggle({super.key, required this.value, required this.onChanged, required this.label});

  final bool value;
  final ValueChanged<bool> onChanged;
  final String label;

  @override
  Widget build(BuildContext context) {
    const w = 54.0, h = 31.0, pad = 3.0;
    return Semantics(
      toggled: value,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(!value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          width: w,
          height: h,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            boxShadow: value
                ? [BoxShadow(color: kSottoAmber.withOpacity(0.30), blurRadius: 14, spreadRadius: -2)]
                : const [BoxShadow(color: Color(0x66000000), blurRadius: 8, offset: Offset(0, 3))],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: CustomPaint(
                foregroundPainter: LiquidGlassRimPainter(
                  radius: 999,
                  strokeWidth: 1.1,
                  topLeftColor: value ? const Color(0xB3FFFFFF) : const Color(0x59FFFFFF),
                  bottomRightColor: value ? kSottoAmber.withOpacity(0.55) : const Color(0x26FFFFFF),
                  midColor: const Color(0x14FFFFFF),
                ),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutCubic,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: value
                          ? [const Color(0x66FFE0A8), const Color(0x40FFB84D), const Color(0x33FFFFFF)]
                          : [const Color(0x14FFFFFF), const Color(0x0AFFFFFF), const Color(0x33000000)],
                    ),
                  ),
                  child: AnimatedAlign(
                    duration: const Duration(milliseconds: 240),
                    curve: Curves.easeOutCubic,
                    alignment: value ? Alignment.centerRight : Alignment.centerLeft,
                    child: Padding(
                      padding: const EdgeInsets.all(pad),
                      child: Container(
                        width: h - pad * 2,
                        height: h - pad * 2,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            center: const Alignment(-0.35, -0.45),
                            radius: 1.0,
                            colors: value
                                ? const [Color(0xFFFFFFFF), Color(0xFFFFF1D6), Color(0xFFFFD89A)]
                                : const [Color(0xFFB9BAC2), Color(0xFF8C8D96), Color(0xFF5E5F68)],
                          ),
                          border: Border.all(
                            color: value ? const Color(0xE6FFFFFF) : const Color(0x40FFFFFF),
                            width: 0.8,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: value ? const Color(0x80FFCF80) : const Color(0x66000000),
                              blurRadius: value ? 8 : 4,
                              offset: const Offset(0, 1.5),
                            ),
                          ],
                        ),
                        child: Align(
                          alignment: const Alignment(-0.35, -0.45),
                          child: Container(
                            width: 7,
                            height: 5,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(99),
                              color: Colors.white.withOpacity(value ? 0.95 : 0.45),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// iOS 26 Liquid Glass segmented pill: frosted track with specular rim and a
/// raised frosted active capsule, the same language as SottoModePill.
class _LiquidSegmented<T> extends StatelessWidget {
  const _LiquidSegmented({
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
    return LiquidGlassSurface(
      radius: 999,
      blur: 24,
      tint: const Color(0x59121418),
      sheenOpacity: 0.12,
      elevated: false,
      padding: const EdgeInsets.all(4),
      child: Row(
        children: [
          for (final v in values)
            Expanded(
              child: Semantics(
                button: true,
                selected: v == current,
                label: label(v),
                child: GestureDetector(
                  key: ValueKey('$keyPrefix-$v'),
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onPick(v),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      gradient: v == current
                          ? const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color(0x4DFFFFFF), Color(0x24FFFFFF)],
                            )
                          : null,
                      border: Border.all(color: v == current ? const Color(0x66FFFFFF) : Colors.transparent, width: 0.9),
                      boxShadow: v == current
                          ? const [
                              BoxShadow(color: Color(0x2EFFFFFF), blurRadius: 10, spreadRadius: -2),
                              BoxShadow(color: Color(0x4D000000), blurRadius: 6, offset: Offset(0, 3)),
                            ]
                          : null,
                    ),
                    child: Text(
                      label(v),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: v == current ? kSottoWhite : const Color(0x99FFFFFF),
                        fontSize: 13.5,
                        fontWeight: v == current ? FontWeight.w600 : FontWeight.w500,
                      ),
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
