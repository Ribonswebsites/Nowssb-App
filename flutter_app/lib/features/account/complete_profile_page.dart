/// Set up your profile — shown after the first sign-up, and once to
/// accounts that still miss their details. Only what is needed: a photo,
/// the name and the phone number with its calling code. The country is
/// taken from the calling code. A friend's code from a link is attached on
/// its own; a typed one goes in Earn → Invite friends.
library;

import 'package:nowssb/widgets/nowssb_icon.dart';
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
import 'setup_kit.dart';
import 'earn_setup_page.dart';

class CompleteProfilePage extends StatefulWidget {
  const CompleteProfilePage({super.key, required this.uid, this.initial, this.onDone, this.onSkip, this.onSaved, this.editing = false});

  final String uid;
  final ProfileDetails? initial;

  /// Called after a successful save (the gate lets the app through).
  final VoidCallback? onDone;

  /// The details just saved (the gate uses the country for the Earn step).
  final ValueChanged<ProfileDetails>? onSaved;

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
      widget.onSaved?.call(details);
      widget.onDone?.call();
    } catch (_) {
      if (mounted) setState(() => _saveError = 'Could not save right now. Check your connection and try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SetupScaffold(
      key: const Key('profile-setup-page'),
      titleKey: const Key('profile-title'),
      actionKey: const Key('profile-save'),
      skipKey: const Key('profile-skip'),
      hero: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SetupBanner(
          key: const Key('profile-title'),
          top: widget.editing ? 'Your' : 'Set up',
          bottom: widget.editing ? 'details' : 'your profile',
          word: 'PROFILE',
          onBack: widget.editing ? () => Navigator.maybePop(context) : null,
        ),
        const SizedBox(height: 18),
        Center(child: _PhotoButton(onTap: _pickPhoto)),
      ]),
      sentence: widget.editing ? 'Change your photo, name or phone number.' : 'Add your name and phone number so your rewards reach you.',
      note: 'Your phone number stays private.',
      error: _saveError,
      actionLabel: widget.editing ? 'Save' : 'Continue',
      busy: _busy,
      onAction: _save,
      onSkip: widget.onSkip,
      children: [
        SetupField(
          key: const Key('profile-name'),
          label: 'Full name',
          error: _nameError,
          child: TextField(
            controller: _name,
            style: setupInputStyle,
            cursorColor: Colors.white,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            autocorrect: false,
            autofillHints: const [AutofillHints.name],
            scrollPadding: const EdgeInsets.only(bottom: 160),
            onSubmitted: (_) => _phoneFocus.requestFocus(),
            onChanged: (_) => setState(() {}),
            decoration: setupInputDecoration('Your name'),
          ),
        ),
        SetupField(
          key: const Key('profile-phone'),
          label: 'Phone number',
          error: _phoneError,
          leading: SetupDialButton(key: const Key('profile-dial'), country: _dial, onTap: _pickDial),
          child: TextField(
            controller: _phone,
            focusNode: _phoneFocus,
            style: setupInputStyle,
            cursorColor: Colors.white,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.telephoneNumberNational],
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9 ]')), LengthLimitingTextInputFormatter(17)],
            scrollPadding: const EdgeInsets.only(bottom: 160),
            onSubmitted: (_) => _save(),
            onChanged: (_) => setState(() {}),
            decoration: setupInputDecoration('Mobile number'),
          ),
        ),
      ],
    );
  }
}

/// The profile photo under the banner, with a small camera button; both
/// open the photo chooser.
class _PhotoButton extends StatelessWidget {
  const _PhotoButton({required this.onTap});
  final VoidCallback onTap;
  static const _size = 96.0;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: _size + 8,
      height: _size,
      child: Stack(clipBehavior: Clip.none, children: [
        Positioned(
          left: 0,
          top: 0,
          child: UserAvatar(
            key: const Key('profile-photo'),
            size: _size,
            onTap: onTap,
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
              onTap: onTap,
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: Colors.black, width: 2)),
                child: const IconlyIcon(Icons.photo_camera_rounded, size: 17, color: Colors.black),
              ),
            ),
          ),
        ),
      ]),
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

enum _GateStep { none, profile, earnCheck, earn }

class _ProfileSetupGateState extends State<ProfileSetupGate> {
  ProfileDetails? _details;
  ProfileDetails? _saved;
  EarnSetupNeeds? _needs;
  var _step = _GateStep.none;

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
      _step = _GateStep.profile;
    });
  }

  /// After the profile step: Set up NowssB Earn when the account still
  /// needs anything for it.
  Future<void> _toEarn() async {
    final uid = widget.uid;
    setState(() => _step = _GateStep.earnCheck);
    final country = (_saved?.country ?? '').isNotEmpty ? _saved!.country : (_details?.country ?? '');
    final needs = await EarnSetupNeeds.load(uid, country: country);
    if (!mounted || uid != widget.uid) return;
    setState(() {
      _needs = needs;
      _step = needs == null ? _GateStep.none : _GateStep.earn;
    });
  }

  @override
  Widget build(BuildContext context) {
    switch (_step) {
      case _GateStep.none:
        return widget.child;
      case _GateStep.earnCheck:
        return const Scaffold(
          key: Key('earn-setup-loading'),
          backgroundColor: Colors.black,
          body: Center(child: SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))),
        );
      case _GateStep.earn:
        return EarnSetupFlow(
          key: const Key('earn-setup-gate'),
          uid: widget.uid,
          needs: _needs!,
          name: _saved?.name ?? _details?.name ?? '',
          onFinish: () => setState(() => _step = _GateStep.none),
        );
      case _GateStep.profile:
        return CompleteProfilePage(
          key: const Key('profile-setup-gate'),
          uid: widget.uid,
          initial: _details,
          onSaved: (d) => _saved = d,
          onDone: _toEarn,
          onSkip: () async {
            await ProfileDetailsStore.instance.snooze(widget.uid);
            if (mounted) await _toEarn();
          },
        );
    }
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
