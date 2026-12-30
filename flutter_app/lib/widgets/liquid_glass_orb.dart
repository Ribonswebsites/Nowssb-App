/// Generated scalloped liquid-glass orbs (silver, rose, indigo, amber).
///
/// Each orb is a real generated looping video on a pure white studio
/// background, with its matching still underneath for the first frame and
/// for widget tests. The white background is multiplied away so the orb
/// sits straight on whatever surface is behind it (a coloured card or the
/// white Library canvas) with no square edge.
library;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../screens/ultra/ultra_nav.dart' show OrbLoopVideo;

class LiquidGlassOrbLook {
  const LiquidGlassOrbLook({
    required this.name,
    required this.still,
    required this.loop,
    required this.card,
    required this.cardDeep,
  });

  final String name;
  final String still;
  final String loop;

  /// Card colour that matches this orb (never green).
  final Color card;
  final Color cardDeep;
}

const List<LiquidGlassOrbLook> kLiquidGlassOrbs = <LiquidGlassOrbLook>[
  LiquidGlassOrbLook(
    name: 'silver',
    still: 'assets/orbs/liquid_silver_still.jpg',
    loop: 'assets/orbs/liquid_silver_loop.mp4',
    card: Color(0xFFE3E6EC),
    cardDeep: Color(0xFFC9CED8),
  ),
  LiquidGlassOrbLook(
    name: 'rose',
    still: 'assets/orbs/liquid_rose_still.jpg',
    loop: 'assets/orbs/liquid_rose_loop.mp4',
    card: Color(0xFFF2DEE3),
    cardDeep: Color(0xFFDDBFC7),
  ),
  LiquidGlassOrbLook(
    name: 'indigo',
    still: 'assets/orbs/liquid_indigo_still.jpg',
    loop: 'assets/orbs/liquid_indigo_loop.mp4',
    card: Color(0xFFE1E3F2),
    cardDeep: Color(0xFFC3C7E2),
  ),
  LiquidGlassOrbLook(
    name: 'amber',
    still: 'assets/orbs/liquid_amber_still.jpg',
    loop: 'assets/orbs/liquid_amber_loop.mp4',
    card: Color(0xFFF2E6D4),
    cardDeep: Color(0xFFDCC7A8),
  ),
];

LiquidGlassOrbLook liquidGlassOrbAt(int index) =>
    kLiquidGlassOrbs[index.abs() % kLiquidGlassOrbs.length];

/// Index of the orb look whose still is [assetPath], or -1.
int liquidGlassOrbIndexFor(String assetPath) =>
    kLiquidGlassOrbs.indexWhere((o) => o.still == assetPath);

/// Multiplies its child onto what is already painted behind it, so white
/// pixels become the background and the orb keeps its own colours.
class MultiplyBlend extends SingleChildRenderObjectWidget {
  const MultiplyBlend({super.key, super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderMultiplyBlend();
}

class _RenderMultiplyBlend extends RenderProxyBox {
  @override
  bool get alwaysNeedsCompositing => child != null;

  @override
  void paint(PaintingContext context, Offset offset) {
    if (child == null) return;
    context.canvas.saveLayer(
      offset & size,
      Paint()..blendMode = BlendMode.multiply,
    );
    super.paint(context, offset);
    context.canvas.restore();
  }
}

class LiquidGlassOrb extends StatelessWidget {
  const LiquidGlassOrb({
    super.key,
    required this.look,
    required this.size,
    this.play = true,
    this.cutout = false,
  });

  final LiquidGlassOrbLook look;
  final double size;

  /// When false only the still is shown.
  final bool play;

  /// Meaning Store: use the transparent cut-out so the white studio
  /// background and its square edge are gone.
  final bool cutout;

  @override
  Widget build(BuildContext context) {
    // The loop is square and the scalloped rim sits near the frame.
    // Cover crops that rim. Contain, with a small inset, keeps the whole orb.
    final picture = cutout
        ? Image.asset(
            'assets/orbs/liquid_${look.name}_alpha.webp',
            fit: BoxFit.contain,
            filterQuality: FilterQuality.high,
            gaplessPlayback: true,
          )
        : Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                look.still,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.high,
                gaplessPlayback: true,
              ),
              if (play)
                OrbLoopVideo(asset: look.loop, fit: BoxFit.contain),
            ],
          );
    return SizedBox(
      width: size,
      height: size,
      child: Padding(
        padding: EdgeInsets.all(size * 0.07),
        child: cutout ? picture : MultiplyBlend(child: picture),
      ),
    );
  }
}
