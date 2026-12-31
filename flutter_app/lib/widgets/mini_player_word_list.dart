/// Home mini player: the image-backed liquid-glass word-list circle that sits
/// on the left of the mini player, and the blurred liquid-glass word list it
/// opens (Ribon, Dec 24).
library;

import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../data/models.dart';
import '../data/playback_session.dart';
import '../features/economy/reward_overlay.dart';
import 'word_poster_art.dart';

/// Rich blue light-ribbon picture that sits behind the glass circle, so the
/// glass has colour and detail to refract.
const kMiniPlayerGlassBackdrop = 'assets/images/player_home_aura.jpg';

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
    // Store word-card artwork for every word (never the Store bag image).
    return WordPosterArt(word: word);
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

/// Greater than 0 while the word list is open. The player dock sits above
/// the navigator, so it steps aside and the list can actually be seen.
final ValueNotifier<int> miniWordListOpen = ValueNotifier<int>(0);

/// Opens the blurred liquid-glass word list for the current mini player
/// session.
Future<void> showMiniPlayerWordList(BuildContext context) {
  final host = Navigator.maybeOf(context) != null
      ? context
      : RewardOverlay.navigatorKey.currentContext;
  if (host == null) return Future<void>.value();
  miniWordListOpen.value++;
  return showGeneralDialog<void>(
    context: host,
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
  ).whenComplete(() {
    final next = miniWordListOpen.value - 1;
    miniWordListOpen.value = next < 0 ? 0 : next;
  });
}

class MiniPlayerWordListOverlay extends StatelessWidget {
  const MiniPlayerWordListOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    return const Material(
      type: MaterialType.transparency,
      child: _WordListPanel(),
    );
  }
}

class _WordListPanel extends StatefulWidget {
  const _WordListPanel();

  @override
  State<_WordListPanel> createState() => _WordListPanelState();
}

class _WordListPanelState extends State<_WordListPanel> {
  final _search = TextEditingController();
  String _query = '';
  int _chip = 0;

  static const _art = [
    'assets/images/word_blob_orange.jpg',
    'assets/images/word_blob_peach.jpg',
    'assets/images/word_blob_teal.jpg',
    'assets/images/word_blob_amber.jpg',
  ];

  static const _chips = ['All words', 'A to M', 'N to Z'];

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _pick(int i) async {
    final session = PlaybackSession.instance;
    final same = i == session.index;
    if (mounted) Navigator.of(context).maybePop();
    if (!same) session.setIndex(i);
    await session.play();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: BackdropFilter(
        key: const ValueKey('mini-player-word-list-bg-blur'),
        filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
        child: const DecoratedBox(
          decoration: BoxDecoration(color: Color(0xFFF4F5F7)),
          child: _PanelBlur(),
        ),
      ),
    );
  }
}

class _PanelBlur extends StatelessWidget {
  const _PanelBlur();

  @override
  Widget build(BuildContext context) {
    final state = context.findAncestorStateOfType<_WordListPanelState>()!;
    final top = MediaQuery.viewPaddingOf(context).top;
    return BackdropFilter(
      key: const ValueKey('mini-player-word-list-panel-blur'),
      filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
      child: ListenableBuilder(
        listenable: PlaybackSession.instance,
        builder: (context, _) {
          final session = PlaybackSession.instance;
          final q = state._query.trim().toLowerCase();
          final hits = <int>[
            for (var i = 0; i < session.words.length; i++)
              if (_matches(session.words[i], q, state._chip)) i,
          ];
          return Column(
            key: const ValueKey('mini-player-word-list-panel'),
            children: [
              SizedBox(height: top + 8),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 6, 22, 0),
                child: Row(
                  children: [
                    _GlassCircle(
                      key: const ValueKey('mini-player-word-list-close'),
                      icon: Icons.close_rounded,
                      onTap: () => Navigator.of(context).maybePop(),
                    ),
                    const Spacer(),
                    const _GlassCircle(icon: Icons.more_horiz_rounded),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 28),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Words',
                    style: TextStyle(
                      color: Color(0xFF8E949C),
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(28, 6, 36, 0),
                child: _ChooseHeadline(),
              ),
              const SizedBox(height: 14),
              SizedBox(
                height: 38,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                  itemCount: _WordListPanelState._chips.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, i) {
                    final on = state._chip == i;
                    return GestureDetector(
                      onTap: () => state.setState(() => state._chip = i),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: on ? Colors.white : Colors.white.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.white.withValues(alpha: on ? 1 : 0.7)),
                        ),
                        child: Text(
                          _WordListPanelState._chips[i],
                          style: TextStyle(
                            color: const Color(0xFF3A4048),
                            fontSize: 13.5,
                            fontWeight: on ? FontWeight.w600 : FontWeight.w500,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 22),
                child: Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(24),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                          child: TextField(
                            key: const ValueKey('mini-player-word-search'),
                            controller: state._search,
                            onChanged: (v) => state.setState(() => state._query = v),
                            style: const TextStyle(fontSize: 15, color: Color(0xFF1C1F24)),
                            decoration: InputDecoration(
                              hintText: 'Search words',
                              hintStyle: const TextStyle(color: Color(0xFF8E949C)),
                              filled: true,
                              fillColor: Colors.white.withValues(alpha: 0.72),
                              prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF6A717A)),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(24),
                                borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.9)),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(24),
                                borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.9)),
                              ),
                              contentPadding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    _GlassGridButton(
                      onTap: () => state._search.selection = TextSelection.collapsed(offset: state._search.text.length),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ListView.separated(
                  key: const ValueKey('mini-player-word-list'),
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 24),
                  itemCount: hits.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 0),
                  itemBuilder: (context, n) {
                    final i = hits[n];
                    final word = session.words[i];
                    final current = i == session.index;
                    return _GlassWordCard(
                      key: ValueKey('mini-player-word-row-${word.key}'),
                      word: word,
                      art: _WordListPanelState._art[i % _WordListPanelState._art.length],
                      current: current,
                      tall: current || n == 0,
                      onListen: () => state._pick(i),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ChooseHeadline extends StatelessWidget {
  const _ChooseHeadline();

  @override
  Widget build(BuildContext context) {
    const base = TextStyle(
      color: Color(0xFF1C1F24),
      fontSize: 34,
      height: 1.05,
      fontWeight: FontWeight.w500,
      letterSpacing: -0.8,
    );
    return Text.rich(
      TextSpan(
        style: base,
        children: [
          const TextSpan(text: 'Which word '),
          TextSpan(
            text: 'will you',
            style: base.copyWith(
              fontStyle: FontStyle.italic,
              fontWeight: FontWeight.w400,
              color: const Color(0xFF5C6570),
            ),
          ),
          const TextSpan(text: '\nchoose today?'),
        ],
      ),
    );
  }
}

bool _matches(Word word, String q, int chip) {
  if (q.isNotEmpty &&
      !word.word.toLowerCase().contains(q) &&
      !word.deva.toLowerCase().contains(q)) {
    return false;
  }
  if (chip == 0 || word.word.isEmpty) return true;
  final letter = word.word[0].toUpperCase();
  if (chip == 1) return letter.compareTo('N') < 0;
  return letter.compareTo('N') >= 0;
}

class _GlassGridButton extends StatelessWidget {
  const _GlassGridButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: const ValueKey('mini-player-word-grid'),
      onTap: onTap,
      child: ClipOval(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            width: 52,
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.78),
              border: Border.all(color: Colors.white),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: const _GridMark(),
          ),
        ),
      ),
    );
  }
}

class _GridMark extends StatelessWidget {
  const _GridMark();

  @override
  Widget build(BuildContext context) {
    Widget dot() => Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            color: const Color(0xFF2A2E33),
            borderRadius: BorderRadius.circular(2),
          ),
        );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(mainAxisSize: MainAxisSize.min, children: [dot(), const SizedBox(width: 4), dot()]),
        const SizedBox(height: 4),
        Row(mainAxisSize: MainAxisSize.min, children: [dot(), const SizedBox(width: 4), dot()]),
      ],
    );
  }
}

class _GlassCircle extends StatelessWidget {
  const _GlassCircle({super.key, required this.icon, this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: ClipOval(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            width: 46,
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.55),
              border: Border.all(color: Colors.white.withValues(alpha: 0.85)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 12,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Icon(icon, size: 20, color: const Color(0xFF5C6570)),
          ),
        ),
      ),
    );
  }
}

class _GlassWordCard extends StatelessWidget {
  const _GlassWordCard({
    super.key,
    required this.word,
    required this.art,
    required this.current,
    required this.tall,
    required this.onListen,
  });

  final Word word;
  final String art;
  final bool current;
  final bool tall;
  final VoidCallback onListen;

  @override
  Widget build(BuildContext context) {
    final deva = word.deva.trim();
    final minutes = word.stages.isEmpty ? 6 : (word.stages.length * 2).clamp(4, 25);
    return GestureDetector(
      onTap: onListen,
      child: SizedBox(
        height: tall ? 430 : 300,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(art, fit: BoxFit.cover, alignment: const Alignment(0, -0.05)),
            Padding(
              padding: EdgeInsets.fromLTRB(36, tall ? 54 : 46, 36, tall ? 48 : 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    word.word,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      height: 1.02,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.4,
                      shadows: [Shadow(color: Color(0x66000000), blurRadius: 10)],
                    ),
                  ),
                  if (deva.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      deva,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.92),
                        fontSize: 13,
                        shadows: const [Shadow(color: Color(0x66000000), blurRadius: 8)],
                      ),
                    ),
                  ],
                  const Spacer(),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (tall || current)
                        GestureDetector(
                          onTap: onListen,
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(14, 9, 18, 9),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(28),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.12),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.play_arrow_rounded, size: 22, color: Color(0xFF1C1F24)),
                                SizedBox(width: 2),
                                Text(
                                  'Listen',
                                  style: TextStyle(
                                    color: Color(0xFF1C1F24),
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      const Spacer(),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8, right: 8),
                        child: Text(
                          '$minutes min',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.92),
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            shadows: const [Shadow(color: Color(0x66000000), blurRadius: 8)],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

