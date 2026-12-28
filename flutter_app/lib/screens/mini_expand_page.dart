/// Home mini-player expand: compact tile first, then the full orange page.
library;

import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/playback_session.dart';
import 'sotto/sotto_kit.dart';

String miniExpandTitle() {
  final s = PlaybackSession.instance;
  final t = (s.word?.word ?? s.title).trim();
  return t.isEmpty ? 'NowssB' : t;
}

Future<void> openMiniPlayerExpand(BuildContext context) {
  final title = miniExpandTitle();
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close',
    barrierColor: const Color(0x73000000),
    transitionDuration: const Duration(milliseconds: 260),
    pageBuilder: (ctx, _, __) {
      return _TileStage(
        title: title,
        onOpenFull: () {
          Navigator.of(ctx).pop();
          Navigator.of(context).push(
            PageRouteBuilder<void>(
              transitionDuration: const Duration(milliseconds: 320),
              pageBuilder: (_, __, ___) => MiniExpandFullPage(title: title),
              transitionsBuilder: (_, anim, __, child) {
                return FadeTransition(opacity: anim, child: child);
              },
            ),
          );
        },
      );
    },
    transitionBuilder: (_, anim, __, child) {
      final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween(begin: 0.86, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

class _TileStage extends StatelessWidget {
  const _TileStage({required this.title, required this.onOpenFull});
  final String title;
  final VoidCallback onOpenFull;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final width = (size.width * 0.64).clamp(220.0, 280.0);
    return Material(
      type: MaterialType.transparency,
      child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => Navigator.of(context).maybePop(),
      onVerticalDragEnd: (d) {
        if ((d.primaryVelocity ?? 0).abs() > 240) {
          Navigator.of(context).maybePop();
        }
      },
      child: SafeArea(
        child: Center(
          child: GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              onOpenFull();
            },
            child: MiniExpandTile(
              title: title,
              width: width,
              onListen: () {
                HapticFeedback.selectionClick();
                onOpenFull();
              },
            ),
          ),
        ),
      ),
    ),
    );
  }
}

class MiniExpandTile extends StatelessWidget {
  const MiniExpandTile({
    super.key,
    required this.title,
    required this.width,
    required this.onListen,
  });

  final String title;
  final double width;
  final VoidCallback onListen;

  @override
  Widget build(BuildContext context) {
    final h = width * (755 / 712);
    final parts = title.split(RegExp(r'\s+'));
    final head = parts.length > 1
        ? '${parts.first}\n${parts.sublist(1).join(' ')}'
        : title;
    return SizedBox(
      width: width,
      height: h,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/mini_expand_tile.png',
            fit: BoxFit.fill,
            filterQuality: FilterQuality.high,
          ),
          Positioned(
            left: width * 0.24,
            top: h * 0.175,
            width: width * 0.55,
            child: Text(
              head,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Roboto',
                decoration: TextDecoration.none,
                color: Colors.white,
                fontSize: width * 0.092,
                fontWeight: FontWeight.w500,
                height: 1.05,
                letterSpacing: -0.3,
              ),
            ),
          ),
          Positioned(
            left: width * 0.28,
            right: width * 0.16,
            bottom: h * 0.07,
            height: h * 0.18,
            child: GestureDetector(
              key: const Key('mini-expand-listen'),
              behavior: HitTestBehavior.opaque,
              onTap: onListen,
              child: const SizedBox.expand(),
            ),
          ),
        ],
      ),
    );
  }
}

class _TileClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final w = size.width;
    final h = size.height;
    return Path()
      ..moveTo(w * 0.18, 0)
      ..quadraticBezierTo(w * 0.02, h * 0.02, w * 0.04, h * 0.22)
      ..quadraticBezierTo(0, h * 0.55, w * 0.08, h * 0.82)
      ..quadraticBezierTo(w * 0.16, h * 1.02, w * 0.42, h)
      ..quadraticBezierTo(w * 0.78, h * 0.98, w * 0.92, h * 0.86)
      ..quadraticBezierTo(w * 1.02, h * 0.7, w * 0.96, h * 0.42)
      ..quadraticBezierTo(w * 0.9, h * 0.12, w * 0.72, h * 0.02)
      ..quadraticBezierTo(w * 0.46, -h * 0.02, w * 0.18, 0)
      ..close();
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _GlassWingClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final w = size.width;
    final h = size.height;
    return Path()
      ..moveTo(w * 0.15, 0)
      ..quadraticBezierTo(w * 1.05, h * 0.08, w, h * 0.42)
      ..quadraticBezierTo(w * 0.92, h * 0.72, w * 0.55, h * 0.62)
      ..quadraticBezierTo(w * 0.05, h * 0.48, w * 0.22, h * 0.18)
      ..close();
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _WaveBars extends StatelessWidget {
  const _WaveBars();

  @override
  Widget build(BuildContext context) {
    const scales = [0.42, 0.78, 0.55, 1.0, 0.68, 0.48, 0.36];
    return SizedBox(
      height: 46,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          for (final s in scales) ...[
            Container(
              width: 2.4,
              height: 46 * s,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 10),
          ],
        ],
      ),
    );
  }
}

class MiniExpandFullPage extends StatefulWidget {
  const MiniExpandFullPage({super.key, required this.title});
  final String title;

  @override
  State<MiniExpandFullPage> createState() => _MiniExpandFullPageState();
}

class _MiniExpandFullPageState extends State<MiniExpandFullPage> {
  bool _bright = true;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: PlaybackSession.instance,
      builder: (context, _) {
        final session = PlaybackSession.instance;
        final title = miniExpandTitle();
        final vol = session.volume.clamp(0.0, 1.0);
        return Scaffold(
          backgroundColor: const Color(0xFFE24A22),
          body: GestureDetector(
            onVerticalDragEnd: (d) {
              if ((d.primaryVelocity ?? 0) > 420) {
                Navigator.of(context).maybePop();
              }
            },
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  'assets/images/mini_expand_full.jpg',
                  fit: BoxFit.cover,
                  alignment: Alignment.topCenter,
                ),
                if (!_bright) const ColoredBox(color: Color(0x55000000)),
                SafeArea(
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
                        child: Row(
                          children: [
                            _GlassIcon(
                              icon: Icons.chevron_left_rounded,
                              onTap: () => Navigator.of(context).maybePop(),
                            ),
                            Expanded(
                              child: Text(
                                title,
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            _GlassIcon(
                              icon: Icons.more_horiz_rounded,
                              onTap: () {},
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      _GlassPanel(
                        title: title,
                        playing: session.playing,
                        volume: vol,
                        bright: _bright,
                        onVolume: (v) => session.setVolume01(v),
                        onTheme: () => setState(() => _bright = !_bright),
                        onPlay: () {
                          HapticFeedback.selectionClick();
                          session.togglePlay();
                        },
                        onPrev: () {
                          HapticFeedback.selectionClick();
                          session.previous();
                        },
                        onNext: () {
                          HapticFeedback.selectionClick();
                          session.next();
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _GlassIcon extends StatelessWidget {
  const _GlassIcon({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: LiquidGlassSurface(
        radius: 28,
        blur: 18,
        elevated: false,
        tint: const Color(0x33FFFFFF),
        child: SizedBox(
          width: 46,
          height: 46,
          child: Icon(icon, color: Colors.white, size: 26),
        ),
      ),
    );
  }
}

class _GlassPanel extends StatelessWidget {
  const _GlassPanel({
    required this.title,
    required this.playing,
    required this.volume,
    required this.bright,
    required this.onVolume,
    required this.onTheme,
    required this.onPlay,
    required this.onPrev,
    required this.onNext,
  });

  final String title;
  final bool playing;
  final double volume;
  final bool bright;
  final ValueChanged<double> onVolume;
  final VoidCallback onTheme;
  final VoidCallback onPlay;
  final VoidCallback onPrev;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final pct = (volume * 100).round().toString();
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (rect) => const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0x00FFFFFF), Color(0xFFFFFFFF), Color(0xFFFFFFFF)],
        stops: [0.0, 0.16, 1.0],
      ).createShader(rect),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(22, 28, 22, 18),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x14FFFFFF), Color(0x18FF7A4A)],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  LiquidGlassSurface(
                    radius: 20,
                    blur: 16,
                    elevated: false,
                    tint: const Color(0x33FFFFFF),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                    ),
                  ),
                  const Spacer(),
                  const Text(
                    '4:15',
                    style: TextStyle(color: Colors.white, fontSize: 14),
                  ),
                  const SizedBox(width: 8),
                  Container(width: 2, height: 42, color: Colors.white),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 34,
                  fontWeight: FontWeight.w300,
                  letterSpacing: -0.4,
                  height: 1.05,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                playing ? 'Playing · NowssB' : 'Paused · NowssB',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.86),
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 16),
              _SliderRow(
                label: 'Volume',
                value: volume,
                trailing: pct,
                dots: true,
                onChanged: onVolume,
              ),
              const SizedBox(height: 10),
              GestureDetector(
                onTap: onTheme,
                child: _SliderRow(
                  label: 'Theme',
                  value: bright ? 0.18 : 0.72,
                  trailing: bright ? 'Bright' : 'Soft',
                  dots: true,
                  onChanged: (_) => onTheme(),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  const Spacer(),
                  _RoundCtrl(
                    icon: Icons.replay_10_rounded,
                    onTap: onPrev,
                  ),
                  const SizedBox(width: 16),
                  GestureDetector(
                    onTap: onPlay,
                    child: Container(
                      width: 68,
                      height: 68,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                        color: const Color(0xFF1C1C1E),
                        size: 34,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  _RoundCtrl(
                    icon: Icons.forward_10_rounded,
                    onTap: onNext,
                  ),
                  const Spacer(),
                  const Text(
                    '15:10',
                    style: TextStyle(color: Colors.white, fontSize: 13),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.label,
    required this.value,
    required this.trailing,
    required this.onChanged,
    this.dots = false,
  });
  final String label;
  final double value;
  final String trailing;
  final ValueChanged<double> onChanged;
  final bool dots;

  @override
  Widget build(BuildContext context) {
    return LiquidGlassSurface(
      radius: 28,
      blur: 16,
      elevated: false,
      tint: const Color(0x22FFFFFF),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: Row(
        children: [
          Text(label, style: const TextStyle(color: Colors.white, fontSize: 14)),
          const SizedBox(width: 10),
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) {
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (d) => onChanged((d.localPosition.dx / box.maxWidth).clamp(0.0, 1.0)),
                  onHorizontalDragUpdate: (d) => onChanged((d.localPosition.dx / box.maxWidth).clamp(0.0, 1.0)),
                  child: SizedBox(
                    height: 22,
                    child: CustomPaint(
                      painter: _TickPainter(value: value.clamp(0.0, 1.0), dots: dots),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(width: 8),
          Text(
            trailing,
            style: const TextStyle(color: Colors.white, fontSize: 14),
          ),
        ],
      ),
    );
  }
}

class _TickPainter extends CustomPainter {
  _TickPainter({required this.value, required this.dots});
  final double value;
  final bool dots;

  @override
  void paint(Canvas canvas, Size size) {
    final mid = size.height / 2;
    final paint = Paint()..color = const Color(0xCCFFFFFF);
    if (dots) {
      const n = 8;
      for (var i = 0; i < n; i++) {
        final x = size.width * (i + 0.5) / n;
        canvas.drawCircle(Offset(x, mid), 1.7, paint);
      }
    } else {
      final track = Paint()
        ..color = const Color(0x55FFFFFF)
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(0, mid), Offset(size.width, mid), track);
      final active = Paint()
        ..color = Colors.white
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(0, mid), Offset(size.width * value, mid), active);
    }
    final x = (size.width * value).clamp(1.0, size.width - 1.0);
    final thumb = Paint()
      ..color = Colors.white
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(x, mid - 7), Offset(x, mid + 7), thumb);
  }

  @override
  bool shouldRepaint(covariant _TickPainter old) =>
      old.value != value || old.dots != dots;
}

class _RoundCtrl extends StatelessWidget {
  const _RoundCtrl({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: LiquidGlassSurface(
        radius: 28,
        blur: 14,
        elevated: false,
        tint: const Color(0x33FFFFFF),
        child: SizedBox(
          width: 52,
          height: 52,
          child: Icon(icon, color: Colors.white, size: 24),
        ),
      ),
    );
  }
}
