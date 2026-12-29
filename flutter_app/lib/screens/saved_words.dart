/// Saved words — the quick library opened from the clock.
///
/// Rebuilt to the Hims healthcare dashboard language from Instagram
/// DXMmAKnDJK4 (rondesignlab, April 2026): cool studio canvas, a large
/// circular score, thin type, tall rounded product cards, frosted glass
/// controls, and a Next-style play bar. Saved and suggested words stay
/// real library data.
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
import '../data/settings.dart';
import '../theme/grove.dart';
import 'player_settings.dart';
import 'practice_player.dart';

const _kClassicStudio = 'assets/library/classic-studio.jpg';
const _kGroveStudio = 'assets/library/grove-studio.jpg';
const _kTokens = <String>[
  'assets/library/token-butter.jpg',
  'assets/library/token-blue.jpg',
  'assets/library/token-glass.jpg',
  'assets/library/token-sage.jpg',
  'assets/library/token-cream.jpg',
  'assets/library/token-charcoal.jpg',
];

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
  late final AnimationController _motion;

  @override
  void initState() {
    super.initState();
    _motion = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 5200),
    );
    final bindingName = WidgetsBinding.instance.runtimeType.toString();
    if (!bindingName.contains('Test')) {
      _motion.repeat();
    }
    Settings.instance.addListener(_onSettings);
    _load();
  }

  void _onSettings() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    Settings.instance.removeListener(_onSettings);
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
    if (!mounted) return;
    setState(() {
      _saved = saved;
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

  @override
  Widget build(BuildContext context) {
    final grove = groveOn;
    final suggested = _suggested();
    final rows = _rows();
    final ink = grove ? const Color(0xFF173024) : const Color(0xFF1A1A1A);
    final muted = grove ? const Color(0xFF5C6F64) : const Color(0xFF8E8E93);
    final canvas = grove ? const Color(0xFFEFE8DC) : const Color(0xFFF3F3F1);

    return Scaffold(
      backgroundColor: canvas,
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              grove ? _kGroveStudio : _kClassicStudio,
              fit: BoxFit.cover,
              alignment: Alignment.center,
            ),
          ),
          if (grove)
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0x66F7F1E6),
                      Color(0x33F7F1E6),
                      Color(0x99E7DCC8),
                    ],
                  ),
                ),
              ),
            ),
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
                  child: Row(
                    children: [
                      _GlassCircle(
                        icon: Icons.arrow_back_rounded,
                        tooltip: 'Back',
                        grove: grove,
                        onTap: () => Navigator.maybePop(context),
                      ),
                      const Spacer(),
                      _GlassCircle(
                        icon: Icons.schedule_rounded,
                        tooltip: 'Back to the player',
                        grove: grove,
                        onTap: () => Navigator.maybePop(context),
                      ),
                      const SizedBox(width: 10),
                      _GlassCircle(
                        icon: Icons.settings_outlined,
                        tooltip: 'Player settings',
                        grove: grove,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const PlayerSettingsScreen(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 18, 24, 0),
                  child: Column(
                    children: [
                      Text(
                        'Saved words',
                        textAlign: TextAlign.center,
                        style: _type(
                          13,
                          FontWeight.w400,
                          color: muted,
                          spacing: 0.2,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: EditableLabel(
                          'saved_words.SavedWordsScreen',
                          'Library',
                          style: _type(
                            40,
                            FontWeight.w400,
                            color: ink,
                            spacing: -1.2,
                            height: 1.02,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Personalized for you',
                          style: _type(
                            26,
                            FontWeight.w400,
                            color: muted,
                            spacing: -0.6,
                            height: 1.1,
                          ),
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
                        18,
                        18,
                        18,
                        _saved.isNotEmpty ? 28 : 18,
                      ),
                      children: [
                        _ScoreHero(
                          count: _ready ? _saved.length : 0,
                          grove: grove,
                          motion: _motion,
                          ink: ink,
                          muted: muted,
                        ),
                        const SizedBox(height: 22),
                        if (_saved.isNotEmpty) ...[
                          _SectionLabel('SAVED', muted),
                          const SizedBox(height: 12),
                          _WordGrid(
                            words: _saved,
                            saved: true,
                            grove: grove,
                            onOpen: (i) => _openFrom(rows, i),
                          ),
                          const SizedBox(height: 22),
                        ],
                        if (suggested.isNotEmpty) ...[
                          _SectionLabel('SUGGESTED', muted),
                          const SizedBox(height: 12),
                          _WordGrid(
                            words: suggested,
                            saved: false,
                            grove: grove,
                            onOpen: (i) => _openFrom(rows, _saved.length + i),
                          ),
                        ],
                        if (rows.isEmpty && _ready)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              'Words you like in the player appear here.',
                              textAlign: TextAlign.center,
                              style: _type(14, FontWeight.w400, color: muted),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                if (_saved.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
                    child: _PlayBar(
                      word: _saved.first,
                      grove: grove,
                      onTap: () => _open(_saved),
                    ),
                  ),
              ],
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
  const _SectionLabel(this.label, this.color);

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Text(
        label,
        style: _type(12, FontWeight.w500, color: color, spacing: 1.6),
      ),
    );
  }
}

class _GlassCircle extends StatelessWidget {
  const _GlassCircle({
    required this.icon,
    required this.tooltip,
    required this.grove,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final bool grove;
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
          child: ClipOval(
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
              child: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: grove
                      ? const Color(0xCCF7F1E6)
                      : const Color(0xE6FFFFFF),
                  border: Border.all(
                    color: grove
                        ? const Color(0x66FFFFFF)
                        : const Color(0x33FFFFFF),
                  ),
                ),
                alignment: Alignment.center,
                child: IconlyIcon(
                  icon,
                  color: grove ? const Color(0xFF173024) : const Color(0xFF1A1A1A),
                  size: 18,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ScoreHero extends StatelessWidget {
  const _ScoreHero({
    required this.count,
    required this.grove,
    required this.motion,
    required this.ink,
    required this.muted,
  });

  final int count;
  final bool grove;
  final Animation<double> motion;
  final Color ink;
  final Color muted;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: AspectRatio(
          aspectRatio: 1,
          child: AnimatedBuilder(
            animation: motion,
            builder: (context, _) {
              return ClipOval(
                child: BackdropFilter(
                  filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: grove
                          ? const Color(0xB8F4EFE4)
                          : const Color(0xF2F7F7F6),
                      border: Border.all(
                        color: grove
                            ? const Color(0x88FFFFFF)
                            : const Color(0x66FFFFFF),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(28, 36, 22, 28),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Spacer(),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Flexible(
                                flex: 4,
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    '$count',
                                    style: _type(
                                      92,
                                      FontWeight.w300,
                                      color: ink,
                                      height: 0.88,
                                      spacing: -3.2,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                flex: 5,
                                child: SizedBox(
                                  height: 92,
                                  child: CustomPaint(
                                    painter: _WavePainter(
                                      t: motion.value,
                                      grove: grove,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Icon(
                                Icons.arrow_drop_up_rounded,
                                size: 22,
                                color: grove
                                    ? const Color(0xFF3E684C)
                                    : const Color(0xFF3D4CDB),
                              ),
                              Flexible(
                                child: Text(
                                  count == 1
                                      ? '1 word saved'
                                      : '$count words saved',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: _type(
                                    15,
                                    FontWeight.w500,
                                    color: ink,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Padding(
                            padding: const EdgeInsets.only(left: 22),
                            child: Text(
                              count == 0
                                  ? 'Save a word from the player'
                                  : 'Ready to practise',
                              style: _type(13, FontWeight.w400, color: muted),
                            ),
                          ),
                          const Spacer(),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _WavePainter extends CustomPainter {
  _WavePainter({required this.t, required this.grove});

  final double t;
  final bool grove;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.15
      ..color = grove ? const Color(0x665C6F64) : const Color(0x668E8E93);

    for (var w = 0; w < 5; w++) {
      final path = Path();
      final amp = 10.0 + w * 3.2;
      final phase = t * math.pi * 2 + w * 0.55;
      for (var x = 0.0; x <= size.width; x += 2) {
        final nx = x / size.width;
        final y = size.height * 0.52 +
            math.sin(nx * math.pi * 2.2 + phase) * amp * (0.55 + nx * 0.45) +
            math.sin(nx * math.pi * 4.1 - phase * 0.7) * (amp * 0.28);
        if (x == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      canvas.drawPath(path, paint);
    }

    void dot(double nx, double ny, Color color) {
      final c = Offset(size.width * nx, size.height * ny);
      canvas.drawCircle(c, 4.2, Paint()..color = color);
      canvas.drawCircle(
        c,
        4.2,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = Colors.white.withValues(alpha: 0.85),
      );
    }

    final bob = math.sin(t * math.pi * 2) * 0.03;
    dot(0.18, 0.38 + bob, const Color(0xFF7DCEA0));
    dot(0.52, 0.28 - bob, const Color(0xFF5DADE2));
    dot(0.84, 0.68 + bob, const Color(0xFFE07A5F));

  }

  @override
  bool shouldRepaint(covariant _WavePainter oldDelegate) =>
      oldDelegate.t != t || oldDelegate.grove != grove;
}

class _WordGrid extends StatelessWidget {
  const _WordGrid({
    required this.words,
    required this.saved,
    required this.grove,
    required this.onOpen,
  });

  final List<Word> words;
  final bool saved;
  final bool grove;
  final ValueChanged<int> onOpen;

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
            childAspectRatio: 0.72,
          ),
          itemBuilder: (context, i) {
            return _WordCard(
              word: words[i],
              badge: saved ? 'Saved' : 'Suggested',
              grove: grove,
              onTap: () => onOpen(i),
            );
          },
        );
      },
    );
  }
}

class _WordCard extends StatelessWidget {
  const _WordCard({
    required this.word,
    required this.badge,
    required this.grove,
    required this.onTap,
  });

  final Word word;
  final String badge;
  final bool grove;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final origin =
        word.origin.isEmpty ? 'Natural Origin' : word.origin;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 16 * (1 - value)),
            child: child,
          ),
        );
      },
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(36),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(36),
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(40),
                  color: grove
                      ? const Color(0xB8F6F0E4)
                      : const Color(0xF2F6F6F5),
                  border: Border.all(
                    color: grove
                        ? const Color(0x88FFFFFF)
                        : const Color(0x55FFFFFF),
                  ),
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      _tokenFor(word),
                      fit: BoxFit.cover,
                      alignment: Alignment.center,
                    ),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color(0x33FFFFFF),
                            Color(0x00FFFFFF),
                            Color(0xCCF4F4F2),
                          ],
                          stops: [0, 0.45, 1],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Align(
                            alignment: Alignment.center,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: grove
                                    ? const Color(0xCC8A9188)
                                    : const Color(0xCC9A9A9E),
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
                          ),
                          const Spacer(),
                          Text(
                            word.word,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _type(
                              15,
                              FontWeight.w500,
                              color: grove
                                  ? const Color(0xFF3E4A40)
                                  : const Color(0xFF6B6B70),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Padding(
                            padding: const EdgeInsets.only(right: 44),
                            child: Text(
                              origin,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: _type(
                                18,
                                FontWeight.w400,
                                color: grove
                                    ? const Color(0xFF173024)
                                    : const Color(0xFF1A1A1A),
                                spacing: -0.3,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Positioned(
                      right: 12,
                      bottom: 14,
                      child: ClipOval(
                        child: BackdropFilter(
                          filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                          child: Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: grove
                                  ? const Color(0x99D7E4D4)
                                  : const Color(0x99E8EEF2),
                              border: Border.all(
                                color: const Color(0xCCFFFFFF),
                              ),
                            ),
                            alignment: Alignment.center,
                            child: const IconlyIcon(
                              Icons.play_arrow_rounded,
                              color: Color(0xFF1A1A1A),
                              size: 22,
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
        ),
      ),
    );
  }
}

class _PlayBar extends StatelessWidget {
  const _PlayBar({
    required this.word,
    required this.grove,
    required this.onTap,
  });

  final Word word;
  final bool grove;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Material(
          color: grove ? const Color(0xCC5F8D6A) : const Color(0xCC7E93A3),
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              height: 58,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                      ),
                      alignment: Alignment.center,
                      child: const IconlyIcon(
                        Icons.play_arrow_rounded,
                        color: Color(0xFF1A1A1A),
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Play ${word.word}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _type(
                          16,
                          FontWeight.w500,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    Text(
                      '››',
                      style: _type(18, FontWeight.w400, color: Colors.white),
                    ),
                    const SizedBox(width: 16),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
