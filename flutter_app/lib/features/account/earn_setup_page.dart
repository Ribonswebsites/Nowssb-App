/// Set up NowssB Earn — the step after Set up your profile. Only what Earn
/// really needs to work:
///
///  * where to send the money (the server's `savePayoutAccount`): a UPI ID
///    in India, a PayPal or Wise email elsewhere, and the name on that
///    account (the server needs it before any payout);
///  * in India, the PAN (the server needs it before a payout);
///  * a friend's code, when no friend's link is on the account yet (the
///    server's `attachReferral`, once per account).
///
/// The first page is the payout; the second only shows when there is a PAN
/// to add or no friend's code yet. Everything is saved on the account, so
/// Earn → Payouts shows it right away.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../economy/economy_api.dart';
import '../economy/money.dart';
import 'payout_methods.dart';
import 'profile_details.dart';
import 'referral_capture.dart';
import 'setup_kit.dart';

const kEarnSetupArt = 'assets/banners/promo/setup-earn-stones.webp';

/// What still has to be asked, worked out from the account.
class EarnSetupNeeds {
  const EarnSetupNeeds({required this.country, required this.methods, required this.payout, required this.friendCode, this.legalName = ''});

  /// Country the payout goes to (ISO).
  final String country;

  /// Ways to be paid the server takes for [country].
  final List<PayoutMethod> methods;

  /// No finished payout account yet.
  final bool payout;

  /// No friend's link on the account yet.
  final bool friendCode;

  /// Name already saved on the payout account.
  final String legalName;

  bool get any => payout || friendCode;

  /// Tests and builds without Firebase: skip the step entirely.
  static bool enabled = true;

  /// Reads the account. Null when Earn is off, offline, or nothing is missing.
  static Future<EarnSetupNeeds?> load(String uid, {String country = ''}) async {
    if (!enabled) return null;
    try {
      if (await EarnSetupStore.snoozed(uid)) return null;
      final s = await EconomyApi.call('earnSummary').timeout(const Duration(seconds: 8));
      if (s['enabled'] != true) return null;
      final acct = s['payoutAccount'] is Map ? Map<String, dynamic>.from(s['payoutAccount'] as Map) : const <String, dynamic>{};
      final saved = '${acct['country'] ?? ''}'.toUpperCase();
      var c = country.isNotEmpty ? country.toUpperCase() : saved;
      if (c.isEmpty) c = (FxBook.instance.region ?? 'IN').toUpperCase();
      final server = acct['methods'] is List ? (acct['methods'] as List).map((e) => '$e').toList() : null;
      final methods = availableMethods(c, server);
      final linked = (await ReferralCapture.instance.attachedCode(uid)).isNotEmpty ||
          EconomyMirror.instance.referredBy.isNotEmpty ||
          ReferralCapture.instance.pending != null; // a link code goes on by itself
      final needs = EarnSetupNeeds(
        country: c,
        methods: methods,
        payout: acct['kyc'] != true && methods.isNotEmpty,
        friendCode: !linked,
        legalName: '${acct['legalName'] ?? ''}',
      );
      return needs.any ? needs : null;
    } catch (_) {
      return null; // never block the app on this
    }
  }
}

/// "Skip for now" on the Earn step, per account (three days).
abstract final class EarnSetupStore {
  static String _key(String uid) => 'nwsb_earn_setup_snooze_$uid';

  static Future<bool> snoozed(String uid) async {
    try {
      final p = await SharedPreferences.getInstance();
      return DateTime.now().millisecondsSinceEpoch < (p.getInt(_key(uid)) ?? 0);
    } catch (_) {
      return false;
    }
  }

  static Future<void> snooze(String uid) async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setInt(_key(uid), DateTime.now().add(const Duration(days: 3)).millisecondsSinceEpoch);
    } catch (_) {}
  }
}

/// The one or two Earn pages, in order. [onFinish] lets the app through.
class EarnSetupFlow extends StatefulWidget {
  const EarnSetupFlow({super.key, required this.uid, required this.needs, required this.onFinish, this.name = ''});
  final String uid;
  final EarnSetupNeeds needs;

  /// The profile name, to fill in the name on the account.
  final String name;
  final VoidCallback onFinish;

  @override
  State<EarnSetupFlow> createState() => _EarnSetupFlowState();
}

class _EarnSetupFlowState extends State<EarnSetupFlow> {
  late int _page = widget.needs.payout ? 0 : 1;

  /// What page one saved, so page two can add the PAN to it.
  Map<String, dynamic>? _payout;

  bool get _india => widget.needs.country == 'IN';

  bool get _secondNeeded => (_india && _payout != null) || widget.needs.friendCode;

  Future<void> _skip() async {
    await EarnSetupStore.snooze(widget.uid);
    widget.onFinish();
  }

  @override
  Widget build(BuildContext context) {
    if (_page == 0) {
      return EarnPayoutPage(
        key: const Key('earn-setup-payout'),
        uid: widget.uid,
        needs: widget.needs,
        name: widget.needs.legalName.isNotEmpty ? widget.needs.legalName : widget.name,
        onSaved: (p) {
          _payout = p;
          if (_secondNeeded) {
            setState(() => _page = 1);
          } else {
            widget.onFinish();
          }
        },
        onSkip: _skip,
      );
    }
    return EarnMorePage(
      key: const Key('earn-setup-more'),
      uid: widget.uid,
      askPan: _india && _payout != null,
      askCode: widget.needs.friendCode,
      payout: _payout,
      onDone: widget.onFinish,
      onSkip: _skip,
    );
  }
}

/// Page one: where to send the money.
class EarnPayoutPage extends StatefulWidget {
  const EarnPayoutPage({super.key, required this.uid, required this.needs, required this.onSaved, this.onSkip, this.name = ''});
  final String uid;
  final EarnSetupNeeds needs;
  final String name;
  final ValueChanged<Map<String, dynamic>> onSaved;
  final VoidCallback? onSkip;

  @override
  State<EarnPayoutPage> createState() => _EarnPayoutPageState();
}

class _EarnPayoutPageState extends State<EarnPayoutPage> {
  late final _account = TextEditingController();
  late final _holder = TextEditingController(text: widget.name);
  late PayoutMethod? _method = widget.needs.methods.isEmpty ? null : widget.needs.methods.first;
  bool _tried = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _account.dispose();
    _holder.dispose();
    super.dispose();
  }

  bool get _upi => _method == PayoutMethod.upi;

  String? get _accountErr => !_tried ? null : (_upi ? checkUpi(_account.text) : checkEmail(_account.text));
  String? get _holderErr => !_tried ? null : checkHolder(_holder.text);

  String get _accountLabel => switch (_method) {
        PayoutMethod.upi => 'UPI ID',
        PayoutMethod.paypal => 'PayPal email',
        PayoutMethod.wise => 'Wise email',
        _ => 'Account',
      };

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _tried = true;
      _error = null;
    });
    if (_method == null || _accountErr != null || _holderErr != null) return;
    final p = <String, dynamic>{'country': widget.needs.country, 'method': _method!.id, 'legalName': _holder.text.trim().replaceAll(RegExp(r'\s+'), ' ')};
    if (_upi) {
      p['upi'] = _account.text.trim();
    } else {
      p['email'] = _account.text.trim().toLowerCase();
    }
    setState(() => _busy = true);
    try {
      await EconomyApi.call('savePayoutAccount', p);
      if (!mounted) return;
      widget.onSaved(p);
    } on EconomyException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not save right now. Check your connection and try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final methods = widget.needs.methods;
    return SetupScaffold(
      titleKey: const Key('earn-setup-title'),
      actionKey: const Key('earn-payout-continue'),
      skipKey: const Key('earn-payout-skip'),
      hero: const SetupHero(asset: kEarnSetupArt),
      title: 'Set up NowssB Earn',
      sentence: 'When friends buy words with your link, you earn money. Tell us where to send it.',
      note: 'Only used to pay you. Never shown to anyone.',
      error: _error,
      actionLabel: 'Continue',
      busy: _busy,
      onAction: _save,
      onSkip: widget.onSkip,
      children: [
        if (methods.length > 1)
          SetupChoices<PayoutMethod>(
            options: [for (final m in methods) (m, m.label)],
            selected: _method,
            onPicked: (m) => setState(() {
              _method = m;
              _account.clear();
            }),
          ),
        SetupField(
          key: const Key('earn-account'),
          label: _accountLabel,
          error: _accountErr,
          help: _upi ? 'The ID from your bank or UPI app.' : 'The email you use to sign in to ${_method?.label ?? 'it'}.',
          child: TextField(
            controller: _account,
            style: setupInputStyle,
            cursorColor: Colors.white,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autocorrect: false,
            enableSuggestions: false,
            autofillHints: _upi ? null : const [AutofillHints.email],
            inputFormatters: [FilteringTextInputFormatter.deny(RegExp(r'\s')), LengthLimitingTextInputFormatter(120)],
            scrollPadding: const EdgeInsets.only(bottom: 160),
            onChanged: (_) => setState(() {}),
            decoration: setupInputDecoration(_upi ? 'name@okhdfcbank' : 'you@email.com'),
          ),
        ),
        SetupField(
          key: const Key('earn-holder'),
          label: 'Name on the account',
          error: _holderErr,
          help: _upi ? 'As on your bank account and PAN card.' : 'As on your ${_method?.label ?? ''} account.',
          child: TextField(
            controller: _holder,
            style: setupInputStyle,
            cursorColor: Colors.white,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            autocorrect: false,
            autofillHints: const [AutofillHints.name],
            scrollPadding: const EdgeInsets.only(bottom: 160),
            onSubmitted: (_) => _save(),
            onChanged: (_) => setState(() {}),
            decoration: setupInputDecoration('Your full name'),
          ),
        ),
      ],
    );
  }
}

/// Page two: the PAN (India, needed before a payout) and a friend's code.
class EarnMorePage extends StatefulWidget {
  const EarnMorePage({super.key, required this.uid, required this.askPan, required this.askCode, required this.onDone, this.payout, this.onSkip});
  final String uid;
  final bool askPan;
  final bool askCode;

  /// What page one saved; the PAN is added to it.
  final Map<String, dynamic>? payout;
  final VoidCallback onDone;
  final VoidCallback? onSkip;

  @override
  State<EarnMorePage> createState() => _EarnMorePageState();
}

class _EarnMorePageState extends State<EarnMorePage> {
  final _pan = TextEditingController();
  late final _code = TextEditingController(text: ReferralCapture.instance.pending?.code ?? '');
  bool _tried = false;
  bool _busy = false;
  String? _codeError;
  String? _error;

  @override
  void dispose() {
    _pan.dispose();
    _code.dispose();
    super.dispose();
  }

  String? get _panErr => !_tried || !widget.askPan ? null : checkPan(_pan.text);

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _tried = true;
      _error = null;
      _codeError = widget.askCode ? validateReferralInput(_code.text) : null;
    });
    if (_panErr != null || _codeError != null) return;
    setState(() => _busy = true);
    try {
      if (widget.askPan && widget.payout != null) {
        await EconomyApi.call('savePayoutAccount', {...widget.payout!, 'pan': _pan.text.trim().toUpperCase()});
      }
      final code = _code.text.trim();
      if (widget.askCode && code.isNotEmpty) {
        final p = ReferralCapture.instance.pending;
        final source = p != null && p.code == code.toUpperCase() ? p.source : 'typed';
        final out = await ReferralCapture.instance.attach(widget.uid, code, source: source);
        if (!out.attached) {
          if (mounted) setState(() => _codeError = out.message);
          return;
        }
      }
      if (mounted) widget.onDone();
    } on EconomyException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not save right now. Check your connection and try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final onlyCode = !widget.askPan;
    return SetupScaffold(
      titleKey: const Key('earn-more-title'),
      actionKey: const Key('earn-more-continue'),
      skipKey: const Key('earn-more-skip'),
      hero: const SetupHero(asset: kEarnSetupArt),
      title: onlyCode ? 'Invited by a friend?' : 'Almost done',
      sentence: onlyCode
          ? 'Add their code to get your welcome gift. You can only add one, once.'
          : 'In India we need your PAN before we can send you money.',
      note: widget.askPan ? 'Your PAN is only used for payouts. Never shown to anyone.' : null,
      error: _error,
      actionLabel: onlyCode ? 'Done' : 'Finish',
      busy: _busy,
      onAction: _save,
      onSkip: widget.onSkip,
      children: [
        if (widget.askPan)
          SetupField(
            key: const Key('earn-pan'),
            label: 'PAN',
            error: _panErr,
            help: '10 letters and numbers, as on your PAN card.',
            child: TextField(
              controller: _pan,
              style: setupInputStyle.copyWith(letterSpacing: 1.4),
              cursorColor: Colors.white,
              textCapitalization: TextCapitalization.characters,
              textInputAction: widget.askCode ? TextInputAction.next : TextInputAction.done,
              autocorrect: false,
              enableSuggestions: false,
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9]')), LengthLimitingTextInputFormatter(10)],
              scrollPadding: const EdgeInsets.only(bottom: 160),
              onChanged: (_) => setState(() {}),
              decoration: setupInputDecoration('ABCDE1234F'),
            ),
          ),
        if (widget.askCode)
          SetupField(
            key: const Key('earn-friend-code'),
            label: 'Friend’s code',
            optional: true,
            error: _codeError,
            help: onlyCode ? null : 'Invited by a friend? Add their code. You can only add one, once.',
            child: TextField(
              controller: _code,
              style: setupInputStyle.copyWith(letterSpacing: 1.4),
              cursorColor: Colors.white,
              textCapitalization: TextCapitalization.characters,
              textInputAction: TextInputAction.done,
              autocorrect: false,
              enableSuggestions: false,
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9]')), LengthLimitingTextInputFormatter(20)],
              scrollPadding: const EdgeInsets.only(bottom: 160),
              onSubmitted: (_) => _save(),
              onChanged: (_) => setState(() => _codeError = null),
              decoration: setupInputDecoration('Their code'),
            ),
          ),
      ],
    );
  }
}
