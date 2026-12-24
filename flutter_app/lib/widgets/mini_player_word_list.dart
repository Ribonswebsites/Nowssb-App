/// Home mini player: the image-backed liquid-glass word-list circle that sits
/// on the left of the mini player, and the blurred liquid-glass word list it
/// opens (Ribon, Dec 24).
library;

import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../data/models.dart';
import '../data/playback_session.dart';
import '../data/word_posters.dart';
import 'word_poster_art.dart';

/// Rich blue light-ribbon picture that sits behind the glass circle, so the
/// glass has colour and detail to refract.
const kMiniPlayerGlassBackdrop = 'assets/images/player_home_aura.jpg';

const _devaFallback = ['Noto Sans Devanagari'];

/// Diameter of the left circle.
const double kMiniPlayerGlassCircleSize = 60;

/// Gap between the circle and the (now shorter) mini player.
const double kMiniPlayerGlassCircleGap = 10;

class MiniPlayerWordListButton extends StatelessWidget {
  const MiniPlayerWordListButton({super.key, this.size = kMiniPlayerGlassCircleSize});

  final double size;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: PlaybackSession.instance,
      builder: (context, _) {
        final session = PlaybackSession.instance;
        final playingWord = session.word?.word;
        return Semantics(
          button: true,
          label: 'Word list',
          child: GestureDetector(
            key: const ValueKey('mini-player-word-list-button'),
            behavior: HitTestBehavior.opaque,
            onTap: () => showMiniPlayerWordList(context),
            child: SizedBox(
              width: size,
              height: size,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.28),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: ClipOval(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // 1. The picture behind the glass.
                      const Image(
                        image: AssetImage(kMiniPlayerGlassBackdrop),
                        fit: BoxFit.cover,
                        alignment: Alignment(0.1, -0.1),
                      ),
                      // The playing word's own poster, softly blended in so
                      // the circle follows what is playing.
                      if (playingWord != null)
                        Opacity(
                          opacity: 0.38,
                          child: _WordThumb(word: playingWord),
                        ),
                      // 2. The translucent liquid-glass circle on top.
                      Padding(
                        padding: const EdgeInsets.all(4),
                        child: ClipOval(
                          child: BackdropFilter(
                            key: const ValueKey('mini-player-glass-circle-blur'),
                            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                            child: CustomPaint(
                              foregroundPainter: const _GlassRimPainter(circle: true),
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      Colors.white.withValues(alpha: 0.34),
                                      Colors.white.withValues(alpha: 0.10),
                                      Colors.white.withValues(alpha: 0.20),
                                    ],
                                    stops: const [0, 0.55, 1],
                                  ),
                                ),
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    // Inner top highlight.
                                    DecoratedBox(
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        gradient: RadialGradient(
                                          center: const Alignment(-0.4, -0.7),
                                          radius: 0.9,
                                          colors: [
                                            Colors.white.withValues(alpha: 0.30),
                                            Colors.white.withValues(alpha: 0.0),
                                          ],
                                        ),
                                      ),
                                    ),
                                    // 3. The SVG inside the glass.
                                    Center(
                                      child: SvgPicture.asset(
                                        'assets/ui_svgs/music_list.svg',
                                        key: const ValueKey('mini-player-word-list-svg'),
                                        width: size * 0.42,
                                        height: size * 0.42,
                                        colorFilter: const ColorFilter.mode(
                                          Colors.white,
                                          BlendMode.srcIn,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      // Outer crisp rim on the picture edge.
                      IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.55),
                              width: 1,
                            ),
                          ),
                        ),
                      ),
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
}

class _WordThumb extends StatelessWidget {
  const _WordThumb({required this.word});
  final String word;

  @override
  Widget build(BuildContext context) {
    final art = wordPosterPath(word);
    if (isLivePoster(art)) return WordPosterArt(word: livePosterWord(art));
    if (art.startsWith('http')) {
      return Image.network(art, fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => const SizedBox.shrink());
    }
    return Image.asset(art, fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const SizedBox.shrink());
  }
}

/// Specular glass rim: bright at the top-left and bottom-right corners,
/// fading along the edges.
class _GlassRimPainter extends CustomPainter {
  const _GlassRimPainter({required this.circle, this.radius = 0});
  final bool circle;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withValues(alpha: 0.95),
          Colors.white.withValues(alpha: 0.25),
          Colors.white.withValues(alpha: 0.12),
          Colors.white.withValues(alpha: 0.70),
        ],
        stops: const [0, 0.35, 0.65, 1],
      ).createShader(rect);
    if (circle) {
      canvas.drawCircle(rect.center, size.shortestSide / 2 - 0.6, paint);
    } else {
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect.deflate(0.6), Radius.circular(radius)),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GlassRimPainter old) =>
      old.circle != circle || old.radius != radius;
}

/// Opens the blurred liquid-glass word list for the current mini player
/// session.
Future<void> showMiniPlayerWordList(BuildContext context) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close word list',
    barrierColor: Colors.transparent,
    transitionDuration: const Duration(milliseconds: 260),
    pageBuilder: (context, _, __) => const MiniPlayerWordListOverlay(),
    transitionBuilder: (context, anim, _, child) {
      final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.94, end: 1).animate(curved),
          alignment: Alignment.bottomLeft,
          child: child,
        ),
      );
    },
  );
}

class MiniPlayerWordListOverlay extends StatelessWidget {
  const MiniPlayerWordListOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    return Material(
      type: MaterialType.transparency,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // The whole background behind the list blurs.
          GestureDetector(
            key: const ValueKey('mini-player-word-list-scrim'),
            behavior: HitTestBehavior.opaque,
            onTap: () => Navigator.of(context).maybePop(),
            child: BackdropFilter(
              key: const ValueKey('mini-player-word-list-bg-blur'),
              filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: ColoredBox(color: Colors.black.withValues(alpha: 0.18)),
            ),
          ),
          Positioned(
            left: 20,
            right: 20,
            bottom: 88 + bottomInset,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: 440,
                  maxHeight: MediaQuery.sizeOf(context).height * 0.62,
                ),
                child: const _WordListPanel(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WordListPanel extends StatelessWidget {
  const _WordListPanel();

  static const _radius = 30.0;

  Future<void> _pick(BuildContext context, int i) async {
    final session = PlaybackSession.instance;
    final same = i == session.index;
    Navigator.of(context).maybePop();
    if (!same) session.setIndex(i);
    await session.play();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(_radius),
      child: BackdropFilter(
        key: const ValueKey('mini-player-word-list-panel-blur'),
        filter: ImageFilter.blur(sigmaX: 26, sigmaY: 26),
        child: CustomPaint(
          foregroundPainter: const _GlassRimPainter(circle: false, radius: _radius),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(_radius),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withValues(alpha: 0.20),
                  const Color(0xFF141A2E).withValues(alpha: 0.34),
                  const Color(0xFF0A0D18).withValues(alpha: 0.42),
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.30),
                  blurRadius: 30,
                  offset: const Offset(0, 14),
                ),
              ],
            ),
            child: ListenableBuilder(
              listenable: PlaybackSession.instance,
              builder: (context, _) {
                final session = PlaybackSession.instance;
                final words = session.words;
                final title = session.title.trim().isEmpty ? 'Words' : session.title.trim();
                return Column(
                  key: const ValueKey('mini-player-word-list-panel'),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 12, 10),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  words.length == 1 ? '1 word' : '${words.length} words',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.66),
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Semantics(
                            button: true,
                            label: 'Close',
                            child: GestureDetector(
                              key: const ValueKey('mini-player-word-list-close'),
                              behavior: HitTestBehavior.opaque,
                              onTap: () => Navigator.of(context).maybePop(),
                              child: ClipOval(
                                child: BackdropFilter(
                                  filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                                  child: Container(
                                    width: 36,
                                    height: 36,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Colors.white.withValues(alpha: 0.16),
                                      border: Border.all(
                                        color: Colors.white.withValues(alpha: 0.45),
                                      ),
                                    ),
                                    child: SvgPicture.asset(
                                      'assets/ui_svgs/close.svg',
                                      width: 16,
                                      height: 16,
                                      colorFilter: const ColorFilter.mode(
                                        Colors.white,
                                        BlendMode.srcIn,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(height: 1, color: Colors.white.withValues(alpha: 0.12)),
                    Flexible(
                      child: ListView.separated(
                        key: const ValueKey('mini-player-word-list'),
                        shrinkWrap: true,
                        padding: const EdgeInsets.fromLTRB(10, 8, 10, 12),
                        itemCount: words.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 2),
                        itemBuilder: (context, i) => _WordRow(
                          word: words[i],
                          index: i,
                          current: i == session.index,
                          playing: session.playing,
                          onTap: () => _pick(context, i),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _WordRow extends StatelessWidget {
  const _WordRow({
    required this.word,
    required this.index,
    required this.current,
    required this.playing,
    required this.onTap,
  });

  final Word word;
  final int index;
  final bool current;
  final bool playing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final sub = word.deva.trim().isNotEmpty
        ? word.deva.trim()
        : (word.translit.trim().isNotEmpty ? word.translit.trim() : word.origin.trim());
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: ValueKey('mini-player-word-row-${word.key}'),
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            color: current ? Colors.white.withValues(alpha: 0.16) : Colors.transparent,
            border: Border.all(
              color: current ? Colors.white.withValues(alpha: 0.30) : Colors.transparent,
            ),
          ),
          child: Row(
            children: [
              ClipOval(
                child: SizedBox(
                  width: 42,
                  height: 42,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      const Image(
                        image: AssetImage(kMiniPlayerGlassBackdrop),
                        fit: BoxFit.cover,
                      ),
                      Opacity(opacity: 0.45, child: _WordThumb(word: word.word)),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      word.word,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: current ? FontWeight.w700 : FontWeight.w500,
                        letterSpacing: 0.2,
                      ),
                    ),
                    if (sub.isNotEmpty) ...[
                      const SizedBox(height: 1),
                      Text(
                        sub,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.68),
                          fontSize: 12.5,
                          fontFamilyFallback: _devaFallback,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (current)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SvgPicture.asset(
                      playing ? 'assets/ui_svgs/equalizer.svg' : 'assets/ui_svgs/pause_bold.svg',
                      width: 18,
                      height: 18,
                      colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      playing ? 'Playing' : 'Paused',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                )
              else
                SvgPicture.asset(
                  'assets/ui_svgs/play_circle.svg',
                  width: 22,
                  height: 22,
                  colorFilter: ColorFilter.mode(
                    Colors.white.withValues(alpha: 0.75),
                    BlendMode.srcIn,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
