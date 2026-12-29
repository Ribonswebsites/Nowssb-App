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
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 15,
                              color: Colors.white,
                              fontWeight: FontWeight.w500,
                              letterSpacing: 0,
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
                child: const EditableLabel(
                  'store_terms_sheet.Pill',
                  'Not Now',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0,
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
            _NoticeTone(index: _index, child: foreground),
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
    final body = TextStyle(
      fontFamily: 'Inter',
      fontWeight: FontWeight.w300,
      fontSize: 13,
      height: 1.3,
      letterSpacing: 0,
      color: Colors.white.withValues(alpha: 0.82),
    );
    const title = TextStyle(
      fontFamily: 'Inter',
      fontWeight: FontWeight.w300,
      fontSize: 26,
      height: 1.05,
      letterSpacing: -0.5,
      color: Colors.white,
    );
    const label = TextStyle(
      fontFamily: 'Inter',
      fontWeight: FontWeight.w500,
      fontSize: 15,
      letterSpacing: 0,
      color: Colors.white,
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
          index: index,
          radius: 34,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      decoration: _roundGlassDecoration,
                      child: NowssbIcon(
                        index == 0 ? 'waves' : 'book',
                        size: 40 * 0.46,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: EditableLabel(
                        slot,
                        index == 0
                            ? 'A research proposal'
                            : 'Read before you buy',
                        style: label,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: compact ? 10 : 14),
                EditableLabel(
                  slot,
                  index == 0
                      ? 'Natural-Origin Word Science (NOWS) explores where human language came from.'
                      : 'This idea is a hypothesis offered for testing. It is not an established finding of historical linguistics.',
                  style: title,
                ),
                const SizedBox(height: 3),
                EditableLabel(
                  slot,
                  index == 0
                      ? 'This store describes words and their meanings by their sounds.'
                      : 'Your purchase unlocks writing based on this idea. Agreeing saves that you have read this notice.',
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
                    color: (index == 0
                            ? const Color(0xFFF0A45E)
                            : const Color(0xFF00B6DB))
                        .withValues(alpha: 0.55),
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
                      index == 0
                          ? 'assets/subscribe_notice/notice_orb_still.jpg'
                          : 'assets/subscribe_notice/notice_ocean_orb_still.jpg',
                      fit: BoxFit.cover,
                    ),
                    OrbLoopVideo(
                      key: ValueKey(index),
                      asset: index == 0
                          ? 'assets/subscribe_notice/notice_orb_loop.mp4'
                          : 'assets/subscribe_notice/notice_ocean_orb_loop.mp4',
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

class _NoticeTone extends InheritedWidget {
  const _NoticeTone({required this.index, required super.child});
  final int index;

  static int of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_NoticeTone>()?.index ?? 0;

  @override
  bool updateShouldNotify(_NoticeTone oldWidget) => oldWidget.index != index;
}

final _roundGlassDecoration = BoxDecoration(
  shape: BoxShape.circle,
  gradient: RadialGradient(
    center: const Alignment(-0.35, -0.4),
    radius: 0.95,
    colors: [
      Colors.white.withValues(alpha: 0.34),
      Colors.white.withValues(alpha: 0.12),
      Colors.white.withValues(alpha: 0.05),
    ],
  ),
  border: Border.all(
    color: Colors.white.withValues(alpha: 0.46),
    width: 1.1,
  ),
);

class _Glass extends StatelessWidget {
  const _Glass({
    required this.child,
    required this.grove,
    required this.radius,
    this.index,
    this.round = false,
  });
  final Widget child;
  final bool grove;
  final double radius;
  final int? index;
  final bool round;

  @override
  Widget build(BuildContext context) {
    final slide = index ?? _NoticeTone.of(context);
    final br = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: br,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.10),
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
            foregroundPainter: _GlassRim(radius),
            child: CustomPaint(
              painter: _AuroraGlassPainter(grove: grove, index: slide),
              child: round
                  ? DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: _roundGlassDecoration.gradient,
                      ),
                      child: child,
                    )
                  : child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Same aurora construction as the Request hub, in each slide's own colours.
class _AuroraGlassPainter extends CustomPainter {
  const _AuroraGlassPainter({required this.grove, required this.index});
  final bool grove;
  final int index;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    // Let the blurred scene remain visible through the saturated colour.
    canvas.saveLayer(rect, Paint()..color = const Color(0xE8FFFFFF));
    if (grove) {
      canvas.drawRect(rect, Paint()..color = const Color(0xFF148A52));
      _blob(canvas, size, const Offset(0.08, 0.02), 0.48,
          const Color(0xFF21B866), 0.95);
      _blob(canvas, size, const Offset(0.98, 0.06), 0.50,
          const Color(0xFF009C78), 0.92);
      _blob(canvas, size, const Offset(-0.04, 0.40), 0.50,
          const Color(0xFF079B45), 1.0);
      _blob(canvas, size, const Offset(0.64, 0.40), 0.40,
          const Color(0xFF087D48), 0.90);
      _blob(canvas, size, const Offset(0.88, 0.60), 0.40,
          const Color(0xFF006B50), 0.85);
      _blob(canvas, size, const Offset(0.42, 0.76), 0.34,
          const Color(0xFFB8F5CF), 0.42);
      _blob(canvas, size, const Offset(0.50, 0.80), 0.20,
          const Color(0xFFE8FFF0), 0.25);
      _blob(canvas, size, const Offset(0.00, 1.04), 0.46,
          const Color(0xFF087749), 0.94);
      _blob(canvas, size, const Offset(1.02, 1.02), 0.44,
          const Color(0xFF006957), 0.94);
      _blob(canvas, size, const Offset(0.08, 0.02), 0.30,
          const Color(0xFF78C936), 0.45);
    } else if (index == 0) {
      canvas.drawRect(rect, Paint()..color = const Color(0xFFD66A13));
      _blob(canvas, size, const Offset(0.20, -0.02), 0.55,
          const Color(0xFFF28C1B), 0.95);
      _blob(canvas, size, const Offset(0.92, 0.02), 0.48,
          const Color(0xFFE97810), 0.88);
      _blob(canvas, size, const Offset(0.06, 0.30), 0.42,
          const Color(0xFFE56D0C), 0.90);
      _blob(canvas, size, const Offset(0.46, 0.46), 0.40,
          const Color(0xFFB84D0C), 0.95);
      _blob(canvas, size, const Offset(0.52, 0.50), 0.30,
          const Color(0xFFAD420A), 0.80);
      _blob(canvas, size, const Offset(0.04, 0.58), 0.36,
          const Color(0xFFE87808), 0.75);
      _blob(canvas, size, const Offset(0.96, 0.46), 0.36,
          const Color(0xFFDB650D), 0.80);
      _blob(canvas, size, const Offset(0.42, 0.76), 0.34,
          const Color(0xFFFFC68A), 0.40);
      _blob(canvas, size, const Offset(0.50, 0.80), 0.20,
          const Color(0xFFFFF1DF), 0.23);
      _blob(canvas, size, const Offset(0.50, 1.02), 0.62,
          const Color(0xFFDF592D), 0.85);
      _blob(canvas, size, const Offset(0.16, 1.00), 0.40,
          const Color(0xFFD94C20), 0.80);
      _blob(canvas, size, const Offset(0.88, 0.98), 0.42,
          const Color(0xFFC94C18), 0.88);
    } else {
      canvas.drawRect(rect, Paint()..color = const Color(0xFF1679B5));
      _blob(canvas, size, const Offset(0.38, -0.04), 0.62,
          const Color(0xFF43A4D4), 0.78);
      _blob(canvas, size, const Offset(0.06, 0.04), 0.40,
          const Color(0xFF438FDB), 0.70);
      _blob(canvas, size, const Offset(-0.04, 0.34), 0.56,
          const Color(0xFF126BCB), 1.0);
      _blob(canvas, size, const Offset(0.14, 0.46), 0.40,
          const Color(0xFF1468BB), 0.82);
      _blob(canvas, size, const Offset(0.98, 0.08), 0.50,
          const Color(0xFF00A5BE), 0.92);
      _blob(canvas, size, const Offset(0.62, 0.42), 0.36,
          const Color(0xFF008C86), 0.78);
      _blob(canvas, size, const Offset(0.86, 0.46), 0.40,
          const Color(0xFF007F83), 0.95);
      _blob(canvas, size, const Offset(1.04, 0.52), 0.38,
          const Color(0xFF006C78), 0.98);
      _blob(canvas, size, const Offset(0.96, 0.64), 0.30,
          const Color(0xFF008487), 0.70);
      _blob(canvas, size, const Offset(0.42, 0.74), 0.34,
          const Color(0xFFF8FCFD), 0.48);
      _blob(canvas, size, const Offset(0.50, 0.78), 0.22,
          const Color(0xFFFFFFFF), 0.28);
      _blob(canvas, size, const Offset(0.00, 1.04), 0.46,
          const Color(0xFF125C9B), 0.94);
      _blob(canvas, size, const Offset(0.48, 1.06), 0.36,
          const Color(0xFF157EA3), 0.40);
      _blob(canvas, size, const Offset(1.02, 1.02), 0.44,
          const Color(0xFF006E78), 0.94);
    }
    canvas.restore();
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: [0, 0.38, 1],
          colors: [
            Color(0x38FFFFFF),
            Color(0x00FFFFFF),
            Color(0x14FFFFFF),
          ],
        ).createShader(rect),
    );
  }

  void _blob(Canvas canvas, Size size, Offset relCenter, double relRadius,
      Color color, double opacity) {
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
      oldDelegate.grove != grove || oldDelegate.index != index;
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
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(rect, Radius.circular(r)));
    canvas.drawRRect(
      outer,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..color = Colors.white.withValues(alpha: 0.24)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    canvas.restore();
    canvas.drawRRect(
      outer,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xF2FFFFFF),
            Color(0x61FFFFFF),
            Color(0xCCFFFFFF),
          ],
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
        round: true,
        child: SizedBox(
          width: size,
          height: size,
          child: Center(
            child: NowssbIcon(icon, size: size * 0.46, color: Colors.white),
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
            _Glass(
              grove: grove,
              radius: 18,
              round: true,
              child: const SizedBox(
                width: 36,
                height: 36,
                child: Center(
                  child:
                      NowssbIcon('check', size: 36 * 0.46, color: Colors.white),
                ),
              ),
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
                      child: const Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Next',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontWeight: FontWeight.w500,
                                fontSize: 15,
                                letterSpacing: 0,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          NowssbIcon(
                            'double_chevron_right',
                            size: 22,
                            color: Colors.white,
                          ),
                        ],
                      ),
                    ),
                    Positioned(
                      left: 3 + _drag,
                      child: Container(
                        width: knob,
                        height: knob,
                        padding: const EdgeInsets.all(5),
                        decoration: _roundGlassDecoration,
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
