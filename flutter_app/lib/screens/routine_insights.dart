/// Practice insights — luminous cyan-to-magenta liquid-glass analytics view
/// paired with My routine (DfC0TsDjKeX slides 4–7).
library;

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/app_haptics.dart';
import '../data/settings.dart';
import '../theme/grove.dart';
import '../data/practice_progress.dart';
import '../features/routine/routine_store.dart';

class RoutineInsightsScreen extends StatefulWidget {
  const RoutineInsightsScreen({super.key, this.initialRoutineId});

  final String? initialRoutineId;

  @override
  State<RoutineInsightsScreen> createState() => _RoutineInsightsScreenState();
}

class _RoutineInsightsScreenState extends State<RoutineInsightsScreen> {
  final _store = RoutineStore.instance;
  final _progress = PracticeProgress.instance;
  String? _routineId;
  bool _cardVisible = true;

  @override
  void initState() {
    super.initState();
    _routineId = widget.initialRoutineId;
    _store.addListener(_changed);
    _progress.addListener(_changed);
  }

  @override
  void dispose() {
    _store.removeListener(_changed);
    _progress.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  Routine? get _selected {
    final list = _store.routines;
    if (list.isEmpty) return null;
    return (_routineId == null ? null : _store.byId(_routineId!)) ?? list.first;
  }

  void _cycleRoutine() {
    final list = _store.routines;
    if (list.length < 2) return;
    AppHaptics.selection();
    final cur = list.indexWhere((r) => r.id == _selected?.id);
    final next = list[(cur + 1) % list.length];
    setState(() {
      _routineId = next.id;
      _cardVisible = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Settings.instance,
      builder: (context, _) => _page(context),
    );
  }

  Widget _page(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    final r = _selected;
    final weeklyMins = r == null
        ? _progress.totalMinutes
        : r.totalMinutes * math.max(1, r.days.length);
    final consistency = _progress.weekConsistencyPercent;
    final streak = _progress.streak;
    final totalSessions = _progress.totalSessions;
    final totalMins = _progress.totalMinutes;
    final dailyAvg = r?.totalMinutes ?? (totalSessions == 0 ? 0 : (totalMins / math.max(1, totalSessions)).round());
    final heroGrowth = consistency > 0 ? '+$consistency%' : '+${math.min(100, math.max(12, weeklyMins))}%';
    final ink = groveOn ? kGroveInk : Colors.white;
    final soft = groveOn ? kGroveDeep : Colors.white.withValues(alpha: 0.68);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: groveOn ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: groveOn ? const Color(0xFFF7F6F2) : const Color(0xFF0A1130),
        body: Stack(
          fit: StackFit.expand,
          children: [
            if (groveOn) ...[
              const Positioned.fill(child: ColoredBox(color: Color(0xFFF7F6F2))),
              const Positioned.fill(child: SculptTreeBackdrop()),
              const Positioned.fill(child: GroveCornerFoliage()),
            ] else
              const Positioned.fill(child: CustomPaint(painter: _InsightsAuraPainter())),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: constraints.maxHeight),
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(20, 12, 20, math.max(18.0, pad.bottom * 0.25 + 14)),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                _GlassCircleBtn(
                                  key: const ValueKey('insights-back'),
                                  fill: groveOn ? kGroveSage : Colors.white.withValues(alpha: 0.14),
                                  icon: Icons.arrow_back_rounded,
                                  iconColor: groveOn ? kGroveCream : Colors.white,
                                  onTap: () => Navigator.of(context).maybePop(),
                                ),
                                Expanded(
                                  child: Text(
                                    'Practice Insights',
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontFamily: 'Inter',
                                      color: ink,
                                      fontSize: 17,
                                      fontWeight: FontWeight.w400,
                                      letterSpacing: -0.2,
                                    ),
                                  ),
                                ),
                                _GlassCircleBtn(
                                  key: const ValueKey('insights-cycle'),
                                  fill: Colors.white,
                                  icon: Icons.segment_rounded,
                                  iconColor: const Color(0xFF111114),
                                  onTap: _cycleRoutine,
                                ),
                              ],
                            ),
                            const SizedBox(height: 22),
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'CONSISTENCY',
                                        style: TextStyle(
                                          fontFamily: 'Inter',
                                          color: soft,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w400,
                                          letterSpacing: 0.6,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        crossAxisAlignment: CrossAxisAlignment.baseline,
                                        textBaseline: TextBaseline.alphabetic,
                                        children: [
                                          Text(
                                            '$consistency',
                                            style: TextStyle(
                                              fontFamily: 'Inter',
                                              color: ink,
                                              fontSize: 28,
                                              fontWeight: FontWeight.w300,
                                              letterSpacing: -0.8,
                                            ),
                                          ),
                                          const SizedBox(width: 3),
                                          Text(
                                            '%',
                                            style: TextStyle(
                                              fontFamily: 'Inter',
                                              color: groveOn ? kGroveDeep : Colors.white.withValues(alpha: 0.72),
                                              fontSize: 13,
                                              fontWeight: FontWeight.w300,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  width: 46,
                                  height: 46,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: groveOn ? kGroveSage : Colors.white.withValues(alpha: 0.14),
                                    border: Border.all(color: groveOn ? const Color(0x66EBE5B9) : Colors.white.withValues(alpha: 0.45), width: 1),
                                  ),
                                  child: Center(
                                    child: Icon(Icons.auto_awesome_rounded, color: groveOn ? kGroveCream : Colors.white, size: 18),
                                  ),
                                ),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        'STREAK',
                                        style: TextStyle(
                                          fontFamily: 'Inter',
                                          color: soft,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w400,
                                          letterSpacing: 0.6,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.end,
                                        crossAxisAlignment: CrossAxisAlignment.baseline,
                                        textBaseline: TextBaseline.alphabetic,
                                        children: [
                                          Text(
                                            '$streak',
                                            style: TextStyle(
                                              fontFamily: 'Inter',
                                              color: ink,
                                              fontSize: 28,
                                              fontWeight: FontWeight.w300,
                                              letterSpacing: -0.8,
                                            ),
                                          ),
                                          const SizedBox(width: 3),
                                          Text(
                                            'd',
                                            style: TextStyle(
                                              fontFamily: 'Inter',
                                              color: groveOn ? kGroveDeep : Colors.white.withValues(alpha: 0.72),
                                              fontSize: 13,
                                              fontWeight: FontWeight.w300,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 22),
                            Text(
                              heroGrowth,
                              style: TextStyle(
                                fontFamily: 'Inter',
                                color: ink,
                                fontSize: 44,
                                fontWeight: FontWeight.w200,
                                letterSpacing: 2.2,
                                shadows: [Shadow(color: Color(0x40FFFFFF), blurRadius: 14)],
                              ),
                            ),
                            const SizedBox(height: 16),
                            SizedBox(
                              height: 174,
                              width: double.infinity,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  Positioned.fill(child: CustomPaint(painter: _DottedArcsPainter(grove: groveOn))),
                                  if (_cardVisible)
                                    Transform.rotate(
                                      angle: -0.025,
                                      child: Container(
                                        width: 210,
                                        padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius: BorderRadius.circular(24),
                                          boxShadow: const [
                                            BoxShadow(
                                              color: Color(0x36000000),
                                              blurRadius: 24,
                                              offset: Offset(0, 10),
                                            ),
                                          ],
                                        ),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    '$weeklyMins min',
                                                    style: const TextStyle(
                                                      fontFamily: 'Inter',
                                                      color: Color(0xFF111114),
                                                      fontSize: 30,
                                                      fontWeight: FontWeight.w300,
                                                      letterSpacing: -0.8,
                                                      height: 1.05,
                                                    ),
                                                  ),
                                                ),
                                                GestureDetector(
                                                  onTap: () => setState(() => _cardVisible = false),
                                                  child: const Padding(
                                                    padding: EdgeInsets.all(2),
                                                    child: Icon(Icons.close_rounded, size: 16, color: Color(0xFF666670)),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 8),
                                            Text(
                                              r == null
                                                  ? 'practice minutes\nlogged so far'
                                                  : '${r.name}\npractice per week',
                                              style: const TextStyle(
                                                fontFamily: 'Inter',
                                                color: Color(0xFF6E6E78),
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w300,
                                                height: 1.3,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Monthly Progress',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                color: groveOn ? kGroveInk : Colors.white.withValues(alpha: 0.86),
                                fontSize: 14,
                                fontWeight: FontWeight.w300,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'DAILY AVG',
                                        style: TextStyle(
                                          fontFamily: 'Inter',
                                          color: groveOn ? kGroveDeep : Colors.white.withValues(alpha: 0.65),
                                          fontSize: 11,
                                          fontWeight: FontWeight.w400,
                                          letterSpacing: 0.5,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        '${dailyAvg}m',
                                        style: TextStyle(
                                          fontFamily: 'Inter',
                                          color: ink,
                                          fontSize: 28,
                                          fontWeight: FontWeight.w300,
                                          letterSpacing: -0.6,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Column(
                                  children: [
                                    Icon(Icons.more_horiz_rounded, color: groveOn ? kGroveDeep : Colors.white.withValues(alpha: 0.9), size: 22),
                                    const SizedBox(height: 6),
                                    Text(
                                      '$totalSessions sessions',
                                      style: TextStyle(
                                        fontFamily: 'Inter',
                                        color: groveOn ? kGroveDeep : Colors.white.withValues(alpha: 0.72),
                                        fontSize: 12,
                                        fontWeight: FontWeight.w300,
                                      ),
                                    ),
                                  ],
                                ),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        'TOTAL MIN',
                                        style: TextStyle(
                                          fontFamily: 'Inter',
                                          color: groveOn ? kGroveDeep : Colors.white.withValues(alpha: 0.65),
                                          fontSize: 11,
                                          fontWeight: FontWeight.w400,
                                          letterSpacing: 0.5,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        '${totalMins}m',
                                        style: TextStyle(
                                          fontFamily: 'Inter',
                                          color: ink,
                                          fontSize: 28,
                                          fontWeight: FontWeight.w300,
                                          letterSpacing: -0.6,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 24),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(34),
                              child: BackdropFilter(
                                filter: ui.ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                                child: Container(
                                  height: 62,
                                  padding: const EdgeInsets.symmetric(horizontal: 7),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(34),
                                    color: groveOn ? kGroveSage : Colors.white.withValues(alpha: 0.16),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: GestureDetector(
                                          onTap: _cycleRoutine,
                                          child: Container(
                                            height: 48,
                                            padding: const EdgeInsets.symmetric(horizontal: 16),
                                            decoration: BoxDecoration(
                                              color: Colors.white,
                                              borderRadius: BorderRadius.circular(26),
                                            ),
                                            child: Row(
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    r?.name ?? 'All routines',
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      fontFamily: 'Inter',
                                                      color: Color(0xFF111114),
                                                      fontSize: 14,
                                                      fontWeight: FontWeight.w400,
                                                    ),
                                                  ),
                                                ),
                                                const Icon(Icons.keyboard_arrow_up_rounded, size: 19, color: Color(0xFF111114)),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 14),
                                      Icon(Icons.apps_rounded, color: groveOn ? kGroveCream : Colors.white.withValues(alpha: 0.85), size: 20),
                                      const SizedBox(width: 14),
                                      GestureDetector(
                                        onTap: () => Navigator.of(context).maybePop(),
                                        child: Container(
                                          width: 48,
                                          height: 48,
                                          decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                                          child: const Icon(Icons.close_rounded, color: Color(0xFF111114), size: 20),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GlassCircleBtn extends StatelessWidget {
  const _GlassCircleBtn({
    super.key,
    required this.fill,
    required this.icon,
    required this.iconColor,
    required this.onTap,
  });

  final Color fill;
  final IconData icon;
  final Color iconColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(shape: BoxShape.circle, color: fill),
          child: Icon(icon, color: iconColor, size: 20),
        ),
      );
}

class _InsightsAuraPainter extends CustomPainter {
  const _InsightsAuraPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: [0.0, 0.22, 0.44, 0.72, 1.0],
          colors: [
            Color(0xFF0B1132),
            Color(0xFF2889B2),
            Color(0xFFD64B5E),
            Color(0xFFA8216B),
            Color(0xFF7B1C63),
          ],
        ).createShader(rect),
    );
    final cyanRect = Rect.fromCircle(
      center: Offset(size.width * 0.50, size.height * 0.22),
      radius: size.width * 0.68,
    );
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xAA6AE6F5), Color(0x006AE6F5)],
        ).createShader(cyanRect)
        ..blendMode = BlendMode.screen,
    );
    final coralRect = Rect.fromCircle(
      center: Offset(size.width * 0.50, size.height * 0.56),
      radius: size.width * 0.74,
    );
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0x88FF467E), Color(0x00FF467E)],
        ).createShader(coralRect)
        ..blendMode = BlendMode.screen,
    );
  }

  @override
  bool shouldRepaint(_InsightsAuraPainter old) => false;
}

class _DottedArcsPainter extends CustomPainter {
  const _DottedArcsPainter({this.grove = false});
  final bool grove;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = grove ? kGroveSage.withValues(alpha: 0.45) : Colors.white.withValues(alpha: 0.34)
      ..strokeWidth = 1.1
      ..style = PaintingStyle.stroke;
    final dot = Paint()..color = grove ? kGroveDeep : Colors.white.withValues(alpha: 0.9);
    for (final shift in [-0.14, 0.0, 0.14]) {
      final path = Path()
        ..moveTo(size.width * (0.14 + shift), size.height * 0.66)
        ..quadraticBezierTo(
          size.width * (0.50 + shift * 0.8),
          size.height * 0.02,
          size.width * (0.86 + shift),
          size.height * 0.66,
        );
      for (final metric in path.computeMetrics()) {
        for (var d = 0.0; d < metric.length; d += 7) {
          final seg = metric.extractPath(d, math.min(d + 2.2, metric.length));
          canvas.drawPath(seg, p);
        }
        final pt = metric.getTangentForOffset(metric.length * 0.36);
        if (pt != null) canvas.drawCircle(pt.position, 2.5, dot);
      }
    }
  }

  @override
  bool shouldRepaint(_DottedArcsPainter old) => old.grove != grove;
}
