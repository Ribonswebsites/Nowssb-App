import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../screens/nwsb_sign_in_sheet.dart';
import '../../data/app_haptics.dart';
import '../economy/economy_api.dart';
import '../programs/program_kit.dart';
import '../programs/earn_program.dart' show payoutReady;
import '../earn/earn_start.dart';
import '../account/payout_details_page.dart';
import '../economy/money.dart';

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
const _card = Color(0xFFF6F6F7);
const _track = Color(0xFFE3E3E5);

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
  Widget build(BuildContext context) => const _EarnPage();
}

/// Older links that opened one Earn section page land on the same single
/// Earn page.
class EarnTabsPage extends StatelessWidget {
  const EarnTabsPage({super.key, required this.initialTab});
  final String initialTab;

  @override
  Widget build(BuildContext context) => const _EarnPage();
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
                    if (EconomyMirror.instance.uid == null) return const _SignedOut();
                    return ServerView(
                      action: 'earnSummary',
                      placeholder: const {},
                      builder: (context, r, reload) => Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _SalesCard(r: r, reload: reload),
                          const SizedBox(height: 14),
                          _TargetCard(r: r),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 14),
                const _LinkCard(),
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

// ── 1. Word sales and commission ───────────────────────────────────────

class _SalesCard extends StatelessWidget {
  const _SalesCard({required this.r, required this.reload});
  final Map<String, dynamic> r;
  final VoidCallback reload;

  @override
  Widget build(BuildContext context) {
    final fx = FxBook.instance;
    final bal = sMap(r['balances']);
    final acct = sMap(r['payoutAccount']);
    final ready = payoutReady(acct);
    final available = sNum(bal['availableINR']);
    final pending = sNum(bal['pendingINR']);
    final lifetime = sNum(bal['lifetimeINR']);
    final words = sInt(r['words']);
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
    return _Card(
      key: const ValueKey('earn-sales-card'),
      title: 'Word sales and commission',
      children: [
        Text(fx.formatPrice(available),
            key: const ValueKey('earn-available'),
            style: const TextStyle(color: _ink, fontSize: 34, fontWeight: FontWeight.w800, letterSpacing: -0.8)),
        const Text('Ready to withdraw', style: TextStyle(color: _soft, fontSize: 13)),
        const SizedBox(height: 14),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: _Stat(label: 'On its way', value: fx.formatPrice(pending))),
          const SizedBox(width: 10),
          Expanded(child: _Stat(label: 'Earned so far', value: fx.formatPrice(lifetime))),
          const SizedBox(width: 10),
          Expanded(child: _Stat(label: 'Words sold', value: '$words')),
        ]),
        const SizedBox(height: 14),
        _Button(
          key: const ValueKey('earn-withdraw'),
          label: 'Withdraw',
          filled: true,
          onTap: () => showEarnPayoutSheet(context).then((_) => reload()),
        ),
        const SizedBox(height: 12),
        InkWell(
          key: const ValueKey('earn-payout-details-row'),
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            AppHaptics.selection();
            PayoutDetailsPage.open(context).then((_) => reload());
          },
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: _line)),
            child: Row(children: [
              const Icon(Icons.account_balance_outlined, color: _ink, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Payout details', style: TextStyle(color: _ink, fontSize: 14, fontWeight: FontWeight.w700)),
                  Text(detailsLine, style: const TextStyle(color: _soft, fontSize: 12.5)),
                ]),
              ),
              Text(ready ? 'Change' : 'Add', style: const TextStyle(color: _ink, fontSize: 13, fontWeight: FontWeight.w800)),
              const Icon(Icons.chevron_right_rounded, color: _ink, size: 20),
            ]),
          ),
        ),
        if (ledger.isNotEmpty) ...[
          const SizedBox(height: 16),
          const Text('Recent sales', style: TextStyle(color: _ink, fontSize: 14, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          for (final e in ledger) _SaleRow(e: e),
        ] else ...[
          const SizedBox(height: 12),
          const Text('No sales yet. Share your link to start.', key: ValueKey('earn-no-sales'), style: TextStyle(color: _soft, fontSize: 13)),
        ],
      ],
    );
  }
}

class _SaleRow extends StatelessWidget {
  const _SaleRow({required this.e});
  final Map<String, dynamic> e;

  @override
  Widget build(BuildContext context) {
    final note = '${e['note'] ?? ''}'.trim();
    final type = '${e['type'] ?? ''}';
    final title = note.isNotEmpty && note != 'null' ? note : (type.contains('reversal') ? 'Refunded sale' : 'Word sale commission');
    final status = '${e['status'] ?? ''}';
    final at = sInt(e['availableAt']);
    final held = status == 'held' || (at > DateTime.now().millisecondsSinceEpoch);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(color: _ink, fontSize: 13.5, fontWeight: FontWeight.w600)),
            Text(status == 'reversed' ? 'Taken back' : held ? 'On its way' : 'Available', style: const TextStyle(color: _soft, fontSize: 12)),
          ]),
        ),
        const SizedBox(width: 8),
        Text(FxBook.instance.formatPrice(sNum(e['inr'])), style: const TextStyle(color: _ink, fontSize: 13.5, fontWeight: FontWeight.w800)),
      ]),
    );
  }
}

// ── 2. Target and promotion ────────────────────────────────────────────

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

class _TargetCard extends StatelessWidget {
  const _TargetCard({required this.r});
  final Map<String, dynamic> r;

  @override
  Widget build(BuildContext context) {
    final st = sMap(r['standing']);
    final words = sInt(r['words']);
    final ranks = earnLevelsOf(r);
    // Level reached by words sold, from the level list itself.
    var byWords = 0;
    for (var i = 0; i < ranks.length; i++) {
      if (words >= sInt(ranks[i]['minWords'])) byWords = i;
    }
    final topWords = sInt(ranks.last['minWords']);
    // The next level: the first level that needs more words than sold.
    Map<String, dynamic>? nextRank;
    for (final x in ranks) {
      if (sInt(x['minWords']) > words) {
        nextRank = x;
        break;
      }
    }
    final serverTitle = '${st['title'] ?? ''}'.trim();
    final title = serverTitle.isNotEmpty && serverTitle != 'null' ? serverTitle : '${ranks[byWords]['title']}';
    final rate = sNum(st['ratePct']);
    // "Top level reached" only when the words sold really reach the highest
    // level. A missing next level in the answer (still loading, failed or an
    // older answer) never counts as the top.
    final top = nextRank == null && words >= topWords;
    final next = nextRank == null ? 0 : sInt(nextRank['minWords']);
    final nextTitle = nextRank == null ? '' : '${nextRank['title']}';
    final base = sInt(ranks[byWords]['minWords']);
    final double progress;
    if (top) {
      progress = 1.0;
    } else if (nextRank == null || next <= base) {
      progress = 0.0;
    } else {
      progress = ((words - base) / (next - base)).clamp(0.0, 1.0).toDouble();
    }
    final toGo = nextRank == null ? 0 : (next - words).clamp(0, next);
    final line = top
        ? '$words words sold · top level reached'
        : nextRank == null
            ? '$words words sold'
            : '$words of $next words sold · $toGo more to become $nextTitle';
    return _Card(
      key: const ValueKey('earn-target-card'),
      title: 'Target and promotion',
      children: [
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Your level', style: TextStyle(color: _soft, fontSize: 12.5)),
              Text(title, key: const ValueKey('earn-level'), style: const TextStyle(color: _ink, fontSize: 20, fontWeight: FontWeight.w800)),
            ]),
          ),
          if (rate > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(color: _ink, borderRadius: BorderRadius.circular(999)),
              child: Text('${_pct(rate)}% commission', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
            ),
        ]),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            key: const ValueKey('earn-target-bar'),
            value: progress,
            minHeight: 8,
            backgroundColor: _track,
            valueColor: const AlwaysStoppedAnimation<Color>(_ink),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          line,
          key: const ValueKey('earn-target-line'),
          style: const TextStyle(color: _ink, fontSize: 13.5, height: 1.35, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 4),
        Text(
            top
                ? 'You are at the highest level and earn the biggest share.'
                : 'Sell more words with your link to reach the next level and earn a bigger share.',
            style: const TextStyle(color: _soft, fontSize: 12.5, height: 1.4)),
        const SizedBox(height: 14),
        const Divider(height: 1, color: _line),
        const SizedBox(height: 12),
        const Text('All levels', key: ValueKey('earn-levels-heading'), style: TextStyle(color: _ink, fontSize: 14, fontWeight: FontWeight.w700)),
        const SizedBox(height: 2),
        const Text('Words sold with your link · your commission at that level', style: TextStyle(color: _soft, fontSize: 12)),
        const SizedBox(height: 6),
        for (var i = 0; i < ranks.length; i++) _LevelRow(x: ranks[i], words: words, current: i == byWords, index: i),
      ],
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
    final reached = min <= words;
    final need = min == 0 ? 'Start' : 'From $min words';
    return Container(
      key: ValueKey('earn-level-row-$index'),
      margin: const EdgeInsets.symmetric(vertical: 3),
      padding: const EdgeInsets.fromLTRB(10, 9, 12, 9),
      decoration: BoxDecoration(
        color: current ? Colors.white : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: current ? _ink : Colors.transparent, width: current ? 1.2 : 1),
      ),
      child: Row(children: [
        Icon(reached ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
            size: 18, color: reached ? _ink : const Color(0xFFB0B0B0)),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${x['title']}', style: const TextStyle(color: _ink, fontSize: 13.5, fontWeight: FontWeight.w700)),
            Text(current ? 'You are here · $need' : need, style: const TextStyle(color: _soft, fontSize: 12)),
          ]),
        ),
        const SizedBox(width: 8),
        Text('${_pct(sNum(x['ratePct']))}%', style: const TextStyle(color: _ink, fontSize: 14, fontWeight: FontWeight.w800)),
      ]),
    );
  }
}

String _pct(num v) => v == v.roundToDouble() ? '${v.round()}' : '$v';

// ── 3. Your link ───────────────────────────────────────────────────────

class _LinkCard extends StatelessWidget {
  const _LinkCard();

  Future<void> _copy(BuildContext context) async {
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

  @override
  Widget build(BuildContext context) {
    return _Card(
      key: const ValueKey('earn-link-card'),
      title: 'Your link',
      children: [
        ListenableBuilder(
          listenable: EconomyMirror.instance,
          builder: (context, _) {
            if (EconomyMirror.instance.uid == null) {
              return const Text('Sign in to get your own link and code.', style: TextStyle(color: _soft, fontSize: 14));
            }
            return ServerView(
              action: 'linkHub',
              placeholder: const {},
              builder: (context, r, _) {
                var code = '${r['code'] ?? ''}';
                if (code.isEmpty) code = EconomyMirror.instance.code;
                var url = '${r['url'] ?? ''}';
                if (url.isEmpty && code.isNotEmpty) url = 'https://nowssb.com/w/app?r=$code';
                final links = sList(r['links']);
                int sum(String k) => links.fold<int>(0, (a, l) => a + sInt(l[k]));
                return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Container(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: _line)),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(code.isEmpty ? 'Your code is being made' : 'Code $code',
                          key: const ValueKey('earn-link-code'),
                          style: const TextStyle(color: _ink, fontSize: 16, fontWeight: FontWeight.w800)),
                      if (url.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(url, key: const ValueKey('earn-link-url'), style: const TextStyle(color: _soft, fontSize: 12.5)),
                      ],
                    ]),
                  ),
                  if (links.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Expanded(child: _Stat(label: 'Joined with your link', value: '${sum('signups')}')),
                      const SizedBox(width: 10),
                      Expanded(child: _Stat(label: 'Bought words', value: '${sum('buyers')}')),
                    ]),
                  ],
                ]);
              },
            );
          },
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: _Button(key: const ValueKey('earn-copy-link'), label: 'Copy link', filled: false, onTap: () => _copy(context)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _Button(key: const ValueKey('earn-share-link'), label: 'Share link', filled: true, onTap: () => shareEarnInvite(context)),
          ),
        ]),
        const SizedBox(height: 10),
        const Text('Friends who download or join with your link get a discount on their first words. When they buy, you earn commission.',
            style: TextStyle(color: _soft, fontSize: 12.5, height: 1.4)),
      ],
    );
  }
}

// ── shared pieces ──────────────────────────────────────────────────────

class _Card extends StatelessWidget {
  const _Card({super.key, required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        decoration: BoxDecoration(color: _card, borderRadius: BorderRadius.circular(22), border: Border.all(color: _line)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(title, style: const TextStyle(color: _ink, fontSize: 17, fontWeight: FontWeight.w800, letterSpacing: -0.2)),
          const SizedBox(height: 12),
          ...children,
        ]),
      );
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: _line)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, maxLines: 1, style: const TextStyle(color: _ink, fontSize: 16, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(color: _soft, fontSize: 11.5, height: 1.2)),
        ]),
      );
}

class _Button extends StatelessWidget {
  const _Button({super.key, required this.label, required this.filled, required this.onTap});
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
            borderRadius: BorderRadius.circular(999),
            side: filled ? BorderSide.none : const BorderSide(color: _ink, width: 1.2),
          ),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: () {
              AppHaptics.selection();
              onTap();
            },
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Text(label,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: filled ? Colors.white : _ink, fontSize: 14.5, fontWeight: FontWeight.w800)),
                ),
              ),
            ),
          ),
        ),
      );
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
          color: _card,
          shape: const CircleBorder(side: BorderSide(color: _line)),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(width: 42, height: 42, child: Icon(icon, color: _ink, size: 22)),
          ),
        ),
      );
}
