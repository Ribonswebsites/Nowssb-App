/// Extra Daily Life tabs and the glass menu. Every control goes somewhere.
library;

import 'package:flutter/material.dart';

import '../../screens/profile.dart';
import '../../screens/sound_library.dart';
import 'daily_life_assets.dart';
import 'daily_life_data.dart';
import 'daily_life_glass.dart';
import 'daily_life_player.dart';
import 'daily_life_store.dart';
import 'daily_life_theme.dart';

class DailyLifeBreathTab extends StatefulWidget {
  const DailyLifeBreathTab({super.key, required this.onMenu});

  final VoidCallback onMenu;

  @override
  State<DailyLifeBreathTab> createState() => _DailyLifeBreathTabState();
}

class _DailyLifeBreathTabState extends State<DailyLifeBreathTab>
    with SingleTickerProviderStateMixin {
  late final AnimationController _breath = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 8),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final practice = dailyLifePracticeById('breath');
    return Stack(
      fit: StackFit.expand,
      children: [
        const DailyLifeImage(
          asset: DailyLifeAssets.breath,
          fallback: Color(DailyLifeAssets.breathFallback),
        ),
        const ColoredBox(color: Color(0x66000000)),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 8, 22, 120),
            child: Column(
              children: [
                Row(
                  children: [
                    Text('Breath',
                        style:
                            dailyLifeText(size: 22, weight: FontWeight.w600)),
                    const Spacer(),
                    DailyLifeRoundGlass(
                      tooltip: 'Menu',
                      onTap: widget.onMenu,
                      child: const Icon(Icons.menu_rounded,
                          color: DailyLifeColors.white),
                    ),
                  ],
                ),
                const Spacer(),
                AnimatedBuilder(
                  animation: _breath,
                  builder: (context, _) {
                    final t = Curves.easeInOut.transform(_breath.value);
                    final size = 140.0 + t * 70;
                    final inhale = _breath.status != AnimationStatus.reverse;
                    return Column(
                      children: [
                        Container(
                          width: size,
                          height: size,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: 0.18),
                            border: Border.all(
                                color: Colors.white.withValues(alpha: 0.7)),
                          ),
                        ),
                        const SizedBox(height: 18),
                        Text(inhale ? 'Breathe in' : 'Breathe out',
                            style: dailyLifeText(
                                size: 20, weight: FontWeight.w500)),
                      ],
                    );
                  },
                ),
                const Spacer(),
                DailyLifeSolidPill(
                  label: 'Listen',
                  icon: Icons.play_arrow_rounded,
                  onTap: () => openDailyLifeListen(context, practice),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class DailyLifeSavedTab extends StatelessWidget {
  const DailyLifeSavedTab({
    super.key,
    required this.onMenu,
    required this.onOpenMeditations,
  });

  final VoidCallback onMenu;
  final VoidCallback onOpenMeditations;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: DailyLifeColors.paper,
      child: SafeArea(
        child: ListenableBuilder(
          listenable: DailyLifeStore.instance,
          builder: (context, _) {
            final saved = [
              for (final p in kDailyLifePractices)
                if (DailyLifeStore.instance.isSaved(p.id)) p,
            ];
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 8, 18, 8),
                  child: Row(
                    children: [
                      Text('Saved',
                          style: dailyLifeText(
                              size: 28,
                              weight: FontWeight.w600,
                              color: DailyLifeColors.ink)),
                      const Spacer(),
                      DailyLifeRoundGlass(
                        tooltip: 'Menu',
                        onTap: onMenu,
                        child: const Icon(Icons.menu_rounded,
                            color: DailyLifeColors.ink),
                      ),
                    ],
                  ),
                ),
                if (saved.isEmpty)
                  Expanded(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('Nothing saved yet.',
                                style: dailyLifeText(
                                    size: 18,
                                    weight: FontWeight.w500,
                                    color: DailyLifeColors.ink)),
                            const SizedBox(height: 8),
                            Text(
                              'Open Meditations and press and hold a card to save it.',
                              textAlign: TextAlign.center,
                              style: dailyLifeText(
                                  size: 14, color: DailyLifeColors.grey),
                            ),
                            const SizedBox(height: 16),
                            DailyLifeSolidPill(
                              label: 'Open Meditations',
                              dark: true,
                              onTap: onOpenMeditations,
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else
                  Expanded(
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(18, 8, 18, 120),
                      itemCount: saved.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, i) {
                        final p = saved[i];
                        return DailyLifeGlass(
                          radius: 22,
                          fill: const Color(0xCCFFFFFF),
                          onTap: () => openDailyLifeListen(context, p),
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(14),
                                child: SizedBox(
                                  width: 56,
                                  height: 56,
                                  child: DailyLifeImage(
                                    asset: p.art,
                                    fallback: Color(p.artFallback),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(p.title,
                                    style: dailyLifeText(
                                        size: 16,
                                        weight: FontWeight.w600,
                                        color: DailyLifeColors.ink)),
                              ),
                              Text('Listen',
                                  style: dailyLifeText(
                                      size: 13,
                                      weight: FontWeight.w600,
                                      color: DailyLifeColors.orange)),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class DailyLifeProfileTab extends StatelessWidget {
  const DailyLifeProfileTab({
    super.key,
    required this.name,
    required this.onMenu,
    required this.onGuide,
  });

  final String name;
  final VoidCallback onMenu;
  final VoidCallback onGuide;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const DailyLifeImage(
          asset: DailyLifeAssets.orb,
          fallback: Color(DailyLifeAssets.orbFallback),
        ),
        const ColoredBox(color: Color(0x55FFFFFF)),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 8, 22, 120),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text('Profile',
                        style: dailyLifeText(
                            size: 28,
                            weight: FontWeight.w600,
                            color: DailyLifeColors.ink)),
                    const Spacer(),
                    DailyLifeRoundGlass(
                      tooltip: 'Menu',
                      onTap: onMenu,
                      child: const Icon(Icons.menu_rounded,
                          color: DailyLifeColors.ink),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                DailyLifeGlass(
                  radius: 28,
                  fill: const Color(0x99FFFFFF),
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name,
                          style: dailyLifeText(
                              size: 24,
                              weight: FontWeight.w600,
                              color: DailyLifeColors.ink)),
                      const SizedBox(height: 6),
                      Text('Daily Life listener',
                          style: dailyLifeText(
                              size: 14, color: DailyLifeColors.grey)),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                _ProfileRow(
                  label: 'Open Daily Life guide',
                  onTap: onGuide,
                ),
                _ProfileRow(
                  label: 'NowssB profile',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                        builder: (_) => const ProfileScreen()),
                  ),
                ),
                _ProfileRow(
                  label: 'Sound Library',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                        builder: (_) => const SoundLibraryScreen()),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: DailyLifeGlass(
        radius: 20,
        fill: const Color(0x99FFFFFF),
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Expanded(
              child: Text(label,
                  style: dailyLifeText(
                      size: 15,
                      weight: FontWeight.w500,
                      color: DailyLifeColors.ink)),
            ),
            const Icon(Icons.chevron_right_rounded, color: DailyLifeColors.ink),
          ],
        ),
      ),
    );
  }
}

Future<void> showDailyLifeMenu(
  BuildContext context, {
  required VoidCallback onGuide,
  required VoidCallback onMeditations,
  required VoidCallback onHome,
  required VoidCallback onCloseDailyLife,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        child: DailyLifeGlass(
          radius: 28,
          fill: const Color(0xE6FFFFFF),
          padding: const EdgeInsets.fromLTRB(8, 12, 8, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _MenuTile(
                label: 'Daily Life home',
                onTap: () {
                  Navigator.pop(ctx);
                  onHome();
                },
              ),
              _MenuTile(
                label: 'Meditations',
                onTap: () {
                  Navigator.pop(ctx);
                  onMeditations();
                },
              ),
              _MenuTile(
                label: 'Guide',
                onTap: () {
                  Navigator.pop(ctx);
                  onGuide();
                },
              ),
              _MenuTile(
                label: 'Sound Library',
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                        builder: (_) => const SoundLibraryScreen()),
                  );
                },
              ),
              _MenuTile(
                label: 'Back to NowssB',
                onTap: () {
                  Navigator.pop(ctx);
                  onCloseDailyLife();
                },
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: ListTile(
        title: Text(label,
            style: dailyLifeText(
                size: 16, weight: FontWeight.w500, color: DailyLifeColors.ink)),
        trailing:
            const Icon(Icons.chevron_right_rounded, color: DailyLifeColors.ink),
        onTap: onTap,
      ),
    );
  }
}
