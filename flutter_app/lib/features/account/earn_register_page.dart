/// Set up NowssB Earn — the Earn account registration (Ribon, Dec 28).
///
/// It no longer comes after login. It opens the first time someone opens
/// NowssB Earn, and only when they have not signed up for NowssB Earn yet
/// (no payout account saved on the server, no finished registration on this
/// phone). It asks only what is still missing, in up to three steps:
///
///  1. Full name + phone number, only if either is missing (a saved name
///     shows as a checked row).
///  2. Where to send the money (savePayoutAccount): country, payout method
///     (UPI ID or bank + IFSC in India; PayPal / Wise email or bank
///     elsewhere) and the legal name on that account.
///  3. India PAN (India, when missing) and an optional friend's code
///     (attachReferral, only when no friend's code is on the account).
///
/// Skipping leaves a "Register" card BELOW the NowssB Earn content (never
/// above the Earn / Score / Records header). Someone already signed up for
/// NowssB Earn never sees the registration or the card.
///
/// Styled like the first-install setup page (screens/first_setup.dart):
/// clean white, a soft grey "x Skip" pill top left, a soft grey card with a
/// round ink icon and white inputs, a large bold left-aligned heading with a
/// short line under it, and round back / next buttons at the bottom. No
/// orbs, no avatar.
library;

import 'dart:ui' as ui;
import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nowssb/widgets/nowssb_icon.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/app_haptics.dart';
import '../../data/firebase.dart';
import '../economy/economy_api.dart';
import '../economy/money.dart';
import 'account_kit.dart';
import 'countries.dart';
import 'earn_country_page.dart';
import 'payout_methods.dart';
import 'profile_details.dart';
import 'referral_capture.dart';

const _ink = Color(0xFF161C27);
const _pill = Color(0xFFEBE8E5);
const _ring = Color(0xFFD9D6D2);
const _card = Color(0xFFF5F3F1);
const _muted = Color(0xFF5B5F68);

TextStyle _dm(double size, FontWeight w, {Color color = _ink, double? height, double? spacing}) =>
    GoogleFonts.dmSans(fontSize: size, fontWeight: w, color: color, height: height, letterSpacing: spacing);

/// Profile's saved name key (screens/profile.dart, first-install setup).
const _kProfileName = 'nowssb_name';

/// The signed-in account, or null when signed out / no Firebase.
String? earnSignedInUid() {
  try {
    if (!NwsbFirebase.ready) return null;
    return FirebaseAuth.instance.currentUser?.uid;
  } catch (_) {
    return null;
  }
}

String _s(Object? v) => v == null ? '' : '$v'.trim();

/// True when the server's payoutAccount already holds a saved payout
/// account: KYC done, or a UPI id / masked account / method on it.
bool earnPayoutAccountSaved(Map<String, dynamic> acct) {
  if (acct['kyc'] == true) return true;
  for (final k in const ['upi', 'masked', 'email', 'iban', 'accountMasked', 'accountNumber', 'method', 'rail']) {
    if (_s(acct[k]).isNotEmpty) return true;
  }
  return false;
}

/// What the Earn registration still has to ask this account.
class EarnRegisterNeeds {
  const EarnRegisterNeeds({
    required this.uid,
    required this.details,
    required this.localName,
    this.signedUp = false,
    this.payoutKnown = true,
    this.country = 'IN',
    this.serverMethods,
    this.legalName = '',
    this.panSaved = false,
    this.friendLinked = false,
  });

  final String uid;
  final ProfileDetails details;

  /// The name typed on the first-install setup / Profile, if any.
  final String localName;

  /// Already signed up for NowssB Earn (payout account saved, or the
  /// registration was finished on this phone).
  final bool signedUp;

  /// False when the server could not be read: never guess, never nag.
  final bool payoutKnown;

  /// Country the payout goes to (ISO).
  final String country;
  final List<String>? serverMethods;

  /// Name already saved on the payout account.
  final String legalName;
  final bool panSaved;
  final bool friendLinked;

  String get knownName {
    if (details.name.trim().length >= 2) return details.name.trim();
    if (localName.trim().length >= 2) return localName.trim();
    return '';
  }

  bool get askName => knownName.isEmpty;
  bool get askPhone => details.phoneNational.trim().isEmpty;
  bool get askIdentity => askName || askPhone;

  /// Not signed up for NowssB Earn yet.
  bool get any => payoutKnown && !signedUp;

  EarnRegisterNeeds copyWith({ProfileDetails? details, bool? signedUp}) => EarnRegisterNeeds(
        uid: uid,
        details: details ?? this.details,
        localName: localName,
        signedUp: signedUp ?? this.signedUp,
        payoutKnown: payoutKnown,
        country: country,
        serverMethods: serverMethods,
        legalName: legalName,
        panSaved: panSaved,
        friendLinked: friendLinked,
      );
}

/// Tells the Earn page whether to show registration or the Register card.
class EarnRegisterState extends ChangeNotifier {
  EarnRegisterState._();
  static final instance = EarnRegisterState._();

  /// Tests: the signed-in uid (defaults to [earnSignedInUid]).
  static String? Function()? debugUid;

  EarnRegisterNeeds? needs;
  bool openedBefore = false;
  bool loaded = false;
  String? _uid;

  /// Set by the gate on screen, so the Register card can open the flow.
  Future<void> Function()? openFlow;

  String? get uid => debugUid != null ? debugUid!() : earnSignedInUid();

  static String _openedKey(String uid) => 'nwsb_earn_register_opened_$uid';
  static String _doneKey(String uid) => 'nwsb_earn_registered_$uid';
  static String _savedKey(String uid) => 'nwsb_earn_payout_saved_$uid';

  /// First open of NowssB Earn while not signed up: show registration.
  bool get showRegistration => loaded && needs != null && needs!.any && !openedBefore;

  /// Skipped (or left) while still not signed up: show the Register card.
  bool get showRegisterCard => loaded && needs != null && needs!.any && openedBefore;

  Future<void> refresh() async {
    final uid = this.uid;
    _uid = uid;
    if (uid == null) {
      needs = null;
      loaded = true;
      notifyListeners();
      return;
    }
    final d = await ProfileDetailsStore.instance.load(uid);
    var local = '';
    var opened = false;
    var done = false;
    var cachedSaved = false;
    SharedPreferences? prefs;
    try {
      prefs = await SharedPreferences.getInstance();
      local = prefs.getString(_kProfileName)?.trim() ?? '';
      opened = prefs.getBool(_openedKey(uid)) ?? false;
      done = prefs.getBool(_doneKey(uid)) ?? false;
      cachedSaved = prefs.getBool(_savedKey(uid)) ?? false;
    } catch (_) {}

    // The server knows whether this account already signed up for Earn.
    var known = false;
    var saved = false;
    var country = '';
    var legal = '';
    var panSaved = false;
    List<String>? serverMethods;
    var referred = false;
    try {
      final s = await EconomyApi.call('earnSummary').timeout(const Duration(seconds: 8));
      final acct = s['payoutAccount'] is Map ? Map<String, dynamic>.from(s['payoutAccount'] as Map) : <String, dynamic>{};
      known = true;
      saved = earnPayoutAccountSaved(acct);
      country = _s(acct['country']).toUpperCase();
      legal = _s(acct['legalName']);
      panSaved = acct['kyc'] == true || _s(acct['pan']).isNotEmpty || _s(acct['panLast4']).isNotEmpty || _s(acct['panMasked']).isNotEmpty;
      serverMethods = acct['methods'] is List ? (acct['methods'] as List).map((e) => '$e').toList() : null;
      referred = _s(s['referredBy']).isNotEmpty || s['sponsor'] is Map;
      try {
        await prefs?.setBool(_savedKey(uid), saved);
      } catch (_) {}
    } catch (_) {
      // Offline: trust what the server said last time, if it ever said saved.
      known = cachedSaved;
      saved = cachedSaved;
    }
    var linked = referred;
    if (!linked) {
      try {
        linked = (await ReferralCapture.instance.attachedCode(uid)).isNotEmpty ||
            EconomyMirror.instance.referredBy.isNotEmpty ||
            ReferralCapture.instance.pending != null;
      } catch (_) {}
    }
    if (country.isEmpty) country = _s(d?.country).toUpperCase();
    if (country.isEmpty) country = _s(d?.phoneCountry).toUpperCase();
    if (country.isEmpty) {
      try {
        country = (FxBook.instance.region ?? '').toUpperCase();
      } catch (_) {}
    }
    if (country.isEmpty) country = 'IN';
    if (uid != _uid) return;
    needs = d == null
        ? null
        : EarnRegisterNeeds(
            uid: uid,
            details: d,
            localName: local,
            signedUp: done || saved,
            payoutKnown: known,
            country: country,
            serverMethods: serverMethods,
            legalName: legal,
            panSaved: panSaved,
            friendLinked: linked,
          );
    openedBefore = opened;
    loaded = true;
    notifyListeners();
  }

  Future<void> markOpened() async {
    final uid = _uid;
    openedBefore = true;
    notifyListeners();
    if (uid == null) return;
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool(_openedKey(uid), true);
    } catch (_) {}
  }

  /// The registration finished: this account is signed up for Earn.
  Future<void> markRegistered(String uid) async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool(_doneKey(uid), true);
    } catch (_) {}
    final n = needs;
    if (n != null && n.uid == uid) needs = n.copyWith(signedUp: true);
    notifyListeners();
  }
}

/// Puts the Earn registration in front of [child] on the first NowssB Earn
/// open while the account is not signed up for NowssB Earn. The Register
/// card after a skip is drawn by [EarnRegisterBelow], inside the Earn list.
class EarnRegisterGate extends StatefulWidget {
  const EarnRegisterGate({super.key, required this.child});
  final Widget child;

  /// Tests turn this on; widget tests of the Earn page leave it off.
  static bool enabled = true;

  @override
  State<EarnRegisterGate> createState() => _EarnRegisterGateState();
}

class _EarnRegisterGateState extends State<EarnRegisterGate> {
  final _state = EarnRegisterState.instance;
  bool _autoOpened = false;
  bool _registering = false;

  @override
  void initState() {
    super.initState();
    if (!EarnRegisterGate.enabled) return;
    _state.openFlow = _openFromCard;
    _state.addListener(_onChange);
    _state.refresh();
  }

  @override
  void dispose() {
    _state.removeListener(_onChange);
    if (_state.openFlow == _openFromCard) _state.openFlow = null;
    super.dispose();
  }

  void _onChange() {
    if (!mounted) return;
    setState(() {});
    if (_state.showRegistration && !_autoOpened) {
      _autoOpened = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _state.showRegistration) _open(auto: true);
      });
    }
  }

  Future<void> _openFromCard() => _open();

  Future<void> _open({bool auto = false}) async {
    final needs = _state.needs;
    if (needs == null || !needs.any || _registering) return;
    _registering = true;
    AppHaptics.selection();
    if (auto) await _state.markOpened();
    if (!mounted) {
      _registering = false;
      return;
    }
    await Navigator.of(context, rootNavigator: true).push(MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => EarnRegisterPage(needs: needs),
    ));
    _registering = false;
    if (!auto) await _state.markOpened();
    await _state.refresh();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// The Register card, placed at the end of the NowssB Earn list, below the
/// Earn content. Shows only after the registration was skipped and only
/// while the account is not signed up for NowssB Earn.
class EarnRegisterBelow extends StatelessWidget {
  const EarnRegisterBelow({super.key, this.bottomSpace = 0, this.dark = false});

  /// Smoked-glass styling for the dark NowssB Earn page (Da8Eg6WDEM0).
  final bool dark;

  /// Extra room under the card so it can scroll clear of the floating
  /// "Your earnings progress" card.
  final double bottomSpace;

  @override
  Widget build(BuildContext context) {
    if (!EarnRegisterGate.enabled) return const SizedBox.shrink();
    final state = EarnRegisterState.instance;
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        if (!state.showRegisterCard) return const SizedBox.shrink();
        return Padding(
          padding: EdgeInsets.only(top: 14, bottom: bottomSpace),
          child: EarnRegisterCard(onRegister: () => state.openFlow?.call(), dark: dark),
        );
      },
    );
  }
}

/// The Register entry on NowssB Earn after the registration was skipped.
class EarnRegisterCard extends StatelessWidget {
  const EarnRegisterCard({super.key, required this.onRegister, this.dark = false});
  final VoidCallback onRegister;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    if (dark) return _darkCard();
    return Container(
      key: const Key('earn-register-card'),
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _ring.withValues(alpha: 0.7)),
      ),
      child: Row(children: [
        Container(
          width: 40,
          height: 40,
          decoration: const BoxDecoration(color: _ink, shape: BoxShape.circle),
          child: const IconlyIcon(Icons.person_add_alt_1_rounded, size: 20, color: Colors.white),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text('Set up your Earn account', style: _dm(15.5, FontWeight.w700, height: 1.2)),
            const SizedBox(height: 2),
            Text('Add the details your payouts need.', style: _dm(13, FontWeight.w400, color: _muted, height: 1.3)),
          ]),
        ),
        const SizedBox(width: 8),
        Semantics(
          button: true,
          child: Material(
            color: _ink,
            borderRadius: BorderRadius.circular(40),
            child: InkWell(
              key: const Key('earn-register-button'),
              borderRadius: BorderRadius.circular(40),
              onTap: onRegister,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Text('Register', style: _dm(14, FontWeight.w700, color: Colors.white)),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

extension on EarnRegisterCard {
  /// The "Train New Avatar" smoked glass row of Da8Eg6WDEM0: white icon
  /// tile, Outfit title + grey subtitle, white Register button.
  Widget _darkCard() {
    const text = Color(0xFFF4F1EC);
    TextStyle o(double size, FontWeight w, Color c) =>
        TextStyle(fontFamily: 'Outfit', fontSize: size, fontWeight: w, color: c, height: 1.25, letterSpacing: -0.1);
    return ClipRRect(
      key: const Key('earn-register-card'),
      borderRadius: BorderRadius.circular(18),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 22, sigmaY: 22),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white.withValues(alpha: 0.09)),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [const Color(0xFF2B2B2B).withValues(alpha: 0.7), const Color(0xFF151515).withValues(alpha: 0.78)],
            ),
          ),
          child: Row(children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(color: const Color(0xFFF2F0EC), borderRadius: BorderRadius.circular(12)),
              child: const IconlyIcon(Icons.person_add_alt_1_rounded, size: 20, color: Color(0xFF111111)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text('Set up your Earn account', style: o(15.5, FontWeight.w500, text)),
                const SizedBox(height: 2),
                Text('Add the details your payouts need.', style: o(13, FontWeight.w300, text.withValues(alpha: 0.55))),
              ]),
            ),
            const SizedBox(width: 8),
            Semantics(
              button: true,
              child: Material(
                color: const Color(0xFFF2F0EC),
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  key: const Key('earn-register-button'),
                  borderRadius: BorderRadius.circular(12),
                  onTap: onRegister,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                    child: Text('Register', style: o(14, FontWeight.w500, const Color(0xFF111111))),
                  ),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

enum _Step { identity, country, payout, more }

/// The registration page itself.
class EarnRegisterPage extends StatefulWidget {
  const EarnRegisterPage({super.key, required this.needs});
  final EarnRegisterNeeds needs;

  @override
  State<EarnRegisterPage> createState() => _EarnRegisterPageState();
}

class _EarnRegisterPageState extends State<EarnRegisterPage> {
  // Step 1: name + phone.
  final _name = TextEditingController();
  final _phone = TextEditingController();
  NwsbCountry? _dial;

  // Step 2: payout.
  final _account = TextEditingController();
  final _account2 = TextEditingController();
  final _bankCode = TextEditingController();
  final _holder = TextEditingController();
  late String _country;
  PayoutMethod? _method;
  String _accountType = 'checking';

  // Step 3: PAN + friend's code.
  final _pan = TextEditingController();
  late final _code = TextEditingController(text: ReferralCapture.instance.pending?.code ?? '');
  String? _codeError;

  late final List<_Step> _steps;
  int _index = 0;
  bool _tried = false;
  bool _busy = false;
  String? _saveError;

  /// What step 2 saved, so step 3 can add the PAN to it.
  Map<String, dynamic>? _payout;
  bool _payoutSaved = false;

  EarnRegisterNeeds get n => widget.needs;
  _Step get _step => _steps[_index];

  /// Steps so far, plus the PAN / friend's code step that follows payout.
  int get _stepCount => _steps.length + (!_steps.contains(_Step.more) && (_askPan || _askCode) ? 1 : 0);

  @override
  void initState() {
    super.initState();
    final i = n.details;
    _dial = countryByCode(i.phoneCountry) ?? countryByCode(i.country) ?? countryByCode(_localeCountry()) ?? countryByCode('IN');
    _country = n.country.toUpperCase();
    final list = _methodsFor(_country);
    _method = list.isEmpty ? null : list.first;
    _holder.text = n.legalName.isNotEmpty ? n.legalName : n.knownName;
    _steps = [
      if (n.askIdentity) _Step.identity,
      _Step.country,
      _Step.payout,
    ];
  }

  String? _localeCountry() {
    try {
      return WidgetsBinding.instance.platformDispatcher.locale.countryCode;
    } catch (_) {
      return null;
    }
  }

  /// Ways to be paid for [country]. The server's list wins for the country
  /// it described; any other country offers every method that fits it.
  List<PayoutMethod> _methodsFor(String country) {
    final c = country.toUpperCase();
    return availableMethods(c, c == n.country.toUpperCase() ? n.serverMethods : null);
  }

  @override
  void dispose() {
    for (final c in [_name, _phone, _account, _account2, _bankCode, _holder, _pan, _code]) {
      c.dispose();
    }
    super.dispose();
  }

  // ── validation ──
  String? get _nameError => _tried && n.askName ? validateName(_name.text) : null;
  String? get _phoneError => _tried && n.askPhone ? validatePhone(_phone.text, _dial) : null;

  bool get _upi => _method == PayoutMethod.upi;
  bool get _email => _method == PayoutMethod.paypal || _method == PayoutMethod.wise;
  bool get _needsConfirm => _method == PayoutMethod.bankIn || _method == PayoutMethod.usAch || _method == PayoutMethod.gbBank;

  String? get _accountErr {
    if (!_tried) return null;
    return switch (_method) {
      PayoutMethod.upi => checkUpi(_account.text),
      PayoutMethod.bankIn => checkIndianAccount(_account.text),
      PayoutMethod.usAch => checkUsAccount(_account.text),
      PayoutMethod.gbBank => checkGbAccount(_account.text),
      PayoutMethod.iban => checkIban(_account.text),
      PayoutMethod.swift => checkSwiftAccount(_account.text),
      PayoutMethod.paypal || PayoutMethod.wise => checkEmail(_account.text),
      null => 'Pick how you want to be paid.',
    };
  }

  String? get _account2Err {
    if (!_tried || !_needsConfirm) return null;
    final x = _account.text.replaceAll(RegExp(r'\s'), '');
    final y = _account2.text.replaceAll(RegExp(r'\s'), '');
    return x == y ? null : 'The two account numbers don’t match.';
  }

  String? get _bankCodeErr {
    if (!_tried) return null;
    return switch (_method) {
      PayoutMethod.bankIn => checkIfsc(_bankCode.text),
      PayoutMethod.usAch => checkRouting(_bankCode.text),
      PayoutMethod.gbBank => checkSortCode(_bankCode.text),
      PayoutMethod.iban => checkBic(_bankCode.text),
      PayoutMethod.swift => checkSwift(_bankCode.text),
      _ => null,
    };
  }

  String? get _holderErr => _tried ? checkHolder(_holder.text) : null;

  bool get _askPan => _country == 'IN' && !n.panSaved;
  bool get _askCode => !n.friendLinked;
  String? get _panErr => !_tried || !_askPan ? null : checkPan(_pan.text);

  // ── actions ──
  Future<void> _pickDial() async {
    AppHaptics.selection();
    FocusScope.of(context).unfocus();
    final c = await pickCountry(context, selected: _dial?.code, flags: false);
    if (c != null && mounted) setState(() => _dial = c);
  }

  Future<void> _pickPayoutCountry() async {
    AppHaptics.selection();
    FocusScope.of(context).unfocus();
    final i = _steps.indexOf(_Step.country);
    if (i < 0) return;
    setState(() {
      _index = i;
      _tried = false;
      _saveError = null;
    });
  }

  void _applyCountry(String code) {
    _applyCountryInner(code);
    _next();
  }

  void _applyCountryInner(String code) {
    setState(() {
      _country = code.toUpperCase();
      final list = _methodsFor(_country);
      if (_method == null || !list.contains(_method)) {
        _method = list.isEmpty ? null : list.first;
        _account.clear();
        _account2.clear();
        _bankCode.clear();
      }
      _tried = false;
    });
  }

  void _skip() {
    AppHaptics.selection();
    Navigator.of(context).maybePop();
  }

  void _back() {
    AppHaptics.selection();
    if (_index > 0) {
      setState(() {
        _index--;
        _tried = false;
        _saveError = null;
      });
    } else {
      Navigator.of(context).maybePop();
    }
  }

  void _next() {
    setState(() {
      _index++;
      _tried = false;
      _saveError = null;
    });
  }

  Future<void> _finish() async {
    if (_payoutSaved) await EarnRegisterState.instance.markRegistered(n.uid);
    if (mounted) Navigator.of(context).maybePop();
  }

  Future<void> _primary() async {
    AppHaptics.selection();
    FocusScope.of(context).unfocus();
    switch (_step) {
      case _Step.identity:
        await _saveIdentity();
      case _Step.country:
        _applyCountry(_country);
      case _Step.payout:
        await _savePayout();
      case _Step.more:
        await _saveMore();
    }
  }

  Future<void> _saveIdentity() async {
    setState(() {
      _tried = true;
      _saveError = null;
    });
    if (_nameError != null || _phoneError != null) return;
    final i = n.details;
    final name = n.askName ? _name.text.trim() : n.knownName;
    final details = ProfileDetails(
      name: name,
      country: n.askPhone ? (_dial?.code ?? i.country) : (i.country.isNotEmpty ? i.country : (_dial?.code ?? '')),
      phoneCountry: n.askPhone ? (_dial?.code ?? '') : i.phoneCountry,
      phoneNational: n.askPhone ? _phone.text.replaceAll(RegExp(r'[^0-9]'), '') : i.phoneNational,
      dob: i.dob,
      completed: true,
    );
    setState(() => _busy = true);
    try {
      await ProfileDetailsStore.instance.save(n.uid, details);
      try {
        await ReferralCapture.instance.onSignedIn(n.uid).timeout(const Duration(seconds: 10));
      } catch (_) {}
      if (!mounted) return;
      if (_holder.text.trim().isEmpty) _holder.text = name;
      _next();
    } catch (_) {
      if (mounted) setState(() => _saveError = 'Could not save right now. Check your connection and try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Map<String, dynamic> _payoutPayload() {
    final m = _method!;
    final p = <String, dynamic>{'country': _country, 'method': m.id, 'legalName': _holder.text.trim().replaceAll(RegExp(r'\s+'), ' ')};
    final a = _account.text.trim();
    final b = _bankCode.text.trim();
    switch (m) {
      case PayoutMethod.upi:
        p['upi'] = a;
      case PayoutMethod.bankIn:
        p['accountNumber'] = a.replaceAll(RegExp(r'\s'), '');
        p['ifsc'] = b.toUpperCase();
      case PayoutMethod.usAch:
        p['accountNumber'] = a.replaceAll(RegExp(r'\D'), '');
        p['routingNumber'] = b.replaceAll(RegExp(r'\D'), '');
        p['accountType'] = _accountType;
      case PayoutMethod.gbBank:
        p['accountNumber'] = a.replaceAll(RegExp(r'\D'), '');
        p['sortCode'] = b.replaceAll(RegExp(r'\D'), '');
      case PayoutMethod.iban:
        p['iban'] = normalizeIban(a);
        if (b.isNotEmpty) p['bic'] = b.toUpperCase();
      case PayoutMethod.swift:
        p['accountNumber'] = a.replaceAll(RegExp(r'\s'), '').toUpperCase();
        p['bic'] = b.toUpperCase();
      case PayoutMethod.paypal:
      case PayoutMethod.wise:
        p['email'] = a.toLowerCase();
    }
    return p;
  }

  Future<void> _savePayout() async {
    setState(() {
      _tried = true;
      _saveError = null;
    });
    if (_method == null || _accountErr != null || _account2Err != null || _bankCodeErr != null || _holderErr != null) return;
    final p = _payoutPayload();
    setState(() => _busy = true);
    try {
      await EconomyApi.call('savePayoutAccount', p);
      if (!mounted) return;
      _payout = p;
      _payoutSaved = true;
      if (_askPan || _askCode) {
        if (!_steps.contains(_Step.more)) _steps.add(_Step.more);
        _next();
      } else {
        await _finish();
      }
    } on EconomyException catch (e) {
      if (mounted) setState(() => _saveError = e.message);
    } catch (_) {
      if (mounted) setState(() => _saveError = 'Could not save right now. Check your connection and try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveMore() async {
    setState(() {
      _tried = true;
      _saveError = null;
      _codeError = _askCode ? validateReferralInput(_code.text) : null;
    });
    if (_panErr != null || _codeError != null) return;
    setState(() => _busy = true);
    try {
      if (_askPan && _payout != null) {
        await EconomyApi.call('savePayoutAccount', {..._payout!, 'pan': _pan.text.trim().toUpperCase()});
      }
      final code = _code.text.trim();
      if (_askCode && code.isNotEmpty) {
        final p = ReferralCapture.instance.pending;
        final source = p != null && p.code == code.toUpperCase() ? p.source : 'typed';
        final out = await ReferralCapture.instance.attach(n.uid, code, source: source);
        if (!out.attached) {
          if (mounted) setState(() => _codeError = out.message);
          return;
        }
      }
      await _finish();
    } on EconomyException catch (e) {
      if (mounted) setState(() => _saveError = e.message);
    } catch (_) {
      if (mounted) setState(() => _saveError = 'Could not save right now. Check your connection and try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // ── look ──
  InputDecoration _dec(String hint) => InputDecoration(
        hintText: hint,
        hintStyle: _dm(16, FontWeight.w500, color: const Color(0xFF8A8D95)),
        counterText: '',
        hintMaxLines: 1,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: _ring)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: _ring)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: _ink, width: 1.6)),
      );

  Widget _label(String text, {bool optional = false}) => Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 6),
        child: Text(optional ? '$text  ·  optional' : text, style: _dm(13.5, FontWeight.w600, color: _muted)),
      );

  Widget _error(String? e) => e == null
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(left: 4, top: 6),
          child: Text(e, style: _dm(13, FontWeight.w500, color: const Color(0xFFB3261E), height: 1.35)),
        );

  Widget _field({
    required Key key,
    required String label,
    required TextEditingController controller,
    required String hint,
    String? error,
    bool optional = false,
    TextInputType? keyboard,
    TextCapitalization caps = TextCapitalization.none,
    List<TextInputFormatter>? formatters,
    bool last = false,
    double? spacing,
    VoidCallback? onSubmit,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _label(label, optional: optional),
        TextField(
          key: key,
          controller: controller,
          style: _dm(17, FontWeight.w600, spacing: spacing),
          cursorColor: _ink,
          keyboardType: keyboard,
          textCapitalization: caps,
          textInputAction: last ? TextInputAction.done : TextInputAction.next,
          autocorrect: false,
          enableSuggestions: false,
          inputFormatters: formatters,
          onSubmitted: (_) => onSubmit != null ? onSubmit() : FocusScope.of(context).nextFocus(),
          onChanged: (_) => setState(() {}),
          decoration: _dec(hint),
        ),
        _error(error),
      ]),
    );
  }

  Widget _pickerRow({required Key key, required String text, required VoidCallback onTap}) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        key: key,
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: _ring)),
          child: Row(children: [
            Expanded(child: Text(text, style: _dm(16, FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis)),
            const IconlyIcon(Icons.expand_more_rounded, size: 20, color: _ink),
          ]),
        ),
      ),
    );
  }

  Widget _note(String text) => Row(children: [
        const IconlyIcon(Icons.lock_outline_rounded, size: 15, color: _muted),
        const SizedBox(width: 6),
        Expanded(child: Text(text, style: _dm(12.5, FontWeight.w500, color: _muted))),
      ]);

  List<Widget> _identityFields(bool tight) {
    return [
      if (!n.askName) ...[
        Container(
          key: const Key('earn-register-saved-name'),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: _ring)),
          child: Row(children: [
            const IconlyIcon(Icons.check_circle_outline_rounded, size: 20, color: _ink),
            const SizedBox(width: 10),
            Expanded(child: Text(n.knownName, style: _dm(16, FontWeight.w600), maxLines: 2, overflow: TextOverflow.ellipsis)),
          ]),
        ),
        const SizedBox(height: 14),
      ],
      if (n.askName) ...[
        _label('Full name'),
        TextField(
          key: const Key('earn-register-name'),
          controller: _name,
          style: _dm(17, FontWeight.w600),
          cursorColor: _ink,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          autocorrect: false,
          autofillHints: const [AutofillHints.name],
          onChanged: (_) => setState(() {}),
          decoration: _dec('Your name'),
        ),
        _error(_nameError),
        SizedBox(height: tight ? 10 : 14),
      ],
      if (n.askPhone) ...[
        _label('Phone number'),
        Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          Semantics(
            button: true,
            label: 'Country code',
            child: Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                key: const Key('earn-register-dial'),
                borderRadius: BorderRadius.circular(16),
                onTap: _pickDial,
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: tight ? 10 : 14, vertical: 16),
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: _ring)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text(_dial == null ? '+' : '+${_dial!.dial}', style: _dm(16, FontWeight.w600)),
                    const SizedBox(width: 2),
                    const IconlyIcon(Icons.expand_more_rounded, size: 18, color: _ink),
                  ]),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              key: const Key('earn-register-phone'),
              controller: _phone,
              style: _dm(17, FontWeight.w600),
              cursorColor: _ink,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.telephoneNumberNational],
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9 ]')), LengthLimitingTextInputFormatter(17)],
              onSubmitted: (_) => _primary(),
              onChanged: (_) => setState(() {}),
              decoration: _dec('Mobile number').copyWith(contentPadding: EdgeInsets.symmetric(horizontal: tight ? 12 : 16, vertical: 16)),
            ),
          ),
        ]),
        _error(_phoneError),
      ],
      SizedBox(height: tight ? 8 : 12),
      _note('Your phone number stays private.'),
    ];
  }

  String get _accountLabel => switch (_method) {
        PayoutMethod.upi => 'UPI ID',
        PayoutMethod.paypal => 'PayPal email',
        PayoutMethod.wise => 'Wise email',
        null => 'Account',
        _ => 'Account number',
      };

  String get _accountHint => switch (_method) {
        PayoutMethod.upi => 'name@okhdfcbank',
        PayoutMethod.bankIn => '9–18 digits',
        PayoutMethod.gbBank => '8 digits',
        PayoutMethod.iban => 'Country letters, then numbers',
        PayoutMethod.swift => 'Account number or IBAN',
        PayoutMethod.paypal || PayoutMethod.wise => 'you@email.com',
        _ => 'Account number',
      };

  (String, String)? get _bankCodeField => switch (_method) {
        PayoutMethod.bankIn => ('IFSC', 'HDFC0001234'),
        PayoutMethod.usAch => ('Routing number', '9 digits'),
        PayoutMethod.gbBank => ('Sort code', '12-34-56'),
        PayoutMethod.iban => ('BIC / SWIFT', 'Optional'),
        PayoutMethod.swift => ('SWIFT / BIC', 'BOTKJPJT'),
        _ => null,
      };

  String _methodLabel(PayoutMethod m) => switch (m) {
        PayoutMethod.upi => 'UPI ID',
        PayoutMethod.paypal => 'PayPal',
        PayoutMethod.wise => 'Wise',
        PayoutMethod.swift => 'Bank transfer',
        _ => 'Bank account',
      };

  List<Widget> _payoutFields(bool tight) {
    final methods = _methodsFor(_country);
    final countryName = countryByCode(_country)?.name ?? _country;
    final code = _bankCodeField;
    final digitsOnly = <TextInputFormatter>[FilteringTextInputFormatter.allow(RegExp(r'[0-9 ]')), LengthLimitingTextInputFormatter(22)];
    return [
      _label('Country'),
      _pickerRow(key: const Key('earn-register-country'), text: countryName, onTap: _pickPayoutCountry),
      SizedBox(height: tight ? 10 : 14),
      if (methods.length > 1) ...[
        _label('How you get paid'),
        Wrap(
          key: const Key('earn-register-methods'),
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final m in methods)
              Semantics(
                button: true,
                selected: _method == m,
                child: Material(
                  color: _method == m ? _ink : Colors.white,
                  borderRadius: BorderRadius.circular(40),
                  child: InkWell(
                    key: Key('earn-register-method-${m.id}'),
                    borderRadius: BorderRadius.circular(40),
                    onTap: () => setState(() {
                      if (_method == m) return;
                      _method = m;
                      _account.clear();
                      _account2.clear();
                      _bankCode.clear();
                      _tried = false;
                    }),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(40),
                        border: Border.all(color: _method == m ? _ink : _ring),
                      ),
                      child: Text(_methodLabel(m), style: _dm(14, FontWeight.w600, color: _method == m ? Colors.white : _ink)),
                    ),
                  ),
                ),
              ),
          ],
        ),
        SizedBox(height: tight ? 10 : 14),
      ],
      _field(
        key: const Key('earn-register-account'),
        label: _accountLabel,
        controller: _account,
        hint: _accountHint,
        error: _accountErr,
        keyboard: _upi || _email || _method == PayoutMethod.iban ? TextInputType.emailAddress : (_method == PayoutMethod.swift ? TextInputType.text : TextInputType.number),
        caps: _method == PayoutMethod.iban || _method == PayoutMethod.swift ? TextCapitalization.characters : TextCapitalization.none,
        formatters: _upi || _email
            ? [FilteringTextInputFormatter.deny(RegExp(r'\s')), LengthLimitingTextInputFormatter(120)]
            : (_method == PayoutMethod.iban || _method == PayoutMethod.swift ? [LengthLimitingTextInputFormatter(40)] : digitsOnly),
      ),
      if (_needsConfirm)
        _field(
          key: const Key('earn-register-account2'),
          label: 'Confirm account number',
          controller: _account2,
          hint: 'Type it again',
          error: _account2Err,
          keyboard: TextInputType.number,
          formatters: digitsOnly,
        ),
      if (code != null)
        _field(
          key: const Key('earn-register-bank-code'),
          label: code.$1,
          controller: _bankCode,
          hint: code.$2,
          error: _bankCodeErr,
          optional: _method == PayoutMethod.iban,
          caps: TextCapitalization.characters,
          keyboard: _method == PayoutMethod.bankIn || _method == PayoutMethod.iban ? null : TextInputType.number,
          formatters: [LengthLimitingTextInputFormatter(11)],
        ),
      if (_method == PayoutMethod.usAch) ...[
        _label('Account type'),
        Wrap(spacing: 8, children: [
          for (final t in const ['checking', 'savings'])
            ChoiceChip(
              key: Key('earn-register-type-$t'),
              label: Text(t == 'checking' ? 'Checking' : 'Savings'),
              selected: _accountType == t,
              onSelected: (_) => setState(() => _accountType = t),
            ),
        ]),
        const SizedBox(height: 12),
      ],
      _field(
        key: const Key('earn-register-holder'),
        label: 'Name on the account',
        controller: _holder,
        hint: 'Your full name',
        error: _holderErr,
        caps: TextCapitalization.words,
        last: true,
        onSubmit: _primary,
      ),
      _note('Only used to pay you. Never shown to anyone.'),
    ];
  }

  List<Widget> _moreFields() {
    return [
      if (_askPan)
        _field(
          key: const Key('earn-register-pan'),
          label: 'PAN',
          controller: _pan,
          hint: 'ABCDE1234F',
          error: _panErr,
          caps: TextCapitalization.characters,
          spacing: 1.4,
          formatters: [FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9]')), LengthLimitingTextInputFormatter(10)],
          last: !_askCode,
          onSubmit: _askCode ? null : _primary,
        ),
      if (_askCode)
        _field(
          key: const Key('earn-register-friend-code'),
          label: 'Friend’s code',
          controller: _code,
          hint: 'Their code',
          error: _codeError,
          optional: true,
          caps: TextCapitalization.characters,
          spacing: 1.4,
          formatters: [FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9]')), LengthLimitingTextInputFormatter(20)],
          last: true,
          onSubmit: _primary,
        ),
      _note(_askPan ? 'Your PAN is only used for payouts. Never shown to anyone.' : 'You can only add one friend’s code, once.'),
    ];
  }

  (String, String, IconData) get _copy => switch (_step) {
        _Step.country => ('Where do you live?', 'Pick your country.', Icons.public_rounded),
        _Step.identity => (
            !n.askName && n.askPhone ? 'Where can we reach you?' : 'Set up NowssB Earn',
            !n.askName && n.askPhone
                ? 'Add your phone number so your Earn rewards reach you. Your name is already saved.'
                : 'Only the details your Earn account still needs. Skip now and register later from NowssB Earn.',
            Icons.account_balance_wallet_outlined,
          ),
        _Step.payout => (
            'Where should we send your money?',
            'Pick your country and how you want to be paid, then add the name on that account.',
            Icons.account_balance_outlined,
          ),
        _Step.more => (
            _askPan ? 'Almost done' : 'Invited by a friend?',
            _askPan
                ? 'In India we need your PAN before we can send you money.'
                : 'Add their code if a friend invited you. You can only add one, once.',
            _askPan ? Icons.badge_outlined : Icons.group_outlined,
          ),
      };

  @override
  Widget build(BuildContext context) {
    if (_step == _Step.country) {
      final at = _steps.indexOf(_Step.identity);
      return EarnCountryStep(
        selected: _country,
        onContinue: _applyCountry,
        onSkip: _skip,
        onBack: _index > 0 && at >= 0 ? _back : null,
      );
    }
    final (title, body, icon) = _copy;
    final last = _step == _Step.more || (_step == _Step.payout && !_askPan && !_askCode);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent, systemNavigationBarColor: Colors.white),
      child: Scaffold(
        key: const Key('earn-register-page'),
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: LayoutBuilder(builder: (context, box) {
                final w = box.maxWidth;
                final side = w < 340 ? 20.0 : 28.0;
                final narrow = w < 380;
                final mq = MediaQuery.of(context);
                final tight = (mq.size.height < 700 && mq.textScaler.scale(16) > 18) || mq.textScaler.scale(16) > 19 || w < 370;
                return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(9, tight ? 8 : 18, 9, 0),
                    child: Align(alignment: Alignment.centerLeft, child: _SkipPill(onTap: _skip)),
                  ),
                  Expanded(
                    // The card scales down to the room left above the heading,
                    // so no field is ever cut off (small phones, large text,
                    // keyboard open).
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(side, tight ? 8 : 14, side, tight ? 4 : 8),
                      child: LayoutBuilder(builder: (context, room) {
                        return FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.center,
                          child: SizedBox(
                            width: room.maxWidth,
                            child: Container(
                              key: const Key('earn-register-card-fields'),
                              padding: tight ? const EdgeInsets.fromLTRB(16, 12, 16, 12) : const EdgeInsets.fromLTRB(18, 22, 18, 20),
                              decoration: BoxDecoration(
                                color: _card,
                                borderRadius: BorderRadius.circular(28),
                                border: Border.all(color: _ring.withValues(alpha: 0.6)),
                              ),
                              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                                if (!tight) ...[
                                  Center(
                                    child: Container(
                                      width: 64,
                                      height: 64,
                                      decoration: const BoxDecoration(color: _ink, shape: BoxShape.circle),
                                      child: IconlyIcon(icon, size: 30, color: Colors.white),
                                    ),
                                  ),
                                  const SizedBox(height: 18),
                                ],
                                ...switch (_step) {
                                  _Step.identity => _identityFields(tight),
                                  _Step.country => const <Widget>[],
                                  _Step.payout => _payoutFields(tight),
                                  _Step.more => _moreFields(),
                                },
                              ]),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                  // Heading and line stay pinned above the buttons, so they
                  // are never cut off on a small phone with large text.
                  Padding(
                    padding: EdgeInsets.fromLTRB(side, tight ? 6 : 10, side, 0),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(title,
                          key: const Key('earn-register-title'),
                          style: _dm(tight ? 27 : (narrow ? 36 : 40), FontWeight.w700, height: 1.12, spacing: -0.6)),
                      SizedBox(height: tight ? 8 : 14),
                      Text(body, style: _dm(narrow ? 15.5 : 16.5, FontWeight.w400, height: 1.42)),
                      if (_saveError != null) ...[
                        const SizedBox(height: 10),
                        Text(_saveError!, style: _dm(13.5, FontWeight.w500, color: const Color(0xFFB3261E), height: 1.35)),
                      ],
                    ]),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(side, 8, w < 340 ? 18 : side, tight ? 10 : 24),
                    child: Row(children: [
                      if (_index > 0) ...[
                        _RoundButton(
                          key: const ValueKey('earn-register-back'),
                          icon: Icons.arrow_back_rounded,
                          label: 'Back',
                          light: true,
                          onTap: _busy ? null : _back,
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        child: Text(
                          _stepCount > 1 ? 'Step ${_index + 1} of $_stepCount' : 'NowssB Earn',
                          style: _dm(14, FontWeight.w600, color: const Color(0xFF8A8D95)),
                        ),
                      ),
                      _RoundButton(
                        key: const ValueKey('earn-register-next'),
                        icon: last ? Icons.check_rounded : Icons.arrow_forward_rounded,
                        label: last ? 'Register' : 'Next',
                        busy: _busy,
                        onTap: _busy ? null : _primary,
                      ),
                    ]),
                  ),
                ]);
              }),
            ),
          ),
        ),
      ),
    );
  }
}

class _SkipPill extends StatelessWidget {
  const _SkipPill({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Skip for now',
      child: Material(
        color: _pill,
        borderRadius: BorderRadius.circular(40),
        child: InkWell(
          key: const Key('earn-register-skip'),
          borderRadius: BorderRadius.circular(40),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 9, 18, 9),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const IconlyIcon(Icons.close_rounded, size: 18, color: _ink),
              const SizedBox(width: 6),
              Text('Skip', style: _dm(15, FontWeight.w600)),
            ]),
          ),
        ),
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({super.key, required this.icon, required this.label, required this.onTap, this.busy = false, this.light = false});
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool busy;
  final bool light;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: light ? _pill : _ink,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 56,
            height: 56,
            child: busy
                ? const Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white)))
                : IconlyIcon(icon, size: 26, color: light ? _ink : Colors.white),
          ),
        ),
      ),
    );
  }
}
