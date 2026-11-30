/// Set up your profile — shown after the first sign-up, and once to
/// accounts that still miss their details. Only what is needed: a photo,
/// the name and the phone number with its calling code. The country is
/// taken from the calling code. A friend's code from a link is attached on
/// its own; a typed one goes in Earn → Invite friends.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/app_haptics.dart';
import '../../widgets/user_avatar.dart';
import '../economy/coin_collect.dart';
import '../economy/economy_api.dart';
import 'account_kit.dart';
import 'countries.dart';
import 'profile_details.dart';
import 'profile_photo_chooser.dart';
import 'referral_capture.dart';

/// The calm picture at the top of the page.
const kProfileSetupArt = 'assets/banners/promo/prog-bowl.webp';

class CompleteProfilePage extends StatefulWidget {
  const CompleteProfilePage({super.key, required this.uid, this.initial, this.onDone, this.onSkip, this.editing = false});

  final String uid;
  final ProfileDetails? initial;

  /// Called after a successful save (the gate lets the app through).
  final VoidCallback? onDone;

  /// "Skip for now"; null hides the button.
  final VoidCallback? onSkip;

  /// Opened from Profile to edit (back button instead of Skip for now).
  final bool editing;

  @override
  State<CompleteProfilePage> createState() => _CompleteProfilePageState();
}

class _CompleteProfilePageState extends State<CompleteProfilePage> {
  late final _name = TextEditingController(text: widget.initial?.name ?? '');
  late final _phone = TextEditingController(text: widget.initial?.phoneNational ?? '');
  final _phoneFocus = FocusNode();
  NwsbCountry? _dial;
  bool _busy = false;
  bool _tried = false;
  String? _saveError;

  @override
  void initState() {
    super.initState();
    final i = widget.initial;
    _dial = countryByCode(i?.phoneCountry) ?? countryByCode(i?.country) ?? countryByCode(_localeCountry());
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
    _phoneFocus.dispose();
    super.dispose();
  }

  String? get _nameError => _tried ? validateName(_name.text) : null;
  String? get _phoneError => _tried ? validatePhone(_phone.text, _dial) : null;

  bool _serverPaysProfileCoins() {
    final acts = ((EconomyMirror.instance.summary['today'] as Map?)?['actions'] as List?) ?? const [];
    for (final a in acts) {
      if (a is Map && a['id'] == 'profile_complete') {
        final fields = a['verifyFields'];
        return fields is List && fields.contains('phone');
      }
    }
    return false;
  }

  Future<void> _pickDial() async {
    AppHaptics.selection();
    FocusScope.of(context).unfocus();
    final c = await pickCountry(context, selected: _dial?.code, flags: false);
    if (c != null && mounted) setState(() => _dial = c);
  }

  Future<void> _pickPhoto() async {
    AppHaptics.selection();
    FocusScope.of(context).unfocus();
    await chooseProfilePhoto(context);
  }

  Future<void> _save() async {
    AppHaptics.light();
    FocusScope.of(context).unfocus();
    setState(() {
      _tried = true;
      _saveError = null;
    });
    if (validateName(_name.text) != null || validatePhone(_phone.text, _dial) != null) return;
    setState(() => _busy = true);
    try {
      final i = widget.initial;
      final details = ProfileDetails(
        name: _name.text.trim().replaceAll(RegExp(r'\s+'), ' '),
        // Where they live: kept when already saved, otherwise the phone's country.
        country: (i?.country ?? '').isNotEmpty ? i!.country : _dial!.code,
        phoneCountry: _dial!.code,
        phoneNational: _phone.text.replaceAll(RegExp(r'[^0-9]'), ''),
        dob: i?.dob, // no longer asked here; keep what was saved
        completed: true,
      );
      await ProfileDetailsStore.instance.save(widget.uid, details);
      // A friend's code from a link that is still waiting goes on now.
      try {
        await ReferralCapture.instance.onSignedIn(widget.uid).timeout(const Duration(seconds: 10));
      } catch (_) {}
      if (_serverPaysProfileCoins()) unawaited(PendingCoins.instance.offer('profile_complete'));
      if (!mounted) return;
      widget.onDone?.call();
    } catch (_) {
      if (mounted) setState(() => _saveError = 'Could not save right now. Check your connection and try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final pad = MediaQuery.paddingOf(context).bottom;
    final kb = MediaQuery.viewInsetsOf(context).bottom;
    return Scaffold(
      key: const Key('profile-setup-page'),
      backgroundColor: Colors.black,
      resizeToAvoidBottomInset: true,
      body: Stack(fit: StackFit.expand, children: [
        // A faint white light from the top: the black glass look.
        const IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0, -1.1),
                radius: 1.1,
                colors: [Color(0x1FFFFFFF), Color(0x00FFFFFF)],
              ),
            ),
          ),
        ),
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.fromLTRB(18, top + 12, 18, 20),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    _Hero(onBack: widget.editing ? () => Navigator.maybePop(context) : null, onPhoto: _pickPhoto),
                    const SizedBox(height: 18),
                    Text(
                      widget.editing ? 'Your details' : 'Set up your profile',
                      key: const Key('profile-title'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontSize: 28, height: 1.1, fontWeight: FontWeight.w800, letterSpacing: -0.6),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.editing ? 'Change your photo, name or phone number.' : 'Add your name and phone number so your rewards reach you.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Color(0xB3FFFFFF), fontSize: 14.5, height: 1.4),
                    ),
                    const SizedBox(height: 22),
                    _GlassBox(children: [
                      _Field(
                        key: const Key('profile-name'),
                        label: 'Full name',
                        error: _nameError,
                        child: TextField(
                          controller: _name,
                          style: _inputStyle,
                          cursorColor: Colors.white,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.next,
                          autocorrect: false,
                          autofillHints: const [AutofillHints.name],
                          scrollPadding: const EdgeInsets.only(bottom: 160),
                          onSubmitted: (_) => _phoneFocus.requestFocus(),
                          onChanged: (_) => setState(() {}),
                          decoration: _inputDecoration('Your name'),
                        ),
                      ),
                      const SizedBox(height: 10),
                      _Field(
                        key: const Key('profile-phone'),
                        label: 'Phone number',
                        error: _phoneError,
                        leading: _DialButton(key: const Key('profile-dial'), country: _dial, onTap: _pickDial),
                        child: TextField(
                          controller: _phone,
                          focusNode: _phoneFocus,
                          style: _inputStyle,
                          cursorColor: Colors.white,
                          keyboardType: TextInputType.phone,
                          textInputAction: TextInputAction.done,
                          autofillHints: const [AutofillHints.telephoneNumberNational],
                          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9 ]')), LengthLimitingTextInputFormatter(17)],
                          scrollPadding: const EdgeInsets.only(bottom: 160),
                          onSubmitted: (_) => _save(),
                          onChanged: (_) => setState(() {}),
                          decoration: _inputDecoration('Mobile number'),
                        ),
                      ),
                    ]),
                    const SizedBox(height: 12),
                    const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(Icons.lock_outline_rounded, size: 14, color: Color(0x8CFFFFFF)),
                      SizedBox(width: 6),
                      Flexible(child: Text('Your phone number stays private.', style: TextStyle(color: Color(0x8CFFFFFF), fontSize: 12.5))),
                    ]),
                  ]),
                ),
              ),
            ),
          ),
          Container(
            padding: EdgeInsets.fromLTRB(18, 12, 18, 10 + (kb > 0 ? 0 : pad)),
            decoration: const BoxDecoration(
              color: Color(0xE6000000),
              border: Border(top: BorderSide(color: Color(0x14FFFFFF))),
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  if (_saveError != null) Padding(padding: const EdgeInsets.only(bottom: 10), child: FieldError(_saveError!)),
                  PrimaryBar(key: const Key('profile-save'), label: widget.editing ? 'Save' : 'Continue', busy: _busy, onTap: _save),
                  if (widget.onSkip != null)
                    QuietAction(
                      key: const Key('profile-skip'),
                      label: 'Skip for now',
                      onTap: _busy
                          ? null
                          : () {
                              AppHaptics.selection();
                              widget.onSkip!();
                            },
                    ),
                ]),
              ),
            ),
          ),
        ]),
      ]),
    );
  }
}

const _inputStyle = TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600);

InputDecoration _inputDecoration(String hint) => InputDecoration(
      isDense: true,
      isCollapsed: true,
      border: InputBorder.none,
      contentPadding: const EdgeInsets.symmetric(vertical: 4),
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0x59FFFFFF), fontSize: 16, fontWeight: FontWeight.w500),
    );

/// The picture with the profile photo sitting on its lower edge and a small
/// camera button that opens the photo chooser.
class _Hero extends StatelessWidget {
  const _Hero({required this.onPhoto, this.onBack});
  final VoidCallback onPhoto;
  final VoidCallback? onBack;

  static const _avatar = 96.0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final h = (c.maxWidth * 0.56).clamp(150.0, 250.0);
      return SizedBox(
        height: h + _avatar / 2,
        child: Stack(children: [
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: h,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: Stack(fit: StackFit.expand, children: [
                Image.asset(kProfileSetupArt, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFF0A0A0A))),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x00000000), Color(0x33000000), Color(0xCC000000)],
                      stops: [0, .55, 1],
                    ),
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: const Color(0x24FFFFFF)),
                  ),
                ),
              ]),
            ),
          ),
          if (onBack != null)
            Positioned(top: 12, left: 12, child: AccountBackButton(onTap: onBack!)),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Center(
              child: SizedBox(
                width: _avatar + 8,
                height: _avatar,
                child: Stack(clipBehavior: Clip.none, children: [
                  Positioned(
                    left: 0,
                    top: 0,
                    child: UserAvatar(
                      key: const Key('profile-photo'),
                      size: _avatar,
                      onTap: onPhoto,
                      semanticLabel: 'Change profile photo',
                      border: Border.all(color: Colors.white, width: 3),
                      shadows: const [BoxShadow(color: Color(0x99000000), blurRadius: 18, offset: Offset(0, 8))],
                    ),
                  ),
                  Positioned(
                    right: 0,
                    bottom: 2,
                    child: Semantics(
                      button: true,
                      label: 'Change profile photo',
                      child: GestureDetector(
                        key: const Key('profile-photo-edit'),
                        behavior: HitTestBehavior.opaque,
                        onTap: onPhoto,
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.black, width: 2),
                          ),
                          child: const Icon(Icons.photo_camera_rounded, size: 17, color: Colors.black),
                        ),
                      ),
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ]),
      );
    });
  }
}

/// The frosted box the fields sit in.
class _GlassBox extends StatelessWidget {
  const _GlassBox({required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: const Color(0x24FFFFFF)),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0x1AFFFFFF), Color(0x0AFFFFFF), Color(0x05FFFFFF)],
        ),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
    );
  }
}

/// One field: a small grey label over the input, on a black row.
class _Field extends StatelessWidget {
  const _Field({super.key, required this.label, required this.child, this.leading, this.error});
  final String label;
  final Widget child;
  final Widget? leading;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final bad = error != null;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      Container(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
        decoration: BoxDecoration(
          color: const Color(0xB3000000),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: bad ? AccountColors.errorEdge : const Color(0x1FFFFFFF)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text(label, style: const TextStyle(color: Color(0x99FFFFFF), fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 0.2)),
          const SizedBox(height: 6),
          if (leading == null)
            child
          else
            Row(children: [
              leading!,
              Container(width: 1, height: 22, margin: const EdgeInsets.symmetric(horizontal: 12), color: const Color(0x33FFFFFF)),
              Expanded(child: child),
            ]),
        ]),
      ),
      if (bad) FieldError(error!),
    ]);
  }
}

/// The calling code ("+91") that opens the country list. Text only.
class _DialButton extends StatelessWidget {
  const _DialButton({super.key, required this.country, required this.onTap});
  final NwsbCountry? country;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Calling code',
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: const EdgeInsets.fromLTRB(10, 6, 4, 6),
          decoration: BoxDecoration(
            color: const Color(0x1AFFFFFF),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0x29FFFFFF)),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(country == null ? 'Code' : '+${country!.dial}', style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
            const Icon(Icons.expand_more_rounded, size: 18, color: Color(0xB3FFFFFF)),
          ]),
        ),
      ),
    );
  }
}

/// Sits between sign-in and the app: shows [CompleteProfilePage] when the
/// signed-in account is missing its details (unless snoozed), and attaches a
/// waiting referral code as soon as someone is signed in.
class ProfileSetupGate extends StatefulWidget {
  const ProfileSetupGate({super.key, required this.uid, required this.child});
  final String uid;
  final Widget child;

  /// Tests and builds without Firebase: skip the check entirely.
  static bool enabled = true;

  @override
  State<ProfileSetupGate> createState() => _ProfileSetupGateState();
}

class _ProfileSetupGateState extends State<ProfileSetupGate> {
  ProfileDetails? _details;
  bool _show = false;

  @override
  void initState() {
    super.initState();
    _check();
  }

  @override
  void didUpdateWidget(covariant ProfileSetupGate old) {
    super.didUpdateWidget(old);
    if (old.uid != widget.uid) _check();
  }

  Future<void> _check() async {
    if (!ProfileSetupGate.enabled) return;
    final uid = widget.uid;
    unawaited(ReferralCapture.instance.onSignedIn(uid));
    final d = await ProfileDetailsStore.instance.load(uid);
    if (!mounted || uid != widget.uid || d == null || !d.missing) return;
    if (await ProfileDetailsStore.instance.snoozed(uid)) return;
    if (!mounted) return;
    setState(() {
      _details = d;
      _show = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_show) return widget.child;
    return CompleteProfilePage(
      key: const Key('profile-setup-gate'),
      uid: widget.uid,
      initial: _details,
      onDone: () => setState(() => _show = false),
      onSkip: () async {
        await ProfileDetailsStore.instance.snooze(widget.uid);
        if (mounted) setState(() => _show = false);
      },
    );
  }
}

/// Profile → Your details: loads what is saved and opens the same page to edit.
class YourDetailsPage extends StatefulWidget {
  const YourDetailsPage({super.key, required this.uid});
  final String uid;

  static Future<void> open(BuildContext context, String uid) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => YourDetailsPage(uid: uid)));

  @override
  State<YourDetailsPage> createState() => _YourDetailsPageState();
}

class _YourDetailsPageState extends State<YourDetailsPage> {
  ProfileDetails? _d;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    ProfileDetailsStore.instance.load(widget.uid).then((d) {
      if (mounted) {
        setState(() {
          _d = d;
          _loaded = true;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(child: SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))),
      );
    }
    return CompleteProfilePage(
      uid: widget.uid,
      initial: _d,
      editing: true,
      onDone: () {
        showAccountToast(context, 'Your details are saved.');
        Navigator.maybePop(context);
      },
    );
  }
}
