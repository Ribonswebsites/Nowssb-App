/// Weather — Profile entry opens this page, matched to Instagram DIQzR8wgarb:
/// a moving diorama behind a frosted glass panel, thin temperature, three
/// forecast cards, the globe feed, and the four-button dock.
///
/// The feed sets a practice routine from the live weather and recommends
/// words the user already owns. No health claims.
library;

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../data/app_haptics.dart';
import '../../data/content.dart';
import '../../data/entitlements.dart';
import '../../data/models.dart';
import '../../features/routine/routine_store.dart';
import '../../features/weather/weather_service.dart';
import '../practice_player.dart';

const _cream = Color(0xFFF4F1E8);
const _ink = Color(0xFFF7F4EC);

class WeatherScreen extends StatefulWidget {
  const WeatherScreen({super.key});

  @override
  State<WeatherScreen> createState() => _WeatherScreenState();
}

class _WeatherScreenState extends State<WeatherScreen> {
  WeatherNow _now = WeatherService.fallback;
  WeatherMood? _previewMood;
  int _scene = 0;
  bool _applied = false;
  bool _auto = false;
  VideoPlayerController? _video;
  int _videoScene = -1;

  WeatherMood get _mood => _previewMood ?? _now.mood;

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    final auto = await WeatherService.instance.autoSync();
    final now = await WeatherService.instance.load();
    if (!mounted) return;
    setState(() {
      _now = now;
      _auto = auto;
      _scene = _sceneFor(now.mood);
    });
    unawaited(_playScene(_scene));
    if (auto) {
      await _applyRoutine(silent: true);
    }
  }

  int _sceneFor(WeatherMood m) {
    switch (m) {
      case WeatherMood.clear:
      case WeatherMood.wind:
        return 1;
      case WeatherMood.night:
      case WeatherMood.snow:
        return 2;
      case WeatherMood.cloudy:
      case WeatherMood.rain:
      case WeatherMood.storm:
        return 0;
    }
  }

  Future<void> _playScene(int scene) async {
    final inTest = WidgetsBinding.instance.runtimeType.toString().contains('TestWidgetsFlutterBinding');
    if (inTest) return;
    if (_videoScene == scene && _video != null) return;
    final old = _video;
    _video = null;
    _videoScene = scene;
    if (old != null) unawaited(old.dispose());
    try {
      final c = VideoPlayerController.asset(
        'assets/weather/bg_${scene + 1}.mp4',
        videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
      );
      await c.initialize();
      await c.setVolume(0);
      await c.setLooping(true);
      await c.play();
      if (!mounted || _videoScene != scene) {
        await c.dispose();
        return;
      }
      setState(() => _video = c);
    } catch (_) {}
  }

  @override
  void dispose() {
    final c = _video;
    _video = null;
    if (c != null) unawaited(c.dispose());
    super.dispose();
  }

  List<Word> get _owned {
    final lib = ContentStore.instance.library;
    return [
      for (final w in lib)
        if (Entitlements.instance.canOpenWord(w)) w,
    ];
  }

  List<Word> get _recommended {
    final owned = _owned;
    if (owned.isEmpty) return const [];
    final keys = _moodKeys(_mood);
    int score(Word w) {
      final hay = '${w.word} ${w.categories.join(' ')} ${w.time} ${w.meaning}'.toLowerCase();
      var s = 0;
      for (final k in keys) {
        if (hay.contains(k)) s += 3;
      }
      return s;
    }
    final ranked = [...owned]..sort((a, b) {
      final d = score(b).compareTo(score(a));
      if (d != 0) return d;
      return a.word.compareTo(b.word);
    });
    // Rotate by mood so switching conditions changes the set even when
    // categories do not match.
    final shift = _mood.index % ranked.length;
    final rotated = [...ranked.sublist(shift), ...ranked.sublist(0, shift)];
    return rotated.take(4).toList();
  }

  List<String> _moodKeys(WeatherMood m) {
    switch (m) {
      case WeatherMood.clear:
        return ['sun', 'day', 'light', 'open', 'morning'];
      case WeatherMood.cloudy:
        return ['cloud', 'soft', 'quiet', 'grey'];
      case WeatherMood.rain:
        return ['rain', 'water', 'drop', 'evening'];
      case WeatherMood.storm:
        return ['storm', 'deep', 'low', 'thunder'];
      case WeatherMood.snow:
        return ['snow', 'cold', 'still', 'winter'];
      case WeatherMood.wind:
        return ['wind', 'air', 'breath', 'flow'];
      case WeatherMood.night:
        return ['night', 'moon', 'evening', 'dark'];
    }
  }

  _RoutinePlan get _plan {
    switch (_mood) {
      case WeatherMood.clear:
        return const _RoutinePlan('Clear-day practice', 7 * 60, 6, 'Morning, 6 min');
      case WeatherMood.cloudy:
        return const _RoutinePlan('Cloudy-day practice', 16 * 60, 8, 'Afternoon, 8 min');
      case WeatherMood.rain:
        return const _RoutinePlan('Rain practice', 19 * 60, 10, 'Evening, 10 min');
      case WeatherMood.storm:
        return const _RoutinePlan('Storm practice', 18 * 60, 12, 'Early evening, 12 min');
      case WeatherMood.snow:
        return const _RoutinePlan('Snow practice', 20 * 60, 8, 'Night, 8 min');
      case WeatherMood.wind:
        return const _RoutinePlan('Windy-day practice', 12 * 60, 7, 'Midday, 7 min');
      case WeatherMood.night:
        return const _RoutinePlan('Night practice', 21 * 60, 9, 'Night, 9 min');
    }
  }

  String get _feedLine {
    final plan = _plan;
    final words = _recommended;
    final w = words.isEmpty ? 'your saved practice' : words.first.word;
    switch (_mood) {
      case WeatherMood.clear:
        return 'Clear skies now. ${plan.when} with $w.';
      case WeatherMood.cloudy:
        return 'Cloud cover today. ${plan.when} with $w.';
      case WeatherMood.rain:
        return 'Rain outside. ${plan.when} with $w.';
      case WeatherMood.storm:
        return 'Storm expected. ${plan.when} with $w.';
      case WeatherMood.snow:
        return 'Snow today. ${plan.when} with $w.';
      case WeatherMood.wind:
        return 'Windy outside. ${plan.when} with $w.';
      case WeatherMood.night:
        return 'Clear night. ${plan.when} with $w.';
    }
  }

  Future<void> _applyRoutine({bool silent = false}) async {
    final plan = _plan;
    final words = _recommended;
    final items = <RoutineItem>[
      for (final w in words)
        RoutineItem(
          wordKey: w.key,
          word: w.word,
          minutes: (plan.minutes / (words.isEmpty ? 1 : words.length)).round().clamp(1, 60),
        ),
    ];
    await RoutineStore.instance.start();
    await RoutineStore.instance.save(Routine(
      id: 'weather_routine',
      name: plan.name,
      items: items,
      minuteOfDay: plan.minuteOfDay,
    ));
    if (!mounted) return;
    setState(() => _applied = true);
    if (!silent) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Applied ${plan.name} to My routine'),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _openWord(Word w) {
    AppHaptics.light();
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => PracticePlayerScreen(words: [w], title: w.word, showIntro: false),
    ));
  }

  Future<void> _openPlan() async {
    AppHaptics.light();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black54,
      builder: (ctx) => _PlanSheet(
        plan: _plan,
        words: _recommended,
        applied: _applied,
        auto: _auto,
        moodLabel: _now.condition,
        onApply: () async {
          await _applyRoutine();
          if (ctx.mounted) Navigator.of(ctx).pop();
        },
        onAuto: (v) async {
          await WeatherService.instance.setAutoSync(v);
          if (mounted) setState(() => _auto = v);
          if (v) await _applyRoutine(silent: true);
        },
        onWord: (w) {
          Navigator.of(ctx).pop();
          _openWord(w);
        },
        onPreview: (m) {
          setState(() {
            _previewMood = m;
            _applied = false;
            _scene = _sceneFor(m);
          });
          unawaited(_playScene(_scene));
        },
      ),
    );
  }

  Future<void> _pickCity() async {
    AppHaptics.selection();
    final picked = await showModalBottomSheet<WeatherPlace>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black54,
      builder: (_) => const _CitySheet(),
    );
    if (picked == null) return;
    await WeatherService.instance.savePlace(picked);
    WeatherService.debugNow = null;
    final now = await WeatherService.instance.load();
    if (!mounted) return;
    setState(() {
      _now = now;
      _previewMood = null;
      _applied = false;
      _scene = _sceneFor(now.mood);
    });
    unawaited(_playScene(_scene));
  }

  void _setScene(int scene) {
    AppHaptics.selection();
    setState(() => _scene = scene);
    unawaited(_playScene(scene));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF6E736C),
      body: LayoutBuilder(builder: (context, box) {
        final sw = box.maxWidth;
        final sh = box.maxHeight;
        // Tall asset is 720 x 1600, with the 720 x 900 reference frame
        // starting at y = 350. Cover the phone so the diorama fills it.
        const tallW = 720.0;
        const tallH = 1600.0;
        const frameTop = 350.0;
        final scale = (sw / tallW) > (sh / tallH) ? sw / tallW : sh / tallH;
        final ox = (sw - tallW * scale) / 2;
        final oy = (sh - tallH * scale) / 2;
        return Stack(
          fit: StackFit.expand,
          children: [
            _backdrop(),
            Positioned(
              left: ox,
              top: oy + frameTop * scale,
              width: 720 * scale,
              height: 900 * scale,
              child: FittedBox(
                fit: BoxFit.fill,
                child: SizedBox(
                  width: 720,
                  height: 900,
                  child: _stage(),
                ),
              ),
            ),
          ],
        );
      }),
    );
  }

  Widget _backdrop() {
    final poster = 'assets/weather/bg_${_scene + 1}.jpg';
    final v = _video;
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(poster, fit: BoxFit.cover),
        if (v != null && v.value.isInitialized)
          FittedBox(
            fit: BoxFit.cover,
            child: SizedBox(
              width: v.value.size.width,
              height: v.value.size.height,
              child: VideoPlayer(v),
            ),
          ),
      ],
    );
  }

  Widget _stage() {
    final temp = _now.tempC.round();
    final city = _now.city;
    return Stack(
      children: [
        // header
        const Positioned(
          left: 118,
          top: 158,
          child: CustomPaint(size: Size(46, 52), painter: _MarkPainter()),
        ),
        const Positioned(
          left: 250,
          top: 168,
          width: 220,
          child: Text(
            'Weather',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Inter',
              fontWeight: FontWeight.w300,
              fontSize: 28,
              color: _cream,
              letterSpacing: 0.2,
            ),
          ),
        ),
        Positioned(
          left: 500,
          top: 166,
          child: GestureDetector(
            key: const ValueKey('weather-home'),
            onTap: () {
              AppHaptics.selection();
              Navigator.of(context).maybePop();
            },
            child: const Icon(Icons.home_outlined, color: _cream, size: 30),
          ),
        ),
        Positioned(
          left: 548,
          top: 150,
          child: ClipOval(
            child: Image.asset('assets/weather/avatar.png', width: 68, height: 68, fit: BoxFit.cover),
          ),
        ),
        // temperature
        Positioned(
          left: 160,
          top: 348,
          width: 400,
          child: Text(
            '$temp',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontWeight: FontWeight.w200,
              fontSize: 118,
              height: 0.9,
              color: _ink,
            ),
          ),
        ),
        Positioned(
          left: 120,
          top: 468,
          width: 480,
          child: GestureDetector(
            onTap: _openPlan,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(_moodIcon(_mood), color: _cream, size: 22),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    '${_conditionLine()} until ${_until()}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w300,
                      fontSize: 20,
                      color: _cream,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                GestureDetector(
                  key: const ValueKey('weather-plus'),
                  onTap: _openPlan,
                  child: const Icon(Icons.add, color: _cream, size: 22),
                ),
              ],
            ),
          ),
        ),
        // three cards
        Positioned(
          left: 108,
          top: 512,
          width: 168,
          height: 140,
          child: _glassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Today's Forecast", style: _cardTitle),
                const SizedBox(height: 4),
                const CustomPaint(size: Size(46, 40), painter: _BubblesPainter()),
                const SizedBox(height: 2),
                GestureDetector(
                  key: const ValueKey('weather-city'),
                  onTap: _pickCity,
                  child: Row(
                    children: [
                      const Icon(Icons.near_me, size: 11, color: _cream),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          city,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontFamily: 'Inter', fontSize: 12, color: _cream),
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                Text(
                  _hourLabels(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontFamily: 'Inter', fontSize: 10, color: Color(0xCCF4F1E8)),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          left: 284,
          top: 512,
          width: 168,
          height: 140,
          child: _glassCard(
            child: Column(
              children: [
                const Text('Wind / Air Quality', style: _cardTitle),
                const Spacer(),
                const Icon(Icons.air, color: _cream, size: 28),
                const Spacer(),
                Text(
                  '${_now.windKmh.round()} km/h',
                  style: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w300, fontSize: 20, color: _ink),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          left: 460,
          top: 512,
          width: 156,
          height: 140,
          child: _glassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('UV Index', style: _cardTitle),
                const Spacer(),
                CustomPaint(size: const Size(120, 36), painter: _UvPainter(_now.uv)),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    _now.uv.toStringAsFixed(1),
                    style: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w300, fontSize: 16, color: _cream),
                  ),
                ),
              ],
            ),
          ),
        ),
        // feed
        Positioned(
          left: 118,
          top: 656,
          width: 484,
          height: 92,
          child: GestureDetector(
            key: const ValueKey('weather-feed'),
            onTap: _openPlan,
            child: Row(
              children: [
                Image.asset('assets/weather/globe.png', width: 78, height: 78),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'Personalized Weather Feed',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontFamily: 'Inter', fontSize: 13, color: Color(0xDDF4F1E8)),
                      ),
                      const SizedBox(height: 4),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: SizedBox(
                          width: 360,
                          child: Text(
                            _feedLine,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontWeight: FontWeight.w400,
                              fontSize: 18,
                              height: 1.15,
                              color: _ink,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        // dock hit targets over the baked dock
        Positioned(
          left: 236,
          top: 778,
          width: 62,
          height: 62,
          child: GestureDetector(
            key: const ValueKey('weather-dock-sun'),
            behavior: HitTestBehavior.opaque,
            onTap: () => _setScene(0),
          ),
        ),
        Positioned(
          left: 300,
          top: 778,
          width: 58,
          height: 62,
          child: GestureDetector(
            key: const ValueKey('weather-dock-moon'),
            behavior: HitTestBehavior.opaque,
            onTap: () => _setScene(2),
          ),
        ),
        Positioned(
          left: 368,
          top: 778,
          width: 58,
          height: 62,
          child: GestureDetector(
            key: const ValueKey('weather-dock-sliders'),
            behavior: HitTestBehavior.opaque,
            onTap: _openPlan,
          ),
        ),
        Positioned(
          left: 430,
          top: 778,
          width: 62,
          height: 62,
          child: GestureDetector(
            key: const ValueKey('weather-dock-mic'),
            behavior: HitTestBehavior.opaque,
            onTap: () {
              final words = _recommended;
              if (words.isEmpty) {
                _openPlan();
              } else {
                _openWord(words.first);
              }
            },
          ),
        ),
        // vertical slider, drawn over the faint ghost
        Positioned(
          left: 528,
          top: 292,
          width: 62,
          height: 148,
          child: _LevelSlider(
            value: (_scene / 2).clamp(0.0, 1.0),
            onChanged: (v) {
              final s = v < 0.33 ? 0 : (v < 0.66 ? 1 : 2);
              if (s != _scene) _setScene(s);
            },
          ),
        ),
      ],
    );
  }

  String _conditionLine() {
    switch (_mood) {
      case WeatherMood.storm:
        return 'Storm expected';
      case WeatherMood.rain:
        return 'Rain expected';
      case WeatherMood.snow:
        return 'Snow expected';
      case WeatherMood.cloudy:
        return 'Clouds expected';
      case WeatherMood.wind:
        return 'Wind expected';
      case WeatherMood.night:
        return 'Clear night';
      case WeatherMood.clear:
        return 'Clear skies';
    }
  }

  String _until() {
    final h = DateTime.now().hour + 3;
    final hh = (h % 24).toString().padLeft(2, '0');
    return '$hh:00';
  }

  String _hourLabels() {
    if (_now.hourlyHours.length >= 3) {
      return _now.hourlyHours.take(3).map(_fmtHour).join('   ');
    }
    return '3PM    6PM    9PM';
  }

  String _fmtHour(int h) {
    final ap = h >= 12 ? 'PM' : 'AM';
    final hr = h % 12 == 0 ? 12 : h % 12;
    return '$hr$ap';
  }

  IconData _moodIcon(WeatherMood m) {
    switch (m) {
      case WeatherMood.clear:
        return Icons.wb_sunny_outlined;
      case WeatherMood.night:
        return Icons.nightlight_round;
      case WeatherMood.rain:
      case WeatherMood.storm:
        return Icons.thunderstorm_outlined;
      case WeatherMood.snow:
        return Icons.ac_unit;
      case WeatherMood.wind:
        return Icons.air;
      case WeatherMood.cloudy:
        return Icons.cloud_outlined;
    }
  }

  Widget _glassCard({required Widget child}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 10, 8),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.015),
            borderRadius: BorderRadius.circular(22),
          ),
          child: child,
        ),
      ),
    );
  }
}

const _cardTitle = TextStyle(
  fontFamily: 'Inter',
  fontWeight: FontWeight.w400,
  fontSize: 12,
  color: _cream,
);

class _RoutinePlan {
  const _RoutinePlan(this.name, this.minuteOfDay, this.minutes, this.when);
  final String name;
  final int minuteOfDay;
  final int minutes;
  final String when;
}

class _UvPainter extends CustomPainter {
  _UvPainter(this.uv);
  final double uv;
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xEEF4F1E8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    final path = Path()
      ..moveTo(0, size.height * 0.7)
      ..cubicTo(size.width * 0.2, size.height * 0.15, size.width * 0.32, size.height * 0.9, size.width * 0.5, size.height * 0.45)
      ..cubicTo(size.width * 0.66, size.height * 0.05, size.width * 0.78, size.height * 0.2, size.width, size.height * 0.35);
    canvas.drawPath(path, p);
    final x = (uv / 11).clamp(0.05, 0.95) * size.width;
    final glow = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFB6F26A), Color(0x00B6F26A)],
      ).createShader(Rect.fromLTWH(x - 3, 0, 6, size.height));
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x - 2.5, 2, 5, size.height - 4), const Radius.circular(3)), glow);
    final tick = Paint()
      ..color = const Color(0x99F4F1E8)
      ..strokeWidth = 1.2;
    for (var i = 0; i < 6; i++) {
      final tx = 8.0 + i * (size.width - 16) / 5;
      canvas.drawLine(Offset(tx, size.height - 2), Offset(tx, size.height - 8), tick);
    }
  }

  @override
  bool shouldRepaint(covariant _UvPainter old) => old.uv != uv;
}

class _LevelSlider extends StatelessWidget {
  const _LevelSlider({required this.value, required this.onChanged});
  final double value;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: const ValueKey('weather-level'),
      onVerticalDragUpdate: (d) {
        final box = context.findRenderObject() as RenderBox?;
        if (box == null) return;
        final local = box.globalToLocal(d.globalPosition);
        onChanged((1 - local.dy / box.size.height).clamp(0.0, 1.0));
      },
      child: CustomPaint(painter: _LevelPainter(value)),
    );
  }
}

class _LevelPainter extends CustomPainter {
  _LevelPainter(this.value);
  final double value;
  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(size.width / 2));
    canvas.drawRRect(
      r,
      Paint()..color = const Color(0x33101410),
    );
    canvas.drawRRect(
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = const Color(0xCCF4F1E8),
    );
    final tick = Paint()
      ..color = const Color(0xBBF4F1E8)
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 4; i++) {
      final y = size.height * (0.28 + i * 0.15);
      canvas.drawLine(Offset(8, y), Offset(16, y), tick);
      canvas.drawLine(Offset(size.width - 16, y), Offset(size.width - 8, y), tick);
    }
    final y = size.height * (0.72 - value * 0.42);
    final bar = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF7DFFB0), Color(0xFF1E8A62)],
      ).createShader(Rect.fromLTWH(size.width / 2 - 2, y - 22, 4, 44));
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(size.width / 2, y), width: 3.2, height: 46), const Radius.circular(2)),
      bar,
    );
  }

  @override
  bool shouldRepaint(covariant _LevelPainter old) => old.value != value;
}

class _PlanSheet extends StatefulWidget {
  const _PlanSheet({
    required this.plan,
    required this.words,
    required this.applied,
    required this.auto,
    required this.moodLabel,
    required this.onApply,
    required this.onAuto,
    required this.onWord,
    required this.onPreview,
  });

  final _RoutinePlan plan;
  final List<Word> words;
  final bool applied;
  final bool auto;
  final String moodLabel;
  final Future<void> Function() onApply;
  final Future<void> Function(bool) onAuto;
  final void Function(Word) onWord;
  final void Function(WeatherMood) onPreview;

  @override
  State<_PlanSheet> createState() => _PlanSheetState();
}

class _PlanSheetState extends State<_PlanSheet> {
  late bool _auto = widget.auto;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            key: const ValueKey('weather-plan-sheet'),
            constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.78),
            color: const Color(0xE6242822),
            padding: EdgeInsets.fromLTRB(20, 12, 20, 16 + bottom),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(4)),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Weather routine',
                    style: TextStyle(fontFamily: 'Inter', fontSize: 22, fontWeight: FontWeight.w400, color: _cream),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${widget.plan.name} · ${widget.plan.when}',
                    style: const TextStyle(fontFamily: 'Inter', fontSize: 14, color: Color(0xCCF4F1E8)),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final m in WeatherMood.values)
                        GestureDetector(
                          key: ValueKey('weather-mood-${m.name}'),
                          onTap: () {
                            AppHaptics.selection();
                            widget.onPreview(m);
                            Navigator.of(context).pop();
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: Colors.white24),
                            ),
                            child: Text(
                              m.name,
                              style: const TextStyle(fontFamily: 'Inter', fontSize: 13, color: _cream),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Words you own',
                    style: TextStyle(fontFamily: 'Inter', fontSize: 16, color: _cream),
                  ),
                  const SizedBox(height: 8),
                  if (widget.words.isEmpty)
                    const Text(
                      'No owned words yet. Words you unlock show up here.',
                      style: TextStyle(fontFamily: 'Inter', fontSize: 14, color: Color(0xCCF4F1E8)),
                    )
                  else
                    for (final w in widget.words)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: GestureDetector(
                          key: ValueKey('weather-word-${w.key}'),
                          onTap: () => widget.onWord(w),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    w.word,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontFamily: 'Inter', fontSize: 16, color: _ink),
                                  ),
                                ),
                                const Icon(Icons.play_arrow_rounded, color: _cream),
                              ],
                            ),
                          ),
                        ),
                      ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Match my routine to the weather',
                          style: TextStyle(fontFamily: 'Inter', fontSize: 14, color: _cream),
                        ),
                      ),
                      Switch.adaptive(
                        key: const ValueKey('weather-auto'),
                        value: _auto,
                        onChanged: (v) async {
                          AppHaptics.selection();
                          setState(() => _auto = v);
                          await widget.onAuto(v);
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  GestureDetector(
                    key: const ValueKey('weather-apply'),
                    onTap: () {
                      AppHaptics.light();
                      widget.onApply();
                    },
                    child: Container(
                      height: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF4F1E8),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        widget.applied ? 'Applied to my routine' : 'Apply to my routine',
                        style: const TextStyle(fontFamily: 'Inter', fontSize: 16, fontWeight: FontWeight.w500, color: Color(0xFF1C211C)),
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
  }
}

class _CitySheet extends StatefulWidget {
  const _CitySheet();
  @override
  State<_CitySheet> createState() => _CitySheetState();
}

class _CitySheetState extends State<_CitySheet> {
  final _c = TextEditingController();
  List<WeatherPlace> _hits = const [];
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _c.dispose();
    super.dispose();
  }

  void _onChanged(String q) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 280), () async {
      final hits = await WeatherService.instance.search(q);
      if (mounted) setState(() => _hits = hits);
    });
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Container(
        key: const ValueKey('weather-city-sheet'),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        decoration: const BoxDecoration(
          color: Color(0xF2242822),
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 42, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(4))),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('weather-city-field'),
              controller: _c,
              autofocus: true,
              onChanged: _onChanged,
              style: const TextStyle(color: _cream, fontFamily: 'Inter'),
              decoration: InputDecoration(
                hintText: 'Search any city',
                hintStyle: const TextStyle(color: Colors.white54),
                filled: true,
                fillColor: Colors.white10,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 8),
            for (final p in _hits)
              ListTile(
                title: Text(p.name, style: const TextStyle(color: _cream)),
                subtitle: Text(p.country, style: const TextStyle(color: Colors.white60)),
                onTap: () {
                  AppHaptics.selection();
                  Navigator.of(context).pop(p);
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xFFF4F1E8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    final c = Offset(size.width / 2, size.height / 2);
    Path hex(double r, double rot) {
      final path = Path();
      for (var i = 0; i < 6; i++) {
        final a = rot + i * 3.1415926535 / 3;
        final o = Offset(c.dx + r * math.cos(a), c.dy + r * math.sin(a));
        if (i == 0) {
          path.moveTo(o.dx, o.dy);
        } else {
          path.lineTo(o.dx, o.dy);
        }
      }
      path.close();
      return path;
    }
    canvas.drawPath(hex(11, -3.1415926535 / 6), p);
    // outer broken ring of rounded segments
    for (var i = 0; i < 6; i++) {
      final a = -3.1415926535 / 6 + i * 3.1415926535 / 3;
      final mid = Offset(c.dx + 18 * math.cos(a), c.dy + 18 * math.sin(a));
      canvas.save();
      canvas.translate(mid.dx, mid.dy);
      canvas.rotate(a + 3.1415926535 / 2);
      canvas.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(-7, -3.2, 14, 6.4), const Radius.circular(3)),
        p,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _BubblesPainter extends CustomPainter {
  const _BubblesPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xEEF4F1E8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawCircle(const Offset(14, 13), 8.5, p);
    canvas.drawCircle(const Offset(30, 12), 7.5, p);
    canvas.drawCircle(const Offset(22, 27), 9.5, p);
  }
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
