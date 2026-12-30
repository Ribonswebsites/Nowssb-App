/// Picture for a progress word.
///
/// A word with its own image uses that image. Everything else uses the
/// bundled sound-meditation fallback.
library;

import 'package:flutter/material.dart';

import '../../data/word_art.dart';
import '../../media/nwsb_image.dart';
import 'progress_look.dart';

class ProgressPicture extends StatelessWidget {
  const ProgressPicture({
    super.key,
    required this.word,
    required this.fallbackIndex,
    this.fit = BoxFit.cover,
  });

  final String word;
  final int fallbackIndex;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: WordArt.instance,
      builder: (context, _) {
        final fallback = progressItemAsset(fallbackIndex);
        final src = WordArt.instance.imageFor(word, '').trim();
        if (src.startsWith('http')) {
          return NwsbImage(
            url: src,
            fit: fit,
            fallback: Image.asset(fallback, fit: fit),
          );
        }
        if (src.startsWith('assets/')) {
          return Image.asset(src, fit: fit, errorBuilder: (_, __, ___) => Image.asset(fallback, fit: fit));
        }
        return Image.asset(fallback, fit: fit);
      },
    );
  }
}

/// True when this word already has its own picture.
bool progressWordHasImage(String word) => WordArt.instance.imageFor(word, '').trim().isNotEmpty;

/// Fades the outer edges of a hero so a photo does not show a hard rectangle.
class ProgressEdgeFade extends StatelessWidget {
  const ProgressEdgeFade({
    super.key,
    required this.child,
    this.top = 0.10,
    this.bottom = 0.08,
    this.side = 0.08,
  });

  final Widget child;
  final double top;
  final double bottom;
  final double side;

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (rect) {
        return LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [Color(0x00FFFFFF), Color(0xFFFFFFFF), Color(0xFFFFFFFF), Color(0x00FFFFFF)],
          stops: [0, top, 1 - bottom, 1],
        ).createShader(rect);
      },
      child: ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (rect) {
          return LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: const [Color(0x00FFFFFF), Color(0xFFFFFFFF), Color(0xFFFFFFFF), Color(0x00FFFFFF)],
            stops: [0, side, 1 - side, 1],
          ).createShader(rect);
        },
        child: child,
      ),
    );
  }
}
