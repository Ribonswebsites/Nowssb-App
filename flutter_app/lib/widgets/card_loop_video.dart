/// Small looping 3D glass clips for home cards (My Notes and Featured).
///
/// The poster still always paints first (and is all widget tests see), the
/// muted loop fades in on top once it is ready. These are card videos, so
/// the Still setting does not stop them; only the platform reduce-motion
/// switch keeps the still.
import 'package:flutter/material.dart';

import '../screens/ultra/ultra_nav.dart' show OrbLoopVideo;

/// One colour-matched 3D clip and its first-frame still.
class CardClip {
  const CardClip(this.name);
  final String name;
  String get video => 'assets/cards/${name}_3d.mp4';
  String get poster => 'assets/cards/${name}_3d.jpg';
}

/// My Notes cards, in card order: peach-rose, teal-aqua, lavender, amber-cream.
const kNoteCardClips = <CardClip>[
  CardClip('note_peach'),
  CardClip('note_teal'),
  CardClip('note_lavender'),
  CardClip('note_amber'),
];

/// Featured word cards: copper-bronze, smoky indigo, plum, deep teal.
const kFeaturedCardClips = <CardClip>[
  CardClip('feat_copper'),
  CardClip('feat_indigo'),
  CardClip('feat_plum'),
  CardClip('feat_teal'),
];

class CardLoopVideo extends StatelessWidget {
  const CardLoopVideo({super.key, required this.clip, this.alignment = Alignment.center});

  final CardClip clip;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          clip.poster,
          fit: BoxFit.cover,
          alignment: alignment,
          gaplessPlayback: true,
          errorBuilder: (_, __, ___) => const SizedBox.shrink(),
        ),
        if (!still) OrbLoopVideo(key: ValueKey(clip.video), asset: clip.video),
      ],
    );
  }
}
