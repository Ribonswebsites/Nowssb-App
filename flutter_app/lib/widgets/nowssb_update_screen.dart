/// Full-screen NowssB app update experience.
///
/// Matches the deep midnight-navy (#0D1230) full-bleed 3D glossy cobalt-blue
/// metallic ribbon aesthetic with smooth living motion across Idle,
/// Downloading, Verifying, Installing, Ready, and Failed states.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../app_update.dart';

const String kUpdateHeroRibbonAsset = 'assets/images/update_hero_ribbon.jpg';

const Color _kBgNavy = Color(0xFF0D1230);
const Color _kCobaltDeep = Color(0xFF2253C7);
const Color _kCobaltBright = Color(0xFF4C8BFF);
const Color _kCobaltGlow = Color(0xFF7EB4FF);
const Color _kSubcopy = Color(0xB8E4EAFF);
const Color _kMutedAction = Color(0xFF8892B0);
const Color _kCardBg = Color(0xFF131A3E);
const Color _kTrackBg = Color(0xFF1E2856);

/// Read-only view + actions over [NwsbUpdater] so [NowssBUpdateScreen] can be
/// driven by the real updater in production and by deterministic fakes in tests.
abstract class NwsbUpdateSource implements Listenable {
  NwsbUpdatePhase get phase;
  double? get progress;
  int get received;
  int get total;
  String get sizeLabel;
  String get message;
  String get notes;
  bool get requiredUpdate;
  bool get busy;

  void startDownload();
  void startInstall();
}

/// Default production adapter backed by [NwsbUpdater.instance].
class NwsbUpdaterSource implements NwsbUpdateSource {
  NwsbUpdaterSource._(this._updater);

  static final NwsbUpdaterSource instance = NwsbUpdaterSource._(NwsbUpdater.instance);

  final NwsbUpdater _updater;

  @override
  void addListener(VoidCallback listener) => _updater.addListener(listener);

  @override
  void removeListener(VoidCallback listener) => _updater.removeListener(listener);

  @override
  NwsbUpdatePhase get phase => _updater.phase;

  @override
  double? get progress => _updater.progress;

  @override
  int get received => _updater.received;

  @override
  int get total => _updater.total;

  @override
  String get sizeLabel => _updater.sizeLabel;

  @override
  String get message => _updater.message;

  @override
  String get notes => _updater.available?.notes.trim() ?? '';

  @override
  bool get requiredUpdate => _updater.required;

  @override
  bool get busy => _updater.busy;

  @override
  void startDownload() {
    _updater.download();
  }

  @override
  void startInstall() {
    _updater.install();
  }
}

/// Full-screen modal update experience for both optional and required updates.
class NowssBUpdateScreen extends StatefulWidget {
  const NowssBUpdateScreen({
    super.key,
    this.source,
    this.requiredUpdate,
    this.onDismiss,
  });

  /// Defaults to [NwsbUpdaterSource.instance].
  final NwsbUpdateSource? source;

  /// Overrides [NwsbUpdateSource.requiredUpdate] when provided.
  final bool? requiredUpdate;

  /// Called when the user taps "Not now" or "Continue in background".
  final VoidCallback? onDismiss;

  @override
  State<NowssBUpdateScreen> createState() => _NowssBUpdateScreenState();
}

class _NowssBUpdateScreenState extends State<NowssBUpdateScreen>
    with TickerProviderStateMixin {
  late final AnimationController _floatCtrl;
  late final AnimationController _sheenCtrl;
  late final AnimationController _orbitCtrl;

  NwsbUpdateSource get _source => widget.source ?? NwsbUpdaterSource.instance;

  bool get _isRequired => widget.requiredUpdate ?? _source.requiredUpdate;

  @override
  void initState() {
    super.initState();
    _floatCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 5600),
    )..repeat();
    _sheenCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();
    _orbitCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    )..repeat();
  }

  @override
  void dispose() {
    _floatCtrl.dispose();
    _sheenCtrl.dispose();
    _orbitCtrl.dispose();
    super.dispose();
  }

  void _handleDismiss() {
    if (_isRequired) return;
    if (widget.onDismiss != null) {
      widget.onDismiss!();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  String _headlineFor(NwsbUpdatePhase phase) {
    switch (phase) {
      case NwsbUpdatePhase.idle:
        return 'A new NowssB\nis ready';
      case NwsbUpdatePhase.downloading:
      case NwsbUpdatePhase.retrying:
      case NwsbUpdatePhase.verifying:
        return 'Downloading\nNowssB';
      case NwsbUpdatePhase.installing:
        return 'Installing\nNowssB';
      case NwsbUpdatePhase.ready:
        return 'Ready to install\nNowssB';
      case NwsbUpdatePhase.failed:
        return 'Update paused\nfor now';
    }
  }

  String _subcopyFor(NwsbUpdateSource src) {
    switch (src.phase) {
      case NwsbUpdatePhase.idle:
        if (src.notes.isNotEmpty) return src.notes;
        return 'Get the latest improvements, smoother playback, and new features in one tap.';
      case NwsbUpdatePhase.downloading:
        return 'Downloading the newest version in the background. Keep going or stay right here.';
      case NwsbUpdatePhase.retrying:
        return src.message.isNotEmpty
            ? src.message
            : 'Connection interrupted — retrying automatically from where it left off.';
      case NwsbUpdatePhase.verifying:
        return 'Checking the downloaded update before opening the installer.';
      case NwsbUpdatePhase.installing:
        return 'Opening installer — approve to finish.';
      case NwsbUpdatePhase.ready:
        return src.message.isNotEmpty
            ? src.message
            : 'Your update is downloaded and verified. Tap below to finish installing.';
      case NwsbUpdatePhase.failed:
        return src.message.isNotEmpty
            ? src.message
            : 'Something interrupted the download. Tap below to pick up right where it stopped.';
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: _kBgNavy,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: PopScope(
        canPop: !_isRequired,
        child: Scaffold(
          backgroundColor: _kBgNavy,
          body: AnimatedBuilder(
            animation: _source,
            builder: (context, _) {
              final phase = _source.phase;
              final isDownloading = phase == NwsbUpdatePhase.downloading ||
                  phase == NwsbUpdatePhase.retrying ||
                  phase == NwsbUpdatePhase.verifying;
              final isInstalling = phase == NwsbUpdatePhase.installing;

              return LayoutBuilder(
                builder: (context, constraints) {
                  final h = constraints.maxHeight;
                  final w = constraints.maxWidth;
                  final compact = h < 700;
                  final isTablet = w >= 720;
                  final heroHeight = isTablet
                      ? (h * 0.50).clamp(240.0, 440.0)
                      : (h * 0.55).clamp(250.0, 500.0);
                  final headlineSize = compact ? 28.0 : 34.0;
                  final subcopySize = compact ? 14.0 : 15.0;

                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      const ColoredBox(color: _kBgNavy),
                      // Full-bleed top hero ribbon with living motion & seamless fade
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        height: heroHeight,
                        child: _HeroRibbonStage(
                          floatCtrl: _floatCtrl,
                          sheenCtrl: _sheenCtrl,
                          orbitCtrl: _orbitCtrl,
                          isDownloading: isDownloading,
                          isInstalling: isInstalling,
                          isTablet: isTablet,
                        ),
                      ),
                      // Foreground copy & animated action area
                      SafeArea(
                        top: false,
                        child: Column(
                          children: [
                            SizedBox(height: heroHeight - (compact ? 26 : 34)),
                            Expanded(
                              child: Center(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(maxWidth: 420),
                                  child: Padding(
                                    padding: EdgeInsets.fromLTRB(
                                      28,
                                      0,
                                      28,
                                      compact ? 16 : 24,
                                    ),
                                    child: Column(
                                      children: [
                                        AnimatedSwitcher(
                                          duration: const Duration(milliseconds: 280),
                                          switchInCurve: Curves.easeOutCubic,
                                          switchOutCurve: Curves.easeInCubic,
                                          child: Column(
                                            key: ValueKey<NwsbUpdatePhase>(phase),
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                _headlineFor(phase),
                                                textAlign: TextAlign.center,
                                                style: GoogleFonts.dmSans(
                                                  color: Colors.white,
                                                  fontSize: headlineSize,
                                                  fontWeight: FontWeight.w700,
                                                  height: 1.12,
                                                  letterSpacing: -0.7,
                                                ),
                                              ),
                                              SizedBox(height: compact ? 10 : 14),
                                              ConstrainedBox(
                                                constraints: const BoxConstraints(maxWidth: 318),
                                                child: Text(
                                                  _subcopyFor(_source),
                                                  textAlign: TextAlign.center,
                                                  maxLines: 3,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: GoogleFonts.dmSans(
                                                    color: _kSubcopy,
                                                    fontSize: subcopySize,
                                                    fontWeight: FontWeight.w400,
                                                    height: 1.45,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const Spacer(),
                                        AnimatedSwitcher(
                                          duration: const Duration(milliseconds: 340),
                                          switchInCurve: Curves.easeOutCubic,
                                          switchOutCurve: Curves.easeInCubic,
                                          child: _buildActionArea(
                                            phase: phase,
                                            compact: compact,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildActionArea({
    required NwsbUpdatePhase phase,
    required bool compact,
  }) {
    switch (phase) {
      case NwsbUpdatePhase.idle:
        return _PrimaryCtaBlock(
          key: const ValueKey('update-action-idle'),
          buttonKey: const ValueKey('update-cta-button'),
          label: 'Update now',
          onPressed: _source.startDownload,
          secondaryLabel: _isRequired ? null : 'Not now',
          secondaryKey: const ValueKey('update-dismiss-button'),
          onSecondary: _isRequired ? null : _handleDismiss,
          compact: compact,
        );
      case NwsbUpdatePhase.downloading:
      case NwsbUpdatePhase.retrying:
      case NwsbUpdatePhase.verifying:
        return _DownloadingProgressBlock(
          key: const ValueKey('update-action-downloading'),
          source: _source,
          sheenCtrl: _sheenCtrl,
          onBackground: _isRequired ? null : _handleDismiss,
          compact: compact,
        );
      case NwsbUpdatePhase.installing:
        return _InstallingStatusBlock(
          key: const ValueKey('update-action-installing'),
          orbitCtrl: _orbitCtrl,
          onRetryInstall: _source.startInstall,
          compact: compact,
        );
      case NwsbUpdatePhase.ready:
        return _PrimaryCtaBlock(
          key: const ValueKey('update-action-ready'),
          buttonKey: const ValueKey('update-install-button'),
          label: 'Install now',
          onPressed: _source.startInstall,
          secondaryLabel: _isRequired ? null : 'Not now',
          secondaryKey: const ValueKey('update-dismiss-button'),
          onSecondary: _isRequired ? null : _handleDismiss,
          compact: compact,
        );
      case NwsbUpdatePhase.failed:
        return _PrimaryCtaBlock(
          key: const ValueKey('update-action-failed'),
          buttonKey: const ValueKey('update-retry-button'),
          label: 'Try again',
          onPressed: _source.startDownload,
          secondaryLabel: _isRequired ? null : 'Not now',
          secondaryKey: const ValueKey('update-dismiss-button'),
          onSecondary: _isRequired ? null : _handleDismiss,
          compact: compact,
        );
    }
  }
}

class _HeroRibbonStage extends StatelessWidget {
  const _HeroRibbonStage({
    required this.floatCtrl,
    required this.sheenCtrl,
    required this.orbitCtrl,
    required this.isDownloading,
    required this.isInstalling,
    required this.isTablet,
  });

  final AnimationController floatCtrl;
  final AnimationController sheenCtrl;
  final AnimationController orbitCtrl;
  final bool isDownloading;
  final bool isInstalling;
  final bool isTablet;

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Animated luminous radial pulse behind the ribbon during download/install
          AnimatedOpacity(
            duration: const Duration(milliseconds: 420),
            opacity: (isDownloading || isInstalling) ? 1.0 : 0.0,
            child: AnimatedBuilder(
              animation: floatCtrl,
              builder: (context, _) {
                final pulse = 0.5 + 0.5 * math.sin(floatCtrl.value * math.pi * 2);
                return DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(0, -0.05),
                      radius: 0.72 + pulse * 0.14,
                      colors: [
                        _kCobaltBright.withValues(alpha: isInstalling ? 0.42 : 0.30 + pulse * 0.10),
                        _kCobaltDeep.withValues(alpha: 0.14),
                        Colors.transparent,
                      ],
                      stops: const [0.0, 0.52, 1.0],
                    ),
                  ),
                );
              },
            ),
          ),
          // 3D glossy cobalt-blue coiled ribbon with gentle hypnotic float
          AnimatedBuilder(
            animation: floatCtrl,
            builder: (context, child) {
              final wave = math.sin(floatCtrl.value * math.pi * 2);
              final dy = wave * 5.0;
              final baseScale = isTablet ? 1.02 : 1.12;
              final scale = baseScale + wave * 0.022;
              return Transform.translate(
                offset: Offset(0, dy - (isTablet ? 0 : 8)),
                child: Transform.scale(
                  scale: scale,
                  child: child,
                ),
              );
            },
            child: Image.asset(
              kUpdateHeroRibbonAsset,
              fit: isTablet ? BoxFit.contain : BoxFit.cover,
              alignment: Alignment.center,
              filterQuality: FilterQuality.high,
            ),
          ),
          // Flowing specular light sheen across the ribbon while downloading
          AnimatedOpacity(
            duration: const Duration(milliseconds: 360),
            opacity: isDownloading ? 1.0 : 0.0,
            child: AnimatedBuilder(
              animation: sheenCtrl,
              builder: (context, _) => CustomPaint(
                painter: _DownloadSheenPainter(progress: sheenCtrl.value),
              ),
            ),
          ),
          // Concentric glowing cobalt orbital rings while installing
          AnimatedOpacity(
            duration: const Duration(milliseconds: 380),
            opacity: isInstalling ? 1.0 : 0.0,
            child: AnimatedBuilder(
              animation: Listenable.merge([orbitCtrl, floatCtrl]),
              builder: (context, _) => CustomPaint(
                painter: _InstallingOrbitalPainter(
                  orbit: orbitCtrl.value,
                  pulse: 0.5 + 0.5 * math.sin(floatCtrl.value * math.pi * 2),
                ),
              ),
            ),
          ),
          // Subtle top status-bar scrim
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x550D1230),
                  Colors.transparent,
                ],
                stops: [0.0, 0.22],
              ),
            ),
          ),
          // Seamless bottom blend into #0D1230 — zero hard seam
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x000D1230),
                  Color(0x280D1230),
                  Color(0xB80D1230),
                  _kBgNavy,
                ],
                stops: [0.54, 0.72, 0.88, 1.0],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PrimaryCtaBlock extends StatelessWidget {
  const _PrimaryCtaBlock({
    super.key,
    required this.buttonKey,
    required this.label,
    required this.onPressed,
    required this.compact,
    this.secondaryLabel,
    this.secondaryKey,
    this.onSecondary,
  });

  final Key buttonKey;
  final String label;
  final VoidCallback onPressed;
  final bool compact;
  final String? secondaryLabel;
  final Key? secondaryKey;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton(
            key: buttonKey,
            onPressed: onPressed,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: _kBgNavy,
              elevation: 0,
              shadowColor: Colors.transparent,
              shape: const StadiumBorder(),
              textStyle: GoogleFonts.dmSans(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.2,
              ),
            ),
            child: Text(label),
          ),
        ),
        if (secondaryLabel != null && onSecondary != null) ...[
          SizedBox(height: compact ? 6 : 10),
          TextButton(
            key: secondaryKey,
            onPressed: onSecondary,
            style: TextButton.styleFrom(
              foregroundColor: _kMutedAction,
              minimumSize: const Size(120, 40),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              shape: const StadiumBorder(),
            ),
            child: Text(
              secondaryLabel!,
              style: GoogleFonts.dmSans(
                color: _kMutedAction,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ] else
          SizedBox(height: compact ? 8 : 14),
      ],
    );
  }
}

class _DownloadingProgressBlock extends StatelessWidget {
  const _DownloadingProgressBlock({
    super.key,
    required this.source,
    required this.sheenCtrl,
    required this.compact,
    this.onBackground,
  });

  final NwsbUpdateSource source;
  final AnimationController sheenCtrl;
  final bool compact;
  final VoidCallback? onBackground;

  String _statusLabel() {
    switch (source.phase) {
      case NwsbUpdatePhase.retrying:
        return 'Reconnecting…';
      case NwsbUpdatePhase.verifying:
        return 'Checking update…';
      default:
        return 'Downloading update…';
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = source.progress;
    final percentText = p == null || source.phase == NwsbUpdatePhase.verifying
        ? (source.phase == NwsbUpdatePhase.verifying ? '100%' : '…')
        : '${(p * 100).round().clamp(0, 100)}%';
    final barValue = source.phase == NwsbUpdatePhase.verifying
        ? 1.0
        : (p ?? 0.08).clamp(0.04, 1.0);
    final sizeText = source.sizeLabel.isNotEmpty ? source.sizeLabel : 'Preparing download…';

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          key: const ValueKey('update-download-card'),
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
          decoration: BoxDecoration(
            color: _kCardBg,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: _kCobaltBright.withValues(alpha: 0.28),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: _kCobaltDeep.withValues(alpha: 0.22),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _statusLabel(),
                      style: GoogleFonts.dmSans(
                        color: Colors.white,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    percentText,
                    key: const ValueKey('update-progress-percent'),
                    style: GoogleFonts.dmSans(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _LiquidProgressBar(
                value: barValue,
                indeterminate: p == null && source.phase != NwsbUpdatePhase.verifying,
                sheenCtrl: sheenCtrl,
              ),
              const SizedBox(height: 10),
              Text(
                sizeText,
                style: GoogleFonts.dmSans(
                  color: const Color(0xFF9AA6CC),
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
        if (onBackground != null) ...[
          SizedBox(height: compact ? 6 : 10),
          TextButton(
            key: const ValueKey('update-background-button'),
            onPressed: onBackground,
            style: TextButton.styleFrom(
              foregroundColor: _kMutedAction,
              minimumSize: const Size(140, 40),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              shape: const StadiumBorder(),
            ),
            child: Text(
              'Continue in background',
              style: GoogleFonts.dmSans(
                color: _kMutedAction,
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ] else
          SizedBox(height: compact ? 8 : 14),
      ],
    );
  }
}

class _LiquidProgressBar extends StatelessWidget {
  const _LiquidProgressBar({
    required this.value,
    required this.indeterminate,
    required this.sheenCtrl,
  });

  final double value;
  final bool indeterminate;
  final AnimationController sheenCtrl;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 10,
      decoration: BoxDecoration(
        color: _kTrackBg,
        borderRadius: BorderRadius.circular(999),
      ),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final maxW = constraints.maxWidth;
          return AnimatedBuilder(
            animation: sheenCtrl,
            builder: (context, _) {
              final shimmerX = (sheenCtrl.value * 2.2) - 0.6;
              if (indeterminate) {
                final segW = maxW * 0.36;
                final left = ((sheenCtrl.value * (maxW + segW)) - segW);
                return Stack(
                  children: [
                    Positioned(
                      left: left,
                      top: 0,
                      bottom: 0,
                      width: segW,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          gradient: const LinearGradient(
                            colors: [_kCobaltDeep, _kCobaltBright, _kCobaltGlow],
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              }
              final fillW = (maxW * value).clamp(10.0, maxW);
              return Align(
                alignment: Alignment.centerLeft,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutCubic,
                  width: fillW,
                  height: 10,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    gradient: const LinearGradient(
                      colors: [_kCobaltDeep, _kCobaltBright, _kCobaltGlow],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _kCobaltBright.withValues(alpha: 0.55),
                        blurRadius: 10,
                        offset: const Offset(0, 0),
                      ),
                    ],
                  ),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      gradient: LinearGradient(
                        begin: Alignment(shimmerX - 0.45, 0),
                        end: Alignment(shimmerX + 0.45, 0),
                        colors: const [
                          Colors.transparent,
                          Color(0x66FFFFFF),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _InstallingStatusBlock extends StatelessWidget {
  const _InstallingStatusBlock({
    super.key,
    required this.orbitCtrl,
    required this.onRetryInstall,
    required this.compact,
  });

  final AnimationController orbitCtrl;
  final VoidCallback onRetryInstall;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          key: const ValueKey('update-installing-card'),
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          decoration: BoxDecoration(
            color: const Color(0xFF131C46),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: _kCobaltBright.withValues(alpha: 0.45),
              width: 1.1,
            ),
            boxShadow: [
              BoxShadow(
                color: _kCobaltBright.withValues(alpha: 0.22),
                blurRadius: 28,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: [
              SizedBox(
                width: 34,
                height: 34,
                child: AnimatedBuilder(
                  animation: orbitCtrl,
                  builder: (context, _) => CustomPaint(
                    painter: _MiniOrbitalSpinnerPainter(progress: orbitCtrl.value),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Installing update…',
                      style: GoogleFonts.dmSans(
                        color: Colors.white,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Approve the system prompt to finish.',
                      style: GoogleFonts.dmSans(
                        color: const Color(0xFF9AA6CC),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: compact ? 6 : 10),
        TextButton(
          key: const ValueKey('update-reopen-installer-button'),
          onPressed: onRetryInstall,
          style: TextButton.styleFrom(
            foregroundColor: _kCobaltGlow,
            minimumSize: const Size(140, 40),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            shape: const StadiumBorder(),
          ),
          child: Text(
            'Open installer again',
            style: GoogleFonts.dmSans(
              color: _kCobaltGlow,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _DownloadSheenPainter extends CustomPainter {
  const _DownloadSheenPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final sweep = (progress * 2.4) - 0.7;
    final rect = Offset.zero & size;
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment(sweep - 0.45, -1.0),
        end: Alignment(sweep + 0.45, 1.0),
        colors: [
          Colors.transparent,
          _kCobaltGlow.withValues(alpha: 0.16),
          Colors.white.withValues(alpha: 0.12),
          _kCobaltBright.withValues(alpha: 0.14),
          Colors.transparent,
        ],
        stops: const [0.0, 0.36, 0.50, 0.64, 1.0],
      ).createShader(rect);
    canvas.drawRect(rect, paint);
  }

  @override
  bool shouldRepaint(_DownloadSheenPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _InstallingOrbitalPainter extends CustomPainter {
  const _InstallingOrbitalPainter({
    required this.orbit,
    required this.pulse,
  });

  final double orbit;
  final double pulse;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.48);
    final baseR = math.min(size.width, size.height) * 0.25;

    // Soft outer halo
    final haloPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          _kCobaltBright.withValues(alpha: 0.22 + pulse * 0.10),
          _kCobaltDeep.withValues(alpha: 0.08),
          Colors.transparent,
        ],
        stops: const [0.0, 0.58, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: baseR * 1.9));
    canvas.drawCircle(center, baseR * 1.9, haloPaint);

    // Three concentric glowing cobalt orbital rings
    final radii = [baseR * 0.85, baseR * 1.18, baseR * 1.50];
    final speeds = [1.0, -0.75, 0.5];
    final alphas = [0.85, 0.58, 0.36];

    for (var i = 0; i < radii.length; i++) {
      final r = radii[i] + (i == 2 ? pulse * 5.0 : 0.0);
      final rect = Rect.fromCircle(center: center, radius: r);
      final startAngle = orbit * math.pi * 2 * speeds[i] + i * 1.1;

      final trackPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = i == 0 ? 2.2 : 1.5
        ..color = _kCobaltGlow.withValues(alpha: 0.12);
      canvas.drawCircle(center, r, trackPaint);

      final arcPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = i == 0 ? 3.0 : 2.0
        ..strokeCap = StrokeCap.round
        ..shader = SweepGradient(
          startAngle: startAngle,
          endAngle: startAngle + math.pi * 1.4,
          colors: [
            Colors.transparent,
            _kCobaltBright.withValues(alpha: alphas[i] * 0.65),
            _kCobaltGlow.withValues(alpha: alphas[i]),
            Colors.white.withValues(alpha: alphas[i] * 0.9),
          ],
          stops: const [0.0, 0.45, 0.82, 1.0],
          transform: GradientRotation(startAngle),
        ).createShader(rect);
      canvas.drawArc(rect, startAngle, math.pi * 1.25, false, arcPaint);
    }

    // Center glowing checkmark-ready badge
    final badgeR = baseR * 0.42;
    final badgeFill = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xEE182660), Color(0xEE0E1538)],
      ).createShader(Rect.fromCircle(center: center, radius: badgeR));
    canvas.drawCircle(center, badgeR, badgeFill);

    final badgeBorder = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = _kCobaltGlow.withValues(alpha: 0.72);
    canvas.drawCircle(center, badgeR, badgeBorder);

    // Crisp upward install/ready chevron + check accent inside the badge
    final checkPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = Colors.white;
    final path = Path()
      ..moveTo(center.dx - badgeR * 0.34, center.dy + badgeR * 0.02)
      ..lineTo(center.dx - badgeR * 0.08, center.dy + badgeR * 0.28)
      ..lineTo(center.dx + badgeR * 0.38, center.dy - badgeR * 0.22);
    canvas.drawPath(path, checkPaint);
  }

  @override
  bool shouldRepaint(_InstallingOrbitalPainter oldDelegate) =>
      oldDelegate.orbit != orbit || oldDelegate.pulse != pulse;
}

class _MiniOrbitalSpinnerPainter extends CustomPainter {
  const _MiniOrbitalSpinnerPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = (size.shortestSide / 2) - 2.5;
    final rect = Rect.fromCircle(center: center, radius: r);
    final start = progress * math.pi * 2;

    canvas.drawCircle(
      center,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = _kCobaltBright.withValues(alpha: 0.20),
    );
    canvas.drawArc(
      rect,
      start,
      math.pi * 1.35,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.8
        ..strokeCap = StrokeCap.round
        ..color = _kCobaltGlow,
    );
    canvas.drawCircle(
      center,
      3.5,
      Paint()..color = Colors.white.withValues(alpha: 0.90),
    );
  }

  @override
  bool shouldRepaint(_MiniOrbitalSpinnerPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
