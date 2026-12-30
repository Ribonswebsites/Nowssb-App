/// Saved words — the quick library opened from the clock.
///
/// Layout follows slide 1 of Instagram DXMmAKnDJK4, measured on a deskewed
/// screen as fractions of screen width: white canvas, a light headline, a
/// flat circular score, a tall waveform, organic word cards whose discs
/// dissolve into frosted color, and a refractive glass play control.
/// Saved and suggested words stay real library data.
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
import '../data/word_art.dart';
import 'player_settings.dart';
import 'practice_player.dart';

const _kTokens = <String>[
  'assets/library/token-butter.jpg',
  'assets/library/token-blue.jpg',
  'assets/library/token-cream.jpg',
  'assets/library/token-charcoal.jpg',
];

/// The word's own picture, when it has one that is safe to show.
/// The shared store mark is a headphone photograph, so it is never used here.
String libraryCardArt(Word word, String fallback) {
  final candidates = <String>[
    WordArt.instance.imageFor(word.word, word.img),
    if (word.key.isNotEmpty) WordArt.instance.imageFor(word.key, ''),
  ];
  for (final raw in candidates) {
    final path = raw.trim();
    if (path.isEmpty || _blockedWordArt(path)) continue;
    return path;
  }
  return fallback;
}

bool _blockedWordArt(String path) {
  final p = path.toLowerCase();
  return p.contains('nowssb-store-mark') ||
      p.contains('headphone') ||
      p.startsWith('word-poster:');
}

const _kInk = Color(0xFF141414);
const _kMuted = Color(0xFF8E8E8E);
const _kPurple = Color(0xFF342963);
const _kHero = Color(0xFFF3F3F3);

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
  ui.FragmentProgram? _glass;

  @override
  void initState() {
    super.initState();
    _motion = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 7200),
    );
    final bindingName = WidgetsBinding.instance.runtimeType.toString();
    _testing = bindingName.contains('Test');
    if (!_testing) {
      _motion.repeat();
      _loadGlass();
    }
    Settings.instance.addListener(_onSettings);
    ContentStore.instance.addListener(_onSettings);
    WordArt.instance.addListener(_onSettings);
    _load();
  }

  Future<void> _loadGlass() async {
    try {
      final program = await ui.FragmentProgram.fromAsset(
        'shaders/library_glass.frag',
      );
      if (mounted) setState(() => _glass = program);
    } catch (_) {
      // The frosted fallback still reads as glass if the shader cannot load.
    }
  }

  void _onSettings() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    Settings.instance.removeListener(_onSettings);
    ContentStore.instance.removeListener(_onSettings);
    WordArt.instance.removeListener(_onSettings);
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

  /// Up to five library words the person hasn't saved. They are not counted
  /// or played as saved words.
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
    final playQueue = _saved.isNotEmpty ? _saved : suggested;
    final bottomPad = _saved.isNotEmpty ? width * 0.46 : width * 0.30;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          SafeArea(
            bottom: false,
            child: PageBlock(
              pageId: 'saved',
              title: 'Saved words',
              child: ListView(
                padding: EdgeInsets.fromLTRB(0, width * 0.055, 0, bottomPad),
                children: [
                  Text(
                    _firstName == null ? 'Hi!' : 'Hi, $_firstName!',
                    textAlign: TextAlign.center,
                    style: _type(
                      width * 0.038,
                      FontWeight.w400,
                      color: _kInk,
                      spacing: -0.2,
                    ),
                  ),
                  SizedBox(height: width * 0.018),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: width * 0.132),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        EditableLabel(
                          'saved_words.SavedWordsScreen',
                          'Library',
                          style: _type(
                            width * 0.136,
                            FontWeight.w400,
                            color: _kInk,
                            spacing: -1.8,
                            height: 0.98,
                          ),
                        ),
                        Text(
                          'Personalized for you',
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.visible,
                          style: _type(
                            width * 0.084,
                            FontWeight.w300,
                            color: const Color(0xFF9A9A9A),
                            spacing: -1.2,
                            height: 1.05,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: width * 0.042),
                  _ScoreHero(
                    count: _ready ? _saved.length : 0,
                    libraryCount: libraryCount,
                    motion: _motion,
                    width: width,
                  ),
                  SizedBox(height: width * 0.004),
                  if (_saved.isNotEmpty)
                    _WordGrid(
                      words: _saved,
                      saved: true,
                      width: width,
                      startIndex: 0,
                      onOpen: (i) => _openFrom(rows, i),
                      onRemove: _confirmUnsave,
                    ),
                  if (_saved.isNotEmpty && suggested.isNotEmpty)
                    SizedBox(height: width * 0.04),
                  if (suggested.isNotEmpty)
                    _WordGrid(
                      words: suggested,
                      saved: false,
                      width: width,
                      startIndex: _saved.length,
                      onOpen: (i) => _openFrom(rows, _saved.length + i),
                    ),
                  if (rows.isEmpty && _ready)
                    Padding(
                      padding: EdgeInsets.only(top: width * 0.04),
                      child: Text(
                        'Words you like in the player appear here.',
                        textAlign: TextAlign.center,
                        style: _type(width * 0.036, FontWeight.w400, color: _kMuted),
                      ),
                    ),
                ],
              ),
            ),
          ),
          // Chrome sits in the corners and does not take a row of its own.
          SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(width * 0.03, 2, width * 0.03, 0),
              child: Row(
                children: [
                  _QuietIcon(
                    tooltip: 'Back',
                    icon: Icons.arrow_back_rounded,
                    onTap: () => Navigator.maybePop(context),
                  ),
                  const Spacer(),
                  _QuietIcon(
                    tooltip: 'Practice history',
                    icon: Icons.schedule_rounded,
                    onTap: _openHistory,
                  ),
                  _QuietIcon(
                    tooltip: 'Player settings',
                    icon: Icons.settings_outlined,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const PlayerSettingsScreen(),
                      ),
                    ),
                  ),
                ],
              ),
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
                  padding: EdgeInsets.fromLTRB(
                    width * 0.06,
                    0,
                    width * 0.06,
                    width * 0.03,
                  ),
                  child: _saved.isNotEmpty
                      ? _PlayBar(
                          word: _saved.first,
                          onTap: () => _open(_saved),
                        )
                      : Center(
                          child: _GlassOrb(
                            tooltip: 'Play suggested words',
                            size: width * 0.198,
                            program: _glass,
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

class _QuietIcon extends StatelessWidget {
  const _QuietIcon({
    required this.tooltip,
    required this.icon,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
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
          child: SizedBox(
            width: 36,
            height: 36,
            child: IconlyIcon(icon, color: const Color(0xFFB0B0B0), size: 18),
          ),
        ),
      ),
    );
  }
}

/// Frosted liquid glass for sheets and the play bar: blur, milky fill, thin rim.
class _LiquidGlass extends StatelessWidget {
  const _LiquidGlass({
    required this.child,
    this.radius = 28,
    this.sigma = 22,
  });

  final Widget child;
  final double radius;
  final double sigma;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    return ClipRRect(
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
                Color(0x73FFFFFF),
                Color(0x33FFFFFF),
                Color(0x40F4F8FF),
              ],
            ),
            border: Border.all(color: const Color(0xF5FFFFFF), width: 1.15),
          ),
          child: CustomPaint(
            foregroundPainter: _SpecularRim(radius: radius),
            child: child,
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
        RRect.fromRectAndRadius(rect.deflate(0.6), Radius.circular(radius));
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFFFFFF), Color(0x55FFFFFF), Color(0x10FFFFFF)],
        stops: [0, 0.45, 1],
      ).createShader(rect);
    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(covariant _SpecularRim oldDelegate) =>
      oldDelegate.radius != radius;
}

/// Round control. Uses the refraction shader when it has loaded, and a
/// frosted blur otherwise, so tests and older devices still show glass.
class _GlassOrb extends StatelessWidget {
  const _GlassOrb({
    required this.tooltip,
    required this.onTap,
    required this.child,
    required this.size,
    required this.program,
  });

  final String tooltip;
  final VoidCallback onTap;
  final Widget child;
  final double size;
  final ui.FragmentProgram? program;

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
          child: SizedBox(
            width: size,
            height: size,
            child: ClipOval(
              child: program == null
                  ? BackdropFilter(
                      filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                      child: _orbFace(),
                    )
                  : _ShaderGlass(program: program!, child: _orbFace()),
            ),
          ),
        ),
      ),
    );
  }

  Widget _orbFace() {
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const RadialGradient(
          center: Alignment(-0.35, -0.45),
          radius: 1.05,
          colors: [Color(0x55FFFFFF), Color(0x18FFFFFF), Color(0x08FFFFFF)],
        ),
        border: Border.all(color: const Color(0xFFFFFFFF), width: 1.35),
      ),
      child: CustomPaint(
        foregroundPainter: const _GlassHighlight(),
        child: Center(child: child),
      ),
    );
  }
}

class _GlassHighlight extends CustomPainter {
  const _GlassHighlight();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rim = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..shader = const SweepGradient(
        colors: [
          Color(0x00FFFFFF),
          Color(0xFFFFFFFF),
          Color(0x66FFFFFF),
          Color(0x00FFFFFF),
          Color(0xCCFFFFFF),
        ],
      ).createShader(rect);
    canvas.drawOval(rect.deflate(1.1), rim);
    final spec = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xE6FFFFFF);
    canvas.drawArc(rect.deflate(size.width * 0.16), -2.5, 1.15, false, spec);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ShaderGlass extends StatefulWidget {
  const _ShaderGlass({required this.program, required this.child});

  final ui.FragmentProgram program;
  final Widget child;

  @override
  State<_ShaderGlass> createState() => _ShaderGlassState();
}

class _ShaderGlassState extends State<_ShaderGlass> {
  ui.FragmentShader? _shader;

  @override
  void initState() {
    super.initState();
    _shader = widget.program.fragmentShader();
  }

  @override
  void dispose() {
    _shader?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shader = _shader;
    if (shader == null) return widget.child;
    return LayoutBuilder(
      builder: (context, constraints) {
        shader
          ..setFloat(0, constraints.maxWidth)
          ..setFloat(1, constraints.maxHeight)
          ..setFloat(2, 0.34);
        return BackdropFilter(
          filter: ui.ImageFilter.shader(shader),
          child: widget.child,
        );
      },
    );
  }
}

class _DotGrid extends StatelessWidget {
  const _DotGrid();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 22,
      height: 22,
      child: CustomPaint(painter: _DotGridPainter()),
    );
  }
}

class _DotGridPainter extends CustomPainter {
  const _DotGridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = const Color(0xFF2C2C2C);
    const r = 3.0;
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
    required this.width,
  });

  final int count;
  final int libraryCount;
  final Animation<double> motion;
  final double width;

  @override
  Widget build(BuildContext context) {
    final side = width * 0.916;
    final share = libraryCount == 0
        ? 0
        : ((count / libraryCount) * 100).round().clamp(0, 100);
    return Center(
      child: SizedBox(
        width: side,
        height: side,
        child: ClipOval(
          child: ColoredBox(
            color: _kHero,
            child: Stack(
              children: [
                Positioned.fill(
                  child: RepaintBoundary(
                    child: AnimatedBuilder(
                      animation: motion,
                      builder: (context, _) {
                        return CustomPaint(
                          painter: _WavePainter(
                            t: motion.value,
                            bubble: '$libraryCount',
                          ),
                        );
                      },
                    ),
                  ),
                ),
                Positioned(
                  left: side * 0.105,
                  top: side * 0.195,
                  child: Text(
                    '$count',
                    style: _type(
                      side * 0.24,
                      FontWeight.w400,
                      color: _kInk,
                      height: 0.88,
                      spacing: -3.2,
                    ),
                  ),
                ),
                Positioned(
                  left: side * 0.118,
                  top: side * 0.455,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CustomPaint(
                            size: Size(side * 0.028, side * 0.024),
                            painter: _TrianglePainter(),
                          ),
                          SizedBox(width: side * 0.018),
                          Text(
                            '$share%',
                            style: _type(
                              side * 0.042,
                              FontWeight.w500,
                              color: _kInk,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: side * 0.012),
                      Text(
                        'of your library',
                        style: _type(
                          side * 0.040,
                          FontWeight.w400,
                          color: _kInk,
                        ),
                      ),
                    ],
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
  _WavePainter({required this.t, required this.bubble});

  final double t;
  final String bubble;

  // Waves occupy the right half of the circle and run to its edge.
  double _y(Size size, int wave, double nx) {
    final amp = size.height * (0.092 + wave * 0.008);
    final phase = t * math.pi * 2 + wave * 0.92;
    final dir = wave.isEven ? 1.0 : -1.0;
    final cycles = 1.48 + wave * 0.05;
    return size.height * 0.50 +
        math.sin(nx * math.pi * 2 * cycles + phase * dir) * amp;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.15
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFFB7B7B7);

    final left = size.width * 0.48;
    const waves = 4;
    for (var w = 0; w < waves; w++) {
      final path = Path();
      for (var x = left; x <= size.width * 1.02; x += 1.1) {
        final nx = (x - left) / (size.width - left);
        final y = _y(size, w, nx);
        if (x == left) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      canvas.drawPath(path, paint);
    }

    void ring(int wave, double nx, Color color) {
      final x = left + (size.width - left) * nx;
      final c = Offset(x, _y(size, wave, nx));
      canvas.drawCircle(
        c,
        4.6,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = color,
      );
    }

    ring(0, 0.20, const Color(0xFF7DCEA0));
    ring(1, 0.06, const Color(0xFF8FCB9B));
    ring(3, 0.70, const Color(0xFFE07A5F));

    // Soft bubble above the curves, matching the reference marker.
    final bubbleCenter = Offset(size.width * 0.70, size.height * 0.27);
    final bubbleRect = Rect.fromCenter(
      center: bubbleCenter,
      width: size.width * 0.18,
      height: size.width * 0.13,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(bubbleRect, Radius.circular(size.width * 0.055)),
      Paint()
        ..color = const Color(0xD9FFFFFF)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        bubbleRect.deflate(1),
        Radius.circular(size.width * 0.05),
      ),
      Paint()..color = const Color(0xF5FFFFFF),
    );
    final text = TextPainter(
      text: TextSpan(
        text: bubble,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: size.width * 0.038,
          fontWeight: FontWeight.w400,
          color: const Color(0xFF3A3A3A),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    text.paint(
      canvas,
      bubbleCenter - Offset(text.width / 2, text.height / 2),
    );
  }

  @override
  bool shouldRepaint(covariant _WavePainter oldDelegate) =>
      oldDelegate.t != t || oldDelegate.bubble != bubble;
}

class _WordGrid extends StatelessWidget {
  const _WordGrid({
    required this.words,
    required this.saved,
    required this.width,
    required this.startIndex,
    required this.onOpen,
    this.onRemove,
  });

  final List<Word> words;
  final bool saved;
  final double width;
  final int startIndex;
  final ValueChanged<int> onOpen;
  final ValueChanged<Word>? onRemove;

  @override
  Widget build(BuildContext context) {
    final cardW = width * 0.460;
    final cardH = width * 0.78;
    final gap = width * 0.022;
    final rows = <Widget>[];
    for (var i = 0; i < words.length; i += 2) {
      final left = words[i];
      final right = i + 1 < words.length ? words[i + 1] : null;
      rows.add(
        Padding(
          padding: EdgeInsets.only(bottom: width * 0.02),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                // Left card sits a little lower, as in the reference.
                padding: EdgeInsets.only(top: width * 0.024),
                child: _WordCard(
                  word: left,
                  badge: saved ? 'Saved' : 'Suggested',
                  token: _kTokens[(startIndex + i) % _kTokens.length],
                  width: cardW,
                  height: cardH,
                  flip: false,
                  onTap: () => onOpen(i),
                  onRemove: onRemove == null ? null : () => onRemove!(left),
                ),
              ),
              SizedBox(width: gap),
              if (right != null)
                _WordCard(
                  word: right,
                  badge: saved ? 'Saved' : 'Suggested',
                  token: _kTokens[(startIndex + i + 1) % _kTokens.length],
                  width: cardW,
                  height: cardH,
                  flip: true,
                  onTap: () => onOpen(i + 1),
                  onRemove: onRemove == null ? null : () => onRemove!(right),
                )
              else
                SizedBox(width: cardW, height: cardH),
            ],
          ),
        ),
      );
    }
    return Column(children: rows);
  }
}

class _BlobClipper extends CustomClipper<Path> {
  const _BlobClipper({required this.mirror});

  final bool mirror;

  @override
  Path getClip(Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path();
    // Organic blob traced from slide 1: narrow rounded crown, fuller belly,
    // broad soft base. The right card is mirrored so the pair leans apart.
    // Traced from the deskewed slide: narrow crown, full belly, broad base.
    path.moveTo(w * 0.50, h * 0.018);
    path.cubicTo(w * 0.74, h * 0.000, w * 0.93, h * 0.055, w * 0.975, h * 0.20);
    path.cubicTo(w * 1.005, h * 0.36, w * 1.000, h * 0.58, w * 0.985, h * 0.74);
    path.cubicTo(w * 0.96, h * 0.90, w * 0.78, h * 0.995, w * 0.50, h * 0.992);
    path.cubicTo(w * 0.22, h * 0.995, w * 0.04, h * 0.90, w * 0.018, h * 0.74);
    path.cubicTo(w * 0.000, h * 0.56, w * 0.000, h * 0.34, w * 0.030, h * 0.19);
    path.cubicTo(w * 0.08, h * 0.05, w * 0.26, h * 0.000, w * 0.50, h * 0.018);
    path.close();
    if (!mirror) return path;
    final matrix = Matrix4.identity()
      ..translate(w)
      ..scale(-1.0, 1.0);
    return path.transform(matrix.storage);
  }

  @override
  bool shouldReclip(covariant _BlobClipper oldClipper) =>
      oldClipper.mirror != mirror;
}

class _WordCard extends StatelessWidget {
  const _WordCard({
    required this.word,
    required this.badge,
    required this.token,
    required this.width,
    required this.height,
    required this.flip,
    required this.onTap,
    this.onRemove,
  });

  final Word word;
  final String badge;
  final String token;
  final double width;
  final double height;
  final bool flip;
  final VoidCallback onTap;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final origin = word.origin.isEmpty ? 'Saved word' : word.origin;
    final slot =
        'saved_words.SavedWordsScreen.token.${word.key.isEmpty ? word.word : word.key}';
    final art = libraryCardArt(word, token);
    final own = art != token;

    return Semantics(
      button: true,
      label: 'Play ${word.word}',
      child: GestureDetector(
        onTap: onTap,
        onLongPress: onRemove,
        child: SizedBox(
          width: width,
          height: height,
          child: ClipPath(
            clipper: _BlobClipper(mirror: flip),
            child: Stack(
              fit: StackFit.expand,
              children: [
                const ColoredBox(color: Color(0xFFF7F7F7)),
                Positioned(
                  top: height * 0.07,
                  left: 0,
                  right: 0,
                  bottom: -height * 0.04,
                  child: EditableImage.asset(
                    art,
                    slot: slot,
                    // Bind the word only when its own picture is the one on
                    // the card, so a blocked store mark cannot swap back in.
                    word: own ? word.word : null,
                    fit: BoxFit.cover,
                    alignment: Alignment.topCenter,
                    cacheWidth: 420,
                  ),
                ),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0x00000000),
                        Color(0x00000000),
                        Color(0x66000000),
                      ],
                      stops: [0, 0.52, 1],
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    width * 0.10,
                    height * 0.038,
                    width * 0.10,
                    height * 0.34,
                  ),
                  child: Column(
                    children: [
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: width * 0.08,
                          vertical: height * 0.012,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xA38E8E93),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          badge,
                          style: _type(
                            width * 0.072,
                            FontWeight.w400,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        origin,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: _type(
                          width * 0.072,
                          FontWeight.w300,
                          color: const Color(0xE6FFFFFF),
                        ),
                      ),
                      SizedBox(height: height * 0.012),
                      Text(
                        word.word,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: _type(
                          width * 0.132,
                          FontWeight.w400,
                          color: Colors.white,
                          spacing: -0.6,
                          height: 1.0,
                        ),
                      ),
                    ],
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
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  const IconlyIcon(
                    Icons.play_arrow_rounded,
                    color: _kInk,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Play ${word.word}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _type(16, FontWeight.w500, color: _kInk),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
