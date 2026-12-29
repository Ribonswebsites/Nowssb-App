import 'package:flutter/material.dart';

import '../../widgets/fast_contact_glass.dart';
import '../../features/earn/earn_v2_subpages.dart' show EarnDotMatrixText;

/// One real Player action shown as a round glass bubble in the quick tab.
class PlayerQuickOption {
  const PlayerQuickOption({
    required this.id,
    required this.label,
    required this.icon,
    required this.tint,
    required this.onTap,
    this.active = false,
  });

  final String id;
  final String label;
  final IconData icon;
  final Color tint;
  final VoidCallback onTap;
  final bool active;
}

/// Small Fast Contacts style glass button on the Player. Tapping it opens
/// the quick tab.
class PlayerQuickButton extends StatelessWidget {
  const PlayerQuickButton({super.key, required this.onTap, required this.compact});

  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final d = compact ? 46.0 : 52.0;
    return Semantics(
      button: true,
      label: 'Quick options',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: d,
              height: d,
              child: FastContactGlass(
                radius: d * 0.34,
                rim: 3,
                child: Center(
                  child: SizedBox(
                    width: d * 0.62,
                    height: d * 0.40,
                    child: Stack(
                      children: [
                        Positioned(
                          left: 0,
                          top: d * 0.08,
                          child: _mini(d * 0.26, const Color(0xFF3E7BFA)),
                        ),
                        Positioned(
                          right: 0,
                          top: d * 0.08,
                          child: _mini(d * 0.26, const Color(0xFFE0A23A)),
                        ),
                        Positioned(
                          left: d * 0.17,
                          top: 0,
                          child: _mini(d * 0.34, const Color(0xFF8B5CF6)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 5),
            const Text(
              'Quick',
              style: TextStyle(
                color: Color(0xFFF2F2F7),
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _mini(double s, Color c) => Container(
        width: s,
        height: s,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            center: const Alignment(-0.3, -0.4),
            colors: [Color.lerp(c, Colors.white, 0.35)!, c],
          ),
          border: Border.all(color: const Color(0xB3FFFFFF), width: 0.8),
        ),
      );
}

/// The quick tab: the Fast Contacts card opened up over the Player.
/// It grows out of the Quick button and shrinks back into it on close.
class PlayerQuickTab extends StatelessWidget {
  const PlayerQuickTab({
    super.key,
    required this.animation,
    required this.options,
    required this.onClose,
    required this.statusLabel,
  });

  final Animation<double> animation;
  final List<PlayerQuickOption> options;
  final VoidCallback onClose;
  final String statusLabel;

  @override
  Widget build(BuildContext context) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    return AnimatedBuilder(
      animation: curved,
      builder: (context, _) {
        final v = curved.value;
        return Stack(
          fit: StackFit.expand,
          children: [
            GestureDetector(
              key: const ValueKey('player-quick-tab-scrim'),
              behavior: HitTestBehavior.opaque,
              onTap: onClose,
              child: ColoredBox(color: Color.fromRGBO(0, 0, 0, 0.55 * v)),
            ),
            Center(
              child: Opacity(
                opacity: v.clamp(0.0, 1.0),
                child: Transform.scale(
                  scale: 0.28 + 0.72 * v,
                  alignment: const Alignment(-0.9, -0.2),
                  child: _card(context),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _card(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    final side = (w - 56).clamp(260.0, 340.0);
    return SizedBox(
      key: const ValueKey('player-quick-tab'),
      width: side,
      height: side + 24,
      child: FastContactGlass(
        radius: 46,
        rim: 9,
        padding: const EdgeInsets.fromLTRB(22, 20, 18, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(top: 4),
                    child: Text(
                      'Quick options',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w500,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                ),
                GestureDetector(
                  key: const ValueKey('player-quick-tab-close'),
                  behavior: HitTestBehavior.opaque,
                  onTap: onClose,
                  child: FastContactPill(label: statusLabel),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                _Dots(count: options.length),
                const SizedBox(width: 10),
                const Text(
                  'Player',
                  style: TextStyle(
                    color: Color(0x80FFFFFF),
                    fontSize: 15,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
            const Spacer(),
            SizedBox(
              height: side * 0.60,
              child: _BubbleCluster(options: options, onClose: onClose),
            ),
          ],
        ),
      ),
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({required this.count});
  final int count;

  @override
  Widget build(BuildContext context) {
    final text = count.toString().padLeft(2, '0');
    return EarnDotMatrixText(
      text,
      dotRadius: 2.4,
      spacing: 6.4,
      charGap: 9,
      color: const Color(0xF2FFFFFF),
    );
  }
}

class _BubbleCluster extends StatelessWidget {
  const _BubbleCluster({required this.options, required this.onClose});
  final List<PlayerQuickOption> options;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final w = c.maxWidth;
      final h = c.maxHeight;
      final d = w * 0.27;
      // Overlapping glass bubbles spread across the card, like the
      // Fast Contacts portraits (slide 2).
      final spots = <(double, double, double)>[ // left, top, scale
        (0.00, 0.40, 0.86),
        (0.20, 0.56, 1.00),
        (0.40, 0.02, 1.08),
        (0.50, 0.50, 1.00),
        (0.70, 0.30, 0.80),
        (0.73, 0.52, 0.96),
      ];
      // Paint smaller / higher bubbles first so larger ones overlap them.
      final order = [4, 0, 2, 5, 1, 3];
      return Stack(
        clipBehavior: Clip.none,
        children: [
          for (final i in order)
            if (i < options.length)
              Positioned(
                left: w * spots[i].$1,
                top: h * spots[i].$2,
                child: _OptionBubble(
                  option: options[i],
                  size: d * spots[i].$3,
                  onTap: () {
                    onClose();
                    options[i].onTap();
                  },
                ),
              ),
        ],
      );
    });
  }
}

class _OptionBubble extends StatelessWidget {
  const _OptionBubble({
    required this.option,
    required this.size,
    required this.onTap,
  });

  final PlayerQuickOption option;
  final double size;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: option.label,
      child: GestureDetector(
        key: ValueKey('player-quick-option-${option.id}'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: size,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FastContactBubble(
                size: size,
                tint: option.tint,
                glow: option.active ? Colors.white : null,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      option.icon,
                      color: Colors.white,
                      size: size * 0.34,
                    ),
                    SizedBox(height: size * 0.03),
                    Text(
                      option.label,
                      maxLines: 1,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: const Color(0xF2FFFFFF),
                        fontSize: (size * 0.15).clamp(8.5, 12.0),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
