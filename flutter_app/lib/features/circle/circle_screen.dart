import 'package:nowssb/widgets/nowssb_icon.dart';
import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'package:flutter/services.dart';

import '../../screens/nwsb_sign_in_sheet.dart';
import '../../data/app_haptics.dart';
import '../economy/economy_api.dart';
import '../programs/program_kit.dart';
import '../programs/earn_program.dart' show payoutReady;
import '../earn/earn_start.dart';
import '../earn/earn_v2_page.dart';
import '../account/payout_details_page.dart';
import '../economy/money.dart';
import '../../widgets/earn_tier_svg.dart';

/// NowssB Earn, simplified (Ribon, Dec 18): one clean white page, no
/// background video, three plain cards and nothing else.
///  1. Word sales and commission: what you earned, what you can withdraw,
///     payout details and recent sales.
///  2. Target and promotion: your level and progress to the next one.
///  3. Your link: copy or share your link and code. Friends who join with
///     it get a discount; when they buy words you earn commission.
const _ink = Color(0xFF111111);
const _soft = Color(0xFF5F6368);
const _line = Color(0xFFE6E6E6);

class CircleScreen extends StatefulWidget {
  const CircleScreen({super.key, this.initialTab});

  /// Kept for callers that open one part of Earn (e.g. 'invite'); the whole
  /// page is one scroll now, so it opens at the top.
  final String? initialTab;

  @override
  State<CircleScreen> createState() => _CircleScreenState();
}

class _CircleScreenState extends State<CircleScreen> {
  @override
  void initState() {
    super.initState();
    EarnData.prefetch();
    if (EconomyMirror.instance.summary.isEmpty && EconomyMirror.instance.uid != null) {
      EconomyMirror.instance.refresh().catchError((Object _) {});
    }
  }

  @override
  Widget build(BuildContext context) => NowssbEarnV2Page(initialTab: widget.initialTab);
}

/// Older links that opened one Earn section page land on the same single
/// Earn page.
class EarnTabsPage extends StatelessWidget {
  const EarnTabsPage({super.key, required this.initialTab});
  final String initialTab;

  @override
  Widget build(BuildContext context) => NowssbEarnV2Page(initialTab: initialTab);
}

/// Kept for the older Earn card checks (no longer shown on the Earn page).
class EarnImageCard extends StatelessWidget {
  const EarnImageCard({super.key, required this.section, required this.onTap, this.inGrid = false});
  final EarnSection section;
  final VoidCallback onTap;
  final bool inGrid;

  @override
  Widget build(BuildContext context) => Padding(
        padding: inGrid ? EdgeInsets.zero : const EdgeInsets.fromLTRB(16, 6, 16, 6),
        child: Semantics(
          button: true,
          label: section.title,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              AppHaptics.selection();
              onTap();
            },
            child: Container(
              constraints: const BoxConstraints(minHeight: 150),
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: const Color(0xF0111114),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Stack(children: [
                Positioned.fill(child: earnArt(section.art)),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 64, 12, 14),
                  child: Text(section.title, style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w900)),
                ),
              ]),
            ),
          ),
        ),
      );
}

void _noop() {}

class _EarnPage extends StatelessWidget {
  const _EarnPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const ValueKey('earn-white-page'),
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
              children: [
                Row(children: [
                  _RoundIcon(
                    key: const ValueKey('earn-back'),
                    icon: Icons.arrow_back_rounded,
                    label: 'Back',
                    onTap: () => Navigator.of(context).maybePop(),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text('NowssB Earn',
                        key: ValueKey('earn-page-title'),
                        style: TextStyle(color: _ink, fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: -0.4)),
                  ),
                ]),
                const SizedBox(height: 6),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4),
                  child: Text('Share your link. When someone buys words with it, you earn commission.',
                      style: TextStyle(color: _soft, fontSize: 14, height: 1.4)),
                ),
                const SizedBox(height: 18),
                ListenableBuilder(
                  listenable: EconomyMirror.instance,
                  builder: (context, _) {
                    if (EconomyMirror.instance.uid == null) {
                      return const _EarnBody(r: {}, reload: _noop, signedOut: true);
                    }
                    return ServerView(
                      action: 'earnSummary',
                      placeholder: const {},
                      builder: (context, r, reload) => _EarnBody(r: r, reload: reload),
                    );
                  },
                ),
                const SizedBox(height: 16),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4),
                  child: Text('Commission is paid only on completed purchases by other people. Earnings are not guaranteed.',
                      key: ValueKey('earn-disclaimer'),
                      style: TextStyle(color: _soft, fontSize: 12, height: 1.4)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SignedOut extends StatelessWidget {
  const _SignedOut();
  @override
  Widget build(BuildContext context) => _Card(
        key: const ValueKey('earn-signed-out'),
        title: 'Your earnings',
        children: [
          const Text('Sign in to see your sales, commission and link.', style: TextStyle(color: _soft, fontSize: 14, height: 1.4)),
          const SizedBox(height: 12),
          _Button(
            key: const ValueKey('earn-signin'),
            label: 'Sign in',
            filled: true,
            onTap: () => NwsbSignInPage.open(context),
          ),
        ],
      );
}

// ── NowssB Earn in the "Your practice mind" bento style (Ribon, Dec 18) ──
// Same layout as Profile > Your practice mind, in black (Ribon, Dec 21:
// 'make the purple black'): header #111111, earnings #1B1B1E,
// target #111111, ring arc and pill accents white on dark grey,
// dark glass pill #151518 at 94%, radius 26, gaps 10 / 14.
const _plum = Color(0xFF111111);
const _plumRhythm = Color(0xFF1B1B1E);
const _plumDeep = Color(0xFF111111);
const _lavender = Color(0xFFFFFFFF);
const _accentBg = Color(0xFF26262A);
const _glass = Color(0xF0151518);
const _softBg = Color(0xFFF4F4F6);
const _w70 = Color(0xB3FFFFFF);
const _w85 = Color(0xD9FFFFFF);

String _pct(num v) => v == v.roundToDouble() ? '${v.round()}' : '$v';

/// Everything the page shows about the level, worked out once.
class _Target {
  _Target(Map<String, dynamic> r)
      : words = sInt(r['words']),
        ranks = earnLevelsOf(r),
        standing = sMap(r['standing']) {
    for (var i = 0; i < ranks.length; i++) {
      if (words >= sInt(ranks[i]['minWords'])) byWords = i;
    }
    for (final x in ranks) {
      if (sInt(x['minWords']) > words) {
        nextRank = x;
        break;
      }
    }
    final serverTitle = '${standing['title'] ?? ''}'.trim();
    title = serverTitle.isNotEmpty && serverTitle != 'null' ? serverTitle : '${ranks[byWords]['title']}';
    final topWords = sInt(ranks.last['minWords']);
    // "Top level reached" only when the words sold really reach the highest
    // level. A missing next level in the answer never counts as the top.
    top = nextRank == null && words >= topWords;
    final next = nextRank == null ? 0 : sInt(nextRank!['minWords']);
    final base = sInt(ranks[byWords]['minWords']);
    if (top) {
      progress = 1.0;
    } else if (nextRank == null || next <= base) {
      progress = 0.0;
    } else {
      progress = ((words - base) / (next - base)).clamp(0.0, 1.0).toDouble();
    }
    toGo = nextRank == null ? 0 : (next - words).clamp(0, next);
    line = top
        ? '$words words sold · top level reached'
        : nextRank == null
            ? '$words words sold'
            : '$words of $next words sold · $toGo more to become $nextTitle';
    final sr = sNum(standing['ratePct']);
    rate = sr > 0 ? sr : sNum(ranks[byWords]['ratePct']);
  }

  final int words;
  final List<Map<String, dynamic>> ranks;
  final Map<String, dynamic> standing;
  int byWords = 0;
  Map<String, dynamic>? nextRank;
  late final String title;
  late final bool top;
  late final double progress;
  late final int toGo;
  late final String line;
  late final num rate;

  String get nextTitle => nextRank == null ? '' : '${nextRank!['title']}';
  int get next => nextRank == null ? 0 : sInt(nextRank!['minWords']);
  int get percent => (progress * 100).round();
}

class _EarnBody extends StatelessWidget {
  const _EarnBody({required this.r, required this.reload, this.signedOut = false});
  final Map<String, dynamic> r;
  final VoidCallback reload;
  final bool signedOut;

  @override
  Widget build(BuildContext context) {
    final t = _Target(r);
    // Same order as Profile: white identity card, section heading, Focus
    // photo card, Rhythm / This week pair, split photo strip + dashed tile.
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _SummaryCard(r: r, t: t, reload: reload, signedOut: signedOut),
      const Padding(
        padding: EdgeInsets.fromLTRB(4, 24, 4, 12),
        child: Text('Word sales and commission',
            key: ValueKey('earn-mind-heading'),
            style: TextStyle(color: Color(0xFF141416), fontSize: 18, fontWeight: FontWeight.w600)),
      ),
      _FocusCard(t: t),
      const SizedBox(height: 14),
      _StatsRow(r: r, t: t),
      const SizedBox(height: 14),
      const _LinkCard(),
      const SizedBox(height: 22),
      _LevelsCard(t: t),
    ]);
  }
}

// ── 0. Top white summary card, like Profile's identity card ─────────────

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.r, required this.t, required this.reload, required this.signedOut});
  final Map<String, dynamic> r;
  final _Target t;
  final VoidCallback reload;
  final bool signedOut;

  @override
  Widget build(BuildContext context) {
    final fx = FxBook.instance;
    final bal = sMap(r['balances']);
    final acct = sMap(r['payoutAccount']);
    final ready = payoutReady(acct);
    final available = sNum(bal['availableINR']);
    final ledger = sList(r['ledger']).where((e) => '${e['type']}' != 'payout').take(3).toList();
    final method = '${acct['method'] ?? ''}';
    final detailsLine = ready
        ? (method == 'paypal'
            ? 'Paid to PayPal'
            : method == 'wise'
                ? 'Paid to Wise'
                : '${acct['upi'] ?? ''}'.isNotEmpty
                    ? 'Paid to ${acct['upi']}'
                    : 'Payout details saved')
        : 'Add where we should send your money';
    final sub = signedOut
        ? 'Sign in to see your sales, commission and link.'
        : 'Ready to withdraw · ${t.title}${t.rate > 0 ? ' · ${_pct(t.rate)}%' : ''}';
    return Container(
      key: const ValueKey('earn-sales-card'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFF6F7F8),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE6E7EC)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          const AnimatedEarnCoinsSvg(size: 64, borderRadius: 18),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(fx.formatPrice(available),
                    key: const ValueKey('earn-available'),
                    maxLines: 1,
                    style: const TextStyle(color: Color(0xFF141416), fontSize: 24, fontWeight: FontWeight.w700, letterSpacing: -0.4)),
              ),
              const SizedBox(height: 4),
              Row(children: [
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(sub,
                        key: signedOut ? const ValueKey('earn-signed-out') : null,
                        maxLines: 1,
                        style: const TextStyle(color: Color(0xFF5C5F66), fontSize: 13, height: 1.3)),
                  ),
                ),
                if (!signedOut) ...[
                  const SizedBox(width: 5),
                  EarnVerificationBadgeSvg(
                    tier: earnTierSpecFor(title: t.title, wordsSold: t.words),
                    size: 16,
                  ),
                ],
              ]),
            ]),
          ),
          const SizedBox(width: 8),
          Material(
            color: _ink,
            borderRadius: BorderRadius.circular(999),
            child: InkWell(
              key: const ValueKey('earn-rank-progress-btn'),
              borderRadius: BorderRadius.circular(999),
              onTap: () => showEarnTierProgressSheet(
                context,
                wordsSold: t.words,
                currentTierTitle: t.title,
                showOpenEarnButton: false,
              ),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                child: Text(
                  'Progress',
                  style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),
        ]),
        const SizedBox(height: 16),
        if (signedOut)
          _ProfilePill(
            key: const ValueKey('earn-signin'),
            label: 'Sign in',
            filled: true,
            onTap: () => NwsbSignInPage.open(context),
          )
        else
          Row(children: [
            Expanded(
              child: _ProfilePill(
                key: const ValueKey('earn-withdraw'),
                label: 'Withdraw',
                filled: true,
                onTap: () => showEarnPayoutSheet(context).then((_) => reload()),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _ProfilePill(
                key: const ValueKey('earn-payout-details-row'),
                label: 'Payout details',
                filled: false,
                onTap: () {
                  AppHaptics.selection();
                  PayoutDetailsPage.open(context).then((_) => reload());
                },
              ),
            ),
          ]),
        if (!signedOut) ...[
          const SizedBox(height: 12),
          Row(children: [
            const IconlyIcon(Icons.account_balance_outlined, size: 15, color: Color(0xFF8A8D96)),
            const SizedBox(width: 6),
            Expanded(
              child: Text(detailsLine, style: const TextStyle(color: Color(0xFF5C5F66), fontSize: 12, height: 1.3)),
            ),
          ]),
          const SizedBox(height: 10),
          if (ledger.isNotEmpty) ...[
            const Divider(height: 1, color: Color(0xFFE6E7EC)),
            const SizedBox(height: 8),
            const Text('Recent sales', style: TextStyle(color: Color(0xFF141416), fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 2),
            for (final e in ledger) _SaleRow(e: e, dark: true),
          ] else
            const Text('No sales yet. Share your link to start.',
                key: ValueKey('earn-no-sales'), style: TextStyle(color: Color(0xFF5C5F66), fontSize: 12)),
        ],
      ]),
    );
  }
}

/// Pill button exactly like the Profile identity card's two buttons.
class _ProfilePill extends StatelessWidget {
  const _ProfilePill({super.key, required this.label, required this.filled, required this.onTap});
  final String label;
  final bool filled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        child: Material(
          color: filled ? _ink : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: filled ? BorderSide.none : const BorderSide(color: Color(0xFFE6E7EC)),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(label,
                      maxLines: 1,
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: filled ? Colors.white : _ink)),
                ),
              ),
            ),
          ),
        ),
      );
}

// ── 1. Hero photo bento, the twin of the Profile Focus today card ───────

class _FocusCard extends StatelessWidget {
  const _FocusCard({required this.t});
  final _Target t;

  static const _height = 230.0;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6);
    // Header is 54 like Focus today; grows a little for large text.
    final header = 54.0 + (scale - 1) * 22;
    final height = _height + (scale - 1) * 40;
    final sub = t.top || t.nextRank == null
        ? '${t.words} words sold · ${t.title}'
        : '${t.words} of ${t.next} words · ${t.title}';
    final pillSub = '${t.rate > 0 ? '${_pct(t.rate)}% commission · ' : ''}${t.words} words sold';
    final card = Material(
      color: _plum,
      borderRadius: BorderRadius.circular(26),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        height: height,
        child: Stack(fit: StackFit.expand, children: [
          Positioned.fill(
            top: header,
            child: Image.asset(
              'assets/store/nowssb-store-mark.png',
              key: const ValueKey('earn-hero-photo'),
              fit: BoxFit.cover,
              // The portrait sits on the right of the studio shot.
              alignment: Alignment.topCenter,
              cacheWidth: 900,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
          ),
          Positioned(
            left: 16,
            right: 12,
            top: 14,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Target & commission',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w600, height: 1.2)),
              const SizedBox(height: 2),
              Text(sub,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: _w85, fontSize: 10.5, height: 1.2)),
            ]),
          ),
          Positioned(
            right: 14,
            bottom: 14,
            child: _Ring(
              key: const ValueKey('earn-target-ring'),
              percent: t.percent,
              caption: t.top ? 'top level' : t.nextRank == null ? 'of target' : 'of ${t.nextTitle}',
            ),
          ),
        ]),
      ),
    );
    final tierSpec = earnTierSpecFor(title: t.title, wordsSold: t.words);
    // The pill hangs 10dp past the card's left edge, as on Focus today.
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => showEarnTierProgressSheet(
        context,
        wordsSold: t.words,
        currentTierTitle: t.title,
        showOpenEarnButton: false,
      ),
      child: Padding(
        padding: const EdgeInsets.only(left: 10),
        child: Stack(clipBehavior: Clip.none, children: [
          card,
          Positioned(
            left: -10,
            bottom: height * .06,
            child: IgnorePointer(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width - 32 - 88 - 24),
                child: _LevelPill(tier: tierSpec, name: t.title, sub: pillSub),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Floating dark-glass status pill, exactly like the streak pill on Focus today.
class _LevelPill extends StatelessWidget {
  const _LevelPill({required this.tier, required this.name, required this.sub});
  final EarnTierSpec tier;
  final String name;
  final String sub;

  @override
  Widget build(BuildContext context) => Container(
        key: const ValueKey('earn-level-pill'),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: _glass,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0x1FFFFFFF)),
          boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 18, offset: Offset(0, 8))],
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          AnimatedEarnTierSvg(tier: tier, size: 28, borderRadius: 9, showHalo: false),
          const SizedBox(width: 8),
          Flexible(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Row(mainAxisSize: MainAxisSize.min, children: [
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(name,
                        key: const ValueKey('earn-level'),
                        maxLines: 1,
                        style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w600)),
                  ),
                ),
                const SizedBox(width: 4),
                EarnVerificationBadgeSvg(tier: tier, size: 13),
              ]),
              const SizedBox(height: 1),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(sub, maxLines: 1, style: const TextStyle(color: Color(0xCCFFFFFF), fontSize: 9.5)),
              ),
            ]),
          ),
          const SizedBox(width: 8),
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(color: _lavender, borderRadius: BorderRadius.circular(6)),
            child: const IconlyIcon(Icons.favorite_rounded, size: 11, color: Colors.black),
          ),
        ]),
      );
}

class _SaleRow extends StatelessWidget {
  const _SaleRow({required this.e, this.dark = false});
  final Map<String, dynamic> e;

  /// Dark text when the row sits on the light summary card.
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final note = '${e['note'] ?? ''}'.trim();
    final type = '${e['type'] ?? ''}';
    final title = note.isNotEmpty && note != 'null' ? note : (type.contains('reversal') ? 'Refunded sale' : 'Word sale commission');
    final status = '${e['status'] ?? ''}';
    final at = sInt(e['availableAt']);
    final held = status == 'held' || (at > DateTime.now().millisecondsSinceEpoch);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: TextStyle(color: dark ? _ink : Colors.white, fontSize: 12.5, fontWeight: FontWeight.w600)),
            Text(status == 'reversed' ? 'Taken back' : held ? 'On its way' : 'Available',
                style: TextStyle(color: dark ? _soft : _w85, fontSize: 11)),
          ]),
        ),
        const SizedBox(width: 8),
        Text(FxBook.instance.formatPrice(sNum(e['inr'])),
            style: TextStyle(color: dark ? _ink : Colors.white, fontSize: 12.5, fontWeight: FontWeight.w700)),
      ]),
    );
  }
}

/// Dark circular progress ring with the crisp white arc.
class _Ring extends StatelessWidget {
  const _Ring({super.key, required this.percent, required this.caption});
  final int percent;
  final String caption;

  @override
  Widget build(BuildContext context) {
    // Same 84dp circle as the Focus today ring.
    const d = 84.0;
    return Container(
        width: d,
        height: d,
        decoration: const BoxDecoration(color: _glass, shape: BoxShape.circle),
        child: CustomPaint(
          painter: _RingPainter(percent / 100),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text('$percent%', maxLines: 1, style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w600)),
                ),
                Text(caption,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: _w70, fontSize: 9, height: 1.15)),
              ]),
            ),
          ),
        ),
      );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.f);
  final double f;
  @override
  void paint(Canvas c, Size s) {
    final r = Offset.zero & s;
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    c.drawArc(r.deflate(7), 0, math.pi * 2, false, p..color = const Color(0xFF2A2A2E));
    if (f > 0) {
      c.drawArc(r.deflate(7), -math.pi / 2, math.pi * 2 * f.clamp(0, 1), false, p..color = _lavender);
    }
  }

  @override
  bool shouldRepaint(_RingPainter o) => o.f != f;
}

// ── 2. Two-column bento: earnings curve + target bars ───────────────────

class _StatsRow extends StatelessWidget {
  const _StatsRow({required this.r, required this.t});
  final Map<String, dynamic> r;
  final _Target t;

  @override
  Widget build(BuildContext context) {
    final fx = FxBook.instance;
    final bal = sMap(r['balances']);
    final pending = sNum(bal['pendingINR']);
    final lifetime = sNum(bal['lifetimeINR']);
    final available = sNum(bal['availableINR']);
    // Sales oldest first, running total: the curve of what you earned.
    final sales = sList(r['ledger']).where((e) => '${e['type']}' != 'payout' && '${e['status']}' != 'reversed').toList();
    final curve = <double>[0];
    var run = 0.0;
    for (final e in sales.reversed) {
      run += sNum(e['inr']).abs();
      curve.add(run);
    }
    if (curve.length == 1) curve.add(lifetime.toDouble());
    final tierWords = [for (final x in t.ranks) sInt(x['minWords'])];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(
            child: _Bento(
              color: _plumRhythm,
              title: 'Earnings',
              subtitle: 'On its way ${fx.formatPrice(pending)}',
              children: [
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Earned so far', style: TextStyle(color: _w85, fontSize: 10.5)),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(fx.formatPrice(lifetime),
                          maxLines: 1,
                          style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: -0.4)),
                    ),
                  ]),
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 0, 10, 4),
                  child: SizedBox(height: 52, width: double.infinity, child: CustomPaint(painter: _CurvePainter(curve))),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                  child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    const Text('Start', style: TextStyle(color: _w85, fontSize: 9)),
                    Flexible(
                      child: Text('Ready ${fx.formatPrice(available)}',
                          textAlign: TextAlign.right, style: const TextStyle(color: _w85, fontSize: 9)),
                    ),
                  ]),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => showEarnTierProgressSheet(
                context,
                wordsSold: t.words,
                currentTierTitle: t.title,
                showOpenEarnButton: false,
              ),
              child: _Bento(
              key: const ValueKey('earn-target-card'),
              color: _plumDeep,
              title: 'Target and promotion',
              subtitle: t.top ? '${t.words} words sold' : '${t.words} / ${t.next} words',
              children: [
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Text(
                    t.top ? 'Top level reached' : t.nextRank == null ? 'Next level' : '${t.toGo} more to ${t.nextTitle}',
                    style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600, height: 1.2),
                  ),
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
                  child: SizedBox(
                    height: 52,
                    width: double.infinity,
                    child: CustomPaint(painter: _BarsPainter(tierWords, t.words)),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                  child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    const Text('Start', style: TextStyle(color: _w85, fontSize: 9)),
                    Text('${tierWords.last}', style: const TextStyle(color: _w85, fontSize: 9)),
                  ]),
                ),
              ],
            ),
            ),
          ),
        ]),
      ),
      const SizedBox(height: 10),
      // The full progress line, kept word for word.
      Container(
        padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
        decoration: BoxDecoration(color: _softBg, borderRadius: BorderRadius.circular(18)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(t.line,
              key: const ValueKey('earn-target-line'),
              style: const TextStyle(color: _ink, fontSize: 13.5, height: 1.35, fontWeight: FontWeight.w600)),
          const SizedBox(height: 3),
          Text(
              t.top
                  ? 'You are at the highest level and earn the biggest share.'
                  : 'Sell more words with your link to reach the next level and earn a bigger share.',
              style: const TextStyle(color: _soft, fontSize: 12, height: 1.4)),
          // Kept for the progress checks; the ring above shows it.
          SizedBox(
            height: 0,
            child: Opacity(
              opacity: 0,
              child: LinearProgressIndicator(key: const ValueKey('earn-target-bar'), value: t.progress),
            ),
          ),
        ]),
      ),
    ]);
  }
}

/// Black bento card with the small white title + subtitle header.
class _Bento extends StatelessWidget {
  const _Bento({super.key, required this.color, required this.title, required this.subtitle, required this.children});
  final Color color;
  final String title;
  final String subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(26)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 12, 0),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w600, height: 1.2)),
              const SizedBox(height: 2),
              Text(subtitle, style: const TextStyle(color: _w85, fontSize: 10.5, height: 1.2)),
            ]),
          ),
          ...children,
        ]),
      );
}

class _CurvePainter extends CustomPainter {
  _CurvePainter(this.v);
  final List<double> v;
  @override
  void paint(Canvas c, Size s) {
    if (v.isEmpty) return;
    final top = math.max(1.0, v.reduce(math.max));
    final pts = [
      for (var i = 0; i < v.length; i++)
        Offset(v.length == 1 ? s.width / 2 : 4 + (s.width - 8) * i / (v.length - 1), s.height - 4 - (s.height - 10) * v[i] / top),
    ];
    final line = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 1; i < pts.length; i++) {
      final a = pts[i - 1], b = pts[i];
      final mx = (a.dx + b.dx) / 2;
      path.cubicTo(mx, a.dy, mx, b.dy, b.dx, b.dy);
    }
    c.drawPath(path, line);
    final show = pts.length <= 8 ? pts : [pts.first, pts.last];
    for (final p in show) {
      c.drawCircle(p, 3, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(_CurvePainter o) => o.v.toString() != v.toString();
}

/// One rounded white bar per promotion level; levels already reached are
/// solid white, the others faint, like the zero days on This week.
class _BarsPainter extends CustomPainter {
  _BarsPainter(this.tiers, this.words);
  final List<int> tiers;
  final int words;
  @override
  void paint(Canvas c, Size s) {
    if (tiers.isEmpty) return;
    final top = math.max(1, tiers.reduce(math.max));
    final slot = s.width / tiers.length;
    final w = math.min(10.0, slot * .5);
    for (var i = 0; i < tiers.length; i++) {
      final x = slot * i + slot / 2;
      // Every level gets at least a short stub so the ladder reads.
      final h = 6 + (s.height - 10) * tiers[i] / top;
      final reached = tiers[i] <= words;
      c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTRB(x - w / 2, s.height - h, x + w / 2, s.height), const Radius.circular(4)),
        Paint()..color = reached ? Colors.white : const Color(0x59FFFFFF),
      );
    }
  }

  @override
  bool shouldRepaint(_BarsPainter o) => o.tiers.toString() != tiers.toString() || o.words != words;
}

// ── 3. All levels: rounded strip, current level filled dark ─────────────

/// NowssB Earn levels (functions/_lib/economy/config.js earn.ranks, the
/// same list the server uses). Shown whenever the server answer has no
/// ranks (still loading, failed, or an older answer), so the levels and the
/// next target are always on the page.
const kEarnDefaultRanks = <Map<String, dynamic>>[
  {'title': 'Assistant Officer', 'minWords': 0, 'ratePct': 15},
  {'title': 'Officer', 'minWords': 100, 'ratePct': 22},
  {'title': 'Executive Officer I', 'minWords': 500, 'ratePct': 30},
  {'title': 'Executive Officer II', 'minWords': 1000, 'ratePct': 38},
  {'title': 'Diamond I', 'minWords': 2000, 'ratePct': 45},
  {'title': 'Diamond II', 'minWords': 3000, 'ratePct': 50},
];

/// The promotion levels to show, sorted by words needed. Never empty.
List<Map<String, dynamic>> earnLevelsOf(Map<String, dynamic> r) {
  var ranks = sList(r['ranks']);
  if (ranks.isEmpty) {
    final cfg = r['config'];
    final earn = cfg is Map ? cfg['earn'] : null;
    if (earn is Map && earn['ranks'] is List) ranks = sList(earn['ranks']);
  }
  final out = [for (final x in ranks) if ('${x['title'] ?? ''}'.trim().isNotEmpty) x];
  final list = out.isEmpty ? <Map<String, dynamic>>[for (final x in kEarnDefaultRanks) Map<String, dynamic>.of(x)] : out;
  list.sort((a, b) => sInt(a['minWords']).compareTo(sInt(b['minWords'])));
  return list;
}

class _LevelsCard extends StatelessWidget {
  const _LevelsCard({required this.t});
  final _Target t;

  @override
  Widget build(BuildContext context) {
    final ranks = t.ranks;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Padding(
        padding: EdgeInsets.fromLTRB(4, 0, 4, 0),
        child: Text('All levels',
            key: ValueKey('earn-levels-heading'),
            style: TextStyle(color: Color(0xFF141416), fontSize: 18, fontWeight: FontWeight.w600)),
      ),
      const Padding(
        padding: EdgeInsets.fromLTRB(4, 2, 4, 12),
        child: Text('Words sold with your link · your commission at that level', style: TextStyle(color: _soft, fontSize: 12)),
      ),
      // Level strip, like the weekday strip: current level is the dark pill.
      Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(color: _softBg, borderRadius: BorderRadius.circular(22)),
        child: Row(children: [
          for (var i = 0; i < ranks.length; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            Expanded(child: _LevelChip(i: i, x: ranks[i], words: t.words, current: i == t.byWords)),
          ],
        ]),
      ),
      const SizedBox(height: 8),
      for (var i = 0; i < ranks.length; i++) _LevelRow(x: ranks[i], words: t.words, current: i == t.byWords, index: i),
    ]);
  }
}

class _LevelChip extends StatelessWidget {
  const _LevelChip({required this.i, required this.x, required this.words, required this.current});
  final int i;
  final Map<String, dynamic> x;
  final int words;
  final bool current;

  static const _short = {
    'Assistant Officer': 'AO',
    'Officer': 'O',
    'Executive Officer I': 'EO I',
    'Executive Officer II': 'EO II',
    'Diamond I': 'D I',
    'Diamond II': 'D II',
  };

  @override
  Widget build(BuildContext context) {
    final reached = sInt(x['minWords']) <= words;
    final title = '${x['title']}';
    final label = _short[title] ?? (title.length <= 5 ? title : title.substring(0, 2).toUpperCase());
    return Semantics(
      label: '$title${current ? ', you are here' : ''}',
      child: Container(
        height: 46,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: current ? _ink : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: current
              ? null
              : Border.all(color: reached ? _plum : const Color(0xFFE3E3E6), width: reached ? 1.4 : 1),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(label,
                maxLines: 1,
                style: TextStyle(
                    color: current ? Colors.white : reached ? _plum : const Color(0xFF8A8A90),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700)),
          ),
        ),
      ),
    );
  }
}

class _LevelRow extends StatelessWidget {
  const _LevelRow({required this.x, required this.words, required this.current, required this.index});
  final Map<String, dynamic> x;
  final int words;
  final bool current;
  final int index;

  @override
  Widget build(BuildContext context) {
    final min = sInt(x['minWords']);
    final need = min == 0 ? 'Start' : 'From $min words';
    final fg = current ? Colors.white : _ink;
    final sub = current ? const Color(0xCCFFFFFF) : _soft;
    final tierSpec = earnTierSpecFor(title: '${x['title']}', index: index);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => showEarnTierProgressSheet(
        context,
        wordsSold: words,
        showOpenEarnButton: false,
      ),
      child: Container(
        key: ValueKey('earn-level-row-$index'),
        margin: const EdgeInsets.symmetric(vertical: 3),
        padding: const EdgeInsets.fromLTRB(10, 9, 14, 9),
        decoration: BoxDecoration(
          color: current ? _ink : _softBg,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(children: [
          AnimatedEarnTierSvg(
            tier: tierSpec,
            size: 36,
            borderRadius: 10,
            showHalo: current,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Flexible(
                  child: Text('${x['title']}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: fg, fontSize: 13.5, fontWeight: FontWeight.w700)),
                ),
                const SizedBox(width: 5),
                EarnVerificationBadgeSvg(tier: tierSpec, size: 16),
              ]),
              Text(current ? 'You are here · $need' : need, style: TextStyle(color: sub, fontSize: 12)),
            ]),
          ),
          const SizedBox(width: 8),
          Text('${_pct(sNum(x['ratePct']))}%', style: TextStyle(color: fg, fontSize: 14, fontWeight: FontWeight.w800)),
        ]),
      ),
    );
  }
}

// ── 4. Your link: split two-photo strip + dashed Share tile, then the
//      light code / link strip underneath ───────────────────────────────

Future<void> _copyEarnLink(BuildContext context) async {
  AppHaptics.selection();
  if (EconomyMirror.instance.uid == null) {
    await NwsbSignInPage.open(context);
    return;
  }
  final i = await EarnData.invite();
  if (!context.mounted) return;
  if (i.url.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Your link is being made. Try again in a moment.')));
    return;
  }
  await Clipboard.setData(ClipboardData(text: i.url));
  if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Link copied.')));
}

class _LinkCard extends StatelessWidget {
  const _LinkCard();

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const ValueKey('earn-link-card'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(4, 8, 4, 12),
          child: Text('Your link', style: TextStyle(color: Color(0xFF141416), fontSize: 18, fontWeight: FontWeight.w600)),
        ),
        ListenableBuilder(
          listenable: EconomyMirror.instance,
          builder: (context, _) {
            if (EconomyMirror.instance.uid == null) {
              return _linkBody(context, const {}, signedOut: true);
            }
            return ServerView(
              action: 'linkHub',
              placeholder: const {},
              builder: (context, r, _) => _linkBody(context, r),
            );
          },
        ),
        const SizedBox(height: 10),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 4),
          child: Text('Friends who install the app or join with your link get a discount on their first words. When they buy, you earn commission.',
              style: TextStyle(color: _soft, fontSize: 12.5, height: 1.4)),
        ),
      ],
    );
  }

  Widget _linkBody(BuildContext context, Map<String, dynamic> r, {bool signedOut = false}) {
    var code = '${r['code'] ?? ''}';
    if (code.isEmpty && !signedOut) code = EconomyMirror.instance.code;
    var url = '${r['url'] ?? ''}';
    if (url.isEmpty && code.isNotEmpty) url = 'https://nowssb.com/w/app?r=$code';
    final links = sList(r['links']);
    int sum(String k) => links.fold<int>(0, (a, l) => a + sInt(l[k]));
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      // Twin of the Morning / Evening strip with the dashed Practise now tile.
      _PhotoStrip(
        height: 118 + (scale - 1) * 24,
        leftLabel: 'Joined · ${sum('signups')}',
        rightLabel: 'Bought · ${sum('buyers')}',
        onLeft: () => _copyEarnLink(context),
        onRight: () => shareEarnInvite(context),
      ),
      const SizedBox(height: 10),
      // Code, full link and Copy / Share, always visible.
      Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        decoration: BoxDecoration(color: const Color(0xFFF6F7F8), borderRadius: BorderRadius.circular(22)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (signedOut)
            const Text('Sign in to get your own link and code.', style: TextStyle(color: _ink, fontSize: 13.5))
          else ...[
            Text(code.isEmpty ? 'Your code is being made' : 'Code $code',
                key: const ValueKey('earn-link-code'),
                style: const TextStyle(color: _ink, fontSize: 16, fontWeight: FontWeight.w700)),
            if (url.isNotEmpty) ...[
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(url,
                    key: const ValueKey('earn-link-url'),
                    maxLines: 1,
                    style: const TextStyle(color: _soft, fontSize: 12, height: 1.3)),
              ),
            ],
          ],
          const SizedBox(height: 12),
          Builder(builder: (context) {
            final copy = _ProfilePill(key: const ValueKey('earn-copy-link'), label: 'Copy link', filled: true, onTap: () => _copyEarnLink(context));
            final share = _ProfilePill(
                key: const ValueKey('earn-share-link'), label: 'Share link', filled: false, onTap: () => shareEarnInvite(context));
            final scaled = MediaQuery.textScalerOf(context).scale(14);
            if (MediaQuery.sizeOf(context).width < 340 || scaled > 17) {
              return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [copy, const SizedBox(height: 8), share]);
            }
            return Row(children: [Expanded(child: copy), const SizedBox(width: 10), Expanded(child: share)]);
          }),
        ]),
      ),
    ]);
  }
}

/// Two photos side by side with the teal divider and handle, plus the
/// dashed quick-action tile: the same strip as Profile's Morning / Evening.
class _PhotoStrip extends StatelessWidget {
  const _PhotoStrip({required this.height, required this.leftLabel, required this.rightLabel, required this.onLeft, required this.onRight});
  final double height;
  final String leftLabel;
  final String rightLabel;
  final VoidCallback onLeft;
  final VoidCallback onRight;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        child: LayoutBuilder(builder: (context, c) {
          final addW = (c.maxWidth * .22).clamp(64.0, 92.0);
          final pair = c.maxWidth - addW - 10;
          final lw = (pair - 2) * .5;
          return Row(children: [
            SizedBox(
              width: pair,
              child: Stack(clipBehavior: Clip.none, children: [
                Row(children: [
                  SizedBox(
                    width: lw,
                    child: _photo('assets/store/nowssb-store-mark.png', leftLabel, const BorderRadius.horizontal(left: Radius.circular(18)),
                        onLeft, 'Copy your link', const Alignment(0, -.1)),
                  ),
                  const SizedBox(width: 2),
                  Expanded(
                    child: _photo('assets/store/nowssb-store-mark.png', rightLabel, const BorderRadius.horizontal(right: Radius.circular(18)),
                        onRight, 'Share your link', Alignment.center),
                  ),
                ]),
                Positioned(
                  left: lw - 14,
                  top: -8,
                  bottom: -8,
                  width: 30,
                  child: const IgnorePointer(child: CustomPaint(painter: _TealHandlePainter())),
                ),
              ]),
            ),
            const SizedBox(width: 10),
            SizedBox(
              width: addW,
              child: _DashTile(
                key: const ValueKey('earn-share-tile'),
                label: 'Share link',
                icon: Icons.ios_share_rounded,
                onTap: () => shareEarnInvite(context),
              ),
            ),
          ]);
        }),
      );

  Widget _photo(String asset, String label, BorderRadius radius, VoidCallback onTap, String action, Alignment align) => Semantics(
        button: true,
        label: '$label. $action',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            AppHaptics.selection();
            onTap();
          },
          child: ClipRRect(
            borderRadius: radius,
            child: ColoredBox(
              color: const Color(0xFF111111),
              child: Stack(fit: StackFit.expand, children: [
                Image.asset(asset, fit: BoxFit.cover, alignment: align, cacheWidth: 600,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink()),
                Positioned(
                  left: 8,
                  bottom: 8,
                  right: 8,
                  child: Align(
                    alignment: Alignment.bottomLeft,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(color: _glass, borderRadius: BorderRadius.circular(9)),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(label,
                            maxLines: 1,
                            style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w600)),
                      ),
                    ),
                  ),
                ),
              ]),
            ),
          ),
        ),
      );
}

/// Neutral light-grey divider with end caps, as between the two Profile photos.
class _TealHandlePainter extends CustomPainter {
  const _TealHandlePainter();
  @override
  void paint(Canvas c, Size s) {
    final x = s.width / 2;
    final p = Paint()
      ..color = const Color(0xFFD4D4D8)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    c.drawLine(Offset(x, 2), Offset(x, s.height - 2), p);
    c.drawLine(Offset(x - 6, 2), Offset(x + 6, 2), p);
    c.drawLine(Offset(x - 6, s.height - 2), Offset(x + 6, s.height - 2), p);
  }

  @override
  bool shouldRepaint(_TealHandlePainter o) => false;
}

class _MiniPill extends StatelessWidget {
  const _MiniPill(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(color: _glass, borderRadius: BorderRadius.circular(9)),
        child: Text(text, style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w600)),
      );
}

/// Dashed quick-action tile, like "Practise now".
class _DashTile extends StatelessWidget {
  const _DashTile({super.key, required this.label, required this.icon, required this.onTap});
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            AppHaptics.selection();
            onTap();
          },
          child: CustomPaint(
            painter: const _DashPainter(),
            child: Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Container(
                  width: 26,
                  height: 26,
                  decoration: const BoxDecoration(color: Color(0xFF2B2D33), shape: BoxShape.circle),
                  child: IconlyIcon(icon, size: 15, color: Colors.white),
                ),
                const SizedBox(height: 6),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(label,
                        maxLines: 1,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Color(0xFF2B2D33), fontSize: 10.5, height: 1.2)),
                  ),
                ),
              ]),
            ),
          ),
        ),
      );
}

class _DashPainter extends CustomPainter {
  const _DashPainter();
  @override
  void paint(Canvas c, Size s) {
    final rr = RRect.fromRectAndRadius(Offset.zero & s, const Radius.circular(16)).deflate(.75);
    c.drawRRect(rr, Paint()..color = const Color(0x0A000000));
    final path = Path()..addRRect(rr);
    final p = Paint()
      ..color = const Color(0x552B2D33)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 9) {
        c.drawPath(m.extractPath(d, (d + 5).clamp(0, m.length)), p);
      }
    }
  }

  @override
  bool shouldRepaint(_DashPainter o) => false;
}

// ── shared pieces ──────────────────────────────────────────────────────

class _Card extends StatelessWidget {
  const _Card({super.key, required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        decoration: BoxDecoration(color: _softBg, borderRadius: BorderRadius.circular(26)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(title, style: const TextStyle(color: _ink, fontSize: 16, fontWeight: FontWeight.w700, letterSpacing: -0.2)),
          const SizedBox(height: 12),
          ...children,
        ]),
      );
}

class _Button extends StatelessWidget {
  const _Button({super.key, required this.label, required this.filled, required this.onTap, this.light = false});
  final String label;
  final bool filled;
  final bool light;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bg = light ? Colors.white : filled ? _ink : Colors.transparent;
    final fg = light ? _ink : filled ? Colors.white : Colors.white;
    final side = light || filled ? BorderSide.none : const BorderSide(color: Colors.white, width: 1.2);
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: bg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999), side: side),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: () {
            AppHaptics.selection();
            onTap();
          },
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 46),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(label,
                      maxLines: 1,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: fg, fontSize: 14, fontWeight: FontWeight.w700)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RoundIcon extends StatelessWidget {
  const _RoundIcon({super.key, required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        child: Material(
          color: _softBg,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(width: 42, height: 42, child: IconlyIcon(icon, color: _ink, size: 22)),
          ),
        ),
      );
}
