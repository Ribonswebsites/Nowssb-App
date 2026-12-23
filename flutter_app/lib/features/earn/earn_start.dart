/// NowssB Earn, made simple (Ribon, Nov 30): the shared data (loaded once,
/// kept for the session), the Invite share sheet, the Payout sheet, the
/// first-open intro cards and the Start page ("How to use Earn").
library;

import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../admin/layout/layout_sections.dart';
import '../../screens/nwsb_sign_in_sheet.dart';
import '../../widgets/nwsb_icon.dart';
import '../account/payout_details_page.dart';
import '../economy/economy_api.dart';
import '../economy/money.dart';
import '../economy/reward_fx.dart';
import '../programs/program_kit.dart';
import 'earn_kit.dart';

// ─── one Earn section ───────────────────────────────────────────────────────

/// One Earn section: its own page with one idea and one main button.
class EarnSection {
  const EarnSection(this.id, this.title, this.line, this.art, this.mark);
  final String id;
  final String title;
  final String line;
  final String art;
  final String mark;
}

/// The Earn sections in the order the main screen lists them.
const kEarnSections = <EarnSection>[
  EarnSection('invite', 'Invite friends', 'Share your link and code', 'assets/store/nowssb-store-mark.png', NwsbMarks.reference),
  EarnSection('sales', 'Your sales', 'What your friends bought', 'assets/store/nowssb-store-mark.png', NwsbMarks.trending),
  EarnSection('payouts', 'Get paid', 'Send your cash to your bank', 'assets/store/nowssb-store-mark.png', NwsbMarks.earn),
  EarnSection('targets', 'Bonuses', 'Extra cash at each goal', 'assets/store/nowssb-store-mark.png', NwsbMarks.rewards),
  EarnSection('overview', 'Your level', 'Sell more, get a bigger share', 'assets/store/nowssb-store-mark.png', NwsbMarks.crown),
  EarnSection('team', 'Your team', 'People who sell with you', 'assets/store/nowssb-store-mark.png', NwsbMarks.people),
  EarnSection('rules', 'Rules', 'What counts and what does not', 'assets/store/nowssb-store-mark.png', NwsbMarks.shield),
];

/// The Start page's entry.
const kEarnStart = EarnSection('start', 'How Earn works', '5 easy steps, from your link to cash', 'assets/store/nowssb-store-mark.png', NwsbMarks.compass);

EarnSection earnSection(String id) => id == 'start' ? kEarnStart : kEarnSections.firstWhere((s) => s.id == id, orElse: () => kEarnStart);

/// A section's picture, with a plain dark fallback.
Widget earnArt(String asset, {BoxFit fit = BoxFit.cover}) => Image.asset(
      asset,
      fit: fit,
      errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFF1A1A1E)),
    );

// ─── data: load once, keep it ───────────────────────────────────────────────

/// The Earn numbers and the invite link, loaded once and kept for the app
/// run (every section reads the same copy, so opening one is instant).
abstract final class EarnData {
  static Future<Map<String, dynamic>> _get(String action) =>
      ServerViewCache.load(ServerViewCache.keyFor(action, const {}), action, const {});

  /// Starts both loads in the background; errors are left to the pages.
  static void prefetch() {
    if (EconomyMirror.instance.uid == null) return;
    for (final a in const ['earnSummary', 'linkHub']) {
      final hit = ServerViewCache.peek(ServerViewCache.keyFor(a, const {}));
      if (hit != null && DateTime.now().difference(hit.at) < ServerViewCache.fresh) continue;
      _get(a).catchError((Object _) => <String, dynamic>{});
    }
  }

  static Map<String, dynamic>? peek(String action) => ServerViewCache.peek(ServerViewCache.keyFor(action, const {}))?.r;

  /// The invite link and code, from the server or the wallet's own code.
  static Future<({String url, String code})> invite() async {
    var code = EconomyMirror.instance.code;
    var url = '';
    try {
      final r = peek('linkHub') ?? await _get('linkHub');
      if ('${r['code'] ?? ''}'.isNotEmpty) code = '${r['code']}';
      url = '${r['url'] ?? ''}';
    } catch (_) {}
    if (url.isEmpty && code.isNotEmpty) url = 'https://nowssb.com/w/app?r=$code';
    return (url: url, code: code);
  }
}

/// Opens the phone's share sheet with the user's own link and code.
Future<void> shareEarnInvite(BuildContext context) async {
  RewardHaptics.tick();
  if (EconomyMirror.instance.uid == null) {
    await NwsbSignInPage.open(context);
    return;
  }
  final i = await EarnData.invite();
  if (i.url.isEmpty) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Your link is being made. Try again in a moment.')));
    }
    return;
  }
  final text = 'I learn one Sanskrit word a day on NowssB. Join with my link and your first words cost less: ${i.url}'
      '${i.code.isEmpty ? '' : ' (my code: ${i.code})'}';
  try {
    if (debugShareHook != null) {
      debugShareHook!(text);
    } else {
      await SharePlus.instance.share(ShareParams(text: text, subject: 'Join me on NowssB'));
    }
  } catch (_) {
    await Clipboard.setData(ClipboardData(text: text));
    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Link copied. Paste it to a friend.')));
  }
}

/// Tests read what would be shared here instead of opening the sheet.
@visibleForTesting
void Function(String text)? debugShareHook;

/// Copies the user's code and says so.
Future<void> copyEarnCode(BuildContext context) async {
  RewardHaptics.tick();
  final i = await EarnData.invite();
  if (!context.mounted) return;
  if (i.code.isEmpty) {
    await NwsbSignInPage.open(context);
    return;
  }
  await Clipboard.setData(ClipboardData(text: i.code));
  if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Code ${i.code} copied.')));
}

// ─── payout sheet ───────────────────────────────────────────────────────────

/// The Payout button's sheet: how much you can withdraw, how far from the
/// minimum, and the one next step (sign in, add details, or withdraw).
/// Closes on a tap outside, a swipe down or back.
Future<void> showEarnPayoutSheet(BuildContext context) {
  RewardHaptics.tick();
  return showModalBottomSheet<void>(
    context: context,
    isDismissible: true,
    enableDrag: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0xA6000000),
    builder: (ctx) => const _PayoutSheet(),
  );
}

class _PayoutSheet extends StatelessWidget {
  const _PayoutSheet();

  @override
  Widget build(BuildContext context) {
    final fx = FxBook.instance;
    // Clean white sheet to match the white Earn page (Ribon, Dec 18).
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.86, maxWidth: 560),
          child: Container(
            key: const ValueKey('earn-payout-sheet'),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: _pLine),
            ),
            clipBehavior: Clip.antiAlias,
            child: Material(
              color: Colors.white,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
                  Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: const Color(0xFFD0D0D3), borderRadius: BorderRadius.circular(2)))),
                  const SizedBox(height: 16),
                  const Text('Withdraw your cash', style: TextStyle(color: _pInk, fontSize: 22, fontWeight: FontWeight.w800, height: 1.15, letterSpacing: -0.3)),
                  const SizedBox(height: 16),
                  if (EconomyMirror.instance.uid == null) ...[
                    const Text('Sign in to see your cash and withdraw it.', style: TextStyle(color: _pSoft, height: 1.4)),
                    const SizedBox(height: 16),
                    _PayoutButton(key: const ValueKey('earn-payout-signin'), label: 'Sign in', filled: true, onTap: () => NwsbSignInPage.open(context)),
                  ] else
                    ServerView(
                      action: 'earnSummary',
                      placeholder: const {},
                      builder: (context, r, reload) {
                        final bal = sMap(r['balances']);
                        final acct = sMap(r['payoutAccount']);
                        final ready = acct['ready'] == true || acct['kyc'] == true;
                        final available = sNum(bal['availableINR']);
                        final pending = sNum(bal['pendingINR']);
                        final min = sNum(bal['minPayoutINR']);
                        final enough = available > 0 && available >= min;
                        final closed = r['enabled'] == false || r['countryOk'] == false;
                        final String note;
                        if (closed) {
                          note = 'Payouts are not open in your country yet. Your cash stays safe here.';
                        } else if (!enough) {
                          note = min > 0
                              ? 'You can withdraw when you reach ${fx.formatPrice(min)}. You have ${fx.formatPrice(available)} now.'
                              : 'You have nothing to withdraw yet. Share your link to start earning.';
                        } else if (!ready) {
                          note = 'Add where we should send your money, then withdraw.';
                        } else {
                          note = 'A person checks every request, then the money is sent.';
                        }
                        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
                          const Text('You can withdraw', style: TextStyle(color: _pSoft, fontSize: 13)),
                          const SizedBox(height: 4),
                          Text(fx.formatPrice(available),
                              key: const ValueKey('earn-payout-available'),
                              style: const TextStyle(color: _pInk, fontSize: 38, fontWeight: FontWeight.w800, height: 1.05, letterSpacing: -0.8)),
                          if (min > 0) ...[
                            const SizedBox(height: 12),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                key: const ValueKey('earn-payout-bar'),
                                value: (available / min).clamp(0.0, 1.0).toDouble(),
                                minHeight: 8,
                                backgroundColor: const Color(0xFFE3E3E5),
                                valueColor: const AlwaysStoppedAnimation<Color>(_pInk),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text('Minimum ${fx.formatPrice(min)}', style: const TextStyle(color: _pSoft, fontSize: 12)),
                          ],
                          if (pending > 0) ...[
                            const SizedBox(height: 6),
                            Text('${fx.formatPrice(pending)} more is on its way (sales wait 30 days in case of a refund).',
                                style: const TextStyle(color: _pSoft, fontSize: 12, height: 1.35)),
                          ],
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                            decoration: BoxDecoration(color: const Color(0xFFF6F6F7), borderRadius: BorderRadius.circular(14), border: Border.all(color: _pLine)),
                            child: Text(note, key: const ValueKey('earn-payout-note'), style: const TextStyle(color: _pInk, fontSize: 14, height: 1.4, fontWeight: FontWeight.w600)),
                          ),
                          const SizedBox(height: 16),
                          if (!closed && enough && ready)
                            _PayoutRequestButton(
                              key: const ValueKey('earn-payout-request'),
                              label: 'Withdraw ${fx.formatPrice(available)}',
                              onDone: () {
                                reload();
                                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Request sent. We will tell you when the money is on its way.')));
                              },
                            )
                          else if (!closed && enough)
                            _PayoutButton(
                              key: const ValueKey('earn-payout-details'),
                              label: 'Add payout details',
                              filled: true,
                              onTap: () => PayoutDetailsPage.open(context).then((_) => reload()),
                            )
                          else
                            _PayoutButton(
                              key: const ValueKey('earn-payout-invite'),
                              label: 'Share my link',
                              filled: true,
                              onTap: () => shareEarnInvite(context),
                            ),
                          if (!closed && !(enough && !ready)) ...[
                            const SizedBox(height: 10),
                            _PayoutButton(
                              key: const ValueKey('earn-payout-details-link'),
                              label: ready ? 'Change payout details' : 'Add payout details now',
                              filled: false,
                              onTap: () => PayoutDetailsPage.open(context).then((_) => reload()),
                            ),
                          ],
                        ]);
                      },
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

const _pInk = Color(0xFF111111);
const _pSoft = Color(0xFF5F6368);
const _pLine = Color(0xFFE6E6E6);

/// Black (filled) or white with black outline (plain) pill button.
class _PayoutButton extends StatelessWidget {
  const _PayoutButton({super.key, required this.label, required this.filled, required this.onTap, this.busy = false});
  final String label;
  final bool filled;
  final VoidCallback? onTap;
  final bool busy;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        child: Material(
          color: filled ? _pInk : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
            side: filled ? BorderSide.none : const BorderSide(color: _pInk, width: 1.2),
          ),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onTap == null
                ? null
                : () {
                    RewardHaptics.tick();
                    onTap!();
                  },
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 50),
              child: Center(
                child: busy
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        child: Text(label,
                            textAlign: TextAlign.center,
                            style: TextStyle(color: filled ? Colors.white : _pInk, fontSize: 15, fontWeight: FontWeight.w800)),
                      ),
              ),
            ),
          ),
        ),
      );
}

/// Sends the payout request (same call as before), in the black button look.
class _PayoutRequestButton extends StatefulWidget {
  const _PayoutRequestButton({super.key, required this.label, required this.onDone});
  final String label;
  final VoidCallback onDone;

  @override
  State<_PayoutRequestButton> createState() => _PayoutRequestButtonState();
}

class _PayoutRequestButtonState extends State<_PayoutRequestButton> {
  var _busy = false;

  Future<void> _go() async {
    setState(() => _busy = true);
    RewardHaptics.tick();
    final r = await runReward(context, () => EconomyApi.call('requestPayout', const {}), title: null);
    if (r != null) {
      widget.onDone();
      if (r['already'] == true && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Already on your account.')));
      }
      await EconomyMirror.instance.refresh();
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => _PayoutButton(label: widget.label, filled: true, busy: _busy, onTap: _busy ? null : _go);
}

// ─── intro cards ────────────────────────────────────────────────────────────

/// One intro card: a picture and one plain sentence.
typedef EarnIntroCard = (String art, String line);

/// The intro cards for each page, shown once per person on first open.
const kEarnIntros = <String, List<EarnIntroCard>>{
  'earn': [
    ('assets/store/nowssb-store-mark.png', 'Share your own NowssB link with friends.'),
    ('assets/store/nowssb-store-mark.png', 'When a friend buys words with it, you see the sale here.'),
    ('assets/store/nowssb-store-mark.png', 'You get a share of every sale in cash.'),
    ('assets/store/nowssb-store-mark.png', 'When you have enough, withdraw it to your bank, PayPal or Wise.'),
  ],
  'coins': [
    ('assets/store/nowssb-store-mark.png', 'Coins are free points you collect every day.'),
    ('assets/store/nowssb-store-mark.png', 'Use them to pay less for words in the Store.'),
    ('assets/store/nowssb-store-mark.png', 'Coins are not cash, and they cannot be withdrawn.'),
  ],
  'invite': [
    ('assets/store/nowssb-store-mark.png', 'This is your own link and code.'),
    ('assets/store/nowssb-store-mark.png', 'Send it to friends. When they join with it, they are linked to you.'),
    ('assets/store/nowssb-store-mark.png', 'When they buy words, you earn a share.'),
  ],
  'sales': [
    ('assets/store/nowssb-store-mark.png', 'Every word your friends buy with your link shows here.'),
    ('assets/store/nowssb-store-mark.png', 'Each sale waits 30 days in case of a refund, then the cash is yours.'),
  ],
  'payouts': [
    ('assets/store/nowssb-store-mark.png', 'Add where we should send your money: bank, PayPal or Wise.'),
    ('assets/store/nowssb-store-mark.png', 'When you reach the minimum, tap Withdraw. A person checks it, then it is sent.'),
  ],
  'targets': [
    ('assets/store/nowssb-store-mark.png', 'Reach a sales goal to unlock a bonus.'),
    ('assets/store/nowssb-store-mark.png', 'Bonuses give extra cash and coins, on top of your sales.'),
    ('assets/store/nowssb-store-mark.png', 'Bonus cash waits 30 days, just like sales.'),
  ],
  'overview': [
    ('assets/store/nowssb-store-mark.png', 'The more words your friends buy, the higher your level.'),
    ('assets/store/nowssb-store-mark.png', 'A higher level gives you a bigger share of each sale.'),
  ],
  'team': [
    ('assets/store/nowssb-store-mark.png', 'At higher levels you can add people who already sell to your team.'),
    ('assets/store/nowssb-store-mark.png', 'You earn a small extra share of their sales.'),
  ],
  'rules': [
    ('assets/store/nowssb-store-mark.png', 'Only real sales to other people count.'),
    ('assets/store/nowssb-store-mark.png', 'Your own purchases and fake accounts never count.'),
  ],
  'start': [
    ('assets/store/nowssb-store-mark.png', 'Five easy steps. Each one has a button that takes you there.'),
  ],
};

abstract final class EarnIntro {
  /// Tests skip the intro unless they turn it on here.
  @visibleForTesting
  static bool? debugShow;

  static bool get _inTest => !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');

  static String _key(String id) => 'earn_intro_seen_${id}_${EconomyMirror.instance.uid ?? 'guest'}';

  /// Shows [id]'s intro once per person (stored on the phone).
  static Future<void> once(BuildContext context, String id) async {
    if (!(debugShow ?? !_inTest)) return;
    final cards = kEarnIntros[id];
    if (cards == null || cards.isEmpty) return;
    final p = await SharedPreferences.getInstance();
    if (p.getBool(_key(id)) == true || !context.mounted) return;
    await p.setBool(_key(id), true);
    if (context.mounted) await show(context, id);
  }

  /// Shows [id]'s intro now (the How it works button).
  static Future<void> show(BuildContext context, String id, {VoidCallback? onGuide}) {
    final cards = kEarnIntros[id] ?? kEarnIntros['earn']!;
    return showModalBottomSheet<void>(
      context: context,
      isDismissible: true,
      enableDrag: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0xA6000000),
      builder: (ctx) => _IntroSheet(cards: cards, onGuide: onGuide == null ? null : () {
        Navigator.of(ctx).pop();
        onGuide();
      }),
    );
  }
}

class _IntroSheet extends StatefulWidget {
  const _IntroSheet({required this.cards, this.onGuide});
  final List<EarnIntroCard> cards;
  final VoidCallback? onGuide;
  @override
  State<_IntroSheet> createState() => _IntroSheetState();
}

class _IntroSheetState extends State<_IntroSheet> {
  final _pages = PageController();
  var _i = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _next() {
    RewardHaptics.tick();
    if (_i >= widget.cards.length - 1) {
      Navigator.of(context).maybePop();
    } else {
      _pages.nextPage(duration: const Duration(milliseconds: 280), curve: Curves.easeOutCubic);
    }
  }

  @override
  Widget build(BuildContext context) {
    final last = _i >= widget.cards.length - 1;
    final h = MediaQuery.sizeOf(context).height;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: EarnGlass(
            key: const ValueKey('earn-intro-sheet'),
            tone: EarnTone.hero,
            radius: 28,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: const Color(0x66FFFFFF), borderRadius: BorderRadius.circular(2)))),
                const SizedBox(height: 14),
                SizedBox(
                  height: (h * 0.46).clamp(260.0, 420.0),
                  child: PageView(
                    key: const ValueKey('earn-intro-pages'),
                    controller: _pages,
                    onPageChanged: (i) => setState(() => _i = i),
                    children: [
                      for (final (art, line) in widget.cards)
                        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(20), child: earnArt(art))),
                          const SizedBox(height: 14),
                          Text(line, textAlign: TextAlign.center, maxLines: 4, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700, height: 1.35)),
                        ]),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                // Progress as short bars (no dots).
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  for (var j = 0; j < widget.cards.length; j++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: j == _i ? 22 : 10,
                      height: 4,
                      decoration: BoxDecoration(color: j == _i ? Colors.white : const Color(0x40FFFFFF), borderRadius: BorderRadius.circular(2)),
                    ),
                ]),
                const SizedBox(height: 14),
                Row(children: [
                  if (widget.onGuide != null) ...[
                    Expanded(child: EarnActionButton(key: const ValueKey('earn-intro-guide'), label: 'Full guide', icon: Icons.list_alt_rounded, onTap: widget.onGuide!, primary: false)),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: EarnActionButton(
                      key: const ValueKey('earn-intro-next'),
                      label: last ? 'Got it' : 'Next',
                      icon: last ? Icons.check_rounded : Icons.arrow_forward_rounded,
                      onTap: _next,
                    ),
                  ),
                ]),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

// ─── the Start page ─────────────────────────────────────────────────────────

/// "How to use Earn": the five steps, each with a button to the real place,
/// then plain questions and answers.
List<Widget> earnStartTab(BuildContext context, Map<String, dynamic> s) => [
      const LSection('steps', 'How to use Earn', _Steps()),
      const LSection('faq', 'Questions', _Faq()),
    ];

const _stepArt = [
  'assets/store/nowssb-store-mark.png',
  'assets/store/nowssb-store-mark.png',
  'assets/store/nowssb-store-mark.png',
  'assets/store/nowssb-store-mark.png',
  'assets/store/nowssb-store-mark.png',
];

class _Steps extends StatelessWidget {
  const _Steps();

  @override
  Widget build(BuildContext context) {
    final code = EconomyMirror.instance.code;
    final buttons = <(String, IconData, VoidCallback)>[
      ('Copy my code', Icons.copy_rounded, () => copyEarnCode(context)),
      ('Share now', Icons.ios_share_rounded, () => shareEarnInvite(context)),
      ('Open Sales', Icons.trending_up_rounded, () => ProgramTabsScope.goTo(context, 'sales')),
      ('See my level', Icons.workspace_premium_outlined, () => ProgramTabsScope.goTo(context, 'overview')),
      ('Payout', Icons.south_rounded, () => showEarnPayoutSheet(context)),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (var i = 0; i < kEarnHowSteps.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: EarnPane(
            dark: true,
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                ClipRRect(borderRadius: BorderRadius.circular(14), child: SizedBox(width: 76, height: 76, child: earnArt(_stepArt[i]))),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('STEP ${i + 1}', style: kEarnEyebrow.copyWith(fontSize: 10)),
                    const SizedBox(height: 2),
                    Text(kEarnHowSteps[i].$2, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800, height: 1.2)),
                    const SizedBox(height: 4),
                    Text(
                      i == 0 && code.isNotEmpty ? 'Your code is $code. Anyone who joins or buys with it is linked to you.' : kEarnHowSteps[i].$3,
                      style: const TextStyle(color: kEarnSoft, fontSize: 13, height: 1.4),
                    ),
                  ]),
                ),
              ]),
              const SizedBox(height: 10),
              TextButton.icon(
                key: ValueKey('earn-step-${i + 1}'),
                onPressed: buttons[i].$3,
                style: earnButtonStyle(filled: i == 1),
                icon: Icon(buttons[i].$2, size: 18),
                label: Text(buttons[i].$1, style: const TextStyle(fontWeight: FontWeight.w800)),
              ),
            ]),
          ),
        ),
    ]);
  }
}

const kEarnFaq = <(String, String)>[
  ('Does it cost anything to join?', 'No. Earn is free. To be paid cash for sales you need your own paid plan. Without one, your sales still count toward your level.'),
  ('When do I get the money?', 'Each sale waits 30 days in case of a refund. After that the cash is yours and you can withdraw it.'),
  ('How much do I need to withdraw?', 'There is a small minimum. The Payout button shows it and how close you are.'),
  ('What are coins?', 'Coins are free points. They lower the price of words in the Store. They are not cash and cannot be withdrawn.'),
  ('Do my own purchases count?', 'No. Buying with your own link, or with other accounts you control, never counts.'),
  ('Will I surely earn money?', 'No. You only earn from real, checked sales to other people. Most people earn little or nothing. A refunded sale is taken back.'),
];

class _Faq extends StatelessWidget {
  const _Faq();
  @override
  Widget build(BuildContext context) => PCard(children: [
        const PHeading('Questions', 'Good to know', slot: 'earn_start.faq', mark: NwsbMarks.book),
        for (final (q, a) in kEarnFaq) _FaqItem(q, a),
        const SizedBox(height: 8),
        TextButton(
          key: const ValueKey('earn-faq-rules'),
          onPressed: () => ProgramTabsScope.goTo(context, 'rules'),
          style: earnButtonStyle(filled: false),
          child: const Text('Read all the rules', style: TextStyle(fontWeight: FontWeight.w800)),
        ),
      ]);
}

class _FaqItem extends StatefulWidget {
  const _FaqItem(this.q, this.a);
  final String q;
  final String a;
  @override
  State<_FaqItem> createState() => _FaqItemState();
}

class _FaqItemState extends State<_FaqItem> {
  var _open = false;
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        expanded: _open,
        child: InkWell(
          onTap: () {
            RewardHaptics.tick();
            setState(() => _open = !_open);
          },
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(widget.q, style: const TextStyle(color: Colors.white, fontSize: 14.5, fontWeight: FontWeight.w700, height: 1.3))),
                Icon(_open ? Icons.expand_less_rounded : Icons.expand_more_rounded, color: kEarnSoft),
              ]),
              if (_open) ...[
                const SizedBox(height: 6),
                Text(widget.a, style: const TextStyle(color: kEarnSoft, fontSize: 13.5, height: 1.45)),
              ],
            ]),
          ),
        ),
      );
}
