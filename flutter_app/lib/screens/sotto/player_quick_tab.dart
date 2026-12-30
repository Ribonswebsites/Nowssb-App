import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../player_dycp_kit.dart' show PrismLoopVideo;

/// Lets the Player's own back handling close an open quick tab first.
class PlayerQuickTabBack {
  PlayerQuickTabBack._();

  /// Set by the Player Home while it is mounted.
  static bool Function()? closeIfOpen;
}

enum PlayerQuickMode { starter, resonance }

/// Swappable quick-tab artwork. Replace these files to change the backdrop
/// without touching the glass layout.
class PlayerQuickTabArt {
  PlayerQuickTabArt._();

  static const backdrop = 'assets/images/player_quick_tab_haze.jpg';
  static const backdropBlur = 'assets/images/player_quick_tab_haze_blur.jpg';
  static const backdropVideo = 'assets/flutter_video/player_quick_tab_haze.mp4';
  static const mark = 'assets/icons/nowssb-mark-clear.png';
  static const backdropAlign = Alignment(0.42, -0.18);
}

enum PlayerQuickIcon { loop, shuffle, sounds, stage, meaning, routine, play, practice, library, like, mix, live }

/// One quick action shown on a frosted glass petal.
class PlayerQuickPetal {
  const PlayerQuickPetal({
    required this.id,
    required this.label,
    required this.icon,
    required this.headlineLead,
    required this.headlineRest,
    required this.headlineSecond,
    required this.subtitle,
    required this.actionLabel,
    required this.onConfirm,
    this.active = false,
  });

  final String id;
  final String label;
  final PlayerQuickIcon icon;
  final String headlineLead;
  final String headlineRest;
  final String headlineSecond;
  final String subtitle;
  final String actionLabel;
  final VoidCallback onConfirm;

  /// Loop / Shuffle / Like can already be on.
  final bool active;
}

/// Full-screen Player quick tab matched to Instagram DZfncEBDKKn slide 3:
/// white NowssB mark, Starter / Resonance pill, six liquid-glass petals around
/// a bright core, two-line headline, and a wide white action button.
class PlayerQuickTab extends StatelessWidget {
  const PlayerQuickTab({
    super.key,
    required this.animation,
    required this.petals,
    required this.selectedId,
    required this.mode,
    required this.onSelect,
    required this.onMode,
    required this.onConfirm,
    required this.onClose,
  });

  final Animation<double> animation;
  final List<PlayerQuickPetal> petals;
  final String selectedId;
  final PlayerQuickMode mode;
  final ValueChanged<String> onSelect;
  final ValueChanged<PlayerQuickMode> onMode;
  final VoidCallback onConfirm;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    return FadeTransition(
      opacity: curved,
      child: LayoutBuilder(
        builder: (context, c) {
          final w = c.maxWidth;
          final h = c.maxHeight;
          final pad = MediaQuery.paddingOf(context);
          final selected = petals.cast<PlayerQuickPetal?>().firstWhere(
                (p) => p!.id == selectedId,
                orElse: () => petals.isEmpty ? null : petals.first,
              );

          return RepaintBoundary(
            child: Material(
              color: Colors.transparent,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  const _HazeBackdrop(),
                  Positioned.fill(
                    child: _PetalStage(
                      petals: petals,
                      selectedId: selected?.id ?? selectedId,
                      onSelect: onSelect,
                      animation: curved,
                    ),
                  ),
                  SafeArea(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        w < 370 ? 16 : 22,
                        6,
                        w < 370 ? 16 : 22,
                        math.max(10, pad.bottom > 0 ? 6 : 14),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _TopBar(
                            mode: mode,
                            onMode: onMode,
                            onClose: onClose,
                            compact: w < 370,
                          ),
                          const Spacer(),
                          if (selected != null) ...[
                            _Headline(petal: selected, width: w),
                            const SizedBox(height: 8),
                            Text(
                              selected.subtitle,
                              key: const ValueKey('player-quick-subtitle'),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontWeight: FontWeight.w300,
                                fontSize: w < 370 ? 12.5 : 13.5,
                                height: 1.25,
                                color: const Color(0xB3FFFFFF),
                              ),
                            ),
                            SizedBox(height: w < 370 ? 14 : 18),
                            _ActionButton(
                              label: selected.actionLabel,
                              onTap: onConfirm,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _HazeBackdrop extends StatelessWidget {
  const _HazeBackdrop();

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const PrismLoopVideo(
          asset: PlayerQuickTabArt.backdropVideo,
          still: PlayerQuickTabArt.backdrop,
          fit: BoxFit.cover,
          alignment: PlayerQuickTabArt.backdropAlign,
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0x14FFFFFF),
                Color(0x00FFFFFF),
                Color(0x335E86A4),
              ],
              stops: [0.0, 0.42, 1.0],
            ),
          ),
        ),
      ],
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.mode,
    required this.onMode,
    required this.onClose,
    required this.compact,
  });

  final PlayerQuickMode mode;
  final ValueChanged<PlayerQuickMode> onMode;
  final VoidCallback onClose;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: compact ? 46 : 52,
      child: Row(
        children: [
          Semantics(
            button: true,
            label: 'Back to player',
            child: GestureDetector(
              key: const ValueKey('player-quick-back'),
              behavior: HitTestBehavior.opaque,
              onTap: onClose,
              child: SizedBox(
                width: compact ? 40 : 44,
                height: compact ? 40 : 44,
                child: ColorFiltered(
                  colorFilter: const ColorFilter.mode(
                    Color(0xF2FFFFFF),
                    BlendMode.srcIn,
                  ),
                  child: Image.asset(
                    PlayerQuickTabArt.mark,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const CustomPaint(
                      painter: _MarkPainter(),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const Spacer(),
          _ModeToggle(mode: mode, onMode: onMode, compact: compact),
        ],
      ),
    );
  }
}

class _ModeToggle extends StatelessWidget {
  const _ModeToggle({
    required this.mode,
    required this.onMode,
    required this.compact,
  });

  final PlayerQuickMode mode;
  final ValueChanged<PlayerQuickMode> onMode;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final h = compact ? 36.0 : 40.0;
    final w = compact ? 188.0 : 208.0;
    return ClipRRect(
      borderRadius: BorderRadius.circular(99),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          key: const ValueKey('player-quick-mode'),
          width: w,
          height: h,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: const Color(0x66101820),
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: const Color(0x33FFFFFF), width: 0.6),
          ),
          child: Row(
            children: [
              Expanded(
                child: _ModeChip(
                  key: const ValueKey('player-quick-mode-starter'),
                  label: 'Starter',
                  selected: mode == PlayerQuickMode.starter,
                  onTap: () => onMode(PlayerQuickMode.starter),
                ),
              ),
              Expanded(
                child: _ModeChip(
                  key: const ValueKey('player-quick-mode-resonance'),
                  label: 'Resonance',
                  selected: mode == PlayerQuickMode.resonance,
                  onTap: () => onMode(PlayerQuickMode.resonance),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModeChip extends StatelessWidget {
  const _ModeChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? const Color(0xF5FFFFFF) : Colors.transparent,
          borderRadius: BorderRadius.circular(99),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Outfit',
            fontWeight: FontWeight.w400,
            fontSize: 13.5,
            color: selected ? const Color(0xFF2A2A2E) : const Color(0xD9FFFFFF),
          ),
        ),
      ),
    );
  }
}

class _Headline extends StatelessWidget {
  const _Headline({required this.petal, required this.width});

  final PlayerQuickPetal petal;
  final double width;

  @override
  Widget build(BuildContext context) {
    final size = width < 370 ? 32.0 : 36.0;
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: petal.headlineLead,
            style: const TextStyle(
              color: Color(0xF5FFFFFF),
              fontWeight: FontWeight.w500,
            ),
          ),
          TextSpan(
            text: petal.headlineRest,
            style: const TextStyle(
              color: Color(0x99FFFFFF),
              fontWeight: FontWeight.w400,
            ),
          ),
          const TextSpan(text: '\n'),
          TextSpan(
            text: petal.headlineSecond,
            style: const TextStyle(
              color: Color(0x8CFFFFFF),
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
      key: const ValueKey('player-quick-headline'),
      style: TextStyle(
        fontFamily: 'Outfit',
        fontSize: size,
        height: 1.05,
        letterSpacing: -0.6,
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        key: const ValueKey('player-quick-confirm'),
        onTap: onTap,
        child: Container(
          height: 56,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: const Color(0xF7FFFFFF),
            borderRadius: BorderRadius.circular(99),
            boxShadow: const [
              BoxShadow(
                color: Color(0x33000000),
                blurRadius: 18,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: 'Outfit',
              fontWeight: FontWeight.w500,
              fontSize: 16,
              color: Color(0xFF1C1C1E),
            ),
          ),
        ),
      ),
    );
  }
}

class _PetalStage extends StatelessWidget {
  const _PetalStage({
    required this.petals,
    required this.selectedId,
    required this.onSelect,
    required this.animation,
  });

  final List<PlayerQuickPetal> petals;
  final String selectedId;
  final ValueChanged<String> onSelect;
  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        return LayoutBuilder(
          builder: (context, c) {
            final size = Size(c.maxWidth, c.maxHeight);
            return Stack(
              fit: StackFit.expand,
              children: [
                for (final i in _drawOrder(petals, selectedId))
                  if (i < petals.length)
                    _PetalView(
                      petal: petals[i],
                      spec: _kPetals[i],
                      selected: petals[i].id == selectedId,
                      onSelect: onSelect,
                      progress: animation.value,
                      screen: size,
                    ),
                IgnorePointer(
                  child: CustomPaint(
                    painter: _GlowPainter(progress: animation.value),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

List<int> _drawOrder(List<PlayerQuickPetal> petals, String selectedId) {
  final order = <int>[5, 0, 2, 4, 3, 1];
  final selected = petals.indexWhere((p) => p.id == selectedId);
  if (selected >= 0) {
    order.remove(selected);
    order.add(selected);
  }
  return order;
}

class _PetalSpec {
  const _PetalSpec({
    required this.corners,
    required this.icon,
    required this.label,
  });

  /// Rounded-triangle corners in 0–1 screen space. The first corner points
  /// toward the bright core, matching deskewed slide 3.
  final List<Offset> corners;
  final Offset icon;
  final Offset label;
}

// Screen fractions from the deskewed slide 3 phone UI.
const _kPetals = <_PetalSpec>[
  // 0 top, tip down toward the core
  _PetalSpec(
    icon: Offset(0.600, 0.278),
    label: Offset(0.600, 0.314),
    corners: [
      Offset(0.500, 0.478),
      Offset(0.385, 0.200),
      Offset(0.815, 0.278),
    ],
  ),
  // 1 upper-right, tip toward the core
  _PetalSpec(
    icon: Offset(0.800, 0.358),
    label: Offset(0.800, 0.394),
    corners: [
      Offset(0.505, 0.448),
      Offset(0.685, 0.250),
      Offset(0.990, 0.455),
    ],
  ),
  // 2 right
  _PetalSpec(
    icon: Offset(0.800, 0.530),
    label: Offset(0.800, 0.566),
    corners: [
      Offset(0.515, 0.455),
      Offset(0.990, 0.420),
      Offset(0.815, 0.700),
    ],
  ),
  // 3 lower-right
  _PetalSpec(
    icon: Offset(0.610, 0.612),
    label: Offset(0.610, 0.648),
    corners: [
      Offset(0.500, 0.455),
      Offset(0.800, 0.705),
      Offset(0.445, 0.740),
    ],
  ),
  // 4 lower-left
  _PetalSpec(
    icon: Offset(0.390, 0.612),
    label: Offset(0.390, 0.648),
    corners: [
      Offset(0.500, 0.455),
      Offset(0.555, 0.740),
      Offset(0.200, 0.705),
    ],
  ),
  // 5 left
  _PetalSpec(
    icon: Offset(0.200, 0.500),
    label: Offset(0.200, 0.536),
    corners: [
      Offset(0.495, 0.448),
      Offset(0.185, 0.700),
      Offset(0.010, 0.420),
    ],
  ),
];

Path _petalPath(List<Offset> corners, Size size) {
  final pts = [
    for (final p in corners) Offset(p.dx * size.width, p.dy * size.height),
  ];
  final radius = size.width * 0.155;
  final path = Path();
  for (var i = 0; i < 3; i++) {
    final prev = pts[(i + 2) % 3];
    final curr = pts[i];
    final next = pts[(i + 1) % 3];
    final v1 = curr - prev;
    final v2 = next - curr;
    final d1 = v1.distance;
    final d2 = v2.distance;
    if (d1 < 1 || d2 < 1) continue;
    final r1 = math.min(radius, d1 * 0.48);
    final r2 = math.min(radius, d2 * 0.48);
    final a = curr - v1 * (r1 / d1);
    final b = curr + v2 * (r2 / d2);
    if (i == 0) {
      path.moveTo(a.dx, a.dy);
    } else {
      path.lineTo(a.dx, a.dy);
    }
    path.quadraticBezierTo(curr.dx, curr.dy, b.dx, b.dy);
  }
  path.close();
  return path;
}

class _PetalView extends StatelessWidget {
  const _PetalView({
    required this.petal,
    required this.spec,
    required this.selected,
    required this.onSelect,
    required this.progress,
    required this.screen,
  });

  final PlayerQuickPetal petal;
  final _PetalSpec spec;
  final bool selected;
  final ValueChanged<String> onSelect;
  final double progress;
  final Size screen;

  @override
  Widget build(BuildContext context) {
    return Builder(
      builder: (context) {
        final size = screen;
        final path = _petalPath(spec.corners, size);
        final bounds = path.getBounds().inflate(8);
        final local = path.shift(-bounds.topLeft);
        final icon = Offset(
          spec.icon.dx * size.width - bounds.left,
          spec.icon.dy * size.height - bounds.top,
        );
        final label = Offset(
          spec.label.dx * size.width - bounds.left,
          spec.label.dy * size.height - bounds.top,
        );
        final iconSize = size.width * 0.055;
        final fontSize = size.width * 0.032;

        return Positioned.fromRect(
          rect: bounds,
          child: Opacity(
            opacity: progress.clamp(0.0, 1.0),
            child: Transform.scale(
              scale: 0.94 + 0.06 * progress,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _PetalShadowPainter(local, selected: selected),
                      ),
                    ),
                  ),
                  ClipPath(
                    clipper: _PathClipper(local),
                    child: GestureDetector(
                      key: ValueKey('player-quick-petal-${petal.id}'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onSelect(petal.id),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Positioned(
                            left: -bounds.left,
                            top: -bounds.top,
                            width: size.width,
                            height: size.height,
                            child: Image.asset(
                              PlayerQuickTabArt.backdropBlur,
                              fit: BoxFit.cover,
                              alignment: PlayerQuickTabArt.backdropAlign,
                              errorBuilder: (_, __, ___) => const CustomPaint(
                                painter: _PaintedHazePainter(),
                              ),
                            ),
                          ),
                          CustomPaint(
                            painter: _PetalGlassPainter(
                              local,
                              selected: selected,
                            ),
                          ),
                          Positioned(
                            left: icon.dx - iconSize / 2,
                            top: icon.dy - iconSize / 2,
                            width: iconSize,
                            height: iconSize,
                            child: CustomPaint(
                              painter: _QuickIconPainter(
                                petal.icon,
                                color: selected
                                    ? const Color(0xF2FFFFFF)
                                    : const Color(0xE6FFFFFF),
                              ),
                            ),
                          ),
                          Positioned(
                            left: label.dx - bounds.width * 0.42,
                            width: bounds.width * 0.84,
                            top: label.dy - fontSize * 0.55,
                            child: Text(
                              petal.label,
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontWeight: FontWeight.w300,
                                fontSize: fontSize,
                                height: 1.1,
                                color: selected
                                    ? const Color(0xF2FFFFFF)
                                    : const Color(0xE6FFFFFF),
                                shadows: const [
                                  Shadow(
                                    color: Color(0x66081420),
                                    blurRadius: 6,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PathClipper extends CustomClipper<Path> {
  _PathClipper(this.path);
  final Path path;
  @override
  Path getClip(Size size) => path;
  @override
  bool shouldReclip(covariant _PathClipper old) => old.path != path;
}

class _PetalShadowPainter extends CustomPainter {
  _PetalShadowPainter(this.path, {required this.selected});
  final Path path;
  final bool selected;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      path.shift(const Offset(0, 5)),
      Paint()
        ..color = Color(selected ? 0x33081420 : 0x28081420)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
  }

  @override
  bool shouldRepaint(covariant _PetalShadowPainter old) =>
      old.selected != selected || old.path != path;
}

class _PetalGlassPainter extends CustomPainter {
  _PetalGlassPainter(this.path, {required this.selected});
  final Path path;
  final bool selected;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.save();
    canvas.clipPath(path);

    if (selected) {
      canvas.drawPath(
        path,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xB8FFF8F2),
              Color(0x99F4EBE4),
              Color(0x80E4EEF4),
            ],
          ).createShader(rect),
      );
    } else {
      canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white.withValues(alpha: 0.18),
              const Color(0xFFD5E4EE).withValues(alpha: 0.08),
              const Color(0xFF9BB8C8).withValues(alpha: 0.14),
            ],
          ).createShader(rect),
      );
    }

    // Volumetric inner glow, stronger toward the bright core.
    final glowCenter = Offset(size.width * 0.42, size.height * 0.58);
    canvas.drawCircle(
      glowCenter,
      size.shortestSide * 0.72,
      Paint()
        ..shader = ui.Gradient.radial(
          glowCenter,
          size.shortestSide * 0.72,
          [
            Colors.white.withValues(alpha: selected ? 0.42 : 0.16),
            Colors.white.withValues(alpha: selected ? 0.12 : 0.04),
            Colors.white.withValues(alpha: 0),
          ],
          const [0.0, 0.45, 1.0],
        ),
    );

    // Soft inner rim.
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = selected ? 12 : 9
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5)
        ..color = Colors.white.withValues(alpha: selected ? 0.82 : 0.55),
    );

    // Refractive outer lip.
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = selected ? 2.8 : 2.0
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.8)
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: selected ? 0.95 : 0.55),
            Colors.white.withValues(alpha: selected ? 0.45 : 0.18),
            Colors.white.withValues(alpha: selected ? 0.8 : 0.38),
          ],
        ).createShader(rect),
    );

    // Specular sweep along the upper edge.
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 16
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10)
        ..color = Colors.white.withValues(alpha: selected ? 0.28 : 0.10),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PetalGlassPainter old) =>
      old.selected != selected || old.path != path;
}

class _GlowPainter extends CustomPainter {
  _GlowPainter({required this.progress});
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width * 0.50, size.height * 0.448);
    final r = size.width * 0.11 * (0.85 + 0.15 * progress);
    canvas.drawCircle(
      c,
      r * 2.6,
      Paint()
        ..shader = ui.Gradient.radial(c, r * 2.4, const [
          Color(0xF2FFFFFF),
          Color(0x99FFFFFF),
          Color(0x33EAF4FF),
          Color(0x00FFFFFF),
        ], const [
          0.0,
          0.18,
          0.48,
          1.0,
        ]),
    );
    canvas.drawCircle(
      c,
      r * 0.28,
      Paint()..color = const Color(0xFFFFFFFF),
    );
  }

  @override
  bool shouldRepaint(covariant _GlowPainter old) => old.progress != progress;
}

class _QuickIconPainter extends CustomPainter {
  _QuickIconPainter(this.icon, {required this.color});
  final PlayerQuickIcon icon;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.075
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final s = size.width;
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    switch (icon) {
      case PlayerQuickIcon.loop:
        canvas.drawArc(
          Rect.fromCircle(center: Offset.zero, radius: s * 0.28),
          0.4,
          4.6,
          false,
          p,
        );
        final tip = Path()
          ..moveTo(s * 0.18, -s * 0.22)
          ..lineTo(s * 0.30, -s * 0.08)
          ..lineTo(s * 0.12, -s * 0.04);
        canvas.drawPath(tip, p);
      case PlayerQuickIcon.shuffle:
        canvas.drawLine(Offset(-s * 0.28, -s * 0.16), Offset(s * 0.10, 0.16 * s), p);
        canvas.drawLine(Offset(-s * 0.28, s * 0.16), Offset(s * 0.10, -0.16 * s), p);
        canvas.drawLine(Offset(s * 0.10, -s * 0.16), Offset(s * 0.28, -s * 0.16), p);
        canvas.drawLine(Offset(s * 0.10, s * 0.16), Offset(s * 0.28, s * 0.16), p);
      case PlayerQuickIcon.sounds:
        canvas.drawLine(Offset(-s * 0.08, s * 0.22), Offset(-s * 0.08, -s * 0.18), p);
        canvas.drawLine(Offset(-s * 0.08, -s * 0.18), Offset(s * 0.22, -s * 0.26), p);
        canvas.drawLine(Offset(s * 0.22, -s * 0.26), Offset(s * 0.22, s * 0.12), p);
        canvas.drawCircle(Offset(-s * 0.16, s * 0.22), s * 0.08, p);
        canvas.drawCircle(Offset(s * 0.14, s * 0.14), s * 0.08, p);
      case PlayerQuickIcon.stage:
        for (final x in [-0.22, -0.08, 0.08, 0.22]) {
          final h = (x.abs() < 0.1 ? 0.28 : 0.18) * s;
          canvas.drawLine(Offset(x * s, h), Offset(x * s, -h), p);
        }
      case PlayerQuickIcon.meaning:
        final book = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: s * 0.52, height: s * 0.42),
          Radius.circular(s * 0.04),
        );
        canvas.drawRRect(book, p);
        canvas.drawLine(Offset(0, -s * 0.21), Offset(0, s * 0.21), p);
      case PlayerQuickIcon.routine:
        final r = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(0, s * 0.04), width: s * 0.50, height: s * 0.44),
          Radius.circular(s * 0.06),
        );
        canvas.drawRRect(r, p);
        canvas.drawLine(Offset(-s * 0.25, -s * 0.06), Offset(s * 0.25, -s * 0.06), p);
        canvas.drawLine(Offset(-s * 0.12, -s * 0.22), Offset(-s * 0.12, -s * 0.12), p);
        canvas.drawLine(Offset(s * 0.12, -s * 0.22), Offset(s * 0.12, -s * 0.12), p);
      case PlayerQuickIcon.play:
        final tri = Path()
          ..moveTo(-s * 0.12, -s * 0.20)
          ..lineTo(s * 0.22, 0)
          ..lineTo(-s * 0.12, s * 0.20)
          ..close();
        canvas.drawPath(tri, p);
      case PlayerQuickIcon.practice:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(0, -s * 0.04), width: s * 0.22, height: s * 0.36),
            Radius.circular(s * 0.11),
          ),
          p,
        );
        canvas.drawArc(
          Rect.fromCircle(center: Offset(0, s * 0.02), radius: s * 0.22),
          0.2,
          2.7,
          false,
          p,
        );
        canvas.drawLine(Offset(0, s * 0.24), Offset(0, s * 0.32), p);
      case PlayerQuickIcon.library:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: s * 0.50, height: s * 0.40),
            Radius.circular(s * 0.05),
          ),
          p,
        );
        canvas.drawLine(Offset(-s * 0.12, -s * 0.08), Offset(s * 0.12, -s * 0.08), p);
        canvas.drawLine(Offset(-s * 0.12, s * 0.06), Offset(s * 0.12, s * 0.06), p);
      case PlayerQuickIcon.like:
        final heart = Path()
          ..moveTo(0, s * 0.22)
          ..cubicTo(-s * 0.32, 0, -s * 0.22, -s * 0.24, 0, -s * 0.08)
          ..cubicTo(s * 0.22, -s * 0.24, s * 0.32, 0, 0, s * 0.22);
        canvas.drawPath(heart, p);
      case PlayerQuickIcon.mix:
        canvas.drawLine(Offset(-s * 0.22, -s * 0.18), Offset(-s * 0.22, s * 0.18), p);
        canvas.drawLine(Offset(0, -s * 0.18), Offset(0, s * 0.18), p);
        canvas.drawLine(Offset(s * 0.22, -s * 0.18), Offset(s * 0.22, s * 0.18), p);
        canvas.drawCircle(Offset(-s * 0.22, -s * 0.04), s * 0.06, p);
        canvas.drawCircle(Offset(0, s * 0.08), s * 0.06, p);
        canvas.drawCircle(Offset(s * 0.22, -s * 0.10), s * 0.06, p);
      case PlayerQuickIcon.live:
        canvas.drawCircle(Offset.zero, s * 0.10, p);
        canvas.drawCircle(Offset.zero, s * 0.22, p);
        canvas.drawCircle(Offset.zero, s * 0.32, p);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _QuickIconPainter old) =>
      old.icon != icon || old.color != color;
}

/// Code-drawn haze used when the swappable backdrop file is missing.
class _PaintedHazePainter extends CustomPainter {
  const _PaintedHazePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFE7EEF3),
            Color(0xFFC5D5E0),
            Color(0xFF9BB4C4),
          ],
        ).createShader(rect),
    );
    canvas.drawCircle(
      Offset(size.width * 0.78, size.height * 0.08),
      size.width * 0.42,
      Paint()
        ..color = const Color(0x668A6A5C)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * 0.62, size.height * 0.22),
        width: size.width * 0.9,
        height: size.height * 0.28,
      ),
      Paint()
        ..color = const Color(0x889BB8C8)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.08
      ..strokeCap = StrokeCap.round;
    final c = Offset(size.width / 2, size.height / 2);
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: size.width * 0.28),
      3.4,
      2.6,
      false,
      p,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(size.width * 0.18, c.dy),
          width: size.width * 0.12,
          height: size.height * 0.28,
        ),
        Radius.circular(size.width * 0.06),
      ),
      Paint()..color = Colors.white,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(size.width * 0.82, c.dy),
          width: size.width * 0.12,
          height: size.height * 0.28,
        ),
        Radius.circular(size.width * 0.06),
      ),
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
