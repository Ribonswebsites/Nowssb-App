/// One-time intro guide for NowssB Earn and the Player.
///
/// Layout follows the RideMate onboarding screen (Instagram C4gCj77txkr):
/// full-bleed photo, a frosted top pill with page dots and "n of N",
/// a large thin uppercase headline with a rounded photo capsule set into
/// the first line, and a bottom row of a round back button plus a
/// slide-to-continue track.
library;

import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

const kEarnGuideSeenKey = 'nowssb_earn_guide_seen';
const kPlayerGuideSeenKeyAlias = 'nwsb_player_guide_seen';

class IntroGuidePage {
  const IntroGuidePage({
    required this.lines,
    required this.background,
    required this.capsule,
    this.slider,
    required this.action,
  });

  /// Three uppercase headline lines. The photo capsule sits on the first line.
  final List<String> lines;
  final String background;
  final String capsule;
  final String? slider;
  final String action;
}

const kEarnGuidePages = <IntroGuidePage>[
  IntroGuidePage(
    lines: ['SHARE', 'YOUR', 'LINK'],
    background: 'assets/intro_guide/earn-1-background.jpg',
    capsule: 'assets/intro_guide/earn-1-capsule.jpg',
    slider: 'assets/intro_guide/earn-1-slider.jpg',
    action: 'Next',
  ),
  IntroGuidePage(
    lines: ['FRIEND', 'BUYS', 'WORDS'],
    background: 'assets/intro_guide/earn-2-background.jpg',
    capsule: 'assets/intro_guide/earn-2-capsule.jpg',
    slider: 'assets/intro_guide/earn-2-slider.jpg',
    action: 'Next',
  ),
  IntroGuidePage(
    lines: ['YOUR', 'SALE', 'COUNTS'],
    background: 'assets/intro_guide/earn-3-background.jpg',
    capsule: 'assets/intro_guide/earn-3-capsule.jpg',
    slider: 'assets/intro_guide/earn-3-slider.jpg',
    action: 'Next',
  ),
  IntroGuidePage(
    lines: ['CASH', 'TO YOUR', 'BANK'],
    background: 'assets/intro_guide/earn-4-background.jpg',
    capsule: 'assets/intro_guide/earn-4-capsule.jpg',
    slider: 'assets/intro_guide/earn-4-slider.jpg',
    action: 'Start',
  ),
];

const kPlayerGuidePages = <IntroGuidePage>[
  IntroGuidePage(
    lines: ['LISTEN', 'TO EACH', 'WORD'],
    background: 'assets/intro_guide/player-1-background.jpg',
    capsule: 'assets/intro_guide/player-1-capsule.jpg',
    slider: 'assets/intro_guide/player-1-slider.jpg',
    action: 'Next',
  ),
  IntroGuidePage(
    lines: ['SAY IT', 'OUT', 'LOUD'],
    background: 'assets/intro_guide/player-2-background.jpg',
    capsule: 'assets/intro_guide/player-2-capsule.jpg',
    slider: 'assets/intro_guide/player-2-slider.jpg',
    action: 'Next',
  ),
  IntroGuidePage(
    lines: ['SEE', 'YOUR', 'SCORE'],
    background: 'assets/intro_guide/player-3-background.jpg',
    capsule: 'assets/intro_guide/player-3-capsule.jpg',
    slider: 'assets/intro_guide/player-3-slider.jpg',
    action: 'Next',
  ),
  IntroGuidePage(
    lines: ['OPEN', 'YOUR', 'PLAYER'],
    background: 'assets/intro_guide/player-4-background.jpg',
    capsule: 'assets/intro_guide/player-4-capsule.jpg',
    slider: 'assets/intro_guide/player-4-slider.jpg',
    action: 'Start',
  ),
];

/// Seen flags. Tests skip the automatic guide unless [debugShow] is true.
abstract final class IntroGuideSeen {
  @visibleForTesting
  static bool? debugShow;

  static bool get inTest =>
      !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');

  static bool get allowAuto => debugShow ?? !inTest;

  static Future<bool> hasSeen(String key) async {
    final p = await SharedPreferences.getInstance();
    return p.getBool(key) ?? false;
  }

  static Future<void> markSeen(String key) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(key, true);
  }

  /// Clears a seen flag so the guide can show again.
  static Future<void> reset(String key) async {
    final p = await SharedPreferences.getInstance();
    await p.remove(key);
  }
}

class IntroGuideScreen extends StatefulWidget {
  const IntroGuideScreen({
    super.key,
    required this.pages,
    required this.onDone,
    this.seenKey,
  });

  final List<IntroGuidePage> pages;
  final VoidCallback onDone;
  final String? seenKey;

  @override
  State<IntroGuideScreen> createState() => _IntroGuideScreenState();
}

class _IntroGuideScreenState extends State<IntroGuideScreen> {
  late final PageController _pages = PageController(keepPage: false);
  int _index = 0;
  bool _finished = false;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    if (_finished) return;
    _finished = true;
    final key = widget.seenKey;
    if (key != null) {
      try {
        await IntroGuideSeen.markSeen(key);
      } catch (_) {}
    }
    if (mounted) widget.onDone();
  }

  void _go(int i) {
    if (i < 0 || i >= widget.pages.length) return;
    _pages.animateToPage(
      i,
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
    );
  }

  void _next() {
    HapticFeedback.selectionClick();
    if (_index >= widget.pages.length - 1) {
      _finish();
    } else {
      _go(_index + 1);
    }
  }

  void _back() {
    HapticFeedback.selectionClick();
    if (_index == 0) {
      _finish();
    } else {
      _go(_index - 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_index > 0) {
          _go(_index - 1);
        } else {
          _finish();
        }
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Material(
          color: const Color(0xFF1A1A1A),
          child: PageView.builder(
            controller: _pages,
            itemCount: widget.pages.length,
            onPageChanged: (i) => setState(() => _index = i),
            itemBuilder: (context, i) {
              return _GuidePage(
                page: widget.pages[i],
                index: i,
                count: widget.pages.length,
                onBack: _back,
                onNext: _next,
              );
            },
          ),
        ),
      ),
    );
  }
}

class _GuidePage extends StatelessWidget {
  const _GuidePage({
    required this.page,
    required this.index,
    required this.count,
    required this.onBack,
    required this.onNext,
  });

  final IntroGuidePage page;
  final int index;
  final int count;
  final VoidCallback onBack;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    final size = MediaQuery.sizeOf(context);
    final scale = (size.width / 390).clamp(0.82, 1.25);
    final titleSize = 74.0 * scale;

    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(page.background, fit: BoxFit.cover),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0x66101010),
                Color(0x55181818),
                Color(0x88101010),
              ],
            ),
          ),
        ),
        // Cool grey wash so the photo reads like the reference's muted film.
        const ColoredBox(color: Color(0x33242828)),
        Positioned(
          top: pad.top + 18 * scale,
          left: 22 * scale,
          right: 22 * scale,
          child: _TopPill(index: index, count: count, scale: scale),
        ),
        Positioned(
          left: 28 * scale,
          right: 18 * scale,
          top: size.height * 0.46,
          child: _Headline(
            lines: page.lines,
            capsule: page.capsule,
            size: titleSize,
          ),
        ),
        Positioned(
          left: 22 * scale,
          right: 22 * scale,
          bottom: pad.bottom + 22 * scale,
          child: _BottomBar(
            label: page.action,
            capsule: page.slider ?? page.capsule,
            scale: scale,
            onBack: onBack,
            onNext: onNext,
          ),
        ),
      ],
    );
  }
}

class _TopPill extends StatelessWidget {
  const _TopPill({
    required this.index,
    required this.count,
    required this.scale,
  });

  final int index;
  final int count;
  final double scale;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(40),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          height: 52 * scale,
          padding: EdgeInsets.symmetric(horizontal: 22 * scale),
          decoration: BoxDecoration(
            color: const Color(0x33FFFFFF),
            borderRadius: BorderRadius.circular(40),
            border: Border.all(color: const Color(0x22FFFFFF)),
          ),
          child: Row(
            children: [
              for (var i = 0; i < count; i++) ...[
                if (i > 0) SizedBox(width: 7 * scale),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 280),
                  curve: Curves.easeOutCubic,
                  width: (i == index ? 22 : 7) * scale,
                  height: 7 * scale,
                  decoration: BoxDecoration(
                    color: i == index
                        ? const Color(0xFFE7F58A)
                        : const Color(0x99E8E8E8),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ],
              const Spacer(),
              Text(
                '${index + 1} of $count',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w400,
                  fontSize: 15 * scale,
                  color: const Color(0xFFE7F58A),
                  letterSpacing: 0.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Headline extends StatelessWidget {
  const _Headline({
    required this.lines,
    required this.capsule,
    required this.size,
  });

  final List<String> lines;
  final String capsule;
  final double size;

  TextStyle get _style => TextStyle(
        fontFamily: 'Inter',
        fontWeight: FontWeight.w300,
        fontSize: size,
        height: 0.98,
        letterSpacing: size * 0.01,
        color: const Color(0xFFF7F7F7),
      );

  @override
  Widget build(BuildContext context) {
    final capW = size * 1.72;
    final capH = size * 0.92;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(lines[0], style: _style),
              SizedBox(width: size * 0.16),
              ClipRRect(
                borderRadius: BorderRadius.circular(capH),
                child: Image.asset(
                  capsule,
                  width: capW,
                  height: capH,
                  fit: BoxFit.cover,
                ),
              ),
            ],
          ),
        ),
        for (final line in lines.skip(1)) Text(line, style: _style),
      ],
    );
  }
}

class _BottomBar extends StatefulWidget {
  const _BottomBar({
    required this.label,
    required this.capsule,
    required this.scale,
    required this.onBack,
    required this.onNext,
  });

  final String label;
  final String capsule;
  final double scale;
  final VoidCallback onBack;
  final VoidCallback onNext;

  @override
  State<_BottomBar> createState() => _BottomBarState();
}

class _BottomBarState extends State<_BottomBar> {
  double _drag = 0;

  @override
  Widget build(BuildContext context) {
    final s = widget.scale;
    final knob = 74 * s;
    final trackH = 78 * s;
    return Row(
      children: [
        GestureDetector(
          key: const ValueKey('intro-guide-back'),
          onTap: widget.onBack,
          child: Container(
            width: 74 * s,
            height: 74 * s,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xCCFFFFFF), width: 1.2),
              color: const Color(0x14FFFFFF),
            ),
            child: CustomPaint(
              painter: _ChevronPainter(left: true),
            ),
          ),
        ),
        SizedBox(width: 12 * s),
        Expanded(
          child: LayoutBuilder(
            builder: (context, box) {
              final maxDrag = (box.maxWidth - knob - 6 * s).clamp(0.0, 400.0);
              return GestureDetector(
                key: const ValueKey('intro-guide-slide'),
                onTap: widget.onNext,
                onHorizontalDragUpdate: (d) {
                  setState(() {
                    _drag = (_drag + d.delta.dx).clamp(0.0, maxDrag);
                  });
                },
                onHorizontalDragEnd: (_) {
                  final done = _drag > maxDrag * 0.55;
                  setState(() => _drag = 0);
                  if (done) widget.onNext();
                },
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(trackH),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                    child: Container(
                      height: trackH,
                      decoration: BoxDecoration(
                        color: const Color(0x55C8C8C8),
                        borderRadius: BorderRadius.circular(trackH),
                        border: Border.all(color: const Color(0x33FFFFFF)),
                      ),
                      child: Stack(
                        alignment: Alignment.centerLeft,
                        children: [
                          Positioned(
                            left: knob + 8 * s,
                            right: 18 * s,
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    widget.label,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontFamily: 'Inter',
                                      fontWeight: FontWeight.w400,
                                      fontSize: 20 * s,
                                      color: const Color(0xE6FFFFFF),
                                    ),
                                  ),
                                ),
                                SizedBox(
                                  width: 28 * s,
                                  height: 22 * s,
                                  child: CustomPaint(painter: _DoubleChevronPainter()),
                                ),
                              ],
                            ),
                          ),
                          Positioned(
                            left: 3 * s + _drag,
                            child: Container(
                              width: knob,
                              height: knob,
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: Padding(
                                padding: EdgeInsets.all(16 * s),
                                child: ClipOval(
                                  child: Image.asset(
                                    widget.capsule,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Shows the Earn guide once, on top of the Earn page, the first time it opens.
class EarnGuideGate extends StatefulWidget {
  const EarnGuideGate({super.key, required this.child});
  final Widget child;

  @override
  State<EarnGuideGate> createState() => _EarnGuideGateState();
}

class _EarnGuideGateState extends State<EarnGuideGate> {
  bool? _show;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!IntroGuideSeen.allowAuto) {
      if (mounted) setState(() => _show = false);
      return;
    }
    var seen = false;
    try {
      seen = await IntroGuideSeen.hasSeen(kEarnGuideSeenKey);
    } catch (_) {}
    if (mounted) setState(() => _show = !seen);
  }

  @override
  Widget build(BuildContext context) {
    if (_show != true) return widget.child;
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        IntroGuideScreen(
          pages: kEarnGuidePages,
          seenKey: kEarnGuideSeenKey,
          onDone: () {
            if (mounted) setState(() => _show = false);
          },
        ),
      ],
    );
  }
}

class _ChevronPainter extends CustomPainter {
  _ChevronPainter({required this.left});
  final bool left;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final cx = size.width / 2;
    final cy = size.height / 2;
    final path = Path();
    if (left) {
      path.moveTo(cx + 5, cy - 9);
      path.lineTo(cx - 4, cy);
      path.lineTo(cx + 5, cy + 9);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _ChevronPainter oldDelegate) => false;
}

class _DoubleChevronPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xCCFFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final cy = size.height / 2;
    for (final dx in [0.0, 8.0]) {
      final path = Path()
        ..moveTo(4 + dx, cy - 7)
        ..lineTo(11 + dx, cy)
        ..lineTo(4 + dx, cy + 7);
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
