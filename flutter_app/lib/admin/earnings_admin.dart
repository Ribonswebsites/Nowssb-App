/// Dashboard card: how much NowssB earns each day and how this week is
/// going, laid out like the reference finance screen Ribon picked (big
/// balance with a gain pill, two action buttons and a round one, then the
/// green card with day bars, an Insights pill and a progress bar).
///
/// Real numbers only: the admin server's read-only action earnings
/// (cleared Google Play sales, ex-tax INR), or the same maths over
/// Firestore sales when the server is off. A day without sales is 0 and the
/// card says so plainly. Admin-only.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'admin_data.dart';
import 'admin_kit.dart';
import 'earn_admin.dart';

// Colours read off the reference slide.
const kEarnPage = Color(0xFFE9EFE7); // sage page
const kEarnInk = Color(0xFF111512); // big numbers
const kEarnGrey = Color(0xFF8C918C); // currency sign, decimals, labels
const kEarnGreen = Color(0xFF2F8A36); // primary button
const kEarnGreenText = Color(0xFF2E7A32); // pill text
const kEarnPillBg = Color(0xFFD3E4CE); // gain pill
const kEarnDark = Color(0xFF12261A); // dark button, current bar, progress
const kEarnLime = Color(0xFFCBE7A0); // card top-left glow
const kEarnCardMid = Color(0xFF3F9A42);
const kEarnDecimals = Color(0xFFC6EBA6); // light decimals on the green card

const _wd = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _mo = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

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
          padding: const EdgeInsets.symmetric(vertical: 34),
          child: Center(
            child: _err != null
                ? Column(mainAxisSize: MainAxisSize.min, children: [
                    Text('Could not load earnings: $_err', textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF9A5B00), fontSize: 12)),
                    const SizedBox(height: 10),
                    _SmallPill('Try again', onTap: _load),
                  ])
                : const SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 2.4, color: kEarnGreen)),
          ),
        ),
      );
    }
    return EarningsPanel(data: d, onRefresh: _load);
  }
}

class _Page extends StatelessWidget {
  const _Page({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: kEarnPage,
          borderRadius: BorderRadius.circular(30),
          boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 22, offset: Offset(0, 10))],
        ),
        padding: const EdgeInsets.fromLTRB(12, 20, 12, 12),
        child: child,
      );
}

/// The card itself, from an earnings map (server or in-app maths).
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
    return _Page(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        // ── balance ──
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Flexible(
            child: Text('Earned in $monthName',
                maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFF2C312D), fontSize: 14, fontWeight: FontWeight.w500)),
          ),
          const SizedBox(width: 6),
          InkResponse(
            key: const ValueKey('earn-eye'),
            onTap: () => setState(() => _hidden = !_hidden),
            radius: 18,
            child: Icon(_hidden ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 17, color: const Color(0xFF3A403B)),
          ),
        ]),
        const SizedBox(height: 6),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: _hidden
              ? const Text('₹ ••••', style: TextStyle(color: kEarnInk, fontSize: 46, fontWeight: FontWeight.w700, letterSpacing: -1.5))
              : _Amount(_n(month['inr']), size: 46, sign: kEarnGrey, whole: kEarnInk, decimals: kEarnGrey, spacedSign: true),
        ),
        const SizedBox(height: 8),
        Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(color: todayInr > 0 ? kEarnPillBg : const Color(0xFFDDE2DB), borderRadius: BorderRadius.circular(30)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(todayInr > 0 ? Icons.north_east_rounded : Icons.remove_rounded, size: 13, color: todayInr > 0 ? kEarnGreenText : kEarnGrey),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  todayInr > 0 ? (_hidden ? '+₹•••• today' : '+${inr(todayInr)} today') : 'No sales yet today',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: todayInr > 0 ? kEarnGreenText : const Color(0xFF6B716C), fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 22),
        // ── actions ──
        Row(children: [
          Expanded(
            child: _ActionButton(
              key: const ValueKey('earn-payouts'),
              label: 'Payouts',
              icon: Icons.north_east_rounded,
              color: kEarnGreen,
              onTap: () => pushAdmin(context, const EarnAdminScreen()),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: _ActionButton(key: const ValueKey('earn-daily'), label: 'Daily log', icon: Icons.south_east_rounded, color: kEarnDark, onTap: _insights),
          ),
          const SizedBox(width: 6),
          _RoundButton(onTap: widget.onRefresh),
        ]),
        const SizedBox(height: 10),
        _WeekCard(
          week: week,
          hidden: _hidden,
          picked: _picked,
          onPick: (i) => setState(() => _picked = _picked == i ? null : i),
          onInsights: _insights,
        ),
        if (d['local'] == true || _n(d['testOrders']) > 0 || d['truncated'] == true)
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 8, 6, 0),
            child: Text(
              [
                if (d['local'] == true) 'Counted in the app from Firestore (admin server off).',
                if (_n(d['testOrders']) > 0) '${_n(d['testOrders']).toInt()} test purchase${_n(d['testOrders']) == 1 ? '' : 's'} left out.',
                if (d['truncated'] == true) 'Over 5,000 sales: older days may be short.',
              ].join(' '),
              style: const TextStyle(color: Color(0xFF6B716C), fontSize: 10.5),
            ),
          ),
      ]),
    );
  }
}

class _Amount extends StatelessWidget {
  const _Amount(this.v, {required this.size, required this.sign, required this.whole, required this.decimals, this.spacedSign = false});
  final num v;
  final double size;
  final Color sign;
  final Color whole;
  final Color decimals;
  final bool spacedSign;
  @override
  Widget build(BuildContext context) {
    final p = inrParts(v);
    final base = TextStyle(fontSize: size, fontWeight: FontWeight.w700, letterSpacing: -size * 0.035, height: 1.05);
    return Text.rich(
      TextSpan(children: [
        TextSpan(text: spacedSign ? '₹ ' : '₹', style: base.copyWith(color: sign, fontWeight: spacedSign ? FontWeight.w500 : FontWeight.w700)),
        TextSpan(text: p.$1, style: base.copyWith(color: whole)),
        TextSpan(text: p.$2, style: base.copyWith(color: decimals, fontWeight: FontWeight.w500)),
      ]),
      maxLines: 1,
      softWrap: false,
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({super.key, required this.label, required this.icon, required this.color, this.onTap});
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
            constraints: const BoxConstraints(minHeight: 50),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(icon, size: 15, color: Colors.white),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(label,
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 14.5, fontWeight: FontWeight.w700)),
                ),
              ]),
            ),
          ),
        ),
      );
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({this.onTap});
  final Future<void> Function()? onTap;
  @override
  Widget build(BuildContext context) => Tooltip(
        message: 'Refresh earnings',
        child: DecoratedBox(
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Color(0xFFF4F7F2),
            boxShadow: [BoxShadow(color: Color(0x1F000000), blurRadius: 14, offset: Offset(0, 5))],
          ),
          child: Material(
            key: const ValueKey('earn-refresh'),
            type: MaterialType.transparency,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onTap == null ? null : () => onTap!(),
              child: const SizedBox(width: 50, height: 50, child: Icon(Icons.refresh_rounded, size: 22, color: kEarnGreenText)),
            ),
          ),
        ),
      );
}

class _SmallPill extends StatelessWidget {
  const _SmallPill(this.label, {this.onTap});
  final String label;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        child: InkWell(
          borderRadius: BorderRadius.circular(30),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
            child: Text(label, maxLines: 1, style: const TextStyle(color: kEarnGreenText, fontSize: 12.5, fontWeight: FontWeight.w600)),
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
    final label = sel == null
        ? 'Earned this week'
        : '${_dayLabel('${sel['day']}')} · ${_orders(_n(sel['orders']).toInt())}${_n(sel['refunds']) > 0 ? ' · ${_refunds(_n(sel['refunds']).toInt())}' : ''}';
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
      right = weekInr >= lastWeek ? (hidden ? 'Ahead' : '+${inr(weekInr - lastWeek)} ahead') : (hidden ? 'To match' : '${inr(lastWeek - weekInr)} to match');
    } else {
      frac = weekInr > 0 ? 1 : 0;
      left = weekInr > 0 ? 'First sales in two weeks' : 'No sales this week or last';
      right = _orders(_n(week['orders']).toInt());
    }

    return Container(
      key: const ValueKey('earn-week-card'),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [kEarnLime, Color(0xFF6DB458), kEarnCardMid, Color(0xFF5BAA52)],
          stops: [0, 0.38, 0.72, 1],
        ),
        boxShadow: const [BoxShadow(color: Color(0x241F5E24), blurRadius: 22, spreadRadius: -6, offset: Offset(0, 10))],
      ),
      child: Stack(children: [
        // soft gloss, like the reference's light top-right corner
        Positioned(
          right: -40,
          top: -50,
          child: Container(
            width: 170,
            height: 150,
            decoration: const BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [Color(0x55E6F6C8), Color(0x00E6F6C8)])),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500)),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: hidden
                        ? const Text('₹••••', style: TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w700))
                        : _Amount(shown, size: 30, sign: Colors.white, whole: Colors.white, decimals: kEarnDecimals),
                  ),
                ]),
              ),
              const SizedBox(width: 8),
              _SmallPill('Insights', onTap: onInsights),
            ]),
            const SizedBox(height: 18),
            SizedBox(
              height: 74,
              child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                for (var i = 0; i < days.length; i++)
                  Expanded(
                    child: _Bar(
                      key: ValueKey('earn-bar-$i'),
                      letter: '${days[i]['dow'] ?? ''}',
                      value: _n(days[i]['inr']),
                      max: maxV,
                      dark: i == dark,
                      future: days[i]['future'] == true,
                      onTap: () => onPick(i),
                    ),
                  ),
              ]),
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: SizedBox(
                height: 6,
                child: Stack(children: [
                  Container(color: const Color(0x59FFFFFF)),
                  FractionallySizedBox(widthFactor: frac, child: Container(color: kEarnDark)),
                ]),
              ),
            ),
            const SizedBox(height: 10),
            // Left and right on one line like the reference; the right one
            // drops under the left when big numbers or large text need room.
            SizedBox(
              width: double.infinity,
              child: Wrap(alignment: WrapAlignment.spaceBetween, spacing: 10, runSpacing: 3, children: [
                Text(left, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500)),
                Text(right, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500)),
              ]),
            ),
          ]),
        ),
      ]),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({super.key, required this.letter, required this.value, required this.max, required this.dark, required this.future, required this.onTap});
  final String letter;
  final num value;
  final num max;
  final bool dark;
  final bool future;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    const minH = 20.0, maxH = 48.0;
    final h = max > 0 && value > 0 ? minH + (maxH - minH) * (value / max) : minH;
    return Semantics(
      button: true,
      label: '$letter ${inr(value)}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              height: h,
              decoration: BoxDecoration(
                color: dark ? kEarnDark : Colors.white.withValues(alpha: future ? 0.16 : (value > 0 ? 0.38 : 0.26)),
                borderRadius: BorderRadius.circular(9),
              ),
            ),
            const SizedBox(height: 6),
            Text(letter, maxLines: 1, textScaler: TextScaler.noScaling, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500)),
          ]),
        ),
      ),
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
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.72,
      maxChildSize: 0.94,
      builder: (context, scroll) => ListView(
        controller: scroll,
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
        children: [
          Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: const Color(0x33000000), borderRadius: BorderRadius.circular(4)))),
          const SizedBox(height: 14),
          const Text('Insights', style: TextStyle(color: kEarnInk, fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text('Last 30 days · ${inr(total)} · ${_orders(orders.toInt())}${refunds > 0 ? ' · ${_refunds(refunds.toInt())}' : ''}',
              style: const TextStyle(color: Color(0xFF5E645F), fontSize: 12.5)),
          if (_n(month['prevInr']) > 0 || _n(month['inr']) > 0)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                  '${month['name'] ?? 'This month'} so far ${inr(_n(month['inr']))} · same point last month ${inr(_n(month['prevToDateInr']))} · last month in all ${inr(_n(month['prevInr']))}',
                  style: const TextStyle(color: Color(0xFF5E645F), fontSize: 12)),
            ),
          if (kinds.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final e in kinds)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(color: kEarnPillBg, borderRadius: BorderRadius.circular(20)),
                  child: Text('${e.key} ${inr(_n(e.value))}', style: const TextStyle(color: kEarnGreenText, fontSize: 12, fontWeight: FontWeight.w600)),
                ),
            ]),
          ],
          const SizedBox(height: 14),
          if (total == 0 && refunds == 0)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Text('No cleared sales in the last 30 days. Each Google Play purchase shows up here the day it clears.',
                  textAlign: TextAlign.center, style: TextStyle(color: Color(0xFF5E645F), fontSize: 13)),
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
                      Text(_dayLabel('${x['day']}'), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: kEarnInk, fontSize: 13.5, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 2),
                      Text(
                        _n(x['orders']) == 0 && _n(x['refunds']) == 0
                            ? 'No sales'
                            : '${_orders(_n(x['orders']).toInt())}${_n(x['refunds']) > 0 ? ' · ${_refunds(_n(x['refunds']).toInt())}' : ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Color(0xFF7A807B), fontSize: 11.5),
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
                  Text(inr(_n(x['inr'])),
                      style: TextStyle(color: _n(x['inr']) > 0 ? kEarnInk : const Color(0xFFA2A7A3), fontSize: 14, fontWeight: FontWeight.w700)),
                ]),
              ),
          const SizedBox(height: 6),
          const Text('Cleared Google Play sales, before tax. Refunded orders are counted, not earned. Test purchases are left out.',
              style: TextStyle(color: Color(0xFF7A807B), fontSize: 11)),
        ],
      ),
    );
  }
}
