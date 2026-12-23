/// Daily earnings for the admin Dashboard card, worked out from cleared
/// Google Play sales (sales/{orderId}.payINR, ex-tax INR). The same maths
/// as the server action earnings in functions/_lib/admin_core.js, used when
/// the admin server is off and the console reads Firestore as the admin.
/// Test purchases are left out (and counted); reversed sales are refunds,
/// never earnings. A day with no sales is 0 — nothing is estimated.
library;

import 'dart:math' as math;

const kEarnDay = 86400000;
const kEarnRowLimit = 5000;
const _dow = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
const kMonthNames = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];

int _ms(dynamic v) {
  if (v == null) return 0;
  if (v is int) return v;
  if (v is num) return v.toInt();
  if (v is DateTime) return v.millisecondsSinceEpoch;
  try {
    // Firestore Timestamp, without importing cloud_firestore here.
    final m = (v as dynamic).millisecondsSinceEpoch;
    if (m is int) return m;
  } catch (_) {}
  final p = DateTime.tryParse('$v');
  return p?.millisecondsSinceEpoch ?? int.tryParse('$v') ?? 0;
}

num _num(dynamic v) => v is num ? v : (num.tryParse('${v ?? ''}') ?? 0);

int _dayStart(int ms, int tzMin) {
  final l = ms + tzMin * 60000;
  return l - (l % kEarnDay) - tzMin * 60000;
}

String _dayKey(int ms, int tzMin) => DateTime.fromMillisecondsSinceEpoch(ms + tzMin * 60000, isUtc: true).toIso8601String().substring(0, 10);

/// The first sale time the card needs (the earliest of last week, last
/// month and 30 days back), so the Firestore read can be narrowed.
int earningsFrom(int now, [int tzMin = 330]) {
  final b = _bounds(now, tzMin.clamp(-840, 840));
  return math.min(math.min(b.lastWeekStart, b.prevMonthStart), b.dailyStart);
}

({int todayStart, int dow, int weekStart, int lastWeekStart, int monthStart, int prevMonthStart, int dailyStart, int month}) _bounds(int now, int tz) {
  final off = tz * 60000;
  final todayStart = _dayStart(now, tz);
  final loc = DateTime.fromMillisecondsSinceEpoch(now + off, isUtc: true);
  final dow = loc.weekday - 1; // Monday = 0
  final weekStart = todayStart - dow * kEarnDay;
  return (
    todayStart: todayStart,
    dow: dow,
    weekStart: weekStart,
    lastWeekStart: weekStart - 7 * kEarnDay,
    monthStart: DateTime.utc(loc.year, loc.month, 1).millisecondsSinceEpoch - off,
    prevMonthStart: DateTime.utc(loc.year, loc.month - 1, 1).millisecondsSinceEpoch - off,
    dailyStart: todayStart - 29 * kEarnDay,
    month: loc.month,
  );
}

class _Bucket {
  _Bucket(this.day);
  final String day;
  int paise = 0;
  int orders = 0;
  int refunds = 0;
  Map<String, dynamic> out() => {'day': day, 'inr': paise / 100, 'orders': orders, 'refunds': refunds};
}

/// [rows] are sales documents' data. Returns the same map the server sends.
Map<String, dynamic> earningsFromSales(Iterable<Map<String, dynamic>> rows, {required int now, int tzMin = 330, bool truncated = false}) {
  final tz = tzMin.clamp(-840, 840);
  final b = _bounds(now, tz);
  final daily = [for (var i = 29; i >= 0; i--) _Bucket(_dayKey(b.todayStart - i * kEarnDay + 1, tz))];
  final week = [for (var i = 0; i < 7; i++) _Bucket(_dayKey(b.weekStart + i * kEarnDay + 1, tz))];
  var month = 0, monthOrders = 0, monthRefunds = 0, prevMonth = 0, prevMonthToDate = 0, lastWeek = 0, lastWeekToDate = 0, tests = 0;
  final byKind = <String, int>{};
  final elapsed = now - b.weekStart;
  final monthElapsed = now - b.monthStart;
  for (final d in rows) {
    final at = _ms(d['at']);
    if (at == 0 || at > now) continue;
    if (d['test'] == true) {
      tests++;
      continue;
    }
    final reversed = d['status'] == 'reversed';
    final paise = reversed ? 0 : math.max(0, (_num(d['payINR']) * 100).round());
    void bump(_Bucket x) {
      if (reversed) {
        x.refunds++;
      } else {
        x.paise += paise;
        x.orders++;
      }
    }

    final di = ((at - b.dailyStart) / kEarnDay).floor();
    if (di >= 0 && di < 30) bump(daily[di]);
    final wi = ((at - b.weekStart) / kEarnDay).floor();
    if (wi >= 0 && wi < 7) bump(week[wi]);
    if (at >= b.monthStart) {
      if (reversed) {
        monthRefunds++;
      } else {
        month += paise;
        monthOrders++;
      }
    } else if (at >= b.prevMonthStart) {
      prevMonth += paise;
      if (at - b.prevMonthStart <= monthElapsed) prevMonthToDate += paise;
    }
    if (at >= b.lastWeekStart && at < b.weekStart) {
      lastWeek += paise;
      if (at - b.lastWeekStart <= elapsed) lastWeekToDate += paise;
    }
    if (at >= b.dailyStart && !reversed) {
      final k = '${d['kind'] ?? 'other'}';
      byKind[k] = (byKind[k] ?? 0) + paise;
    }
  }
  final weekPaise = week.fold<int>(0, (a, x) => a + x.paise);
  return {
    'ok': true,
    'at': now,
    'currency': 'INR',
    'tzOffsetMin': tz,
    'source': 'sales',
    'today': daily.last.out(),
    'week': {
      'start': week.first.day,
      'todayIndex': b.dow,
      'inr': weekPaise / 100,
      'orders': week.fold<int>(0, (a, x) => a + x.orders),
      'refunds': week.fold<int>(0, (a, x) => a + x.refunds),
      'lastWeekInr': lastWeek / 100,
      'lastWeekToDateInr': lastWeekToDate / 100,
      'days': [
        for (var i = 0; i < 7; i++) {...week[i].out(), 'dow': _dow[i], 'future': i > b.dow},
      ],
    },
    'month': {
      'name': kMonthNames[b.month - 1],
      'inr': month / 100,
      'orders': monthOrders,
      'refunds': monthRefunds,
      'prevInr': prevMonth / 100,
      'prevToDateInr': prevMonthToDate / 100,
    },
    'daily': [for (final x in daily) x.out()],
    'byKind30d': {for (final e in byKind.entries) e.key: e.value / 100},
    'testOrders': tests,
    'truncated': truncated,
  };
}
