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
import '../widgets/mini_player_word_list.dart';

/// True while the in-place tile is open, so the shell hides the mini player
/// bar it replaces (no duplicate bar underneath).
final ValueNotifier<bool> miniExpandOpen = ValueNotifier<bool>(false);

/// Keeps the expanded tile open for 30s, then folds it. After another 30s
/// it opens again. Closing it by hand uses the same wait.
class MiniExpandController {
  MiniExpandController._();
  static final MiniExpandController instance = MiniExpandController._();

  Timer? _hold;
  Timer? _back;

  void open() {
    final session = PlaybackSession.instance;
    if (!session.active || session.words.isEmpty || !session.showPill) return;
    _back?.cancel();
    _back = null;
    miniExpandOpen.value = true;
    _hold?.cancel();
    _hold = Timer(const Duration(seconds: 30), collapse);
  }

  /// Fold the tile. It opens again after 30s if the player is still up.
  void collapse() {
    _hold?.cancel();
    _hold = null;
    miniExpandOpen.value = false;
    _back?.cancel();
    _back = Timer(const Duration(seconds: 30), open);
  }

  /// The player itself is gone. Do not open the tile again.
  void stop() {
    _hold?.cancel();
    _back?.cancel();
    _hold = null;
    _back = null;
    miniExpandOpen.value = false;
  }
}

/// Sits above every page, in the mini player's own spot. The word-list
/// circle stays on the left. The card grows up out of the bar.
class MiniExpandDock extends StatefulWidget {
  const MiniExpandDock({super.key});

  @override
  State<MiniExpandDock> createState() => _MiniExpandDockState();
}

class _MiniExpandDockState extends State<MiniExpandDock>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 340),
  );

  @override
  void initState() {
    super.initState();
    miniExpandOpen.addListener(_sync);
    if (miniExpandOpen.value) _c.value = 1;
  }

  void _sync() {
    if (!mounted) return;
    if (miniExpandOpen.value) {
      _c.forward();
    } else {
      _c.reverse();
    }
  }

  @override
  void dispose() {
    miniExpandOpen.removeListener(_sync);
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: miniWordListOpen,
      builder: (context, openLists, _) {
        if (openLists > 0) {
          return const IgnorePointer(ignoring: true, child: SizedBox.expand());
        }
        return AnimatedBuilder(
          animation: _c,
          builder: (context, _) => _tile(context),
        );
      },
    );
  }

  Widget _tile(BuildContext context) {
        final t = CurvedAnimation(
          parent: _c,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        ).value;
        if (t == 0) {
          return const IgnorePointer(ignoring: true, child: SizedBox.expand());
        }
        final mq = MediaQuery.of(context);
        final anchor = miniExpandFallbackAnchor(context);
        final geo = MiniExpandGeometry(
          width: anchor.width,
          barHeight: anchor.height,
          maxCardHeight: math.max(160, anchor.top - mq.viewPadding.top - 72),
        );
        final grown = geo.barHeight + geo.cardHeight * t;
        final barFromBottom = mq.size.height - anchor.bottom;
        return Stack(
          children: [
            Positioned(
              left: anchor.left,
              width: anchor.width,
              bottom: barFromBottom,
              height: grown,
              child: GestureDetector(
                onVerticalDragEnd: (d) {
                  if ((d.primaryVelocity ?? 0) > 200) {
                    MiniExpandController.instance.collapse();
                  }
                },
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: SizedBox(
                    height: grown,
                    child: MiniExpandTile(
                      geometry: geo,
                      reveal: t,
                      onListen: () {},
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 20,
              bottom: barFromBottom + (anchor.height - kMiniPlayerGlassCircleSize) / 2,
              child: const MiniPlayerWordListButton(),
            ),
          ],
        );
  }
}

const String kMiniExpandTileAsset = 'assets/images/mini_expand_tile.jpg';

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
  });

  final Rect anchor;
  final Animation<double> animation;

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
    void open() {}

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
                        if (v > 200) MiniExpandController.instance.collapse();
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
            onTap: MiniExpandController.instance.collapse,
          ),
          const SizedBox(width: 6),
          _GlassCircle(
            size: 38,
            icon: Icons.close_rounded,
            iconSize: 18,
            semantic: 'Close player',
            onTap: () {
              MiniExpandController.instance.stop();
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

