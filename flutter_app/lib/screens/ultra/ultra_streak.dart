/// Ultra Simple — Practice Streak section card & full two-screen Streak flow.
///
/// Matches the rose-organza liquid frosted-glass reference dot for dot:
///   • [UltraStreakCard] — section card embedded in Ultra Simple home.
///   • [UltraStreakPage] — Screen 1 (Day / Month hero view with dark liquid
///     frosted-glass segmented capsule, frosted Listen/Practice/Stillness
///     pills, and overlapping pure-white bottom sheet).
///   • [UltraStreakDetailPage] — Screen 2 (light grey canvas, glowing radial
///     pink-orb frosted-glass 9-bar chart with floating callout & 5-day picker,
///     plus side-by-side Practice and Insights cards).
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/practice_progress.dart';
import '../../theme/grove.dart';
import 'ultra_kit.dart';

const String kStreakHeroAsset = 'assets/images/update_orb_coral.png';

const _kMonths = <String>[
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

const _kWeekdays = <String>['M', 'T', 'W', 'T', 'F', 'S', 'S'];

String _dayKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

String _formatDayMonth(DateTime d) => '${d.day} ${_kMonths[d.month - 1]}';

/// Maps a real streak count to a calm, human phase label.
String streakPhaseLabel(int streak) {
  if (streak <= 0) return 'Begin today';
  if (streak == 1) return 'First step';
  if (streak <= 6) return 'Building rhythm';
  if (streak <= 20) return 'Steady practice';
  return 'Deep stillness';
}

/// 2-line display heading for the Streak Detail screen.
String streakPhaseHeading(int streak) {
  if (streak <= 0) return 'Daily\npractice';
  if (streak == 1) return 'First\nstep';
  if (streak <= 6) return 'Building\nrhythm';
  if (streak <= 20) return 'Steady\npractice';
  return 'Deep\nstillness';
}

/// The four NowssB daily practice rituals shown on the Streak Detail page.
const kStreakRituals = <(String, String, IconData)>[
  ('listen', 'Sound listening', Icons.headphones_rounded),
  ('voice', 'Voice word practice', Icons.mic_none_rounded),
  ('chant', 'Sacred chanting', Icons.graphic_eq_rounded),
  ('calm', 'Evening calm', Icons.nights_stay_outlined),
];

/// Persistent check-in & reminder state for the Ultra Streak experience.
class UltraStreakStore extends ChangeNotifier {
  UltraStreakStore._();
  static final UltraStreakStore instance = UltraStreakStore._();

  static const _checkinsKey = 'nwsb_ultra_streak_checkins_v1';
  static const _reminderKey = 'nwsb_ultra_streak_reminder_v1';

  final Map<String, Map<String, List<String>>> _byDay = {};
  bool _reminderOn = true;
  bool _loaded = false;

  bool get reminderOn => _reminderOn;

  Future<void> ensureLoaded() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      _reminderOn = prefs.getBool(_reminderKey) ?? true;
      final raw = prefs.getString(_checkinsKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          for (final entry in decoded.entries) {
            final k = '${entry.key}';
            final v = entry.value;
            if (v is Map) {
              final metrics = (v['metrics'] is List)
                  ? (v['metrics'] as List).map((e) => '$e').toList()
                  : <String>[];
              final tags = (v['tags'] is List)
                  ? (v['tags'] as List).map((e) => '$e').toList()
                  : <String>[];
              _byDay[k] = {'metrics': metrics, 'tags': tags};
            }
          }
        }
      }
      notifyListeners();
    } catch (_) {}
  }

  /// Resets in-memory cache (for tests).
  @visibleForTesting
  void resetForTest() {
    _byDay.clear();
    _reminderOn = true;
    _loaded = false;
  }

  Set<String> metricsFor(DateTime d) {
    final entry = _byDay[_dayKey(d)];
    return (entry?['metrics'] ?? const <String>[]).toSet();
  }

  Set<String> tagsFor(DateTime d) {
    final entry = _byDay[_dayKey(d)];
    return (entry?['tags'] ?? const <String>[]).toSet();
  }

  Future<void> toggleMetric(DateTime d, String metric) async {
    final key = _dayKey(d);
    final entry = _byDay.putIfAbsent(
        key, () => {'metrics': <String>[], 'tags': <String>[]});
    final list = entry['metrics']!;
    if (list.contains(metric)) {
      list.remove(metric);
    } else {
      list.add(metric);
    }
    notifyListeners();
    await _save();
  }

  Future<void> toggleTag(DateTime d, String tag) async {
    final key = _dayKey(d);
    final entry = _byDay.putIfAbsent(
        key, () => {'metrics': <String>[], 'tags': <String>[]});
    final list = entry['tags']!;
    if (list.contains(tag)) {
      list.remove(tag);
    } else {
      list.add(tag);
    }
    notifyListeners();
    await _save();
  }

  Future<void> toggleReminder() async {
    _reminderOn = !_reminderOn;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_reminderKey, _reminderOn);
    } catch (_) {}
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_checkinsKey, jsonEncode(_byDay));
    } catch (_) {}
  }

  /// Set of YYYY-MM-DD dates with recorded practice sessions.
  Set<String> practicedDateKeys() {
    final keys = <String>{};
    for (final s in PracticeProgress.instance.sessionsSnapshot) {
      final d = s['date'];
      if (d is String && d.isNotEmpty) keys.add(d);
    }
    return keys;
  }

  /// Count of recorded sessions on a given calendar day.
  int sessionsOn(DateTime d) {
    final key = _dayKey(d);
    var count = 0;
    for (final s in PracticeProgress.instance.sessionsSnapshot) {
      if (s['date'] == key) count++;
    }
    return count;
  }

  /// Normalized 0.18..1.0 bar height for a date based on real practice + check-ins.
  double barStrengthFor(DateTime d, {required bool isSelected, required int distanceFromCenter}) {
    final sessions = sessionsOn(d);
    final checkins = metricsFor(d).length + tagsFor(d).length;
    final realScore = (sessions * 0.22 + checkins * 0.10).clamp(0.0, 0.55);
    // Natural sculptural ambient falloff matching the reference bell curve,
    // lifted by real logged practice & check-ins.
    final ambient = switch (distanceFromCenter.abs()) {
      0 => 0.88,
      1 => 0.54,
      2 => 0.46,
      3 => 0.38,
      _ => 0.24,
    };
    if (isSelected) {
      return (ambient + realScore * 0.22).clamp(0.84, 1.0);
    }
    return (ambient + realScore * 0.45).clamp(0.18, 0.78);
  }

  /// Longest run of consecutive practice days on record.
  int bestStreak() {
    final days = practicedDateKeys().toList()..sort();
    var best = 0, run = 0;
    DateTime? prev;
    for (final key in days) {
      final parts = key.split('-').map(int.tryParse).toList();
      if (parts.length != 3 || parts.contains(null)) continue;
      final d = DateTime(parts[0]!, parts[1]!, parts[2]!);
      if (prev != null &&
          DateTime(prev.year, prev.month, prev.day + 1) == d) {
        run += 1;
      } else {
        run = 1;
      }
      if (run > best) best = run;
      prev = d;
    }
    return best;
  }

  /// How many of the four daily rituals are logged on [d].
  int ritualsDoneOn(DateTime d) {
    final tags = tagsFor(d);
    return kStreakRituals.where((r) => tags.contains(r.$1)).length;
  }

  /// Callout text over the chart for [d], from that day's real practice.
  String calloutFor(DateTime d, DateTime today) {
    final n = sessionsOn(d);
    if (n > 0) return '↑ $n ${n == 1 ? 'session' : 'sessions'}';
    final rituals = ritualsDoneOn(d);
    if (rituals > 0) {
      return '↑ $rituals ${rituals == 1 ? 'ritual' : 'rituals'}';
    }
    if (d.isAfter(today)) return '↑ Coming up';
    return 'No practice';
  }

  /// Real insight headline & summary derived from practice + logged rituals.
  ({String headline, String subtitle, String detail}) insightFor(
      int streak, DateTime today) {
    final pp = PracticeProgress.instance;
    final total = pp.totalSessions;
    final words = pp.uniqueWords;
    final mins = pp.totalMinutes;
    final todaySessions = sessionsOn(today);
    final rituals = ritualsDoneOn(today);
    final best = bestStreak();
    final stats =
        'Current streak: ${streak == 1 ? 'Day 1' : '$streak days'}\n'
        'Best streak: $best ${best == 1 ? 'day' : 'days'}\n'
        'Completed sessions: $total\n'
        'Words practised: $words\n'
        'Total practice time: $mins min\n'
        'Today: $todaySessions ${todaySessions == 1 ? 'session' : 'sessions'}, '
        '$rituals of ${kStreakRituals.length} daily rituals logged';

    if (streak >= 3 && todaySessions > 0) {
      return (
        headline: '$streak-day sound\npractice streak',
        subtitle: rituals == kStreakRituals.length
            ? 'All ${kStreakRituals.length} daily rituals done'
            : '$total ${total == 1 ? 'session' : 'sessions'} logged',
        detail: stats,
      );
    }
    if (streak >= 1) {
      return (
        headline: todaySessions > 0
            ? 'Your daily\npractice is live'
            : 'Practise today\nto keep Day $streak',
        subtitle: 'Tap for your summary',
        detail: stats,
      );
    }
    return (
      headline: 'Begin your\nfirst session',
      subtitle: 'Listen or chant to start Day 1',
      detail: stats,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Shared Liquid Frosted-Glass Primitives
// ─────────────────────────────────────────────────────────────────────────────

class _LiquidGlassPill extends StatelessWidget {
  const _LiquidGlassPill({
    super.key,
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: active
                    ? [
                        Colors.white.withValues(alpha: 0.42),
                        const Color(0xFFF495C6).withValues(alpha: 0.34),
                      ]
                    : [
                        Colors.white.withValues(alpha: 0.22),
                        Colors.white.withValues(alpha: 0.09),
                      ],
              ),
              border: Border.all(
                color: Colors.white.withValues(alpha: active ? 0.90 : 0.52),
                width: 1.0,
              ),
              boxShadow: active
                  ? [
                      BoxShadow(
                        color: const Color(0xFFEF6FB1).withValues(alpha: 0.28),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 16, color: Colors.white),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: uText(
                      13.5,
                      active ? FontWeight.w500 : FontWeight.w400,
                      color: Colors.white,
                      spacing: -0.1,
                    ),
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

class _DarkLiquidToggle extends StatelessWidget {
  const _DarkLiquidToggle({
    required this.isMonth,
    required this.onChanged,
  });

  final bool isMonth;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          key: const ValueKey('streak-day-month-toggle'),
          width: 186,
          height: 46,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                const Color(0xFF1F191E).withValues(alpha: 0.66),
                const Color(0xFF2C222A).withValues(alpha: 0.78),
              ],
            ),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.44),
              width: 1.0,
            ),
          ),
          child: Stack(
            children: [
              AnimatedAlign(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                alignment: isMonth ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  width: 88,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.12),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      key: const ValueKey('streak-tab-day'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onChanged(false),
                      child: Center(
                        child: Text(
                          'Day',
                          style: uText(
                            14.5,
                            !isMonth ? FontWeight.w500 : FontWeight.w400,
                            color: !isMonth
                                ? const Color(0xFF1E1E22)
                                : Colors.white.withValues(alpha: 0.92),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      key: const ValueKey('streak-tab-month'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onChanged(true),
                      child: Center(
                        child: Text(
                          'Month',
                          style: uText(
                            14.5,
                            isMonth ? FontWeight.w500 : FontWeight.w400,
                            color: isMonth
                                ? const Color(0xFF1E1E22)
                                : Colors.white.withValues(alpha: 0.92),
                          ),
                        ),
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
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Ultra Simple Home — Streak Section Card
// ─────────────────────────────────────────────────────────────────────────────

class UltraStreakCard extends StatefulWidget {
  const UltraStreakCard({
    super.key,
    this.onTap,
    this.streakOverride,
    this.nowOverride,
  });

  final VoidCallback? onTap;
  final int? streakOverride;
  final DateTime? nowOverride;

  @override
  State<UltraStreakCard> createState() => _UltraStreakCardState();
}

class _UltraStreakCardState extends State<UltraStreakCard> {
  @override
  void initState() {
    super.initState();
    UltraStreakStore.instance.ensureLoaded();
    PracticeProgress.instance.addListener(_refresh);
    UltraStreakStore.instance.addListener(_refresh);
  }

  @override
  void dispose() {
    PracticeProgress.instance.removeListener(_refresh);
    UltraStreakStore.instance.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  void _openStreakPage() {
    if (widget.onTap != null) {
      widget.onTap!();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => UltraStreakPage(
          streakOverride: widget.streakOverride,
          nowOverride: widget.nowOverride,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = widget.nowOverride ?? DateTime.now();
    final streak = widget.streakOverride ?? PracticeProgress.instance.streak;
    final phase = streakPhaseLabel(streak);
    final metrics = UltraStreakStore.instance.metricsFor(now);

    final grove = groveOn;
    if (grove) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: GestureDetector(
          key: const ValueKey('ultra-streak-card'),
          behavior: HitTestBehavior.opaque,
          onTap: _openStreakPage,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.centerRight,
            children: [
              Container(
            margin: const EdgeInsets.only(right: 26),
            padding: const EdgeInsets.fromLTRB(18, 16, 70, 16),
            decoration: sculptCardDecoration(radius: 28),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Today, ${_formatDayMonth(now)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: uText(13.5, FontWeight.w500, color: kGroveCream),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Text(
                            'Day $streak',
                            style: uText(36, FontWeight.w300, color: kGroveCream, spacing: -1.2, height: 1),
                          ),
                          const SizedBox(width: 12),
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                              decoration: BoxDecoration(
                                color: kGroveCream,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                phase,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: uText(11.5, FontWeight.w600, color: kGroveInk),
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
              const Positioned(
                right: -6,
                child: IgnorePointer(child: GrovePlant(asset: kGroveSilver, size: 104)),
              ),
            ],
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: GestureDetector(
        key: const ValueKey('ultra-streak-card'),
        behavior: HitTestBehavior.opaque,
        onTap: _openStreakPage,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFEF6FB1).withValues(alpha: 0.14),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: SizedBox(
              height: 256,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Rose-organza hero backdrop
                  Image.asset(
                    kStreakHeroAsset,
                    fit: BoxFit.cover,
                    alignment: const Alignment(0.0, -0.35),
                    errorBuilder: (_, __, ___) => const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color(0xFFF6EEF2),
                            Color(0xFFEFA3CA),
                            Color(0xFFCF6EA2),
                          ],
                        ),
                      ),
                    ),
                  ),
                  // Soft rose-lavender melt near the white sheet seam
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: const [0.0, 0.42, 0.68, 1.0],
                          colors: grove
                              ? [
                                  Colors.transparent,
                                  Colors.transparent,
                                  kGroveSage.withValues(alpha: 0.40),
                                  kGroveDeep.withValues(alpha: 0.72),
                                ]
                              : [
                                  Colors.transparent,
                                  Colors.transparent,
                                  const Color(0xFFDF79B0).withValues(alpha: 0.36),
                                  const Color(0xFFCC649E).withValues(alpha: 0.56),
                                ],
                        ),
                      ),
                    ),
                  ),
                  if (metrics.isNotEmpty)
                    Positioned(
                      top: 14,
                      right: 14,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              color: Colors.white.withValues(alpha: 0.24),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.52),
                                width: 1.0,
                              ),
                            ),
                            child: Text(
                              '${metrics.length} of 3 logged',
                              style: uText(11.5, FontWeight.w500,
                                  color: Colors.white),
                            ),
                          ),
                        ),
                      ),
                    ),
                  // Overlapping pure-white bottom sheet matching phone-left.png
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(20, 16, 18, 18),
                      decoration: BoxDecoration(
                        color: grove ? kGroveSage : Colors.white,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(26),
                        ),
                      ),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          // Subtle soft pink glow kiss at bottom-left edge
                          Positioned(
                            left: -24,
                            bottom: -24,
                            width: 110,
                            height: 60,
                            child: IgnorePointer(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: RadialGradient(
                                    colors: [
                                      (grove ? kGroveCream : const Color(0xFFF495C6))
                                          .withValues(alpha: 0.34),
                                      Colors.transparent,
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Today, ${_formatDayMonth(now)}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: uText(13.5, FontWeight.w400,
                                          color: grove ? kGroveCream : const Color(0xFF2B2B2E)),
                                    ),
                                  ),
                                  Container(
                                    width: 38,
                                    height: 38,
                                    decoration: BoxDecoration(
                                      color: grove ? kGroveCream : const Color(0xFF2B2B2E),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      Icons.chevron_right_rounded,
                                      color: grove ? kGroveInk : Colors.white,
                                      size: 20,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Text(
                                    'Day $streak',
                                    style: uText(
                                      36,
                                      FontWeight.w300,
                                      color: grove ? kGroveCream : const Color(0xFF252528),
                                      spacing: -1.4,
                                      height: 1.04,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Flexible(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 12, vertical: 5),
                                      decoration: BoxDecoration(
                                        color: grove ? kGroveCream : const Color(0xFFEF6FB1),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        phase,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: uText(11.5, FontWeight.w500,
                                            color: grove ? kGroveInk : Colors.white),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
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

// ─────────────────────────────────────────────────────────────────────────────
// Screen 1 — Streak Day / Month View (matching phone-left.png dot for dot)
// ─────────────────────────────────────────────────────────────────────────────

class UltraStreakPage extends StatefulWidget {
  const UltraStreakPage({
    super.key,
    this.streakOverride,
    this.nowOverride,
  });

  final int? streakOverride;
  final DateTime? nowOverride;

  @override
  State<UltraStreakPage> createState() => _UltraStreakPageState();
}

class _UltraStreakPageState extends State<UltraStreakPage> {
  bool _isMonth = false;
  late DateTime _calendarMonth;
  DateTime? _selectedCalendarDay;

  @override
  void initState() {
    super.initState();
    final now = widget.nowOverride ?? DateTime.now();
    _calendarMonth = DateTime(now.year, now.month, 1);
    _selectedCalendarDay = DateTime(now.year, now.month, now.day);
    UltraStreakStore.instance.ensureLoaded();
    PracticeProgress.instance.addListener(_refresh);
    UltraStreakStore.instance.addListener(_refresh);
  }

  @override
  void dispose() {
    PracticeProgress.instance.removeListener(_refresh);
    UltraStreakStore.instance.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  void _openDetail() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => UltraStreakDetailPage(
          streakOverride: widget.streakOverride,
          nowOverride: widget.nowOverride,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = widget.nowOverride ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final streak = widget.streakOverride ?? PracticeProgress.instance.streak;
    final phase = streakPhaseLabel(streak);
    final activeMetrics = UltraStreakStore.instance.metricsFor(today);

    return Scaffold(
      backgroundColor: const Color(0xFFF6F5F7),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 600;
          final body = _buildPhoneCanvas(
            context: context,
            today: today,
            streak: streak,
            phase: phase,
            activeMetrics: activeMetrics,
            maxHeight: constraints.maxHeight,
          );
          if (!isWide) return body;
          return Container(
            color: const Color(0xFFECECEE),
            alignment: Alignment.center,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(32),
                child: body,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildPhoneCanvas({
    required BuildContext context,
    required DateTime today,
    required int streak,
    required String phase,
    required Set<String> activeMetrics,
    required double maxHeight,
  }) {
    final safeTop = MediaQuery.paddingOf(context).top;
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    final sheetHeight = (maxHeight * 0.245).clamp(166.0, 214.0) + safeBottom;

    return Stack(
      fit: StackFit.expand,
      children: [
        // 1. Full-bleed rose-pink organza hero artwork
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          bottom: sheetHeight - 36,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                kStreakHeroAsset,
                fit: BoxFit.cover,
                alignment: Alignment.topCenter,
                errorBuilder: (_, __, ___) => const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0xFFF7F2F5),
                        Color(0xFFF1A8CE),
                        Color(0xFFC8609A),
                      ],
                    ),
                  ),
                ),
              ),
              // Seamless rose-lavender glow at the lower edge
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0.0, 0.58, 0.84, 1.0],
                      colors: [
                        Colors.transparent,
                        Colors.transparent,
                        const Color(0xFFD96EA8).withValues(alpha: 0.28),
                        const Color(0xFFC55A97).withValues(alpha: 0.54),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        // 2. Top bar: subtle frosted back button + centred dark liquid Day/Month toggle
        Positioned(
          top: safeTop + 10,
          left: 16,
          right: 16,
          child: Row(
            children: [
              _FrostedCircleBack(
                key: const ValueKey('streak-back-btn'),
                onTap: () => Navigator.of(context).maybePop(),
              ),
              Expanded(
                child: Center(
                  child: _DarkLiquidToggle(
                    isMonth: _isMonth,
                    onChanged: (m) => setState(() => _isMonth = m),
                  ),
                ),
              ),
              const SizedBox(width: 40),
            ],
          ),
        ),

        // 3. Either the Month frosted calendar OR the 3 frosted metric pills
        if (_isMonth)
          Positioned(
            top: safeTop + 72,
            left: 18,
            right: 18,
            bottom: sheetHeight + 14,
            child: _FrostedMonthOverlay(
              month: _calendarMonth,
              today: today,
              selectedDay: _selectedCalendarDay,
              practicedKeys: UltraStreakStore.instance.practicedDateKeys(),
              onPrevMonth: () => setState(() {
                _calendarMonth =
                    DateTime(_calendarMonth.year, _calendarMonth.month - 1, 1);
              }),
              onNextMonth: () => setState(() {
                _calendarMonth =
                    DateTime(_calendarMonth.year, _calendarMonth.month + 1, 1);
              }),
              onSelectDay: (d) => setState(() => _selectedCalendarDay = d),
            ),
          )
        else
          Positioned(
            left: 16,
            right: 16,
            bottom: sheetHeight + 18,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: _LiquidGlassPill(
                    key: const ValueKey('streak-pill-listen'),
                    icon: Icons.headphones_rounded,
                    label: 'Listen',
                    active: activeMetrics.contains('listen'),
                    onTap: () =>
                        UltraStreakStore.instance.toggleMetric(today, 'listen'),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: _LiquidGlassPill(
                    key: const ValueKey('streak-pill-practice'),
                    icon: Icons.mic_none_rounded,
                    label: 'Practice',
                    active: activeMetrics.contains('practice'),
                    onTap: () =>
                        UltraStreakStore.instance.toggleMetric(today, 'practice'),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: _LiquidGlassPill(
                    key: const ValueKey('streak-pill-stillness'),
                    icon: Icons.nights_stay_outlined,
                    label: 'Stillness',
                    active: activeMetrics.contains('stillness'),
                    onTap: () =>
                        UltraStreakStore.instance.toggleMetric(today, 'stillness'),
                  ),
                ),
              ],
            ),
          ),

        // 4. Overlapping pure-white bottom sheet (dot-for-dot match to phone-left.png)
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: sheetHeight,
          child: GestureDetector(
            key: const ValueKey('streak-bottom-sheet'),
            behavior: HitTestBehavior.opaque,
            onTap: _openDetail,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(34),
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFB3538A).withValues(alpha: 0.14),
                    blurRadius: 24,
                    offset: const Offset(0, -6),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(34),
                ),
                child: Stack(
                  children: [
                    // Soft radial pink glow kiss at bottom-left edge
                    Positioned(
                      left: -34,
                      bottom: -36,
                      width: 170,
                      height: 110,
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: RadialGradient(
                              colors: [
                                const Color(0xFFF495C6).withValues(alpha: 0.42),
                                const Color(0xFFF9C8E2).withValues(alpha: 0.16),
                                Colors.transparent,
                              ],
                              stops: const [0.0, 0.55, 1.0],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                          24, 22, 22, math.max(16.0, safeBottom + 10)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(
                                child: Text(
                                  'Today, ${_formatDayMonth(today)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: uText(
                                    15.5,
                                    FontWeight.w400,
                                    color: const Color(0xFF2B2B2E),
                                    spacing: -0.2,
                                  ),
                                ),
                              ),
                              GestureDetector(
                                key: const ValueKey('streak-open-detail-btn'),
                                behavior: HitTestBehavior.opaque,
                                onTap: _openDetail,
                                child: Container(
                                  width: 48,
                                  height: 48,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFF2B2B2E),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.chevron_right_rounded,
                                    color: Colors.white,
                                    size: 24,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Text(
                                'Day $streak',
                                key: const ValueKey('streak-day-heading'),
                                style: uText(
                                  46,
                                  FontWeight.w300,
                                  color: const Color(0xFF252528),
                                  spacing: -1.8,
                                  height: 1.02,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Flexible(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEF6FB1),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    phase,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: uText(
                                      12.5,
                                      FontWeight.w500,
                                      color: Colors.white,
                                    ),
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
            ),
          ),
        ),
      ],
    );
  }
}

class _FrostedCircleBack extends StatelessWidget {
  const _FrostedCircleBack({super.key, required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: ClipOval(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.44),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.65),
                width: 1.0,
              ),
            ),
            child: const Icon(
              Icons.chevron_left_rounded,
              color: Color(0xFF252528),
              size: 22,
            ),
          ),
        ),
      ),
    );
  }
}

class _FrostedMonthOverlay extends StatelessWidget {
  const _FrostedMonthOverlay({
    required this.month,
    required this.today,
    required this.selectedDay,
    required this.practicedKeys,
    required this.onPrevMonth,
    required this.onNextMonth,
    required this.onSelectDay,
  });

  final DateTime month;
  final DateTime today;
  final DateTime? selectedDay;
  final Set<String> practicedKeys;
  final VoidCallback onPrevMonth;
  final VoidCallback onNextMonth;
  final ValueChanged<DateTime> onSelectDay;

  @override
  Widget build(BuildContext context) {
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final leadingBlanks = (DateTime(month.year, month.month, 1).weekday - 1);
    final totalCells = leadingBlanks + daysInMonth;
    final rows = (totalCells / 7).ceil();
    final sel = selectedDay ?? today;
    final selKey = _dayKey(sel);
    final selPracticed = practicedKeys.contains(selKey);
    final selMetrics = UltraStreakStore.instance.metricsFor(sel);

    return ClipRRect(
      key: const ValueKey('streak-month-calendar'),
      borderRadius: BorderRadius.circular(28),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withValues(alpha: 0.72),
                const Color(0xFFFCE6F2).withValues(alpha: 0.62),
              ],
            ),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.75),
              width: 1.0,
            ),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    GestureDetector(
                      onTap: onPrevMonth,
                      child: const Padding(
                        padding: EdgeInsets.all(6),
                        child: Icon(Icons.chevron_left_rounded,
                            color: Color(0xFF252528), size: 22),
                      ),
                    ),
                    Expanded(
                      child: Center(
                        child: Text(
                          '${_kMonths[month.month - 1]} ${month.year}',
                          style: uText(16, FontWeight.w500,
                              color: const Color(0xFF252528)),
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: onNextMonth,
                      child: const Padding(
                        padding: EdgeInsets.all(6),
                        child: Icon(Icons.chevron_right_rounded,
                            color: Color(0xFF252528), size: 22),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    for (final wd in _kWeekdays)
                      Expanded(
                        child: Center(
                          child: Text(
                            wd,
                            style: uText(12, FontWeight.w500,
                                color: const Color(0xFF7B7680)),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                for (var r = 0; r < rows; r++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      children: [
                        for (var c = 0; c < 7; c++)
                          Expanded(
                            child: Builder(builder: (_) {
                              final idx = r * 7 + c;
                              final dayNum = idx - leadingBlanks + 1;
                              if (dayNum < 1 || dayNum > daysInMonth) {
                                return const SizedBox(height: 34);
                              }
                              final d = DateTime(month.year, month.month, dayNum);
                              final key = _dayKey(d);
                              final practiced = practicedKeys.contains(key);
                              final isToday = key == _dayKey(today);
                              final isSel = key == selKey;
                              return GestureDetector(
                                onTap: () => onSelectDay(d),
                                child: Center(
                                  child: Container(
                                    width: 32,
                                    height: 32,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: practiced
                                          ? const Color(0xFFEF6FB1)
                                          : isSel
                                              ? const Color(0xFF2B2B2E)
                                              : Colors.transparent,
                                      border: isToday && !practiced
                                          ? Border.all(
                                              color: const Color(0xFFEF6FB1),
                                              width: 1.5,
                                            )
                                          : null,
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      '$dayNum',
                                      style: uText(
                                        13,
                                        practiced || isToday || isSel
                                            ? FontWeight.w600
                                            : FontWeight.w400,
                                        color: practiced || isSel
                                            ? Colors.white
                                            : const Color(0xFF252528),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ),
                      ],
                    ),
                  ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    '${_formatDayMonth(sel)} · '
                    '${selPracticed ? 'Practiced' : 'No practice logged'}'
                    '${selMetrics.isEmpty ? '' : ' · ${selMetrics.length} of 3 logged'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: uText(12.5, FontWeight.w400,
                        color: const Color(0xFF3E3A42)),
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

// ─────────────────────────────────────────────────────────────────────────────
// Screen 2 — Streak Detail View (matching phone-right.png dot for dot)
// ─────────────────────────────────────────────────────────────────────────────

class UltraStreakDetailPage extends StatefulWidget {
  const UltraStreakDetailPage({
    super.key,
    this.streakOverride,
    this.nowOverride,
  });

  final int? streakOverride;
  final DateTime? nowOverride;

  @override
  State<UltraStreakDetailPage> createState() => _UltraStreakDetailPageState();
}

class _UltraStreakDetailPageState extends State<UltraStreakDetailPage> {
  int _selectedOffset = 0; // -2, -1, 0 (today), +1, +2

  @override
  void initState() {
    super.initState();
    UltraStreakStore.instance.ensureLoaded();
    PracticeProgress.instance.addListener(_refresh);
    UltraStreakStore.instance.addListener(_refresh);
  }

  @override
  void dispose() {
    PracticeProgress.instance.removeListener(_refresh);
    UltraStreakStore.instance.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  void _openOptionsSheet(int streak) {
    final total = PracticeProgress.instance.totalSessions;
    final mins = PracticeProgress.instance.totalMinutes;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.fromLTRB(24, 18, 24, 28),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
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
                  color: const Color(0xFFE0E0E6),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text('Streak summary',
                style: uText(20, FontWeight.w500,
                    color: const Color(0xFF252528))),
            const SizedBox(height: 12),
            Text(
              'Current streak: Day $streak (${streakPhaseLabel(streak)})\n'
              'Completed sessions: $total\n'
              'Total practice time: $mins min',
              style: uText(14.5, FontWeight.w400,
                  color: const Color(0xFF56565E), height: 1.55),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                style: TextButton.styleFrom(
                  backgroundColor: const Color(0xFF2B2B2E),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(22)),
                ),
                child: Text('Done',
                    style: uText(14.5, FontWeight.w500, color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openInsightSheet(
      ({String headline, String subtitle, String detail}) insight) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.fromLTRB(24, 18, 24, 28),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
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
                  color: const Color(0xFFE0E0E6),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFFFCE6F2),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                'Insights',
                style: uText(12, FontWeight.w500,
                    color: const Color(0xFFE85CA4)),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              insight.headline.replaceAll('\n', ' '),
              style: uText(22, FontWeight.w500, color: const Color(0xFF252528)),
            ),
            const SizedBox(height: 10),
            Text(
              insight.detail,
              style: uText(14.5, FontWeight.w400,
                  color: const Color(0xFF5A5A62), height: 1.5),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                style: TextButton.styleFrom(
                  backgroundColor: const Color(0xFF2B2B2E),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(22)),
                ),
                child: Text('Close',
                    style: uText(14.5, FontWeight.w500, color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openQuickCheckinSheet(DateTime day) {
    const items = kStreakRituals;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final active = UltraStreakStore.instance.tagsFor(day);
          return Container(
            padding: const EdgeInsets.fromLTRB(24, 18, 24, 28),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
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
                      color: const Color(0xFFE0E0E6),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text('Practice · ${_formatDayMonth(day)}',
                    style: uText(19, FontWeight.w500,
                        color: const Color(0xFF252528))),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final (id, label, icon) in items)
                      GestureDetector(
                        onTap: () async {
                          await UltraStreakStore.instance.toggleTag(day, id);
                          setSheetState(() {});
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: active.contains(id)
                                ? const Color(0xFFFCE6F2)
                                : const Color(0xFFF4F4F6),
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                              color: active.contains(id)
                                  ? const Color(0xFFEF6FB1)
                                  : Colors.transparent,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                icon,
                                size: 18,
                                color: active.contains(id)
                                    ? const Color(0xFFE85CA4)
                                    : const Color(0xFF252528),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                label,
                                style: uText(
                                  13.5,
                                  FontWeight.w500,
                                  color: active.contains(id)
                                      ? const Color(0xFFE85CA4)
                                      : const Color(0xFF252528),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    style: TextButton.styleFrom(
                      backgroundColor: const Color(0xFF2B2B2E),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(22)),
                    ),
                    child: Text('Save',
                        style:
                            uText(14.5, FontWeight.w500, color: Colors.white)),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final baseNow = widget.nowOverride ?? DateTime.now();
    final today = DateTime(baseNow.year, baseNow.month, baseNow.day);
    final selectedDate =
        DateTime(today.year, today.month, today.day + _selectedOffset);
    final streak = widget.streakOverride ?? PracticeProgress.instance.streak;
    final reminderOn = UltraStreakStore.instance.reminderOn;
    final activeTags = UltraStreakStore.instance.tagsFor(selectedDate);
    final insight = UltraStreakStore.instance.insightFor(streak, today);

    return Scaffold(
      backgroundColor: const Color(0xFFECECEE),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Header row: white < circle, centred date, charcoal bell circle
                  Row(
                    children: [
                      GestureDetector(
                        key: const ValueKey('streak-detail-back'),
                        behavior: HitTestBehavior.opaque,
                        onTap: () => Navigator.of(context).maybePop(),
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.04),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.chevron_left_rounded,
                            color: Color(0xFF2E2E32),
                            size: 22,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Center(
                          child: Text(
                            _formatDayMonth(selectedDate),
                            key: const ValueKey('streak-detail-date'),
                            style: uText(
                              15,
                              FontWeight.w400,
                              color: const Color(0xFF2E2E32),
                            ),
                          ),
                        ),
                      ),
                      GestureDetector(
                        key: const ValueKey('streak-detail-bell'),
                        behavior: HitTestBehavior.opaque,
                        onTap: () async {
                          await UltraStreakStore.instance.toggleReminder();
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(
                              SnackBar(
                                content: Text(
                                  UltraStreakStore.instance.reminderOn
                                      ? 'Daily streak reminder on'
                                      : 'Daily streak reminder paused',
                                ),
                                duration: const Duration(seconds: 2),
                              ),
                            );
                        },
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: const BoxDecoration(
                            color: Color(0xFF2E2E32),
                            shape: BoxShape.circle,
                          ),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              const Icon(
                                Icons.notifications_rounded,
                                color: Colors.white,
                                size: 20,
                              ),
                              if (reminderOn)
                                Positioned(
                                  top: 10,
                                  right: 11,
                                  child: Container(
                                    width: 6,
                                    height: 6,
                                    decoration: const BoxDecoration(
                                      color: Colors.white,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // 2. Two-line large heading + three-dot menu + subtitle
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          streakPhaseHeading(streak),
                          style: uText(
                            36,
                            FontWeight.w400,
                            color: const Color(0xFF252528),
                            height: 1.06,
                            spacing: -1.1,
                          ),
                        ),
                      ),
                      GestureDetector(
                        key: const ValueKey('streak-detail-more'),
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _openOptionsSheet(streak),
                        child: const Padding(
                          padding: EdgeInsets.only(top: 8, left: 10, bottom: 8),
                          child: Icon(
                            Icons.more_horiz_rounded,
                            color: Color(0xFF2E2E32),
                            size: 26,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Sound meditation',
                    style: uText(
                      14,
                      FontWeight.w400,
                      color: const Color(0xFF8E8E93),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 3. Hero Liquid Frosted-Glass Chart Card over Glowing Radial Orb
                  _GlowingOrbChartCard(
                    today: today,
                    selectedOffset: _selectedOffset,
                    calloutLabel: UltraStreakStore.instance
                        .calloutFor(selectedDate, today),
                    onSelectOffset: (offset) =>
                        setState(() => _selectedOffset = offset),
                  ),
                  const SizedBox(height: 12),

                  // 4. Two side-by-side pure-white rounded cards (Practice + Insights)
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: _CheckInCard(
                            activeTags: activeTags,
                            onToggleTag: (tag) => UltraStreakStore.instance
                                .toggleTag(selectedDate, tag),
                            onAddTap: () =>
                                _openQuickCheckinSheet(selectedDate),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _InsightsCard(
                            headline: insight.headline,
                            subtitle: insight.subtitle,
                            onTap: () => _openInsightSheet(insight),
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
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Glowing Radial Orb Frosted-Glass Chart Card
// ─────────────────────────────────────────────────────────────────────────────

class _GlowingOrbChartCard extends StatelessWidget {
  const _GlowingOrbChartCard({
    required this.today,
    required this.selectedOffset,
    required this.calloutLabel,
    required this.onSelectOffset,
  });

  final DateTime today;
  final int selectedOffset;
  final String calloutLabel;
  final ValueChanged<int> onSelectOffset;

  @override
  Widget build(BuildContext context) {
    // 9 bars centred on today (-4..+4); the 5 interactive dates map to bars 2..6
    final activeBarIndex = (4 + selectedOffset).clamp(0, 8);
    final bars = <double>[
      for (var i = 0; i < 9; i++)
        UltraStreakStore.instance.barStrengthFor(
          DateTime(today.year, today.month, today.day + (i - 4)),
          isSelected: i == activeBarIndex,
          distanceFromCenter: i - activeBarIndex,
        ),
    ];

    // X alignment (-1..1) of the active bar for the glowing orb & callout
    final activeFrac = (activeBarIndex + 0.5) / 9.0;

    return ClipRRect(
      key: const ValueKey('streak-orb-chart-card'),
      borderRadius: BorderRadius.circular(30),
      child: SizedBox(
        height: 316,
        child: LayoutBuilder(
          builder: (context, box) {
            final w = box.maxWidth;
            final h = box.maxHeight;
            final chartBottom = h - 74;
            const maxBarH = 148.0;
            final activeBarH = bars[activeBarIndex] * maxBarH;
            final dotCenterX = w * (0.08 + 0.84 * activeFrac);
            final dotCenterY = chartBottom - activeBarH - 18;
            final calloutOnRight = activeBarIndex <= 5;
            final calloutLeft = calloutOnRight
                ? (dotCenterX + 26).clamp(16.0, w - 132)
                : (dotCenterX - 136).clamp(16.0, w - 132);
            final calloutTop = (dotCenterY - 16).clamp(14.0, h - 160);

            return Stack(
              fit: StackFit.expand,
              children: [
                // 1. Multi-stop luminous radial pink-peach-white orb glow
                CustomPaint(
                  painter: _OrbGlowPainter(
                    orbCenter: Offset(dotCenterX, dotCenterY + 56),
                  ),
                ),

                // 2. True liquid frosted-glass BackdropFilter surface
                BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(30),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: const [0.0, 0.25, 0.72, 1.0],
                        colors: [
                          const Color(0xFFECECEE).withValues(alpha: 0.78),
                          Colors.white.withValues(alpha: 0.06),
                          Colors.white.withValues(alpha: 0.08),
                          const Color(0xFFF7B5D8).withValues(alpha: 0.18),
                        ],
                      ),
                    ),
                  ),
                ),

                // 3. 9 tall rounded vertical pill bars
                Positioned(
                  left: w * 0.08,
                  right: w * 0.08,
                  bottom: 74,
                  height: maxBarH,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      for (var i = 0; i < 9; i++)
                        _FrostedPillBar(
                          height: bars[i] * maxBarH,
                          isSelected: i == activeBarIndex,
                          edgeFade: 1.0 - ((i - 4).abs() * 0.14).clamp(0.0, 0.55),
                        ),
                    ],
                  ),
                ),

                // 4. Curved leader line connecting glowing dot to callout pill
                IgnorePointer(
                  child: CustomPaint(
                    painter: _CalloutLeaderPainter(
                      dot: Offset(dotCenterX, dotCenterY),
                      pillAnchor: Offset(
                        calloutOnRight ? calloutLeft : calloutLeft + 96,
                        calloutTop + 17,
                      ),
                    ),
                  ),
                ),

                // 5. Glowing pure-white orb dot above the active bar
                Positioned(
                  left: dotCenterX - 10,
                  top: dotCenterY - 10,
                  child: IgnorePointer(
                    child: Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.white.withValues(alpha: 0.96),
                            blurRadius: 14,
                            spreadRadius: 3,
                          ),
                          BoxShadow(
                            color: const Color(0xFFFFD6EC)
                                .withValues(alpha: 0.85),
                            blurRadius: 24,
                            spreadRadius: 6,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // 6. Floating frosted-glass callout pill (selected day's real practice)
                Positioned(
                  left: calloutLeft,
                  top: calloutTop,
                  child: GestureDetector(
                    key: const ValueKey('streak-chart-callout'),
                    behavior: HitTestBehavior.opaque,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 13, vertical: 7),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            color: Colors.white.withValues(alpha: 0.16),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.62),
                              width: 1.0,
                            ),
                          ),
                          child: Text(
                            calloutLabel,
                            style: uText(
                              13,
                              FontWeight.w400,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                // 7. Interactive 5-day date row at the bottom of the card
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 18,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      for (var offset = -2; offset <= 2; offset++)
                        Builder(builder: (_) {
                          final d = DateTime(
                              today.year, today.month, today.day + offset);
                          final isSel = offset == selectedOffset;
                          return GestureDetector(
                            key: ValueKey('streak-date-offset-$offset'),
                            behavior: HitTestBehavior.opaque,
                            onTap: () => onSelectOffset(offset),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeOutCubic,
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color:
                                    isSel ? Colors.white : Colors.transparent,
                                boxShadow: isSel
                                    ? [
                                        BoxShadow(
                                          color: const Color(0xFFEF6FB1)
                                              .withValues(alpha: 0.25),
                                          blurRadius: 10,
                                          offset: const Offset(0, 3),
                                        ),
                                      ]
                                    : null,
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                '${d.day}',
                                style: uText(
                                  14,
                                  isSel ? FontWeight.w600 : FontWeight.w400,
                                  color: isSel
                                      ? const Color(0xFFE85CA4)
                                      : Colors.white.withValues(
                                          alpha: offset.abs() == 2 ? 0.72 : 0.90),
                                ),
                              ),
                            ),
                          );
                        }),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _FrostedPillBar extends StatelessWidget {
  const _FrostedPillBar({
    required this.height,
    required this.isSelected,
    required this.edgeFade,
  });

  final double height;
  final bool isSelected;
  final double edgeFade;

  @override
  Widget build(BuildContext context) {
    final topAlpha = isSelected ? 0.96 : (0.64 * edgeFade).clamp(0.24, 0.72);
    final midAlpha = isSelected ? 0.78 : (0.36 * edgeFade).clamp(0.14, 0.44);
    final botAlpha = isSelected ? 0.34 : (0.12 * edgeFade).clamp(0.05, 0.18);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      width: isSelected ? 19 : 16,
      height: height.clamp(24.0, 148.0),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [0.0, 0.55, 1.0],
          colors: [
            Colors.white.withValues(alpha: topAlpha),
            const Color(0xFFFFD8EC).withValues(alpha: midAlpha),
            const Color(0xFFF588C0).withValues(alpha: botAlpha),
          ],
        ),
        boxShadow: isSelected
            ? [
                BoxShadow(
                  color: Colors.white.withValues(alpha: 0.45),
                  blurRadius: 12,
                  spreadRadius: 1,
                ),
              ]
            : null,
      ),
    );
  }
}

class _OrbGlowPainter extends CustomPainter {
  const _OrbGlowPainter({required this.orbCenter});
  final Offset orbCenter;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // Seamless warm-grey canvas melting into soft blush at the base
    final basePaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        stops: [0.0, 0.24, 0.68, 1.0],
        colors: [
          Color(0xFFECECEE),
          Color(0xFFECECEE),
          Color(0xFFF4B6D7),
          Color(0xFFF495C6),
        ],
      ).createShader(rect);
    canvas.drawRect(rect, basePaint);

    // Vivid hot-pink radial aura blooming right behind the active bar
    final auraRadius = math.max(size.width, size.height) * 0.62;
    final auraPaint = Paint()
      ..shader = RadialGradient(
        center: Alignment(
          (orbCenter.dx / size.width) * 2 - 1,
          (orbCenter.dy / size.height) * 2 - 1,
        ),
        radius: 0.72,
        stops: const [0.0, 0.20, 0.48, 0.78, 1.0],
        colors: [
          const Color(0xFFFFEAF4),
          const Color(0xFFFF99CB),
          const Color(0xFFF56DB4),
          const Color(0xFFF59BC9).withValues(alpha: 0.42),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: orbCenter, radius: auraRadius));
    canvas.drawRect(rect, auraPaint);

    // Bottom luminous rose-pink wash behind the 5-day date strip
    final bottomGlow = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.0, 1.05),
        radius: 1.0,
        colors: [
          const Color(0xFFF264AE).withValues(alpha: 0.88),
          const Color(0xFFF59AC9).withValues(alpha: 0.45),
          Colors.transparent,
        ],
      ).createShader(rect);
    canvas.drawRect(rect, bottomGlow);
  }

  @override
  bool shouldRepaint(covariant _OrbGlowPainter old) => old.orbCenter != orbCenter;
}

class _CalloutLeaderPainter extends CustomPainter {
  const _CalloutLeaderPainter({required this.dot, required this.pillAnchor});
  final Offset dot;
  final Offset pillAnchor;

  @override
  void paint(Canvas canvas, Size size) {
    final dx = pillAnchor.dx - dot.dx;
    final start = Offset(dot.dx + (dx >= 0 ? 12 : -12), dot.dy);
    final midX = (start.dx + pillAnchor.dx) * 0.5;
    final path = Path()
      ..moveTo(start.dx, start.dy)
      ..quadraticBezierTo(midX, start.dy, pillAnchor.dx, pillAnchor.dy);
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.72)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _CalloutLeaderPainter old) =>
      old.dot != dot || old.pillAnchor != pillAnchor;
}

// ─────────────────────────────────────────────────────────────────────────────
// Bottom Cards — Practice (with centred pink radial glow) & Insights
// ─────────────────────────────────────────────────────────────────────────────

class _CheckInCard extends StatelessWidget {
  const _CheckInCard({
    required this.activeTags,
    required this.onToggleTag,
    required this.onAddTap,
  });

  final Set<String> activeTags;
  final ValueChanged<String> onToggleTag;
  final VoidCallback onAddTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('streak-checkin-card'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Practice',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: uText(15, FontWeight.w400,
                      color: const Color(0xFF252528)),
                ),
              ),
              GestureDetector(
                key: const ValueKey('streak-checkin-add'),
                behavior: HitTestBehavior.opaque,
                onTap: onAddTap,
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: const BoxDecoration(
                    color: Color(0xFFEEEEF0),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.add_rounded,
                    color: Color(0xFF2E2E32),
                    size: 18,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // 2x2 frosted circular icons floating over centred soft radial pink glow
          SizedBox(
            height: 122,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          radius: 0.44,
                          stops: const [0.0, 0.46, 0.85, 1.0],
                          colors: [
                            const Color(0xFFF483BE).withValues(alpha: 0.48),
                            const Color(0xFFF8B6D9).withValues(alpha: 0.20),
                            const Color(0xFFFBE1EF).withValues(alpha: 0.04),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _CheckInOrbIcon(
                          key: const ValueKey('streak-tag-listen'),
                          icon: Icons.headphones_rounded,
                          active: activeTags.contains('listen'),
                          onTap: () => onToggleTag('listen'),
                        ),
                        _CheckInOrbIcon(
                          key: const ValueKey('streak-tag-voice'),
                          icon: Icons.mic_none_rounded,
                          active: activeTags.contains('voice'),
                          onTap: () => onToggleTag('voice'),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _CheckInOrbIcon(
                          key: const ValueKey('streak-tag-chant'),
                          icon: Icons.graphic_eq_rounded,
                          active: activeTags.contains('chant'),
                          onTap: () => onToggleTag('chant'),
                        ),
                        _CheckInOrbIcon(
                          key: const ValueKey('streak-tag-calm'),
                          icon: Icons.nights_stay_outlined,
                          active: activeTags.contains('calm'),
                          onTap: () => onToggleTag('calm'),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CheckInOrbIcon extends StatelessWidget {
  const _CheckInOrbIcon({
    super.key,
    required this.icon,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: ClipOval(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: active
                  ? const Color(0xFFFCE4F1).withValues(alpha: 0.92)
                  : Colors.white.withValues(alpha: 0.72),
              border: Border.all(
                color: active
                    ? const Color(0xFFEF6FB1)
                    : Colors.white.withValues(alpha: 0.92),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFEF6FB1)
                      .withValues(alpha: active ? 0.24 : 0.08),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Icon(
              icon,
              size: 20,
              color: active
                  ? const Color(0xFFE85CA4)
                  : const Color(0xFF252528),
            ),
          ),
        ),
      ),
    );
  }
}

class _InsightsCard extends StatelessWidget {
  const _InsightsCard({
    required this.headline,
    required this.subtitle,
    required this.onTap,
  });

  final String headline;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: const ValueKey('streak-insights-card'),
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Insights',
              style: uText(15, FontWeight.w400, color: const Color(0xFF252528)),
            ),
            const Spacer(),
            const SizedBox(height: 24),
            Text(
              headline,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: uText(
                19.5,
                FontWeight.w400,
                color: const Color(0xFF252528),
                height: 1.18,
                spacing: -0.4,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: uText(
                12.5,
                FontWeight.w400,
                color: const Color(0xFF9A9AA2),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
