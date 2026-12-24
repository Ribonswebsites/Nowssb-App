/// Rebuilt Player Settings view matched dot-for-dot to Instagram DhA_GwMDfUF
/// (Sotto dark OLED Liquid Glass aesthetic): pure black canvas, interactive
/// dot-matrix + waveform pace scrubber with iridescent glass lens, rose-halo
/// and indigo-peach gradient squircle cards, and warm amber-to-dusk-blue
/// horizon card — every single control wired to real persisted Player settings.
library;

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/app_haptics.dart';
import '../data/settings.dart';
import '../data/word_voice.dart';
import '../widgets/nowssb_logo.dart';
import 'player_settings.dart';
import 'sotto/sotto_kit.dart';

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
  });

  final bool loop;
  final ValueChanged<bool> onLoop;
  final bool shuffle;
  final ValueChanged<bool> onShuffle;
  final VoidCallback onOpenStages;
  final double bottomInset;
  final String? stageLabel;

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

  void _cycleBoost(int current) {
    final idx = _boosts.indexOf(current);
    final next = _boosts[(idx + 1) % _boosts.length];
    _setBoost(next);
  }

  static String _speedDigits(double v) {
    if (v == 0.75 || v == 1.25) return v.toStringAsFixed(2);
    return v.toStringAsFixed(1);
  }

  static String _speedTick(double v) {
    if (v == 1.0) return '1.0x';
    if (v == 1.5) return '1.5x';
    return '${v}x';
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

  @override
  Widget build(BuildContext context) {
    final s = Settings.instance;
    final bottomPad = widget.bottomInset + MediaQuery.paddingOf(context).bottom + 40;
    return ColoredBox(
      key: const ValueKey('player-suite-settings'),
      color: kSottoBg,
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
            final stageDigits = _stageDigits(widget.stageLabel);

            return Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(18, 8, 18, bottomPad),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                    // ── Top header bar (DhA_GwMDfUF) ────────────────────────
                    Row(
                      children: [
                        const NowssBLogo(height: 22, color: kSottoWhite),
                        const Spacer(),
                        Flexible(
                          child: Text(
                            widget.stageLabel ?? 'Audio Ready',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: kSottoMuted,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w400,
                              letterSpacing: 0.1,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        _ChromaticMenuButton(
                          key: const ValueKey('player-suite-more-top'),
                          onTap: () => _openFullSettings(context),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // ── Hero editorial row + right dot-matrix readout ───────
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Player Settings',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Color(0xFF7E7E87),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w400,
                                  letterSpacing: 0.1,
                                ),
                              ),
                              SizedBox(height: 5),
                              Text(
                                'Tune your\nsession',
                                style: TextStyle(
                                  color: kSottoWhite,
                                  fontSize: 28,
                                  fontWeight: FontWeight.w500,
                                  height: 1.13,
                                  letterSpacing: -0.65,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'Pace',
                              style: TextStyle(
                                color: Color(0xFF7E7E87),
                                fontSize: 12,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                SottoDotMatrixText(
                                  _speedDigits(speed),
                                  dotSize: 2.3,
                                  dotGap: 1.1,
                                  charGap: 3.4,
                                  color: kSottoWhite,
                                  glow: false,
                                ),
                                const SizedBox(width: 4),
                                const Padding(
                                  padding: EdgeInsets.only(bottom: 1),
                                  child: Text(
                                    'x',
                                    style: TextStyle(
                                      color: kSottoMuted,
                                      fontSize: 12,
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
                    const SizedBox(height: 18),

                    // ── Signature waveform pace scrubber with iridescent orb ─
                    _WaveformPaceScrubber(
                      speeds: _speeds,
                      activeIndex: speedIdx,
                      tickLabel: _speedTick,
                      onSelect: (v) => unawaited(_setSpeed(v)),
                    ),
                    const SizedBox(height: 20),

                    // ── Two iconic luminous gradient squircle cards ──────────
                    Row(
                      children: [
                        Expanded(
                          child: _RoseHaloCard(
                            key: const ValueKey('player-suite-boost-card'),
                            boostDb: boost,
                            onTap: () => _cycleBoost(boost),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _IndigoPeachCard(
                            key: const ValueKey('player-suite-stage'),
                            stageDigits: stageDigits,
                            stageLabel: widget.stageLabel ?? 'Choose stage',
                            onTap: () {
                              AppHaptics.selection();
                              widget.onOpenStages();
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // ── Wide amber-gold -> dusk-blue horizon gradient card ───
                    _AmberHorizonCard(
                      icon: Icons.tune_rounded,
                      title: 'Playback & Sound',
                      child: Column(
                        children: [
                          _SettingsToggleRow(
                            label: 'Repeat this word',
                            value: widget.loop,
                            toggleKey: const ValueKey('player-suite-repeat'),
                            onChanged: (v) {
                              AppHaptics.selection();
                              widget.onLoop(v);
                            },
                          ),
                          _SettingsToggleRow(
                            label: 'Shuffle words',
                            value: widget.shuffle,
                            toggleKey: const ValueKey('player-suite-shuffle'),
                            onChanged: (v) {
                              AppHaptics.selection();
                              widget.onShuffle(v);
                            },
                          ),
                          _SettingsToggleRow(
                            label: 'Stage music',
                            value: s.stageMusic,
                            toggleKey: const ValueKey('player-suite-stage-music'),
                            last: true,
                            onChanged: (v) {
                              AppHaptics.selection();
                              unawaited(s.setStageMusic(v));
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // ── Voice Boost direct segmented glass card ──────────────
                    _DarkGlassSettingsCard(
                      icon: Icons.graphic_eq_rounded,
                      title: 'Voice Boost',
                      accentGlow: const Color(0x2AE2294B),
                      child: _SettingsSegmented<int>(
                        keyPrefix: 'player-suite-boost',
                        values: _boosts,
                        current: boost,
                        label: (v) => v == 0 ? 'Off' : '+$v dB',
                        onPick: _setBoost,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // ── Sound & Feel dark glass card ─────────────────────────
                    _DarkGlassSettingsCard(
                      icon: Icons.auto_awesome_outlined,
                      title: 'Sound & Feel',
                      accentGlow: const Color(0x243448B8),
                      child: Column(
                        children: [
                          _SettingsToggleRow(
                            label: 'Haptics',
                            value: _haptics,
                            toggleKey: const ValueKey('player-suite-haptics'),
                            onChanged: (v) => unawaited(_setHaptics(v)),
                          ),
                          _SettingsToggleRow(
                            label: 'Captions & quote',
                            value: s.playerCaptions,
                            toggleKey: const ValueKey('player-suite-captions'),
                            last: true,
                            onChanged: (v) {
                              AppHaptics.selection();
                              unawaited(s.setPlayerCaptions(v));
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // ── Sleep Timer & More dark glass card ───────────────────
                    _DarkGlassSettingsCard(
                      icon: Icons.bedtime_outlined,
                      title: 'More',
                      accentGlow: const Color(0x22D68716),
                      child: _SettingsValueRow(
                        rowKey: const ValueKey('player-suite-more'),
                        label: 'Sleep timer',
                        value: s.sleepTimer,
                        onTap: () => _openFullSettings(context),
                        last: true,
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
    );
  }
}

/// Top-right circular dark glass button with subtle chromatic rim and 3-dot triad
/// matching DhA_GwMDfUF.
class _ChromaticMenuButton extends StatelessWidget {
  const _ChromaticMenuButton({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'All Player Settings',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: 40,
          height: 40,
          child: CustomPaint(
            painter: _ChromaticCirclePainter(),
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
  }
}

class _ChromaticCirclePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2 - 1;
    final rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawCircle(
      center,
      radius,
      Paint()..color = const Color(0xFF0A0B0F),
    );

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.15
        ..shader = const SweepGradient(
          colors: [
            Color(0x55FFFFFF),
            Color(0x665B8EE8),
            Color(0x33FFFFFF),
            Color(0x66E49A5E),
            Color(0x55FFFFFF),
          ],
        ).createShader(rect),
    );

    final dotPaint = Paint()..color = kSottoWhite;
    canvas.drawCircle(Offset(center.dx, center.dy - 3.6), 1.45, dotPaint);
    canvas.drawCircle(Offset(center.dx - 3.6, center.dy + 2.6), 1.45, dotPaint);
    canvas.drawCircle(Offset(center.dx + 3.6, center.dy + 2.6), 1.45, dotPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Interactive dotted-midline vertical bar waveform with iridescent chromatic
/// glass lens orb — matched dot-for-dot to DhA_GwMDfUF slides 2 & 6.
class _WaveformPaceScrubber extends StatelessWidget {
  const _WaveformPaceScrubber({
    required this.speeds,
    required this.activeIndex,
    required this.tickLabel,
    required this.onSelect,
  });

  final List<double> speeds;
  final int activeIndex;
  final String Function(double) tickLabel;
  final ValueChanged<double> onSelect;

  // Normalized (above, below) bar heights matching the DhA_GwMDfUF silhouette.
  static const _bars = <(double, double)>[
    (0.00, 0.24), (0.00, 0.34), (0.00, 0.22), (0.00, 0.36), (0.00, 0.44),
    (0.00, 0.30), (0.00, 0.18), (0.00, 0.28), (0.34, 0.00), (0.58, 0.00),
    (0.92, 0.00), (0.64, 0.00), (0.00, 0.16), (0.00, 0.42), (0.00, 0.52),
    (0.00, 0.32), (0.00, 0.40), (0.00, 0.34), (0.00, 0.38), (0.00, 0.24),
    (0.46, 0.00), (0.72, 0.00), (0.68, 0.00), (0.00, 0.28), (0.00, 0.38),
    (0.00, 0.46), (0.00, 0.34), (0.00, 0.24), (0.00, 0.30), (0.00, 0.42),
    (0.00, 0.48), (0.00, 0.36), (0.00, 0.26), (0.52, 0.00), (0.96, 0.00),
    (0.70, 0.00), (0.28, 0.00), (0.00, 0.32), (0.00, 0.44), (0.00, 0.50),
    (0.00, 0.36), (0.40, 0.00), (0.78, 0.00), (0.32, 0.00), (0.00, 0.28),
    (0.00, 0.42), (0.00, 0.52), (0.00, 0.36),
  ];

  static const _slotFractions = <double>[0.125, 0.375, 0.625, 0.875];

  void _pickForDx(double dx, double width) {
    if (width <= 0) return;
    final frac = (dx / width).clamp(0.0, 1.0);
    var best = 0;
    var bestDist = 999.0;
    for (var i = 0; i < _slotFractions.length; i++) {
      final d = (frac - _slotFractions[i]).abs();
      if (d < bestDist) {
        bestDist = d;
        best = i;
      }
    }
    if (best != activeIndex) {
      onSelect(speeds[best]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final targetFrac = _slotFractions[activeIndex.clamp(0, _slotFractions.length - 1)];
    return Column(
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (d) => _pickForDx(d.localPosition.dx, w),
              onHorizontalDragUpdate: (d) => _pickForDx(d.localPosition.dx, w),
              child: SizedBox(
                height: 116,
                width: w,
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(end: targetFrac),
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutCubic,
                  builder: (context, focusFrac, _) => CustomPaint(
                    painter: _WaveformLensPainter(
                      bars: _bars,
                      focusFraction: focusFrac,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            for (var i = 0; i < speeds.length; i++)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: i == activeIndex,
                  label: 'Voice pace ${tickLabel(speeds[i])}',
                  child: GestureDetector(
                    key: ValueKey('player-suite-speed-${speeds[i]}'),
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onSelect(speeds[i]),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Text(
                        tickLabel(speeds[i]),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: i == activeIndex ? kSottoWhite : const Color(0xFF707078),
                          fontSize: 11.5,
                          fontWeight: i == activeIndex ? FontWeight.w500 : FontWeight.w400,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _WaveformLensPainter extends CustomPainter {
  const _WaveformLensPainter({
    required this.bars,
    required this.focusFraction,
  });

  final List<(double, double)> bars;
  final double focusFraction;

  @override
  void paint(Canvas canvas, Size size) {
    final midY = size.height * 0.56;
    final topMax = midY - 6;
    final botMax = size.height - midY - 6;

    // Subtle dark translucent lower band matching DhA_GwMDfUF.
    final bandRect = Rect.fromLTWH(0, midY, size.width, size.height - midY);
    canvas.drawRect(
      bandRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x14FFFFFF), Color(0x04FFFFFF), Colors.transparent],
        ).createShader(bandRect),
    );

    // Dotted horizontal midline.
    final dashPaint = Paint()
      ..color = const Color(0x30FFFFFF)
      ..strokeWidth = 1.0;
    for (double x = 0; x < size.width; x += 5) {
      canvas.drawLine(Offset(x, midY), Offset(math.min(x + 2, size.width), midY), dashPaint);
    }

    // Crisp vertical thin bars.
    final focusX = size.width * focusFraction;
    final step = size.width / bars.length;
    for (var i = 0; i < bars.length; i++) {
      final x = (i + 0.5) * step;
      final (above, below) = bars[i];
      final dist = (x - focusX).abs();
      final near = (1.0 - (dist / 64.0)).clamp(0.0, 1.0);
      final barPaint = Paint()
        ..strokeWidth = above > 0.5 ? 1.8 : 1.45
        ..strokeCap = StrokeCap.round
        ..color = Color.lerp(
          above > 0.0 ? const Color(0xFFD8D8DF) : const Color(0xFF9C9CA6),
          const Color(0xFFFFFFFF),
          near,
        )!;
      if (above > 0) {
        canvas.drawLine(Offset(x, midY - 1), Offset(x, midY - above * topMax), barPaint);
      } else {
        final offsetTop = (i % 3) * 3.0;
        canvas.drawLine(
          Offset(x, midY + 5 + offsetTop),
          Offset(x, math.min(size.height - 3, midY + 5 + offsetTop + below * botMax * 0.86)),
          barPaint,
        );
      }
    }

    // Iridescent chromatic glass lens orb centered at (focusX, midY).
    const orbR = 21.0;
    final center = Offset(focusX.clamp(orbR + 2, size.width - orbR - 2), midY);
    final orbRect = Rect.fromCircle(center: center, radius: orbR);

    // Dark smoky glass lens interior.
    canvas.drawCircle(
      center,
      orbR,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.25, -0.25),
          colors: [
            Color(0xD814161D),
            Color(0xE80A0B0F),
            Color(0xCC18151A),
          ],
          stops: [0.0, 0.72, 1.0],
        ).createShader(orbRect),
    );

    // Subtle refracted curved highlight inside the lens (slide 2 detail).
    final arcRect = Rect.fromCircle(center: center + const Offset(2, 0), radius: orbR - 5);
    canvas.drawArc(
      arcRect,
      -0.8,
      1.35,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round
        ..color = const Color(0x45E8C8B0),
    );

    // Prismatic rainbow/amber-cyan chromatic rim.
    canvas.drawCircle(
      center,
      orbR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..shader = const SweepGradient(
          colors: [
            Color(0xCCE89E5C),
            Color(0xAAD06D82),
            Color(0xAA5B96DC),
            Color(0x88FFFFFF),
            Color(0xCCE89E5C),
          ],
        ).createShader(orbRect),
    );

    // Crisp glowing white center dot.
    canvas.drawCircle(
      center,
      3.8,
      Paint()
        ..color = const Color(0x44FFFFFF)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawCircle(center, 2.2, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _WaveformLensPainter old) =>
      old.focusFraction != focusFraction;
}

/// Left squircle card: frosted blush-rose perimeter with glowing ruby-crimson
/// radial core — exact match to DhA_GwMDfUF "Voice Raise" card.
class _RoseHaloCard extends StatelessWidget {
  const _RoseHaloCard({
    super.key,
    required this.boostDb,
    required this.onTap,
  });

  final int boostDb;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final br = BorderRadius.circular(32);
    return Semantics(
      button: true,
      label: 'Voice Boost ${boostDb == 0 ? "Off" : "+$boostDb dB"}. Tap to cycle.',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: 162,
          decoration: BoxDecoration(
            borderRadius: br,
            color: const Color(0xFFD6A4AD),
            boxShadow: const [
              BoxShadow(
                color: Color(0x55E2294B),
                blurRadius: 24,
                spreadRadius: -10,
                offset: Offset(0, 10),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: br,
            child: CustomPaint(
              foregroundPainter: const LiquidGlassRimPainter(
                radius: 32,
                strokeWidth: 1.1,
                topLeftColor: Color(0x88FFFFFF),
                bottomRightColor: Color(0x44FFFFFF),
              ),
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(0.0, 0.02),
                    radius: 0.72,
                    stops: [0.0, 0.38, 0.68, 0.90, 1.0],
                    colors: [
                      Color(0xFFD91A3E),
                      Color(0xFFE53E5B),
                      Color(0xFFDF7F90),
                      Color(0xFFD6AEB6),
                      Color(0xFFDFBCC3),
                    ],
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.graphic_eq_rounded, color: Color(0xFFFEEEF1), size: 20),
                      const SizedBox(height: 8),
                      const Text(
                        'Voice Boost',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Color(0xFFFFF2F5),
                          fontSize: 13.5,
                          fontWeight: FontWeight.w400,
                          letterSpacing: -0.1,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          SottoDotMatrixText(
                            '$boostDb',
                            dotSize: 3.1,
                            dotGap: 1.5,
                            charGap: 4.5,
                            color: Colors.white,
                            glow: true,
                          ),
                          const SizedBox(width: 6),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 1),
                            child: _StatusTriangle(active: boostDb > 0),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        boostDb == 0 ? 'Off · tap' : '+$boostDb dB · tap',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xCCFFE5EB),
                          fontSize: 10.5,
                          fontWeight: FontWeight.w400,
                        ),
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
  }
}

/// Right squircle card: deep royal cobalt-indigo fading into warm sunset peach
/// — exact match to DhA_GwMDfUF "Stress Level" card.
class _IndigoPeachCard extends StatelessWidget {
  const _IndigoPeachCard({
    super.key,
    required this.stageDigits,
    required this.stageLabel,
    required this.onTap,
  });

  final String stageDigits;
  final String stageLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final br = BorderRadius.circular(32);
    return Semantics(
      button: true,
      label: 'Stage: $stageLabel. Tap to choose stage.',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: 162,
          decoration: BoxDecoration(
            borderRadius: br,
            boxShadow: const [
              BoxShadow(
                color: Color(0x442834A6),
                blurRadius: 24,
                spreadRadius: -10,
                offset: Offset(0, 10),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: br,
            child: CustomPaint(
              foregroundPainter: const LiquidGlassRimPainter(
                radius: 32,
                strokeWidth: 1.1,
                topLeftColor: Color(0x66FFFFFF),
                bottomRightColor: Color(0x44FFFFFF),
              ),
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment(-0.22, -1.0),
                    end: Alignment(0.18, 1.0),
                    stops: [0.0, 0.36, 0.68, 1.0],
                    colors: [
                      Color(0xFF0B126E),
                      Color(0xFF2340B8),
                      Color(0xFF8178A6),
                      Color(0xFFD99A90),
                    ],
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.layers_outlined, color: Color(0xFFEDF0FF), size: 20),
                      const SizedBox(height: 8),
                      const Text(
                        'Stage',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Color(0xFFF2F4FF),
                          fontSize: 13.5,
                          fontWeight: FontWeight.w400,
                          letterSpacing: -0.1,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          SottoDotMatrixText(
                            stageDigits,
                            dotSize: 3.1,
                            dotGap: 1.5,
                            charGap: 4.5,
                            color: Colors.white,
                            glow: true,
                          ),
                          const SizedBox(width: 6),
                          const Padding(
                            padding: EdgeInsets.only(bottom: 1),
                            child: _StatusTriangle(active: true),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        stageLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xCCEEF0FF),
                          fontSize: 10.5,
                          fontWeight: FontWeight.w400,
                        ),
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
  }
}

/// Tiny rounded yellow-lime upward triangle next to the dot-matrix numeral
/// matching DhA_GwMDfUF slides 2, 4, 5 & 6.
class _StatusTriangle extends StatelessWidget {
  const _StatusTriangle({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(8, 7),
      painter: _TrianglePainter(
        color: active ? const Color(0xFFE6F24C) : const Color(0x80FFFFFF),
      ),
    );
  }
}

class _TrianglePainter extends CustomPainter {
  const _TrianglePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = ui.Path()
      ..moveTo(size.width * 0.5, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.fill
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _TrianglePainter old) => old.color != color;
}

/// Full-width warm amber-gold -> smoky slate-blue horizon gradient card
/// matching the bottom card of DhA_GwMDfUF.
class _AmberHorizonCard extends StatelessWidget {
  const _AmberHorizonCard({
    required this.icon,
    required this.title,
    required this.child,
  });

  final IconData icon;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final br = BorderRadius.circular(32);
    return ClipRRect(
      borderRadius: br,
      child: CustomPaint(
        foregroundPainter: const LiquidGlassRimPainter(
          radius: 32,
          strokeWidth: 1.05,
          topLeftColor: Color(0x66FFFFFF),
          bottomRightColor: Color(0x33FFFFFF),
        ),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: [0.0, 0.28, 0.64, 1.0],
              colors: [
                Color(0xFFD68917),
                Color(0xFF9C6629),
                Color(0xFF395575),
                Color(0xFF172434),
              ],
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(icon, size: 16, color: const Color(0xEEFFFFFF)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 0.1,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                child,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Below-the-fold OLED dark Liquid Glass card with subtle chromatic ambient glow.
class _DarkGlassSettingsCard extends StatelessWidget {
  const _DarkGlassSettingsCard({
    required this.icon,
    required this.title,
    required this.accentGlow,
    required this.child,
  });

  final IconData icon;
  final String title;
  final Color accentGlow;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final br = BorderRadius.circular(24);
    return ClipRRect(
      borderRadius: br,
      child: CustomPaint(
        foregroundPainter: const LiquidGlassRimPainter(
          radius: 24,
          strokeWidth: 1.0,
          topLeftColor: Color(0x3DFFFFFF),
          bottomRightColor: Color(0x1EFFFFFF),
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: br,
            gradient: RadialGradient(
              center: const Alignment(-0.85, -1.1),
              radius: 1.5,
              colors: [
                accentGlow,
                const Color(0xFF0E1015),
                const Color(0xFF08090C),
              ],
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 15, 18, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(icon, size: 15, color: kSottoMuted),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: kSottoMuted,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 0.25,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                child,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingsToggleRow extends StatelessWidget {
  const _SettingsToggleRow({
    required this.label,
    required this.value,
    required this.onChanged,
    this.toggleKey,
    this.last = false,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  final Key? toggleKey;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onChanged(!value),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          border: last
              ? null
              : const Border(
                  bottom: BorderSide(color: Color(0x20FFFFFF), width: 0.8),
                ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: kSottoWhite,
                  fontSize: 15,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
            const SizedBox(width: 10),
            _GlassToggle(
              key: toggleKey,
              value: value,
              onChanged: onChanged,
              label: label,
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsValueRow extends StatelessWidget {
  const _SettingsValueRow({
    required this.label,
    required this.value,
    required this.onTap,
    this.rowKey,
    this.last = false,
  });

  final String label;
  final String value;
  final VoidCallback onTap;
  final Key? rowKey;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: rowKey,
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          border: last
              ? null
              : const Border(
                  bottom: BorderSide(color: Color(0x18FFFFFF), width: 0.8),
                ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: kSottoWhite,
                  fontSize: 15,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: kSottoMuted,
                  fontSize: 14,
                ),
              ),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right_rounded, color: kSottoMuted, size: 20),
          ],
        ),
      ),
    );
  }
}

/// Custom iOS 26 Liquid Glass toggle (no Material Switch).
class _GlassToggle extends StatelessWidget {
  const _GlassToggle({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      toggled: value,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(!value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          width: 48,
          height: 28,
          padding: const EdgeInsets.all(2.5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            gradient: value
                ? const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0x55FFFFFF), Color(0x28FFFFFF)],
                  )
                : const LinearGradient(
                    colors: [Color(0x22000000), Color(0x18FFFFFF)],
                  ),
            border: Border.all(
              color: value ? const Color(0x88FFFFFF) : const Color(0x30FFFFFF),
              width: 0.9,
            ),
          ),
          child: AnimatedAlign(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment: value ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: value ? kSottoWhite : const Color(0x99FFFFFF),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x55000000),
                    blurRadius: 6,
                    offset: Offset(0, 2),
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

/// Custom Liquid Glass segmented pill selector.
class _SettingsSegmented<T> extends StatelessWidget {
  const _SettingsSegmented({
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
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: const Color(0x33000000),
        border: Border.all(color: const Color(0x1FFFFFFF), width: 0.9),
      ),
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
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOutCubic,
                    padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      gradient: v == current
                          ? const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color(0x40FFFFFF), Color(0x1CFFFFFF)],
                            )
                          : null,
                      border: Border.all(
                        color: v == current ? const Color(0x66FFFFFF) : Colors.transparent,
                        width: 0.85,
                      ),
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
            ),
        ],
      ),
    );
  }
}
