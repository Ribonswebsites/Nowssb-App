/// The store research sheet from the website (`nwsb-fs` / part077.js).
///
/// Each store asks once. Agreeing in one does not agree for the others.
library;

import 'package:nowssb/widgets/nowssb_icon.dart';
import 'dart:math' as math;
import '../../shell/tablet.dart';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../admin/template/editable.dart';
import '../../data/settings.dart';
import '../../theme/grove.dart';
import '../ultra/ultra_nav.dart' show OrbLoopVideo;

Future<void> askStoreTerms(
  BuildContext context, {
  required String which,
  required String head,
}) async {
  final prefs = await SharedPreferences.getInstance();
  final key = 'nwsb_terms_$which';
  if (prefs.getString(key) == '1') return;
  if (!context.mounted) return;
  final agreed = await showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Store terms',
    barrierColor: groveOn ? const Color(0xFFF7F6F2) : const Color(0xF008080A),
    transitionDuration: const Duration(milliseconds: 480),
    pageBuilder: (context, _, __) =>
        TabletSheet(child: _StoreTermsSheet(head: head)),
    transitionBuilder: (context, animation, _, child) {
      return FadeTransition(
        opacity: animation.drive(CurveTween(curve: Curves.easeOutCubic)),
        child: child,
      );
    },
  );
  if (agreed == true) {
    await prefs.setString(key, '1');
    return;
  }
  if (context.mounted) Navigator.of(context).maybePop();
}

class StoreTermsHost extends StatefulWidget {
  const StoreTermsHost({
    super.key,
    required this.which,
    required this.head,
    required this.child,
  });

  final String which;
  final String head;
  final Widget child;

  @override
  State<StoreTermsHost> createState() => _StoreTermsHostState();
}

class _StoreTermsHostState extends State<StoreTermsHost> {
  bool _asked = false;

  /// The Store tab is kept mounted (off-stage, tickers muted) inside the nav
  /// shell's IndexedStack from the first frame. Asking from initState put
  /// the Store's research sheet over the HOME on every fresh launch. Ask
  /// only once this page is really on screen: TickerMode is a dependency, so
  /// this runs again the moment the tab is selected.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_asked || !TickerMode.of(context)) return;
    _asked = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (!TickerMode.of(context)) {
        _asked = false;
        return;
      }
      askStoreTerms(context, which: widget.which, head: widget.head);
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _StoreTermsSheet extends StatefulWidget {
  const _StoreTermsSheet({required this.head});
  final String head;

  @override
  State<_StoreTermsSheet> createState() => _StoreTermsSheetState();
}

class _StoreTermsSheetState extends State<_StoreTermsSheet> {
  final PageController _pages = PageController(keepPage: false);
  int _index = 0;
  bool _closing = false;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  List<String> get _firstLines {
    switch (widget.head) {
      case 'Before you subscribe':
        return const ['BEFORE', 'YOU', 'SUBSCRIBE'];
      case 'Before you resell':
        return const ['BEFORE', 'YOU', 'RESELL'];
      case 'Before you enter the store':
        return const ['BEFORE YOU', 'ENTER', 'THE STORE'];
      case 'Ebooks described by sound':
        return const ['EBOOKS', 'DESCRIBED', 'BY SOUND'];
      case 'Meanings described by sound':
        return const ['MEANINGS', 'DESCRIBED', 'BY SOUND'];
      case 'Words described by sound':
        return const ['WORDS', 'DESCRIBED', 'BY SOUND'];
      default:
        final words = widget.head.trim().toUpperCase().split(RegExp(r'\s+'));
        if (words.length <= 3) return words;
        return [
          words.first,
          words.sublist(1, words.length - 1).join(' '),
          words.last,
        ];
    }
  }

  void _close(bool agreed) {
    if (_closing) return;
    final route = ModalRoute.of(context);
    if (route != null && !route.isCurrent) return;
    _closing = true;
    Navigator.of(context).pop(agreed);
  }

  void _go(int i) {
    if (i < 0 || i > 1 || !_pages.hasClients) return;
    HapticFeedback.selectionClick();
    if (MediaQuery.disableAnimationsOf(context)) {
      _pages.jumpToPage(i);
      return;
    }
    _pages.animateToPage(
      i,
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
    );
  }

  static const _classic = [
    'assets/store_bg/store-mood-01.jpg',
    'assets/store_bg/store-mood-04.jpg',
  ];
  static const _grove = [
    'assets/store_bg/store-mood-09.jpg',
    'assets/store_bg/store-mood-02.jpg',
  ];

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Settings.instance,
      builder: (context, _) => _build(context, groveOn),
    );
  }

  Widget _build(BuildContext context, bool grove) {
    final pad = MediaQuery.paddingOf(context);
    final size = MediaQuery.sizeOf(context);
    final compact = size.height < 700;
    final scale = (size.width / 390).clamp(0.82, 1.25);
    final reduce = MediaQuery.disableAnimationsOf(context);
    final background = (grove ? _grove : _classic)[_index];
    final capsule = grove
        ? (_index == 0
            ? 'assets/store_bg/store-mood-02.jpg'
            : 'assets/images/earn_emerald_hero.jpg')
        : (_index == 0
            ? 'assets/store_bg/store-mood-05.jpg'
            : 'assets/store_bg/store-mood-08.jpg');
    final accent = grove ? const Color(0xFFDDF5B8) : const Color(0xFFE7F58A);
    final routeAnimation = ModalRoute.of(context)?.animation;

    Widget foreground = Padding(
      padding: EdgeInsets.fromLTRB(
        22 * scale,
        pad.top + (compact ? 10 : 18 * scale),
        22 * scale,
        pad.bottom + (compact ? 10 : 22 * scale),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _Glass(
                  grove: grove,
                  radius: 40,
                  child: SizedBox(
                    height: compact ? 44 : 52 * scale,
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 22 * scale),
                      child: Row(
                        children: [
                          for (var i = 0; i < 2; i++) ...[
                            if (i > 0) SizedBox(width: 7 * scale),
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 280),
                              curve: Curves.easeOutCubic,
                              width: (i == _index ? 22 : 7) * scale,
                              height: 7 * scale,
                              decoration: BoxDecoration(
                                color: i == _index
                                    ? accent
                                    : const Color(0xB3E8E8E8),
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ],
                          const Spacer(),
                          Text(
                            '${_index + 1} of 2',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 15 * scale,
                              color: grove
                                  ? const Color(0xFF10281C)
                                  : const Color(0xFF2B2115),
                              fontWeight: FontWeight.w500,
                              letterSpacing: 0.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(width: 10 * scale),
              _RoundButton(
                key: const ValueKey('store-terms-close'),
                label: 'Close',
                icon: 'close',
                size: compact ? 44 : 52 * scale,
                grove: grove,
                onTap: () => _close(false),
              ),
            ],
          ),
          Expanded(
            child: PageView.builder(
              key: const ValueKey('store-terms-pages'),
              controller: _pages,
              itemCount: 2,
              onPageChanged: (i) => setState(() => _index = i),
              itemBuilder: (context, i) {
                final pageCapsule = grove
                    ? (i == 0
                        ? 'assets/store_bg/store-mood-02.jpg'
                        : 'assets/images/earn_emerald_hero.jpg')
                    : (i == 0
                        ? 'assets/store_bg/store-mood-05.jpg'
                        : 'assets/store_bg/store-mood-08.jpg');
                final slide = _Slide(
                  index: i,
                  lines: i == 0 ? _firstLines : const ['WHAT', 'YOU', 'UNLOCK'],
                  capsule: pageCapsule,
                  grove: grove,
                  accent: accent,
                  scale: scale,
                  compact: compact,
                );
                if (reduce) return slide;
                return AnimatedBuilder(
                  animation: _pages,
                  child: slide,
                  builder: (context, child) {
                    var delta = 0.0;
                    if (_pages.hasClients &&
                        _pages.positions.length == 1 &&
                        _pages.position.haveDimensions) {
                      delta = ((_pages.page ?? _index.toDouble()) - i)
                          .clamp(-1.0, 1.0);
                    }
                    return Transform(
                      alignment: delta > 0
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      transform: Matrix4.identity()
                        ..setEntry(3, 2, 0.0012)
                        ..rotateY(delta * 0.32),
                      child: child,
                    );
                  },
                );
              },
            ),
          ),
          SizedBox(height: compact ? 10 : 16 * scale),
          Row(
            children: [
              _RoundButton(
                key: const ValueKey('store-terms-back'),
                label: _index == 0 ? 'Leave for now' : 'Previous page',
                icon: _index == 0 ? 'arrow_left' : 'chevron_left',
                size: compact ? 52 : 62 * scale,
                grove: grove,
                onTap: () {
                  if (_index == 0) {
                    _close(false);
                  } else {
                    _go(_index - 1);
                  }
                },
              ),
              SizedBox(width: 12 * scale),
              Expanded(
                child: AnimatedSwitcher(
                  duration: reduce
                      ? Duration.zero
                      : const Duration(milliseconds: 280),
                  child: _index == 0
                      ? _NextControl(
                          key: const ValueKey('store-terms-next'),
                          capsule: capsule,
                          grove: grove,
                          height: compact ? 52 : 62 * scale,
                          onNext: () => _go(1),
                        )
                      : _AgreeButton(
                          key: const ValueKey('store-terms-agree'),
                          grove: grove,
                          height: compact ? 52 : 62 * scale,
                          onTap: () => _close(true),
                        ),
                ),
              ),
            ],
          ),
          SizedBox(height: compact ? 8 : 10 * scale),
          _Action(
            key: const ValueKey('store-terms-not-now'),
            label: 'Not Now',
            onTap: () => _close(false),
            child: _Glass(
              grove: grove,
              radius: 999,
              child: Container(
                width: double.infinity,
                constraints:
                    BoxConstraints(minHeight: compact ? 44 : 48 * scale),
                alignment: Alignment.center,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: EditableLabel(
                  'store_terms_sheet.Pill',
                  'Not Now',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    color: grove
                        ? const Color(0xFF10281C)
                        : const Color(0xFF2B2115),
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );

    if (!reduce && routeAnimation != null) {
      final content = foreground;
      foreground = AnimatedBuilder(
        animation: routeAnimation,
        child: content,
        builder: (context, child) {
          final t = Curves.easeOutCubic
              .transform(routeAnimation.value.clamp(0.0, 1.0));
          final remaining = 1 - t;
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0011)
              ..translateByDouble(0, 36 * remaining, 0, 1)
              ..rotateX(0.16 * remaining)
              ..scaleByDouble(
                0.94 + 0.06 * t,
                0.94 + 0.06 * t,
                1,
                1,
              ),
            child: child,
          );
        },
      );
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Material(
        color: grove ? const Color(0xFF173A28) : const Color(0xFF12313B),
        child: Stack(
          fit: StackFit.expand,
          children: [
            AnimatedSwitcher(
              duration:
                  reduce ? Duration.zero : const Duration(milliseconds: 420),
              child: SizedBox.expand(
                key: ValueKey(background),
                child: Image.asset(
                  background,
                  fit: BoxFit.cover,
                  excludeFromSemantics: true,
                ),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0, 0.32, 0.62, 1],
                  colors: grove
                      ? const [
                          Color(0x55103D29),
                          Color(0x441A5437),
                          Color(0x99103B29),
                          Color(0xE60B2D20),
                        ]
                      : const [
                          Color(0x440B2028),
                          Color(0x220B2028),
                          Color(0x880C252D),
                          Color(0xDD091D25),
                        ],
                ),
              ),
            ),
            if (grove)
              IgnorePointer(
                child: Stack(
                  clipBehavior: Clip.hardEdge,
                  children: [
                    Positioned(
                      left: -46 * scale,
                      top: size.height * 0.115,
                      child: GrovePlant(
                        asset: _index == 0 ? kGroveMonstera : kGroveEucalyptus,
                        size: 132 * scale,
                      ),
                    ),
                    Positioned(
                      right: -38 * scale,
                      top: size.height * 0.105,
                      child: GrovePlant(
                        asset: _index == 0 ? kGroveMaidenhair : kGroveCalathea,
                        size: 126 * scale,
                      ),
                    ),
                    Positioned(
                      left: -34 * scale,
                      bottom: 54 * scale,
                      child: GrovePlant(
                        asset: kGroveAloe,
                        size: 100 * scale,
                      ),
                    ),
                    Positioned(
                      right: -26 * scale,
                      bottom: 38 * scale,
                      child: GrovePlant(
                        asset: kGroveSilver,
                        size: 88 * scale,
                      ),
                    ),
                  ],
                ),
              ),
            foreground,
          ],
        ),
      ),
    );
  }
}

class _Slide extends StatelessWidget {
  const _Slide({
    required this.index,
    required this.lines,
    required this.capsule,
    required this.grove,
    required this.accent,
    required this.scale,
    required this.compact,
  });

  final int index;
  final List<String> lines;
  final String capsule;
  final bool grove;
  final Color accent;
  final double scale;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final titleSize = (compact ? 44.0 : 62.0) * scale;
    final style = TextStyle(
      fontFamily: 'Inter',
      fontWeight: FontWeight.w300,
      fontSize: titleSize,
      height: 0.98,
      letterSpacing: titleSize * 0.01,
      color: const Color(0xFFF7F7F7),
      shadows: const [Shadow(color: Color(0x55000000), blurRadius: 14)],
    );
    final ink = grove ? const Color(0xFF10281C) : const Color(0xFF2B2115);
    final body = TextStyle(
      fontFamily: 'Inter',
      fontWeight: FontWeight.w400,
      fontSize: compact ? 14.5 : 16 * scale,
      height: 1.38,
      letterSpacing: -0.1,
      color: ink,
    );
    final label = TextStyle(
      fontFamily: 'Inter',
      fontWeight: FontWeight.w500,
      fontSize: 14 * scale,
      letterSpacing: 0.1,
      color: ink,
    );
    const slot = 'store_terms_sheet.StoreTermsSheet';

    return LayoutBuilder(
      builder: (context, c) {
        final textScale = MediaQuery.textScalerOf(context).scale(15) / 15;
        final needsFallback = c.maxHeight < 440 || textScale > 1.15;
        final headline = Semantics(
          header: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(
                  children: [
                    Text(lines.first, style: style),
                    SizedBox(width: titleSize * 0.16),
                    Container(
                      width: titleSize * 1.72,
                      height: titleSize * 0.92,
                      foregroundDecoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(titleSize),
                        border: Border.all(
                          color: const Color(0xCCFFFFFF),
                          width: 1,
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(titleSize),
                        child: Image.asset(
                          capsule,
                          fit: BoxFit.cover,
                          excludeFromSemantics: true,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              for (final line in lines.skip(1))
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(line, style: style),
                ),
            ],
          ),
        );

        final card = _Glass(
          grove: grove,
          radius: 28,
          child: Padding(
            padding: EdgeInsets.all((compact ? 14 : 18) * scale),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: index == 0
                  ? [
                      _CardLabel(
                        icon: 'waves',
                        grove: grove,
                        child: EditableLabel(
                          slot,
                          'A research proposal',
                          style: label,
                        ),
                      ),
                      SizedBox(height: compact ? 8 : 12),
                      EditableLabel(
                        slot,
                        'Natural-Origin Word Science (NOWS) explores where human language came from.',
                        style: body.copyWith(
                          fontWeight: FontWeight.w500,
                          fontSize: compact ? 16 : 18 * scale,
                          height: 1.28,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 8),
                      EditableLabel(
                        slot,
                        'This store describes words and their meanings by their sounds.',
                        style: body,
                      ),
                    ]
                  : [
                      _CardLabel(
                        icon: 'book',
                        grove: grove,
                        child: EditableLabel(
                          slot,
                          'Read before you buy',
                          style: label,
                        ),
                      ),
                      SizedBox(height: compact ? 8 : 10),
                      EditableLabel(
                        slot,
                        'This idea is a hypothesis offered for testing. It is not an established finding of historical linguistics.',
                        style: body,
                      ),
                      const SizedBox(height: 8),
                      EditableLabel(
                        slot,
                        'Your purchase unlocks writing based on this idea. Agreeing saves that you have read this notice.',
                        style: body,
                      ),
                    ],
            ),
          ),
        );

        final orbSize = (c.maxHeight * 0.36).clamp(72.0, 250.0);
        if (needsFallback) {
          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: c.maxHeight < 300 ? 90 : 130,
                  child: _NoticeHero(grove: grove, index: index, maxSize: 110),
                ),
                Padding(
                  padding: EdgeInsets.only(left: 6 * scale),
                  child: headline,
                ),
                const SizedBox(height: 12),
                card,
              ],
            ),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: compact ? 6 : 12),
                child: _NoticeHero(
                  grove: grove,
                  index: index,
                  maxSize: math.max(orbSize, compact ? 120.0 : 180.0),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.only(left: 6 * scale),
              child: headline,
            ),
            SizedBox(height: compact ? 10 : 18 * scale),
            card,
          ],
        );
      },
    );
  }
}

class _NoticeHero extends StatelessWidget {
  const _NoticeHero({
    required this.grove,
    required this.index,
    required this.maxSize,
  });
  final bool grove;
  final int index;
  final double maxSize;

  @override
  Widget build(BuildContext context) {
    if (grove) return _GroveBotanical(index: index, maxSize: maxSize);
    return LayoutBuilder(
      builder: (context, c) {
        final d = math.min(maxSize, math.min(c.maxWidth, c.maxHeight));
        return Center(
          child: ExcludeSemantics(
            child: Container(
              key: const ValueKey('store-terms-orb'),
              width: d,
              height: d,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFF0A45E).withValues(alpha: 0.55),
                    blurRadius: 46,
                    spreadRadius: 2,
                  ),
                  const BoxShadow(
                    color: Color(0x55000000),
                    blurRadius: 22,
                    offset: Offset(0, 14),
                  ),
                ],
              ),
              child: ClipOval(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      'assets/subscribe_notice/notice_orb_still.jpg',
                      fit: BoxFit.cover,
                    ),
                    const OrbLoopVideo(
                      asset: 'assets/subscribe_notice/notice_orb_loop.mp4',
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Grove hero: the theme's own plants, never an orb.
class _GroveBotanical extends StatelessWidget {
  const _GroveBotanical({required this.index, required this.maxSize});
  final int index;
  final double maxSize;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final d = math.min(maxSize, math.min(c.maxWidth, c.maxHeight));
        final plants = index == 0
            ? const [
                (kGroveTreeBackdrop, 0.00, 0.02, 0.92, 0.0),
                (kGroveMonstera, -0.28, 0.18, 0.62, -0.18),
                (kGroveJade, 0.22, 0.28, 0.58, 0.12),
                (kGroveEucalyptus, -0.02, -0.16, 0.48, 0.05),
                (kGroveAloe, 0.30, -0.02, 0.42, 0.22),
              ]
            : const [
                (kGroveTreeBackdrop, 0.02, 0.00, 0.90, 0.0),
                (kGroveCalathea, -0.26, 0.16, 0.60, -0.1),
                (kGroveMaidenhair, 0.18, 0.22, 0.62, 0.08),
                (kGroveOlive, -0.04, -0.14, 0.46, -0.04),
                (kGroveSilver, 0.32, 0.02, 0.40, 0.16),
              ];
        return Center(
          child: SizedBox(
            key: const ValueKey('store-terms-grove-plants'),
            width: d * 1.15,
            height: d,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                for (final plant in plants)
                  Transform.translate(
                    offset: Offset(plant.$2 * d, plant.$3 * d),
                    child: Transform.rotate(
                      angle: plant.$5,
                      child: plant.$1 == kGroveTreeBackdrop
                          ? Opacity(
                              opacity: 0.92,
                              child: Image.asset(
                                plant.$1,
                                width: d * plant.$4,
                                fit: BoxFit.contain,
                                excludeFromSemantics: true,
                              ),
                            )
                          : GrovePlant(asset: plant.$1, size: d * plant.$4),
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

class _CardLabel extends StatelessWidget {
  const _CardLabel({
    required this.icon,
    required this.grove,
    required this.child,
  });
  final String icon;
  final bool grove;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: 0.42),
            border: Border.all(
                color: Colors.white.withValues(alpha: 0.72), width: 1),
          ),
          child: NowssbIcon(
            icon,
            size: 17,
            color: grove ? const Color(0xFF173024) : const Color(0xFF2B2115),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(child: child),
      ],
    );
  }
}

class _Glass extends StatelessWidget {
  const _Glass({
    required this.child,
    required this.grove,
    required this.radius,
  });
  final Widget child;
  final bool grove;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final br = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: br,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: br,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: CustomPaint(
            painter: _AuroraGlassPainter(grove: grove),
            foregroundPainter: _GlassRim(radius),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Request-hub aurora glass, recoloured for this notice:
/// warm amber in Classic, sage green in Grove.
class _AuroraGlassPainter extends CustomPainter {
  const _AuroraGlassPainter({required this.grove});
  final bool grove;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    if (grove) {
      canvas.drawRect(rect, Paint()..color = const Color(0xFFD7E8C8));
      _blob(canvas, size, const Offset(0.18, -0.04), 0.62,
          const Color(0xFFF4F7E4), 0.92);
      _blob(canvas, size, const Offset(0.92, 0.04), 0.50,
          const Color(0xFFC5DDB0), 0.80);
      _blob(canvas, size, const Offset(0.48, 0.42), 0.46,
          const Color(0xFF7EAE78), 0.55);
      _blob(canvas, size, const Offset(0.08, 0.62), 0.40,
          const Color(0xFFE7F0D4), 0.70);
      _blob(canvas, size, const Offset(0.78, 0.78), 0.46,
          const Color(0xFF5F8D6A), 0.42);
      _blob(canvas, size, const Offset(0.42, 0.86), 0.38,
          const Color(0xFFF7FBEF), 0.62);
      _blob(canvas, size, const Offset(1.02, 1.02), 0.42,
          const Color(0xFF3E684C), 0.28);
    } else {
      canvas.drawRect(rect, Paint()..color = const Color(0xFFE8C98A));
      _blob(canvas, size, const Offset(0.18, -0.04), 0.58,
          const Color(0xFFF6E2B0), 0.95);
      _blob(canvas, size, const Offset(0.94, 0.02), 0.50,
          const Color(0xFFF0C888), 0.86);
      _blob(canvas, size, const Offset(0.46, 0.40), 0.42,
          const Color(0xFFD9A24A), 0.55);
      _blob(canvas, size, const Offset(0.06, 0.58), 0.40,
          const Color(0xFFE8B86A), 0.62);
      _blob(canvas, size, const Offset(0.52, 0.74), 0.44,
          const Color(0xFFE08A48), 0.48);
      _blob(canvas, size, const Offset(0.40, 0.88), 0.36,
          const Color(0xFFFFF1D2), 0.70);
      _blob(canvas, size, const Offset(0.90, 0.98), 0.42,
          const Color(0xFFE07A4E), 0.46);
    }
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: 0.28),
            Colors.white.withValues(alpha: 0.04),
            Colors.white.withValues(alpha: 0.16),
          ],
        ).createShader(rect),
    );
  }

  void _blob(
    Canvas canvas,
    Size size,
    Offset relCenter,
    double relRadius,
    Color color,
    double opacity,
  ) {
    final center =
        Offset(size.width * relCenter.dx, size.height * relCenter.dy);
    final radius = math.max(size.width, size.height) * relRadius;
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [
          color.withValues(alpha: opacity),
          color.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, paint);
  }

  @override
  bool shouldRepaint(covariant _AuroraGlassPainter oldDelegate) =>
      oldDelegate.grove != grove;
}

class _GlassRim extends CustomPainter {
  const _GlassRim(this.radius);
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final r = math.min(radius, size.shortestSide / 2);
    final outer = RRect.fromRectAndRadius(
      rect.deflate(0.5),
      Radius.circular(r),
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xF2FFFFFF),
          Color(0x66FFFFFF),
          Color(0xCCFFFFFF),
        ],
      ).createShader(rect);
    canvas.drawRRect(outer, paint);
    canvas.drawRRect(
      outer.deflate(2),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x55FFFFFF), Color(0x00FFFFFF), Color(0x22FFFFFF)],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_GlassRim oldDelegate) => oldDelegate.radius != radius;
}

class _Action extends StatefulWidget {
  const _Action({
    super.key,
    required this.label,
    required this.onTap,
    required this.child,
  });
  final String label;
  final VoidCallback onTap;
  final Widget child;

  @override
  State<_Action> createState() => _ActionState();
}

class _ActionState extends State<_Action> {
  bool _down = false;

  void _set(bool value) {
    if (_down != value && mounted) setState(() => _down = value);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: widget.label,
      onTap: widget.onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onTapDown: (_) => _set(true),
        onTapUp: (_) => _set(false),
        onTapCancel: () => _set(false),
        child: AnimatedScale(
          scale: _down ? 0.96 : 1,
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOutCubic,
          child: widget.child,
        ),
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    super.key,
    required this.label,
    required this.icon,
    required this.size,
    required this.grove,
    required this.onTap,
  });
  final String label;
  final String icon;
  final double size;
  final bool grove;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _Action(
      label: label,
      onTap: onTap,
      child: _Glass(
        grove: grove,
        radius: size / 2,
        child: SizedBox(
          width: size,
          height: size,
          child: Center(
            child: NowssbIcon(icon,
                size: 22,
                color:
                    grove ? const Color(0xFF10281C) : const Color(0xFF2B2115)),
          ),
        ),
      ),
    );
  }
}

class _AgreeButton extends StatelessWidget {
  const _AgreeButton({
    super.key,
    required this.grove,
    required this.height,
    required this.onTap,
  });
  final bool grove;
  final double height;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ink = grove ? kGroveInk : const Color(0xFF10252B);
    return _Action(
      label: 'I Agree · Continue',
      onTap: onTap,
      child: Container(
        constraints: BoxConstraints(minHeight: height),
        padding: const EdgeInsets.fromLTRB(18, 8, 12, 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: Colors.white, width: 1),
          boxShadow: const [
            BoxShadow(
              color: Color(0x40FFFFFF),
              blurRadius: 18,
            ),
            BoxShadow(
              color: Color(0x33000000),
              blurRadius: 16,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: EditableLabel(
                  'store_terms_sheet.Pill',
                  'I Agree · Continue',
                  maxLines: 1,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    color: ink,
                    fontSize: 17,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color:
                    grove ? const Color(0xFFE4F0E4) : const Color(0xFFFFEBD6),
              ),
              child: NowssbIcon('check', size: 19, color: ink),
            ),
          ],
        ),
      ),
    );
  }
}

class _NextControl extends StatefulWidget {
  const _NextControl({
    super.key,
    required this.capsule,
    required this.grove,
    required this.height,
    required this.onNext,
  });
  final String capsule;
  final bool grove;
  final double height;
  final VoidCallback onNext;

  @override
  State<_NextControl> createState() => _NextControlState();
}

class _NextControlState extends State<_NextControl> {
  double _drag = 0;

  @override
  Widget build(BuildContext context) {
    final h = widget.height;
    final knob = h - 6;
    return Semantics(
      button: true,
      label: 'Next',
      onTap: widget.onNext,
      excludeSemantics: true,
      child: LayoutBuilder(
        builder: (context, box) {
          final maxDrag = math.max(0.0, box.maxWidth - knob - 6);
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onNext,
            onHorizontalDragUpdate: (d) {
              setState(() {
                _drag = (_drag + d.delta.dx).clamp(0.0, maxDrag);
              });
            },
            onHorizontalDragCancel: () => setState(() => _drag = 0),
            onHorizontalDragEnd: (_) {
              final done = maxDrag > 0 && _drag > maxDrag * 0.55;
              setState(() => _drag = 0);
              if (done) widget.onNext();
            },
            child: _Glass(
              grove: widget.grove,
              radius: h,
              child: SizedBox(
                height: h,
                child: Stack(
                  alignment: Alignment.centerLeft,
                  children: [
                    Positioned(
                      left: knob + 8,
                      right: 18,
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Next',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontWeight: FontWeight.w500,
                                fontSize: 18,
                                letterSpacing: -0.2,
                                color: widget.grove
                                    ? const Color(0xFF10281C)
                                    : const Color(0xFF2B2115),
                              ),
                            ),
                          ),
                          NowssbIcon(
                            'double_chevron_right',
                            size: 22,
                            color: widget.grove
                                ? const Color(0xFF10281C)
                                : const Color(0xFF2B2115),
                          ),
                        ],
                      ),
                    ),
                    Positioned(
                      left: 3 + _drag,
                      child: Container(
                        width: knob,
                        height: knob,
                        padding: const EdgeInsets.all(10),
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: ClipOval(
                          child: Image.asset(
                            widget.capsule,
                            fit: BoxFit.cover,
                            excludeFromSemantics: true,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
