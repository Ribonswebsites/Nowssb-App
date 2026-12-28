/// Explore — built dot-to-dot from the Instagram post DK96urzN6kx
/// ("Vibe.Core" glass concept feed): a frosted glass page with the profile
/// pill and black orb on top, the sparkle + "Personalized" eyebrow, the big
/// light title with CREATE / EXPLORE pills, a 3D cover-flow of tall rounded
/// concept cards that keeps turning, the three glass action circles on the
/// left, the "01 —— 10" counter, BROWSE and the sliders button.
///
/// EXPLORE (or BROWSE, or a card tap) opens the post's FEED view: the same
/// header with CREATE / FEED, a vertical glass rail of the three actions on
/// the left, one large rounded card with index ticks, the handle and the
/// NowssB mark, and the caption underneath with the sliders button.
///
/// No bottom navigation bar on this page (Ribon, Dec 28).
/// Every card is a real NowssB word; tapping through opens its word page.
library;

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../data/app_haptics.dart';
import '../data/cart_bag.dart';
import '../data/compliance_text.dart';
import '../data/content.dart';
import '../data/models.dart';
import '../data/profile_photo.dart';
import '../data/settings.dart';
import '../data/trending_words.dart';
import '../features/account/profile_avatar_page.dart';
import '../widgets/liquid_glass_store_word_box.dart' show kStoreBoxBackgrounds;
import '../widgets/word_poster_art.dart' show storeMoodIndexFor;
import 'store/request_words.dart';
import 'store/store_actions.dart' show wordBagItem;
import 'word_detail.dart';

const _ink = Color(0xFF3B3B3D);
const _inkSoft = Color(0xFF6E6E70);
const _font = 'Inter';

/// Opens the Explore page above everything (so no tab bar shows).
Future<void> openExploreConcepts(BuildContext context) {
  return Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(builder: (_) => const ExploreConceptsPage()),
  );
}

enum _Mode { explore, feed }

class ExploreConceptsPage extends StatefulWidget {
  const ExploreConceptsPage({super.key, this.autoTurn = true});

  /// The cover-flow keeps turning by itself (off in golden tests).
  final bool autoTurn;

  @override
  State<ExploreConceptsPage> createState() => _ExploreConceptsPageState();
}

class _ExploreConceptsPageState extends State<ExploreConceptsPage>
    with SingleTickerProviderStateMixin {
  _Mode _mode = _Mode.explore;
  double _pos = 0; // continuous cover-flow position
  int _feedIndex = 0;
  String _query = '';
  String _origin = '';
  late final AnimationController _turn;
  Timer? _hold;
  bool _dragging = false;
  double _lastTurn = 0;

  @override
  void initState() {
    super.initState();
    ContentStore.instance.addListener(_onData);
    _turn = AnimationController(vsync: this, duration: const Duration(seconds: 60))
      ..addListener(_tick);
    if (widget.autoTurn) _turn.repeat();
  }

  void _onData() {
    if (mounted) setState(() {});
  }

  void _tick() {
    final v = _turn.value * 60; // seconds
    var dt = v - _lastTurn;
    if (dt < 0) dt += 60;
    _lastTurn = v;
    if (_mode != _Mode.explore || _dragging || _words.isEmpty) return;
    // One card every ~3.2 s, continuously, like the reel.
    setState(() => _pos += dt / 3.2);
  }

  @override
  void dispose() {
    _hold?.cancel();
    _turn.dispose();
    ContentStore.instance.removeListener(_onData);
    super.dispose();
  }

  List<Word> get _all {
    final lib = ContentStore.instance.library;
    final t = trendingWords(lib);
    return t.isNotEmpty ? t : lib;
  }

  List<Word> get _words {
    final q = _query.trim().toLowerCase();
    return _all.where((w) {
      if (_origin.isNotEmpty && w.origin.trim() != _origin) return false;
      if (q.isEmpty) return true;
      final hay = '${w.word} ${w.deva} ${w.translit} ${w.origin} ${w.meaning} ${w.categories.join(' ')}'
          .toLowerCase();
      return hay.contains(q);
    }).toList();
  }

  List<String> get _origins {
    final s = <String>{};
    for (final w in _all) {
      final o = w.origin.trim();
      if (o.isNotEmpty) s.add(o);
    }
    return s.toList()..sort();
  }

  int _wrap(int i, int n) => n == 0 ? 0 : ((i % n) + n) % n;

  int get _current => _wrap(_pos.round(), _words.length);

  void _pauseTurnBriefly() {
    _hold?.cancel();
    _dragging = true;
    _hold = Timer(const Duration(milliseconds: 2500), () {
      if (mounted) _dragging = false;
    });
  }

  void _openWord(Word w) {
    AppHaptics.light();
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => WordDetail(word: w)),
    );
  }

  void _toFeed([int? index]) {
    AppHaptics.selection();
    setState(() {
      _feedIndex = index ?? _current;
      _mode = _Mode.feed;
    });
  }

  void _toExplore() {
    AppHaptics.selection();
    setState(() {
      _pos = _feedIndex.toDouble();
      _mode = _Mode.explore;
    });
  }

  Future<void> _toggleWish(Word w) async {
    AppHaptics.light();
    final id = 'word:${w.word.toLowerCase()}';
    if (CartBag.instance.inWish(id)) {
      await CartBag.instance.removeWishlist(id);
    } else {
      await CartBag.instance.addWishlist(
        wordBagItem(name: w.word, root: w.deva, img: w.img, price: w.price),
      );
    }
    if (mounted) setState(() {});
  }

  Future<void> _share(Word w) async {
    AppHaptics.light();
    final meaning = claimFree(w.meaning).trim();
    final text = meaning.isEmpty
        ? '${w.word} — on NowssB'
        : '${w.word}: $meaning — on NowssB';
    try {
      await SharePlus.instance.share(ShareParams(text: text, subject: 'NowssB'));
    } catch (_) {}
  }

  void _openFilters() {
    AppHaptics.light();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0x33000000),
      builder: (ctx) => _FilterSheet(
        origins: _origins,
        query: _query,
        origin: _origin,
        onApply: (q, o) {
          setState(() {
            _query = q;
            _origin = o;
            _pos = 0;
            _feedIndex = 0;
          });
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final words = _words;
    final pad = MediaQuery.paddingOf(context);
    return Scaffold(
      backgroundColor: const Color(0xFF6E6C66),
      // No bottom navigation bar on Explore (Ribon, Dec 28).
      body: Stack(
        fit: StackFit.expand,
        children: [
          const _GlassBackdrop(),
          SafeArea(
            bottom: false,
            child: LayoutBuilder(
              builder: (context, c) {
                final w = c.maxWidth;
                final h = c.maxHeight;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(height: math.max(10.0, h * 0.018)),
                    _Header(
                      onAvatar: () => openProfileAvatarPage(context),
                      onOrb: () => Navigator.of(context).maybePop(),
                    ),
                    SizedBox(height: h * 0.022),
                    _Eyebrow(onBack: () {
                      if (_mode == _Mode.feed) {
                        _toExplore();
                      } else {
                        Navigator.of(context).maybePop();
                      }
                    }),
                    const SizedBox(height: 4),
                    _TitleRow(
                      mode: _mode,
                      onCreate: () => openRequestWords(context),
                      onExplore: _toExplore,
                      onFeed: () => _toFeed(),
                    ),
                    Expanded(
                      child: words.isEmpty
                          ? _Empty(onClear: () {
                              setState(() {
                                _query = '';
                                _origin = '';
                              });
                            })
                          : AnimatedSwitcher(
                              duration: const Duration(milliseconds: 420),
                              child: _mode == _Mode.explore
                                  ? _exploreBody(words, w, h)
                                  : _feedBody(words, w, h),
                            ),
                    ),
                    SizedBox(height: pad.bottom > 0 ? pad.bottom * 0.4 : 0),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _exploreBody(List<Word> words, double w, double h) {
    final n = words.length;
    final cur = _current;
    // Slide 1: a tall centre card ~45% of the screen wide, ~1.95x as tall,
    // with the turned neighbours running off both screen edges.
    final cardW = math.min(w * 0.47, 210.0);
    final cardH = math.min(cardW * 2.20, h * 0.60);
    return Column(
      key: const ValueKey('explore-mode'),
      children: [
        SizedBox(height: h * 0.012),
        SizedBox(
          height: cardH + 78,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: GestureDetector(
                  key: const ValueKey('explore-coverflow'),
                  behavior: HitTestBehavior.opaque,
                  onHorizontalDragStart: (_) => _dragging = true,
                  onHorizontalDragUpdate: (d) {
                    setState(() => _pos -= d.delta.dx / (cardW * 0.9));
                  },
                  onHorizontalDragEnd: (d) {
                    final v = d.primaryVelocity ?? 0;
                    setState(() => _pos = (_pos - v / 3000).roundToDouble());
                    _pauseTurnBriefly();
                  },
                  child: _CoverFlow(
                    words: words,
                    pos: _pos,
                    cardW: cardW,
                    cardH: cardH,
                    onTap: (i) {
                      if (i == cur) {
                        _toFeed(i);
                      } else {
                        setState(() => _pos = _pos + _shortest(i - _pos, n));
                        _pauseTurnBriefly();
                      }
                    },
                  ),
                ),
              ),
              // Three frosted action circles overlapping the bottom-left
              // edge of the cover flow, like slide 1.
              Positioned(
                left: w * 0.025,
                bottom: 0,
                child: _ActionStack(
                  vertical: true,
                  word: words[cur],
                  onRadar: () => _openWord(words[cur]),
                  onHeart: () => _toggleWish(words[cur]),
                  onShare: () => _share(words[cur]),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: h * 0.012),
        _Counter(index: cur, total: n),
        SizedBox(height: h * 0.012),
        SizedBox(
          height: 54,
          width: double.infinity,
          child: Stack(
            alignment: Alignment.center,
            children: [
              GestureDetector(
                key: const ValueKey('explore-browse'),
                behavior: HitTestBehavior.opaque,
                onTap: () => _toFeed(),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                  child: Text(
                    'BROWSE',
                    style: TextStyle(
                      fontFamily: _font,
                      fontSize: 18,
                      fontWeight: FontWeight.w300,
                      letterSpacing: 0.8,
                      color: Color(0xFFF6F6F6),
                    ),
                  ),
                ),
              ),
              Positioned(
                right: w * 0.10,
                child: _SlidersButton(onTap: _openFilters),
              ),
            ],
          ),
        ),
        const Spacer(),
        SizedBox(height: h * 0.02),
      ],
    );
  }

  double _shortest(double d, int n) {
    if (n == 0) return d;
    var x = d % n;
    if (x > n / 2) x -= n;
    if (x < -n / 2) x += n;
    return x;
  }

  Widget _feedBody(List<Word> words, double w, double h) {
    final n = words.length;
    final i = _wrap(_feedIndex, n);
    final word = words[i];
    final meaning = claimFree(word.meaning).trim();
    final origin = word.origin.trim();
    return LayoutBuilder(
      key: const ValueKey('feed-mode'),
      builder: (context, box) {
        final avail = box.maxHeight;
        // Slides 2 & 3: one big card right beside the left glass rail,
        // starting just under "Trending Words", caption directly below.
        const captionH = 74.0;
        final railW = w * 0.17;
        var cardW = w - railW - w * 0.06;
        final maxH = avail - captionH - h * 0.03;
        var cardH = math.min(cardW * 1.75, maxH);
        if (cardH > maxH) {
          cardH = maxH;
          cardW = math.min(cardW, cardH / 1.05);
        }
        return Column(
          children: [
            SizedBox(height: h * 0.014),
            SizedBox(
              height: cardH,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: railW - w * 0.01,
                    top: 0,
                    width: cardW,
                    height: cardH,
                    child: GestureDetector(
                      key: const ValueKey('feed-card'),
                      onTap: () => _openWord(word),
                      onHorizontalDragEnd: (d) {
                        final v = d.primaryVelocity ?? 0;
                        if (v < -150) {
                          setState(() => _feedIndex = i + 1);
                        } else if (v > 150) {
                          setState(() => _feedIndex = i - 1);
                        }
                      },
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 350),
                        child: _FeedCard(
                          key: ValueKey('feed-${word.key}'),
                          word: word,
                          index: i,
                          total: n,
                          width: cardW,
                          height: cardH,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: w * 0.012,
                    top: cardH * 0.30,
                    child: _ActionStack(
                      vertical: true,
                      railed: true,
                      word: word,
                      onRadar: () => _openWord(word),
                      onHeart: () => _toggleWish(word),
                      onShare: () => _share(word),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: h * 0.022),
            Padding(
              padding: EdgeInsets.only(left: railW + w * 0.01, right: w * 0.07),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          origin.isEmpty ? 'NowssB word' : '${origin} origin',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: _font,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w400,
                            color: Color(0xDDF2F2F2),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          meaning.isEmpty ? word.word : meaning,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: _font,
                            fontSize: 17,
                            fontWeight: FontWeight.w400,
                            color: Color(0xFFF8F8F8),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  _SlidersButton(onTap: _openFilters),
                ],
              ),
            ),
            const Spacer(),
          ],
        );
      },
    );
  }
}

// ───────────────────────── backdrop ─────────────────────────

/// Full-bleed rocky diorama from the DK96urzN6kx slides, seen through a
/// translucent smoky frosted liquid-glass layer with a specular edge.
class _GlassBackdrop extends StatelessWidget {
  const _GlassBackdrop();

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          'assets/explore/dk96_backdrop.jpg',
          fit: BoxFit.cover,
          alignment: Alignment.center,
        ),
        BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0x735C5A56), Color(0x66484644), Color(0x73383634)],
              ),
            ),
          ),
        ),
        // Soft top sheen of the glass.
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.center,
              colors: [Color(0x33FFFFFF), Color(0x00FFFFFF)],
            ),
          ),
        ),
        // Specular edge highlight around the glass pane.
        IgnorePointer(
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(40),
                border: Border.all(color: const Color(0x66FFFFFF), width: 1.1),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ───────────────────────── header ─────────────────────────

class _Header extends StatelessWidget {
  const _Header({required this.onAvatar, required this.onOrb});
  final VoidCallback onAvatar;
  final VoidCallback onOrb;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 26),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: onAvatar,
              behavior: HitTestBehavior.opaque,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(40),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 62),
                    padding: const EdgeInsets.fromLTRB(6, 6, 16, 6),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(40),
                      gradient: const LinearGradient(
                        colors: [Color(0x66FFFFFF), Color(0x33FFFFFF)],
                      ),
                      border: Border.all(color: const Color(0x80FFFFFF)),
                    ),
                    child: Row(
                      children: [
                        const _Avatar(),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ValueListenableBuilder<String>(
                            valueListenable: nowssbDisplayName,
                            builder: (context, name, _) {
                              final n = name.trim();
                              return Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    n.isEmpty ? 'Hello' : 'Hello $n',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontFamily: _font,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w400,
                                      color: Color(0xFFF8F8F8),
                                    ),
                                  ),
                                  const FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      'Your daily words, picked for you',
                                      maxLines: 1,
                                      style: TextStyle(
                                        fontFamily: _font,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w300,
                                        color: Color(0xDDF4F4F4),
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          GestureDetector(
            key: const ValueKey('explore-orb-close'),
            onTap: onOrb,
            child: Container(
              width: 62,
              height: 62,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const RadialGradient(
                  center: Alignment(-0.3, -0.4),
                  colors: [Color(0xFF2A2A2C), Color(0xFF050505)],
                ),
                border: Border.all(color: const Color(0xFF8C8C8E), width: 1),
                boxShadow: const [
                  BoxShadow(color: Color(0x40000000), blurRadius: 14, offset: Offset(0, 6)),
                ],
              ),
              child: CustomPaint(painter: _OrbLines()),
            ),
          ),
        ],
      ),
    );
  }
}

class _OrbLines extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = const Color(0x99D8D8DC);
    final c = size.center(Offset.zero);
    for (var i = 0; i < 7; i++) {
      final off = (i - 3) * size.width * 0.07;
      final path = Path();
      path.moveTo(c.dx + off - 6, size.height * 0.12);
      path.cubicTo(
        c.dx + off + 14, size.height * 0.35,
        c.dx + off - 16, size.height * 0.65,
        c.dx + off + 6, size.height * 0.88,
      );
      canvas.drawPath(path, p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _Avatar extends StatelessWidget {
  const _Avatar();

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ProfilePhoto.instance,
      builder: (context, _) {
        final path = ProfilePhoto.instance.filePath;
        final Widget img = (path != null && path.startsWith('assets/'))
            ? Image.asset(path, fit: BoxFit.cover)
            : Image.asset('assets/avatars/figurine_silver.webp', fit: BoxFit.cover);
        return Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFFE9E4DE),
            border: Border.all(color: const Color(0xCCFFFFFF), width: 1.5),
          ),
          clipBehavior: Clip.antiAlias,
          child: img,
        );
      },
    );
  }
}

class _Eyebrow extends StatelessWidget {
  const _Eyebrow({required this.onBack});
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 30),
      child: Row(
        children: [
          GestureDetector(
            key: const ValueKey('explore-back'),
            behavior: HitTestBehavior.opaque,
            onTap: onBack,
            child: const Padding(
              padding: EdgeInsets.only(right: 8, top: 4, bottom: 4),
              child: Icon(Icons.auto_awesome, size: 15, color: Color(0xFFF4F4F4)),
            ),
          ),
          const Flexible(
            child: Text(
              'Personalized Word Feed',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: _font,
                fontSize: 11.5,
                fontWeight: FontWeight.w400,
                color: Color(0xFFF4F4F4),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TitleRow extends StatelessWidget {
  const _TitleRow({
    required this.mode,
    required this.onCreate,
    required this.onExplore,
    required this.onFeed,
  });
  final _Mode mode;
  final VoidCallback onCreate;
  final VoidCallback onExplore;
  final VoidCallback onFeed;

  @override
  Widget build(BuildContext context) {
    final explore = mode == _Mode.explore;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 30),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  'Trending Words',
                  maxLines: 1,
                  style: TextStyle(
                    fontFamily: _font,
                    fontSize: 25,
                    fontWeight: FontWeight.w300,
                    color: Color(0xFFF6F6F6),
                    letterSpacing: -0.3,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          _Pill(
            key: const ValueKey('explore-pill-create'),
            label: 'CREATE',
            filled: false,
            onTap: onCreate,
          ),
          const SizedBox(width: 6),
          _Pill(
            key: ValueKey(explore ? 'explore-pill-explore' : 'explore-pill-feed'),
            label: explore ? 'EXPLORE' : 'FEED',
            filled: true,
            onTap: explore ? onFeed : onExplore,
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({super.key, required this.label, required this.filled, required this.onTap});
  final String label;
  final bool filled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: filled ? const Color(0xCCF1F1F1) : const Color(0x14FFFFFF),
          border: Border.all(
            color: filled ? const Color(0xEEFFFFFF) : const Color(0x99FFFFFF),
            width: 0.9,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: _font,
            fontSize: 10.5,
            fontWeight: FontWeight.w400,
            letterSpacing: 0.4,
            color: filled ? const Color(0xFF4A4A4C) : const Color(0xFFF8F8F8),
          ),
        ),
      ),
    );
  }
}

// ───────────────────────── cover flow ─────────────────────────

String exploreCardImage(Word w, int slot) {
  // Stable atmospheric photograph per word, nudged by slot so neighbours
  // never show the same picture.
  final base = storeMoodIndexFor(w.word);
  return kStoreBoxBackgrounds[(base + slot) % kStoreBoxBackgrounds.length];
}

class _CoverFlow extends StatelessWidget {
  const _CoverFlow({
    required this.words,
    required this.pos,
    required this.cardW,
    required this.cardH,
    required this.onTap,
  });
  final List<Word> words;
  final double pos;
  final double cardW;
  final double cardH;
  final void Function(int index) onTap;

  @override
  Widget build(BuildContext context) {
    final n = words.length;
    final items = <(double, int)>[];
    for (var i = 0; i < n; i++) {
      var d = (i - pos) % n;
      if (d > n / 2) d -= n;
      if (d < -n / 2) d += n;
      if (d.abs() <= 3.2) items.add((d, i));
    }
    items.sort((a, b) => b.$1.abs().compareTo(a.$1.abs()));
    return LayoutBuilder(builder: (context, c) {
      final cx = c.maxWidth / 2;
      final cy = cardH / 2 + 2;
      return Stack(
        clipBehavior: Clip.none,
        children: [
          for (final (d, i) in items) _flowCard(d, i, cx, cy),
        ],
      );
    });
  }

  Widget _flowCard(double d, int i, double cx, double cy) {
    final a = d.abs();
    // Cards sit on a turning ring (cover flow): each step around the ring
    // turns the card further away and moves it sideways, like the reel.
    // Edge-to-edge sweep: the centre card faces front, the neighbours turn
    // away on the ring and run off the left and right screen edges.
    final dc = d.clamp(-2.6, 2.6);
    final x = dc.sign * cardW * (0.58 * math.min(a, 1.0) + 0.48 * math.max(0.0, a - 1.0));
    final rot = dc.sign * (0.42 * math.min(a, 1.0) + 0.22 * math.max(0.0, a - 1.0));
    final scale = 1.0 - 0.08 * math.min(a, 2.0);
    final m = Matrix4.identity()
      ..setEntry(3, 2, 0.0014)
      ..rotateY(rot);
    final w = words[i];
    return Positioned(
      left: cx + x - cardW / 2,
      top: cy - cardH / 2,
      width: cardW,
      height: cardH,
      child: Transform(
        alignment: Alignment.center,
        transform: m,
        child: Transform.scale(
          scale: scale,
          child: GestureDetector(
            key: ValueKey('explore-card-${w.key}'),
            onTap: () => onTap(i),
            child: _ConceptCard(
              word: w,
              slot: i,
              shade: math.min(a, 2) * 0.12,
              labelInset: d < -0.35 ? 44 : 12,
            ),
          ),
        ),
      ),
    );
  }
}

class _ConceptCard extends StatelessWidget {
  const _ConceptCard({required this.word, required this.slot, this.shade = 0, this.labelInset = 12});
  final Word word;
  final int slot;
  final double shade;
  final double labelInset;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(color: Color(0x40000000), blurRadius: 22, offset: Offset(0, 12)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(exploreCardImage(word, slot), fit: BoxFit.cover),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x00000000), Color(0x00000000), Color(0xB3000000)],
                  stops: [0, 0.55, 1],
                ),
              ),
            ),
            if (shade > 0) ColoredBox(color: Colors.black.withValues(alpha: shade)),
            Positioned(
              left: labelInset,
              right: 12,
              bottom: 14,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (word.deva.trim().isNotEmpty)
                    Text(
                      word.deva,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontFamilyFallback: ['Noto Sans Devanagari', 'NotoSansDevanagari'],
                        color: Color(0xDDFFFFFF),
                      ),
                    ),
                  Text(
                    word.word,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: _font,
                      fontSize: 16,
                      fontWeight: FontWeight.w400,
                      letterSpacing: 1.2,
                      color: Colors.white,
                    ),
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

// ───────────────────────── actions ─────────────────────────

class _ActionStack extends StatelessWidget {
  const _ActionStack({
    required this.vertical,
    required this.word,
    required this.onRadar,
    required this.onHeart,
    required this.onShare,
    this.railed = false,
  });
  final bool vertical;
  final bool railed;
  final Word word;
  final VoidCallback onRadar;
  final VoidCallback onHeart;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    final wished = CartBag.instance.inWish('word:${word.word.toLowerCase()}');
    final circles = [
      _GlassCircle(
        key: const ValueKey('explore-action-open'),
        onTap: onRadar,
        child: CustomPaint(size: const Size(26, 26), painter: _RadarPainter()),
      ),
      _GlassCircle(
        key: const ValueKey('explore-action-heart'),
        onTap: onHeart,
        child: Icon(
          Icons.favorite_rounded,
          size: 24,
          color: wished ? const Color(0xFFE0556A) : const Color(0xFFF7F7F7),
        ),
      ),
      _GlassCircle(
        key: const ValueKey('explore-action-share'),
        onTap: onShare,
        child: const Icon(Icons.share_rounded, size: 22, color: Color(0xFFF7F7F7)),
      ),
    ];
    final column = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < circles.length; i++) ...[
          if (i > 0) SizedBox(height: railed ? 8 : 6),
          circles[i],
        ],
      ],
    );
    if (!railed) return column;
    return ClipRRect(
      borderRadius: BorderRadius.circular(40),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(40),
            color: const Color(0x40FFFFFF),
            border: Border.all(color: const Color(0x80FFFFFF)),
          ),
          child: column,
        ),
      ),
    );
  }
}

class _GlassCircle extends StatelessWidget {
  const _GlassCircle({super.key, required this.child, required this.onTap});
  final Widget child;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 50,
        height: 50,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const RadialGradient(
            center: Alignment(-0.3, -0.4),
            colors: [Color(0x99FFFFFF), Color(0x40D8D8D8), Color(0x66BDBDBD)],
          ),
          border: Border.all(color: const Color(0xAAFFFFFF), width: 1),
          boxShadow: const [
            BoxShadow(color: Color(0x26000000), blurRadius: 10, offset: Offset(0, 4)),
          ],
        ),
        child: Center(child: child),
      ),
    );
  }
}

class _RadarPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final c = s.center(Offset.zero);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = const Color(0xFFF4F4F4);
    for (final r in [0.46, 0.32, 0.18]) {
      canvas.drawCircle(c, s.width * r, p);
    }
    canvas.drawCircle(c, s.width * 0.06, Paint()..color = const Color(0xFFF4F4F4));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _Counter extends StatelessWidget {
  const _Counter({required this.index, required this.total});
  final int index;
  final int total;

  @override
  Widget build(BuildContext context) {
    String two(int v) => v.toString().padLeft(2, '0');
    final frac = total <= 1 ? 0.5 : index / (total - 1);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(two(index + 1),
            style: const TextStyle(fontFamily: _font, fontSize: 12, color: Color(0xFFF2F2F2))),
        const SizedBox(width: 14),
        SizedBox(
          width: 120,
          height: 12,
          child: CustomPaint(painter: _CounterLine(frac)),
        ),
        const SizedBox(width: 14),
        Text(two(total),
            style: const TextStyle(fontFamily: _font, fontSize: 12, color: Color(0x99F2F2F2))),
      ],
    );
  }
}

class _CounterLine extends CustomPainter {
  _CounterLine(this.frac);
  final double frac;
  @override
  void paint(Canvas canvas, Size s) {
    final y = s.height / 2;
    final p = Paint()
      ..color = const Color(0x66FFFFFF)
      ..strokeWidth = 1;
    canvas.drawLine(Offset(0, y), Offset(s.width, y), p);
    final x = s.width * frac.clamp(0.0, 1.0);
    canvas.drawLine(
      Offset(x, 0),
      Offset(x, s.height),
      Paint()
        ..color = const Color(0xFFF4F4F4)
        ..strokeWidth = 1.4,
    );
  }

  @override
  bool shouldRepaint(covariant _CounterLine old) => old.frac != frac;
}

class _SlidersButton extends StatelessWidget {
  const _SlidersButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: const ValueKey('explore-sliders'),
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0x80FFFFFF), Color(0x33CFCFCF)],
          ),
          border: Border.all(color: const Color(0x99FFFFFF)),
          boxShadow: const [
            BoxShadow(color: Color(0x1F000000), blurRadius: 10, offset: Offset(0, 4)),
          ],
        ),
        child: const Icon(Icons.tune_rounded, size: 20, color: Color(0xFFF4F4F4)),
      ),
    );
  }
}

// ───────────────────────── feed card ─────────────────────────

class _FeedCard extends StatelessWidget {
  const _FeedCard({
    super.key,
    required this.word,
    required this.index,
    required this.total,
    required this.width,
    required this.height,
  });
  final Word word;
  final int index;
  final int total;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final ticks = math.min(total, 5);
    final active = total <= 1 ? 0 : (index * (ticks - 1) / (total - 1)).round();
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        boxShadow: const [
          BoxShadow(color: Color(0x40000000), blurRadius: 26, offset: Offset(0, 14)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(exploreCardImage(word, index), fit: BoxFit.cover),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x33000000), Color(0x00000000), Color(0x99000000)],
                  stops: [0, 0.5, 1],
                ),
              ),
            ),
            Positioned(
              left: 18,
              top: height * 0.16,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var k = 0; k < ticks; k++)
                    Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      width: k == active ? 18 : 11,
                      height: 1.4,
                      color: k == active ? const Color(0xFFF4F4F4) : const Color(0x99FFFFFF),
                    ),
                ],
              ),
            ),
            Positioned(
              left: 18,
              right: 18,
              bottom: 16,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (word.deva.trim().isNotEmpty)
                          Text(word.deva,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 18, fontFamilyFallback: ['Noto Sans Devanagari', 'NotoSansDevanagari'], color: Color(0xEEFFFFFF))),
                        Text(
                          word.word,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: _font,
                            fontSize: 20,
                            letterSpacing: 1.4,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text('@NowssB',
                            style: TextStyle(
                                fontFamily: _font, fontSize: 11, color: Color(0xCCFFFFFF))),
                      ],
                    ),
                  ),
                  Image.asset(
                    'assets/store/nowssb-store-mark.png',
                    width: 34,
                    height: 34,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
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

class _Empty extends StatelessWidget {
  const _Empty({required this.onClear});
  final VoidCallback onClear;
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('No words match',
              style: TextStyle(fontFamily: _font, fontSize: 16, color: _ink)),
          TextButton(onPressed: onClear, child: const Text('Show all words')),
        ],
      ),
    );
  }
}

// ───────────────────────── filter sheet ─────────────────────────

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({
    required this.origins,
    required this.query,
    required this.origin,
    required this.onApply,
  });
  final List<String> origins;
  final String query;
  final String origin;
  final void Function(String query, String origin) onApply;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late final TextEditingController _c = TextEditingController(text: widget.query);
  late String _origin = widget.origin;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Container(
        key: const ValueKey('explore-filter-sheet'),
        margin: const EdgeInsets.all(10),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        decoration: BoxDecoration(
          color: const Color(0xF2E8E6E3),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: const Color(0xCCFFFFFF)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFB0AEAB),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            const Text('Find a word',
                style: TextStyle(
                    fontFamily: _font, fontSize: 18, fontWeight: FontWeight.w400, color: _ink)),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('explore-search-field'),
              controller: _c,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _apply(),
              decoration: InputDecoration(
                hintText: 'Search words, meanings, origins',
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _chip('All origins', ''),
                for (final o in widget.origins) _chip(o, o),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    key: const ValueKey('explore-filter-reset'),
                    onPressed: () {
                      _c.clear();
                      setState(() => _origin = '');
                      _apply();
                    },
                    child: const Text('Reset'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    key: const ValueKey('explore-filter-apply'),
                    style: FilledButton.styleFrom(backgroundColor: const Color(0xFF2E2E30)),
                    onPressed: _apply,
                    child: const Text('Apply'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip(String label, String value) {
    final on = _origin == value;
    return GestureDetector(
      key: ValueKey('explore-origin-${value.isEmpty ? 'all' : value}'),
      onTap: () => setState(() => _origin = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: on ? const Color(0xFF2E2E30) : Colors.white,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Text(label,
            style: TextStyle(
                fontFamily: _font, fontSize: 12, color: on ? Colors.white : _ink)),
      ),
    );
  }

  void _apply() {
    widget.onApply(_c.text, _origin);
    Navigator.of(context).maybePop();
  }
}
