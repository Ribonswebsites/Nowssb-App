/// NowssB login, in the same language as the rest of the app.
///
/// A warm paper canvas, several moving orbs, and the form in milky liquid
/// glass. The wordmark is the same animated NowssB as the home header.
/// Inputs and callbacks are unchanged, so email, phone code, Google, Apple,
/// create account, forgot password, remember me and guest all keep working.
library;

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:video_player/video_player.dart';

import 'package:nowssb/widgets/nowssb_icon.dart';
import 'package:nowssb/widgets/nowssb_logo.dart';
import 'package:nowssb/data/settings.dart';
import 'package:nowssb/theme/grove.dart';

const _paper = Color(0xFFF3F1EC);
const _ink = Color(0xFF1C1C1C);
const _muted = Color(0xFF6E6A64);

class LoginStage extends StatelessWidget {
  const LoginStage({
    super.key,
    required this.id,
    required this.secret,
    required this.busy,
    required this.obscure,
    required this.remember,
    required this.createAccount,
    required this.codeSent,
    required this.onSubmit,
    required this.onGoogle,
    required this.onApple,
    required this.onForgot,
    required this.onToggleCreate,
    required this.onToggleObscure,
    required this.onToggleRemember,
    this.onExplore,
    this.onClose,
    this.error,
    this.notice,
  });

  final TextEditingController id;
  final TextEditingController secret;
  final bool busy;
  final bool obscure;
  final bool remember;
  final bool createAccount;
  final bool codeSent;
  final String? error;
  final String? notice;
  final VoidCallback onSubmit;
  final VoidCallback onGoogle;
  final VoidCallback onApple;
  final VoidCallback onForgot;
  final VoidCallback onToggleCreate;
  final VoidCallback onToggleObscure;
  final VoidCallback onToggleRemember;
  final VoidCallback? onExplore;
  final VoidCallback? onClose;

  String get _headline {
    if (codeSent) return 'Check your messages';
    return createAccount ? 'Create your account' : 'Welcome back';
  }

  String get _subtitle {
    if (codeSent) return 'Enter the code we sent to your phone.';
    return createAccount
        ? 'Save your words and keep your practice in one place.'
        : 'Sign in to continue your practice.';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Settings.instance,
      builder: (context, _) {
        if (MediaQuery.sizeOf(context).shortestSide >= 600) return _tablet(context);
        return _phone(context);
      },
    );
  }

  Widget _phone(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final compact = size.height < 740;
    return ColoredBox(
      color: groveOn ? const Color(0xFFF7F6F2) : _paper,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const _Wash(),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, box) {
                return SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: EdgeInsets.fromLTRB(18, 8, 18, compact ? 16 : 24),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: math.max(0, box.maxHeight - 8 - (compact ? 16 : 24)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(
                          height: 44,
                          child: onClose == null
                              ? null
                              : Align(
                                  alignment: Alignment.centerLeft,
                                  child: _CloseDisc(onTap: busy ? null : onClose),
                                ),
                        ),
                        SizedBox(height: compact ? 8 : 18),
                        _Brand(orb: compact ? 108 : 132, word: compact ? 32 : 40),
                        SizedBox(height: compact ? 18 : 28),
                        Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 460),
                            child: _card(compact: compact),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _tablet(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return size.width > size.height ? _tabletLandscape(context) : _tabletPortrait(context);
  }

  Widget _tabletLandscape(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    final size = MediaQuery.sizeOf(context);
    final half = size.width / 2;
    return ColoredBox(
      key: const ValueKey('login-tablet'),
      color: groveOn ? const Color(0xFFF7F6F2) : _paper,
      child: Row(
        children: [
          SizedBox(
            key: const ValueKey('login-tablet-film'),
            width: half,
            height: size.height,
            child: Stack(
              fit: StackFit.expand,
              children: [
                const _Wash(grand: true),
                Center(
                  child: Padding(
                    padding: EdgeInsets.only(top: pad.top, bottom: pad.bottom),
                    child: _Brand(
                      orb: math.min(240, size.height * 0.32),
                      word: 56,
                      tagline: true,
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            key: const ValueKey('login-tablet-form'),
            width: half,
            height: size.height,
            child: Padding(
              padding: EdgeInsets.fromLTRB(32, pad.top + 24, pad.right + 32, pad.bottom + 24),
              child: Center(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (onClose != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: _CloseDisc(onTap: busy ? null : onClose),
                          ),
                        ),
                      SizedBox(
                        width: math.min(480, half - 64),
                        child: _card(compact: size.height < 720),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tabletPortrait(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    final size = MediaQuery.sizeOf(context);
    final formW = math.min(520.0, size.width - 64);
    return ColoredBox(
      key: const ValueKey('login-tablet'),
      color: groveOn ? const Color(0xFFF7F6F2) : _paper,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const _Wash(grand: true),
          Column(
            children: [
              Expanded(
                child: SizedBox.expand(
                  key: const ValueKey('login-tablet-film'),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Center(
                        child: Padding(
                          padding: EdgeInsets.only(top: pad.top),
                          child: LayoutBuilder(
                            builder: (context, box) {
                              final orb = math.min(200.0, box.maxHeight * 0.42);
                              return _Brand(
                                orb: math.max(72, orb),
                                word: 46,
                                tagline: box.maxHeight > 300,
                              );
                            },
                          ),
                        ),
                      ),
                      if (onClose != null)
                        Positioned(
                          top: pad.top + 12,
                          left: 20,
                          child: _CloseDisc(onTap: busy ? null : onClose),
                        ),
                    ],
                  ),
                ),
              ),
              SizedBox(
                key: const ValueKey('login-tablet-form'),
                width: size.width,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(32, 8, 32, math.max(24, pad.bottom + 16)),
                  child: Center(
                    child: SizedBox(width: formW, child: _card(compact: false)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _card({required bool compact}) {
    final gap = compact ? 10.0 : 12.0;
    return ClipRRect(
      borderRadius: BorderRadius.circular(32),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
        child: Container(
          padding: EdgeInsets.fromLTRB(compact ? 18 : 22, compact ? 18 : 24, compact ? 18 : 22, compact ? 16 : 20),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.66),
            borderRadius: BorderRadius.circular(32),
            border: Border.all(color: Colors.white.withValues(alpha: 0.88)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!codeSent) ...[
                _ModeToggle(createAccount: createAccount, onTap: busy ? null : onToggleCreate),
                SizedBox(height: compact ? 16 : 20),
              ],
              Text(
                _headline,
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(color: _ink, fontSize: compact ? 24 : 28, fontWeight: FontWeight.w300, letterSpacing: -0.6, height: 1.1),
              ),
              const SizedBox(height: 6),
              Text(
                _subtitle,
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(color: _muted, fontSize: 13.5, height: 1.35),
              ),
              SizedBox(height: compact ? 16 : 20),
              _Field(
                controller: id,
                hint: 'Email or phone number',
                icon: Icons.mail_outline,
                keyboard: TextInputType.emailAddress,
              ),
              SizedBox(height: gap),
              _Field(
                controller: secret,
                hint: codeSent ? 'SMS code' : 'Password',
                onSubmitted: busy ? null : onSubmit,
                icon: codeSent ? Icons.sms_outlined : Icons.lock_outline,
                obscure: codeSent ? false : obscure,
                keyboard: codeSent ? TextInputType.number : TextInputType.visiblePassword,
                suffix: codeSent
                    ? null
                    : IconButton(
                        tooltip: obscure ? 'Show password' : 'Hide password',
                        onPressed: onToggleObscure,
                        icon: IconlyIcon(
                          obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                          color: _muted,
                          size: 20,
                        ),
                      ),
              ),
              SizedBox(height: compact ? 10 : 14),
              Row(
                children: [
                  Flexible(
                    child: GestureDetector(
                      onTap: busy ? null : onToggleRemember,
                      behavior: HitTestBehavior.opaque,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _RememberMark(on: remember),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              'Remember me',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.outfit(color: _ink, fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Flexible(
                    child: GestureDetector(
                      onTap: busy ? null : onForgot,
                      behavior: HitTestBehavior.opaque,
                      child: Text(
                        'Forgot password?',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.right,
                        style: GoogleFonts.outfit(color: _ink, fontSize: 13, fontWeight: FontWeight.w500),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: compact ? 14 : 18),
              _BlackPill(
                onTap: busy ? null : onSubmit,
                child: busy
                    ? Text(
                        'Loading please wait',
                        key: const ValueKey('login-busy-label'),
                        textAlign: TextAlign.center,
                        style: GoogleFonts.outfit(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w500),
                      )
                    : Text(
                        codeSent ? 'Verify' : (createAccount ? 'Sign Up' : 'Log In'),
                        style: GoogleFonts.outfit(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w500),
                      ),
              ),
              if (error != null) ...[
                const SizedBox(height: 12),
                _MessageBanner(text: error!, error: true),
              ],
              if (notice != null) ...[
                const SizedBox(height: 12),
                _MessageBanner(text: notice!, error: false),
              ],
              SizedBox(height: compact ? 16 : 18),
              Row(
                children: [
                  const Expanded(child: Divider(color: Color(0x22000000), height: 1)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text('or continue with', style: GoogleFonts.outfit(color: _muted, fontSize: 12)),
                  ),
                  const Expanded(child: Divider(color: Color(0x22000000), height: 1)),
                ],
              ),
              SizedBox(height: gap),
              Row(
                children: [
                  Expanded(
                    child: _GhostPill(
                      onTap: busy ? null : onGoogle,
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _GoogleMark(),
                          SizedBox(width: 8),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text('Continue with Google', maxLines: 1, style: TextStyle(color: _ink, fontSize: 12.5, fontWeight: FontWeight.w500)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _GhostPill(
                      onTap: busy ? null : onApple,
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconlyIcon(Icons.apple, color: _ink, size: 18),
                          SizedBox(width: 6),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text('Continue with Apple', maxLines: 1, style: TextStyle(color: _ink, fontSize: 12.5, fontWeight: FontWeight.w500)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: compact ? 14 : 16),
              GestureDetector(
                onTap: busy ? null : onToggleCreate,
                behavior: HitTestBehavior.opaque,
                child: Text.rich(
                  TextSpan(
                    style: GoogleFonts.outfit(color: _muted, fontSize: 13),
                    children: [
                      TextSpan(text: createAccount ? 'Already have an account?  ' : "Don't have an account?  "),
                      TextSpan(
                        text: createAccount ? 'Log In' : 'Sign Up',
                        style: const TextStyle(color: _ink, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              if (onExplore != null) ...[
                const SizedBox(height: 10),
                GestureDetector(
                  onTap: busy ? null : onExplore,
                  behavior: HitTestBehavior.opaque,
                  child: Text(
                    'Explore without account',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.outfit(
                      color: _muted,
                      fontSize: 12.5,
                      decoration: TextDecoration.underline,
                      decorationColor: const Color(0x556E6A64),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Wash extends StatefulWidget {
  const _Wash({this.grand = false});
  final bool grand;

  @override
  State<_Wash> createState() => _WashState();
}

class _WashState extends State<_Wash> with SingleTickerProviderStateMixin {
  late final AnimationController _drift;

  @override
  void initState() {
    super.initState();
    _drift = AnimationController(vsync: this, duration: const Duration(seconds: 16))..repeat();
  }

  @override
  void dispose() {
    _drift.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final g = widget.grand;
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _drift,
        builder: (context, _) {
          final t = _drift.value * math.pi * 2;
          Widget orb(double phase, double? left, double? right, double? top, double? bottom, double size, String still, String loop) {
            final dx = math.sin(t + phase) * (g ? 16 : 12);
            final dy = math.cos(t * 0.85 + phase) * (g ? 12 : 9);
            return Positioned(
              left: left == null ? null : left + dx,
              right: right == null ? null : right - dx,
              top: top == null ? null : top + dy,
              bottom: bottom == null ? null : bottom - dy,
              child: _MovingOrb(still: still, loop: loop, size: size),
            );
          }

          return Stack(
            fit: StackFit.expand,
            clipBehavior: Clip.none,
            children: [
              ColoredBox(color: groveOn ? const Color(0xFFF7F6F2) : _paper),
              if (groveOn) const Positioned.fill(child: SculptTreeBackdrop()),
              if (groveOn) ...[
                Positioned(left: g ? -20 : -36, top: g ? 24 : -8, child: GrovePlant(asset: kGroveMonstera, size: g ? 220 : 168)),
                Positioned(right: g ? -10 : -28, top: g ? 100 : 72, child: GrovePlant(asset: kGroveEucalyptus, size: g ? 160 : 124)),
                Positioned(left: g ? 28 : -8, bottom: g ? -20 : -28, child: GrovePlant(asset: kGroveAloe, size: g ? 190 : 146)),
                Positioned(right: g ? 70 : 28, bottom: g ? 70 : 36, child: GrovePlant(asset: kGroveSilver, size: g ? 110 : 86)),
                Positioned(left: g ? 170 : 112, top: g ? 150 : 118, child: GrovePlant(asset: kGroveMaidenhair, size: g ? 78 : 62)),
              ] else ...[
              orb(0, g ? -50 : -80, null, g ? 20 : -40, null, g ? 300 : 240, 'assets/player_entry/orb_calm.png', 'assets/player_entry/orb_calm_loop.mp4'),
              orb(1.6, null, g ? -30 : -90, g ? 90 : 60, null, g ? 210 : 168, 'assets/player_entry/orb_clarity.png', 'assets/player_entry/orb_clarity_loop.mp4'),
              orb(3.1, g ? 40 : -30, null, null, g ? -50 : -70, g ? 250 : 190, 'assets/images/earn_orb_amber.jpg', 'assets/player_entry/orb_amber_core_loop.mp4'),
              orb(4.4, null, g ? 80 : 36, null, g ? 80 : 40, g ? 120 : 92, 'assets/player_entry/orb_evening.png', 'assets/player/sotto_listening_orb_loop.mp4'),
              orb(5.2, g ? 160 : 108, null, g ? 150 : 118, null, g ? 78 : 64, 'assets/images/update_orb_lavender.png', 'assets/player_entry/orb_evening_loop.mp4'),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _MovingOrb extends StatelessWidget {
  const _MovingOrb({required this.still, required this.loop, required this.size});
  final String still;
  final String loop;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ClipOval(
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(still, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFFE7E2DA))),
            _OrbFilm(asset: loop),
          ],
        ),
      ),
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand({required this.orb, required this.word, this.tagline = false});
  final double orb;
  final double word;
  final bool tagline;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _HeroOrb(size: orb),
        SizedBox(height: orb * 0.08),
        NowssBLogo(height: word * 0.95, color: _ink),
        if (tagline) ...[
          const SizedBox(height: 10),
          Text(
            'LISTEN   ·   REPEAT   ·   AWAKEN',
            style: GoogleFonts.outfit(color: _muted, fontSize: 12, letterSpacing: 1.6, fontWeight: FontWeight.w500),
          ),
        ],
      ],
    );
  }
}

class _HeroOrb extends StatelessWidget {
  const _HeroOrb({required this.size});
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: groveOn
          ? null
          : BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(color: Colors.black.withValues(alpha: 0.16), blurRadius: 28, offset: const Offset(0, 12)),
              ],
            ),
      child: groveOn
          ? GrovePlant(asset: kGroveMonstera, size: size)
          : ClipOval(
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              'assets/player_entry/orb_evening.png',
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFFE7E2DA)),
            ),
            const _OrbFilm(asset: 'assets/player_entry/orb_evening_loop.mp4'),
          ],
        ),
      ),
    );
  }
}

/// Still frame stays until a loop frame exists. Tests never start a decoder.
class _OrbFilm extends StatefulWidget {
  const _OrbFilm({required this.asset});
  final String asset;

  @override
  State<_OrbFilm> createState() => _OrbFilmState();
}

class _OrbFilmState extends State<_OrbFilm> {
  VideoPlayerController? _controller;
  var _ready = false;

  @override
  void initState() {
    super.initState();
    final inTest = WidgetsBinding.instance.runtimeType.toString().contains('TestWidgetsFlutterBinding');
    if (!inTest) unawaited(_init());
  }

  Future<void> _init() async {
    VideoPlayerController? c;
    try {
      c = VideoPlayerController.asset(widget.asset, videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true));
      await c.initialize();
      await c.setVolume(0);
      await c.setLooping(true);
      await c.play();
      if (!mounted) {
        await c.dispose();
        return;
      }
      setState(() {
        _controller = c;
        _ready = true;
      });
    } catch (_) {
      try {
        await c?.dispose();
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    final c = _controller;
    _controller = null;
    if (c != null) unawaited(c.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    if (!_ready || c == null || !c.value.isInitialized) return const SizedBox.shrink();
    return FittedBox(
      fit: BoxFit.cover,
      clipBehavior: Clip.hardEdge,
      child: SizedBox(width: c.value.size.width, height: c.value.size.height, child: VideoPlayer(c)),
    );
  }
}

class _CloseDisc extends StatelessWidget {
  const _CloseDisc({required this.onTap});
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Close',
      child: GestureDetector(
        onTap: onTap,
        child: ClipOval(
          child: SizedBox(
            width: 42,
            height: 42,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (groveOn)
                  const GroveGlassDisc(size: 42)
                else
                  Image.asset('assets/player_entry/orb_calm.png', fit: BoxFit.cover),
                const Center(child: Icon(Icons.close_rounded, size: 18, color: Colors.white)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ModeToggle extends StatelessWidget {
  const _ModeToggle({required this.createAccount, required this.onTap});
  final bool createAccount;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    Widget seg(String label, bool active, bool wantsCreate) {
      return Expanded(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap == null || active == false && wantsCreate == createAccount ? null : (active ? null : onTap),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: active ? _ink : Colors.transparent,
              borderRadius: BorderRadius.circular(19),
            ),
            child: Text(
              label,
              style: GoogleFonts.outfit(
                color: active ? Colors.white : _muted,
                fontSize: 13.5,
                fontWeight: active ? FontWeight.w500 : FontWeight.w400,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(23),
        border: Border.all(color: Colors.white.withValues(alpha: 0.9)),
      ),
      child: Row(
        children: [
          seg('Sign in', !createAccount, false),
          seg('Create account', createAccount, true),
        ],
      ),
    );
  }
}

class _RememberMark extends StatelessWidget {
  const _RememberMark({required this.on});
  final bool on;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      width: 18,
      height: 18,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: on ? _ink : Colors.white.withValues(alpha: 0.4),
        border: Border.all(color: on ? _ink : const Color(0xFFB7B2AA)),
      ),
      child: on ? const Icon(Icons.check, size: 12, color: Colors.white) : null,
    );
  }
}

class _Field extends StatefulWidget {
  const _Field({
    required this.controller,
    required this.hint,
    required this.icon,
    this.obscure = false,
    this.keyboard,
    this.suffix,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final bool obscure;
  final TextInputType? keyboard;
  final Widget? suffix;
  final VoidCallback? onSubmitted;

  @override
  State<_Field> createState() => _FieldState();
}

class _FieldState extends State<_Field> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final on = _focus.hasFocus;
    final edge = OutlineInputBorder(
      borderRadius: const BorderRadius.all(Radius.circular(18)),
      borderSide: BorderSide(color: on ? _ink.withValues(alpha: 0.55) : const Color(0xFFE4E0D8)),
    );
    return TextField(
      controller: widget.controller,
      focusNode: _focus,
      obscureText: widget.obscure,
      keyboardType: widget.keyboard,
      textInputAction: widget.onSubmitted != null ? TextInputAction.go : TextInputAction.next,
      onSubmitted: widget.onSubmitted == null ? null : (_) => widget.onSubmitted!(),
      onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
      autocorrect: false,
      enableSuggestions: !widget.obscure,
      cursorColor: _ink,
      style: GoogleFonts.outfit(color: _ink, fontSize: 15),
      decoration: InputDecoration(
        hintText: widget.hint,
        hintStyle: GoogleFonts.outfit(color: const Color(0xFF9A958C), fontSize: 15),
        filled: true,
        fillColor: Colors.white.withValues(alpha: on ? 0.92 : 0.72),
        prefixIcon: IconlyIcon(widget.icon, color: on ? _ink : _muted, size: 18),
        suffixIcon: widget.suffix,
        contentPadding: const EdgeInsets.symmetric(vertical: 16),
        border: edge,
        enabledBorder: edge,
        focusedBorder: edge,
      ),
    );
  }
}

class _BlackPill extends StatelessWidget {
  const _BlackPill({required this.child, required this.onTap});
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _ink,
      borderRadius: BorderRadius.circular(28),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(28),
        child: SizedBox(height: 54, child: Center(child: child)),
      ),
    );
  }
}

class _GhostPill extends StatelessWidget {
  const _GhostPill({required this.child, required this.onTap});
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.72),
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          height: 48,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white),
          ),
          child: child,
        ),
      ),
    );
  }
}

class _MessageBanner extends StatelessWidget {
  const _MessageBanner({required this.text, required this.error});
  final String text;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final accent = error ? const Color(0xFF9A3B32) : const Color(0xFF2C5A34);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: error ? const Color(0xFFFFF1EE) : const Color(0xFFEFF6EF),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(error ? Icons.error_outline : Icons.check_circle_outline, size: 16, color: accent),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: GoogleFonts.outfit(color: accent, fontSize: 13, height: 1.35))),
        ],
      ),
    );
  }
}

class _GoogleMark extends StatelessWidget {
  const _GoogleMark();

  static const _svg =
      '<svg width="18" height="18" viewBox="0 0 18 18" xmlns="http://www.w3.org/2000/svg">'
      '<path d="M17.1 9.2c0-.6-.1-1.2-.2-1.8H9v3.3h4.6c-.2 1-.8 1.9-1.7 2.4v2h2.7c1.6-1.4 2.5-3.6 2.5-5.9z" fill="#4285F4"/>'
      '<path d="M9 18c2.3 0 4.2-.8 5.6-2.1l-2.7-2c-.8.5-1.8.8-2.9.8-2.2 0-4.1-1.5-4.8-3.5H1.4v2.1C2.8 16.1 5.7 18 9 18z" fill="#34A853"/>'
      '<path d="M4.2 11.2c-.2-.5-.3-1-.3-1.6s.1-1.1.3-1.6V5.9H1.4C.5 7.4 0 9.1 0 10.9s.5 3.5 1.4 5l2.8-4.7z" fill="#FBBC05"/>'
      '<path d="M9 3.6c1.2 0 2.3.4 3.2 1.2L14.8 2C13.3.7 11.3 0 9 0 5.7 0 2.8 1.9 1.4 4.6l2.8 2.1C4.9 5.1 6.8 3.6 9 3.6z" fill="#EA4335"/>'
      '</svg>';

  @override
  Widget build(BuildContext context) => SvgPicture.string(_svg, width: 16, height: 16);
}
