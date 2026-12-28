/// Set up NowssB Earn — the Earn account registration (Ribon, Dec 28).
///
/// It no longer comes after login. It opens the first time someone opens
/// NowssB Earn, and only when their Earn account details are still missing.
/// Anything already filled (the name from the first-install setup or the
/// profile, a saved phone number) is never asked again: only the missing
/// fields show. Skipping leaves a "Register" card on the NowssB Earn page.
///
/// Styled like the first-install setup page (screens/first_setup.dart):
/// clean white, a soft grey "× Skip" pill top left, a soft grey card with a
/// round ink icon and white inputs, a large bold left-aligned heading with a
/// short line under it, and round back / next buttons at the bottom. No
/// orbs, no avatar.
library;

import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nowssb/widgets/nowssb_icon.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/app_haptics.dart';
import '../../data/firebase.dart';
import 'account_kit.dart';
import 'countries.dart';
import 'profile_details.dart';
import 'referral_capture.dart';

const _ink = Color(0xFF161C27);
const _pill = Color(0xFFEBE8E5);
const _ring = Color(0xFFD9D6D2);
const _card = Color(0xFFF5F3F1);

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

/// What the Earn registration still has to ask this account.
class EarnRegisterNeeds {
  const EarnRegisterNeeds({required this.uid, required this.details, required this.localName});

  final String uid;
  final ProfileDetails details;

  /// The name typed on the first-install setup / Profile, if any.
  final String localName;

  String get knownName {
    if (details.name.trim().length >= 2) return details.name.trim();
    if (localName.trim().length >= 2) return localName.trim();
    return '';
  }

  bool get askName => knownName.isEmpty;
  bool get askPhone => details.phoneNational.trim().isEmpty;

  /// Only when something is missing and the account never finished it.
  bool get any => !details.completed && (askName || askPhone);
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

  String? get uid => debugUid != null ? debugUid!() : earnSignedInUid();

  static String _openedKey(String uid) => 'nwsb_earn_register_opened_$uid';

  /// First open of NowssB Earn with missing details: show registration.
  bool get showRegistration => loaded && needs != null && needs!.any && !openedBefore;

  /// Skipped (or left) with details still missing: show the Register card.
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
    try {
      final p = await SharedPreferences.getInstance();
      local = p.getString(_kProfileName)?.trim() ?? '';
      opened = p.getBool(_openedKey(uid)) ?? false;
    } catch (_) {}
    if (uid != _uid) return;
    // Offline / unreadable account: never block Earn.
    needs = d == null ? null : EarnRegisterNeeds(uid: uid, details: d, localName: local);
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
}

/// Puts the Earn registration in front of [child] on the first NowssB Earn
/// open when details are missing, and a Register card above [child] after a
/// skip.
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
    _state.addListener(_onChange);
    _state.refresh();
  }

  @override
  void dispose() {
    _state.removeListener(_onChange);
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

  Future<void> _open({bool auto = false}) async {
    final needs = _state.needs;
    if (needs == null || _registering) return;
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
  Widget build(BuildContext context) {
    if (!EarnRegisterGate.enabled) return widget.child;
    return Column(children: [
      if (_state.showRegisterCard)
        EarnRegisterCard(onRegister: () => _open()),
      Expanded(child: widget.child),
    ]);
  }
}

/// The Register entry on NowssB Earn after the registration was skipped.
class EarnRegisterCard extends StatelessWidget {
  const EarnRegisterCard({super.key, required this.onRegister});
  final VoidCallback onRegister;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFECECEC),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
          child: Container(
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
                  Text('Add the details your payouts need.', style: _dm(13, FontWeight.w400, color: const Color(0xFF5B5F68), height: 1.3)),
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
          ),
        ),
      ),
    );
  }
}

/// The registration page itself.
class EarnRegisterPage extends StatefulWidget {
  const EarnRegisterPage({super.key, required this.needs});
  final EarnRegisterNeeds needs;

  @override
  State<EarnRegisterPage> createState() => _EarnRegisterPageState();
}

class _EarnRegisterPageState extends State<EarnRegisterPage> {
  late final _name = TextEditingController();
  late final _phone = TextEditingController();
  NwsbCountry? _dial;
  bool _tried = false;
  bool _busy = false;
  String? _saveError;

  EarnRegisterNeeds get n => widget.needs;

  @override
  void initState() {
    super.initState();
    final i = n.details;
    _dial = countryByCode(i.phoneCountry) ?? countryByCode(i.country) ?? countryByCode(_localeCountry()) ?? countryByCode('IN');
  }

  String? _localeCountry() {
    try {
      return WidgetsBinding.instance.platformDispatcher.locale.countryCode;
    } catch (_) {
      return null;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  String? get _nameError => _tried && n.askName ? validateName(_name.text) : null;
  String? get _phoneError => _tried && n.askPhone ? validatePhone(_phone.text, _dial) : null;

  Future<void> _pickDial() async {
    AppHaptics.selection();
    FocusScope.of(context).unfocus();
    final c = await pickCountry(context, selected: _dial?.code, flags: false);
    if (c != null && mounted) setState(() => _dial = c);
  }

  void _skip() {
    AppHaptics.selection();
    Navigator.of(context).maybePop();
  }

  Future<void> _save() async {
    AppHaptics.selection();
    FocusScope.of(context).unfocus();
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
      Navigator.of(context).maybePop();
    } catch (_) {
      if (mounted) setState(() => _saveError = 'Could not save right now. Check your connection and try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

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

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 6),
        child: Text(text, style: _dm(13.5, FontWeight.w600, color: const Color(0xFF5B5F68))),
      );

  Widget _error(String? e) => e == null
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(left: 4, top: 6),
          child: Text(e, style: _dm(13, FontWeight.w500, color: const Color(0xFFB3261E), height: 1.35)),
        );

  @override
  Widget build(BuildContext context) {
    final onlyPhone = !n.askName && n.askPhone;
    final title = onlyPhone ? 'Where can we reach you?' : 'Set up NowssB Earn';
    final body = onlyPhone
        ? 'Add your phone number so your Earn rewards reach you. Your name is already saved.'
        : 'Only the details your Earn account still needs. Skip now and register later from NowssB Earn.';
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
                            child:
                        Container(
                          key: const Key('earn-register-card-fields'),
                          padding: tight ? const EdgeInsets.fromLTRB(16, 12, 16, 12) : const EdgeInsets.fromLTRB(18, 26, 18, 22),
                          decoration: BoxDecoration(
                            color: _card,
                            borderRadius: BorderRadius.circular(28),
                            border: Border.all(color: _ring.withValues(alpha: 0.6)),
                          ),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                            if (!tight) ...[
                            Center(
                              child: Container(
                                width: tight ? 40 : 72,
                                height: tight ? 40 : 72,
                                decoration: const BoxDecoration(color: _ink, shape: BoxShape.circle),
                                child: IconlyIcon(Icons.account_balance_wallet_outlined, size: tight ? 22 : 34, color: Colors.white),
                              ),
                            ),
                            ],
                            SizedBox(height: tight ? 10 : 22),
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
                                    onSubmitted: (_) => _save(),
                                    onChanged: (_) => setState(() {}),
                                    decoration: _dec('Mobile number').copyWith(contentPadding: EdgeInsets.symmetric(horizontal: tight ? 12 : 16, vertical: 16)),
                                  ),
                                ),
                              ]),
                              _error(_phoneError),
                            ],
                            SizedBox(height: tight ? 8 : 12),
                            Row(children: [
                              const IconlyIcon(Icons.lock_outline_rounded, size: 15, color: Color(0xFF5B5F68)),
                              const SizedBox(width: 6),
                              Expanded(child: Text('Your phone number stays private.', style: _dm(12.5, FontWeight.w500, color: const Color(0xFF5B5F68)))),
                            ]),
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
                      Expanded(
                        child: Text('NowssB Earn', style: _dm(14, FontWeight.w600, color: const Color(0xFF8A8D95))),
                      ),
                      _RoundButton(
                        key: const ValueKey('earn-register-next'),
                        icon: Icons.check_rounded,
                        label: 'Register',
                        busy: _busy,
                        onTap: _busy ? null : _save,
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
  const _RoundButton({super.key, required this.icon, required this.label, required this.onTap, this.busy = false});
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: _ink,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 56,
            height: 56,
            child: busy
                ? const Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white)))
                : IconlyIcon(icon, size: 26, color: Colors.white),
          ),
        ),
      ),
    );
  }
}
