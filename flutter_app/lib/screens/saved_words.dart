/// Saved words — the quick library opened from the clock.
///
/// Layout follows the healthcare dashboard in Instagram DXMmAKnDJK4:
/// cool studio canvas, two-tone headline, a large soft circular score,
/// a fine multi-line waveform, tall organic word cards whose 3D tokens
/// dissolve into frosted blur, and liquid-glass controls. Saved and
/// suggested words stay real library data.
///
/// These are words the listener saved. Nothing here is a download.
library;

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:nowssb/widgets/nowssb_icon.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../admin/layout/page_block.dart';
import '../admin/template/editable.dart';
import '../data/content.dart';
import '../data/models.dart';
import '../data/practice_progress.dart';
import '../data/settings.dart';
import '../media/nwsb_video.dart';
import 'player_settings.dart';
import 'practice_player.dart';

const _kStudio = 'assets/library/studio-canvas.jpg';
const _kStudioMotion = 'assets/library/studio-light.mp4';
const _kTokens = <String>[
  'assets/library/token-butter.jpg',
  'assets/library/token-blue.jpg',
  'assets/library/token-glass.jpg',
  'assets/library/token-cream.jpg',
  'assets/library/token-charcoal.jpg',
  'assets/library/token-sage.jpg',
];

const _kCanvas = Color(0xFFF7F7F7);
const _kInk = Color(0xFF111111);
const _kMuted = Color(0xFF9A9A9A);
const _kSoft = Color(0xFFB0B0B0);
const _kPurple = Color(0xFF342963);

class SavedWordsScreen extends StatefulWidget {
  const SavedWordsScreen({super.key});

  @override
  State<SavedWordsScreen> createState() => _SavedWordsScreenState();
}

class _SavedWordsScreenState extends State<SavedWordsScreen>
    with SingleTickerProviderStateMixin {
  static const _likedWordsKey = 'nwsb_liked_words';
  List<Word> _saved = const [];
  var _ready = false;
  String? _firstName;
  late final AnimationController _motion;
  var _testing = false;

  @override
  void initState() {
    super.initState();
    _motion = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 6400),
    );
    final bindingName = WidgetsBinding.instance.runtimeType.toString();
    _testing = bindingName.contains('Test');
    if (!_testing) {
      _motion.repeat();
    }
    Settings.instance.addListener(_onSettings);
    ContentStore.instance.addListener(_onSettings);
    _load();
  }

  void _onSettings() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    Settings.instance.removeListener(_onSettings);
    ContentStore.instance.removeListener(_onSettings);
    _motion.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final names =
        (prefs.getStringList(_likedWordsKey) ?? const <String>[]).toSet();
    final library = ContentStore.instance.library;
    final saved = <Word>[
      for (final word in library)
        if (names.contains(word.word)) word,
    ];
    final rawName = prefs.getString('nowssb_name')?.trim() ?? '';
    final first = rawName.isEmpty ? null : rawName.split(RegExp(r'\s+')).first;
    if (!mounted) return;
    setState(() {
      _saved = saved;
      _firstName = first;
      _ready = true;
    });
  }

  /// Up to five library words the person hasn't saved, listed under a
  /// "Suggested" header; they are not counted or played as saved words.
  List<Word> _suggested() {
    final have = _saved.map((w) => w.word).toSet();
    return [
      for (final word in ContentStore.instance.library)
        if (!have.contains(word.word)) word,
    ].take(5).toList();
  }

  List<Word> _rows() => [..._saved, ..._suggested()];

  Future<void> _open(List<Word> words) async {
    if (words.isEmpty) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PracticePlayerScreen(
          words: words,
          title: 'Saved words',
          showIntro: false,
        ),
      ),
    );
    if (mounted) await _load();
  }

  void _openFrom(List<Word> queue, int index) {
    if (queue.isEmpty) return;
    _open([
      ...queue.sublist(index),
      ...queue.sublist(0, index),
    ]);
  }

  Future<void> _unsave(Word word) async {
    final prefs = await SharedPreferences.getInstance();
    final liked = (prefs.getStringList(_likedWordsKey) ?? const <String>[])
        .where((name) => name != word.word)
        .toList()
      ..sort();
    await prefs.setStringList(_likedWordsKey, liked);
    if (mounted) await _load();
  }

  Future<void> _confirmUnsave(Word word) async {
    final remove = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: _LiquidGlass(
            radius: 28,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Remove ${word.word}?',
                    style: _type(18, FontWeight.w500, color: _kInk),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'This word leaves your saved library. You can save it again from the player.',
                    style: _type(14, FontWeight.w400, color: _kMuted),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: Text(
                            'Keep',
                            style: _type(15, FontWeight.w500, color: _kInk),
                          ),
                        ),
                      ),
                      Expanded(
                        child: TextButton(
                          onPressed: () => Navigator.pop(context, true),
                          child: Text(
                            'Remove',
                            style: _type(15, FontWeight.w500, color: _kInk),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
    if (remove == true) await _unsave(word);
  }

  Future<void> _openHistory() async {
    await PracticeProgress.instance.start();
    if (!mounted) return;
    final sessions = PracticeProgress.instance.sessionsSnapshot;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: _LiquidGlass(
            radius: 28,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.62,
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Practice history',
                      style: _type(18, FontWeight.w500, color: _kInk),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      sessions.isEmpty
                          ? 'No completed practice yet.'
                          : '${sessions.length} completed ${sessions.length == 1 ? 'session' : 'sessions'}',
                      style: _type(13, FontWeight.w400, color: _kMuted),
                    ),
                    const SizedBox(height: 10),
                    if (sessions.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          'Finish a word in the player and it shows up here.',
                          style: _type(14, FontWeight.w400, color: _kMuted),
                        ),
                      )
                    else
                      Flexible(
                        child: ListView.builder(
                          shrinkWrap: true,
                          itemCount: sessions.length.clamp(0, 40),
                          itemBuilder: (context, i) {
                            final session = sessions[i];
                            final wordName = '${session['word'] ?? ''}'.trim();
                            final date = '${session['date'] ?? ''}'.trim();
                            Word? match;
                            for (final word in ContentStore.instance.library) {
                              if (word.word == wordName) {
                                match = word;
                                break;
                              }
                            }
                            final playable = match;
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                wordName.isEmpty ? 'Practice' : wordName,
                                style: _type(15, FontWeight.w500, color: _kInk),
                              ),
                              subtitle: Text(
                                date,
                                style:
                                    _type(12, FontWeight.w400, color: _kMuted),
                              ),
                              trailing: playable == null
                                  ? null
                                  : const IconlyIcon(
                                      Icons.play_arrow_rounded,
                                      color: _kInk,
                                      size: 20,
                                    ),
                              onTap: playable == null
                                  ? null
                                  : () {
                                      Navigator.pop(context);
                                      _open([playable]);
                                    },
                            );
                          },
                        ),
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

  @override
  Widget build(BuildContext context) {
    final suggested = _suggested();
    final rows = _rows();
    final libraryCount = ContentStore.instance.library.length;
    final width = MediaQuery.sizeOf(context).width;
    final compact = width < 380;
    final playQueue = _saved.isNotEmpty ? _saved : suggested;

    return Scaffold(
      backgroundColor: _kCanvas,
      body: Stack(
        children: [
          const Positioned.fill(
            child: EditableImage.asset(
              _kStudio,
              slot: 'saved_words.SavedWordsScreen.studio',
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
              cacheWidth: 720,
            ),
          ),
          // Tiny looping studio light. The still above is the poster and the
          // test fallback, so a missing decoder never blanks the canvas.
          if (!_testing)
            const Positioned.fill(
              child: NwsbVideo(
                asset: _kStudioMotion,
                poster: _kStudio,
                fit: BoxFit.cover,
                alignment: Alignment.topCenter,
                loop: true,
                autoplay: true,
                showPoster: true,
                obeyMotion: false,
                slot: 'saved_words.SavedWordsScreen.studioMotion',
              ),
            ),
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    compact ? 14 : 18,
                    6,
                    compact ? 14 : 18,
                    0,
                  ),
                  child: Row(
                    children: [
                      _GlassCircle(
                        tooltip: 'Back',
                        onTap: () => Navigator.maybePop(context),
                        child: const IconlyIcon(
                          Icons.arrow_back_rounded,
                          color: _kInk,
                          size: 18,
                        ),
                      ),
                      const Spacer(),
                      _GlassCircle(
                        tooltip: 'Practice history',
                        onTap: _openHistory,
                        child: const IconlyIcon(
                          Icons.schedule_rounded,
                          color: _kInk,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 10),
                      _GlassCircle(
                        tooltip: 'Player settings',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const PlayerSettingsScreen(),
                          ),
                        ),
                        child: const IconlyIcon(
                          Icons.settings_outlined,
                          color: _kInk,
                          size: 18,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: PageBlock(
                    pageId: 'saved',
                    title: 'Saved words',
                    child: ListView(
                      padding: EdgeInsets.fromLTRB(
                        compact ? 14 : 18,
                        8,
                        compact ? 14 : 18,
                        playQueue.isNotEmpty ? 108 : 24,
                      ),
                      children: [
                        Text(
                          _firstName == null ? 'Hi!' : 'Hi, $_firstName!',
                          textAlign: TextAlign.center,
                          style: _type(
                            compact ? 13 : 14,
                            FontWeight.w400,
                            color: _kInk,
                            spacing: -0.1,
                          ),
                        ),
                        SizedBox(height: compact ? 10 : 14),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: EditableLabel(
                            'saved_words.SavedWordsScreen',
                            'Library',
                            style: _type(
                              compact ? 32 : 36,
                              FontWeight.w500,
                              color: _kInk,
                              spacing: -1.1,
                              height: 1.02,
                            ),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Personalized for you',
                            style: _type(
                              compact ? 24 : 28,
                              FontWeight.w400,
                              color: _kMuted,
                              spacing: -0.7,
                              height: 1.08,
                            ),
                          ),
                        ),
                        SizedBox(height: compact ? 10 : 12),
                        _ScoreHero(
                          count: _ready ? _saved.length : 0,
                          libraryCount: libraryCount,
                          motion: _motion,
                          compact: compact,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _saved.length == 1
                              ? '1 word saved'
                              : '${_saved.length} words saved',
                          textAlign: TextAlign.center,
                          style: _type(13, FontWeight.w400, color: _kSoft),
                        ),
                        const SizedBox(height: 10),
                        if (_saved.isNotEmpty) ...[
                          const _SectionLabel('SAVED'),
                          const SizedBox(height: 10),
                          _WordGrid(
                            words: _saved,
                            saved: true,
                            bottomInset: 74,
                            onOpen: (i) => _openFrom(rows, i),
                            onRemove: _confirmUnsave,
                          ),
                          const SizedBox(height: 18),
                        ],
                        if (suggested.isNotEmpty) ...[
                          const _SectionLabel('SUGGESTED'),
                          const SizedBox(height: 10),
                          _WordGrid(
                            words: suggested,
                            saved: false,
                            bottomInset: _saved.isNotEmpty ? 74 : 112,
                            onOpen: (i) => _openFrom(rows, _saved.length + i),
                          ),
                        ],
                        if (rows.isEmpty && _ready)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              'Words you like in the player appear here.',
                              textAlign: TextAlign.center,
                              style: _type(14, FontWeight.w400, color: _kMuted),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (playQueue.isNotEmpty)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
                  child: _saved.isNotEmpty
                      ? _PlayBar(
                          word: _saved.first,
                          onTap: () => _open(_saved),
                        )
                      : Center(
                          child: _GlassCircle(
                            tooltip: 'Play suggested words',
                            size: 72,
                            onTap: () => _open(suggested),
                            child: const _DotGrid(),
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

TextStyle _type(
  double size,
  FontWeight weight, {
  required Color color,
  double? height,
  double? spacing,
}) {
  return TextStyle(
    fontFamily: 'Inter',
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
    letterSpacing: spacing,
  );
}

String _tokenFor(Word word) {
  final key = word.key.isEmpty ? word.word : word.key;
  return _kTokens[key.hashCode.abs() % _kTokens.length];
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Text(
        label,
        style: _type(11, FontWeight.w500, color: const Color(0xFF7A7A7A), spacing: 1.8),
      ),
    );
  }
}

class _GlassCircle extends StatelessWidget {
  const _GlassCircle({
    required this.tooltip,
    required this.onTap,
    required this.child,
    this.size = 42,
  });

  final String tooltip;
  final VoidCallback onTap;
  final Widget child;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: _LiquidGlass(
            circle: true,
            child: SizedBox(
              width: size,
              height: size,
              child: Center(child: child),
            ),
          ),
        ),
      ),
    );
  }
}

/// Frosted liquid glass: backdrop blur, milky fill, thin specular rim.
class _LiquidGlass extends StatelessWidget {
  const _LiquidGlass({
    required this.child,
    this.radius = 28,
    this.circle = false,
    this.sigma = 22,
  });

  final Widget child;
  final double radius;
  final bool circle;
  final double sigma;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(circle ? 999 : radius);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: r,
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A000000),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
          BoxShadow(
            color: Color(0x66FFFFFF),
            blurRadius: 6,
            offset: Offset(0, -1),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: r,
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: r,
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xB8FFFFFF),
                  Color(0x47FFFFFF),
                  Color(0x73F4F7FA),
                ],
              ),
              border: Border.all(color: const Color(0xE6FFFFFF), width: 1.15),
            ),
            child: CustomPaint(
              foregroundPainter: _SpecularRim(radius: circle ? 999 : radius),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

class _SpecularRim extends CustomPainter {
  const _SpecularRim({required this.radius});
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect =
        RRect.fromRectAndRadius(rect.deflate(0.7), Radius.circular(radius));
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.35
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFFFFFF), Color(0x66FFFFFF), Color(0x14FFFFFF)],
        stops: [0, 0.42, 1],
      ).createShader(rect);
    canvas.drawRRect(rrect, paint);

    final inner = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4)
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.center,
        colors: [Color(0x55FFFFFF), Color(0x00FFFFFF)],
      ).createShader(rect);
    canvas.drawRRect(rrect.deflate(2.2), inner);
  }

  @override
  bool shouldRepaint(covariant _SpecularRim oldDelegate) =>
      oldDelegate.radius != radius;
}

class _DotGrid extends StatelessWidget {
  const _DotGrid();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 22,
      height: 22,
      child: CustomPaint(painter: _DotGridPainter()),
    );
  }
}

class _DotGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = const Color(0xFF2A2A2A);
    const r = 3.1;
    final spots = [
      Offset(size.width * 0.28, size.height * 0.28),
      Offset(size.width * 0.72, size.height * 0.28),
      Offset(size.width * 0.28, size.height * 0.72),
      Offset(size.width * 0.72, size.height * 0.72),
    ];
    for (final c in spots) {
      canvas.drawCircle(c, r, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ScoreHero extends StatelessWidget {
  const _ScoreHero({
    required this.count,
    required this.libraryCount,
    required this.motion,
    required this.compact,
  });

  final int count;
  final int libraryCount;
  final Animation<double> motion;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final side = compact ? 268.0 : 300.0;
    return Center(
      child: SizedBox(
        width: side,
        height: side,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              center: Alignment(-0.08, -0.16),
              radius: 0.98,
              colors: [
                Color(0xF2FFFFFF),
                Color(0xCCFFFFFF),
                Color(0x66F4F4F4),
              ],
              stops: [0.0, 0.58, 1.0],
            ),
            boxShadow: [
              BoxShadow(
                color: Color(0x0A000000),
                blurRadius: 28,
                offset: Offset(0, 10),
              ),
            ],
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              compact ? 26 : 32,
              compact ? 62 : 70,
              compact ? 16 : 20,
              22,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      '$count',
                      style: _type(
                        compact ? 72 : 84,
                        FontWeight.w300,
                        color: _kInk,
                        height: 0.86,
                        spacing: -3.4,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: SizedBox(
                        height: compact ? 78 : 90,
                        child: RepaintBoundary(
                          child: AnimatedBuilder(
                            animation: motion,
                            builder: (context, _) {
                              return CustomPaint(
                                painter: _WavePainter(t: motion.value),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        CustomPaint(
                          size: const Size(10, 8),
                          painter: _TrianglePainter(),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '$libraryCount',
                          style: _type(
                            15,
                            FontWeight.w500,
                            color: _kInk,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Padding(
                      padding: const EdgeInsets.only(left: 16),
                      child: Text(
                        'in the library',
                        style: _type(13, FontWeight.w400, color: _kInk),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
    );
  }
}

class _TrianglePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width / 2, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = _kPurple);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _WavePainter extends CustomPainter {
  _WavePainter({required this.t});

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFFC8C8C8);

    for (var w = 0; w < 8; w++) {
      final path = Path();
      final amp = 7.0 + w * 2.1;
      final phase = t * math.pi * 2 + w * 0.55;
      final dir = w.isEven ? 1.0 : -1.0;
      for (var x = 0.0; x <= size.width; x += 1.4) {
        final nx = x / size.width;
        final y = size.height * 0.50 +
            math.sin(nx * math.pi * 2.4 + phase * dir) * amp * (0.28 + nx * 0.72) +
            math.sin(nx * math.pi * 5.1 - phase * 0.7) * (amp * 0.18);
        if (x == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      canvas.drawPath(path, paint);
    }

    void ring(double nx, double ny, Color color) {
      final c = Offset(size.width * nx, size.height * ny);
      canvas.drawCircle(
        c,
        4.4,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.35
          ..color = color,
      );
    }

    final bob = math.sin(t * math.pi * 2) * 0.025;
    ring(0.16, 0.40 + bob, const Color(0xFF7DCEA0));
    ring(0.48, 0.26 - bob, const Color(0xFF5DADE2));
    ring(0.82, 0.70 + bob, const Color(0xFFE07A5F));
  }

  @override
  bool shouldRepaint(covariant _WavePainter oldDelegate) => oldDelegate.t != t;
}

class _WordGrid extends StatelessWidget {
  const _WordGrid({
    required this.words,
    required this.saved,
    required this.onOpen,
    required this.bottomInset,
    this.onRemove,
  });

  final List<Word> words;
  final bool saved;
  final double bottomInset;
  final ValueChanged<int> onOpen;
  final ValueChanged<Word>? onRemove;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 720;
        final cols = wide ? 3 : 2;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: words.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            mainAxisExtent: wide ? 308 : 304,
          ),
          itemBuilder: (context, i) {
            return _WordCard(
              word: words[i],
              badge: saved ? 'Saved' : 'Suggested',
              bottomInset: bottomInset,
              onTap: () => onOpen(i),
              onRemove: onRemove == null ? null : () => onRemove!(words[i]),
            );
          },
        );
      },
    );
  }
}

class _BlobClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path();
    // Tall organic blob: wide shoulders, softly pinched waist, round base.
    path.moveTo(w * 0.50, 0);
    path.cubicTo(w * 0.86, h * 0.00, w * 1.00, h * 0.16, w * 0.98, h * 0.34);
    path.cubicTo(w * 0.96, h * 0.52, w * 1.02, h * 0.70, w * 0.92, h * 0.86);
    path.cubicTo(w * 0.82, h * 1.00, w * 0.18, h * 1.00, w * 0.08, h * 0.86);
    path.cubicTo(w * -0.02, h * 0.70, w * 0.04, h * 0.52, w * 0.02, h * 0.34);
    path.cubicTo(w * 0.00, h * 0.16, w * 0.14, h * 0.00, w * 0.50, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _WordCard extends StatelessWidget {
  const _WordCard({
    required this.word,
    required this.badge,
    required this.onTap,
    required this.bottomInset,
    this.onRemove,
  });

  final Word word;
  final String badge;
  final double bottomInset;
  final VoidCallback onTap;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final origin = word.origin.isEmpty ? 'Natural Origin' : word.origin;
    final token = _tokenFor(word);
    final slot = 'saved_words.SavedWordsScreen.token.${word.key.isEmpty ? word.word : word.key}';

    return RepaintBoundary(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          onLongPress: onRemove,
          customBorder: const _BlobBorder(),
          child: ClipPath(
            clipper: _BlobClipper(),
            child: Stack(
              fit: StackFit.expand,
              children: [
                const ColoredBox(color: Color(0xFFFBFBFB)),
                // Card art already carries the tablet and the dissolve, so
                // the grid does not run a blur pass on every tile.
                EditableImage.asset(
                  token,
                  slot: slot,
                  fit: BoxFit.cover,
                  alignment: Alignment.center,
                  cacheWidth: 420,
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(14, 16, 14, bottomInset),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xCC9A9A9E),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          badge,
                          style: _type(
                            11,
                            FontWeight.w500,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        word.word,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: _type(
                          12,
                          FontWeight.w400,
                          color: const Color(0xE6FFFFFF),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        origin,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: _type(
                          18,
                          FontWeight.w500,
                          color: Colors.white,
                          spacing: -0.3,
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  right: 10,
                  bottom: bottomInset + 64,
                  child: _PlayChip(
                    tooltip: 'Play ${word.word}',
                    onTap: onTap,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Card play control. Painted glass, not a BackdropFilter, so a grid of
/// cards does not stack a blur pass on every tile.
class _PlayChip extends StatelessWidget {
  const _PlayChip({required this.tooltip, required this.onTap});

  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xF2FFFFFF),
                  Color(0x99FFFFFF),
                  Color(0xCCF4F7FA),
                ],
              ),
              border: Border.all(color: const Color(0xF2FFFFFF), width: 1.15),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x1A000000),
                  blurRadius: 10,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: const IconlyIcon(
              Icons.play_arrow_rounded,
              color: _kInk,
              size: 20,
            ),
          ),
        ),
      ),
    );
  }
}

class _BlobBorder extends ShapeBorder {
  const _BlobBorder();

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      _BlobClipper().getClip(rect.size).shift(rect.topLeft);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      _BlobClipper().getClip(rect.size).shift(rect.topLeft);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {}

  @override
  ShapeBorder scale(double t) => this;
}

class _PlayBar extends StatelessWidget {
  const _PlayBar({
    required this.word,
    required this.onTap,
  });

  final Word word;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _LiquidGlass(
      radius: 999,
      sigma: 24,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 62,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: Color(0x22000000),
                          blurRadius: 8,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: const IconlyIcon(
                      Icons.play_arrow_rounded,
                      color: _kInk,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Play ${word.word}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _type(16, FontWeight.w500, color: _kInk),
                    ),
                  ),
                  Text(
                    '››',
                    style: _type(18, FontWeight.w400, color: _kInk),
                  ),
                  const SizedBox(width: 16),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
