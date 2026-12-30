/// Home mini-player expand.
///
/// Step 1: the mini player grows up IN PLACE into the listening tile
/// (DSSjwbAjKim card, rising out of the bar like the DgFwvCiDcog dock
/// card). Its bar sits exactly where the mini player sits, right above the
/// bottom nav, and the original pill is hidden while it is open.
/// Step 2: the full orange player page (DSSjwbAjKim player screen).
library;

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/playback_session.dart';
import '../widgets/mini_player_pill.dart' show MiniEqualizer;

/// True while the in-place tile is open, so the shell hides the mini player
/// bar it replaces (no duplicate bar underneath).
final ValueNotifier<bool> miniExpandOpen = ValueNotifier<bool>(false);

const String kMiniExpandTileAsset = 'assets/images/mini_expand_tile.jpg';
const String kMiniExpandFullAsset = 'assets/images/mini_expand_full.jpg';

String miniExpandTitle() {
  final s = PlaybackSession.instance;
  final t = (s.word?.word ?? s.title).trim();
  return t.isEmpty ? 'NowssB' : t;
}

String miniExpandClock(int seconds) {
  final s = seconds < 0 ? 0 : seconds;
  final h = s ~/ 3600;
  final m = (s % 3600) ~/ 60;
  final r = (s % 60).toString().padLeft(2, '0');
  final mm = h > 0 ? m.toString().padLeft(2, '0') : m.toString();
  return h > 0 ? '$h:$mm:$r' : '$mm:$r';
}

String miniExpandCount() {
  final n = PlaybackSession.instance.words.length;
  return n == 1 ? '1 word' : '$n words';
}

/// Where the mini player bar sits when no measured rect is given: the same
/// row the shell lays out (left 20 + 60 circle + 10 gap, right 20, 118 up).
Rect miniExpandFallbackAnchor(BuildContext context) {
  final mq = MediaQuery.of(context);
  final bottom = mq.size.height - 118 - mq.viewPadding.bottom;
  const left = 20.0 + 60 + 10;
  return Rect.fromLTRB(left, bottom - 66, mq.size.width - 20, bottom);
}

Future<void> openMiniPlayerExpand(
  BuildContext context, {
  Rect? anchor,
  Duration? hold,
}) {
  final rect = anchor ?? miniExpandFallbackAnchor(context);
  miniExpandOpen.value = true;
  final nav = Navigator.of(context);
  Timer? holdTimer;
  var armed = false;
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close',
    barrierColor: const Color(0x1F000000),
    transitionDuration: const Duration(milliseconds: 340),
    pageBuilder: (ctx, anim, _) {
      if (hold != null && !armed) {
        armed = true;
        holdTimer = Timer(hold, () {
          if (ctx.mounted) Navigator.of(ctx).maybePop();
        });
      }
      return _InPlaceStage(
        anchor: rect,
        animation: anim,
        onOpenFull: () {
          holdTimer?.cancel();
          Navigator.of(ctx).pop();
          nav.push(
            PageRouteBuilder<void>(
              transitionDuration: const Duration(milliseconds: 320),
              reverseTransitionDuration: const Duration(milliseconds: 260),
              pageBuilder: (_, __, ___) => const MiniExpandFullPage(),
              transitionsBuilder: (_, a, __, child) {
                final c = CurvedAnimation(parent: a, curve: Curves.easeOutCubic);
                return FadeTransition(
                  opacity: c,
                  child: SlideTransition(
                    position: Tween(begin: const Offset(0, 0.06), end: Offset.zero)
                        .animate(c),
                    child: child,
                  ),
                );
              },
            ),
          );
        },
      );
    },
    transitionBuilder: (_, __, ___, child) => child,
  ).whenComplete(() {
    holdTimer?.cancel();
    miniExpandOpen.value = false;
  });
}

/// Geometry of the bar + rising card.
class MiniExpandGeometry {
  MiniExpandGeometry({
    required this.width,
    required this.barHeight,
    required this.maxCardHeight,
  });

  final double width;
  final double barHeight;
  final double maxCardHeight;

  static const double barRadius = 18;
  static const double fillet = 12;
  double get inset => barRadius + fillet;
  double get cardWidth => width - inset * 2;
  double get cardHeight =>
      math.min(cardWidth * 1.2, math.max(160.0, maxCardHeight));
  double get cardRadius => math.min(cardWidth * 0.2, 54);
  double get fullHeight => barHeight + cardHeight;
}

class _InPlaceStage extends StatelessWidget {
  const _InPlaceStage({
    required this.anchor,
    required this.animation,
    required this.onOpenFull,
  });

  final Rect anchor;
  final Animation<double> animation;
  final VoidCallback onOpenFull;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final topLimit = mq.viewPadding.top + 72;
    final geo = MiniExpandGeometry(
      width: anchor.width,
      barHeight: anchor.height,
      maxCardHeight: anchor.top - topLimit,
    );
    final curve = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    void open() {
      HapticFeedback.selectionClick();
      onOpenFull();
    }

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              key: const Key('mini-expand-outside'),
              behavior: HitTestBehavior.opaque,
              onTap: () => Navigator.of(context).maybePop(),
            ),
          ),
          Positioned(
            left: anchor.left,
            width: anchor.width,
            bottom: mq.size.height - anchor.bottom,
            height: geo.fullHeight,
            child: AnimatedBuilder(
              animation: curve,
              builder: (context, _) {
                final t = curve.value.clamp(0.0, 1.0);
                return Align(
                  alignment: Alignment.bottomCenter,
                  child: SizedBox(
                    height: geo.barHeight + geo.cardHeight * t,
                    child: GestureDetector(
                      onVerticalDragEnd: (d) {
                        final v = d.primaryVelocity ?? 0;
                        if (v > 200) {
                          Navigator.of(context).maybePop();
                        } else if (v < -200) {
                          open();
                        }
                      },
                      child: MiniExpandTile(
                        geometry: geo,
                        reveal: t,
                        onListen: open,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Path of the card rising out of the bar, joined with concave fillets.
Path miniExpandPath(Size size, MiniExpandGeometry g) {
  final w = size.width;
  final h = size.height;
  final barTop = h - g.barHeight;
  const rb = MiniExpandGeometry.barRadius;
  const f = MiniExpandGeometry.fillet;
  final inset = g.inset;
  final cardH = barTop;
  final p = Path();
  if (cardH < 1) {
    return p
      ..addRRect(RRect.fromRectAndRadius(
          Rect.fromLTWH(0, 0, w, h), const Radius.circular(rb)));
  }
  final rc = math.min(g.cardRadius, cardH / 2);
  final ff = math.min(f, cardH / 2);
  p.moveTo(rb, h);
  p.arcToPoint(Offset(0, h - rb), radius: const Radius.circular(rb));
  p.lineTo(0, barTop + rb);
  p.arcToPoint(Offset(rb, barTop), radius: const Radius.circular(rb));
  p.lineTo(inset - ff, barTop);
  p.arcToPoint(Offset(inset, barTop - ff),
      radius: Radius.circular(ff), clockwise: false);
  p.lineTo(inset, rc);
  p.arcToPoint(Offset(inset + rc, 0), radius: Radius.circular(rc));
  p.lineTo(w - inset - rc, 0);
  p.arcToPoint(Offset(w - inset, rc), radius: Radius.circular(rc));
  p.lineTo(w - inset, barTop - ff);
  p.arcToPoint(Offset(w - inset + ff, barTop),
      radius: Radius.circular(ff), clockwise: false);
  p.lineTo(w - rb, barTop);
  p.arcToPoint(Offset(w, barTop + rb), radius: const Radius.circular(rb));
  p.lineTo(w, h - rb);
  p.arcToPoint(Offset(w - rb, h), radius: const Radius.circular(rb));
  p.close();
  return p;
}

class _MergedClipper extends CustomClipper<Path> {
  _MergedClipper(this.g);
  final MiniExpandGeometry g;
  @override
  Path getClip(Size size) => miniExpandPath(size, g);
  @override
  bool shouldReclip(covariant _MergedClipper old) => true;
}

class _OutlinePainter extends CustomPainter {
  _OutlinePainter(this.g);
  final MiniExpandGeometry g;
  @override
  void paint(Canvas canvas, Size size) {
    final path = miniExpandPath(size, g);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x80FFFFFF), Color(0x26FFFFFF), Color(0x4DFFFFFF)],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(covariant _OutlinePainter old) => true;
}

class _ShadowPainter extends CustomPainter {
  _ShadowPainter(this.g);
  final MiniExpandGeometry g;
  @override
  void paint(Canvas canvas, Size size) {
    final path = miniExpandPath(size, g).shift(const Offset(0, 8));
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0x33000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16),
    );
  }

  @override
  bool shouldRepaint(covariant _ShadowPainter old) => true;
}

/// The expanded mini player: listening card on top, live controls bar at
/// the bottom in the exact spot of the mini player.
class MiniExpandTile extends StatelessWidget {
  const MiniExpandTile({
    super.key,
    required this.geometry,
    required this.reveal,
    required this.onListen,
  });

  final MiniExpandGeometry geometry;
  final double reveal;
  final VoidCallback onListen;

  @override
  Widget build(BuildContext context) {
    final g = geometry;
    return ListenableBuilder(
      listenable: PlaybackSession.instance,
      builder: (context, _) {
        final session = PlaybackSession.instance;
        final title = miniExpandTitle();
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: IgnorePointer(child: CustomPaint(painter: _ShadowPainter(g))),
            ),
            Positioned.fill(
              child: ClipPath(
                clipper: _MergedClipper(g),
                child: OverflowBox(
                  alignment: Alignment.bottomCenter,
                  minHeight: g.fullHeight,
                  maxHeight: g.fullHeight,
                  child: SizedBox(
                    width: g.width,
                    height: g.fullHeight,
                    child: Stack(
                      children: [
                        // Dark mini-player base that warms into the orange glass.
                        Positioned.fill(
                          child: ColoredBox(
                            color: Color.lerp(const Color(0xF00C0C0E),
                                const Color(0xFFD9471E), reveal)!,
                          ),
                        ),
                        Positioned(
                          left: g.inset,
                          top: 0,
                          width: g.cardWidth,
                          height: g.cardHeight,
                          child: Opacity(
                            opacity: reveal,
                            child: _CardFace(
                              width: g.cardWidth,
                              height: g.cardHeight,
                              title: title,
                              playing: session.playing,
                              onListen: onListen,
                            ),
                          ),
                        ),
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          height: g.barHeight,
                          child: _Bar(title: title, playing: session.playing),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(painter: _OutlinePainter(g)),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _CardFace extends StatelessWidget {
  const _CardFace({
    required this.width,
    required this.height,
    required this.title,
    required this.playing,
    required this.onListen,
  });

  final double width;
  final double height;
  final String title;
  final bool playing;
  final VoidCallback onListen;

  @override
  Widget build(BuildContext context) {
    // Reference card is 294 x 377; everything is placed on that grid.
    final s = width / 294;
    final listenW = math.max(104.0, 118 * s);
    final listenH = math.max(48.0, 60 * s);
    return GestureDetector(
      key: const Key('mini-expand-card'),
      behavior: HitTestBehavior.opaque,
      onTap: onListen,
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned.fill(
            child: Image.asset(
              kMiniExpandTileAsset,
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
              filterQuality: FilterQuality.high,
            ),
          ),
          // Frosted silver lobe on the right of the card.
          Positioned(
            right: -width * 0.1,
            top: -height * 0.06,
            width: width * 0.36,
            height: height * 0.74,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(width * 0.22),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0x59D9D4D2), Color(0x33BDB6B3)],
                    ),
                    borderRadius: BorderRadius.circular(width * 0.22),
                  ),
                ),
              ),
            ),
          ),
          // Fade into the bar colour at the bottom: no seam.
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: height * 0.22,
            child: const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x00D9471E), Color(0xFFD9471E)],
                ),
              ),
            ),
          ),
          Positioned(
            left: 44 * s,
            right: 44 * s,
            top: 44 * s,
            child: Text(
              title,
              key: const Key('mini-expand-title'),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Colors.white,
                fontSize: math.max(17.0, 21 * s),
                height: 1.05,
                fontWeight: FontWeight.w400,
                letterSpacing: -0.3,
              ),
            ),
          ),
          Positioned(
            left: 0,
            top: 0,
            width: width,
            height: 230 * s,
            child: _WaveBars(scale: s, playing: playing),
          ),
          Positioned(
            right: 34 * s,
            top: 212 * s,
            child: Text(
              miniExpandCount(),
              maxLines: 1,
              style: const TextStyle(color: Colors.white, fontSize: 11),
            ),
          ),
          Positioned(
            left: (width - listenW) / 2,
            top: math.min(266 * s, height - listenH - 18),
            width: listenW,
            height: listenH,
            child: GestureDetector(
              key: const Key('mini-expand-listen'),
              onTap: onListen,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(listenH / 2),
                  boxShadow: const [
                    BoxShadow(color: Color(0x22000000), blurRadius: 14, offset: Offset(0, 4)),
                  ],
                ),
                alignment: Alignment.center,
                child: const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.play_arrow_outlined, size: 16, color: Color(0xFF111111)),
                      SizedBox(width: 6),
                      Text(
                        'Listen',
                        style: TextStyle(
                          color: Color(0xFF111111),
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The seven thin vertical bars of the reference card. They sway while the
/// word is playing and rest when paused.
class _WaveBars extends StatefulWidget {
  const _WaveBars({required this.scale, required this.playing});
  final double scale;
  final bool playing;

  @override
  State<_WaveBars> createState() => _WaveBarsState();
}

class _WaveBarsState extends State<_WaveBars>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  // (x, top, bottom) on the 294-wide reference card.
  static const _bars = <List<double>>[
    [46, 150, 187],
    [79, 192, 214],
    [113, 160, 197],
    [146, 167, 222],
    [180, 147, 184],
    [213, 170, 204],
    [247, 154, 172],
  ];

  /// 1 while playing, eased down to 0 when paused so the bars settle gently.
  double _amp = 0;

  @override
  void initState() {
    super.initState();
    _amp = widget.playing ? 1 : 0;
    // Always ticking so the settle-down after pause can animate; the
    // painter is cheap (seven thin lines).
    _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.scale;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final target = widget.playing ? 1.0 : 0.0;
        _amp += (target - _amp) * 0.08;
        if ((_amp - target).abs() < 0.005) _amp = target;
        final phase = _c.value * math.pi * 2;
        final breath = 0.5 + 0.5 * math.sin(phase);
        return Stack(
          children: [
            // Subtle breathing glow behind the waveform while playing.
            if (_amp > 0.01)
              Positioned(
                left: 30 * s,
                top: 130 * s,
                width: 236 * s,
                height: 110 * s,
                child: IgnorePointer(
                  child: DecoratedBox(
                    key: const Key('mini-expand-wave-glow'),
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        colors: [
                          Color.fromRGBO(255, 236, 220, (0.16 + 0.14 * breath) * _amp),
                          const Color(0x00FFFFFF),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            for (var i = 0; i < _bars.length; i++)
              Builder(builder: (_) {
                final b = _bars[i];
                // Organic: each bar has its own phase and speed.
                final speed = 1.0 + (i % 3) * 0.5;
                final wave = math.sin(phase * speed + i * 1.3) * 0.7 +
                    math.sin(phase * 2.0 + i * 2.1) * 0.3;
                final sway = wave * (7 + (i % 2) * 3) * _amp;
                final top = (b[1] - sway) * s;
                final bottom = (b[2] + sway * 0.6) * s;
                return Positioned(
                  left: b[0] * s,
                  top: top,
                  width: 2,
                  height: math.max(6, bottom - top),
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      color: Color(0xF2FFFFFF),
                      borderRadius: BorderRadius.all(Radius.circular(1)),
                    ),
                  ),
                );
              }),
          ],
        );
      },
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.title, required this.playing});
  final String title;
  final bool playing;

  @override
  Widget build(BuildContext context) {
    final session = PlaybackSession.instance;
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
      child: Row(
        children: [
          _GlassCircle(
            size: 42,
            white: true,
            icon: playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
            semantic: playing ? 'Pause' : 'Play',
            onTap: () {
              HapticFeedback.selectionClick();
              session.togglePlay();
            },
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      MiniEqualizer(
                        key: const Key('mini-expand-bar-eq'),
                        playing: playing,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        playing ? 'Playing · NowssB' : 'Paused · NowssB',
                        maxLines: 1,
                        style: const TextStyle(
                            color: Color(0xCCFFFFFF), fontSize: 10),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),
          _GlassCircle(
            key: const Key('mini-expand-collapse'),
            size: 38,
            icon: Icons.close_fullscreen_rounded,
            iconSize: 16,
            semantic: 'Collapse',
            onTap: () => Navigator.of(context).maybePop(),
          ),
          const SizedBox(width: 6),
          _GlassCircle(
            size: 38,
            icon: Icons.close_rounded,
            iconSize: 18,
            semantic: 'Close player',
            onTap: () {
              Navigator.of(context).maybePop();
              session.dismiss();
            },
          ),
        ],
      ),
    );
  }
}

class _GlassCircle extends StatelessWidget {
  const _GlassCircle({
    super.key,
    required this.size,
    required this.icon,
    required this.onTap,
    required this.semantic,
    this.iconSize = 22,
    this.white = false,
  });

  final double size;
  final IconData icon;
  final VoidCallback onTap;
  final String semantic;
  final double iconSize;
  final bool white;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semantic,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: white ? Colors.white : null,
            border: Border.all(
              color: white ? Colors.white : const Color(0x66FFFFFF),
              width: 1,
            ),
            gradient: white
                ? null
                : const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0x4DFFFFFF), Color(0x14FFFFFF)],
                  ),
          ),
          child: Icon(
            icon,
            size: iconSize,
            color: white ? const Color(0xFF111111) : Colors.white,
          ),
        ),
      ),
    );
  }
}

// ───────────────────────────── Step 2 ─────────────────────────────

class MiniExpandFullPage extends StatefulWidget {
  const MiniExpandFullPage({super.key});

  @override
  State<MiniExpandFullPage> createState() => _MiniExpandFullPageState();
}

class _MiniExpandFullPageState extends State<MiniExpandFullPage> {
  static const _themes = ['Soft', 'Warm', 'Bright'];
  static const _dims = [0x52000000, 0x26000000, 0x00000000];
  int _theme = 2;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: PlaybackSession.instance,
      builder: (context, _) {
        final session = PlaybackSession.instance;
        final title = miniExpandTitle();
        final header = session.title.trim().isEmpty ? 'NowssB' : session.title.trim();
        final vol = session.volume.clamp(0.0, 1.0);
        final n = session.words.length;
        final progress = n == 0 ? 0.0 : ((session.index + 1) / n).clamp(0.0, 1.0);
        final chip = n == 0
            ? 'NowssB'
            : 'Word ${session.index + 1} of $n';
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light,
          child: Scaffold(
            backgroundColor: const Color(0xFFDC4A22),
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
                    kMiniExpandFullAsset,
                    fit: BoxFit.cover,
                    alignment: Alignment.topCenter,
                    filterQuality: FilterQuality.high,
                  ),
                  if (_dims[_theme] != 0) ColoredBox(color: Color(_dims[_theme])),
                  SafeArea(
                    child: Stack(
                      children: [
                        Positioned(
                          left: 16,
                          right: 16,
                          top: 22,
                          child: Row(
                            children: [
                              _RoundGlass(
                                size: 64,
                                semantic: 'Back',
                                onTap: () => Navigator.of(context).maybePop(),
                                child: const Icon(Icons.chevron_left_rounded,
                                    color: Colors.white, size: 24),
                              ),
                              Expanded(
                                child: Text(
                                  header,
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                              ),
                              _RoundGlass(
                                key: const Key('mini-expand-more'),
                                size: 64,
                                semantic: 'More',
                                onTap: () => _showMore(context),
                                child: const Icon(Icons.more_horiz_rounded,
                                    color: Colors.white, size: 22),
                              ),
                            ],
                          ),
                        ),
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 8,
                          child: _BottomBlock(
                            title: title,
                            chip: chip,
                            status: session.playing ? 'Playing · NowssB' : 'Paused · NowssB',
                            playing: session.playing,
                            volume: vol,
                            themeIndex: _theme,
                            themeLabel: _themes[_theme],
                            progress: progress,
                            elapsed: miniExpandClock(session.listenedSeconds),
                            total: miniExpandCount(),
                            onVolume: (v) => session.setVolume01(v),
                            onTheme: (i) => setState(() => _theme = i),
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
                        ),
                      ],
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

  void _showMore(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return ListenableBuilder(
          listenable: PlaybackSession.instance,
          builder: (ctx, _) {
            final s = PlaybackSession.instance;
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                child: _Glass(
                  radius: 28,
                  fill: const Color(0x59B8381A),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SwitchListTile(
                          value: s.loop,
                          onChanged: (v) => s.setLoop(v),
                          activeThumbColor: Colors.white,
                          title: const Text('Repeat',
                              style: TextStyle(color: Colors.white, fontSize: 15)),
                        ),
                        ListTile(
                          leading: const Icon(Icons.close_rounded, color: Colors.white),
                          title: const Text('Close player',
                              style: TextStyle(color: Colors.white, fontSize: 15)),
                          onTap: () {
                            Navigator.of(ctx).pop();
                            Navigator.of(context).maybePop();
                            s.dismiss();
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _BottomBlock extends StatelessWidget {
  const _BottomBlock({
    required this.title,
    required this.chip,
    required this.status,
    required this.playing,
    required this.volume,
    required this.themeIndex,
    required this.themeLabel,
    required this.progress,
    required this.elapsed,
    required this.total,
    required this.onVolume,
    required this.onTheme,
    required this.onPlay,
    required this.onPrev,
    required this.onNext,
  });

  final String title;
  final String chip;
  final String status;
  final bool playing;
  final double volume;
  final int themeIndex;
  final String themeLabel;
  final double progress;
  final String elapsed;
  final String total;
  final ValueChanged<double> onVolume;
  final ValueChanged<int> onTheme;
  final VoidCallback onPlay;
  final VoidCallback onPrev;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    const timeStyle = TextStyle(color: Colors.white, fontSize: 12);
    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _Glass(
                  radius: 18,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                    child: Text(chip,
                        maxLines: 1,
                        style: const TextStyle(color: Colors.white, fontSize: 12)),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  title,
                  key: const Key('mini-expand-full-title'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    height: 1.1,
                    fontWeight: FontWeight.w400,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 4),
                Text(status,
                    maxLines: 1,
                    style: const TextStyle(color: Color(0xCCFFFFFF), fontSize: 12)),
                const SizedBox(height: 18),
                _GlassSlider(
                  key: const Key('mini-expand-volume'),
                  label: 'Volume',
                  value: volume,
                  valueLabel: (volume * 100).round().toString(),
                  filled: true,
                  onChanged: onVolume,
                ),
                const SizedBox(height: 12),
                _GlassSlider(
                  key: const Key('mini-expand-theme'),
                  label: 'Theme',
                  value: themeIndex / 2,
                  valueLabel: themeLabel,
                  filled: false,
                  onChanged: (v) => onTheme((v * 2).round().clamp(0, 2)),
                ),
                const SizedBox(height: 24),
                Center(
                  child: _Glass(
                    radius: 40,
                    fill: const Color(0x1AFFFFFF),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _RoundGlass(
                            size: 62,
                            semantic: 'Previous word',
                            onTap: onPrev,
                            child: const Icon(Icons.replay_10_rounded,
                                color: Colors.white, size: 20),
                          ),
                          const SizedBox(width: 4),
                          GestureDetector(
                            key: const Key('mini-expand-play'),
                            onTap: onPlay,
                            child: Container(
                              width: 66,
                              height: 66,
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                                color: const Color(0xFF111111),
                                size: 22,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          _RoundGlass(
                            size: 62,
                            semantic: 'Next word',
                            onTap: onNext,
                            child: const Icon(Icons.forward_10_rounded,
                                color: Colors.white, size: 20),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          // Right-hand timeline: listened time on top, length at the bottom.
          SizedBox(
            width: 44,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                FittedBox(fit: BoxFit.scaleDown, child: Text(elapsed, style: timeStyle)),
                const SizedBox(height: 8),
                SizedBox(
                  height: 300,
                  width: 2,
                  child: _Timeline(progress: progress),
                ),
                const SizedBox(height: 8),
                FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(total, maxLines: 1, style: timeStyle)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Timeline extends StatelessWidget {
  const _Timeline({required this.progress});
  final double progress;
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      return Stack(
        children: [
          const Positioned.fill(child: ColoredBox(color: Color(0x4DFFFFFF))),
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: c.maxHeight * progress,
            child: const ColoredBox(color: Colors.white),
          ),
        ],
      );
    });
  }
}

class _GlassSlider extends StatelessWidget {
  const _GlassSlider({
    super.key,
    required this.label,
    required this.value,
    required this.valueLabel,
    required this.filled,
    required this.onChanged,
  });

  final String label;
  final double value;
  final String valueLabel;
  final bool filled;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final w = c.maxWidth;
      const h = 62.0;
      final trackL = w * 0.30;
      final trackR = w * 0.78;
      final v = value.clamp(0.0, 1.0);
      final markX = trackL + (trackR - trackL) * v;
      void set(Offset p) {
        onChanged(((p.dx - trackL) / (trackR - trackL)).clamp(0.0, 1.0));
      }

      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (d) => set(d.localPosition),
        onHorizontalDragUpdate: (d) => set(d.localPosition),
        child: SizedBox(
          width: w,
          height: h,
          child: _Glass(
            radius: h / 2,
            fill: const Color(0x1FFFFFFF),
            child: Stack(
              children: [
                if (filled)
                  Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    width: math.max(h, markX + 14),
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(h / 2),
                        gradient: const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x4DFFFFFF), Color(0x26FFFFFF)],
                        ),
                        border: Border.all(color: const Color(0x4DFFFFFF)),
                      ),
                    ),
                  ),
                for (var i = 0; i < 7; i++)
                  Builder(builder: (_) {
                    final x = trackL + (trackR - trackL) * i / 6;
                    if ((x - markX).abs() < 10) return const SizedBox.shrink();
                    return Positioned(
                      left: x - 1.5,
                      top: h / 2 - 1.5,
                      child: Container(
                        width: 3,
                        height: 3,
                        decoration: const BoxDecoration(
                          color: Color(0x99FFFFFF),
                          shape: BoxShape.circle,
                        ),
                      ),
                    );
                  }),
                Positioned(
                  left: markX - 1,
                  top: h / 2 - 8,
                  child: Container(
                    width: 2,
                    height: 16,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(1),
                    ),
                  ),
                ),
                Positioned(
                  left: 16,
                  top: 0,
                  bottom: 0,
                  width: trackL - 22,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(label,
                          maxLines: 1,
                          style: TextStyle(
                            color: filled ? Colors.white : const Color(0xB3FFFFFF),
                            fontSize: 13,
                          )),
                    ),
                  ),
                ),
                Positioned(
                  right: 16,
                  top: 0,
                  bottom: 0,
                  width: w - trackR - 24,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(valueLabel,
                          maxLines: 1,
                          style: const TextStyle(color: Colors.white, fontSize: 13)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    });
  }
}

class _Glass extends StatelessWidget {
  const _Glass({
    required this.radius,
    required this.child,
    this.fill = const Color(0x26FFFFFF),
  });

  final double radius;
  final Widget child;
  final Color fill;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    return ClipRRect(
      borderRadius: r,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: fill,
            borderRadius: r,
            border: Border.all(color: const Color(0x40FFFFFF)),
          ),
          child: child,
        ),
      ),
    );
  }
}

class _RoundGlass extends StatelessWidget {
  const _RoundGlass({
    super.key,
    required this.size,
    required this.child,
    required this.onTap,
    required this.semantic,
  });

  final double size;
  final Widget child;
  final VoidCallback onTap;
  final String semantic;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semantic,
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: SizedBox(
          width: size,
          height: size,
          child: ClipOval(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0x40FFFFFF), Color(0x14FFFFFF)],
                  ),
                  border: Border.all(color: const Color(0x59FFFFFF)),
                ),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
