/// Tablet login art, modelled on the Hunter Gamers login wall:
/// several columns of rounded stills, each drifting slowly in
/// opposite directions, clipped to a slightly rotated field so
/// the screen is packed and there is no empty frame.
///
/// Phone login does not use this. The stills are existing NowssB
/// word photographs, campaign cards and meditation pictures —
/// nothing from outside the app, and no recordings.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

class LoginMosaic extends StatefulWidget {
  const LoginMosaic({super.key});

  @override
  State<LoginMosaic> createState() => _LoginMosaicState();
}

class _LoginMosaicState extends State<LoginMosaic>
    with TickerProviderStateMixin {
  static const _art = <String>[
    'assets/word_photos/ocean.webp',
    'assets/login/card-01.jpg',
    'assets/word_photos/moon.webp',
    'assets/login/card-05.jpg',
    'assets/word_photos/forest.webp',
    'assets/login/card-07.jpg',
    'assets/word_photos/mountain.webp',
    'assets/login/card-12.jpg',
    'assets/word_photos/stone.webp',
    'assets/login/card-02.jpg',
    'assets/word_photos/night.webp',
    'assets/meditation/meditation-cairn.webp',
    'assets/word_photos/dawn.webp',
    'assets/login/card-08.jpg',
    'assets/word_photos/river.webp',
    'assets/login/card-16.jpg',
    'assets/word_photos/storm.webp',
    'assets/meditation/meditation-candle.webp',
    'assets/word_photos/obsidian.webp',
    'assets/login/card-03.jpg',
    'assets/word_photos/light.webp',
    'assets/login/card-18.jpg',
    'assets/word_photos/shadow.webp',
    'assets/word_photos/soul.webp',
    'assets/login/card-09.jpg',
    'assets/word_photos/silence.webp',
    'assets/meditation/meditation-morning.webp',
    'assets/word_photos/tide.webp',
    'assets/login/card-14.jpg',
    'assets/word_photos/snow.webp',
    'assets/word_photos/spirit.webp',
    'assets/login/card-20.jpg',
    'assets/word_photos/onyx.webp',
    'assets/meditation/meditation-lotus.webp',
    'assets/word_photos/energy.webp',
    'assets/login/card-11.jpg',
    'assets/word_photos/reef.webp',
    'assets/word_photos/glacier.webp',
    'assets/login/card-06.jpg',
    'assets/word_photos/bloom.webp',
    'assets/meditation/meditation-stone-stack.webp',
    'assets/word_photos/cosmos.webp',
    'assets/login/card-17.jpg',
    'assets/word_photos/star.webp',
    'assets/word_photos/cliff.webp',
    'assets/login/card-04.jpg',
    'assets/word_photos/frost.webp',
    'assets/word_photos/tree.webp',
    'assets/login/card-19.jpg',
    'assets/word_photos/crown.webp',
    'assets/meditation/meditation-seated.webp',
    'assets/word_photos/wisdom.webp',
    'assets/login/card-13.jpg',
    'assets/word_photos/heart.webp',
    'assets/word_photos/sky.webp',
    'assets/login/card-10.jpg',
    'assets/word_photos/breath.webp',
    'assets/word_photos/earth.webp',
    'assets/login/card-15.jpg',
    'assets/word_photos/wind.webp',
  ];

  // Alternating durations, as on the Hunter Gamers wall (32–48s).
  static const _seconds = [38, 48, 32, 42, 36, 44];

  late final List<AnimationController> _drift;

  @override
  void initState() {
    super.initState();
    _drift = [
      for (var i = 0; i < _seconds.length; i++)
        AnimationController(
          vsync: this,
          duration: Duration(seconds: _seconds[i]),
        )..value = (i * 0.17) % 1.0,
    ];
    for (final c in _drift) {
      c.repeat();
    }
  }

  @override
  void dispose() {
    for (final c in _drift) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        final h = box.maxHeight;
        final cols = w >= 2000 ? 6 : (w >= 1100 ? 5 : 4);
        // Larger than the viewport so a slight rotation still fills it.
        final wallW = w * 1.48;
        final wallH = h * 1.62;
        const gap = 12.0;
        final colW = (wallW - gap * (cols + 1)) / cols;
        final tileH = colW * 4 / 3; // 3:4 poster
        final dpr = MediaQuery.devicePixelRatioOf(context);
        final cacheW = math.max(64, (colW * dpr).round());
        return ClipRect(
          child: ColoredBox(
            color: const Color(0xFF000000),
            child: OverflowBox(
              alignment: Alignment.center,
              minWidth: wallW,
              maxWidth: wallW,
              minHeight: wallH,
              maxHeight: wallH,
              child: Transform.rotate(
                angle: -12 * math.pi / 180,
                filterQuality: FilterQuality.low,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: gap),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var i = 0; i < cols; i++) ...[
                        if (i > 0) const SizedBox(width: gap),
                        Expanded(
                          child: _DriftColumn(
                            animation: _drift[i % _drift.length],
                            reverse: i.isOdd,
                            width: colW,
                            height: wallH,
                            tileHeight: tileH,
                            gap: gap,
                            cacheWidth: cacheW,
                            images: _columnArt(i, cols),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// Spread the stills so neighbouring columns do not share a row.
  List<String> _columnArt(int col, int cols) {
    final out = <String>[];
    for (var j = 0; j < 8; j++) {
      out.add(_art[(col + j * cols) % _art.length]);
    }
    return out;
  }
}

class _DriftColumn extends StatelessWidget {
  const _DriftColumn({
    required this.animation,
    required this.reverse,
    required this.width,
    required this.height,
    required this.tileHeight,
    required this.gap,
    required this.cacheWidth,
    required this.images,
  });

  final Animation<double> animation;
  final bool reverse;
  final double width;
  final double height;
  final double tileHeight;
  final double gap;
  final int cacheWidth;
  final List<String> images;

  @override
  Widget build(BuildContext context) {
    // One loop set must be at least as tall as the wall, or a gap appears.
    var set = List<String>.from(images);
    var setH = set.length * (tileHeight + gap);
    while (setH < height + tileHeight) {
      set.addAll(images);
      setH = set.length * (tileHeight + gap);
    }
    final tiles = <Widget>[
      for (final path in [...set, ...set])
        Padding(
          padding: EdgeInsets.only(bottom: gap),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.asset(
              path,
              width: width,
              height: tileHeight,
              fit: BoxFit.cover,
              alignment: Alignment.center,
              cacheWidth: cacheWidth,
              filterQuality: FilterQuality.medium,
              gaplessPlayback: true,
            ),
          ),
        ),
    ];
    return RepaintBoundary(
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment.topCenter,
          minHeight: 0,
          maxHeight: double.infinity,
          child: AnimatedBuilder(
            animation: animation,
            builder: (context, child) {
              final t = reverse ? 1 - animation.value : animation.value;
              return Transform.translate(
                offset: Offset(0, -t * setH),
                filterQuality: FilterQuality.low,
                child: child,
              );
            },
            child: SizedBox(
              width: width,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: tiles,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
