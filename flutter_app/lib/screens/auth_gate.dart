/// Native Flutter authentication gate with the same phone-and-film Welcome
/// composition used by the WebView login screen.
library;

import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/earn_wallet.dart';
import '../data/auth_errors.dart';
import '../data/firebase.dart';
import '../data/remember_me.dart';
import '../data/phone_notifications.dart';
import '../features/account/referral_capture.dart';
import 'package:flutter_thinking_orbs/flutter_thinking_orbs.dart';
import '../widgets/app_thinking_loader.dart';
import '../widgets/login_stage.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key, required this.child, this.authStates, this.onSignedIn});
  final Widget child;

  /// Test seam: the auth state stream to follow instead of
  /// FirebaseAuth.instance.authStateChanges() (implies Firebase is ready).
  @visibleForTesting
  final Stream<User?>? authStates;

  /// Test seam: what runs once per signed-in uid (default: daily login reward).
  @visibleForTesting
  final void Function(String uid)? onSignedIn;

  static final reopen = ValueNotifier<int>(0);

  static void askForAccount() {
    reopen.value++;
  }

  /// Cold start used to sign the account out when "Remember me" was off.
  /// A stale "off" from older builds, and the box staying unticked, made
  /// every relaunch ask for login again. The session now stays until the
  /// person taps Sign out.
  static Future<void> forgetUnremembered() async {
    try {
      await RememberMe.read();
    } catch (e) {
      debugPrint('NowssB remember-me: $e');
    }
  }

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _phone = TextEditingController();
  static const _googleWebClientId =
      '1024709686012-h1h9glk84uti9cbqpht5d09igdqb8pgu.apps.googleusercontent.com';
  final _google = GoogleSignIn(
    scopes: const ['email'],
    serverClientId: _googleWebClientId,
  );

  bool _busy = false;
  bool _createAccount = false;
  bool _guest = false;
  bool _remember = true;
  bool _obscure = true;
  String? _rewardedUid;
  String? _referralUid;
  String? _error;
  String? _notice;
  String? _verificationId;
  int? _resendToken;
  // The number the current code was sent to; editing the number drops it.
  String? _codeFor;
  static const _guestKey = 'nwsb.guestSession';

  /// One subscription for the life of the gate. Building a new
  /// authStateChanges() stream on every rebuild re-subscribed the
  /// StreamBuilder, which dropped back to the "Preparing…" loader each time
  /// the gate rebuilt (Remember-me load, busy flag, guest exit).
  late final Stream<User?>? _authStates = widget.authStates ??
      (NwsbFirebase.ready ? FirebaseAuth.instance.authStateChanges() : null);

  @override
  void initState() {
    super.initState();
    AuthGate.reopen.addListener(_leaveGuest);
    _email.addListener(_numberChanged);
    _loadRemember();
  }

  /// A code is only good for the number it was sent to. Changing the number
  /// goes back to "Send code" (and is the way to change number).
  void _numberChanged() {
    if (_verificationId == null || _email.text.trim() == _codeFor) return;
    setState(() {
      _verificationId = null;
      _resendToken = null;
      _codeFor = null;
      _notice = null;
      _password.clear();
    });
  }

  Future<void> _loadRemember() async {
    final prefs = await SharedPreferences.getInstance();
    final remember = await RememberMe.read(prefs);
    final guest = prefs.getBool(_guestKey) ?? false;
    if (!mounted) return;
    setState(() {
      _remember = remember;
      // Exploring without an account should survive closing the app.
      // Sign out clears this flag, so that still returns to the login screen.
      if (guest) _guest = true;
    });
  }

  Future<void> _saveRemember() => RememberMe.write(_remember);

  void _leaveGuest() {
    if (mounted) setState(() => _guest = false);
    unawaited(SharedPreferences.getInstance().then((p) => p.setBool(_guestKey, false)));
  }

  @override
  void dispose() {
    AuthGate.reopen.removeListener(_leaveGuest);
    _email.removeListener(_numberChanged);
    _email.dispose();
    _password.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action, {Duration? timeout = const Duration(seconds: 30)}) async {
    if (_busy) return;
    await _saveRemember();
    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });
    try {
      final pending = action();
      await (timeout == null
          ? pending
          : pending.timeout(
              timeout,
              onTimeout: () => throw const _AuthMessage(
                'Sign-in is taking too long. Check your connection and try again.',
              ),
            ));
      if (FirebaseAuth.instance.currentUser != null) {
        PhoneNotifications.instance.armSession();
      }
    } on _AuthMessage catch (error) {
      if (mounted) setState(() => _error = error.message);
    } on FirebaseAuthException catch (error) {
      if (mounted) setState(() => _error = _friendlyAuthError(error));
    } catch (error) {
      if (mounted) {
        setState(() => _error = _friendlyAuthError(error));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _googleLogin() => _run(() async {
        if (!NwsbFirebase.ready) {
          throw const _AuthMessage(
            'Google sign-in is unavailable. Use email or continue as a guest.',
          );
        }
        try {
          // Drop the cached Google account so the chooser is shown every time.
          // disconnect() is not used here: it revokes the grant over the
          // network and was the wait before the account picker appeared.
          try {
            await _google.signOut();
          } catch (_) {}
          final account = await _google.signIn();
          if (account == null) return;
          final credentials = await account.authentication.timeout(
            const Duration(seconds: 30),
            onTimeout: () => throw const _AuthMessage(
              'Sign-in is taking too long. Check your connection and try again.',
            ),
          );
          if (credentials.idToken == null && credentials.accessToken == null) {
            throw const _AuthMessage(
              'Google sign-in did not finish. Try again.',
            );
          }
          await FirebaseAuth.instance.signInWithCredential(
            GoogleAuthProvider.credential(
              accessToken: credentials.accessToken,
              idToken: credentials.idToken,
            ),
          ).timeout(
            const Duration(seconds: 30),
            onTimeout: () => throw const _AuthMessage(
              'Sign-in is taking too long. Check your connection and try again.',
            ),
          );
        } on PlatformException catch (error) {
          if (!isGoogleConfigError(error)) rethrow;
          // The plugin path fails when this APK's certificate is not the one
          // Firebase has. The provider flow uses the same project and still
          // completes when that client can sign in through the browser.
          final provider = GoogleAuthProvider()..addScope('email');
          await FirebaseAuth.instance.signInWithProvider(provider);
        }
      }, timeout: null);

  Future<void> _emailLogin() => _run(() async {
        if (!NwsbFirebase.ready) {
          throw const _AuthMessage(
            'Email sign-in is unavailable. Try again later.',
          );
        }
        final email = _email.text.trim();
        final password = _password.text;
        if (email.isEmpty || password.length < 6) {
          throw const _AuthMessage(
            'Enter a valid email and a password of at least 6 characters.',
          );
        }
        if (_createAccount) {
          await FirebaseAuth.instance.createUserWithEmailAndPassword(
            email: email,
            password: password,
          );
        } else {
          await FirebaseAuth.instance.signInWithEmailAndPassword(
            email: email,
            password: password,
          );
        }
      });

  Future<void> _sendPhoneCode() => _run(() async {
        if (!NwsbFirebase.ready) {
          throw const _AuthMessage(
            'Phone sign-in is unavailable. Try again later.',
          );
        }
        final phone = _phone.text.trim();
        if (!RegExp(r'^\+\d{8,15}$').hasMatch(phone)) {
          throw const _AuthMessage(
            'Use the full phone number with country code, for example +919876543210.',
          );
        }
        await FirebaseAuth.instance.verifyPhoneNumber(
          phoneNumber: phone,
          forceResendingToken: _resendToken,
          verificationCompleted: (credential) async {
            try {
              await FirebaseAuth.instance.signInWithCredential(credential);
            } catch (error) {
              if (mounted) setState(() => _error = _friendlyAuthError(error));
            }
          },
          verificationFailed: (error) {
            if (mounted) setState(() => _error = _friendlyAuthError(error));
          },
          codeSent: (verificationId, resendToken) {
            if (!mounted || _email.text.trim() != phone) return;
            setState(() {
              _verificationId = verificationId;
              _codeFor = phone;
              _resendToken = resendToken;
              _error = null;
              _password.clear();
              _notice = 'Code sent. Enter it and tap Verify.';
            });
          },
          codeAutoRetrievalTimeout: (verificationId) {
            if (_codeFor == phone) _verificationId = verificationId;
          },
        );
      });

  Future<void> _verifyPhoneCode() => _run(() async {
        final verificationId = _verificationId;
        final code = _password.text.trim();
        if (verificationId == null) {
          throw const _AuthMessage('Request a verification code first.');
        }
        if (code.length < 4) {
          throw const _AuthMessage('Enter the verification code from SMS.');
        }
        final credential = PhoneAuthProvider.credential(
          verificationId: verificationId,
          smsCode: code,
        );
        await FirebaseAuth.instance.signInWithCredential(credential);
      });

  String _friendlyAuthError(Object error) {
    final code = error is FirebaseAuthException ? error.code : '';
    if (error is PlatformException) {
      // GoogleSignIn reports Android OAuth misconfiguration as the opaque
      // platform error `sign_in_failed` (usually status 10/12500). It is not
      // a connectivity failure and the old generic copy sent users in the
      // wrong direction on every device.
      if (isGoogleConfigError(error)) return googleConfigMessage(error);
      return error.message ?? 'Google sign-in could not be completed.';
    }
    switch (code) {
      case 'network-request-failed':
        return 'No network connection is available. Reconnect and try again.';
      case 'invalid-credential':
        return 'The sign-in details are not valid. Check them and try again.';
      case 'wrong-password':
        return 'Wrong password. Try again or create an account.';
      case 'user-not-found':
        return 'No account was found for this email.';
      case 'email-already-in-use':
        return 'This email is already registered. Sign in instead.';
      case 'weak-password':
        return 'Password must be at least 6 characters.';
      case 'invalid-phone-number':
        return 'Enter a valid phone number with its country code.';
      case 'too-many-requests':
        return 'Too many attempts. Wait a little and try again.';
      case 'operation-not-allowed':
        return 'This sign-in method is unavailable.';
      case 'app-not-authorized':
      case 'invalid-api-key':
        return 'Sign-in is unavailable. Try again later.';
      case 'captcha-check-failed':
        return 'The security check failed. Make sure your network and device services are available.';
      case 'quota-exceeded':
        return 'SMS sign-in is temporarily unavailable. Try email sign-in instead.';
      default:
        if (error is _AuthMessage) return error.message;
        if (error is FirebaseAuthException) {
          return error.message ?? 'Sign-in could not be completed.';
        }
        return 'Sign-in could not be completed. Check your connection and try again.';
    }
  }

  Future<void> _submit() async {
    final raw = _email.text.trim();
    if (!raw.contains('@') && _verificationId != null && raw == _codeFor) {
      await _verifyPhoneCode();
      return;
    }
    if (raw.contains('@')) {
      await _emailLogin();
      return;
    }
    _phone.text = raw;
    await _sendPhoneCode();
  }

  Future<void> _appleLogin() => _run(() async {
        if (!NwsbFirebase.ready) {
          throw const _AuthMessage(
            'Apple sign-in is unavailable.',
          );
        }
        final provider = AppleAuthProvider()
          ..addScope('email')
          ..addScope('name');
        await FirebaseAuth.instance.signInWithProvider(provider);
      });

  Future<void> _forgot() => _run(() async {
        if (!NwsbFirebase.ready) {
          throw const _AuthMessage(
            'Password reset is unavailable. Try again later.',
          );
        }
        final email = _email.text.trim();
        if (!email.contains('@')) {
          throw const _AuthMessage('Enter the email on your account.');
        }
        await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
        if (mounted) {
          setState(() => _notice = 'Reset link sent. Check your email.');
        }
      });

  /// Android back on the sign-in screen steps back inside it first: out of
  /// "create account", or from the code step back to the number, before the
  /// system is allowed to leave the app.
  bool get _hasInnerStep =>
      !_busy && (_createAccount || _verificationId != null);

  void _innerBack() => setState(() {
        if (_verificationId != null) {
          _verificationId = null;
          _codeFor = null;
        } else {
          _createAccount = false;
        }
        _error = null;
        _notice = null;
      });

  Widget _buildAuthScreen({String? unavailable}) {
    return PopScope(
      canPop: !_hasInnerStep,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _hasInnerStep) _innerBack();
      },
      child: _authScaffold(unavailable: unavailable),
    );
  }

  Widget _authScaffold({String? unavailable}) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F1EC),
      resizeToAvoidBottomInset: true,
      body: LoginStage(
        id: _email,
        secret: _password,
        busy: _busy,
        obscure: _obscure,
        remember: _remember,
        createAccount: _createAccount,
        codeSent: _verificationId != null && !_email.text.contains('@'),
        error: _error ?? unavailable,
        notice: _notice,
        onSubmit: _submit,
        onGoogle: _googleLogin,
        onApple: _appleLogin,
        onForgot: _forgot,
        onToggleCreate: () => setState(() {
          _createAccount = !_createAccount;
          _error = null;
          _notice = null;
        }),
        onToggleObscure: () => setState(() => _obscure = !_obscure),
        onToggleRemember: () {
          setState(() => _remember = !_remember);
          unawaited(_saveRemember());
        },
        onExplore: _busy
            ? null
            : () async {
                final prefs = await SharedPreferences.getInstance();
                await prefs.setBool(_guestKey, true);
                if (mounted) setState(() => _guest = true);
              },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_guest) return widget.child;
    final authStates = _authStates;
    if (authStates == null) {
      return _buildAuthScreen(
        unavailable:
            'You can still explore without an account.',
      );
    }
    return StreamBuilder<User?>(
      stream: authStates,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: Color(0xFFF3F1EC),
            body: Center(
              child: AppThinkingLoader(
                  label: 'Preparing…', state: OrbState.composing),
            ),
          );
        }
        if (snapshot.hasData) {
          final uid = snapshot.data?.uid;
          if (uid != null && _rewardedUid != uid) {
            _rewardedUid = uid;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              final hook = widget.onSignedIn;
              if (hook != null) {
                hook(uid);
              } else {
                EarnWallet.instance.onSignedIn();
              }
            });
          }
          // Straight into the app after login. The profile / Earn details
          // are asked on the first NowssB Earn open instead (EarnRegisterGate).
          if (uid != null && widget.authStates == null && _referralUid != uid) {
            _referralUid = uid;
            unawaited(ReferralCapture.instance.onSignedIn(uid));
          }
          return widget.child;
        }
        return _buildAuthScreen();
      },
    );
  }
}


class _AuthMessage implements Exception {
  const _AuthMessage(this.message);
  final String message;
  @override
  String toString() => message;
}
