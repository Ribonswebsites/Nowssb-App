/// NowssB Earn: How Earn works · Invite friends · Your sales · Get paid ·
/// Bonuses · Your level · Your team · Rules. Each one is its own simple page. Commission is computed by the
/// server through the money lock on real cleared Play sales only.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../account/payout_details_page.dart';
import '../earn/earn_start.dart';
import '../../screens/subscription.dart';

import '../../admin/layout/layout_sections.dart';
import '../../widgets/nwsb_icon.dart';
import '../economy/economy_api.dart';
import '../economy/money.dart';
import '../economy/reward_fx.dart';
import 'program_kit.dart';
import '../account/account_kit.dart';
import '../earn/earn_kit.dart';
import 'reference_program.dart';
import '../../admin/template/editable.dart';

const kEarnDisclaimer =
    'Commission is paid only on completed, verified purchases made by other customers. Earnings depend entirely on '
    'your own sales and are not guaranteed. Most people will earn little or nothing. Ranks cannot be bought. Refunded '
    'sales are reversed. Amounts are shown in your local currency and may be adjusted for exchange rates and taxes.';

/// The Good to know bar's one short line for [kEarnDisclaimer].
const kEarnDisclaimerLine = 'Verified sales only. Not guaranteed.';

const kEarnSpec = ProgramSpec(
  pageId: 'earn.program',
  title: 'NowssB Earn',
  mark: NwsbMarks.piggy,
  disclaimer: kEarnDisclaimer,
  accent: Colors.white,
  tabs: [
    ProgramTab('start', 'How Earn works', earnStartTab),
    ProgramTab('invite', 'Invite friends', _invite),
    ProgramTab('sales', 'Your sales', _sales),
    ProgramTab('payouts', 'Get paid', _payouts),
    ProgramTab('targets', 'Bonuses', _targets),
    ProgramTab('overview', 'Your level', _overview),
    ProgramTab('team', 'Your team', _team),
    ProgramTab('rules', 'Rules', _rules),
  ],
);

/// Index of an Earn tab id ('sales', 'payouts'…), for [EarnProgramPage].
int earnTabIndex(String id) => kEarnSpec.tabs.indexWhere((t) => t.id == id).clamp(0, kEarnSpec.tabs.length - 1);

/// Payout countries. Payouts go through a global provider (Wise / PayPal);
/// nothing here is tied to one country's ID or bank rails.
const kPayoutCountries = <(String, String)>[
  ('US', 'United States'),
  ('GB', 'United Kingdom'),
  ('CA', 'Canada'),
  ('AU', 'Australia'),
  ('IN', 'India'),
  ('AE', 'United Arab Emirates'),
  ('SG', 'Singapore'),
  ('DE', 'Germany'),
  ('FR', 'France'),
  ('JP', 'Japan'),
  ('BR', 'Brazil'),
  ('MX', 'Mexico'),
  ('NZ', 'New Zealand'),
  ('XX', 'Another country'),
];

/// The user's payout country, or 'XX' when it is not on the list.
String defaultPayoutCountry([String? saved]) {
  final pick = (saved != null && saved.isNotEmpty) ? saved : FxBook.instance.region;
  return kPayoutCountries.any((c) => c.$1 == pick) ? pick! : 'XX';
}

/// A rough email check so Save is not offered for an obvious typo.
bool looksLikeEmail(String v) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim());

/// True when the saved payout account can receive money. Reads the server's
/// global flag and accepts the older field name.
bool payoutReady(Map<String, dynamic> acct) => acct['ready'] == true || acct['kyc'] == true;

/// A signed money amount in the user's currency ("+$1.20", "−€3.00").
String signedMoney(num v) => '${v >= 0 ? '+' : '\u2212'}${FxBook.instance.formatPrice(v.abs())}';

/// Every Earn section reads the shared, kept copy of the Earn numbers;
/// while the first copy loads it draws with zeros instead of a blank.
Widget _earn(Widget Function(BuildContext, Map<String, dynamic>, VoidCallback) b) =>
    ServerView(action: 'earnSummary', placeholder: const {}, builder: b);

/// The section's one main button, big and white.
Widget _main(String label, IconData icon, VoidCallback onTap, {required String key}) => Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 14),
      child: EarnActionButton(key: ValueKey(key), label: label, icon: icon, onTap: onTap),
    );

/// A short plain note under a card.
Widget _note(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
      child: Text(text, style: const TextStyle(color: kEarnSoft, fontSize: 13, height: 1.45)),
    );

List<Widget> _overview(BuildContext context, Map<String, dynamic> s) => [
      LSection('standing', 'Your level', _earn((context, r, _) {
        final st = sMap(r['standing']);
        final words = sInt(r['words']);
        final next = st['nextWords'] == null ? null : sInt(st['nextWords']);
        final nextTitle = '${st['nextTitle'] ?? ''}';
        final rate = sNum(st['ratePct']);
        final canEarn = st['canEarn'] == true;
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (r['enabled'] == false || r['countryOk'] == false)
            const PCard(children: [PEmpty('Earn is not open in your country yet. Your link, coins and gifts still work.')]),
          EarnStatCard(
            key: const ValueKey('earn-overview-rank'),
            title: '${st['title'] ?? 'Starting out'}',
            status: canEarn ? const EarnStatusPill(EarnStatus.ongoing, text: 'Earning') : const EarnStatusPill(EarnStatus.upcoming, text: 'Not earning yet'),
            left: const EarnSide('You now', mark: NwsbMarks.crown),
            eyebrow: 'Words your friends bought',
            number: next == null || next <= 0 ? '$words' : '$words : $next',
            under: next == null || nextTitle.isEmpty ? 'Top level' : 'to reach $nextTitle',
            right: EarnSide(nextTitle.isEmpty ? 'Top level' : nextTitle, mark: NwsbMarks.trending),
            odds: [
              EarnOdd('Your share', '${sNum(rate)}%'),
              EarnOdd('Last 90 days', '${sInt(r['words90'])}'),
            ],
          ),
          const SizedBox(height: 12),
          _note(rate > 0
              ? 'You get $rate% of every sale (after tax and store fees). Sell more to get a bigger share.'
              : 'Your share starts when friends have bought ${next ?? 100} words with your link.'),
          if (!canEarn) ...[
            _note('To be paid cash you need your own paid plan. Your sales still count toward your level.'),
            _main('See plans', Icons.workspace_premium_outlined,
                () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SubscriptionScreen())), key: 'earn-level-plans'),
          ] else
            _main('Share my link', Icons.ios_share_rounded, () => shareEarnInvite(context), key: 'earn-level-share'),
          _ranks(sList(r['ranks'])),
        ]);
      })),
    ];

Widget _ranks(List<Map<String, dynamic>> ranks) => PCard(children: [
      const PHeading('Levels', 'Your share at each level', slot: 'earn_program.targets', mark: NwsbMarks.crown),
      if (ranks.isEmpty) const PEmpty('The levels are loading.', slot: 'earn_program.targets'),
      for (final x in ranks)
        PRow(
          title: '${x['title']}',
          sub: 'From ${sInt(x['minWords'])} words sold · your share ${sNum(x['ratePct'])}%',
          mark: NwsbMarks.crown,
        ),
    ]);

List<Widget> _team(BuildContext context, Map<String, dynamic> s) => [
      LSection('team', 'Your team', _earn((context, r, reload) {
        final team = sList(r['team']);
        final invites = sList(r['invites']);
        final sent = sList(r['sentInvites']);
        final st = sMap(r['standing']);
        final appoints = ((st['appoints'] as List?) ?? const []).map((e) => '$e').toList();
        final leg = (st['leg'] as List?) ?? const [0, 0];
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          EarnStatCard(
            key: const ValueKey('earn-team-card'),
            title: 'Your team',
            status: EarnStatusPill(team.isEmpty ? EarnStatus.upcoming : EarnStatus.ongoing, text: team.isEmpty ? 'No one yet' : 'Active'),
            left: const EarnSide('You', mark: NwsbMarks.user),
            eyebrow: 'People',
            number: '${team.length}',
            under: sInt(st['teamMax']) > 0 ? 'of ${sInt(st['teamMax'])} places' : 'in your team',
            right: const EarnSide('Your team', mark: NwsbMarks.people),
            odds: [
              EarnOdd('From them', '${leg.elementAtOrNull(0) ?? 0}%'),
              EarnOdd('From theirs', '${leg.elementAtOrNull(1) ?? 0}%'),
            ],
          ),
          const SizedBox(height: 12),
          _note(appoints.isEmpty
              ? 'At a higher level you can add people who already sell to your team, and earn a small extra share of their sales.'
              : 'Add someone by their NowssB code. You earn a small extra share of their sales.'),
          if (invites.isNotEmpty)
            PCard(children: [
              const PHeading('Invitations', 'Someone asked you to join their team', slot: 'earn_program.team', mark: NwsbMarks.people),
              for (final i in invites)
                PRow(
                  title: '${i['fromName'] ?? 'Someone'} asks you to join as ${i['rank'] ?? 'a member'}',
                  sub: shortDate(i['at']),
                  mark: NwsbMarks.people,
                  trailing: Wrap(spacing: 6, children: [
                    PClaim(label: 'Accept', action: 'answerAppointment', data: {'id': i['id'], 'accept': true}, onDone: (_) => reload()),
                    PClaim(label: 'No', action: 'answerAppointment', data: {'id': i['id'], 'accept': false}, filled: false, onDone: (_) => reload()),
                  ]),
                ),
            ]),
          if (appoints.isNotEmpty) _Appoint(ranks: appoints, onDone: reload),
          if (appoints.isEmpty) _main('See your level', Icons.workspace_premium_outlined, () => ProgramTabsScope.goTo(context, 'overview'), key: 'earn-team-level'),
          PCard(children: [
            PHeading('Members', 'Your team · ${team.length}', slot: 'earn_program.team', mark: NwsbMarks.people),
            if (team.isEmpty) const PEmpty('No one in your team yet.'),
            for (final m in team)
              PRow(title: '${m['name'] ?? 'Team member'}', sub: '${m['rank'] ?? ''} · ${sInt(m['words'])} words sold', mark: NwsbMarks.user),
          ]),
          if (sent.isNotEmpty)
            PCard(children: [
              const PHeading('Sent', 'Invitations you sent', slot: 'earn_program.team'),
              for (final i in sent) PRow(title: '${'${i['toName'] ?? ''}'.isEmpty ? 'Invitation' : i['toName']} · ${i['rank'] ?? ''}', sub: '${i['status']} · ${shortDate(i['at'])}', mark: NwsbMarks.people),
            ]),
        ]);
      })),
    ];
class _Appoint extends StatefulWidget {
  const _Appoint({required this.ranks, required this.onDone});
  final List<String> ranks;
  final VoidCallback onDone;
  @override
  State<_Appoint> createState() => _AppointState();
}

class _AppointState extends State<_Appoint> {
  final _c = TextEditingController();
  late String _rank = widget.ranks.first;
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PCard(children: [
        const PHeading('Grow your team', 'Add someone by their code', slot: 'earn_program.team', mark: NwsbMarks.people),
        EarnField(controller: _c, label: 'Referral code', hint: 'Their referral code', icon: Icons.tag_rounded, caps: TextCapitalization.characters, onChanged: (_) => setState(() {})),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final r in widget.ranks) GlassChoice(label: r, selected: _rank == r, onTap: () => setState(() => _rank = r)),
        ]),
        const SizedBox(height: 12),
        Align(alignment: Alignment.centerLeft, child: PClaim(label: 'Send invitation', action: 'appoint', enabled: _c.text.trim().length >= 3, data: {'code': _c.text.trim(), 'rank': _rank}, onDone: (_) {
          _c.clear();
          widget.onDone();
        })),
        const PEmpty('They accept in their own app. Nobody pays to join. Only real sales earn money.', slot: 'earn_program.team'),
      ]);
}

String _type(String t) => switch (t) {
      'direct' => 'Your sale',
      'leg1' => 'From your team',
      'leg2' => 'From your team (2nd)',
      'target' => 'Bonus',
      'pool' => 'Monthly top sellers bonus',
      'payout' => 'Withdrawal',
      'payout-return' => 'Withdrawal returned',
      'reversal' => 'Refunded sale taken back',
      _ => t,
    };

List<Widget> _sales(BuildContext context, Map<String, dynamic> s) => [
      LSection('ledger', 'Your sales', _earn((context, r, _) {
        final rows = sList(r['ledger']);
        final now = DateTime.now().millisecondsSinceEpoch;
        final net = rows.fold<num>(0, (a, x) => a + sNum(x['inr'] ?? x['amount']));
        final waiting = rows.where((x) => sInt(x['availableAt']) > now).length;
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          EarnStatCard(
            key: const ValueKey('earn-sales-card'),
            title: 'Your sales',
            status: EarnStatusPill(rows.isEmpty ? EarnStatus.upcoming : EarnStatus.ongoing, text: rows.isEmpty ? 'No sales yet' : 'Active'),
            left: EarnSide(rows.length == 1 ? '1 sale' : '${rows.length} sales', mark: NwsbMarks.trending),
            eyebrow: 'You earned',
            number: signedMoney(net),
            under: 'after refunds',
            right: EarnSide('$waiting waiting', mark: NwsbMarks.hourglass),
            odds: [
              EarnOdd('Waiting', '$waiting'),
              EarnOdd('Ready', '${rows.length - waiting}'),
            ],
          ),
          const SizedBox(height: 12),
          _note('A sale waits 30 days in case of a refund. Then the cash is ready to withdraw.'),
          _main(rows.isEmpty ? 'Share my link to get sales' : 'Share my link', Icons.ios_share_rounded, () => shareEarnInvite(context), key: 'earn-sales-share'),
          PCard(children: [
            const PHeading('History', 'Every sale', slot: 'earn_program.sales', mark: NwsbMarks.trending),
            if (rows.isEmpty) const PEmpty('No sales yet. When a friend buys words with your link, it shows here.'),
            for (final x in rows)
              PRow(
                title: _type('${x['type']}'),
                sub: '${'${x['note'] ?? ''}'.isEmpty ? '' : '${x['note']} · '}${sInt(x['availableAt']) > now ? 'ready ${shortDate(x['availableAt'])} · ' : ''}${shortDate(x['at'])}',
                mark: NwsbMarks.earn,
                trailing: Text(signedMoney(sNum(x['inr'] ?? x['amount'])), style: TextStyle(color: sNum(x['inr'] ?? x['amount']) >= 0 ? Colors.white : kEarnMuted, fontWeight: FontWeight.w800)),
              ),
          ]),
        ]);
      })),
    ];

Widget _targetCard(Map<String, dynamic> x, int words) {
  final goal = sInt(x['words']);
  final reached = x['reached'] == true;
  final cash = sNum(x['cashINR']);
  final coins = sInt(x['coins']);
  final coupon = '${x['coupon'] ?? ''}';
  return EarnStatCard(
    key: ValueKey('earn-target-$goal'),
    title: 'Goal: $goal words',
    status: EarnStatusPill(reached ? EarnStatus.reached : EarnStatus.ongoing),
    left: const EarnSide('You', mark: NwsbMarks.user),
    eyebrow: 'Words sold',
    number: reached ? '$goal : $goal' : '$words : $goal',
    under: reached || goal <= 0 ? 'Reached' : '${(goal - words).clamp(0, 1 << 31)} to go',
    right: const EarnSide('Bonus', mark: NwsbMarks.rewards),
    odds: [
      if (cash > 0) EarnOdd('Cash', FxBook.instance.formatPrice(cash)),
      if (coins > 0) EarnOdd('Coins', '$coins', coin: true),
      if (coupon.isNotEmpty) EarnOdd('Coupon', rarityTitle(coupon)),
    ],
  );
}

String _prize(Map<String, dynamic> x) {
  final cash = sNum(x['cashINR']);
  final coins = sInt(x['coins']);
  return [if (cash > 0) FxBook.instance.formatPrice(cash), if (coins > 0) '$coins coins'].join(' + ');
}

List<Widget> _targets(BuildContext context, Map<String, dynamic> s) => [
      LSection('targets', 'Bonuses', _earn((context, r, _) {
        final t = sList(r['targets']);
        final words = sInt(r['words']);
        final firstOpen = t.indexWhere((x) => x['reached'] != true);
        final head = firstOpen >= 0 ? firstOpen : t.length - 1;
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (t.isEmpty) const PCard(children: [PEmpty('No bonus goals right now. Check back soon.', slot: 'earn_program.targets')]),
          if (t.isNotEmpty) _targetCard(t[head], words),
          const SizedBox(height: 12),
          _note('When your friends have bought enough words, the bonus is added on its own. Bonus cash waits 30 days, like sales.'),
          _main('Share my link', Icons.ios_share_rounded, () => shareEarnInvite(context), key: 'earn-targets-share'),
          if (t.length > 1)
            PCard(children: [
              const PHeading('All goals', 'Bonus at each goal', slot: 'earn_program.targets', mark: NwsbMarks.rewards),
              for (var i = 0; i < t.length; i++)
                PRow(
                  key: ValueKey('earn-target-list-${sInt(t[i]['words'])}'),
                  title: '${sInt(t[i]['words'])} words',
                  sub: t[i]['reached'] == true ? 'Reached' : '${(sInt(t[i]['words']) - words).clamp(0, 1 << 31)} to go',
                  mark: NwsbMarks.rewards,
                  trailing: Text(_prize(t[i]), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                ),
            ]),
        ]);
      })),
    ];

List<Widget> _payouts(BuildContext context, Map<String, dynamic> s) => [
      LSection('payouts', 'Get paid', _earn((context, r, reload) {
        final bal = sMap(r['balances']);
        final acct = sMap(r['payoutAccount']);
        final ready = payoutReady(acct);
        final available = sNum(bal['availableINR']);
        final min = sNum(bal['minPayoutINR']);
        final enough = available > 0 && available >= min;
        final fx = FxBook.instance;
        final method = '${acct['method'] ?? ''}';
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          EarnStatCard(
            key: const ValueKey('earn-payouts-card'),
            title: 'Your cash',
            status: EarnStatusPill(ready && enough ? EarnStatus.ongoing : EarnStatus.upcoming, text: ready && enough ? 'Ready' : 'Not yet'),
            left: const EarnSide('You can withdraw', mark: NwsbMarks.earn),
            eyebrow: 'Ready now',
            number: fx.formatPrice(available),
            under: min > 0 ? 'Minimum ${fx.formatPrice(min)}' : 'No minimum',
            right: EarnSide(ready ? 'Details added' : 'No details yet', mark: NwsbMarks.shield),
            odds: [
              EarnOdd('On its way', fx.formatPrice(sNum(bal['pendingINR']))),
              EarnOdd('Earned in total', fx.formatPrice(sNum(bal['lifetimeINR']))),
            ],
          ),
          const SizedBox(height: 12),
          _note(!enough
              ? (min > 0 ? 'You can withdraw when you reach ${fx.formatPrice(min)}.' : 'Nothing to withdraw yet.')
              : ready
                  ? 'Tap Withdraw. A person checks it, then the money is sent.'
                  : 'Add where we should send your money, then withdraw.'),
          _main('Withdraw', Icons.south_rounded, () => showEarnPayoutSheet(context).then((_) => reload()), key: 'earn-payouts-withdraw'),
          PCard(children: [
            PRow(
              key: const ValueKey('earn.payout.bank'),
              title: 'Where we send your money',
              sub: ready ? (method == 'paypal' ? 'PayPal' : method == 'wise' ? 'Wise' : 'Saved') : 'Bank, PayPal or Wise',
              mark: NwsbMarks.shield,
              trailing: TextButton(
                onPressed: () => PayoutDetailsPage.open(context).then((_) => reload()),
                style: earnButtonStyle(),
                child: Text(ready ? 'Change' : 'Add', style: const TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
          ]),
          const PEmpty('One payout account per person. Taxes may apply where you live.', slot: 'earn_program.payouts'),
        ]);
      })),
    ];

List<Widget> _invite(BuildContext context, Map<String, dynamic> s) => [
      LSection('invitehead', 'Invite friends', ServerView(
        action: 'linkHub',
        placeholder: const {},
        builder: (context, r, _) {
          final links = sList(r['links']);
          int sum(String k) => links.fold<int>(0, (a, l) => a + sInt(l[k]));
          var code = '${r['code'] ?? ''}';
          if (code.isEmpty) code = EconomyMirror.instance.code;
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            EarnStatCard(
              key: const ValueKey('earn-invite-card'),
              title: 'Your invite code',
              status: EarnStatusPill(code.isEmpty ? EarnStatus.upcoming : EarnStatus.ongoing, text: code.isEmpty ? 'Being made' : 'Active'),
              left: const EarnSide('Your link', mark: NwsbMarks.reference),
              eyebrow: 'Your code',
              number: code.isEmpty ? '—' : code,
              under: 'share it with friends',
              right: const EarnSide('Friends', mark: NwsbMarks.people),
              odds: [
                EarnOdd('Opened', '${sum('opens')}'),
                EarnOdd('Joined', '${sum('signups')}'),
                EarnOdd('Bought', '${sum('buyers')}'),
              ],
            ),
            const SizedBox(height: 12),
            _main('Share my link', Icons.ios_share_rounded, () => shareEarnInvite(context), key: 'earn-invite-share'),
            Row(children: [
              Expanded(
                child: TextButton(
                  key: const ValueKey('earn-invite-copy-code'),
                  onPressed: () => copyEarnCode(context),
                  style: earnButtonStyle(filled: false),
                  child: const Text('Copy code', style: TextStyle(fontWeight: FontWeight.w800)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextButton(
                  key: const ValueKey('earn-invite-copy-link'),
                  onPressed: () async {
                    final i = await EarnData.invite();
                    if (i.url.isEmpty) return;
                    await Clipboard.setData(ClipboardData(text: i.url));
                    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Link copied.')));
                  },
                  style: earnButtonStyle(filled: false),
                  child: const Text('Copy link', style: TextStyle(fontWeight: FontWeight.w800)),
                ),
              ),
            ]),
            const SizedBox(height: 12),
            _note('Friends who join with your link get their first words for less. When they buy, you earn a share.'),
          ]);
        },
      )),
      const LSection('enter', 'Enter a friend\u2019s code', ReferenceEnterCode()),
    ];

List<Widget> _rules(BuildContext context, Map<String, dynamic> s) {
  final lock = sMap(sMap(s['config'])['lock']);
  String pct(String k, String fallback) => lock[k] == null ? fallback : '${sNum(lock[k])}%';
  final hold = lock['holdDays'] == null ? '30' : '${sInt(lock['holdDays'])}';
  return [
    LSection('rules', 'Rules', PCard(key: const ValueKey('earn-rules-card'), children: [
      const PHeading('Rules', 'What counts', slot: 'earn_program.rules', mark: NwsbMarks.shield),
      PRules([
        'You earn only when someone else buys with your link, and only after the store confirms the payment.',
        'Tax and the store fee (at least ${pct('storeReservePct', 'the Play fee')}) come off first. Your share is taken from what is left.',
        'All shares together are never more than ${pct('payoutCapPct', 'a fixed cap')} of what is left. NowssB keeps the rest.',
        'Each sale waits $hold days in case of a refund. A refunded sale is taken back.',
        'Your own purchases, other accounts you control, and buying for each other inside a team never count.',
        'Coins are not cash and cannot be withdrawn.',
        'Earnings are not guaranteed. Most people earn little or nothing. Levels cannot be bought.',
      ], slot: 'earn_program.rules'),
    ])),
  ];
}
