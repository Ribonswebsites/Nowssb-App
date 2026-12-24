/// NowssB login, in the Player's own styling.
///
/// Pure-black OLED canvas with the Player's prism-light portrait
/// (assets/images/player_home_aura.jpg), sweeping cobalt light waves and a
/// fine radial tick halo. The form sits in a frosted cobalt liquid-glass
/// card like the Daily Goal card, with a luminous cobalt pill for the main
/// action like Enter Player.
///
/// Phone: hero (tick-ring orb + NowssB) at the top, glass card below.
/// Tablet landscape: brand canvas on the left half, glass card on the right.
/// Tablet portrait: brand canvas on top, glass card underneath.
///
/// The widget's inputs and callbacks are unchanged, so every sign-in flow
/// (email, phone code, Google, Apple, create account, forgot password,
/// remember me, guest) keeps working exactly as before.
library;

import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:nowssb/widgets/nowssb_icon.dart';

const _oled = Color(0xFF02040A);
const _ice = Color(0xFF8CC4FF);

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
    if (MediaQuery.sizeOf(context).shortestSide >= 600) return _tablet(context);
    return _phone(context);
  }

  // ---------------------------------------------------------------- phone

  Widget _phone(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final compact = size.height < 740;
    return Stack(
      fit: StackFit.expand,
      children: [
        const Positioned.fill(
          child: RepaintBoundary(
            child: _LoginCanvas(focus: Alignment(0, -0.62)),
          ),
        ),
        SafeArea(
          child: LayoutBuilder(
            builder: (context, box) {
              return SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.fromLTRB(18, 8, 18, compact ? 16 : 24),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight:
                        math.max(0, box.maxHeight - 8 - (compact ? 16 : 24)),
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
                                child: _CloseDisc(
                                  onTap: busy ? null : onClose,
                                ),
                              ),
                      ),
                      SizedBox(height: compact ? 4 : 14),
                      _BrandHero(
                        orbSize: compact ? 96 : 124,
                        wordSize: compact ? 30 : 36,
                      ),
                      SizedBox(height: compact ? 18 : 30),
                      Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 460),
                          child: _card(context, compact: compact),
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
    );
  }

  // --------------------------------------------------------------- tablet

  Widget _tablet(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return size.width > size.height
        ? _tabletLandscape(context)
        : _tabletPortrait(context);
  }

  Widget _tabletLandscape(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    final size = MediaQuery.sizeOf(context);
    final half = size.width / 2;
    return ColoredBox(
      key: const ValueKey('login-tablet'),
      color: _oled,
      child: Row(
        children: [
          SizedBox(
            key: const ValueKey('login-tablet-film'),
            width: half,
            height: size.height,
            child: Stack(
              fit: StackFit.expand,
              children: [
                const RepaintBoundary(
                  child: _LoginCanvas(focus: Alignment(0, -0.05), grand: true),
                ),
                // Soft seam so the two halves meet without a hard edge.
                const Positioned(
                  top: 0,
                  bottom: 0,
                  right: 0,
                  width: 120,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0x0002040A), Color(0x9902040A)],
                        ),
                      ),
                    ),
                  ),
                ),
                Center(
                  child: Padding(
                    padding: EdgeInsets.only(top: pad.top, bottom: pad.bottom),
                    child: _BrandHero(
                      orbSize: math.min(260, size.height * 0.34),
                      wordSize: 56,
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
            child: Stack(
              fit: StackFit.expand,
              children: [
                const RepaintBoundary(
                  child: _LoginCanvas(
                    focus: Alignment(0.6, 0.9),
                    dim: 0.55,
                    wavesOnly: true,
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    32,
                    pad.top + 24,
                    pad.right + 32,
                    pad.bottom + 24,
                  ),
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
                                child: _CloseDisc(
                                  onTap: busy ? null : onClose,
                                ),
                              ),
                            ),
                          SizedBox(
                            width: math.min(480, half - 64),
                            child: _card(context, compact: size.height < 720),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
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
      color: _oled,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const Positioned.fill(
            child: RepaintBoundary(
              child: _LoginCanvas(focus: Alignment(0, -0.28), grand: true),
            ),
          ),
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
                              return _BrandHero(
                                orbSize: math.max(72, orb),
                                wordSize: 46,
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
                child: Stack(
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        32,
                        8,
                        32,
                        math.max(24.0, pad.bottom + 16),
                      ),
                      child: Center(
                        child: SizedBox(
                          width: formW,
                          child: _card(context, compact: false),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ----------------------------------------------------------------- card

  Widget _card(BuildContext context, {required bool compact}) {
    final radius = BorderRadius.circular(28);
    final gap = compact ? 10.0 : 12.0;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2F6FD6).withValues(alpha: 0.22),
            blurRadius: 48,
            spreadRadius: -6,
            offset: const Offset(0, 10),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.50),
            blurRadius: 36,
            spreadRadius: -8,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
          child: CustomPaint(
            painter: const _GlassFillPainter(radius: 28),
            foregroundPainter: const _GlassRimPainter(radius: 28),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                compact ? 18 : 22,
                compact ? 20 : 26,
                compact ? 18 : 22,
                compact ? 18 : 22,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!codeSent) ...[
                    _ModeToggle(
                      createAccount: createAccount,
                      onTap: busy ? null : onToggleCreate,
                    ),
                    SizedBox(height: compact ? 16 : 20),
                  ],
                  Text(
                    _headline,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.dmSans(
                      color: const Color(0xFFF4F7FC),
                      fontSize: compact ? 22 : 25,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.2,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _subtitle,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.dmSans(
                      color: const Color(0xB3D6E2F5),
                      fontSize: 13.5,
                      height: 1.35,
                    ),
                  ),
                  SizedBox(height: compact ? 16 : 22),
                  _GlassField(
                    controller: id,
                    hint: 'Email or phone number',
                    icon: Icons.mail_outline,
                    keyboard: TextInputType.emailAddress,
                  ),
                  SizedBox(height: gap),
                  _GlassField(
                    controller: secret,
                    hint: codeSent ? 'SMS code' : 'Password',
                    onSubmitted: busy ? null : onSubmit,
                    icon: codeSent ? Icons.sms_outlined : Icons.lock_outline,
                    obscure: codeSent ? false : obscure,
                    keyboard: codeSent
                        ? TextInputType.number
                        : TextInputType.visiblePassword,
                    suffix: codeSent
                        ? null
                        : IconButton(
                            tooltip:
                                obscure ? 'Show password' : 'Hide password',
                            onPressed: onToggleObscure,
                            icon: IconlyIcon(
                              obscure
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              color: const Color(0xCCD6E2F5),
                              size: 20,
                            ),
                          ),
                  ),
                  SizedBox(height: compact ? 10 : 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                                  style: GoogleFonts.dmSans(
                                    color: const Color(0xE0E3EBF8),
                                    fontSize: 13,
                                  ),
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
                            style: GoogleFonts.dmSans(
                              color: const Color(0xFFB9D8FF),
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: compact ? 14 : 18),
                  _CobaltPill(
                    onTap: busy ? null : onSubmit,
                    child: busy
                        ? Text(
                            'Loading please wait',
                            key: const ValueKey('login-busy-label'),
                            textAlign: TextAlign.center,
                            style: GoogleFonts.dmSans(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          )
                        : Text(
                            codeSent
                                ? 'Verify'
                                : (createAccount ? 'Sign Up' : 'Log In'),
                            style: GoogleFonts.dmSans(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.2,
                            ),
                          ),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 12),
                    _MessageBanner(text: error!, tone: _BannerTone.error),
                  ],
                  if (notice != null) ...[
                    const SizedBox(height: 12),
                    _MessageBanner(text: notice!, tone: _BannerTone.notice),
                  ],
                  SizedBox(height: compact ? 16 : 20),
                  Row(
                    children: [
                      const Expanded(
                        child: Divider(color: Color(0x33B9D8FF), height: 1),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          'or continue with',
                          style: GoogleFonts.dmSans(
                            color: const Color(0xA8D6E2F5),
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const Expanded(
                        child: Divider(color: Color(0x33B9D8FF), height: 1),
                      ),
                    ],
                  ),
                  SizedBox(height: gap),
                  Row(
                    children: [
                      Expanded(
                        child: _GlassPillButton(
                          onTap: busy ? null : onGoogle,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const _GoogleMark(),
                              const SizedBox(width: 8),
                              Flexible(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    'Continue with Google',
                                    maxLines: 1,
                                    style: GoogleFonts.dmSans(
                                      color: Colors.white,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _GlassPillButton(
                          onTap: busy ? null : onApple,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const IconlyIcon(Icons.apple,
                                  color: Colors.white, size: 18),
                              const SizedBox(width: 6),
                              Flexible(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    'Continue with Apple',
                                    maxLines: 1,
                                    style: GoogleFonts.dmSans(
                                      color: Colors.white,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: compact ? 14 : 18),
                  GestureDetector(
                    onTap: busy ? null : onToggleCreate,
                    behavior: HitTestBehavior.opaque,
                    child: Text.rich(
                      TextSpan(
                        style: GoogleFonts.dmSans(
                          color: const Color(0xB3D6E2F5),
                          fontSize: 13,
                        ),
                        children: [
                          TextSpan(
                            text: createAccount
                                ? 'Already have an account?  '
                                : "Don't have an account?  ",
                          ),
                          TextSpan(
                            text: createAccount ? 'Log In' : 'Sign Up',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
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
                        style: GoogleFonts.dmSans(
                          color: const Color(0x99D6E2F5),
                          fontSize: 12.5,
                          decoration: TextDecoration.underline,
                          decorationColor: const Color(0x55D6E2F5),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------- hero

class _BrandHero extends StatelessWidget {
  const _BrandHero({
    required this.orbSize,
    required this.wordSize,
    this.tagline = false,
  });

  final double orbSize;
  final double wordSize;
  final bool tagline;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _TickRingOrb(size: orbSize),
        SizedBox(height: orbSize * 0.12),
        Text(
          'NowssB',
          style: GoogleFonts.dmSans(
            color: const Color(0xFFF6F8FC),
            fontSize: wordSize,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.4,
            height: 1.0,
          ),
        ),
        if (tagline) ...[
          const SizedBox(height: 12),
          Text(
            'Listen  ·  Repeat  ·  Remember',
            style: GoogleFonts.dmSans(
              color: const Color(0xB3D6E2F5),
              fontSize: 14,
              letterSpacing: 2.2,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ],
    );
  }
}

/// The Player's glowing orb inside a fine radial tick ring.
class _TickRingOrb extends StatelessWidget {
  const _TickRingOrb({required this.size});
  final double size;

  @override
  Widget build(BuildContext context) {
    final orb = size * 0.56;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size.square(size),
            painter: const _TickRingPainter(),
          ),
          Container(
            width: orb,
            height: orb,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFFF9A4A).withValues(alpha: 0.28),
                  blurRadius: orb * 0.35,
                ),
                BoxShadow(
                  color: const Color(0xFF4C8DFF).withValues(alpha: 0.30),
                  blurRadius: orb * 0.55,
                ),
              ],
            ),
            child: ClipOval(
              // The still has black margins around the glass sphere; zoom in
              // so the sphere fills the disc edge to edge.
              child: Transform.scale(
                scale: 1.95,
                child: Image.asset(
                  'assets/player/player_orb_still.jpg',
                  fit: BoxFit.cover,
                  filterQuality: FilterQuality.high,
                ),
              ),
            ),
          ),
          // Thin glass rim on the orb.
          Container(
            width: orb,
            height: orb,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.28),
                width: 1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TickRingPainter extends CustomPainter {
  const _TickRingPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final rOuter = size.shortestSide / 2;
    const ticks = 72;
    for (var i = 0; i < ticks; i++) {
      final a = -math.pi / 2 + i * 2 * math.pi / ticks;
      final major = i % 6 == 0;
      final len = major ? rOuter * 0.11 : rOuter * 0.06;
      final dir = Offset(math.cos(a), math.sin(a));
      final p = Paint()
        ..strokeCap = StrokeCap.round
        ..strokeWidth = major ? 1.6 : 1.0
        ..color = Colors.white.withValues(alpha: major ? 0.62 : 0.30);
      canvas.drawLine(c + dir * (rOuter - len), c + dir * rOuter, p);
    }
    // Inner hairline circle, like the Player's dial.
    canvas.drawCircle(
      c,
      rOuter * 0.70,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Colors.white.withValues(alpha: 0.16),
    );
    // A warm accent tick at the bottom, echoing the Player.
    final accent = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.2
      ..color = const Color(0xFFFFD27A).withValues(alpha: 0.9);
    const down = Offset(0, 1);
    canvas.drawLine(
      c + down * (rOuter - rOuter * 0.13),
      c + down * rOuter,
      accent,
    );
  }

  @override
  bool shouldRepaint(covariant _TickRingPainter oldDelegate) => false;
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
        child: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.35),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child:
              const IconlyIcon(Icons.close, color: Color(0xFF0A0A0C), size: 20),
        ),
      ),
    );
  }
}

// ----------------------------------------------------------------- canvas

/// OLED base + prism portrait + cobalt light waves + tick halo.
class _LoginCanvas extends StatelessWidget {
  const _LoginCanvas({
    required this.focus,
    this.grand = false,
    this.dim = 1.0,
    this.wavesOnly = false,
  });

  /// Where the prism portrait and halo sit.
  final Alignment focus;
  final bool grand;
  final double dim;
  final bool wavesOnly;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: _oled),
        if (!wavesOnly)
          Opacity(
            opacity: (grand ? 0.78 : 0.70) * dim,
            child: Image.asset(
              'assets/images/player_home_aura.jpg',
              fit: BoxFit.cover,
              alignment: focus,
              filterQuality: FilterQuality.high,
            ),
          ),
        Positioned.fill(
          child: CustomPaint(
            painter:
                _CobaltWavesPainter(dim: dim, haloAt: focus, halo: !wavesOnly),
          ),
        ),
        // Keep edges deep black so text and glass stay crisp.
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0, -0.1),
                radius: 1.15,
                colors: [Color(0x0002040A), Color(0x6602040A)],
                stops: [0.55, 1],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _CobaltWavesPainter extends CustomPainter {
  const _CobaltWavesPainter({
    required this.dim,
    required this.haloAt,
    required this.halo,
  });

  final double dim;
  final Alignment haloAt;
  final bool halo;

  void _wave(
    Canvas canvas,
    Size s, {
    required double y,
    required double amp,
    required double width,
    required List<Color> colors,
    required double blur,
    double tilt = 0,
  }) {
    final w = s.width;
    final h = s.height;
    final path = Path()
      ..moveTo(-w * 0.1, h * (y + tilt))
      ..cubicTo(
        w * 0.25,
        h * (y - amp),
        w * 0.55,
        h * (y + amp * 1.2),
        w * 1.1,
        h * (y - tilt - amp * 0.4),
      );
    final rect = Offset.zero & s;
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur)
        ..shader = LinearGradient(colors: colors).createShader(rect),
    );
  }

  @override
  void paint(Canvas canvas, Size s) {
    // Broad ambient cobalt glow.
    canvas.drawRect(
      Offset.zero & s,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.9, 0.35),
          radius: 1.0,
          colors: [
            const Color(0xFF1E5FD0).withValues(alpha: 0.30 * dim),
            const Color(0xFF1E5FD0).withValues(alpha: 0.0),
          ],
        ).createShader(Offset.zero & s),
    );
    canvas.drawRect(
      Offset.zero & s,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(1.0, -0.2),
          radius: 0.9,
          colors: [
            const Color(0xFF2A6FE0).withValues(alpha: 0.22 * dim),
            const Color(0xFF2A6FE0).withValues(alpha: 0.0),
          ],
        ).createShader(Offset.zero & s),
    );

    // Sweeping light ribbons.
    _wave(canvas, s,
        y: 0.30,
        amp: 0.10,
        tilt: 0.08,
        width: s.shortestSide * 0.16,
        blur: 34,
        colors: [
          const Color(0xFF1550C8).withValues(alpha: 0.0),
          const Color(0xFF2D74F0).withValues(alpha: 0.42 * dim),
          const Color(0xFF6FB0FF).withValues(alpha: 0.30 * dim),
        ]);
    _wave(canvas, s,
        y: 0.62,
        amp: 0.12,
        tilt: -0.10,
        width: s.shortestSide * 0.12,
        blur: 30,
        colors: [
          const Color(0xFF7FB8FF).withValues(alpha: 0.26 * dim),
          const Color(0xFF2563E0).withValues(alpha: 0.40 * dim),
          const Color(0xFF1550C8).withValues(alpha: 0.0),
        ]);
    _wave(canvas, s,
        y: 0.86,
        amp: 0.06,
        tilt: 0.05,
        width: s.shortestSide * 0.05,
        blur: 18,
        colors: [
          const Color(0xFFBFD9FF).withValues(alpha: 0.0),
          const Color(0xFF9CC6FF).withValues(alpha: 0.30 * dim),
          const Color(0xFF3D7BE8).withValues(alpha: 0.10 * dim),
        ]);
    // Fine bright cores inside the ribbons.
    _wave(canvas, s,
        y: 0.30,
        amp: 0.10,
        tilt: 0.08,
        width: 2.2,
        blur: 3,
        colors: [
          Colors.white.withValues(alpha: 0.0),
          const Color(0xFFD6E8FF).withValues(alpha: 0.55 * dim),
          Colors.white.withValues(alpha: 0.15 * dim),
        ]);
    _wave(canvas, s,
        y: 0.62,
        amp: 0.12,
        tilt: -0.10,
        width: 1.8,
        blur: 3,
        colors: [
          Colors.white.withValues(alpha: 0.10 * dim),
          const Color(0xFFD6E8FF).withValues(alpha: 0.45 * dim),
          Colors.white.withValues(alpha: 0.0),
        ]);

    if (halo) {
      final c = haloAt.alongSize(s);
      final r = s.shortestSide * 0.46;
      const ticks = 96;
      for (var i = 0; i < ticks; i++) {
        final a = i * 2 * math.pi / ticks;
        final major = i % 8 == 0;
        final len = major ? 9.0 : 5.0;
        final dir = Offset(math.cos(a), math.sin(a));
        canvas.drawLine(
          c + dir * r,
          c + dir * (r + len),
          Paint()
            ..strokeWidth = major ? 1.3 : 0.9
            ..strokeCap = StrokeCap.round
            ..color =
                Colors.white.withValues(alpha: (major ? 0.26 : 0.13) * dim),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CobaltWavesPainter old) =>
      old.dim != dim || old.haloAt != haloAt || old.halo != halo;
}

// ------------------------------------------------------------------ glass

class _GlassFillPainter extends CustomPainter {
  const _GlassFillPainter({required this.radius});
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));
    canvas.drawRRect(
      rrect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0x6B1B3E78), // #1B3E78 @ 42%
            Color(0x9E0B1A34), // #0B1A34 @ 62%
          ],
        ).createShader(rect),
    );
    // Gentle top sheen.
    canvas.save();
    canvas.clipRRect(rrect);
    final top = Rect.fromLTWH(0, 0, size.width, size.height * 0.30);
    canvas.drawRect(
      top,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: 0.08),
            Colors.white.withValues(alpha: 0.0),
          ],
        ).createShader(top),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _GlassFillPainter oldDelegate) =>
      oldDelegate.radius != radius;
}

/// Luminous ice-blue/white specular rim, brightest along the top edge.
class _GlassRimPainter extends CustomPainter {
  const _GlassRimPainter({required this.radius});
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(0.6),
      Radius.circular(radius - 0.6),
    );
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: 0.55),
            _ice.withValues(alpha: 0.42),
            _ice.withValues(alpha: 0.22),
          ],
          stops: const [0.0, 0.35, 1.0],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _GlassRimPainter oldDelegate) =>
      oldDelegate.radius != radius;
}

// --------------------------------------------------------------- controls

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
          onTap:
              onTap == null || active == false && wantsCreate == createAccount
                  ? null
                  : (active ? null : onTap),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(19),
              gradient: active
                  ? const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xCC3F7FE0), Color(0xCC1F4FA8)],
                    )
                  : null,
              border: active
                  ? Border.all(color: _ice.withValues(alpha: 0.55), width: 1)
                  : null,
              boxShadow: active
                  ? [
                      BoxShadow(
                        color: const Color(0xFF3F7FE0).withValues(alpha: 0.35),
                        blurRadius: 16,
                        spreadRadius: -4,
                      ),
                    ]
                  : null,
            ),
            child: Text(
              label,
              style: GoogleFonts.dmSans(
                color: active ? Colors.white : const Color(0xB3D6E2F5),
                fontSize: 13.5,
                fontWeight: active ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(23),
        color: const Color(0x40020A1A),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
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
        gradient: on
            ? const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF4C8DFF), Color(0xFF2257B8)],
              )
            : null,
        color: on ? null : const Color(0x33020A1A),
        border: Border.all(
          color: on ? _ice.withValues(alpha: 0.8) : const Color(0x99D6E2F5),
        ),
      ),
      child: on
          ? const IconlyIcon(Icons.check, size: 12, color: Colors.white)
          : null,
    );
  }
}

class _GlassField extends StatefulWidget {
  const _GlassField({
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
  State<_GlassField> createState() => _GlassFieldState();
}

class _GlassFieldState extends State<_GlassField> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(_changed);
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _focus.removeListener(_changed);
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final on = _focus.hasFocus;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: on
            ? [
                BoxShadow(
                  color: _ice.withValues(alpha: 0.22),
                  blurRadius: 18,
                  spreadRadius: -2,
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: TextField(
            controller: widget.controller,
            focusNode: _focus,
            obscureText: widget.obscure,
            keyboardType: widget.keyboard,
            textInputAction: widget.onSubmitted != null
                ? TextInputAction.go
                : TextInputAction.next,
            onSubmitted: widget.onSubmitted == null
                ? null
                : (_) => widget.onSubmitted!(),
            onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
            autocorrect: false,
            enableSuggestions: !widget.obscure,
            cursorColor: _ice,
            style: GoogleFonts.dmSans(color: Colors.white, fontSize: 14.5),
            decoration: InputDecoration(
              hintText: widget.hint,
              hintStyle: GoogleFonts.dmSans(
                color: const Color(0x99D6E2F5),
                fontSize: 14.5,
              ),
              filled: true,
              fillColor: on ? const Color(0x59061630) : const Color(0x40030C1E),
              prefixIcon: IconlyIcon(
                widget.icon,
                color: on ? _ice : const Color(0xCCD6E2F5),
                size: 18,
              ),
              suffixIcon: widget.suffix,
              contentPadding: const EdgeInsets.symmetric(vertical: 17),
              border: _edge,
              enabledBorder: _edge,
              focusedBorder: _edgeOn,
            ),
          ),
        ),
      ),
    );
  }

  static final _edge = OutlineInputBorder(
    borderRadius: const BorderRadius.all(Radius.circular(18)),
    borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.16)),
  );
  static final _edgeOn = OutlineInputBorder(
    borderRadius: const BorderRadius.all(Radius.circular(18)),
    borderSide: BorderSide(color: _ice.withValues(alpha: 0.75), width: 1.2),
  );
}

/// Luminous cobalt liquid-glass primary pill, like Enter Player.
class _CobaltPill extends StatelessWidget {
  const _CobaltPill({required this.child, required this.onTap});
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF3D7BE8).withValues(alpha: 0.45),
            blurRadius: 26,
            spreadRadius: -6,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              child: Ink(
                height: 56,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xE66FA6F5),
                      Color(0xE63C78DC),
                      Color(0xF0224F9E),
                    ],
                    stops: [0, 0.45, 1],
                  ),
                  border: Border.all(
                    color: const Color(0xB3CFE4FF),
                    width: 1,
                  ),
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // Top glass sheen.
                    Align(
                      alignment: Alignment.topCenter,
                      child: FractionallySizedBox(
                        heightFactor: 0.5,
                        widthFactor: 1,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(28),
                            ),
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.white.withValues(alpha: 0.22),
                                Colors.white.withValues(alpha: 0.0),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: child,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassPillButton extends StatelessWidget {
  const _GlassPillButton({required this.child, required this.onTap});
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(25),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Material(
          color: const Color(0x40030C1E),
          child: InkWell(
            onTap: onTap,
            child: Container(
              height: 50,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(25),
                border: Border.all(color: Colors.white.withValues(alpha: 0.20)),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

enum _BannerTone { error, notice }

class _MessageBanner extends StatelessWidget {
  const _MessageBanner({required this.text, required this.tone});
  final String text;
  final _BannerTone tone;

  @override
  Widget build(BuildContext context) {
    final error = tone == _BannerTone.error;
    final accent = error ? const Color(0xFFFFC2B8) : const Color(0xFFB9D8FF);
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: error ? const Color(0x33A8443A) : const Color(0x332A6FE0),
            border: Border.all(color: accent.withValues(alpha: 0.35)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: IconlyIcon(
                  error ? Icons.error_outline : Icons.check_circle_outline,
                  size: 16,
                  color: accent,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  text,
                  style: GoogleFonts.dmSans(
                    color: error
                        ? const Color(0xFFFFD9D2)
                        : const Color(0xFFE3EEFF),
                    fontSize: 12.5,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ),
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
  Widget build(BuildContext context) {
    return SvgPicture.string(_svg, width: 16, height: 16);
  }
}
