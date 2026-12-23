/// Dashboard earnings screen: how much NowssB earns each day and how this
/// week is going, rebuilt dot-to-dot on the reference finance screen Ribon
/// picked (Instagram Dgel2_xH6kB, slide 2): an airy sage page with an avatar
/// and two soft white circles on top, the balance with a gain pill, two
/// pill buttons and a round one, the green card with day bars, Insights and
/// a thin progress line, then a white "Daily sales" list.
///
/// Real numbers only: the admin server's read-only action earnings
/// (cleared Google Play sales, ex-tax INR), or the same maths over
/// Firestore sales when the server is off. A day without sales is 0 and the
/// screen says so plainly. Admin-only.
library;

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../data/firebase.dart';
import 'admin_data.dart';
import 'admin_inbox.dart';
import 'admin_kit.dart' show pushAdmin;
import 'earn_admin.dart';

// Colours sampled from the reference slide.
const kEarnPage = Color(0xFFEAEFE9); // sage page
const kEarnInk = Color(0xFF0C150F); // balance digits
const kEarnLabel = Color(0xFF3A453C); // "Earned in December"
const kEarnSign = Color(0xFF8A938B); // ₹ sign
const kEarnDecimals = Color(0xFF7D867F); // .75
const kEarnPillBg = Color(0xFFCFE0D0); // gain pill
const kEarnPillInk = Color(0xFF256B33);
const kEarnGreen = Color(0xFF2F8637); // primary pill button
const kEarnDark = Color(0xFF12261A); // dark pill, active bar, progress fill
const kEarnCircle = Color(0xFFF6F9F5); // soft white circles
const kEarnCircleEdge = Color(0xFFE2E9E1);
const kEarnMuted = Color(0xFF8D958E);

const _wd = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _mo = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

/// The app's own face (DM Sans), never heavier than the reference.
/// The weight axis is set too, so a variable DM Sans renders the same weight.
TextStyle _t(double size, FontWeight w, Color c, {double spacing = 0, double? height}) => GoogleFonts.dmSans(
      fontSize: size,
      fontWeight: w,
      color: c,
      letterSpacing: spacing,
      height: height,
    ).copyWith(fontVariations: [FontVariation('wght', w.value.toDouble())]);

/// Delicate elevation: barely-there, like the reference.
const _softShadow = [BoxShadow(color: Color(0x0D000000), blurRadius: 8, offset: Offset(0, 2))];

/// "1,234" and ".50" for ₹1,234.50 — the reference draws the decimals lighter.
(String, String) inrParts(num v) {
  final paise = (v * 100).round().abs();
  final whole = (paise ~/ 100).toString();
  final b = StringBuffer(v < 0 ? '-' : '');
  for (var i = 0; i < whole.length; i++) {
    if (i > 0 && (whole.length - i) % 3 == 0) b.write(',');
    b.write(whole[i]);
  }
  return (b.toString(), '.${(paise % 100).toString().padLeft(2, '0')}');
}

String inr(num v) {
  final p = inrParts(v);
  return '₹${p.$1}${p.$2}';
}

String _dayLabel(String day) {
  final d = DateTime.tryParse(day);
  if (d == null) return day;
  return '${_wd[d.weekday - 1]} ${d.day} ${_mo[d.month - 1]}';
}

String _orders(int n) => '$n order${n == 1 ? '' : 's'}';
String _refunds(int n) => '$n refund${n == 1 ? '' : 's'}';

num _n(dynamic v) => v is num ? v : 0;
Map<String, dynamic> _m(dynamic v) => v is Map ? v.cast<String, dynamic>() : const {};
List<Map<String, dynamic>> _l(dynamic v) => v is List ? [for (final e in v) _m(e)] : const [];

/// Who is signed in, for the avatar (nothing when Firebase is not up).
({String name, String photo}) _me() {
  if (!NwsbFirebase.ready) return (name: '', photo: '');
  try {
    final u = FirebaseAuth.instance.currentUser;
    return (name: u?.displayName ?? u?.email ?? '', photo: u?.photoURL ?? '');
  } catch (_) {
    return (name: '', photo: '');
  }
}

/// Loads earnings and refreshes each minute; shows [EarningsPanel].
class EarningsSection extends StatefulWidget {
  const EarningsSection({super.key, this.load});

  /// Test hook; defaults to the admin action earnings.
  final Future<Map<String, dynamic>> Function()? load;

  @override
  State<EarningsSection> createState() => _EarningsSectionState();
}

class _EarningsSectionState extends State<EarningsSection> {
  Map<String, dynamic>? _d;
  Object? _err;
  bool _busy = false;
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _load();
    _tick = Timer.periodic(const Duration(seconds: 60), (_) => _load());
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    if (_busy) return;
    _busy = true;
    try {
      final d = await (widget.load ?? () => AdminData.run('earnings', {'tzOffsetMin': kDayTzMin}))();
      if (mounted) {
        setState(() {
          _d = d;
          _err = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _err = e);
    } finally {
      _busy = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = _d;
    if (d == null) {
      return _Page(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 90, horizontal: 24),
          child: Center(
            child: _err != null
                ? Column(mainAxisSize: MainAxisSize.min, children: [
                    Text('Could not load earnings: $_err', textAlign: TextAlign.center, style: _t(12.5, FontWeight.w400, const Color(0xFF8A5A10))),
                    const SizedBox(height: 12),
                    _WhitePill('Try again', onTap: _load),
                  ])
                : const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2, color: kEarnGreen)),
          ),
        ),
      );
    }
    return EarningsPanel(data: d, onRefresh: _load);
  }
}

/// Full-bleed sage page; the bottom corners round off into the Dashboard.
class _Page extends StatelessWidget {
  const _Page({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
        key: const ValueKey('earn-page'),
        width: double.infinity,
        decoration: const BoxDecoration(
          color: kEarnPage,
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
        ),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
        child: child,
      );
}

/// The screen itself, from an earnings map (server or in-app maths).
class EarningsPanel extends StatefulWidget {
  const EarningsPanel({super.key, required this.data, this.onRefresh});
  final Map<String, dynamic> data;
  final Future<void> Function()? onRefresh;
  @override
  State<EarningsPanel> createState() => _EarningsPanelState();
}

class _EarningsPanelState extends State<EarningsPanel> {
  bool _hidden = false;
  int? _picked; // a tapped day bar; null = the whole week

  void _insights() => showEarningsInsights(context, widget.data);

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    final month = _m(d['month']);
    final today = _m(d['today']);
    final week = _m(d['week']);
    final todayInr = _n(today['inr']);
    final monthName = '${month['name'] ?? 'this month'}';
    final me = _me();
    return _Page(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        // ── top bar: avatar left, two soft circles right ──
        Row(children: [
          _AvatarDot(name: me.name, photo: me.photo),
          const Spacer(),
          _Circle(key: const ValueKey('earn-insights-top'), icon: Icons.insights_rounded, tip: 'Insights', onTap: _insights),
          const SizedBox(width: 10),
          _Circle(
            key: const ValueKey('earn-inbox'),
            icon: Icons.notifications_none_rounded,
            tip: 'Admin inbox',
            dot: true,
            onTap: () => pushAdmin(context, const AdminInboxScreen()),
          ),
        ]),
        const SizedBox(height: 62),
        // ── balance ──
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Flexible(child: Text('Earned in $monthName', maxLines: 1, overflow: TextOverflow.ellipsis, style: _t(14, FontWeight.w400, kEarnLabel))),
          const SizedBox(width: 8),
          InkResponse(
            key: const ValueKey('earn-eye'),
            onTap: () => setState(() => _hidden = !_hidden),
            radius: 18,
            child: Icon(_hidden ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 16, color: const Color(0xFF4A554C)),
          ),
        ]),
        const SizedBox(height: 10),
        Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: _hidden
                ? Text('₹ ••••', style: _t(58, FontWeight.w600, kEarnInk, spacing: -2, height: 1.05))
                : _Amount(_n(month['inr']), size: 58, sign: kEarnSign, whole: kEarnInk, decimals: kEarnDecimals, spacedSign: true, wholeWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: Container(
            height: 28,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(color: todayInr > 0 ? kEarnPillBg : const Color(0xFFDDE3DC), borderRadius: BorderRadius.circular(30)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(todayInr > 0 ? Icons.north_east_rounded : Icons.remove_rounded, size: 12, color: todayInr > 0 ? kEarnPillInk : kEarnMuted),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  todayInr > 0 ? (_hidden ? '+₹•••• today' : '+${inr(todayInr)} today') : 'No sales yet today',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _t(12, FontWeight.w500, todayInr > 0 ? kEarnPillInk : const Color(0xFF68716A)),
                ),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 80),
        // ── actions ──
        Row(children: [
          Expanded(
            child: _ActionPill(
              key: const ValueKey('earn-payouts'),
              label: 'Payouts',
              icon: Icons.north_east_rounded,
              color: kEarnGreen,
              onTap: () => pushAdmin(context, const EarnAdminScreen()),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(child: _ActionPill(key: const ValueKey('earn-daily'), label: 'Daily log', icon: Icons.south_east_rounded, color: kEarnDark, onTap: _insights)),
          const SizedBox(width: 6),
          _Circle(key: const ValueKey('earn-refresh'), icon: Icons.refresh_rounded, tip: 'Refresh earnings', size: 54, iconColor: kEarnPillInk, onTap: widget.onRefresh),
        ]),
        const SizedBox(height: 14),
        _WeekCard(
          week: week,
          hidden: _hidden,
          picked: _picked,
          onPick: (i) => setState(() => _picked = _picked == i ? null : i),
          onInsights: _insights,
        ),
        const SizedBox(height: 14),
        _DailySales(daily: _l(d['daily']), hidden: _hidden, onSeeAll: _insights),
      ]),
    );
  }
}

class _AvatarDot extends StatelessWidget {
  const _AvatarDot({required this.name, required this.photo});
  final String name;
  final String photo;
  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isEmpty ? '' : name.trim()[0].toUpperCase();
    const size = 46.0;
    return Container(
      key: const ValueKey('earn-avatar'),
      width: size,
      height: size,
      padding: const EdgeInsets.all(2.5),
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        // soft white glass ring
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.white, Color(0xFFE9F0E8)]),
        boxShadow: [
          BoxShadow(color: Color(0x1A1E4A26), blurRadius: 14, offset: Offset(0, 6), spreadRadius: -2),
          BoxShadow(color: Color(0x0F000000), blurRadius: 3, offset: Offset(0, 1)),
        ],
      ),
      child: ClipOval(
        child: photo.isNotEmpty ? Image.network(photo, fit: BoxFit.cover, errorBuilder: (_, __, ___) => _AdminFace(initial: initial)) : _AdminFace(initial: initial),
      ),
    );
  }
}

/// No photo: a full sage-to-forest disc with a monogram (or a portrait
/// silhouette), inner gloss and a small verified-admin badge.
class _AdminFace extends StatelessWidget {
  const _AdminFace({required this.initial});
  final String initial;
  @override
  Widget build(BuildContext context) => Stack(fit: StackFit.expand, children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(-0.35, -0.45),
              radius: 1.05,
              colors: [Color(0xFFB9DDA8), Color(0xFF5FA25E), Color(0xFF235F33)],
              stops: [0, 0.55, 1],
            ),
          ),
        ),
        if (initial.isNotEmpty)
          Center(child: Text(initial, style: _t(18, FontWeight.w600, Colors.white, height: 1)))
        else
          const Align(
            alignment: Alignment(0, 1.25),
            child: Icon(Icons.person_rounded, size: 40, color: Color(0xF2FFFFFF)),
          ),
        // inner gloss on the upper half
        const Align(
          alignment: Alignment.topCenter,
          child: FractionallySizedBox(
            heightFactor: 0.55,
            widthFactor: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x55FFFFFF), Color(0x00FFFFFF)]),
              ),
            ),
          ),
        ),
        const CustomPaint(painter: _RimPainter(top: Color(0x99FFFFFF), bottom: Color(0x00FFFFFF), circle: true, width: 1)),
      ]);
}

/// A rounded-rect (or circle) inner rim: bright on top, fading down the
/// sides — the specular edge of thick glass.
class _RimPainter extends CustomPainter {
  const _RimPainter({required this.top, required this.bottom, this.radius = 0, this.width = 1, this.circle = false, this.fadeAt = 0.55});
  final Color top;
  final Color bottom;
  final double radius;
  final double width;
  final bool circle;
  final double fadeAt;
  @override
  void paint(Canvas canvas, Size size) {
    final r = (Offset.zero & size).deflate(width / 2);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [top, bottom], stops: [0, fadeAt]).createShader(Offset.zero & size);
    if (circle) {
      canvas.drawOval(r, p);
    } else {
      canvas.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(math.max(0, radius - width / 2))), p);
    }
  }

  @override
  bool shouldRepaint(_RimPainter o) => o.top != top || o.bottom != bottom || o.radius != radius || o.width != width || o.circle != circle;
}

/// Very faint deterministic speckle: the grain of real frosted glass.
class _FrostGrain extends CustomPainter {
  const _FrostGrain({this.alpha = 0.035});
  final double alpha;
  @override
  void paint(Canvas canvas, Size size) {
    var seed = 0x2545F491;
    double next() {
      seed = (seed * 1103515245 + 12345) & 0x7fffffff;
      return seed / 0x7fffffff;
    }

    final light = Paint()..color = Colors.white.withValues(alpha: alpha);
    final dark = Paint()..color = Colors.black.withValues(alpha: alpha * 0.7);
    final n = (size.width * size.height / 70).round();
    for (var i = 0; i < n; i++) {
      final o = Offset(next() * size.width, next() * size.height);
      canvas.drawRect(Rect.fromLTWH(o.dx, o.dy, 1, 1), i.isEven ? light : dark);
    }
  }

  @override
  bool shouldRepaint(_FrostGrain o) => o.alpha != alpha;
}

/// Soft elevated frosted-glass disc (top bar and the round action).
class _Circle extends StatelessWidget {
  const _Circle({super.key, required this.icon, required this.tip, this.onTap, this.size = 48, this.dot = false, this.iconColor = const Color(0xFF263028)});
  final IconData icon;
  final String tip;
  final FutureOr<void> Function()? onTap;
  final double size;
  final bool dot;
  final Color iconColor;
  @override
  Widget build(BuildContext context) => Tooltip(
        message: tip,
        child: Container(
          width: size,
          height: size,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(color: Color(0x141E3A22), blurRadius: 22, offset: Offset(0, 10), spreadRadius: -4),
              BoxShadow(color: Color(0x0D000000), blurRadius: 5, offset: Offset(0, 2)),
            ],
          ),
          child: ClipOval(
            child: Stack(fit: StackFit.expand, children: [
              BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xF7FFFFFF), Color(0xD9F3F7F2), Color(0xCCEAF0E9)],
                    ),
                  ),
                ),
              ),
              // crisp white specular top edge, a faint darker lower edge
              const CustomPaint(painter: _RimPainter(top: Colors.white, bottom: Color(0x66FFFFFF), circle: true, width: 1.2)),
              const CustomPaint(painter: _RimPainter(top: Color(0x00000000), bottom: Color(0x14243A28), circle: true, width: 1, fadeAt: 1)),
              Material(
                type: MaterialType.transparency,
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onTap == null ? null : () => onTap!(),
                  child: Stack(alignment: Alignment.center, children: [
                    Icon(icon, size: size * 0.42, color: iconColor),
                    if (dot)
                      Positioned(
                        top: size * 0.24,
                        right: size * 0.26,
                        child: Container(width: 6, height: 6, decoration: const BoxDecoration(color: Color(0xFF3FA34D), shape: BoxShape.circle)),
                      ),
                  ]),
                ),
              ),
            ]),
          ),
        ),
      );
}

class _Amount extends StatelessWidget {
  const _Amount(this.v, {required this.size, required this.sign, required this.whole, required this.decimals, this.spacedSign = false, this.wholeWeight = FontWeight.w500});
  final num v;
  final double size;
  final Color sign;
  final Color whole;
  final Color decimals;
  final bool spacedSign;
  final FontWeight wholeWeight;
  @override
  Widget build(BuildContext context) {
    final p = inrParts(v);
    final sp = -size * 0.03;
    return Text.rich(
      TextSpan(children: [
        TextSpan(text: spacedSign ? '₹ ' : '₹', style: _t(size, spacedSign ? FontWeight.w400 : wholeWeight, sign, spacing: sp, height: 1.05)),
        TextSpan(text: p.$1, style: _t(size, wholeWeight, whole, spacing: sp, height: 1.05)),
        TextSpan(text: p.$2, style: _t(size, FontWeight.w500, decimals, spacing: sp, height: 1.05)),
      ]),
      maxLines: 1,
      softWrap: false,
    );
  }
}

class _ActionPill extends StatelessWidget {
  const _ActionPill({super.key, required this.label, required this.icon, required this.color, this.onTap});
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Material(
        color: color,
        borderRadius: BorderRadius.circular(40),
        child: InkWell(
          borderRadius: BorderRadius.circular(40),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 54),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(icon, size: 14, color: Colors.white),
                const SizedBox(width: 10),
                Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: _t(15, FontWeight.w600, Colors.white))),
              ]),
            ),
          ),
        ),
      );
}

class _WhitePill extends StatelessWidget {
  const _WhitePill(this.label, {this.onTap});
  final String label;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          boxShadow: const [
            BoxShadow(color: Color(0x261B4D22), blurRadius: 12, offset: Offset(0, 4), spreadRadius: -2),
            BoxShadow(color: Color(0x0F000000), blurRadius: 2, offset: Offset(0, 1)),
          ],
        ),
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(30),
          child: InkWell(
            borderRadius: BorderRadius.circular(30),
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 28),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 5),
                child: Text(label, maxLines: 1, style: _t(12.5, FontWeight.w500, kEarnPillInk)),
              ),
            ),
          ),
        ),
      );
}

/// The green card: week (or one picked day), seven bars, progress to last week.
class _WeekCard extends StatelessWidget {
  const _WeekCard({required this.week, required this.hidden, required this.picked, required this.onPick, required this.onInsights});
  final Map<String, dynamic> week;
  final bool hidden;
  final int? picked;
  final ValueChanged<int> onPick;
  final VoidCallback onInsights;

  @override
  Widget build(BuildContext context) {
    final days = _l(week['days']);
    final todayIx = _n(week['todayIndex']).toInt();
    final weekInr = _n(week['inr']);
    final lastWeek = _n(week['lastWeekInr']);
    final sel = picked != null && picked! < days.length ? days[picked!] : null;
    final label =
        sel == null ? 'Earned this week' : '${_dayLabel('${sel['day']}')} · ${_orders(_n(sel['orders']).toInt())}${_n(sel['refunds']) > 0 ? ' · ${_refunds(_n(sel['refunds']).toInt())}' : ''}';
    final shown = sel == null ? weekInr : _n(sel['inr']);
    final dark = picked ?? todayIx; // the dark bar: picked day, else today
    final maxV = days.fold<num>(0, (a, x) => math.max(a, _n(x['inr'])));

    // Progress: this week against last week's total (the reference's budget line).
    final double frac;
    final String left;
    final String right;
    if (lastWeek > 0) {
      frac = (weekInr / lastWeek).clamp(0, 1).toDouble();
      final pct = (weekInr / lastWeek * 100).round();
      left = hidden ? '$pct% of last week' : '$pct% of last week’s ${inr(lastWeek)}';
      right = weekInr >= lastWeek ? (hidden ? 'ahead' : '+${inr(weekInr - lastWeek)} ahead') : (hidden ? 'to match' : '${inr(lastWeek - weekInr)} to match');
    } else {
      frac = weekInr > 0 ? 1 : 0;
      left = weekInr > 0 ? 'First sales in two weeks' : 'No sales this week or last';
      right = _orders(_n(week['orders']).toInt());
    }
    final note = _t(12, FontWeight.w400, Colors.white.withValues(alpha: 0.92));

    return DecoratedBox(
      // lifts off the sage page: green-tinted ambient shadow + soft contact
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        boxShadow: const [
          BoxShadow(color: Color(0x3D2F8436), blurRadius: 34, offset: Offset(0, 16), spreadRadius: -10),
          BoxShadow(color: Color(0x1A1E5A2A), blurRadius: 10, offset: Offset(0, 4), spreadRadius: -3),
        ],
      ),
      child: Container(
        key: const ValueKey('earn-week-card'),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFC6E79A), Color(0xFF8CC277), Color(0xFF4E9C4C)],
            stops: [0, 0.4, 1],
          ),
        ),
        child: Stack(children: [
          const Positioned.fill(child: _LuminousBackdrop()),
          const Positioned.fill(child: _FrostSurface()),
          Padding(
            padding: const EdgeInsets.fromLTRB(26, 28, 22, 22),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: _t(13, FontWeight.w400, Colors.white.withValues(alpha: 0.94))),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: hidden
                          ? Text('₹••••', style: _t(31, FontWeight.w500, Colors.white, spacing: -0.8))
                          : _Amount(shown, size: 31, sign: Colors.white, whole: Colors.white, decimals: Colors.white.withValues(alpha: 0.62)),
                    ),
                  ]),
                ),
                const SizedBox(width: 8),
                _WhitePill('Insights', onTap: onInsights),
              ]),
              const SizedBox(height: 16),
              SizedBox(
                height: 52,
                child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  for (var i = 0; i < days.length; i++)
                    Expanded(
                      child: _Bar(
                        key: ValueKey('earn-bar-$i'),
                        value: _n(days[i]['inr']),
                        max: maxV,
                        dark: i == dark,
                        future: days[i]['future'] == true,
                        onTap: () => onPick(i),
                      ),
                    ),
                ]),
              ),
              const SizedBox(height: 7),
              Row(children: [
                for (var i = 0; i < days.length; i++)
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onPick(i),
                      child: Text('${days[i]['dow'] ?? ''}',
                          textAlign: TextAlign.center, maxLines: 1, textScaler: TextScaler.noScaling, style: _t(11.5, FontWeight.w400, Colors.white.withValues(alpha: 0.92))),
                    ),
                  ),
              ]),
              const SizedBox(height: 15),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: SizedBox(
                  height: 4.5,
                  child: Stack(children: [
                    Container(color: Colors.white.withValues(alpha: 0.3)),
                    FractionallySizedBox(widthFactor: frac, child: Container(color: kEarnDark)),
                  ]),
                ),
              ),
              const SizedBox(height: 11),
              // Left and right on one line like the reference; the right one
              // drops under the left when big numbers or large text need room.
              SizedBox(
                width: double.infinity,
                child: Wrap(alignment: WrapAlignment.spaceBetween, spacing: 10, runSpacing: 3, children: [
                  Text(left, style: note),
                  Text(right, style: note),
                ]),
              ),
            ]),
          ),
          // crisp specular rim: bright along the top, fading down the sides
          const Positioned.fill(
            child: IgnorePointer(child: CustomPaint(painter: _RimPainter(top: Color(0xCCFFFFFF), bottom: Color(0x0FFFFFFF), radius: 28, width: 1.3, fadeAt: 0.6))),
          ),
        ]),
      ),
    );
  }
}

/// Blurred organic light blobs behind the card's glass: forest pools low
/// and mid-left, chartreuse and lime glow up top, a cream bloom at the edge.
class _LuminousBackdrop extends StatelessWidget {
  const _LuminousBackdrop();
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
        final w = c.maxWidth, h = c.maxHeight;
        Widget blob(double cx, double cy, double r, Color color) => Positioned(
              left: cx * w - r,
              top: cy * h - r,
              width: r * 2,
              height: r * 2,
              child: DecoratedBox(decoration: BoxDecoration(shape: BoxShape.circle, color: color)),
            );
        return ImageFiltered(
          imageFilter: ui.ImageFilter.blur(sigmaX: 30, sigmaY: 30, tileMode: TileMode.clamp),
          child: Stack(clipBehavior: Clip.none, children: [
            // solid base past the edges, so the blur never fades to the page
            const Positioned(
              left: -60,
              top: -60,
              right: -60,
              bottom: -60,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFFC6E79A), Color(0xFFB4DA8D), Color(0xFF86BE73), Color(0xFF4F9D4C)],
                    stops: [0, 0.22, 0.5, 1],
                  ),
                ),
              ),
            ),
            blob(0.50, 1.08, w * 0.34, const Color(0xFF237A36)), // deep forest pool, bottom-center
            blob(0.12, 0.70, w * 0.20, const Color(0xCC2F8A3E)), // emerald, mid-left
            blob(0.92, 0.78, w * 0.20, const Color(0xB35DAA54)), // softer green, low right
            blob(0.06, 0.02, w * 0.33, const Color(0xB3D3EE9A)), // chartreuse, top-left
            blob(0.94, 0.04, w * 0.30, const Color(0xBFC6E78F)), // lime, upper-right
            blob(0.55, -0.16, w * 0.26, const Color(0x73F7F3C8)), // cream-yellow bloom, top edge
          ]),
        );
      });
}

/// Frosted glass over the blurred backdrop: a top-to-bottom sheen, an
/// inner top glow and a whisper of grain.
class _FrostSurface extends StatelessWidget {
  const _FrostSurface();
  @override
  Widget build(BuildContext context) => const Stack(fit: StackFit.expand, children: [
        // The light behind is already truly blurred (_LuminousBackdrop's
        // ImageFilter.blur); a full-card BackdropFilter here would also pull
        // the sage page in at the rim, so the frost is sheen + glow + grain.
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x1FFFFFFF), Color(0x06FFFFFF), Color(0x00FFFFFF), Color(0x0AFFFFFF)],
              stops: [0, 0.32, 0.7, 1],
            ),
          ),
        ),
        Align(
          alignment: Alignment.topCenter,
          child: FractionallySizedBox(
            widthFactor: 1,
            heightFactor: 0.18,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x24FFFFFF), Color(0x00FFFFFF)]),
              ),
            ),
          ),
        ),
        IgnorePointer(child: CustomPaint(painter: _FrostGrain(alpha: 0.032))),
      ]);
}

class _Bar extends StatelessWidget {
  const _Bar({super.key, required this.value, required this.max, required this.dark, required this.future, required this.onTap});
  final num value;
  final num max;
  final bool dark;
  final bool future;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    const minH = 18.0, maxH = 48.0;
    final h = max > 0 && value > 0 ? minH + (maxH - minH) * (value / max) : minH;
    final wash = future ? 0.6 : 1.0;
    return Semantics(
      button: true,
      label: inr(value),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4.5),
          child: Align(
            alignment: Alignment.bottomCenter,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              height: h,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(9),
                boxShadow: dark ? const [BoxShadow(color: Color(0x40102A18), blurRadius: 8, offset: Offset(0, 3), spreadRadius: -1)] : null,
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(9),
                child: Stack(fit: StackFit.expand, children: [
                  if (dark)
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF233F2C), kEarnDark]),
                      ),
                    )
                  else
                    // frosted glass pill: the luminous backdrop bleeds through
                    BackdropFilter(
                      filter: ui.ImageFilter.blur(sigmaX: 6, sigmaY: 6),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.white.withValues(alpha: 0.48 * wash), Colors.white.withValues(alpha: 0.26 * wash)],
                          ),
                        ),
                      ),
                    ),
                  CustomPaint(
                    painter: _RimPainter(
                      top: Colors.white.withValues(alpha: dark ? 0.22 : 0.75 * wash),
                      bottom: Colors.white.withValues(alpha: 0),
                      radius: 9,
                      width: 1,
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// White "Daily sales" list under the card (the reference's Transactions).
class _DailySales extends StatelessWidget {
  const _DailySales({required this.daily, required this.hidden, required this.onSeeAll});
  final List<Map<String, dynamic>> daily;
  final bool hidden;
  final VoidCallback onSeeAll;
  @override
  Widget build(BuildContext context) {
    final rows = daily.reversed.where((x) => _n(x['orders']) > 0 || _n(x['refunds']) > 0).take(4).toList();
    return Container(
      key: const ValueKey('earn-daily-sales'),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(28), boxShadow: _softShadow),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Text('Daily sales', maxLines: 1, overflow: TextOverflow.ellipsis, style: _t(15.5, FontWeight.w500, const Color(0xFF1A221C)))),
          InkWell(
            key: const ValueKey('earn-see-all'),
            onTap: onSeeAll,
            borderRadius: BorderRadius.circular(12),
            child: Padding(padding: const EdgeInsets.all(4), child: Text('See all', style: _t(12.5, FontWeight.w400, kEarnMuted))),
          ),
        ]),
        const SizedBox(height: 8),
        if (rows.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Text('No sales in the last 30 days yet.', style: _t(12.5, FontWeight.w400, kEarnMuted)),
          )
        else
          for (final x in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: const BoxDecoration(color: Color(0xFFEEF3ED), shape: BoxShape.circle),
                  child: Icon(_n(x['orders']) > 0 ? Icons.north_east_rounded : Icons.undo_rounded, size: 16, color: kEarnPillInk),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(_dayLabel('${x['day']}'), maxLines: 1, overflow: TextOverflow.ellipsis, style: _t(13.5, FontWeight.w500, const Color(0xFF1A221C))),
                    const SizedBox(height: 1),
                    Text(
                      '${_orders(_n(x['orders']).toInt())}${_n(x['refunds']) > 0 ? ' · ${_refunds(_n(x['refunds']).toInt())}' : ''}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _t(11.5, FontWeight.w400, kEarnMuted),
                    ),
                  ]),
                ),
                const SizedBox(width: 10),
                Text(hidden ? '₹••••' : '${_n(x['inr']) > 0 ? '+' : ''}${inr(_n(x['inr']))}', style: _t(13.5, FontWeight.w500, const Color(0xFF1A221C))),
              ]),
            ),
      ]),
    );
  }
}

/// Bottom sheet: the last 30 days, newest first, plus earnings by kind.
Future<void> showEarningsInsights(BuildContext context, Map<String, dynamic> d) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: kEarnPage,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (_) => EarningsInsights(data: d),
  );
}

class EarningsInsights extends StatelessWidget {
  const EarningsInsights({super.key, required this.data});
  final Map<String, dynamic> data;
  @override
  Widget build(BuildContext context) {
    final daily = _l(data['daily']).reversed.toList();
    final total = daily.fold<num>(0, (a, x) => a + _n(x['inr']));
    final orders = daily.fold<num>(0, (a, x) => a + _n(x['orders']));
    final refunds = daily.fold<num>(0, (a, x) => a + _n(x['refunds']));
    final maxV = daily.fold<num>(0, (a, x) => math.max(a, _n(x['inr'])));
    final kinds = _m(data['byKind30d']).entries.where((e) => _n(e.value) > 0).toList()..sort((a, b) => _n(b.value).compareTo(_n(a.value)));
    final month = _m(data['month']);
    final tests = _n(data['testOrders']).toInt();
    final sub = _t(12, FontWeight.w400, const Color(0xFF5E675F));
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.72,
      maxChildSize: 0.94,
      builder: (context, scroll) => ListView(
        controller: scroll,
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
        children: [
          Center(child: Container(width: 38, height: 4, decoration: BoxDecoration(color: const Color(0x26000000), borderRadius: BorderRadius.circular(4)))),
          const SizedBox(height: 14),
          Text('Insights', style: _t(20, FontWeight.w500, kEarnInk)),
          const SizedBox(height: 3),
          Text('Last 30 days · ${inr(total)} · ${_orders(orders.toInt())}${refunds > 0 ? ' · ${_refunds(refunds.toInt())}' : ''}', style: sub),
          if (_n(month['prevInr']) > 0 || _n(month['inr']) > 0)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                  '${month['name'] ?? 'This month'} so far ${inr(_n(month['inr']))} · same point last month ${inr(_n(month['prevToDateInr']))} · last month in all ${inr(_n(month['prevInr']))}',
                  style: sub),
            ),
          if (kinds.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final e in kinds)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(color: kEarnPillBg, borderRadius: BorderRadius.circular(20)),
                  child: Text('${e.key} ${inr(_n(e.value))}', style: _t(12, FontWeight.w500, kEarnPillInk)),
                ),
            ]),
          ],
          const SizedBox(height: 14),
          if (total == 0 && refunds == 0)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text('No cleared sales in the last 30 days. Each Google Play purchase shows up here the day it clears.',
                  textAlign: TextAlign.center, style: _t(13, FontWeight.w400, const Color(0xFF5E675F))),
            )
          else
            for (final x in daily)
              Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(_dayLabel('${x['day']}'), maxLines: 1, overflow: TextOverflow.ellipsis, style: _t(13.5, FontWeight.w500, kEarnInk)),
                      const SizedBox(height: 2),
                      Text(
                        _n(x['orders']) == 0 && _n(x['refunds']) == 0 ? 'No sales' : '${_orders(_n(x['orders']).toInt())}${_n(x['refunds']) > 0 ? ' · ${_refunds(_n(x['refunds']).toInt())}' : ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _t(11.5, FontWeight.w400, const Color(0xFF7A827B)),
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: SizedBox(
                          height: 4,
                          child: Stack(children: [
                            Container(color: const Color(0xFFE6ECE3)),
                            FractionallySizedBox(widthFactor: maxV > 0 ? (_n(x['inr']) / maxV).clamp(0, 1).toDouble() : 0, child: Container(color: kEarnGreen)),
                          ]),
                        ),
                      ),
                    ]),
                  ),
                  const SizedBox(width: 12),
                  Text(inr(_n(x['inr'])), style: _t(14, FontWeight.w500, _n(x['inr']) > 0 ? kEarnInk : const Color(0xFFA2A7A3))),
                ]),
              ),
          const SizedBox(height: 6),
          Text(
            [
              'Cleared Google Play sales, before tax. Refunded orders are counted, not earned.',
              if (tests > 0) '$tests test purchase${tests == 1 ? '' : 's'} left out.' else 'Test purchases are left out.',
              if (data['local'] == true) 'Counted in the app from Firestore (admin server off).',
              if (data['truncated'] == true) 'Over 5,000 sales: older days may be short.',
            ].join(' '),
            style: _t(11, FontWeight.w400, const Color(0xFF7A827B)),
          ),
        ],
      ),
    );
  }
}
