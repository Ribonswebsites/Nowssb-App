/// Practice modes, in the Riding Modes layout: segmented modes, two value
/// tracks, and an apply bar. Saving writes the daily goal and session length.
library;

import 'package:flutter/material.dart';

import '../../data/app_haptics.dart';
import 'progress_goal.dart';
import 'progress_intro_screen.dart';
import 'progress_look.dart';

class ProgressModesScreen extends StatefulWidget {
  const ProgressModesScreen({super.key});

  @override
  State<ProgressModesScreen> createState() => _ProgressModesScreenState();
}

class _ProgressModesScreenState extends State<ProgressModesScreen> {
  int _mode = 1; // 0 focus, 1 easy, 2 deep
  int _goal = 3;
  int _mins = 3;

  @override
  void initState() {
    super.initState();
    _goal = ProgressGoal.instance.goal;
    _mins = ProgressGoal.instance.sessionMins;
    _mode = ProgressGoal.instance.mode;
    _load();
  }

  Future<void> _load() async {
    await ProgressGoal.instance.load();
    if (!mounted) return;
    setState(() {
      _mode = ProgressGoal.instance.mode;
      _mins = ProgressGoal.instance.sessionMins;
      _goal = ProgressGoal.instance.goal;
    });
  }

  Future<void> _apply() async {
    AppHaptics.medium();
    await ProgressGoal.instance.setGoal(_goal);
    await ProgressGoal.instance.setSessionMins(_mins);
    await ProgressGoal.instance.setMode(_mode);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    return Scaffold(
      backgroundColor: const Color(0xFFE7E7E7),
      body: Padding(
        padding: EdgeInsets.fromLTRB(22, pad.top + 12, 22, pad.bottom + 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                _CircleBtn(icon: Icons.close_rounded, onTap: () => Navigator.pop(context)),
                const Spacer(),
                _CircleBtn(
                  icon: Icons.tune_rounded,
                  onTap: () => setState(() {
                    _mode = 1;
                    _goal = 3;
                    _mins = 3;
                  }),
                ),
              ],
            ),
            const SizedBox(height: 22),
            Text('Practice Modes', style: ProgressLook.text(size: 34, weight: FontWeight.w700)),
            Text('*Customised', style: ProgressLook.text(size: 14, color: ProgressLook.mute)),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(28)),
              child: Row(
                children: [
                  for (final e in const [(0, 'FOCUS'), (1, 'EASY'), (2, 'DEEP')])
                    Expanded(
                      child: GestureDetector(
                        onTap: () {
                          AppHaptics.selection();
                          setState(() => _mode = e.$1);
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          height: 44,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: _mode == e.$1 ? ProgressLook.yellow : Colors.transparent,
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: Text(e.$2, style: ProgressLook.text(size: 13, weight: FontWeight.w700)),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            _Track(
              label: 'Daily Goal',
              valueLabel: '$_goal',
              value: _goal.toDouble(),
              min: 1,
              max: 8,
              onChanged: (v) => setState(() => _goal = v.round()),
            ),
            const SizedBox(height: 22),
            _Track(
              label: 'Session Length',
              valueLabel: '$_mins min',
              value: _mins.toDouble(),
              min: 1,
              max: 12,
              onChanged: (v) => setState(() => _mins = v.round()),
            ),
            const Spacer(),
            GestureDetector(
              key: const ValueKey('progress-reopen-guide'),
              onTap: () async {
                await ProgressGoal.instance.reopenIntro();
                if (!context.mounted) return;
                await Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => ProgressIntroScreen(onFinished: () => Navigator.pop(context)),
                ));
              },
              child: Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Text('Open guide', textAlign: TextAlign.center, style: ProgressLook.text(size: 14, weight: FontWeight.w600)),
              ),
            ),
            GestureDetector(
              key: const ValueKey('progress-modes-apply'),
              onTap: _apply,
              child: Container(
                height: 64,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(color: const Color(0xFF2A2A2A), borderRadius: BorderRadius.circular(32)),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: const BoxDecoration(color: ProgressLook.yellow, shape: BoxShape.circle),
                      child: const Icon(Icons.check_rounded, color: ProgressLook.ink),
                    ),
                    Expanded(
                      child: Text('Apply Settings', textAlign: TextAlign.center, style: ProgressLook.text(size: 16, weight: FontWeight.w600, color: Colors.white)),
                    ),
                    const SizedBox(width: 48, child: Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Track extends StatelessWidget {
  const _Track({
    required this.label,
    required this.valueLabel,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final String valueLabel;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Text(label, style: ProgressLook.text(size: 15, color: ProgressLook.mute)),
            const Spacer(),
            Text(valueLabel, style: ProgressLook.text(size: 28, weight: FontWeight.w600)),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          height: 64,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(color: const Color(0xFFD9D9D9), borderRadius: BorderRadius.circular(32)),
          child: Row(
            children: [
              _Step(icon: Icons.remove_rounded, onTap: () => onChanged((value - 1).clamp(min, max))),
              Expanded(
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 3,
                    activeTrackColor: const Color(0xFFBDBDBD),
                    inactiveTrackColor: const Color(0xFFBDBDBD),
                    thumbColor: const Color(0xFF222222),
                    overlayShape: SliderComponentShape.noOverlay,
                    thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 16),
                  ),
                  child: Slider(value: value.clamp(min, max), min: min, max: max, onChanged: onChanged),
                ),
              ),
              _Step(icon: Icons.add_rounded, onTap: () => onChanged((value + 1).clamp(min, max))),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            children: [
              Text('${min.round()}', style: ProgressLook.text(size: 12, color: ProgressLook.mute)),
              const Spacer(),
              Text('${max.round()}', style: ProgressLook.text(size: 12, color: ProgressLook.mute)),
            ],
          ),
        ),
      ],
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        AppHaptics.selection();
        onTap();
      },
      child: Container(
        width: 44,
        height: 44,
        decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
        child: Icon(icon, color: ProgressLook.ink, size: 20),
      ),
    );
  }
}

class _CircleBtn extends StatelessWidget {
  const _CircleBtn({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          color: const Color(0xFFEFEFEF),
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFFD5D5D5)),
        ),
        child: Icon(icon, color: ProgressLook.ink),
      ),
    );
  }
}
