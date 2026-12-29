/// Full-screen NowssB app update experience in the dark OLED + frosted
/// luminous glass orb + cobalt-rimmed dark glass card style Ribon chose
/// (Instagram post DYCp1ScDMvB, slide 9): a near-black dot-grid canvas, a
/// two-line editorial header, a row of three frosted glass orbs, and a large
/// cobalt-blue rimmed glass card holding the dual-dial progress graphic,
/// plain-language release notes and the three-control action row.
library;

import '../theme/grove.dart';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../app_update.dart';
import 'nowssb_logo.dart';
import 'nwsb_icon.dart';
import 'unique_orb.dart';

const Color kUpdateCanvas = Color(0xFFF3F1EC);
const Color _kInk = Color(0xFF1C1C1C);
const Color _kMuted = Color(0xFF6E6A64);
const Color _kFaint = Color(0xFF9A958C);
const Color _kCobaltRim = Color(0xFFFFFFFF);
const Color _kCobaltDeep = Color(0xFFE7E2DA);
const Color _kPillTop = Color(0xFFFFFFFF);
const Color _kPillBottom = Color(0xFFF6F3EE);

TextStyle _sans(
  double size, {
  Color color = _kInk,
  FontWeight weight = FontWeight.w500,
  double height = 1.2,
  double letterSpacing = 0,
}) =>
    GoogleFonts.dmSans(
      fontSize: size,
      color: color,
      fontWeight: weight,
      height: height,
      letterSpacing: letterSpacing,
    );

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

bool _isDownloading(NwsbUpdatePhase p) =>
    p == NwsbUpdatePhase.downloading || p == NwsbUpdatePhase.retrying || p == NwsbUpdatePhase.verifying;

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
    _motion = AnimationController(vsync: this, duration: const Duration(milliseconds: 5200))..repeat();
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

  void _openDetails() {
    final src = _source;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.55),
      isScrollControlled: true,
      builder: (sheetContext) => _DetailsSheet(
        source: src,
        requiredUpdate: _isRequired,
        motion: _motion,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: kUpdateCanvas,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: PopScope(
        canPop: !_isRequired,
        child: Scaffold(
          backgroundColor: kUpdateCanvas,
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
    return Stack(
      fit: StackFit.expand,
      children: [
        const CustomPaint(painter: _DotGridPainter()),
        LayoutBuilder(builder: (context, c) {
          final h = c.maxHeight;
          final w = c.maxWidth;
          final tablet = w >= 720 || (w >= 600 && h >= 600 && w > h * 0.9);
          final contentW = math.min(w, tablet ? 460.0 : 520.0);
          final compact = h < 720;
          return Center(
            child: SizedBox(
              width: contentW,
              height: h,
              child: _Stage(
                source: src,
                t: _motion.value,
                width: contentW,
                height: h,
                topInset: mq.padding.top,
                bottomInset: mq.padding.bottom,
                compact: compact,
                requiredUpdate: _isRequired,
                onDismiss: _handleDismiss,
                onDetails: _openDetails,
              ),
            ),
          );
        }),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Background
// ---------------------------------------------------------------------------

class _DotGridPainter extends CustomPainter {
  const _DotGridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = kUpdateCanvas);
    const step = 13.0;
    final dot = Paint()..color = Colors.black.withValues(alpha: 0.06);
    for (var y = step / 2; y < size.height; y += step) {
      for (var x = step / 2; x < size.width; x += step) {
        canvas.drawCircle(Offset(x, y), 0.7, dot);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DotGridPainter oldDelegate) => false;
}

// ---------------------------------------------------------------------------
// Stage: header + orbs + card
// ---------------------------------------------------------------------------

class _Stage extends StatelessWidget {
  const _Stage({
    required this.source,
    required this.t,
    required this.width,
    required this.height,
    required this.topInset,
    required this.bottomInset,
    required this.compact,
    required this.requiredUpdate,
    required this.onDismiss,
    required this.onDetails,
  });

  final NwsbUpdateSource source;
  final double t;
  final double width;
  final double height;
  final double topInset;
  final double bottomInset;
  final bool compact;
  final bool requiredUpdate;
  final VoidCallback onDismiss;
  final VoidCallback onDetails;

  @override
  Widget build(BuildContext context) {
    final side = compact ? 20.0 : 24.0;
    final orbD = (width * 0.24).clamp(68.0, 92.0);
    final headerTop = topInset + (compact ? 10.0 : 18.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(height: headerTop),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: side),
          child: _Header(
            source: source,
            compact: compact,
            requiredUpdate: requiredUpdate,
            onClose: onDismiss,
          ),
        ),
        SizedBox(height: compact ? 14 : 22),
        Expanded(
          child: LayoutBuilder(builder: (context, c) {
            // The orbs sit fully above the card. They used to run under it.
            final orbBand = orbD * 1.18;
            return Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: orbD * 1.25,
                  child: _OrbRow(diameter: orbD, t: t),
                ),
                Positioned(
                  top: orbBand,
                  left: compact ? 12 : 16,
                  right: compact ? 12 : 16,
                  bottom: bottomInset + (compact ? 10 : 16),
                  child: _GlassCard(
                    source: source,
                    t: t,
                    compact: compact || c.maxHeight < 520,
                    requiredUpdate: requiredUpdate,
                    onDismiss: onDismiss,
                    onDetails: onDetails,
                  ),
                ),
              ],
            );
          }),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.source,
    required this.compact,
    required this.requiredUpdate,
    required this.onClose,
  });

  final NwsbUpdateSource source;
  final bool compact;
  final bool requiredUpdate;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final phase = source.phase;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                requiredUpdate && phase == NwsbUpdatePhase.idle ? 'Required Update' : 'New Update',
                style: _sans(compact ? 24 : 29, color: _kMuted, weight: FontWeight.w300, height: 1.05),
              ),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(
                  children: [
                    NowssBLogo(height: compact ? 28 : 34, color: _kInk),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!requiredUpdate) ...[
                Semantics(
                  button: true,
                  label: 'Close',
                  child: GestureDetector(
                    key: const ValueKey('update-close-button'),
                    behavior: HitTestBehavior.opaque,
                    onTap: onClose,
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.black.withValues(alpha: 0.05),
                        border: Border.all(color: Colors.black.withValues(alpha: 0.08)),
                      ),
                      child: const Icon(Icons.close_rounded, size: 18, color: _kInk),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Frosted glass orbs
// ---------------------------------------------------------------------------

class _OrbRow extends StatelessWidget {
  const _OrbRow({required this.diameter, required this.t});

  final double diameter;
  final double t;

  @override
  Widget build(BuildContext context) {
    final phase = t * 2 * math.pi;
    final d = diameter;
    return Align(
      alignment: Alignment.topCenter,
      child: SizedBox(
        width: d * 3.0,
        height: d * 1.2,
        child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            top: math.sin(phase) * 8,
            child: _Orb(
              asset: 'assets/images/update_orb_coral.png',
              label: 'Sound',
              mark: NwsbMarks.sound,
              size: d * 0.92,
            ),
          ),
          Positioned(
            left: d * 0.98,
            top: math.sin(phase + 2.1) * 8,
            child: _Orb(
              asset: 'assets/images/update_orb_lavender.png',
              label: 'Speak',
              mark: NwsbMarks.word,
              size: d * 0.92,
            ),
          ),
          Positioned(
            left: d * 1.96,
            top: math.sin(phase + 4.2) * 8,
            child: _Orb(
              asset: 'assets/images/update_orb_teal.png',
              label: 'Meditate',
              mark: NwsbMarks.thought,
              size: d * 0.92,
            ),
          ),
        ],
        ),
      ),
    );
  }
}

class _Orb extends StatelessWidget {
  const _Orb({required this.asset, required this.label, required this.mark, required this.size});

  final String asset;
  final String label;
  final String mark;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (groveOn)
            GroveOrbReplacement(seedSlot: label, size: size)
          else
            Image.asset(asset, fit: BoxFit.contain, filterQuality: FilterQuality.high),
          Align(
            alignment: const Alignment(0, -0.08),
            child: NwsbIcon(mark, size: size * 0.28, color: Colors.white),
          ),
          Align(
            alignment: const Alignment(0, 0.40),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: _sans(size * 0.11, color: Colors.white.withValues(alpha: 0.92), weight: FontWeight.w500)
                      .copyWith(shadows: [Shadow(color: Colors.black.withValues(alpha: 0.45), blurRadius: 6)]),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Cobalt-rimmed dark glass card
// ---------------------------------------------------------------------------

class _GlassCard extends StatelessWidget {
  const _GlassCard({
    required this.source,
    required this.t,
    required this.compact,
    required this.requiredUpdate,
    required this.onDismiss,
    required this.onDetails,
  });

  final NwsbUpdateSource source;
  final double t;
  final bool compact;
  final bool requiredUpdate;
  final VoidCallback onDismiss;
  final VoidCallback onDetails;

  @override
  Widget build(BuildContext context) {
    const radius = 34.0;
    final phase = source.phase;

    final String title;
    switch (phase) {
      case NwsbUpdatePhase.idle:
        title = 'Ready to Update';
      case NwsbUpdatePhase.downloading:
        title = 'Getting update…';
      case NwsbUpdatePhase.retrying:
        title = 'Reconnecting…';
      case NwsbUpdatePhase.verifying:
        title = 'Checking Update';
      case NwsbUpdatePhase.ready:
        title = 'Ready to Install';
      case NwsbUpdatePhase.installing:
        title = 'Installing…';
      case NwsbUpdatePhase.failed:
        title = 'Update Paused';
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 28,
            spreadRadius: -8,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 26, sigmaY: 26),
          child: CustomPaint(
            foregroundPainter: const _CardRimPainter(radius: radius),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(radius),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.white.withValues(alpha: 0.78),
                    const Color(0xFFF7F4EE).withValues(alpha: 0.86),
                    Colors.white.withValues(alpha: 0.72),
                  ],
                ),
              ),
              child: _CardContent(
                source: source,
                t: t,
                compact: compact,
                title: title,
                requiredUpdate: requiredUpdate,
                onDismiss: onDismiss,
                onDetails: onDetails,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CardRimPainter extends CustomPainter {
  const _CardRimPainter({required this.radius});

  final double radius;

  /// Inner perimeter bloom: cobalt near the border, fading to nothing within
  /// about [depth] pixels, so the card body stays jet black.
  void _innerBloom(Canvas canvas, Size size, RRect rrect, double depth, double alpha, double blur) {
    canvas.save();
    canvas.clipRRect(rrect);
    final outer = Path()..addRect((Offset.zero & size).inflate(depth * 2));
    final inset = RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(depth),
      Radius.circular(math.max(2.0, radius - depth)),
    );
    final ring = Path.combine(PathOperation.difference, outer, Path()..addRRect(inset));
    canvas.drawPath(
      ring,
      Paint()
        ..color = Colors.white.withValues(alpha: alpha)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur),
    );
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect.deflate(0.8), Radius.circular(radius));

    _innerBloom(canvas, size, rrect, 26, 0.42, 14);
    _innerBloom(canvas, size, rrect, 8, 0.55, 5);

    // Slightly stronger bloom at the top-left corner, like the reference.
    canvas.save();
    canvas.clipRRect(rrect);
    canvas.drawCircle(
      Offset(radius * 0.6, radius * 0.4),
      radius * 2.2,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(radius * 0.6, radius * 0.4),
          radius * 2.2,
          [Colors.white.withValues(alpha: 0.55), const Color(0x00FFFFFF)],
        ),
    );
    canvas.restore();

    // Outer glow hugging the rim.
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..color = Colors.white.withValues(alpha: 0.7)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );

    // Crisp rim line, brightest on the top and left edges.
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..shader = ui.Gradient.linear(
          rect.topLeft,
          rect.bottomRight,
          [
            Colors.white.withValues(alpha: 0.95),
            Colors.white.withValues(alpha: 0.7),
            const Color(0xFFE7E2DA).withValues(alpha: 0.9),
            Colors.white.withValues(alpha: 0.8),
          ],
          const [0, 0.35, 0.7, 1],
        ),
    );
  }

  @override
  bool shouldRepaint(covariant _CardRimPainter oldDelegate) => oldDelegate.radius != radius;
}

class _CardContent extends StatelessWidget {
  const _CardContent({
    required this.source,
    required this.t,
    required this.compact,
    required this.title,
    required this.requiredUpdate,
    required this.onDismiss,
    required this.onDetails,
  });

  final NwsbUpdateSource source;
  final double t;
  final bool compact;
  final String title;
  final bool requiredUpdate;
  final VoidCallback onDismiss;
  final VoidCallback onDetails;

  String _subtitle() {
    final phase = source.phase;
    final total = source.total;
    final pct = ((source.progress ?? 0) * 100).floor();
    switch (phase) {
      case NwsbUpdatePhase.idle:
        if (source.notes.isNotEmpty) return source.notes;
        return requiredUpdate
            ? 'Please update NowssB to keep\nlistening without interruption.'
            : 'A newer NowssB is ready for you,\nwith improvements and fixes.';
      case NwsbUpdatePhase.downloading:
        return total > 0
            ? '${_mb(source.received)} of ${_mb(total)} received.\nKeep NowssB open for a moment.'
            : 'Getting the latest NowssB.\nKeep NowssB open for a moment.';
      case NwsbUpdatePhase.retrying:
        return 'The connection dropped.\nRetrying automatically…';
      case NwsbUpdatePhase.verifying:
        return 'Update received.\nMaking sure everything arrived safely.';
      case NwsbUpdatePhase.ready:
        return 'The update is ready.\nTap Install Now to finish.';
      case NwsbUpdatePhase.installing:
        return 'Approve the install prompt\nto finish updating NowssB.';
      case NwsbUpdatePhase.failed:
        final msg = source.message.trim();
        if (msg.isNotEmpty) return msg;
        return total > 0 ? 'Paused at $pct%. Tap Try Again to resume.' : 'The update stopped. Tap Try Again to resume.';
    }
  }

  @override
  Widget build(BuildContext context) {
    final pad = compact ? 16.0 : 22.0;
    return Padding(
      padding: EdgeInsets.fromLTRB(pad, compact ? 18 : 28, pad, compact ? 14 : 22),
      child: Column(
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 240),
            child: Text(
              title,
              key: ValueKey(title),
              textAlign: TextAlign.center,
              style: _sans(compact ? 21 : 24, weight: FontWeight.w500, letterSpacing: -0.2),
            ),
          ),
          Expanded(
            child: LayoutBuilder(builder: (context, c) {
              final dialH = math.min(c.maxHeight * 0.62, c.maxWidth * 0.46);
              return Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    height: math.max(90.0, dialH),
                    width: double.infinity,
                    child: _DualDial(source: source, t: t),
                  ),
                  SizedBox(height: compact ? 14 : 26),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      _subtitle(),
                      textAlign: TextAlign.center,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: _sans(compact ? 13 : 14.5, color: _kMuted, weight: FontWeight.w400, height: 1.4)
                          .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                    ),
                  ),
                ],
              );
            }),
          ),
          _ActionRow(
            source: source,
            compact: compact,
            requiredUpdate: requiredUpdate,
            onDismiss: onDismiss,
            onDetails: onDetails,
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Dual dial: metallic sweep dial + dotted orbit with fiery glass core
// ---------------------------------------------------------------------------

class _DualDial extends StatelessWidget {
  const _DualDial({required this.source, required this.t});

  final NwsbUpdateSource source;
  final double t;

  @override
  Widget build(BuildContext context) {
    final phase = source.phase;
    final p = (source.progress ?? 0).clamp(0.0, 1.0);

    // Left dial sweep: idle shows the elegant ready half sweep from the
    // reference; downloading follows real progress; finished states are full.
    final double sweep;
    switch (phase) {
      case NwsbUpdatePhase.idle:
        sweep = 0.5;
      case NwsbUpdatePhase.downloading:
      case NwsbUpdatePhase.retrying:
      case NwsbUpdatePhase.failed:
        sweep = p;
      case NwsbUpdatePhase.verifying:
      case NwsbUpdatePhase.ready:
      case NwsbUpdatePhase.installing:
        sweep = 1.0;
    }

    final build = source.build;
    final String core;
    switch (phase) {
      case NwsbUpdatePhase.idle:
        core = build == null ? 'New' : '$build';
      case NwsbUpdatePhase.downloading:
      case NwsbUpdatePhase.retrying:
      case NwsbUpdatePhase.failed:
        core = '${(p * 100).floor()}%';
      case NwsbUpdatePhase.verifying:
        core = '100%';
      case NwsbUpdatePhase.ready:
        core = 'Ready';
      case NwsbUpdatePhase.installing:
        core = '···';
    }

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: sweep),
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) => Semantics(
        label: core,
        child: CustomPaint(
        key: const ValueKey('update-dual-dial'),
        painter: _DualDialPainter(sweep: value, core: core, t: t, phase: phase),
      ),
      ),
    );
  }
}

class _DualDialPainter extends CustomPainter {
  _DualDialPainter({required this.sweep, required this.core, required this.t, required this.phase});

  final double sweep;
  final String core;
  final double t;
  final NwsbUpdatePhase phase;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    // Reference proportions: left disc radius ~ r, orbit radius ~1.13 r,
    // centres separated by ~2.05 r.
    final r = math.min(size.height / 2.3, size.width / 4.5);
    final cy = size.height / 2;
    final leftC = Offset(size.width / 2 - r * 1.02, cy);
    final rightC = Offset(size.width / 2 + r * 1.05, cy);

    _paintSweepDial(canvas, leftC, r);
    _paintOrbit(canvas, rightC, r);
  }

  void _paintSweepDial(Canvas canvas, Offset c, double r) {
    final rect = Rect.fromCircle(center: c, radius: r);
    final s = sweep.clamp(0.0, 1.0);
    // The razor seam sits at the leading edge of the sweep. At the idle
    // "ready" half sweep it lies at 3 o'clock, matching the reference.
    final seam = s >= 0.999 ? 0.0 : s * 2 * math.pi - math.pi;

    // True 360° conic sweep: luminous brushed silver just after the seam,
    // easing through steel grey and ending in dark charcoal just before it.
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = ui.Gradient.sweep(
          c,
          const [
            Color(0xFFF1F1F2),
            Color(0xFFE8E8EA),
            Color(0xFFD6D7D9),
            Color(0xFFB8B9BD),
            Color(0xFF96979C),
            Color(0xFF707176),
            Color(0xFF56575C),
            Color(0xFF3E3F44),
            Color(0xFF34353A),
          ],
          const [0.0, 0.10, 0.25, 0.40, 0.55, 0.70, 0.84, 0.955, 1.0],
          TileMode.clamp,
          seam,
          seam + 2 * math.pi,
        ),
    );

    // Brushed metallic sheen, soft and off-centre.
    canvas.save();
    canvas.clipPath(Path()..addOval(rect));
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = ui.Gradient.radial(
          c + Offset(-r * 0.35, r * 0.45),
          r * 1.0,
          [Colors.white.withValues(alpha: 0.14), Colors.white.withValues(alpha: 0)],
        ),
    );

    // Crisp seam line from the centre to the edge.
    final edge = c + Offset(math.cos(seam) * r, math.sin(seam) * r);
    canvas.drawLine(
      c,
      edge,
      Paint()
        ..color = const Color(0xFF26272B).withValues(alpha: 0.55)
        ..strokeWidth = 0.8,
    );
    canvas.restore();

    // Thin rim.
    canvas.drawCircle(
      c,
      r - 0.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Colors.black.withValues(alpha: 0.18),
    );

    // Crisp white square ticks at 9 and 3 o'clock, straddling the rim.
    final tick = Paint()..color = const Color(0xFF1C1C1C);
    final ts = r * 0.11;
    for (final dx in [-r, r]) {
      canvas.drawRect(Rect.fromCenter(center: c + Offset(dx, 0), width: ts * 1.25, height: ts), tick);
    }
  }

  void _paintOrbit(Canvas canvas, Offset c, double r) {
    final orbitR = r * 1.13;
    final coreR = r * 0.66;

    // Dotted orbit ring.
    const dots = 72;
    final dotPaint = Paint()..color = Colors.black.withValues(alpha: 0.28);
    for (var i = 0; i < dots; i++) {
      final a = i / dots * 2 * math.pi;
      canvas.drawCircle(c + Offset(math.cos(a) * orbitR, math.sin(a) * orbitR), 0.9, dotPaint);
    }

    // Faint inner guide ring.
    canvas.drawCircle(
      c,
      coreR * 1.22,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Colors.black.withValues(alpha: 0.08),
    );

    // Dark glass core.
    final coreRect = Rect.fromCircle(center: c, radius: coreR);
    canvas.drawCircle(
      c,
      coreR,
      Paint()
        ..shader = ui.Gradient.radial(
          c + Offset(-coreR * 0.2, -coreR * 0.3),
          coreR * 1.3,
          const [Color(0xFF1A1B1F), Color(0xFF0B0C0F), Color(0xFF050507)],
          const [0, 0.7, 1],
        ),
    );

    // Molten amber rim glow: hot spots that drift slowly around the rim.
    final active = _isDownloading(phase) || phase == NwsbUpdatePhase.installing;
    final drift = active ? t * 2 * math.pi : math.sin(t * 2 * math.pi) * 0.25;
    canvas.save();
    canvas.clipPath(Path()..addOval(coreRect.inflate(coreR * 0.02)));
    final spots = <(double, double, Color)>[
      (math.pi * 0.95, 0.55, const Color(0xFFFFB25A)),
      (math.pi * 1.12, 0.35, const Color(0xFFFFF1D6)),
      (math.pi * 0.02, 0.55, const Color(0xFFFF8A2A)),
      (math.pi * 0.18, 0.30, const Color(0xFFFFD9A0)),
      (math.pi * 1.55, 0.40, const Color(0xFFE8641A)),
    ];
    for (final (ang, spread, color) in spots) {
      final a = ang + drift;
      final p = c + Offset(math.cos(a) * coreR, math.sin(a) * coreR);
      canvas.drawCircle(
        p,
        coreR * spread * 1.3,
        Paint()
          ..shader = ui.Gradient.radial(
            p,
            coreR * spread * 1.3,
            [color.withValues(alpha: 0.95), color.withValues(alpha: 0.35), color.withValues(alpha: 0)],
            const [0, 0.4, 1],
          )
          ..blendMode = BlendMode.plus,
      );
    }
    canvas.restore();

    // Outer halo around the core.
    canvas.drawCircle(
      c,
      coreR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..color = const Color(0xFFFF9A45).withValues(alpha: 0.22)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    canvas.drawCircle(
      c,
      coreR - 0.4,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = Colors.white.withValues(alpha: 0.16),
    );

    // Tiny white square tick at 3 o'clock on the orbit.
    final ts = r * 0.11;
    canvas.drawRect(
      Rect.fromCenter(center: c + Offset(orbitR, 0), width: ts * 1.25, height: ts),
      Paint()..color = const Color(0xFF1C1C1C),
    );

    // Core label.
    final tp = TextPainter(
      text: TextSpan(
        text: core,
        style: _sans(
          coreR * (core.length > 3 ? 0.50 : 0.64),
          color: Colors.white,
          weight: FontWeight.w500,
          letterSpacing: 0.2,
        ).copyWith(shadows: const [Shadow(color: Color(0xCC000000), blurRadius: 6)]),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: coreR * 1.8);
    tp.paint(canvas, c - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant _DualDialPainter old) =>
      old.sweep != sweep || old.core != core || old.t != t || old.phase != phase;
}

// ---------------------------------------------------------------------------
// Bottom action row
// ---------------------------------------------------------------------------

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.source,
    required this.compact,
    required this.requiredUpdate,
    required this.onDismiss,
    required this.onDetails,
  });

  final NwsbUpdateSource source;
  final bool compact;
  final bool requiredUpdate;
  final VoidCallback onDismiss;
  final VoidCallback onDetails;

  @override
  Widget build(BuildContext context) {
    final phase = source.phase;
    final downloading = _isDownloading(phase);

    final String cta;
    final Key ctaKey;
    final VoidCallback? ctaAction;
    switch (phase) {
      case NwsbUpdatePhase.idle:
        cta = 'Update Now';
        ctaKey = const ValueKey('update-cta-button');
        ctaAction = source.startDownload;
      case NwsbUpdatePhase.downloading:
      case NwsbUpdatePhase.retrying:
      case NwsbUpdatePhase.verifying:
        if (requiredUpdate) {
          cta = 'Getting update…';
          ctaKey = const ValueKey('update-busy-button');
          ctaAction = null;
        } else {
          cta = 'Continue in Background';
          ctaKey = const ValueKey('update-background-button');
          ctaAction = onDismiss;
        }
      case NwsbUpdatePhase.ready:
        cta = 'Install Now';
        ctaKey = const ValueKey('update-install-button');
        ctaAction = source.startInstall;
      case NwsbUpdatePhase.installing:
        cta = 'Open Installer Again';
        ctaKey = const ValueKey('update-reopen-installer-button');
        ctaAction = source.startInstall;
      case NwsbUpdatePhase.failed:
        cta = 'Try Again';
        ctaKey = const ValueKey('update-retry-button');
        ctaAction = source.startDownload;
    }

    // Right control: retry when paused, otherwise Later (optional only).
    final Widget right;
    if (phase == NwsbUpdatePhase.failed) {
      right = _GlassIconButton(
        key: const ValueKey('update-side-retry-button'),
        icon: Icons.refresh_rounded,
        label: 'Try again',
        onTap: source.startDownload,
      );
    } else if (!requiredUpdate) {
      right = _GlassIconButton(
        key: const ValueKey('update-dismiss-button'),
        icon: downloading ? Icons.keyboard_arrow_down_rounded : Icons.schedule_rounded,
        label: downloading ? 'Continue in background' : 'Not now',
        onTap: onDismiss,
      );
    } else {
      // Required updates keep the same three-control geometry; the right
      // glass tile mirrors What's new instead of offering a dismiss.
      right = _GlassIconButton(
        key: const ValueKey('update-required-info-button'),
        icon: Icons.info_outline_rounded,
        label: 'About this update',
        onTap: onDetails,
      );
    }

    final h = compact ? 60.0 : 68.0;
    return SizedBox(
      height: h + 8,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _GlassIconButton(
            key: const ValueKey('update-details-button'),
            icon: Icons.article_outlined,
            label: "What's new",
            onTap: onDetails,
          ),
          SizedBox(width: compact ? 10 : 14),
          Expanded(
            child: _PillButton(key: ctaKey, label: cta, onTap: ctaAction, busy: ctaAction == null, height: h),
          ),
          SizedBox(width: compact ? 10 : 14),
          right,
        ],
      ),
    );
  }
}

class _GlassIconButton extends StatelessWidget {
  const _GlassIconButton({super.key, required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: 58,
          height: 58,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(19),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFFFFFFF), Color(0xFFF4F1EA)],
            ),
            border: Border.all(color: Colors.white.withValues(alpha: 0.9)),
          ),
          child: Icon(icon, size: 23, color: _kInk),
        ),
      ),
    );
  }
}

class _PillButton extends StatelessWidget {
  const _PillButton({super.key, required this.label, required this.onTap, required this.busy, required this.height});

  final String label;
  final VoidCallback? onTap;
  final bool busy;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: busy ? 0.08 : 0.16),
                blurRadius: 26,
                spreadRadius: -4,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: CustomPaint(
              foregroundPainter: const _PillSheenPainter(),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: busy
                        ? [const Color(0xFF3A3834), const Color(0xFF1C1C1C)]
                        : const [Color(0xFF2A2A2A), Color(0xFF111111), Color(0xFF1C1C1C)],
                  ),
                ),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: FittedBox(
                        key: ValueKey(label),
                        fit: BoxFit.scaleDown,
                        child: Text(
                          label,
                          maxLines: 1,
                          style: _sans(16, weight: FontWeight.w600, color: busy ? Colors.white70 : Colors.white),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PillSheenPainter extends CustomPainter {
  const _PillSheenPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    // Glass sheen from the upper-left.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(size.width * 0.25, -size.height * 0.2),
          size.width * 0.7,
          [Colors.white.withValues(alpha: 0.22), const Color(0x00FFFFFF)],
        ),
    );
    // Deeper lower edge.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(0, size.height * 0.5),
          Offset(0, size.height),
          [const Color(0x00000000), Colors.black.withValues(alpha: 0.22)],
        ),
    );
    final rr = RRect.fromRectAndRadius(rect.deflate(0.6), const Radius.circular(24));
    canvas.drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..shader = ui.Gradient.linear(
          rect.topLeft,
          rect.bottomRight,
          [Colors.white.withValues(alpha: 0.35), Colors.white.withValues(alpha: 0.08)],
        ),
    );
  }

  @override
  bool shouldRepaint(covariant _PillSheenPainter oldDelegate) => false;
}

// ---------------------------------------------------------------------------
// What's new sheet (release notes + the three update steps)
// ---------------------------------------------------------------------------

enum _StepState { pending, active, done, paused }

class _SheetOrb extends StatelessWidget {
  const _SheetOrb({required this.variant, required this.mark, required this.t, required this.phase});
  final OrbVariant variant;
  final String mark;
  final double t;
  final double phase;

  @override
  Widget build(BuildContext context) {
    final dy = math.sin((t * 2 * math.pi) + phase) * 7;
    return Transform.translate(
      offset: Offset(0, dy),
      child: SizedBox(
        width: 54,
        height: 54,
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (groveOn)
              GroveOrbReplacement(size: 54, slot: variant.index)
            else
              ClipOval(child: SizedBox(width: 54, height: 54, child: UniqueOrb(variant: variant))),
            NwsbIcon(mark, size: 24, color: Colors.white),
          ],
        ),
      ),
    );
  }
}

class _DetailsSheet extends StatelessWidget {
  const _DetailsSheet({required this.source, required this.requiredUpdate, required this.motion});

  final NwsbUpdateSource source;
  final bool requiredUpdate;
  final Animation<double> motion;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: source,
      builder: (context, _) {
        final phase = source.phase;
        final build = source.build;
        final total = source.total;
        final versionBits = <String>[
          if (build != null) 'Build $build',
          if (total > 0) _mb(total),
        ];
        final downloaded = phase == NwsbUpdatePhase.ready || phase == NwsbUpdatePhase.installing;

        final _StepState dlState;
        final String dlSub;
        switch (phase) {
          case NwsbUpdatePhase.idle:
            dlState = _StepState.pending;
            dlSub = 'Ready to get update';
          case NwsbUpdatePhase.downloading:
            dlState = _StepState.active;
            dlSub = total > 0 ? '${_mb(source.received)} of ${_mb(total)}' : 'Getting update…';
          case NwsbUpdatePhase.retrying:
            dlState = _StepState.active;
            dlSub = 'Connection lost — retrying automatically';
          case NwsbUpdatePhase.verifying:
            dlState = _StepState.active;
            dlSub = 'Checking the update';
          case NwsbUpdatePhase.failed:
            dlState = _StepState.paused;
            dlSub = 'Paused — tap Try Again to resume';
          case NwsbUpdatePhase.ready:
          case NwsbUpdatePhase.installing:
            dlState = _StepState.done;
            dlSub = 'Received & verified';
        }

        final _StepState inState;
        final String inSub;
        switch (phase) {
          case NwsbUpdatePhase.ready:
            inState = _StepState.pending;
            inSub = 'Tap Install Now to finish';
          case NwsbUpdatePhase.installing:
            inState = _StepState.active;
            inSub = 'Approve the install prompt to finish';
          default:
            inState = _StepState.pending;
            inSub = 'Starts automatically once the update is ready';
        }

        final notes = source.notes.trim();
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(30),
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                child: Container(
                  key: const ValueKey('update-details-sheet'),
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.95)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        height: 72,
                        child: AnimatedBuilder(
                          animation: motion,
                          builder: (context, _) => Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _SheetOrb(variant: OrbVariant.roseRing, mark: NwsbMarks.sound, t: motion.value, phase: 0),
                              const SizedBox(width: 14),
                              _SheetOrb(variant: OrbVariant.plumHorizon, mark: NwsbMarks.word, t: motion.value, phase: 2.1),
                              const SizedBox(width: 14),
                              _SheetOrb(variant: OrbVariant.seaGlass, mark: NwsbMarks.update, t: motion.value, phase: 4.2),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text("What's new", style: _sans(22, weight: FontWeight.w600)),
                      const SizedBox(height: 10),
                      Text(
                        notes.isEmpty
                            ? 'Bugs are fixed, and the update arrives faster. Playback is smoother.'
                            : notes,
                        style: _sans(14.5, color: _kMuted, weight: FontWeight.w400, height: 1.45),
                      ),
                      const SizedBox(height: 18),
                      Text('Update progress', style: _sans(15, color: _kFaint, weight: FontWeight.w500)),
                      const SizedBox(height: 10),
                      _StepRow(
                        key: const ValueKey('update-step-release'),
                        mark: NwsbMarks.verified,
                        title: 'Latest release found',
                        subtitle: versionBits.isEmpty ? 'Ready for you' : versionBits.join(' · '),
                        state: _StepState.done,
                      ),
                      const SizedBox(height: 8),
                      _StepRow(
                        key: const ValueKey('update-step-download'),
                        mark: NwsbMarks.update,
                        title: downloaded ? 'Update received' : 'Get update',
                        subtitle: dlSub,
                        state: dlState,
                      ),
                      const SizedBox(height: 8),
                      _StepRow(
                        key: const ValueKey('update-step-install'),
                        mark: NwsbMarks.play,
                        title: 'Install NowssB',
                        subtitle: inSub,
                        state: inState,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({
    super.key,
    required this.mark,
    required this.title,
    required this.subtitle,
    required this.state,
  });

  final String mark;
  final String title;
  final String subtitle;
  final _StepState state;

  @override
  Widget build(BuildContext context) {
    final Widget trailing;
    switch (state) {
      case _StepState.done:
        trailing = Container(
          width: 28,
          height: 28,
          decoration: const BoxDecoration(color: Color(0xFF1C1C1C), shape: BoxShape.circle),
          child: const Icon(Icons.check_rounded, size: 18, color: Colors.white),
        );
      case _StepState.active:
        trailing = const SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(strokeWidth: 2.2, color: Color(0xFF1C1C1C)),
        );
      case _StepState.paused:
        trailing = const Icon(Icons.pause_rounded, color: _kInk, size: 22);
      case _StepState.pending:
        trailing = Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.black.withValues(alpha: 0.18), width: 1.2),
          ),
        );
    }
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 12, 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F4EE),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
      ),
      child: Row(
        children: [
          groveOn
              ? GroveOrbReplacement(seedSlot: title, size: 36)
              : MarkOrb(mark: mark, seed: title, size: 36),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: _sans(15)),
                const SizedBox(height: 2),
                Text(subtitle, style: _sans(12.5, color: _kMuted, weight: FontWeight.w400)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          trailing,
        ],
      ),
    );
  }
}
