/// Full-screen NowssB app update experience in the Gambarino style Ribon chose
/// (Instagram post DebwyFPiHMk): a periwinkle (#787DCC) hero with an editorial
/// serif readout and a vertical-bar progress visualiser, over a matte charcoal
/// (#181818) lower half with rounded step cards and white checkmark tiles.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../app_update.dart';

const Color kUpdatePeriwinkle = Color(0xFF787DCC);
const Color _kPeriwinkleTop = Color(0xFF898EDD);
const Color _kPeriwinkleBottom = Color(0xFF6E73C4);
const Color _kCanvas = Color(0xFF181818);
const Color _kCard = Color(0xFF262626);
const Color _kInk = Color(0xFF1F1F1F);
const Color _kOnPeriwinkle = Color(0xD1FFFFFF);
const Color _kOnCharcoal = Color(0x94FFFFFF);

const String _kSerif = 'InstrumentSerif';

TextStyle _serif(double size, {Color color = Colors.white, double height = 1.0}) => TextStyle(
      fontFamily: _kSerif,
      fontFamilyFallback: const ['CormorantGaramond', 'serif'],
      fontSize: size,
      height: height,
      color: color,
      letterSpacing: -0.3,
    );

TextStyle _sans(double size, {Color color = Colors.white, FontWeight weight = FontWeight.w500}) =>
    GoogleFonts.dmSans(fontSize: size, color: color, fontWeight: weight, height: 1.25);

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

  /// Build number of the offered update, or null when unknown.
  int? get build;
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
  int? get build => _updater.available?.build;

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

String _mb(int bytes) =>
    '${(bytes / (1024 * 1024)).toStringAsFixed(bytes >= 100 * 1024 * 1024 ? 0 : 1)} MB';

/// Full-screen update experience for both optional and required updates.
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

  /// Called for "Not now", the close button and "Continue in background".
  final VoidCallback? onDismiss;

  @override
  State<NowssBUpdateScreen> createState() => _NowssBUpdateScreenState();
}

class _NowssBUpdateScreenState extends State<NowssBUpdateScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _motion;

  NwsbUpdateSource get _source => widget.source ?? NwsbUpdaterSource.instance;

  bool get _isRequired => widget.requiredUpdate ?? _source.requiredUpdate;

  @override
  void initState() {
    super.initState();
    _motion = AnimationController(vsync: this, duration: const Duration(milliseconds: 4200))..repeat();
  }

  @override
  void dispose() {
    _motion.dispose();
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

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: _kCanvas,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: PopScope(
        canPop: !_isRequired,
        child: Scaffold(
          backgroundColor: _kCanvas,
          body: AnimatedBuilder(
            animation: Listenable.merge([_source, _motion]),
            builder: (context, _) => _buildBody(context),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    final src = _source;
    final mq = MediaQuery.of(context);
    return LayoutBuilder(builder: (context, c) {
      final h = c.maxHeight;
      final w = c.maxWidth;
      final tablet = w >= 720;
      final compact = h < 720;
      // Release notes add a card below, so give the lower half more room.
      final withNotes = src.phase == NwsbUpdatePhase.idle && src.notes.isNotEmpty;
      final double heroH;
      if (tablet) {
        heroH = withNotes ? (h * 0.40).clamp(270.0, 340.0) : (h * 0.52).clamp(300.0, 440.0);
      } else if (withNotes) {
        heroH = (h * 0.40).clamp(270.0, 420.0);
      } else {
        heroH = (h * (compact ? 0.47 : 0.49)).clamp(300.0, 520.0);
      }
      final contentW = tablet ? 560.0 : w;

      return Column(
        children: [
          SizedBox(
            height: heroH,
            width: double.infinity,
            child: _Hero(
              source: src,
              t: _motion.value,
              topInset: mq.padding.top,
              compact: compact,
              contentWidth: contentW,
              requiredUpdate: _isRequired,
              onClose: _handleDismiss,
            ),
          ),
          Expanded(
            child: Center(
              child: SizedBox(
                width: contentW,
                child: _LowerHalf(
                  source: src,
                  t: _motion.value,
                  compact: compact,
                  bottomInset: mq.padding.bottom,
                  requiredUpdate: _isRequired,
                  onDismiss: _handleDismiss,
                ),
              ),
            ),
          ),
        ],
      );
    });
  }
}

// ---------------------------------------------------------------------------
// Hero
// ---------------------------------------------------------------------------

class _Hero extends StatelessWidget {
  const _Hero({
    required this.source,
    required this.t,
    required this.topInset,
    required this.compact,
    required this.contentWidth,
    required this.requiredUpdate,
    required this.onClose,
  });

  final NwsbUpdateSource source;
  final double t;
  final double topInset;
  final bool compact;
  final double contentWidth;
  final bool requiredUpdate;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final phase = source.phase;
    final downloading = phase == NwsbUpdatePhase.downloading ||
        phase == NwsbUpdatePhase.retrying ||
        phase == NwsbUpdatePhase.verifying;
    final pct = ((source.progress ?? 0) * 100).floor();
    final build = source.build;
    final versionLine = build == null ? 'Latest release' : 'Build $build';
    final totalBytes = source.total > 0 ? source.total : 0;

    final String big;
    final String small;
    switch (phase) {
      case NwsbUpdatePhase.idle:
        big = 'Update';
        small = 'available';
      case NwsbUpdatePhase.downloading:
        big = '$pct%';
        small = totalBytes > 0 ? '${_mb(source.received)} of ${_mb(totalBytes)}' : 'Downloading';
      case NwsbUpdatePhase.retrying:
        big = '$pct%';
        small = 'Reconnecting…';
      case NwsbUpdatePhase.verifying:
        big = '100%';
        small = 'Checking download';
      case NwsbUpdatePhase.ready:
        big = 'Ready';
        small = 'to install';
      case NwsbUpdatePhase.installing:
        big = 'Installing';
        small = 'Opening installer';
      case NwsbUpdatePhase.failed:
        big = 'Paused';
        small = totalBytes > 0 ? 'at $pct%' : 'Download stopped';
    }

    final String badge;
    switch (phase) {
      case NwsbUpdatePhase.idle:
        badge = requiredUpdate ? 'Required' : 'New';
      case NwsbUpdatePhase.downloading:
        badge = 'Live';
      case NwsbUpdatePhase.retrying:
        badge = 'Retrying';
      case NwsbUpdatePhase.verifying:
        badge = 'Checking';
      case NwsbUpdatePhase.ready:
        badge = 'Ready';
      case NwsbUpdatePhase.installing:
        badge = 'Installing';
      case NwsbUpdatePhase.failed:
        badge = 'Paused';
    }

    final side = compact ? 18.0 : 22.0;

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_kPeriwinkleTop, kUpdatePeriwinkle, _kPeriwinkleBottom],
            stops: [0.0, 0.45, 1.0],
          ),
        ),
        child: Center(
          child: SizedBox(
            width: contentWidth,
            child: Padding(
              padding: EdgeInsets.fromLTRB(side, topInset + (compact ? 10 : 16), side, compact ? 12 : 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white.withValues(alpha: 0.55), width: 1.5),
                        ),
                        child: ClipOval(
                          child: Image.asset(
                            'assets/icons/nowssb-mark-v2.png',
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const ColoredBox(color: Colors.white),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('NowssB Update', style: _serif(19)),
                            Text(versionLine, style: _sans(12.5, color: _kOnPeriwinkle)),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(99)),
                        child: Text(badge, style: _sans(12.5, color: _kInk, weight: FontWeight.w600)),
                      ),
                      if (!requiredUpdate) ...[
                        const SizedBox(width: 8),
                        Semantics(
                          button: true,
                          label: 'Close',
                          child: GestureDetector(
                            key: const ValueKey('update-close-button'),
                            behavior: HitTestBehavior.opaque,
                            onTap: onClose,
                            child: Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white.withValues(alpha: 0.16),
                                border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
                              ),
                              child: const Icon(Icons.close_rounded, size: 18, color: Colors.white),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  SizedBox(height: compact ? 14 : 22),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 260),
                            child: Text(big, key: ValueKey(big.endsWith('%') ? 'pct' : big), style: _serif(compact ? 54 : 64)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          small,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _sans(compact ? 14 : 15.5, color: _kOnPeriwinkle, weight: FontWeight.w500),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: compact ? 6 : 10),
                  Expanded(
                    child: _BarVisualizer(
                      phase: phase,
                      progress: downloading || phase == NwsbUpdatePhase.failed ? (source.progress ?? 0) : null,
                      t: t,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BarVisualizer extends StatelessWidget {
  const _BarVisualizer({required this.phase, required this.progress, required this.t});

  final NwsbUpdatePhase phase;

  /// Null when the active marker should sit at the end (idle shows none).
  final double? progress;
  final double t;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: CustomPaint(
            key: const ValueKey('update-bar-visualizer'),
            size: Size.infinite,
            painter: _BarsPainter(phase: phase, progress: progress, t: t),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (final l in const ['0%', '25%', '50%', '75%', '100%'])
              Text(l, style: _sans(10.5, color: const Color(0xCFFFFFFF), weight: FontWeight.w500)),
          ],
        ),
      ],
    );
  }
}

class _BarsPainter extends CustomPainter {
  _BarsPainter({required this.phase, required this.progress, required this.t});

  final NwsbUpdatePhase phase;
  final double? progress;
  final double t;

  static const int count = 40;

  double _base(int i) {
    // Deterministic sound-wave like silhouette, similar to the reference.
    final x = i / (count - 1);
    final a = 0.5 + 0.5 * math.sin(i * 1.7 + 0.4);
    final b = 0.5 + 0.5 * math.sin(i * 0.53 + 2.1);
    final c = 0.5 + 0.5 * math.sin(i * 3.1);
    final envelope = 0.75 + 0.25 * math.sin(x * math.pi);
    return (0.22 + 0.62 * (0.45 * a + 0.35 * b + 0.2 * c)) * envelope;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    const pillSpace = 30.0;
    const chartTop = pillSpace;
    final chartH = math.max(10.0, size.height - chartTop);
    final slot = size.width / count;
    final barW = math.max(2.0, slot * 0.34);
    final tau = t * 2 * math.pi;

    final downloading = phase == NwsbUpdatePhase.downloading ||
        phase == NwsbUpdatePhase.retrying ||
        phase == NwsbUpdatePhase.verifying ||
        phase == NwsbUpdatePhase.failed;
    final installing = phase == NwsbUpdatePhase.installing;
    final done = phase == NwsbUpdatePhase.ready;
    final idle = phase == NwsbUpdatePhase.idle;

    final p = (progress ?? 0).clamp(0.0, 1.0);
    final showActive = !idle;
    final activeP = downloading ? p : 1.0;
    final activeIndex = showActive ? (activeP * (count - 1)).round() : -1;

    double activeTop = 0;
    double activeX = 0;

    for (var i = 0; i < count; i++) {
      var hgt = _base(i);
      double alpha;
      if (idle) {
        final breath = 0.5 + 0.5 * math.sin(tau - i * 0.28);
        hgt *= 0.86 + 0.14 * breath;
        alpha = 0.26 + 0.22 * breath;
      } else if (downloading) {
        alpha = i < activeIndex ? 0.72 : 0.22;
        if (phase == NwsbUpdatePhase.retrying) alpha *= 0.8;
      } else if (installing) {
        final pos = (t * 2) % 1.0;
        final x = i / (count - 1);
        var d = (x - pos).abs();
        d = math.min(d, 1 - d);
        final glow = math.exp(-d * d * 60);
        alpha = 0.5 + 0.45 * glow;
      } else if (done) {
        alpha = 0.7;
      } else {
        alpha = 0.5;
      }

      final bh = chartH * hgt.clamp(0.12, 1.0);
      final x = slot * i + (slot - barW) / 2;
      final top = size.height - bh;
      final isActive = i == activeIndex;
      if (isActive) {
        activeTop = chartTop + chartH * 0.04;
        activeX = x + barW / 2;
        continue;
      }
      final r = Radius.circular(barW / 2);
      canvas.drawRRect(
        RRect.fromRectAndCorners(Rect.fromLTWH(x, top, barW, bh), topLeft: r, topRight: r),
        Paint()..color = Colors.white.withValues(alpha: alpha),
      );
    }

    canvas.drawLine(
      Offset(0, size.height - 0.5),
      Offset(size.width, size.height - 0.5),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.18)
        ..strokeWidth = 1,
    );

    if (showActive) {
      final aw = barW + 1.2;
      final rect = Rect.fromLTWH(activeX - aw / 2, activeTop, aw, size.height - activeTop);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect.inflate(3), Radius.circular(aw)),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.18)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
      canvas.drawRRect(
        RRect.fromRectAndCorners(rect, topLeft: Radius.circular(aw / 2), topRight: Radius.circular(aw / 2)),
        Paint()..color = Colors.white,
      );

      final String label;
      if (downloading) {
        label = '${(p * 100).floor()}';
      } else if (installing) {
        label = '···';
      } else if (done) {
        label = '✓';
      } else {
        label = '100';
      }
      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: GoogleFonts.dmSans(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.white),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final pw = math.max(28.0, tp.width + 14);
      const ph = 21.0;
      final cx = activeX.clamp(pw / 2, size.width - pw / 2);
      final pill = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, activeTop - ph / 2 - 6), width: pw, height: ph),
        const Radius.circular(ph / 2),
      );
      canvas.drawRRect(pill, Paint()..color = _kInk);
      tp.paint(canvas, Offset(cx - tp.width / 2, activeTop - ph / 2 - 6 - tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(covariant _BarsPainter old) =>
      old.t != t || old.progress != progress || old.phase != phase;
}

// ---------------------------------------------------------------------------
// Lower half
// ---------------------------------------------------------------------------

enum _StepState { pending, active, done, paused }

class _LowerHalf extends StatelessWidget {
  const _LowerHalf({
    required this.source,
    required this.t,
    required this.compact,
    required this.bottomInset,
    required this.requiredUpdate,
    required this.onDismiss,
  });

  final NwsbUpdateSource source;
  final double t;
  final bool compact;
  final double bottomInset;
  final bool requiredUpdate;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final phase = source.phase;
    final build = source.build;
    final total = source.total;
    final sizeText = total > 0 ? _mb(total) : '';
    final versionBits = <String>[
      if (build != null) 'Build $build',
      if (sizeText.isNotEmpty) sizeText,
    ];

    final downloaded = phase == NwsbUpdatePhase.ready || phase == NwsbUpdatePhase.installing;

    final _StepState dlState;
    final String dlSub;
    switch (phase) {
      case NwsbUpdatePhase.idle:
        dlState = _StepState.pending;
        dlSub = 'Ready to download';
      case NwsbUpdatePhase.downloading:
        dlState = _StepState.active;
        dlSub = total > 0 ? '${_mb(source.received)} of ${_mb(total)}' : 'Downloading…';
      case NwsbUpdatePhase.retrying:
        dlState = _StepState.active;
        dlSub = 'Connection lost — retrying automatically';
      case NwsbUpdatePhase.verifying:
        dlState = _StepState.active;
        dlSub = 'Checking the download';
      case NwsbUpdatePhase.failed:
        dlState = _StepState.paused;
        dlSub = 'Paused — tap Try again to resume';
      case NwsbUpdatePhase.ready:
      case NwsbUpdatePhase.installing:
        dlState = _StepState.done;
        dlSub = 'Downloaded & verified';
    }

    final _StepState inState;
    final String inSub;
    switch (phase) {
      case NwsbUpdatePhase.ready:
        inState = _StepState.pending;
        inSub = 'Tap Install now to finish';
      case NwsbUpdatePhase.installing:
        inState = _StepState.active;
        inSub = 'Approve the Android prompt to finish';
      default:
        inState = _StepState.pending;
        inSub = 'Starts automatically after download';
    }

    final String cta;
    final Key ctaKey;
    final VoidCallback? ctaAction;
    var secondary = requiredUpdate ? null : 'Not now';
    switch (phase) {
      case NwsbUpdatePhase.idle:
        cta = 'Update now';
        ctaKey = const ValueKey('update-cta-button');
        ctaAction = source.startDownload;
      case NwsbUpdatePhase.downloading:
      case NwsbUpdatePhase.retrying:
      case NwsbUpdatePhase.verifying:
        if (requiredUpdate) {
          cta = 'Downloading…';
          ctaKey = const ValueKey('update-busy-button');
          ctaAction = null;
        } else {
          cta = 'Continue in background';
          ctaKey = const ValueKey('update-background-button');
          ctaAction = onDismiss;
          secondary = null;
        }
      case NwsbUpdatePhase.ready:
        cta = 'Install now';
        ctaKey = const ValueKey('update-install-button');
        ctaAction = source.startInstall;
      case NwsbUpdatePhase.installing:
        cta = 'Open installer again';
        ctaKey = const ValueKey('update-reopen-installer-button');
        ctaAction = source.startInstall;
      case NwsbUpdatePhase.failed:
        cta = 'Try again';
        ctaKey = const ValueKey('update-retry-button');
        ctaAction = source.startDownload;
    }

    final gap = compact ? 8.0 : 10.0;
    final showNotes = phase == NwsbUpdatePhase.idle && source.notes.isNotEmpty;
    final title = showNotes ? "What's new" : 'Update progress';

    return Padding(
      padding: EdgeInsets.fromLTRB(16, compact ? 14 : 20, 16, bottomInset + (compact ? 8 : 14)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: 4, bottom: 10),
                    child: Text(title, style: _serif(compact ? 26 : 30)),
                  ),
                  if (showNotes) ...[
                    Container(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                      decoration: BoxDecoration(
                        color: _kCard,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
                      ),
                      child: Text(
                        source.notes,
                        maxLines: 4,
                        overflow: TextOverflow.ellipsis,
                        style: _sans(13.5, color: const Color(0xCCFFFFFF), weight: FontWeight.w400),
                      ),
                    ),
                    SizedBox(height: gap),
                  ],
                  _StepCard(
                    key: const ValueKey('update-step-release'),
                    title: 'Latest release found',
                    subtitle: versionBits.isEmpty ? 'Ready for you' : versionBits.join(' · '),
                    state: _StepState.done,
                    t: t,
                    compact: compact,
                  ),
                  SizedBox(height: gap),
                  _StepCard(
                    key: const ValueKey('update-step-download'),
                    title: downloaded ? 'Download complete' : 'Download update',
                    subtitle: dlSub,
                    state: dlState,
                    progress: source.progress,
                    t: t,
                    compact: compact,
                  ),
                  SizedBox(height: gap),
                  _StepCard(
                    key: const ValueKey('update-step-install'),
                    title: 'Install NowssB',
                    subtitle: inSub,
                    state: inState,
                    t: t,
                    compact: compact,
                  ),
                  if (phase == NwsbUpdatePhase.failed && source.message.isNotEmpty) ...[
                    SizedBox(height: gap),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Text(source.message, style: _sans(12.5, color: _kOnCharcoal)),
                    ),
                  ],
                ],
              ),
            ),
          ),
          SizedBox(height: compact ? 8 : 12),
          _CtaButton(
            key: ctaKey,
            label: cta,
            onTap: ctaAction,
            busy: ctaAction == null,
          ),
          if (secondary != null)
            GestureDetector(
              key: const ValueKey('update-dismiss-button'),
              behavior: HitTestBehavior.opaque,
              onTap: onDismiss,
              child: Padding(
                padding: const EdgeInsets.only(top: 10, bottom: 2),
                child: Center(child: Text(secondary, style: _sans(14, color: _kOnCharcoal, weight: FontWeight.w500))),
              ),
            )
          else
            const SizedBox(height: 6),
        ],
      ),
    );
  }
}

class _StepCard extends StatelessWidget {
  const _StepCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.state,
    required this.t,
    required this.compact,
    this.progress,
  });

  final String title;
  final String subtitle;
  final _StepState state;
  final double t;
  final bool compact;
  final double? progress;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(16, compact ? 10 : 13, 12, compact ? 10 : 13),
      decoration: BoxDecoration(
        color: _kCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _sans(compact ? 15 : 16.5, weight: FontWeight.w500)),
                const SizedBox(height: 2),
                Text(subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _sans(compact ? 12 : 13, color: _kOnCharcoal, weight: FontWeight.w400)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          _StepTile(state: state, t: t, progress: progress),
        ],
      ),
    );
  }
}

class _StepTile extends StatelessWidget {
  const _StepTile({required this.state, required this.t, this.progress});

  final _StepState state;
  final double t;
  final double? progress;

  @override
  Widget build(BuildContext context) {
    const size = 38.0;
    final radius = BorderRadius.circular(11);
    switch (state) {
      case _StepState.done:
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(color: Colors.white, borderRadius: radius),
          child: const Icon(Icons.check_rounded, color: _kInk, size: 22),
        );
      case _StepState.active:
        final pulse = 0.5 + 0.5 * math.sin(t * 2 * math.pi * 2);
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.08 + 0.06 * pulse),
            borderRadius: radius,
            border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
          ),
          alignment: Alignment.center,
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              value: progress != null && progress! > 0 ? progress : null,
              strokeWidth: 2.2,
              color: Colors.white,
              backgroundColor: Colors.white.withValues(alpha: 0.18),
            ),
          ),
        );
      case _StepState.paused:
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.08),
            borderRadius: radius,
            border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
          ),
          child: const Icon(Icons.pause_rounded, color: Colors.white, size: 20),
        );
      case _StepState.pending:
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: Colors.white.withValues(alpha: 0.16), width: 1.2),
          ),
        );
    }
  }
}

class _CtaButton extends StatelessWidget {
  const _CtaButton({super.key, required this.label, required this.onTap, required this.busy});

  final String label;
  final VoidCallback? onTap;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          height: 54,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: busy ? Colors.white.withValues(alpha: 0.14) : Colors.white,
            borderRadius: BorderRadius.circular(99),
          ),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: Text(
              label,
              key: ValueKey(label),
              style: _sans(16, color: busy ? Colors.white : _kInk, weight: FontWeight.w600),
            ),
          ),
        ),
      ),
    );
  }
}
