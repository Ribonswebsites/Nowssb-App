/// 3-card stacked / flipping deck for every NowssB Store word across both
/// Normal-home Store and Dark/Zen Plus Store, modeled on the Home screen's
/// 3-card stacked deck (`SLEEP / SOUND / BREATH`, `1/3`):
///   - Card 1 (`1/3` · `STORE · STAGE 1`): Our uncropped `NOWSSB STORE` image
///     rendered with `BoxFit.contain` inside a pure `#000000` black frame so the
///     brass handle, white frame, headphones, and `NowssB` lettering are 100%
///     visible and NEVER cropped.
///   - Card 2 (`2/3` · `VISUAL · STAGE 2`): The word's own meaning photograph
///     (e.g. Azerbaijani Manat currency for `Manat`, sunrise for `Ohayo`).
///   - Card 3 (`3/3` · `WORD · STAGE 3`): Pure white background (`#FFFFFF`)
///     with bold black uppercase word typography (`StoreWordTextCard`).
library;

import 'package:nowssb/widgets/nowssb_icon.dart';
import 'package:flutter/material.dart';

import '../data/app_haptics.dart';
import '../data/word_photos.dart';
import 'routine_deck.dart' show StoreWordTextCard;

/// Bundled `NOWSSB STORE NowssB` white-headphones-in-frame Store hero mark.
const kNowssbStoreHeroImage = 'assets/store/nowssb-store-mark.png';

/// Renders our `NOWSSB STORE` headphones image inside a pure `#000000` black
/// container with `BoxFit.contain` and generous padding so it is NEVER cropped.
class UncroppedStoreMarkBox extends StatelessWidget {
  const UncroppedStoreMarkBox({
    super.key,
    this.padding = const EdgeInsets.fromLTRB(12, 26, 12, 10),
    this.radius = 20,
  });

  final EdgeInsetsGeometry padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: ColoredBox(
        color: Colors.black,
        child: Padding(
          padding: padding,
          child: Center(
            child: Image.asset(
              kNowssbStoreHeroImage,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.medium,
            ),
          ),
        ),
      ),
    );
  }
}

/// Interactive 3-card stacked / flipping deck for any Store word.
/// Tap or swipe horizontally/vertically to cycle:
///   Card 1 (`1/3` STORE) -> Card 2 (`2/3` VISUAL) -> Card 3 (`3/3` WORD).
class StoreWordThreeCardStack extends StatefulWidget {
  const StoreWordThreeCardStack({
    super.key,
    required this.word,
    this.visualImage,
    this.meaning = false,
    this.subtitle,
    this.height = 264,
    this.radius = 20,
    this.compact = false,
    this.initialIndex = 0,
    this.gestureKey,
    this.card1Key,
    this.card2Key,
    this.card3Key,
    this.fontSize,
  });

  final String word;

  /// Optional explicit path/URL for Card 2 (word visual). Falls back to
  /// `wordPhotoFor(word)` and finally `kNowssbStoreHeroImage`.
  final String? visualImage;

  final bool meaning;
  final String? subtitle;
  final double height;
  final double radius;
  final bool compact;
  final int initialIndex;
  final Key? gestureKey;
  final Key? card1Key;
  final Key? card2Key;
  final Key? card3Key;
  final double? fontSize;

  @override
  State<StoreWordThreeCardStack> createState() =>
      _StoreWordThreeCardStackState();
}

class _StoreWordThreeCardStackState extends State<StoreWordThreeCardStack> {
  late int _index = widget.initialIndex.clamp(0, 2);
  double _dragDx = 0;
  double _dragDy = 0;

  static const _stageLabels = <String>[
    'STORE · STAGE 1',
    'VISUAL · STAGE 2',
    'WORD · STAGE 3',
  ];

  static const _compactLabels = <String>[
    'STORE',
    'VISUAL',
    'WORD',
  ];

  void _step(int delta) {
    AppHaptics.selection();
    setState(() {
      _index = (_index + delta) % 3;
      if (_index < 0) _index += 3;
    });
  }

  String _resolveVisual() {
    final explicit = widget.visualImage?.trim() ?? '';
    final photo = wordPhotoFor(widget.word)?.trim() ?? '';
    if (photo.isNotEmpty) return photo;
    if (explicit.isNotEmpty && explicit != kNowssbStoreHeroImage) {
      return explicit;
    }
    return kNowssbStoreHeroImage;
  }

  Widget _buildVisualFace(double radius, double topPad) {
    final src = _resolveVisual();
    if (src == kNowssbStoreHeroImage) {
      return UncroppedStoreMarkBox(
        radius: radius,
        padding: EdgeInsets.fromLTRB(
          widget.compact ? 8 : 12,
          topPad,
          widget.compact ? 8 : 12,
          widget.compact ? 8 : 10,
        ),
      );
    }
    final img = src.startsWith('http')
        ? Image.network(
            src,
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
            errorBuilder: (_, __, ___) => UncroppedStoreMarkBox(radius: radius),
          )
        : Image.asset(
            src,
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
            filterQuality: FilterQuality.medium,
            errorBuilder: (_, __, ___) => UncroppedStoreMarkBox(radius: radius),
          );
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: Colors.black),
          img,
          // Subtle top scrim so the stage kicker & 2/3 pill stay legible
          const Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: 44,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x99000000), Color(0x00000000)],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveFace(double faceHeight) {
    final r = widget.radius;
    final topPad = widget.compact ? 22.0 : 28.0;
    final isLightFace = _index == 2;
    final stageText =
        widget.compact ? _compactLabels[_index] : _stageLabels[_index];

    Widget content;
    Key faceKey;
    switch (_index) {
      case 0:
        faceKey = widget.card1Key ?? const ValueKey('three-stack-store');
        content = UncroppedStoreMarkBox(
          radius: r,
          padding: EdgeInsets.fromLTRB(
            widget.compact ? 8 : 14,
            topPad,
            widget.compact ? 8 : 14,
            widget.compact ? 8 : 12,
          ),
        );
      case 1:
        faceKey = widget.card2Key ?? const ValueKey('three-stack-visual');
        content = _buildVisualFace(r, topPad);
      default:
        faceKey = widget.card3Key ?? const ValueKey('three-stack-word');
        content = StoreWordTextCard(
          word: widget.word,
          subtitle: widget.subtitle ?? (widget.meaning ? 'Meaning' : null),
          height: faceHeight,
          radius: r,
          fontSize: widget.fontSize ?? (widget.compact ? 22 : 40),
          padding: EdgeInsets.fromLTRB(
            widget.compact ? 12 : 20,
            widget.compact ? 26 : 34,
            widget.compact ? 12 : 20,
            widget.compact ? 10 : 16,
          ),
        );
    }

    final badgeBg =
        isLightFace ? const Color(0x14000000) : const Color(0x99000000);
    final badgeFg = isLightFace ? const Color(0xFF111114) : Colors.white;
    final badgeBorder =
        isLightFace ? const Color(0x22000000) : const Color(0x28FFFFFF);

    return KeyedSubtree(
      key: faceKey,
      child: Container(
        height: faceHeight,
        width: double.infinity,
        decoration: BoxDecoration(
          color: isLightFace ? Colors.white : Colors.black,
          borderRadius: BorderRadius.circular(r),
          border: Border.all(
            color:
                isLightFace ? const Color(0x1F000000) : const Color(0x2EFFFFFF),
            width: 1,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x4D000000),
              blurRadius: 18,
              offset: Offset(0, 8),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            content,
            // Top-left stage label (like BREATH / SOUND / SLEEP)
            Positioned(
              left: widget.compact ? 8 : 12,
              top: widget.compact ? 6 : 10,
              child: IgnorePointer(
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: widget.compact ? 6 : 9,
                    vertical: widget.compact ? 2.5 : 4,
                  ),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: badgeBorder),
                  ),
                  child: Text(
                    stageText,
                    style: TextStyle(
                      color: badgeFg,
                      fontSize: widget.compact ? 8.5 : 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: widget.compact ? 0.7 : 1.0,
                    ),
                  ),
                ),
              ),
            ),
            // Top-right 1/3 · 2/3 · 3/3 + flip indicator pill
            Positioned(
              right: widget.compact ? 8 : 12,
              top: widget.compact ? 6 : 10,
              child: IgnorePointer(
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: widget.compact ? 6 : 9,
                    vertical: widget.compact ? 2.5 : 4,
                  ),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: badgeBorder),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${_index + 1}/3',
                        style: TextStyle(
                          color: badgeFg,
                          fontSize: widget.compact ? 9 : 10.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.4,
                        ),
                      ),
                      SizedBox(width: widget.compact ? 3 : 4),
                      IconlyIcon(
                        Icons.flip_rounded,
                        size: widget.compact ? 10 : 12,
                        color: badgeFg,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _peekCard({
    required int cardIdx,
    required double top,
    required double inset,
    required Color bg,
    required Color borderColor,
    required Color textColor,
    required double faceHeight,
  }) {
    final label =
        widget.compact ? _compactLabels[cardIdx] : _stageLabels[cardIdx];
    return Positioned(
      left: inset,
      right: inset,
      top: top,
      height: faceHeight,
      child: IgnorePointer(
        child: Container(
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(widget.radius - 2),
            border: Border.all(color: borderColor, width: 1),
          ),
          alignment: Alignment.topLeft,
          padding: widget.compact
              ? EdgeInsets.zero
              : const EdgeInsets.fromLTRB(14, 6, 10, 0),
          child: widget.compact
              ? null
              : Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                  ),
                ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final peekStep = widget.compact ? 10.0 : 22.0;
    final topOffset = peekStep * 2;
    final faceHeight = (widget.height - topOffset).clamp(96.0, 600.0);
    final backIdx = (_index + 2) % 3;
    final midIdx = (_index + 1) % 3;

    Color peekBg(int idx) => switch (idx) {
          0 => const Color(0xFF141418),
          1 => const Color(0xFF1D1E24),
          _ => const Color(0xFFE9E9EC),
        };
    Color peekFg(int idx) =>
        idx == 2 ? const Color(0xB8111114) : const Color(0xB8FFFFFF);
    Color peekBorder(int idx) =>
        idx == 2 ? const Color(0x22000000) : const Color(0x24FFFFFF);

    return Semantics(
      button: true,
      label:
          '${widget.word} — card ${_index + 1} of 3 (${_stageLabels[_index]}). Tap or swipe to flip.',
      child: GestureDetector(
        key: widget.gestureKey,
        behavior: HitTestBehavior.opaque,
        onTap: () => _step(1),
        onHorizontalDragStart: (_) => _dragDx = 0,
        onHorizontalDragUpdate: (d) => _dragDx += d.delta.dx,
        onHorizontalDragEnd: (d) {
          final vx = d.primaryVelocity ?? 0;
          if (_dragDx.abs() > 24 || vx.abs() > 180) {
            _step((_dragDx < 0 || vx < -180) ? 1 : -1);
          }
          _dragDx = 0;
        },
        onVerticalDragStart: (_) => _dragDy = 0,
        onVerticalDragUpdate: (d) => _dragDy += d.delta.dy,
        onVerticalDragEnd: (d) {
          final vy = d.primaryVelocity ?? 0;
          if (_dragDy.abs() > 28 || vy.abs() > 220) {
            _step((_dragDy < 0 || vy < -220) ? 1 : -1);
          }
          _dragDy = 0;
        },
        child: SizedBox(
          height: widget.height,
          width: double.infinity,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Back-most peeking card (2 steps ahead)
              _peekCard(
                cardIdx: backIdx,
                top: 0,
                inset: widget.compact ? 14 : 20,
                bg: peekBg(backIdx),
                borderColor: peekBorder(backIdx),
                textColor: peekFg(backIdx),
                faceHeight: faceHeight,
              ),
              // Middle peeking card (1 step ahead)
              _peekCard(
                cardIdx: midIdx,
                top: peekStep,
                inset: widget.compact ? 7 : 10,
                bg: peekBg(midIdx),
                borderColor: peekBorder(midIdx),
                textColor: peekFg(midIdx),
                faceHeight: faceHeight,
              ),
              // Active top card
              Positioned(
                left: 0,
                right: 0,
                top: topOffset,
                height: faceHeight,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 280),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: ScaleTransition(
                      scale: Tween<double>(begin: 0.96, end: 1.0).animate(anim),
                      child: child,
                    ),
                  ),
                  child: _buildActiveFace(faceHeight),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
