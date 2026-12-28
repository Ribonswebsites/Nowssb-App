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
import '../../widgets/user_avatar.dart';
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
  int _hourIndex = 0;
  bool _scrubbed = false;
  int? _minutesOverride;
  int? _slotOverride;

  WeatherMood get _mood {
    if (_previewMood != null) return _previewMood!;
    if (_scrubbed) return _moodForHour(_hourIndex);
    return _now.mood;
  }

  int get _hourCount {
    final n = _now.hourlyTemps.length;
    if (n >= 12) return n.clamp(12, 24);
    return 24;
  }

  double _tempAt(int i) {
    final temps = _now.hourlyTemps;
    if (temps.isEmpty) return _now.tempC;
    if (temps.length >= 12) return temps[i.clamp(0, temps.length - 1)];
    // Spread the stored samples across the next day.
    final t = i / 23 * (temps.length - 1);
    final a = t.floor().clamp(0, temps.length - 1);
    final b = (a + 1).clamp(0, temps.length - 1);
    final f = t - a;
    return temps[a] * (1 - f) + temps[b] * f;
  }

  int _clockAt(int i) {
    final hours = _now.hourlyHours;
    if (hours.length >= 12) return hours[i.clamp(0, hours.length - 1)];
    if (hours.isNotEmpty && hours.length < 12) {
      return (hours.first + i) % 24;
    }
    return (DateTime.now().hour + i) % 24;
  }

  int _codeAt(int i) {
    final c = _now.hourlyCodes;
    if (c.length >= 12) return c[i.clamp(0, c.length - 1)];
    return _now.code;
  }

  double _windAt(int i) {
    final w = _now.hourlyWinds;
    if (w.length >= 12) return w[i.clamp(0, w.length - 1)];
    return _now.windKmh;
  }

  double _uvAt(int i) {
    final u = _now.hourlyUv;
    if (u.length >= 12) return u[i.clamp(0, u.length - 1)];
    final day = _isDayAt(i);
    if (!day) return 0;
    return _now.uv;
  }

  bool _isDayAt(int i) {
    final d = _now.hourlyIsDay;
    if (d.length >= 12) return d[i.clamp(0, d.length - 1)];
    final h = _clockAt(i);
    return h >= 6 && h < 18;
  }

  WeatherMood _moodForHour(int i) {
    final code = _codeAt(i);
    final day = _isDayAt(i);
    final wind = _windAt(i);
    if (!day && code <= 2) return WeatherMood.night;
    if (code >= 95) return WeatherMood.storm;
    if ((code >= 71 && code <= 77) || code == 85 || code == 86) return WeatherMood.snow;
    if ((code >= 51 && code <= 67) || (code >= 80 && code <= 82)) return WeatherMood.rain;
    if (wind >= 28) return WeatherMood.wind;
    if (code >= 2) return WeatherMood.cloudy;
    return day ? WeatherMood.clear : WeatherMood.night;
  }

  double get _shownTemp => _scrubbed ? _tempAt(_hourIndex) : _now.tempC;
  double get _shownWind => _scrubbed ? _windAt(_hourIndex) : _now.windKmh;
  double get _shownUv => _scrubbed ? _uvAt(_hourIndex) : _now.uv;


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
    final base = _basePlan;
    if (_minutesOverride == null && _slotOverride == null) return base;
    final mins = _minutesOverride ?? base.minutes;
    final slot = _slotOverride ?? base.minuteOfDay;
    final hh = (slot ~/ 60).toString().padLeft(2, '0');
    final mm = (slot % 60).toString().padLeft(2, '0');
    return _RoutinePlan(base.name, slot, mins, '${hh}:${mm}, ${mins} min');
  }

  _RoutinePlan get _basePlan {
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
        onAdjust: (mins, slot) {
          setState(() {
            _minutesOverride = mins;
            _slotOverride = slot;
            _applied = false;
          });
        },
        onStart: () {
          final words = _recommended;
          if (words.isEmpty) return;
          _openWord(words.first);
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

  void _previewDay() {
    AppHaptics.light();
    var idx = 0;
    for (var i = 0; i < _hourCount; i++) {
      if (_isDayAt(i)) { idx = i; break; }
    }
    setState(() {
      _previewMood = WeatherMood.clear;
      _scrubbed = false;
      _hourIndex = idx;
      _scene = 1;
      _applied = false;
    });
    unawaited(_playScene(1));
  }

  void _previewNight() {
    AppHaptics.light();
    var idx = 0;
    for (var i = 0; i < _hourCount; i++) {
      if (!_isDayAt(i)) { idx = i; break; }
    }
    setState(() {
      _previewMood = WeatherMood.night;
      _scrubbed = false;
      _hourIndex = idx;
      _scene = 2;
      _applied = false;
    });
    unawaited(_playScene(2));
  }

  void _scrubTo(double v) {
    final n = _hourCount;
    final idx = (v.clamp(0.0, 1.0) * (n - 1)).round();
    if (idx == _hourIndex && _scrubbed && _previewMood == null) return;
    final mood = _moodForHour(idx);
    final scene = _sceneFor(mood);
    final changedScene = scene != _scene;
    setState(() {
      _hourIndex = idx;
      _scrubbed = true;
      _previewMood = null;
      _scene = scene;
      _applied = false;
    });
    if (changedScene) unawaited(_playScene(scene));
  }

  Future<void> _openFeed() async {
    AppHaptics.light();
    final words = _recommended;
    if (words.isNotEmpty) {
      _openWord(words.first);
      return;
    }
    await _openPlan();
  }

  Future<void> _openHours() async {
    AppHaptics.selection();
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black54,
      isScrollControlled: true,
      builder: (ctx) {
        final n = _hourCount;
        return Container(
          key: const ValueKey('weather-hours-sheet'),
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.62),
          decoration: const BoxDecoration(
            color: Color(0xF2242822),
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Hourly forecast', style: TextStyle(fontFamily: 'Inter', fontSize: 20, color: _cream)),
              const SizedBox(height: 8),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: n,
                  itemBuilder: (_, i) {
                    final h = _clockAt(i).toString().padLeft(2, '0');
                    return ListTile(
                      key: ValueKey('weather-hour-${i}'),
                      title: Text('${h}:00', style: const TextStyle(color: _cream, fontFamily: 'Inter')),
                      trailing: Text('${_tempAt(i).round()}°', style: const TextStyle(color: _ink, fontFamily: 'Inter', fontSize: 18)),
                      onTap: () {
                        Navigator.of(ctx).pop();
                        _scrubTo(n == 1 ? 0 : i / (n - 1));
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF3E4638),
      body: LayoutBuilder(builder: (context, box) {
        final sw = box.maxWidth;
        final sh = box.maxHeight;
        const dw = 720.0;
        const dh = 900.0;
        // Backdrop assets are 720x1600: the 720x900 diorama sits in the middle,
        // with the sky continued above and the ground continued below.
        // Cover-scaling that tall canvas fills the phone edge to edge.
        const bh = 1600.0;
        const inset = 350.0;
        final bgScale = (sw / dw) > (sh / bh) ? sw / dw : sh / bh;
        final scale = bgScale;
        final ox = (sw - dw * scale) / 2;
        final oy = (sh - bh * scale) / 2 + inset * scale;
        final cardBottom = oy + 768 * scale;
        final dockH = 68.0;
        final bottomPad = MediaQuery.paddingOf(context).bottom;
        var dockTop = cardBottom + 18;
        final maxTop = sh - bottomPad - dockH - 12;
        if (dockTop > maxTop) dockTop = maxTop;
        if (dockTop < cardBottom + 8) dockTop = cardBottom + 8;
        return Stack(
          fit: StackFit.expand,
          children: [
            _backdrop(),
            Positioned(
              left: ox,
              top: oy,
              width: dw * scale,
              height: dh * scale,
              child: FittedBox(
                fit: BoxFit.fill,
                child: SizedBox(
                  width: dw,
                  height: dh,
                  child: _stage(),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: dockTop,
              height: dockH,
              child: Center(child: _dock()),
            ),
          ],
        );
      }),
    );
  }

  Widget _backdrop() {
    final poster = 'assets/weather/bg_${_scene + 1}.jpg';
    final v = _video;
    return ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: [
          SizedBox.expand(
            child: FittedBox(
              fit: BoxFit.cover,
              clipBehavior: Clip.hardEdge,
              child: SizedBox(
                width: 720,
                height: 1600,
                child: Image.asset(poster, fit: BoxFit.cover),
              ),
            ),
          ),
          if (v != null && v.value.isInitialized)
            AnimatedOpacity(
              opacity: 1,
              duration: const Duration(milliseconds: 420),
              child: SizedBox.expand(
                child: FittedBox(
                  fit: BoxFit.cover,
                  clipBehavior: Clip.hardEdge,
                  child: SizedBox(
                    width: v.value.size.width == 0 ? 720 : v.value.size.width,
                    height: v.value.size.height == 0 ? 1600 : v.value.size.height,
                    child: VideoPlayer(v),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _stage() {
    final temp = _shownTemp.round();
    final city = _now.city;
    return Stack(
      children: [
        // header
        Positioned(
          left: 118,
          top: 158,
          child: GestureDetector(
            key: const ValueKey('weather-mark'),
            onTap: _openPlan,
            child: const CustomPaint(size: Size(46, 52), painter: _MarkPainter()),
          ),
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
        const Positioned(
          left: 552,
          top: 154,
          child: UserAvatar(size: 36, openProfile: true),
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
                    _scrubbed ? '${_conditionLine()} at ${_clockAt(_hourIndex).toString().padLeft(2, '0')}:00' : '${_conditionLine()} until ${_until()}',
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
                  onTap: _pickCity,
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
          child: GestureDetector(
            key: const ValueKey('weather-forecast'),
            onTap: _openHours,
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
                  '${_shownWind.round()} km/h',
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
                CustomPaint(size: const Size(120, 36), painter: _UvPainter(_shownUv)),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    _shownUv.toStringAsFixed(1),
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
            behavior: HitTestBehavior.opaque,
            onTap: _openFeed,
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
        // vertical hourly slider
        Positioned(
          left: 528,
          top: 292,
          width: 62,
          height: 148,
          child: _LevelSlider(
            value: _hourCount <= 1 ? 0 : _hourIndex / (_hourCount - 1),
            onChanged: _scrubTo,
          ),
        ),
      ],
    );
  }

  Widget _dock() {
    Widget btn(String key, IconData icon, VoidCallback onTap, bool active) {
      return GestureDetector(
        key: ValueKey(key),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 52,
          height: 52,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: active ? const Color(0xCCE7D7A1) : const Color(0x66343A32),
            border: Border.all(color: const Color(0x66F4F1E8)),
          ),
          child: Icon(icon, color: active ? const Color(0xFF2A2E24) : _cream, size: 24),
        ),
      );
    }

    final dayOn = _previewMood == WeatherMood.clear || (!_scrubbed && _previewMood == null && _scene == 1);
    final nightOn = _previewMood == WeatherMood.night || _scene == 2 && _previewMood == WeatherMood.night;
    return ClipRRect(
      borderRadius: BorderRadius.circular(40),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          key: const ValueKey('weather-dock'),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0x99141812),
            borderRadius: BorderRadius.circular(40),
            border: Border.all(color: const Color(0x88F4F1E8), width: 1.2),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              btn('weather-dock-sun', Icons.wb_sunny_outlined, _previewDay, _previewMood == WeatherMood.clear),
              btn('weather-dock-moon', Icons.nightlight_round, _previewNight, _previewMood == WeatherMood.night),
              btn('weather-dock-sliders', Icons.tune_rounded, _openPlan, false),
              btn('weather-dock-mic', Icons.location_on_outlined, _pickCity, false),
            ],
          ),
        ),
      ),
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
    void scrub(Offset global) {
      final box = context.findRenderObject() as RenderBox?;
      if (box == null || box.size.height <= 0) return;
      final local = box.globalToLocal(global);
      onChanged((local.dy / box.size.height).clamp(0.0, 1.0));
    }
    return GestureDetector(
      key: const ValueKey('weather-level'),
      behavior: HitTestBehavior.opaque,
      onTapDown: (d) => scrub(d.globalPosition),
      onVerticalDragStart: (d) => scrub(d.globalPosition),
      onVerticalDragUpdate: (d) => scrub(d.globalPosition),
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
    final y = size.height * (0.12 + value * 0.76);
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
    required this.onAdjust,
    required this.onStart,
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
  final void Function(int minutes, int slot) onAdjust;
  final VoidCallback onStart;

  @override
  State<_PlanSheet> createState() => _PlanSheetState();
}

class _PlanSheetState extends State<_PlanSheet> {
  late bool _auto = widget.auto;
  late int _minutes = widget.plan.minutes;
  late int _slot = widget.plan.minuteOfDay;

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
                  const SizedBox(height: 12),
                  Text(
                    'Practice length: ${_minutes} min',
                    style: const TextStyle(fontFamily: 'Inter', fontSize: 14, color: _cream),
                  ),
                  Slider(
                    key: const ValueKey('weather-minutes'),
                    min: 3,
                    max: 20,
                    divisions: 17,
                    value: _minutes.clamp(3, 20).toDouble(),
                    activeColor: const Color(0xFFB6F26A),
                    onChanged: (v) {
                      setState(() => _minutes = v.round());
                      widget.onAdjust(_minutes, _slot);
                    },
                  ),
                  Text(
                    'Starts at ${(_slot ~/ 60).toString().padLeft(2, '0')}:${(_slot % 60).toString().padLeft(2, '0')}',
                    style: const TextStyle(fontFamily: 'Inter', fontSize: 14, color: _cream),
                  ),
                  Slider(
                    key: const ValueKey('weather-slot'),
                    min: 5 * 60,
                    max: 22 * 60,
                    divisions: 34,
                    value: _slot.clamp(5 * 60, 22 * 60).toDouble(),
                    activeColor: const Color(0xFFB6F26A),
                    onChanged: (v) {
                      setState(() => _slot = (v / 30).round() * 30);
                      widget.onAdjust(_minutes, _slot);
                    },
                  ),
                  const SizedBox(height: 8),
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
                  if (widget.words.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: GestureDetector(
                        key: const ValueKey('weather-start'),
                        onTap: () {
                          Navigator.of(context).pop();
                          widget.onStart();
                        },
                        child: Container(
                          height: 44,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: const Color(0xCCF4F1E8)),
                          ),
                          child: const Text('Start practice', style: TextStyle(fontFamily: 'Inter', fontSize: 16, color: _cream)),
                        ),
                      ),
                    ),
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
