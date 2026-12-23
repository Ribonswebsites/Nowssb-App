import '../../screens/ultra/ultra_kit.dart';
import 'earn_team_page.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:nowssb/data/live_cache.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/firebase.dart';
import '../../theme/tokens.dart';
import '../economy/economy_api.dart';
import '../economy/economy_theme.dart';
import '../economy/money.dart';
import '../../widgets/brand_top_banner.dart';
import '../../widgets/colored_split_promo_banner.dart';
import '../../widgets/hub_rails.dart';
import '../../widgets/routine_deck.dart';
import '../../widgets/program_shelf.dart';
import '../../widgets/restyle_kit.dart';
import '../../admin/template/editable.dart';
import '../programs/program_kit.dart';
import '../programs/earn_program.dart';
import '../programs/program_router.dart';
import '../circle/circle_screen.dart';
import '../account/payout_details_page.dart';
import 'earn_performance.dart';
import 'ultra_earn_pages.dart';

class EarningsScreen extends StatefulWidget {
  const EarningsScreen({super.key});

  @override
  State<EarningsScreen> createState() => _EarningsScreenState();
}

class _EarningsScreenState extends State<EarningsScreen> {
  final _email = TextEditingController();
  final _legal = TextEditingController();
  String _method = 'wise';
  late String _country = defaultPayoutCountry();
  String _filter = 'all';

  @override
  void dispose() {
    _email.dispose();
    _legal.dispose();
    super.dispose();
  }

  /// Same checks the server makes, so people see the problem before sending.
  String? _accountProblem() {
    if (_country == 'XX') return null;
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[a-zA-Z]{2,}$').hasMatch(_email.text.trim())) {
      return 'Enter the email on your ${_method == 'paypal' ? 'PayPal' : 'Wise'} account.';
    }
    if (_legal.text.trim().length < 3) return 'Enter your legal name as on that account.';
    return null;
  }

  Future<void> _saveAccount() async {
    final result = await EconomyApi.call('savePayoutAccount', {
      'country': _country,
      'legalName': _legal.text.trim(),
      'method': _method,
      'email': _email.text.trim(),
    });
    final url = '${result['onboardUrl'] ?? ''}';
    if (url.startsWith('http')) {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    }
    // The Request card reads the saved account from the mirror.
    await EconomyMirror.instance.refresh();
    final message = '${result['message'] ?? ''}';
    final rail = '${result['rail'] ?? ''}';
    if (!mounted) return;
    final text = message.isNotEmpty
        ? message
        : rail == 'unsupported'
            ? 'Payouts are not available in your country yet. Your balance stays safe here.'
            : 'Payout account saved.';
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: EditableLabel('earnings_screen.EarningsScreen', text)));
  }

  void _openAccount(BuildContext context) {
    String? problem;
    showModalBottomSheet<void>(
      context: context,
      isDismissible: true,
      enableDrag: true,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF10141C),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final unsupported = _country == 'XX';
          final valid = !unsupported && looksLikeEmail(_email.text) && _legal.text.trim().length >= 2;
          return Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.viewInsetsOf(ctx).bottom),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Payout account', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  const Text('Where your earnings are sent. Each payout is reviewed before it goes out.', style: TextStyle(color: NwsbColors.mist, fontSize: 13)),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    key: const Key('earnings-country'),
                    initialValue: _country,
                    isExpanded: true,
                    dropdownColor: const Color(0xFF141820),
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(labelText: 'Payout country'),
                    items: [for (final item in kPayoutCountries) DropdownMenuItem(value: item.$1, child: Text(item.$2))],
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() => _country = value);
                      setSheet(() => problem = null);
                    },
                  ),
                  if (unsupported)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 10),
                      child: Text('Payouts are not available in your country yet. Your balance stays safe here.', style: TextStyle(color: Color(0xCCFFFFFF))),
                    )
                  else ...[
                    Wrap(spacing: 8, children: [
                      ChoiceChip(label: const Text('Wise'), selected: _method == 'wise', onSelected: (_) => setSheet(() => _method = 'wise')),
                      ChoiceChip(label: const Text('PayPal'), selected: _method == 'paypal', onSelected: (_) => setSheet(() => _method = 'paypal')),
                    ]),
                    TextField(key: const Key('earnings-email'), controller: _email, onChanged: (_) => setSheet(() {}), keyboardType: TextInputType.emailAddress, textInputAction: TextInputAction.next, style: const TextStyle(color: Colors.white), decoration: InputDecoration(hintText: _method == 'paypal' ? 'PayPal email' : 'Wise email')),
                    TextField(key: const Key('earnings-legal'), controller: _legal, onChanged: (_) => setSheet(() {}), textInputAction: TextInputAction.done, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(hintText: 'Full legal name')),
                  ],
                  if (problem != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(problem!, key: const Key('earnings-problem'), style: const TextStyle(color: Color(0xFFFF8A80), fontSize: 13)),
                    ),
                  const SizedBox(height: 12),
                  Opacity(
                    opacity: valid ? 1 : 0.4,
                    child: GoldButton(
                      label: unsupported ? 'Close' : 'Save payout account',
                      onTap: () {
                        if (unsupported) {
                          Navigator.pop(ctx);
                          return;
                        }
                        if (!valid) {
                          setSheet(() => problem = _accountProblem() ?? 'Add a valid email and your full name.');
                          return;
                        }
                        Navigator.pop(ctx);
                        runPrivate(context, _saveAccount);
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _requestPayout(BuildContext context, int cash) async {
    if (cash <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Nothing to withdraw yet. Sales and referral earnings land here first.')));
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF141820),
        title: const Text('Request payout?', style: TextStyle(color: Colors.white)),
        content: Text(
          'Your whole available balance, ${FxBook.instance.formatCents(cash)}, goes into the payout queue. It is reviewed and then sent to your saved account.',
          style: const TextStyle(color: NwsbColors.mist),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(key: const Key('earnings-confirm-payout'), onPressed: () => Navigator.pop(ctx, true), child: const Text('Request')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    await runPrivate(context, () => EconomyApi.call('requestPayout'));
  }

  @override
  Widget build(BuildContext context) {
    if (ultraSimpleOn) return _ultraEarnings(context);
    return EconomyPage(
      title: 'Your Earnings',
      mark: NwsbMarks.bars,
      child: ListenableBuilder(
        listenable: EconomyMirror.instance,
        builder: (context, _) {
          final w = EconomyMirror.instance;
          final unsupported = _country == 'XX';
          // The server checks the minimum, the hold and the saved account.
          final canPay = !unsupported && w.payoutRail.isNotEmpty && w.cash > 0;
          final VoidCallback payTap = canPay
              ? () => _requestPayout(context, w.cash)
              : w.payoutRail.isEmpty
                  ? () => _openAccount(context)
                  : () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Nothing is available to pay out yet. Cleared sales show up here after 30 days.')));
          void open(String tab) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => CircleScreen(initialTab: tab)));
          return ListView(
            padding: const EdgeInsets.fromLTRB(0, 8, 0, 40),
            children: [
              // The balance in the Currently Playing hero layout; its round
              // button is the payout request (or the account, until saved).
              KitHero(
                key: const ValueKey('earnings-hero'),
                art: Image.asset('assets/store/nowssb-store-mark.png', fit: BoxFit.cover, errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFF1A1A1E))),
                cornerLabel: 'NowssB Earn',
                eyebrow: 'Available',
                title: FxBook.instance.formatCents(w.cash),
                subline: 'Lifetime ${FxBook.instance.formatCents(w.lifetimeCents)}',
                buttonIcon: canPay ? Icons.north_east_rounded : (w.payoutRail.isEmpty ? Icons.account_balance_outlined : Icons.hourglass_empty_rounded),
                buttonLabel: canPay ? 'Request payout' : (w.payoutRail.isEmpty ? 'Set account' : 'Nothing yet'),
                onButton: payTap,
              ),
              // Daily earnings and performance on frosted NowssB glass.
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: EarnDailyBuilder(
                  builder: (context, daily) {
                    final (progress, leftNote, rightNote) = earnTargetNotes(w);
                    return EarnWeekCard(
                      dark: true,
                      daily: daily,
                      progress: progress,
                      leftNote: leftNote,
                      rightNote: rightNote,
                      onInsights: () => open('targets'),
                    );
                  },
                ),
              ),
              KitPane(
                key: const ValueKey('earnings-earning-pane'),
                mark: NwsbMarks.earn,
                eyebrow: 'Sales and referrals',
                title: 'Your earning',
                onHead: () => _openAccount(context),
                trailing: GlassPill(label: 'Account', onTap: () => _openAccount(context)),
                child: Column(children: [
                  KitRow(
                    leading: Image.asset('assets/store/nowssb-store-mark.png', fit: BoxFit.cover),
                    title: 'Lifetime',
                    sub: '${FxBook.instance.formatCents(w.lifetimeCents)} · Open sales',
                    onTap: () => open('sales'),
                  ),
                  KitRow(
                    leading: Image.asset('assets/store/nowssb-store-mark.png', fit: BoxFit.cover),
                    title: 'Available',
                    sub: '${FxBook.instance.formatCents(w.cash)} · Open payouts',
                    onTap: () => open('payouts'),
                  ),
                  KitRow(
                    leading: Image.asset('assets/store/nowssb-store-mark.png', fit: BoxFit.cover),
                    title: 'Payout account',
                    sub: w.payoutRail.isEmpty ? 'Wise or PayPal · Set account' : 'Saved · Change',
                    onTap: () => _openAccount(context),
                  ),
                  KitRow(
                    key: const Key('earnings-bank-details'),
                    leading: const _BankMark(),
                    title: 'Bank / payout details',
                    sub: 'Bank account, UPI, IBAN, PayPal or Wise',
                    onTap: () => PayoutDetailsPage.open(context),
                  ),
                ]),
              ),
              KitPane(
                key: const ValueKey('earnings-activity-pane'),
                mark: NwsbMarks.trending,
                eyebrow: 'Sales, team and payouts',
                title: 'Activity',
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final f in const [('all', 'All'), ('sale', 'Sales'), ('circle', 'Team'), ('payout', 'Payouts')])
                        GlassPill(key: Key('earnings-filter-${f.$1}'), label: f.$2, selected: _filter == f.$1, onTap: () => setState(() => _filter = f.$1)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if ((NwsbFirebase.ready ? FirebaseAuth.instance.currentUser : null) case final user?)
                    _History(uid: user.uid, filter: _filter)
                  else
                    const EconomyMessage(title: 'Sign in to see your earnings', body: 'Sales, referral commissions and payouts show up here.'),
                ]),
              ),
            ],
          );
        },
      ),
    );
  }
  /// Normal #2 — Ultra Simple Earn: light page, bold title, a dark rounded
  /// balance panel like the reference's bottom panel, then plain rows.
  Widget _ultraEarnings(BuildContext context) {
    return Scaffold(
      key: const ValueKey('ultra-earn'),
      backgroundColor: EG.page,
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: EconomyMirror.instance,
          builder: (context, _) {
            final w = EconomyMirror.instance;
            final unsupported = _country == 'XX';
            final canPay =
                !unsupported && w.payoutRail.isNotEmpty && w.cash > 0;
            final VoidCallback payTap = canPay
                ? () => _requestPayout(context, w.cash)
                : w.payoutRail.isEmpty
                    ? () => _openAccount(context)
                    : () => ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text(
                                'Nothing is available to pay out yet. Cleared sales show up here after 30 days.')));
            void go(Widget page) => Navigator.of(context)
                .push(MaterialPageRoute<void>(builder: (_) => page));
            void open(String tab) => go(switch (tab) {
                  'sales' => const UltraEarnLifetimePage(),
                  'payouts' => UltraEarnAvailablePage(
                      onRequest: () => _requestPayout(context, w.cash),
                      onAccount: () => go(const UltraPayoutAccountPage())),
                  'team' => const UltraEarnTeamPage(),
                  'invite' => const UltraEarnInvitePage(),
                  _ => const UltraEarnTargetsPage(),
                });
            return ListView(
              padding: const EdgeInsets.only(bottom: 32),
              children: [
                // Daily earnings + performance, laid out like the banking
                // reference: avatar row, centred balance, action row, week card.
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
                  child: Row(
                    children: [
                      // Avatar alone on the left like the reference; system back
                      // and the iOS edge swipe close the page.
                      const _EarnAvatar(),
                      const Spacer(),
                      EarnRoundButton(
                        key: const Key('earn-perf-invite-link'),
                        icon: Icons.qr_code_scanner_rounded,
                        tooltip: 'Your reference link',
                        child: const EarnScanMark(),
                        onTap: () => open('invite'),
                      ),
                      const SizedBox(width: 10),
                      EarnRoundButton(
                        key: const Key('earn-perf-activity'),
                        icon: Icons.notifications_none_rounded,
                        tooltip: 'Sales activity',
                        dot: w.unread > 0,
                        onTap: () => open('sales'),
                      ),
                    ],
                  ),
                ),
                EarnDailyBuilder(
                  builder: (context, daily) {
                    final (progress, leftNote, rightNote) = earnTargetNotes(w);
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(14, 0, 14, 0),
                      child: Column(
                        children: [
                          const SizedBox(height: 62),
                          EarnBalanceHero(
                            key: const ValueKey('earn-perf-hero'),
                            cents: w.cash,
                            monthCents: daily.monthCents,
                          ),
                          const SizedBox(height: 74),
                          EarnActionRow(
                            // Without a saved account this opens the account sheet first.
                            primaryLabel: 'Withdraw',
                            onPrimary: payTap,
                            secondaryLabel: 'Invite',
                            onSecondary: () => open('invite'),
                            onPlus: () => open('team'),
                          ),
                          const SizedBox(height: 12),
                          EarnWeekCard(
                            daily: daily,
                            progress: progress,
                            leftNote: leftNote,
                            rightNote: rightNote,
                            onInsights: () => open('targets'),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const USectionHead('Your earning'),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    children: [
                      URow(
                        icon: Icons.trending_up_rounded,
                        title: 'Lifetime',
                        subtitle:
                            '${FxBook.instance.formatCents(w.lifetimeCents)} · Sales',
                        onTap: () => open('sales'),
                      ),
                      URow(
                        icon: Icons.account_balance_wallet_outlined,
                        title: 'Available',
                        subtitle:
                            '${FxBook.instance.formatCents(w.cash)} · Payouts',
                        onTap: () => open('payouts'),
                      ),
                      URow(
                        icon: Icons.group_outlined,
                        title: 'Team',
                        subtitle: 'Add people · Leg 1 and Leg 2',
                        onTap: () => EarnTeamPage.open(context),
                      ),
                      URow(
                        icon: Icons.link_rounded,
                        title: 'Invite',
                        subtitle: 'Your reference link',
                        onTap: () => open('invite'),
                      ),
                      URow(
                        icon: Icons.flag_outlined,
                        title: 'Targets',
                        onTap: () => open('targets'),
                      ),
                      URow(
                        icon: Icons.account_balance_outlined,
                        title: 'Payout account',
                        subtitle: w.payoutRail.isEmpty
                            ? 'Wise or PayPal · Set account'
                            : 'Saved · Change',
                        onTap: () => go(const UltraPayoutAccountPage()),
                      ),
                      URow(
                        icon: Icons.credit_card_outlined,
                        title: 'Bank / payout details',
                        subtitle: 'Bank account, UPI, IBAN, PayPal or Wise',
                        onTap: () => PayoutDetailsPage.open(context),
                      ),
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

/// Builds readable rows from the server's ledgers. Pure so it can be tested.
List<EarningsRow> earningsRows({
  required List<Map<String, dynamic>> cash,
  required List<Map<String, dynamic>> payouts,
  required int nowMs,
}) {
  final rows = <EarningsRow>[];
  for (final d in cash) {
    final reason = '${d['reason'] ?? ''}'.toLowerCase();
    final cents = (d['delta'] as num?)?.toInt() ?? 0;
    final at = (d['at'] as num?)?.toInt() ?? 0;
    // Payouts already come from payoutRequests; skip their ledger mirror to avoid counting twice.
    if (reason.contains('payout')) continue;
    final team = reason.contains('commission') && !reason.contains('direct');
    final availableAt = (d['availableAt'] as num?)?.toInt() ?? 0;
    final held = d['held'] == true && availableAt > nowMs;
    final status = held ? 'Pending until ${_date(availableAt)}' : 'Available';
    rows.add(EarningsRow(team ? 'circle' : 'sale', team ? 'Team commission' : (reason.contains('direct') ? 'Your sale' : 'Earning'), cents, status, at));
  }
  for (final d in payouts) {
    final cents = (d['amountBase'] as num?)?.toInt() ?? 0;
    rows.add(EarningsRow('payout', 'Payout', -cents, _status(d['status']), (d['at'] as num?)?.toInt() ?? 0));
  }
  rows.sort((x, y) => y.at.compareTo(x.at));
  return rows;
}

String _date(int ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return '${d.day} ${m[d.month - 1]}';
}

/// The sales / team / payout list, for the Ultra Simple Earn pages.
class EarnHistory extends StatelessWidget {
  const EarnHistory({super.key, required this.uid, required this.filter});
  final String uid;
  final String filter;
  @override
  Widget build(BuildContext context) => _History(uid: uid, filter: filter);
}

class _History extends StatelessWidget {
  const _History({required this.uid, required this.filter});
  final String uid;
  final String filter;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: LiveCache.of('cashLedger:$uid', () => FirebaseFirestore.instance.collection('cashLedger').where('uid', isEqualTo: uid).limit(60).snapshots()),
      initialData: LiveCache.latest<QuerySnapshot<Map<String, dynamic>>>('cashLedger:$uid'),
      builder: (context, cashSnap) {
        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: LiveCache.of('payoutRequests:$uid', () => FirebaseFirestore.instance.collection('payoutRequests').where('uid', isEqualTo: uid).limit(20).snapshots()),
          initialData: LiveCache.latest<QuerySnapshot<Map<String, dynamic>>>('payoutRequests:$uid'),
          builder: (context, paySnap) {
            if (cashSnap.hasError || paySnap.hasError) {
              return const EconomyMessage(title: 'Could not load earnings', body: 'Check your connection and open this page again.');
            }
            if (!cashSnap.hasData || !paySnap.hasData) return const EconomySkeleton();
            final rows = earningsRows(
              cash: [for (final d in cashSnap.data!.docs) d.data()],
              payouts: [for (final d in paySnap.data!.docs) d.data()],
              nowMs: DateTime.now().millisecondsSinceEpoch,
            );
            final shown = rows.where((row) => filter == 'all' || row.kind == filter).toList();
            if (shown.isEmpty) {
              return const EconomyMessage(title: 'Nothing here yet', body: 'Sales, team commissions and payouts will show up here.');
            }
            return Column(
              children: [
                for (final row in shown)
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                    decoration: BoxDecoration(color: const Color(0xF2050507), borderRadius: BorderRadius.circular(18)),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(row.title, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
                            if (row.status.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(row.status, style: const TextStyle(color: Color(0x8CFFFFFF), fontSize: 12.5)),
                            ],
                          ]),
                        ),
                        Text(FxBook.instance.formatCents(row.cents), style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}

String _status(Object? raw) => switch ('$raw') {
      'queued' => 'In the queue',
      'approved' => 'Approved, sends on payout day',
      'paid' => 'Paid',
      'rejected' => 'Returned to your balance',
      'pending' => 'Pending',
      'null' || '' => '',
      final other => other[0].toUpperCase() + other.substring(1),
    };

class EarningsRow {
  EarningsRow(this.kind, this.title, this.cents, this.status, this.at);
  final String kind;
  final String title;
  final int cents;
  final String status;
  final int at;
}


/// Leading mark for the Bank / payout details row (drawn, not a photo).
class _BankMark extends StatelessWidget {
  const _BankMark();
  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF3B2585), Color(0xFF120C26)])),
      child: Center(child: Icon(Icons.account_balance_rounded, color: NwsbColors.goldLight, size: 22)),
    );
  }
}

/// The signed-in person's photo (or a soft person mark), like the reference's
/// round avatar at the top left.
class _EarnAvatar extends StatelessWidget {
  const _EarnAvatar();

  @override
  Widget build(BuildContext context) {
    final url = NwsbFirebase.ready ? FirebaseAuth.instance.currentUser?.photoURL : null;
    return Container(
      width: 50,
      height: 50,
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(color: EG.pill, shape: BoxShape.circle),
      child: url != null && url.startsWith('http')
          ? Image.network(url, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.person_rounded, color: EG.pillInk))
          : const Icon(Icons.person_rounded, size: 26, color: EG.pillInk),
    );
  }
}
