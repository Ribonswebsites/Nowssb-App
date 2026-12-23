/// Home background picker: the purple wave film that has always been behind
/// the dark home, the same waves in red and in white, and still pictures of
/// the waves. Tapping a tile applies it straight away and remembers it.
library;

import 'package:nowssb/widgets/nowssb_icon.dart';
import 'package:flutter/material.dart';

import '../data/app_haptics.dart';
import '../data/settings.dart';
import 'glass_list_card.dart';

class HomeBackgroundPicker extends StatelessWidget {
  const HomeBackgroundPicker({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Settings.instance,
      builder: (context, _) {
        final s = Settings.instance;
        final imageChosen = s.homeBgImageIndex >= 0;
        final light = SettingsLightScope.of(context);
        return Container(
          key: const ValueKey('home-bg-picker'),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: light ? kLightCard : const Color(0x0FFFFFFF),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: light ? kLightLine : const Color(0x1FFFFFFF)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Home background',
                style: TextStyle(
                  color: light ? kLightInk : Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                'Pick the waves behind your home. Videos move when motion '
                'is on and stay still when it is off. Pictures always stay '
                'still.',
                style: TextStyle(
                  color: light ? kLightMuted : const Color(0x99FFFFFF),
                  fontSize: 11.5,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 14),
              const _GroupLabel('Videos'),
              const SizedBox(height: 8),
              _TileRow(
                children: [
                  for (var i = 0; i < Settings.homeBgVideos.length; i++)
                    _BgTile(
                      key: ValueKey('home-bg-video-$i'),
                      image: Settings.homeBgVideos[i]
                          .replaceAll('.mp4', '-poster.webp'),
                      label: Settings.homeBgVideoNames[i],
                      badge: Icons.play_arrow_rounded,
                      selected: !imageChosen && s.homeBgVideoIndex == i,
                      onTap: () {
                        AppHaptics.selection();
                        Settings.instance.setHomeBgVideo(i);
                      },
                    ),
                ],
              ),
              const SizedBox(height: 14),
              const _GroupLabel('Pictures'),
              const SizedBox(height: 8),
              _TileRow(
                children: [
                  for (var i = 0; i < Settings.homeBgImages.length; i++)
                    _BgTile(
                      key: ValueKey('home-bg-image-$i'),
                      image: Settings.homeBgImages[i],
                      label: Settings.homeBgImageNames[i],
                      badge: Icons.image_outlined,
                      selected: s.homeBgImageIndex == i,
                      onTap: () {
                        AppHaptics.selection();
                        Settings.instance.setHomeBgImage(i);
                      },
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

class _GroupLabel extends StatelessWidget {
  const _GroupLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: TextStyle(
          color: SettingsLightScope.of(context) ? kLightInk : const Color(0xCCFFFFFF),
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      );
}

/// Tiles share the row width evenly, so nothing is cut off on a small phone.
class _TileRow extends StatelessWidget {
  const _TileRow({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(child: children[i]),
        ],
      ],
    );
  }
}

class _BgTile extends StatelessWidget {
  const _BgTile({
    super.key,
    required this.image,
    required this.label,
    required this.badge,
    required this.selected,
    required this.onTap,
  });

  final String image;
  final String label;
  final IconData badge;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final light = SettingsLightScope.of(context);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AspectRatio(
              aspectRatio: 9 / 14,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: selected
                        ? (light ? kLightSage : Colors.white)
                        : (light ? kLightLine : const Color(0x33FFFFFF)),
                    width: selected ? 2 : 1,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(9),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(image, fit: BoxFit.cover),
                      Positioned(
                        left: 5,
                        top: 5,
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: const BoxDecoration(
                            color: Color(0x99000000),
                            shape: BoxShape.circle,
                          ),
                          child: IconlyIcon(badge, size: 12, color: Colors.white),
                        ),
                      ),
                      if (selected)
                        const Positioned(
                          right: 5,
                          top: 5,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: IconlyIcon(Icons.check_rounded,
                                size: 14, color: Colors.black),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: light
                    ? (selected ? kLightInk : kLightMuted)
                    : (selected ? Colors.white : const Color(0xB3FFFFFF)),
                fontSize: 11,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
