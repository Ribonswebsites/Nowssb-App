/// NowssB Plus — the switch that makes still backgrounds move.
///
/// Off, every page background in the app is its clip's own first frame: a
/// picture, costing nothing, and the pool is never even asked for a decoder.
/// On, those same backgrounds play.
///
/// It is off by default and this page says why in plain words rather than
/// hiding it: moving pictures cost battery, and someone should be able to
/// decide that for themselves.
library;

import 'package:nowssb/widgets/nowssb_icon.dart';
import '../widgets/glass_list_card.dart';
import '../widgets/nwsb_choice_chip.dart';

import 'package:flutter/material.dart';

import '../data/settings.dart';
import '../theme/tokens.dart';
import '../widgets/nowssb_plus_intro.dart';
import '../widgets/concept/r27/how_it_works.dart';
import '../widgets/banner_mix.dart';
import '../widgets/page_shell.dart';
import '../widgets/home_background_picker.dart';
import '../admin/template/editable.dart';
import '../admin/layout/layout_sections.dart';

/// Which part of NowssB Plus a caller opens. [all] is the full page behind
/// its intro; the other two open straight onto one chooser — the Drop Studio
/// "Background" door (the video list) and "Start art" door (the still list,
/// the one that writes `nwsb_fashplus_image`).
enum FashionPlusMode { all, background, startArt }

/// Zen Plus and its Background / Start art doors keep the previous dark glass
/// look on a plain solid black page — no background video behind them
/// (Ribon, Dec 18).
const _kSolidDark = ColoredBox(color: Color(0xFF000000));

class FashionPlusScreen extends StatefulWidget {
  const FashionPlusScreen({super.key, this.mode = FashionPlusMode.all});

  final FashionPlusMode mode;

  @override
  State<FashionPlusScreen> createState() => _FashionPlusScreenState();
}

class _FashionPlusScreenState extends State<FashionPlusScreen> {
  @override
  void initState() {
    super.initState();
    Settings.instance.addListener(_onSettings);
  }

  @override
  void dispose() {
    Settings.instance.removeListener(_onSettings);
    super.dispose();
  }

  void _onSettings() {
    if (mounted) setState(() {});
  }

  /// What the switch actually changes. Named rather than counted, because
  /// "7 changes" tells nobody anything.
  static const _changes = [
    ('Page backgrounds', 'Every store, library and intro page'),
    ('The homes', 'The top of the home and its videos'),
    ('The screens', 'The video screens on both homes'),
    ('The banners', 'The wide videos on the home'),
    ('The word page', 'The video behind a word'),
    ('The Sound Library', 'Its background'),
    ('This page', 'Zen Plus itself'),
  ];

  @override
  Widget build(BuildContext context) {
    final on = Settings.instance.fashionPlus;
    if (widget.mode != FashionPlusMode.all) {
      final video = widget.mode == FashionPlusMode.background;
      return PageShell(
        background: _kSolidDark,
        eyebrow: 'NowssB Plus',
        title: video ? 'Background' : 'Start art',
        film: 'assets/video/fashion-plus-bg-6.mp4',
        fashionDim: true,
        onBack: () => Navigator.of(context).maybePop(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            sliver: SliverList.list(
              children: [
                if (video) ...[
                  _Switch(
                    on: on,
                    onChanged: (v) => Settings.instance.setFashionPlus(v),
                  ),
                  const SizedBox(height: 14),
                ],
                if (video)
                  const HomeBackgroundPicker()
                else
                  const _BackgroundChooser(videos: false),
              ],
            ),
          ),
        ],
      );
    }

    return NowssbPlusIntro(
      onBack: () => Navigator.of(context).maybePop(),
      child: r27Guide(
        'plus',
        r27PlusGuide,
        PageShell(
          background: _kSolidDark,
          eyebrow: 'NowssB Plus',
          title: 'Motion',
          film: 'assets/video/fashion-plus-bg-6.mp4',
          fashionDim: true,
          onBack: () => Navigator.of(context).maybePop(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverList.list(
                // Server-driven order (Admin → UI Editor); bundled order by default.
                children: layoutChildren(context, 'fashionplus', [
                  LSection(
                    'switch',
                    'NowssB Plus switch',
                    _Switch(
                      on: on,
                      onChanged: (v) => Settings.instance.setFashionPlus(v),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const LSection('banners', 'Banner mix', BannerMix(seed: 2)),
                  const SizedBox(height: 14),
                  const LSection(
                    'home_background',
                    'Home background',
                    HomeBackgroundPicker(),
                  ),
                  const SizedBox(height: 24),
                  LSection(
                    'changes',
                    'What the switch touches',
                    GlassListCard(
                      margin: EdgeInsets.zero,
                      icon: Icons.auto_awesome_motion_outlined,
                      overline: 'What the switch touches',
                      title: 'Seven things',
                      children: [
                        for (final (title, sub) in _changes)
                          GlassTile(
                            icon: on
                                ? Icons.play_arrow_rounded
                                : Icons.image_outlined,
                            title: title,
                            sub: sub,
                            trailing: const SizedBox.shrink(),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  const LSection('cost', 'Cost', _Cost()),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Switch extends StatelessWidget {
  const _Switch({required this.on, required this.onChanged});
  final bool on;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Settings.instance,
      builder: (context, _) {
        final currentOn = Settings.instance.fashionPlus;
        return GestureDetector(
          onTap: () => onChanged(!currentOn),
          behavior: HitTestBehavior.opaque,
          child: GlassListCard(
            margin: EdgeInsets.zero,
            icon: currentOn ? Icons.play_arrow_rounded : Icons.pause_rounded,
            overline: 'NowssB Plus',
            title: currentOn ? 'Motion is on' : 'Motion is off',
            subtitle: currentOn
                ? 'Backgrounds move'
                : 'Backgrounds stay still',
            trailing: Switch(
              value: currentOn,
              onChanged: onChanged,
              activeThumbColor: Colors.white,
              activeTrackColor: const Color(0x59FFFFFF),
              inactiveThumbColor: Colors.white,
              inactiveTrackColor: const Color(0x26FFFFFF),
            ),
          ),
        );
      },
    );
  }
}

class _BackgroundChooser extends StatelessWidget {
  const _BackgroundChooser({this.videos});

  /// null: follow the switch (videos when motion is on). true / false: pin
  /// the video list or the start-art stills.
  final bool? videos;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Settings.instance,
      builder: (_, __) {
        final settings = Settings.instance;
        final motionOn = videos ?? settings.fashionPlus;
        final pinnedStill = videos == false;
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0x0FFFFFFF),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0x1FFFFFFF)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                motionOn
                    ? 'Selected NowssB Plus video'
                    : pinnedStill
                    ? 'Start art'
                    : 'Background when motion is off',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                motionOn
                    ? 'This video plays behind every page.'
                    : 'Choose one still for every page, or keep default black.',
                style: const TextStyle(
                  color: Color(0x99FFFFFF),
                  fontSize: 11.5,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              if (motionOn)
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (var i = 0; i < Settings.fashionVideos.length; i++)
                      _BackgroundChoice(
                        label: Settings.fashionVideoNames[i],
                        selected: settings.fashionVideoIndex == i,
                        onTap: () => Settings.instance.setFashionVideo(i),
                      ),
                  ],
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _BackgroundChoice(
                      label: 'Default black',
                      selected: settings.fashionImageIndex < 0,
                      onTap: () => Settings.instance.setFashionImage(null),
                    ),
                    for (var i = 0; i < Settings.fashionImages.length; i++)
                      _BackgroundChoice(
                        label: Settings.fashionImageName(i),
                        selected: settings.fashionImageIndex == i,
                        onTap: () => Settings.instance.setFashionImage(i),
                      ),
                  ],
                ),
            ],
          ),
        );
      },
    );
  }
}

class _BackgroundChoice extends StatelessWidget {
  const _BackgroundChoice({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => NwsbChoiceChip(
    label: EditableLabel('fashion_plus.BackgroundChoice', label),
    selected: selected,
    onSelected: (_) => onTap(),
  );
}

class _Cost extends StatelessWidget {
  const _Cost();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0x0FFFFFFF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0x14FFFFFF)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconlyIcon(
            Icons.battery_saver_outlined,
            size: 16,
            color: Colors.white,
          ),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'With motion off, backgrounds stay still and use almost no '
              'battery. With it on, only a few videos play at once, so your '
              'battery lasts.',
              style: TextStyle(
                fontSize: 12,
                color: Color(0x99FFFFFF),
                height: 1.55,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
