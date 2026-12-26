/// Normal #2 — Ultra Simple Earn: each "Your earning" row opens its own
/// page (Ribon, Dec 23: "they should open their own"): Lifetime & Sales,
/// Available & Payouts, Team, Invite, Targets and Payout account. White
/// canvas, bold title, one dark navy rounded-24 card with the number and the
/// action, then plain rows — the Ultra Simple Checkout language.
library;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/firebase.dart';
import '../../screens/ultra/ultra_kit.dart';
import '../economy/economy_api.dart';
import '../economy/economy_theme.dart';
import '../economy/money.dart';
import '../programs/earn_program.dart' show defaultPayoutCountry, looksLikeEmail;
import 'earn_start.dart' show shareEarnInvite;
import 'earnings_screen.dart' show EarnHistory;

const kUltraNavy = Color(0xFF131622);
const _navyMuted = Color(0xFF9AA0B4);

String _money(int cents) => FxBook.instance.formatCents(cents);

/// Shared white page with the navy hero card.
class UltraEarnPage extends StatelessWidget {
  const UltraEarnPage({
    super.key,
    required this.title,
    required this.eyebrow,
    required this.value,
    required this.caption,
    required this.children,
    this.action,
    this.onAction,
    this.secondary,
    this.onSecondary,
  });

  final String title;
  final String eyebrow;
  final String value;
  final String caption;
  final List<Widget> children;
  final String? action;
  final VoidCallback? onAction;
  final String? secondary;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: ValueKey('ultra-earn-page-${title.toLowerCase()}'),
      backgroundColor: Colors.white,
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: EconomyMirror.instance,
          builder: (context, _) => ListView(
            padding: EdgeInsets.only(bottom: 32 + MediaQuery.paddingOf(context).bottom),
            children: [
              UTopBar(title: title, onBack: () => Navigator.of(context).maybePop()),
              Container(
                margin: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
                decoration: BoxDecoration(
                  color: kUltraNavy,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(eyebrow.toUpperCase(),
                        style: uText(11.5, FontWeight.w700, color: _navyMuted, spacing: 1)),
                    const SizedBox(height: 6),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(value,
                          maxLines: 1,
                          style: uText(32, FontWeight.w800, color: Colors.white, spacing: -0.5)),
                    ),
                    const SizedBox(height: 4),
                    Text(caption,
                        style: uText(13, FontWeight.w500, color: _navyMuted, height: 1.4)),
                    if (action != null) ...[
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: UWhitePillButton(label: action!, onTap: onAction),
                      ),
                    ],
                    if (secondary != null) ...[
                      const SizedBox(height: 10),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: onSecondary,
                        child: Container(
                          height: 50,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(25),
                            border: Border.all(color: const Color(0xFF3A3F52)),
                          ),
                          child: Text(secondary!,
                              style: uText(15, FontWeight.w700, color: Colors.white)),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}

Widget _rows(List<Widget> rows) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(children: rows),
    );

Widget _stat(IconData icon, String title, String value) => URow(
      icon: icon,
      title: title,
      trailing: Text(value, style: uText(15, FontWeight.w700)),
    );

Widget _history(String filter) {
  final user = NwsbFirebase.ready ? FirebaseAuth.instance.currentUser : null;
  return Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20),
    child: user == null
        ? Text('Sign in to see this list. It fills in as soon as something happens.',
            style: uText(13.5, FontWeight.w500, color: U.muted, height: 1.4))
        : EarnHistory(uid: user.uid, filter: filter, onLight: true),
  );
}

// ─────────────────────────── Lifetime & Sales ───────────────────────────

class UltraEarnLifetimePage extends StatelessWidget {
  const UltraEarnLifetimePage({super.key});

  @override
  Widget build(BuildContext context) {
    final w = EconomyMirror.instance;
    return UltraEarnPage(
      title: 'Lifetime & Sales',
      eyebrow: 'Lifetime earnings',
      value: _money(w.lifetimeCents),
      caption: 'Everything you have earned from your own sales and your team.',
      children: [
        const USectionHead('Commission summary'),
        _rows([
          _stat(Icons.shopping_bag_outlined, 'Units sold', '${w.unitsSold}'),
          _stat(Icons.translate_rounded, 'Words sold', '${w.wordsSold}'),
          _stat(Icons.workspace_premium_outlined, 'Seller tier', w.sellerTier),
        ]),
        const USectionHead('Sales'),
        _history('sale'),
      ],
    );
  }
}

// ─────────────────────────── Available & Payouts ───────────────────────────

class UltraEarnAvailablePage extends StatelessWidget {
  const UltraEarnAvailablePage({super.key, required this.onRequest, required this.onAccount});
  final VoidCallback onRequest;
  final VoidCallback onAccount;

  @override
  Widget build(BuildContext context) {
    final w = EconomyMirror.instance;
    final hasAccount = w.payoutRail.isNotEmpty;
    return UltraEarnPage(
      title: 'Available & Payouts',
      eyebrow: 'Available to pay out',
      value: _money(w.cash),
      caption: w.holds > 0
          ? '${w.holds} sale${w.holds == 1 ? '' : 's'} still on the 30-day hold.'
          : 'Cleared sales land here after 30 days.',
      action: hasAccount ? 'Request payout' : 'Set payout account',
      onAction: hasAccount ? onRequest : onAccount,
      children: [
        const USectionHead('Payout account'),
        _rows([
          URow(
            icon: Icons.account_balance_outlined,
            title: hasAccount ? 'Saved account' : 'No account yet',
            subtitle: hasAccount ? w.payoutRail.toUpperCase() : 'Wise or PayPal',
            onTap: onAccount,
          ),
        ]),
        const USectionHead('Payout history'),
        _history('payout'),
      ],
    );
  }
}

// ─────────────────────────────── Team ───────────────────────────────

class UltraEarnTeamPage extends StatelessWidget {
  const UltraEarnTeamPage({super.key});

  @override
  Widget build(BuildContext context) {
    final w = EconomyMirror.instance;
    return UltraEarnPage(
      title: 'Team',
      eyebrow: 'Your team',
      value: '${w.teamCount} ${w.teamCount == 1 ? 'person' : 'people'}',
      caption: 'People who joined under you. Their sales earn you a team commission.',
      children: [
        const USectionHead('Breakdown'),
        _rows([
          _stat(Icons.group_outlined, 'Active members', '${w.teamCount}'),
          _stat(Icons.how_to_reg_outlined, 'Paid referrals', '${w.paidReferrals}'),
          _stat(Icons.military_tech_outlined, 'Circle tier', w.circleTier),
          _stat(Icons.stars_outlined, 'Partner points', '${w.partnerPoints}'),
        ]),
        const USectionHead('Team commissions'),
        _history('circle'),
      ],
    );
  }
}

// ─────────────────────────────── Invite ───────────────────────────────

class UltraEarnInvitePage extends StatelessWidget {
  const UltraEarnInvitePage({super.key});

  @override
  Widget build(BuildContext context) {
    final code = EconomyMirror.instance.code;
    final url = code.isEmpty ? '' : 'https://nowssb.com/w/app?r=${code}';
    return UltraEarnPage(
      title: 'Invite',
      eyebrow: 'Your reference link',
      value: code.isEmpty ? 'Link on its way' : code,
      caption: url.isEmpty ? 'Sign in and your own code appears here.' : url,
      action: 'Copy link',
      onAction: () async {
        if (url.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Sign in to get your own link.')));
          return;
        }
        await Clipboard.setData(ClipboardData(text: url));
        if (context.mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text('Link copied')));
        }
      },
      secondary: 'Share',
      onSecondary: () => shareEarnInvite(context),
      children: [
        const USectionHead('How it works'),
        _rows(const [
          URow(icon: Icons.send_outlined, title: 'Share your link', subtitle: 'Friends open NowssB with your code already in.'),
          URow(icon: Icons.person_add_alt_outlined, title: 'They join', subtitle: 'They are added to your team when they sign up.'),
          URow(icon: Icons.payments_outlined, title: 'You earn', subtitle: 'A commission on what they buy, paid after the 30-day hold.'),
        ]),
      ],
    );
  }
}

// ─────────────────────────────── Targets ───────────────────────────────

class UltraEarnTargetsPage extends StatelessWidget {
  const UltraEarnTargetsPage({super.key});

  static const milestones = [10, 50, 100, 250, 500, 1000];

  @override
  Widget build(BuildContext context) {
    final w = EconomyMirror.instance;
    final sold = w.unitsSold;
    final next = w.nextSellerTarget > 0 ? w.nextSellerTarget : 100;
    return UltraEarnPage(
      title: 'Targets',
      eyebrow: 'Next target',
      value: '${sold.clamp(0, next)} / ${next}',
      caption: sold >= next
          ? 'Target reached — your next tier is being confirmed.'
          : '${next - sold} more sales to reach your next tier (${w.sellerTier} now).',
      children: [
        const USectionHead('Milestones'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            children: [
              for (final m in milestones)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: sold >= m ? kUltraNavy : U.chip,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          sold >= m ? Icons.verified_rounded : Icons.flag_outlined,
                          size: 20,
                          color: sold >= m ? Colors.white : U.ink,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${m} sales', style: uText(15, FontWeight.w600)),
                            const SizedBox(height: 6),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(2),
                              child: LinearProgressIndicator(
                                value: (sold / m).clamp(0.0, 1.0),
                                minHeight: 3,
                                backgroundColor: U.line,
                                color: kUltraNavy,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(sold >= m ? 'Done' : '${(sold / m * 100).clamp(0, 100).round()}%',
                          style: uText(13, FontWeight.w600, color: U.muted)),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────── Payout account ───────────────────────────

class UltraPayoutAccountPage extends StatefulWidget {
  const UltraPayoutAccountPage({super.key});

  @override
  State<UltraPayoutAccountPage> createState() => _UltraPayoutAccountPageState();
}

class _UltraPayoutAccountPageState extends State<UltraPayoutAccountPage> {
  final _email = TextEditingController();
  final _legal = TextEditingController();
  String _method = 'wise';
  late final String _country = defaultPayoutCountry(EconomyMirror.instance.country);
  bool _saving = false;

  @override
  void dispose() {
    _email.dispose();
    _legal.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_country == 'XX') return;
    if (!looksLikeEmail(_email.text) || _legal.text.trim().length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Enter the account email and your legal name.')));
      return;
    }
    setState(() => _saving = true);
    try {
      final result = await EconomyApi.call('savePayoutAccount', {
        'country': _country,
        'legalName': _legal.text.trim(),
        'method': _method,
        'email': _email.text.trim(),
      });
      await EconomyMirror.instance.refresh();
      if (!mounted) return;
      final msg = '${result['message'] ?? ''}';
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg.isNotEmpty ? msg : 'Payout account saved.')));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Could not save. Check your connection and try again.')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _field(String label, TextEditingController c, {TextInputType? type}) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: uText(13, FontWeight.w600, color: U.muted)),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: U.field,
                borderRadius: BorderRadius.circular(16),
              ),
              child: TextField(
                controller: c,
                keyboardType: type,
                style: uText(15, FontWeight.w500),
                decoration: const InputDecoration(border: InputBorder.none),
              ),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final w = EconomyMirror.instance;
    final unsupported = _country == 'XX';
    return UltraEarnPage(
      title: 'Payout account',
      eyebrow: 'Status',
      value: w.payoutRail.isEmpty ? 'Not set' : 'Verified · ${w.payoutRail.toUpperCase()}',
      caption: unsupported
          ? 'Payouts are not available in your country yet. Your balance stays safe here.'
          : 'Payouts go to the Wise or PayPal account you save here.',
      action: unsupported ? null : (_saving ? 'Saving…' : 'Save account'),
      onAction: _saving ? null : _save,
      children: [
        const USectionHead('Method'),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: Row(
            children: [
              for (final (id, label) in const [('wise', 'Wise'), ('paypal', 'PayPal')]) ...[
                if (id != 'wise') const SizedBox(width: 8),
                UChip(
                  key: ValueKey('ultra-payout-${id}'),
                  label: label,
                  selected: _method == id,
                  onTap: () => setState(() => _method = id),
                ),
              ],
            ],
          ),
        ),
        _field(_method == 'paypal' ? 'PayPal email' : 'Wise email', _email,
            type: TextInputType.emailAddress),
        _field('Legal name (as on the account)', _legal),
      ],
    );
  }
}
