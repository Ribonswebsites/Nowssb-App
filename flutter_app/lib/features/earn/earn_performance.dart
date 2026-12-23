import 'dart:ui' as ui;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../data/firebase.dart';
import '../../data/live_cache.dart';
import '../../screens/ultra/ultra_kit.dart';
import '../economy/economy_api.dart';
import '../economy/money.dart';

/// Daily earnings and performance, laid out like the banking reference
/// (Dgel2_xH6kB slide 2): a centred balance with a "this month" pill, a
/// green / dark / round-plus action row, and a green card with the week's
/// day bars (today in dark), a progress bar and two footnotes.

/// Earnings grouped by day for the current week (Mon..Sun) and month.
class EarnDaily {
  const EarnDaily(
      {required this.week,
      required this.todayIndex,
      required this.monthCents,
      required this.todayCents,
      required this.weekCents});
  final List<int> week;
  final int todayIndex;
  final int monthCents;
  final int todayCents;
  final int weekCents;

  static const empty = EarnDaily(
      week: [0, 0, 0, 0, 0, 0, 0],
      todayIndex: 0,
      monthCents: 0,
      todayCents: 0,
      weekCents: 0);
}

/// Pure: sums positive, non-payout ledger rows by local day. Testable.
EarnDaily earnDaily(List<Map<String, dynamic>> cash, DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  final monday = today.subtract(Duration(days: today.weekday - 1));
  final week = List<int>.filled(7, 0);
  var month = 0;
  var todayC = 0;
  for (final d in cash) {
    final reason = '${d['reason'] ?? ''}'.toLowerCase();
    if (reason.contains('payout')) continue;
    final cents = (d['delta'] as num?)?.toInt() ?? 0;
    final at = (d['at'] as num?)?.toInt() ?? 0;
    if (cents <= 0 || at <= 0) continue;
    final t = DateTime.fromMillisecondsSinceEpoch(at);
    final day = DateTime(t.year, t.month, t.day);
    if (t.year == now.year && t.month == now.month) month += cents;
    if (day == today) todayC += cents;
    final i = day.difference(monday).inDays;
    if (i >= 0 && i < 7) week[i] += cents;
  }
  return EarnDaily(
      week: week,
      todayIndex: today.weekday - 1,
      monthCents: month,
      todayCents: todayC,
      weekCents: week.fold(0, (a, b) => a + b));
}

/// Rebuilds with this account's daily earnings (empty when signed out).
class EarnDailyBuilder extends StatelessWidget {
  const EarnDailyBuilder({super.key, required this.builder});
  final Widget Function(BuildContext context, EarnDaily daily) builder;

  /// Ledger rows used instead of Firestore (tests and screenshots).
  static List<Map<String, dynamic>>? debugCash;

  @override
  Widget build(BuildContext context) {
    if (debugCash case final rows?)
      return builder(context, earnDaily(rows, DateTime.now()));
    final user = NwsbFirebase.ready ? FirebaseAuth.instance.currentUser : null;
    if (user == null)
      return builder(context, earnDaily(const [], DateTime.now()));
    final key = 'cashLedger:${user.uid}';
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: LiveCache.of(
          key,
          () => FirebaseFirestore.instance
              .collection('cashLedger')
              .where('uid', isEqualTo: user.uid)
              .limit(60)
              .snapshots()),
      initialData: LiveCache.latest<QuerySnapshot<Map<String, dynamic>>>(key),
      builder: (context, snap) => builder(
        context,
        earnDaily([
          for (final d in snap.data?.docs ??
              const <QueryDocumentSnapshot<Map<String, dynamic>>>[])
            d.data()
        ], DateTime.now()),
      ),
    );
  }
}

const _months = [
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
  'December'
];
const _days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
const _dayNames = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday'
];

/// Reference greens.
abstract final class EG {
  static const page = Color(0xFFEEF1EC);
  static const green = Color(0xFF2F8A3A);
  static const deep = Color(0xFF13281A);
  static const lime = Color(0xFFC4E59A);
  static const mid = Color(0xFF66AE55);
  static const pill = Color(0xFFD3E5CF);
  static const pillInk = Color(0xFF2C7A35);
}

/// Splits "₹1,234.56" into symbol / whole / ".56" so the decimals and the
/// symbol can be drawn lighter, like the reference.
(String, String, String) splitMoney(String s) {
  final m = RegExp(r'^([^0-9]*)([0-9][0-9,\u00a0 ]*)([.,][0-9]{2})?(.*)$')
      .firstMatch(s.trim());
  if (m == null || (m.group(4) ?? '').trim().isNotEmpty) return ('', s, '');
  return ((m.group(1) ?? '').trim(), m.group(2)!.trim(), m.group(3) ?? '');
}

/// Big centred balance: "Your earnings" + eye, grey symbol, black whole,
/// grey decimals, and the green "+₹x this month" pill.
class EarnBalanceHero extends StatefulWidget {
  const EarnBalanceHero(
      {super.key,
      required this.cents,
      required this.monthCents,
      this.label = 'Your earnings'});
  final int cents;
  final int monthCents;
  final String label;

  @override
  State<EarnBalanceHero> createState() => _EarnBalanceHeroState();
}

class _EarnBalanceHeroState extends State<EarnBalanceHero> {
  bool _hidden = false;

  @override
  Widget build(BuildContext context) {
    final (sym, whole, dec) =
        splitMoney(FxBook.instance.formatCents(widget.cents));
    const grey = Color(0xFF6E6F6E);
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(widget.label,
                    maxLines: 1,
                    style: uText(15.5, FontWeight.w500,
                        color: const Color(0xFF2B2E2B))),
              ),
            ),
            const SizedBox(width: 6),
            GestureDetector(
              key: const Key('earn-perf-eye'),
              behavior: HitTestBehavior.opaque,
              onTap: () => setState(() => _hidden = !_hidden),
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Icon(
                    _hidden
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    size: 19,
                    color: const Color(0xFF2B2E2B)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: _hidden
              ? Text('••••••',
                  style: uText(56, FontWeight.w600,
                      color: U.ink, spacing: -2, height: 1.1))
              : Text.rich(
                  TextSpan(children: [
                    if (sym.isNotEmpty)
                      TextSpan(
                          text: '$sym ',
                          style: uText(56, FontWeight.w400,
                              color: grey, spacing: -1.5, height: 1.1)),
                    TextSpan(
                        text: whole,
                        style: uText(56, FontWeight.w600,
                            color: U.ink, spacing: -2.5, height: 1.1)),
                    if (dec.isNotEmpty)
                      TextSpan(
                          text: dec,
                          style: uText(56, FontWeight.w500,
                              color: grey, spacing: -2.5, height: 1.1)),
                  ]),
                  key: const Key('earn-perf-balance'),
                  maxLines: 1,
                ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
              color: EG.pill, borderRadius: BorderRadius.circular(20)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.north_east_rounded, size: 14, color: EG.pillInk),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  _hidden
                      ? '+•••• this month'
                      : '+${FxBook.instance.formatCents(widget.monthCents)} this month',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: uText(13.5, FontWeight.w500, color: EG.pillInk),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Green pill, dark pill and a round "+" — the reference's Send / Receive / +.
class EarnActionRow extends StatelessWidget {
  const EarnActionRow({
    super.key,
    required this.primaryLabel,
    required this.onPrimary,
    required this.secondaryLabel,
    required this.onSecondary,
    required this.onPlus,
    this.primaryIcon = Icons.north_east_rounded,
  });
  final String primaryLabel;
  final VoidCallback onPrimary;
  final IconData primaryIcon;
  final String secondaryLabel;
  final VoidCallback onSecondary;
  final VoidCallback onPlus;

  Widget _pill(
          Key key, String label, IconData icon, Color bg, VoidCallback onTap) =>
      Expanded(
        child: GestureDetector(
          key: key,
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            height: 58,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
                color: bg, borderRadius: BorderRadius.circular(29)),
            // Scales down on narrow phones / big text instead of cutting the word.
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 18, color: Colors.white),
                    const SizedBox(width: 10),
                    Text(label,
                        maxLines: 1,
                        style: uText(16, FontWeight.w700, color: Colors.white)),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _pill(const Key('earn-perf-primary'), primaryLabel, primaryIcon,
            EG.green, onPrimary),
        const SizedBox(width: 6),
        _pill(const Key('earn-perf-secondary'), secondaryLabel,
            Icons.south_east_rounded, EG.deep, onSecondary),
        const SizedBox(width: 6),
        GestureDetector(
          key: const Key('earn-perf-plus'),
          behavior: HitTestBehavior.opaque,
          onTap: onPlus,
          child: Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFFFFFFFF),
                  Color(0xFFEFF2EE),
                  Color(0xFFE4E9E2)
                ],
              ),
              border: Border.all(color: const Color(0xCCFFFFFF), width: 1.2),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x14000000),
                    blurRadius: 26,
                    offset: Offset(0, 12)),
                BoxShadow(
                    color: Color(0x0A000000),
                    blurRadius: 4,
                    offset: Offset(0, 1)),
                BoxShadow(
                    color: Color(0xB3FFFFFF),
                    blurRadius: 6,
                    offset: Offset(-2, -3)),
              ],
            ),
            child: const Icon(Icons.add_rounded, size: 28, color: EG.green),
          ),
        ),
      ],
    );
  }
}

/// Soft white round icon with a drop shadow (scan / bell in the reference).
class EarnRoundButton extends StatelessWidget {
  const EarnRoundButton(
      {super.key,
      required this.icon,
      required this.onTap,
      this.dot = false,
      this.tooltip,
      this.child});
  final IconData icon;
  final Widget? child;
  final VoidCallback onTap;
  final bool dot;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    Widget w = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFFFFF), Color(0xFFEFF2EE), Color(0xFFE4E9E2)],
          ),
          border: Border.all(color: const Color(0xCCFFFFFF), width: 1.2),
          boxShadow: const [
            BoxShadow(
                color: Color(0x14000000),
                blurRadius: 26,
                offset: Offset(0, 12)),
            BoxShadow(
                color: Color(0x0A000000), blurRadius: 4, offset: Offset(0, 1)),
            BoxShadow(
                color: Color(0xB3FFFFFF),
                blurRadius: 6,
                offset: Offset(-2, -3)),
          ],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            child ?? Icon(icon, size: 21, color: U.ink),
            if (dot)
              Positioned(
                right: 12,
                top: 11,
                child: Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                        color: Color(0xFF3FBF4F), shape: BoxShape.circle)),
              ),
          ],
        ),
      ),
    );
    if (tooltip != null) w = Tooltip(message: tooltip!, child: w);
    return w;
  }
}

/// The green week card: "Earned in December", the month amount, an
/// "Insights" pill, seven rounded day bars (today dark), a progress bar and
/// the "x% of target" / "n left" footnotes. [dark] swaps the lime gradient
/// for frosted NowssB glass on the dark Earn page.
class EarnWeekCard extends StatefulWidget {
  const EarnWeekCard({
    super.key,
    required this.daily,
    required this.progress,
    required this.leftNote,
    required this.rightNote,
    required this.onInsights,
    this.dark = false,
    this.now,
  });
  final EarnDaily daily;
  final double progress;
  final String leftNote;
  final String rightNote;
  final VoidCallback onInsights;
  final bool dark;
  final DateTime? now;

  @override
  State<EarnWeekCard> createState() => _EarnWeekCardState();
}

class _EarnWeekCardState extends State<EarnWeekCard> {
  int? _picked;

  // The dark Earn page keeps the app's own font; Ultra uses DM Sans.
  TextStyle _t(double size, FontWeight weight,
          {Color color = Colors.white, double? spacing}) =>
      widget.dark
          ? TextStyle(
              fontSize: size,
              fontWeight: weight,
              color: color,
              letterSpacing: spacing)
          : uText(size, weight, color: color, spacing: spacing);

  @override
  Widget build(BuildContext context) {
    final d = widget.daily;
    final now = widget.now ?? DateTime.now();
    final picked = _picked;
    final title = picked == null
        ? 'Earned in ${_months[now.month - 1]}'
        : (picked == d.todayIndex
            ? 'Earned today'
            : 'Earned on ${_dayNames[picked]}');
    final cents = picked == null ? d.monthCents : d.week[picked];
    final (sym, whole, dec) = splitMoney(FxBook.instance.formatCents(cents));
    final maxV = d.week.fold<int>(0, (a, b) => a > b ? a : b);
    // With nothing earned yet the bars keep a calm rhythm instead of
    // collapsing to nothing, so the card still reads as a week.
    const rest = [0.34, 0.5, 0.26, 0.42, 0.56, 0.3, 0.46];
    double h(int i) => maxV <= 0 ? rest[i] : (0.36 + 0.64 * d.week[i] / maxV);
    final barSoft =
        widget.dark ? const Color(0x33FFFFFF) : const Color(0x59FFFFFF);
    final barToday = widget.dark ? EG.lime : EG.deep;
    final p = widget.progress.clamp(0.0, 1.0);

    final body = Padding(
      padding: const EdgeInsets.fromLTRB(24, 22, 22, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(title,
                          key: const Key('earn-perf-card-title'),
                          maxLines: 1,
                          style: _t(13.5, FontWeight.w400,
                              color: const Color(0xF2FFFFFF))),
                    ),
                    const SizedBox(height: 6),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text.rich(
                        TextSpan(children: [
                          TextSpan(
                              text: '$sym$whole',
                              style: _t(32, FontWeight.w600,
                                  color: Colors.white, spacing: -1)),
                          TextSpan(
                              text: dec,
                              style: _t(32, FontWeight.w500,
                                  color: const Color(0x99FFFFFF), spacing: -1)),
                        ]),
                        key: const Key('earn-perf-card-amount'),
                        maxLines: 1,
                      ),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                key: const Key('earn-perf-insights'),
                behavior: HitTestBehavior.opaque,
                onTap: widget.onInsights,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20)),
                  child: Text('Insights',
                      style: _t(13.5, FontWeight.w500, color: EG.green)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 40,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < 7; i++) ...[
                  if (i > 0) const SizedBox(width: 9),
                  Expanded(
                    child: GestureDetector(
                      key: Key('earn-perf-bar-$i'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () =>
                          setState(() => _picked = _picked == i ? null : i),
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 260),
                          curve: Curves.easeOutCubic,
                          height: 40 * h(i),
                          decoration: BoxDecoration(
                            color: i == d.todayIndex ? barToday : null,
                            gradient: i == d.todayIndex
                                ? null
                                : LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      barSoft.withValues(
                                          alpha: barSoft.a + 0.12),
                                      barSoft
                                    ],
                                  ),
                            borderRadius: BorderRadius.circular(8),
                            border: _picked == i
                                ? Border.all(color: Colors.white, width: 2)
                                : Border.all(
                                    color: i == d.todayIndex
                                        ? const Color(0x22FFFFFF)
                                        : const Color(0x40FFFFFF),
                                    width: 0.8),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (var i = 0; i < 7; i++) ...[
                if (i > 0) const SizedBox(width: 9),
                Expanded(
                  child: Text(_days[i],
                      textAlign: TextAlign.center,
                      style: _t(11.5, FontWeight.w500, color: Colors.white)),
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: SizedBox(
              height: 7,
              child: Stack(
                children: [
                  Container(color: const Color(0x4DFFFFFF)),
                  FractionallySizedBox(
                    widthFactor: p == 0 ? 0.02 : p,
                    child: Container(
                      key: const Key('earn-perf-progress'),
                      decoration: BoxDecoration(
                          color: barToday,
                          borderRadius: BorderRadius.circular(4)),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(widget.leftNote,
                      maxLines: 1,
                      style: _t(12.5, FontWeight.w400, color: Colors.white)),
                ),
              ),
              const SizedBox(width: 8),
              Text(widget.rightNote,
                  maxLines: 1,
                  style: _t(12.5, FontWeight.w400, color: Colors.white)),
            ],
          ),
        ],
      ),
    );

    if (widget.dark) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            key: const Key('earn-perf-card'),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: const Color(0x33FFFFFF)),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0x40C4E59A),
                  Color(0x262F8A3A),
                  Color(0x14FFFFFF)
                ],
              ),
            ),
            child: body,
          ),
        ),
      );
    }
    // Frosted glass over a blurred, luminous organic backdrop: lime light
    // pools at the corners, deep green in the middle, a white specular rim
    // along the top edge, all behind one frosted layer.
    Widget blob(double l, double t, double size, Color c) => Positioned(
          left: l,
          top: t,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                  colors: [c, c.withValues(alpha: 0)], stops: const [0.0, 1.0]),
            ),
          ),
        );
    return Container(
      key: const Key('earn-perf-card'),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        boxShadow: const [
          BoxShadow(
              color: Color(0x262F8A3A), blurRadius: 34, offset: Offset(0, 16)),
          BoxShadow(
              color: Color(0x0F000000), blurRadius: 6, offset: Offset(0, 2)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: Stack(
          children: [
            Positioned.fill(
              child: LayoutBuilder(builder: (context, c) {
                final w = c.maxWidth;
                final h = c.maxHeight;
                return Stack(children: [
                  const Positioned.fill(
                      child: ColoredBox(color: Color(0xFF3C9440))),
                  Positioned.fill(
                    child: ImageFiltered(
                      imageFilter: ui.ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                      child: Stack(children: [
                        blob(-w * 0.2, -h * 0.5, w * 0.9,
                            const Color(0xFFD6F0A0)),
                        blob(w * 0.15, -h * 0.75, w * 0.8,
                            const Color(0xFFC2E493)),
                        blob(w * 0.6, -h * 0.5, w * 0.7,
                            const Color(0xFFBFE394)),
                        blob(w * 0.05, h * 0.15, w * 0.9,
                            const Color(0xFF2A7D33)),
                        blob(w * 0.62, h * 0.35, w * 0.7,
                            const Color(0xFF8CCB6E)),
                        blob(-w * 0.3, h * 0.6, w * 0.6,
                            const Color(0xFF6DB85A)),
                        blob(w * 0.25, h * 0.7, w * 0.6,
                            const Color(0xFF2E8A38)),
                      ]),
                    ),
                  ),
                ]);
              }),
            ),
            // The frosted layer that softens the light into depth.
            Positioned.fill(
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(
                    sigmaX: 6, sigmaY: 6, tileMode: TileMode.clamp),
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0x14FFFFFF),
                        Color(0x00FFFFFF),
                        Color(0x0A000000)
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // Specular rim: bright along the top edge, fading down the sides.
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(painter: _RimPainter(radius: 30)),
              ),
            ),
            body,
          ],
        ),
      ),
    );
  }
}

/// Seller-tier progress for the card footnotes.
(double, String, String) earnTargetNotes(EconomyMirror w) {
  final target = w.nextSellerTarget <= 0 ? 100 : w.nextSellerTarget;
  final sold = w.wordsSold;
  final p = (sold / target).clamp(0.0, 1.0);
  final left = (target - sold).clamp(0, target);
  return (
    p,
    '${(p * 100).round()}% of $target sales to next tier',
    left == 0 ? 'Tier reached' : '$left left'
  );
}

/// Four corner brackets with a line through the middle - the reference's
/// scan mark (no QR squares).
class EarnScanMark extends StatelessWidget {
  const EarnScanMark({super.key});
  @override
  Widget build(BuildContext context) => const SizedBox(
      width: 19, height: 17, child: CustomPaint(painter: _ScanPainter()));
}

class _ScanPainter extends CustomPainter {
  const _ScanPainter();
  @override
  void paint(Canvas c, Size s) {
    final p = Paint()
      ..color = U.ink
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    const k = 5.0;
    const r = 2.5;
    Path corner(double x, double y, double dx, double dy) => Path()
      ..moveTo(x, y + dy * k)
      ..lineTo(x, y + dy * r)
      ..quadraticBezierTo(x, y, x + dx * r, y)
      ..lineTo(x + dx * k, y);
    c.drawPath(corner(0, 0, 1, 1), p);
    c.drawPath(corner(s.width, 0, -1, 1), p);
    c.drawPath(corner(0, s.height, 1, -1), p);
    c.drawPath(corner(s.width, s.height, -1, -1), p);
    c.drawLine(Offset(3, s.height / 2), Offset(s.width - 3, s.height / 2), p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// White specular highlight on the card's rim: strong on the top edge,
/// fading out down the sides, like light catching the glass.
class _RimPainter extends CustomPainter {
  const _RimPainter({required this.radius});
  final double radius;
  @override
  void paint(Canvas canvas, Size size) {
    final r =
        RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius))
            .deflate(0.75);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xB3FFFFFF),
          Color(0x26FFFFFF),
          Color(0x00FFFFFF),
          Color(0x1AFFFFFF)
        ],
        stops: [0.0, 0.25, 0.7, 1.0],
      ).createShader(Offset.zero & size);
    canvas.drawRRect(r, paint);
    // A soft inner glow just under the top edge.
    final glow = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0x26FFFFFF), Color(0x00FFFFFF)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, 28));
    canvas.save();
    canvas.clipRRect(r);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, 28), glow);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _RimPainter oldDelegate) =>
      oldDelegate.radius != radius;
}
