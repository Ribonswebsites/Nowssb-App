/// My Notes — Home section + full Notes page, Note detail canvas, and
/// Focused editor for NowssB, matched to the atmospheric liquid-glass
/// design of DZklZy7jMqF (slide 4, three phones) for both iOS and Android.
library;

import 'dart:io';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';

import '../../data/nowssb_notes.dart';
import '../../data/settings.dart';
import '../../theme/grove.dart';
import '../../widgets/card_loop_video.dart';
import '../../widgets/unique_orb.dart';
import 'ultra_nav.dart';

// ── Typography & Palette ────────────────────────────────────────────────────

TextStyle _outfit(
  double size, {
  FontWeight weight = FontWeight.w400,
  Color color = Colors.white,
  double? height,
  double? spacing,
}) =>
    GoogleFonts.outfit(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      letterSpacing: spacing,
    );

const _kObsidian = Color(0xFF050705);
const _kSageAccent = Color(0xFF6B8F5F);
const _kHeaderInk = Color(0xFFD3E1E6);
const _kNowssbWordTags = <String>[
  'Ananda',
  'Prana',
  'Shakti',
  'Soma',
  'Chandra',
  'Aarogya',
  'Kapha',
  'Surya',
  'Ojas',
];

const _kImgSepiaWalk = 'assets/notes/notes_sepia_walk.jpg';
const _kImgCreamPortrait = 'assets/notes/notes_cream_portrait.jpg';
const _kImgWarmLean = 'assets/notes/notes_warm_lean.jpg';
const _kImgMist = 'assets/notes/notes_mist_glass.jpg';
const _kImgPrism = 'assets/notes/notes_prism_glow.jpg';
const _kImgDusk = 'assets/notes/notes_dusk_horizon.jpg';

// ── Shared Visual Primitives ────────────────────────────────────────────────

/// Renders either a bundled asset image or a user-picked local file image.
class _NotePhoto extends StatelessWidget {
  const _NotePhoto(this.path,
      {this.fit = BoxFit.cover,
      this.blur = 0,
      this.alignment = Alignment.center});
  final String path;
  final BoxFit fit;
  final double blur;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    Widget err(BuildContext _, Object __, StackTrace? ___) =>
        const ColoredBox(color: Color(0xFF1A2A1E));
    Widget img = path.startsWith('assets/')
        ? Image.asset(path, fit: fit, alignment: alignment, errorBuilder: err)
        : Image.file(File(path),
            fit: fit, alignment: alignment, errorBuilder: err);
    if (blur > 0) {
      img = ImageFiltered(
        imageFilter: ImageFilter.blur(
            sigmaX: blur, sigmaY: blur, tileMode: TileMode.clamp),
        child: img,
      );
    }
    return img;
  }
}

/// Atmospheric backdrop: vertical colour wash + soft dreamy bokeh light blobs.
class _Atmosphere extends StatelessWidget {
  const _Atmosphere(
      {required this.stops, required this.colors, this.bokeh = const []});
  final List<double> stops;
  final List<Color> colors;
  final List<_Bokeh> bokeh;

  @override
  Widget build(BuildContext context) {
    if (groveOn) {
      return const Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(color: Color(0xFFF7F6F2)),
          SculptTreeBackdrop(),
          GroveCornerFoliage(),
        ],
      );
    }
    return Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: stops,
                colors: colors,
              ),
            ),
          ),
          CustomPaint(painter: _BokehPainter(bokeh)),
        ],
      );
  }
}

class _Bokeh {
  const _Bokeh(this.x, this.y, this.r, this.color, [this.aspect = 1]);
  final double x;
  final double y;
  final double r;
  final Color color;
  final double aspect;
}

class _BokehPainter extends CustomPainter {
  const _BokehPainter(this.blobs);
  final List<_Bokeh> blobs;

  @override
  void paint(Canvas canvas, Size size) {
    for (final b in blobs) {
      final c = Offset(size.width * b.x, size.height * b.y);
      final radius = size.width * b.r;
      final rect = Rect.fromCenter(
          center: c, width: radius * 2 * b.aspect, height: radius * 2);
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [b.color, b.color.withValues(alpha: 0)],
        ).createShader(rect)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18);
      canvas.drawOval(rect, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _BokehPainter oldDelegate) =>
      oldDelegate.blobs != blobs;
}

const _kHubStops = [
  0.0,
  0.12,
  0.24,
  0.34,
  0.46,
  0.60,
  0.72,
  0.80,
  0.88,
  0.95,
  1.0
];
const _kHubColors = [
  Color(0xFF5F808F),
  Color(0xFF5C7D8A),
  Color(0xFF597E80),
  Color(0xFF557A6A),
  Color(0xFF567A50),
  Color(0xFF527646),
  Color(0xFF4A6C3E),
  Color(0xFF34532C),
  Color(0xFF1C331A),
  Color(0xFF0E1C0E),
  Color(0xFF0A110C),
];
const _kHubBokeh = [
  _Bokeh(0.22, 0.06, 0.42, Color(0x26DDF1F5), 1.5),
  _Bokeh(0.88, 0.26, 0.36, Color(0x1FE9F4CF), 1.1),
  _Bokeh(0.08, 0.55, 0.34, Color(0x1FE4F2B4), 1.0),
  _Bokeh(0.86, 0.76, 0.36, Color(0x26D2EE9C), 1.2),
];

/// Frosted liquid-glass surface with backdrop blur and a soft rim.
class _GlassBox extends StatelessWidget {
  const _GlassBox({
    required this.child,
    this.radius = 28,
    this.padding = EdgeInsets.zero,
    this.tint = const Color(0x28FFFFFF),
    this.borderColor = const Color(0x38FFFFFF),
    this.blur = 18,
    this.gradient,
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;
  final Color tint;
  final Color borderColor;
  final double blur;
  final Gradient? gradient;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              color: groveOn
                  ? kGroveSage
                  : (gradient == null ? tint : null),
              gradient: groveOn ? null : gradient,
              borderRadius: BorderRadius.circular(radius),
              border: Border.all(
                  color: groveOn ? const Color(0x66EBE5B9) : borderColor,
                  width: 1),
            ),
            child: child,
          ),
        ),
      );
}

/// Frosted circular icon button.
class _GlassCircleButton extends StatelessWidget {
  const _GlassCircleButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.size = 44,
    this.iconSize = 20,
    this.filledWhite = false,
    this.iconColor,
    this.tooltip,
    this.tint = const Color(0x24FFFFFF),
    this.borderColor = const Color(0x33FFFFFF),
  });

  final IconData icon;
  final VoidCallback onTap;
  final double size;
  final double iconSize;
  final bool filledWhite;
  final Color? iconColor;
  final String? tooltip;
  final Color tint;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    final child = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: filledWhite
          ? Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.18),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: Icon(icon,
                  size: iconSize, color: iconColor ?? const Color(0xFF1D3A3A)),
            )
          : ClipOval(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: groveOn ? kGroveSage : tint,
                    border: Border.all(
                        color: groveOn ? const Color(0x66EBE5B9) : borderColor,
                        width: 1),
                  ),
                  alignment: Alignment.center,
                  child: Icon(icon,
                      size: iconSize,
                      color: iconColor ??
                          (groveOn
                              ? kGroveCream
                              : Colors.white.withValues(alpha: 0.92))),
                ),
              ),
            ),
    );
    if (tooltip == null) return child;
    return Semantics(
        button: true,
        label: tooltip,
        child: Tooltip(message: tooltip!, child: child));
  }
}

/// Thin outlined heart circle (plan card, folder card, blue card).
class _ThinHeartCircle extends StatelessWidget {
  const _ThinHeartCircle(
      {required this.favorite,
      required this.onTap,
      this.size = 50,
      this.fill = 0.10});
  final bool favorite;
  final VoidCallback onTap;
  final double size;
  final double fill;

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Semantics(
          button: true,
          label: favorite ? 'Remove from favorites' : 'Add to favorites',
          child: ClipOval(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: fill),
                  border: Border.all(
                      color: Colors.white.withValues(alpha: 0.34), width: 1),
                ),
                alignment: Alignment.center,
                child: Icon(
                  favorite
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  size: size * 0.40,
                  color: favorite
                      ? const Color(0xFFFFF1F3)
                      : Colors.white.withValues(alpha: 0.92),
                ),
              ),
            ),
          ),
        ),
      );
}

/// Double-ring refractive glass heart lens on the Image Notes photo card.
class _LensHeart extends StatelessWidget {
  const _LensHeart(
      {required this.favorite, required this.onTap, this.size = 52});
  final bool favorite;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Semantics(
          button: true,
          label: favorite ? 'Remove from favorites' : 'Add to favorites',
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const SweepGradient(
                colors: [
                  Color(0xB3FFFFFF),
                  Color(0x40FFFFFF),
                  Color(0x80E8D9C4),
                  Color(0x4DFFFFFF),
                  Color(0xB3FFFFFF),
                ],
              ),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withValues(alpha: 0.18),
                    blurRadius: 10,
                    offset: const Offset(0, 3)),
              ],
            ),
            padding: EdgeInsets.all(size * 0.045),
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                    color: Colors.white.withValues(alpha: 0.55), width: 0.8),
              ),
              child: ClipOval(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
                  child: Container(
                    color: Colors.white.withValues(alpha: 0.04),
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.favorite_border_rounded,
                      size: size * 0.40,
                      color: Colors.white.withValues(alpha: 0.95),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

/// Frosted checklist pill ("Buy-food / GYM / Invest") with a thin ring.
class _ChecklistGlassPill extends StatelessWidget {
  const _ChecklistGlassPill({
    super.key,
    required this.item,
    required this.onToggle,
    this.compact = false,
    this.height,
  });

  final NoteChecklistItem item;
  final VoidCallback onToggle;
  final bool compact;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final ring = compact ? 15.0 : 19.0;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        onToggle();
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            height: height ?? (compact ? 36 : 44),
            padding: EdgeInsets.symmetric(horizontal: compact ? 10 : 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.white.withValues(alpha: item.done ? 0.22 : 0.15),
                  Colors.white.withValues(alpha: item.done ? 0.14 : 0.07),
                ],
              ),
              border: Border.all(
                  color: Colors.white.withValues(alpha: 0.20), width: 1),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: ring,
                  height: ring,
                  child: item.done
                      ? Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: 0.9),
                          ),
                          alignment: Alignment.center,
                          child: Icon(Icons.check_rounded,
                              size: ring * 0.68,
                              color: const Color(0xFF2E4A2C)),
                        )
                      : CustomPaint(
                          painter: _OpenRingPainter(
                              Colors.white.withValues(alpha: 0.70))),
                ),
                SizedBox(width: compact ? 8 : 11),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      item.text,
                      maxLines: 1,
                      style: _outfit(
                        compact ? 12 : 15,
                        weight: FontWeight.w400,
                        color: Colors.white
                            .withValues(alpha: item.done ? 0.62 : 0.92),
                      ).copyWith(
                        decoration:
                            item.done ? TextDecoration.lineThrough : null,
                        decorationColor: Colors.white70,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OpenRingPainter extends CustomPainter {
  const _OpenRingPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round;
    final rect = Rect.fromLTWH(0.8, 0.8, size.width - 1.6, size.height - 1.6);
    canvas.drawArc(rect, -1.05, 5.1, false, paint);
  }

  @override
  bool shouldRepaint(covariant _OpenRingPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Thin outline paper-plane used on the white quick-capture pill.
class _PlanePainter extends CustomPainter {
  const _PlanePainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    final path = Path()
      ..moveTo(w * 0.06, h * 0.50)
      ..lineTo(w * 0.94, h * 0.10)
      ..lineTo(w * 0.66, h * 0.90)
      ..lineTo(w * 0.50, h * 0.60)
      ..close()
      ..moveTo(w * 0.50, h * 0.60)
      ..lineTo(w * 0.94, h * 0.10);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _PlanePainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Title with the second word medium-weighted and the rest on the next line
/// ("New **plan**" / "schedule"), like the reference cards.
class _AccentTitle extends StatelessWidget {
  const _AccentTitle(this.title,
      {this.size = 26, this.maxLines = 2, this.color});
  final String title;
  final double size;
  final int maxLines;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? Colors.white.withValues(alpha: 0.95);
    final parts = title.trim().split(RegExp(r'\s+'));
    if (parts.length < 2) {
      return Text(
        title,
        maxLines: maxLines,
        overflow: TextOverflow.ellipsis,
        style: _outfit(size, weight: FontWeight.w400, height: 1.12, color: c),
      );
    }
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
              text: '${parts[0]} ',
              style: _outfit(size,
                  weight: FontWeight.w300, height: 1.12, color: c)),
          TextSpan(
              text: parts[1],
              style: _outfit(size,
                  weight: FontWeight.w500, height: 1.12, color: c)),
          if (parts.length > 2)
            TextSpan(
              text: '\n${parts.skip(2).join(' ')}',
              style: _outfit(size,
                  weight: FontWeight.w300, height: 1.12, color: c),
            ),
        ],
      ),
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
    );
  }
}

/// Fanned photo prints in a frosted glass folder pocket (reference bottom-right card).
class _GlassFolderGraphic extends StatelessWidget {
  const _GlassFolderGraphic({required this.images, this.height = 96});
  final List<String> images;
  final double height;

  @override
  Widget build(BuildContext context) {
    final back = images.length > 1 ? images[1] : _kImgWarmLean;
    final front = images.isNotEmpty ? images.first : _kImgCreamPortrait;
    Widget print_(String path, double w, double h) => Container(
          width: w,
          height: h,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: const Color(0xFFF3EEE4),
            borderRadius: BorderRadius.circular(7),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withValues(alpha: 0.18),
                  blurRadius: 8,
                  offset: const Offset(0, 3)),
            ],
          ),
          child: ClipRRect(
              borderRadius: BorderRadius.circular(5), child: _NotePhoto(path)),
        );
    return SizedBox(
      height: height,
      child: LayoutBuilder(
        builder: (context, c) {
          final w = c.maxWidth;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: w * 0.06,
                top: height * 0.10,
                child: Transform.rotate(
                    angle: -0.20,
                    child: print_(back, height * 0.78, height * 0.70)),
              ),
              Positioned(
                left: w * 0.30,
                top: 0,
                child: Transform.rotate(
                    angle: 0.10,
                    child: print_(front, height * 0.80, height * 0.74)),
              ),
              // Frosted pocket with a softly curved top lip.
              Positioned(
                left: 0,
                right: 0,
                top: height * 0.40,
                bottom: 0,
                child: ClipPath(
                  clipper: _PocketClipper(),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            const Color(0xFFE3EDDA).withValues(alpha: 0.34),
                            const Color(0xFFC6D9BB).withValues(alpha: 0.18),
                          ],
                        ),
                        border: Border.all(
                            color: Colors.white.withValues(alpha: 0.30),
                            width: 1),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PocketClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size s) {
    final r = s.height * 0.30;
    return Path()
      ..moveTo(0, r)
      ..quadraticBezierTo(0, 0, r, 0)
      ..lineTo(s.width * 0.55, 0)
      ..quadraticBezierTo(s.width * 0.72, 0, s.width * 0.80, s.height * 0.16)
      ..quadraticBezierTo(
          s.width * 0.88, s.height * 0.30, s.width - r, s.height * 0.30)
      ..quadraticBezierTo(
          s.width, s.height * 0.30, s.width, s.height * 0.30 + r)
      ..lineTo(s.width, s.height - r)
      ..quadraticBezierTo(s.width, s.height, s.width - r, s.height)
      ..lineTo(r, s.height)
      ..quadraticBezierTo(0, s.height, 0, s.height - r)
      ..close();
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

/// White quick-capture pill ("What would you like to record?" + paper-plane).
class _QuickCaptureBar extends StatelessWidget {
  const _QuickCaptureBar({
    super.key,
    required this.controller,
    required this.onSubmit,
    this.compact = false,
  });

  final TextEditingController controller;
  final VoidCallback onSubmit;
  final bool compact;

  @override
  Widget build(BuildContext context) => Container(
        height: compact ? 58 : 74,
        padding:
            EdgeInsets.fromLTRB(compact ? 20 : 28, 4, compact ? 14 : 22, 4),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(999),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0B2410).withValues(alpha: 0.14),
              blurRadius: 22,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                key: const ValueKey('notes-quick-input'),
                controller: controller,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => onSubmit(),
                style: _outfit(compact ? 14 : 16.5,
                    color: const Color(0xFF1B2A26)),
                decoration: InputDecoration(
                  hintText: 'What would you like to record?',
                  hintStyle: _outfit(compact ? 14 : 16,
                      color: const Color(0xFF8A9692)),
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              key: const ValueKey('notes-quick-send'),
              behavior: HitTestBehavior.opaque,
              onTap: () {
                HapticFeedback.selectionClick();
                onSubmit();
              },
              child: SizedBox(
                width: compact ? 36 : 42,
                height: compact ? 36 : 42,
                child: Center(
                  child: CustomPaint(
                    size: Size.square(compact ? 22 : 27),
                    painter: const _PlanePainter(Color(0xFF2C6272)),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
}

/// Four small dots (the reference's top-right layout button).
class _FourDots extends StatelessWidget {
  const _FourDots({this.color = Colors.white});
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 11,
        height: 11,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (var r = 0; r < 2; r++)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (var k = 0; k < 2; k++)
                    Container(
                        width: 3.6,
                        height: 3.6,
                        decoration: BoxDecoration(
                            color: color, shape: BoxShape.circle)),
                ],
              ),
          ],
        ),
      );
}

// ── Bento Cards (shared by Home section and Full Notes Page) ────────────────

class _BentoPlanCard extends StatelessWidget {
  const _BentoPlanCard({
    required this.note,
    required this.onTap,
    required this.onToggleFavorite,
    required this.onToggleItem,
    this.compact = false,
  });

  final NowssbNote note;
  final VoidCallback onTap;
  final VoidCallback onToggleFavorite;
  final ValueChanged<String> onToggleItem;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final items = note.checklist.take(3).toList();
    return GestureDetector(
      key: ValueKey('bento-plan-${note.id}'),
      onTap: onTap,
      child: _GlassBox(
        radius: compact ? 30 : 40,
        blur: 22,
        borderColor: Colors.white.withValues(alpha: 0.22),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFFDDE9DA).withValues(alpha: 0.30),
            const Color(0xFFD3E2CC).withValues(alpha: 0.22),
            const Color(0xFFCBDDBF).withValues(alpha: 0.17),
          ],
        ),
        padding: EdgeInsets.fromLTRB(compact ? 14 : 18, compact ? 12 : 16,
            compact ? 12 : 16, compact ? 16 : 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Align(
              alignment: Alignment.topRight,
              child: _ThinHeartCircle(
                favorite: note.favorite,
                onTap: onToggleFavorite,
                size: compact ? 40 : 52,
              ),
            ),
            SizedBox(height: compact ? 22 : 26),
            Padding(
              padding: EdgeInsets.only(left: compact ? 0 : 2),
              child: _AccentTitle(note.title,
                  size: compact ? 20 : 28, maxLines: 2),
            ),
            SizedBox(height: compact ? 20 : 24),
            if (items.isNotEmpty)
              for (var i = 0; i < items.length; i++) ...[
                _ChecklistGlassPill(
                  key: ValueKey('chk-pill-${items[i].id}'),
                  item: items[i],
                  compact: compact,
                  onToggle: () => onToggleItem(items[i].id),
                ),
                if (i != items.length - 1) SizedBox(height: compact ? 8 : 10),
              ]
            else
              Text(
                note.body,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: _outfit(compact ? 12.5 : 14.5,
                    color: Colors.white.withValues(alpha: 0.82), height: 1.4),
              ),
            if (!compact) const SizedBox(height: 4),
          ],
        ),
      ),
    );
  }
}

class _BentoImageCard extends StatelessWidget {
  const _BentoImageCard({
    required this.note,
    required this.onTap,
    required this.onToggleFavorite,
    this.compact = false,
  });

  final NowssbNote note;
  final VoidCallback onTap;
  final VoidCallback onToggleFavorite;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final cover = note.images.isNotEmpty ? note.images.first : _kImgSepiaWalk;
    return GestureDetector(
      key: ValueKey('bento-image-${note.id}'),
      onTap: onTap,
      child: Container(
        constraints: BoxConstraints(minHeight: compact ? 130 : 170),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(compact ? 28 : 36),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.10),
                blurRadius: 18,
                offset: const Offset(0, 8)),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(compact ? 28 : 36),
          child: Stack(
            fit: StackFit.expand,
            children: [
              cover == _kImgSepiaWalk
                  ? Transform.scale(
                      scale: 1.9,
                      alignment: const Alignment(-0.55, 0.30),
                      child: _NotePhoto(cover),
                    )
                  : _NotePhoto(cover, alignment: const Alignment(0, 0.55)),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: [0.45, 1.0],
                    colors: [Colors.transparent, Color(0xB33A332A)],
                  ),
                ),
              ),
              Positioned(
                top: compact ? 10 : 12,
                right: compact ? 10 : 12,
                child: _LensHeart(
                  favorite: note.favorite,
                  onTap: onToggleFavorite,
                  size: compact ? 40 : 52,
                ),
              ),
              Positioned(
                left: compact ? 12 : 18,
                right: compact ? 10 : 14,
                bottom: compact ? 12 : 18,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      note.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                          _outfit(compact ? 15 : 18, weight: FontWeight.w400),
                    ),
                    Text(
                      formatNoteUpdated(note.updatedAt)
                          .replaceFirst('Updated', 'Update'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _outfit(compact ? 10.5 : 12.5,
                          color: Colors.white.withValues(alpha: 0.80)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BentoFolderCard extends StatelessWidget {
  const _BentoFolderCard({
    required this.note,
    required this.onTap,
    required this.onToggleFavorite,
    this.compact = false,
  });

  final NowssbNote note;
  final VoidCallback onTap;
  final VoidCallback onToggleFavorite;
  final bool compact;

  @override
  Widget build(BuildContext context) => GestureDetector(
        key: ValueKey('bento-folder-${note.id}'),
        onTap: onTap,
        child: Container(
          constraints: BoxConstraints(minHeight: compact ? 130 : 170),
          child: _GlassBox(
            radius: compact ? 28 : 36,
            blur: 20,
            borderColor: Colors.white.withValues(alpha: 0.24),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                const Color(0xFFD5E4C8).withValues(alpha: 0.34),
                const Color(0xFFBFD6B0).withValues(alpha: 0.26),
                const Color(0xFFA9C79C).withValues(alpha: 0.22),
              ],
            ),
            padding: EdgeInsets.fromLTRB(compact ? 10 : 12, compact ? 12 : 16,
                compact ? 10 : 12, compact ? 10 : 14),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(right: compact ? 10 : 16),
                        child: _GlassFolderGraphic(
                          images: note.images,
                          height: compact ? 70 : 92,
                        ),
                      ),
                    ),
                    SizedBox(height: compact ? 6 : 8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(
                                left: compact ? 2 : 4, bottom: 2),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                note.title,
                                maxLines: 1,
                                style: _outfit(compact ? 14.5 : 18,
                                    weight: FontWeight.w400),
                              ),
                            ),
                          ),
                        ),
                        Container(
                          width: compact ? 18 : 22,
                          height: compact ? 18 : 22,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color:
                                const Color(0xFF6F8A63).withValues(alpha: 0.55),
                          ),
                          alignment: Alignment.center,
                          child: Icon(Icons.north_east_rounded,
                              size: compact ? 11 : 13, color: Colors.white),
                        ),
                      ],
                    ),
                  ],
                ),
                Positioned(
                  top: compact ? -4 : -6,
                  right: compact ? -2 : -2,
                  child: _LensHeart(
                    favorite: note.favorite,
                    onTap: onToggleFavorite,
                    size: compact ? 40 : 52,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}

/// Icy sky-blue atmospheric glass card under the quick-capture bar. The
/// reference floats the white + and frosted mic on top of this card.
class _WideAtmosphericNoteCard extends StatelessWidget {
  const _WideAtmosphericNoteCard({
    required this.note,
    required this.onTap,
    required this.onToggleFavorite,
    this.overlay,
    this.minHeight = 150,
  });

  final NowssbNote note;
  final VoidCallback onTap;
  final VoidCallback onToggleFavorite;
  final Widget? overlay;
  final double minHeight;

  @override
  Widget build(BuildContext context) => GestureDetector(
        key: ValueKey('wide-note-${note.id}'),
        onTap: onTap,
        child: Container(
          height: minHeight,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(40),
            border: Border.all(
                color: Colors.white.withValues(alpha: 0.22), width: 1),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withValues(alpha: 0.10),
                  blurRadius: 20,
                  offset: const Offset(0, 8)),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(39),
            child: Stack(
              children: [
                // Luminous icy sky-blue atmosphere: deep steel blue at the
                // left, pale icy blue-white toward the right.
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: groveOn
                            ? const [
                                kGroveDeep,
                                kGroveSage,
                                Color(0xFF7C9A62),
                                Color(0xFF5F8D6A),
                              ]
                            : const [
                                Color(0xFF3D6E8C),
                                Color(0xFF6C95BA),
                                Color(0xFFA9C7DE),
                                Color(0xFFB8D2E8),
                              ],
                        stops: const [0.0, 0.35, 0.75, 1.0],
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: Opacity(
                    opacity: 0.30,
                    child: ImageFiltered(
                      imageFilter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                      child: const _NotePhoto(_kImgMist),
                    ),
                  ),
                ),
                const Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x1AFFFFFF), Color(0x00FFFFFF)],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 16, 20),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                          child:
                              _AccentTitle(note.title, size: 28, maxLines: 2)),
                      const SizedBox(width: 8),
                      _ThinHeartCircle(
                        favorite: note.favorite,
                        onTap: onToggleFavorite,
                        size: 52,
                        fill: 0.14,
                      ),
                    ],
                  ),
                ),
                // Floating + and mic sit directly ON the card, overlapping
                // the right end of the title, like the reference.
                if (overlay != null)
                  Positioned.fill(
                    child: Align(
                      alignment: const Alignment(-0.02, 0.30),
                      child: overlay!,
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
}

// ── Home Section Card (Ultra Simple Home) ───────────────────────────────────

/// Each home card and each "Open" row uses this. Plan, pictures, reflection
/// and the evening ritual stay on their own page.
Widget pageForNote(NowssbNote note) {
  return switch (note.kind) {
    NoteKind.plan => const UltraNotesPage(key: ValueKey('note-page-hub')),
    NoteKind.image => UltraNoteDetailPage(
        key: const ValueKey('note-page-canvas'), noteId: note.id),
    NoteKind.lecture => UltraNoteEditorPage(
        key: const ValueKey('note-page-editor'), existing: note),
    NoteKind.reflection =>
      const UltraNotesPage(key: ValueKey('note-page-list'), initialListMode: true),
  };
}

/// Embedded "My Notes" bento section rendered on [UltraHome].
class UltraNotesSectionCard extends StatefulWidget {
  const UltraNotesSectionCard({super.key, required this.onOpenPage});
  final VoidCallback onOpenPage;

  @override
  State<UltraNotesSectionCard> createState() => _UltraNotesSectionCardState();
}

class _UltraNotesSectionCardState extends State<UltraNotesSectionCard> {
  static const _tints = [
    Color(0xFFE7A08A),
    Color(0xFF2E9A90),
    Color(0xFF7A6CC4),
    Color(0xFFE0A15A),
  ];

  @override
  void initState() {
    super.initState();
    NotesStore.instance.load();
  }

  /// Each card opens its own page from the Dec 25 Notes set: the plan
  /// opens the bento Notes hub, the pictures open the note canvas, the
  /// reflection opens the focused editor and the evening ritual opens the
  /// list view.
  void _openFace(NowssbNote note) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => pageForNote(note)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([NotesStore.instance, Settings.instance]),
      builder: (context, _) {
        final notes = NotesStore.instance.notes.take(4).toList();
        const groveTints = <Color>[kGroveSage, kGroveDeep, Color(0xFF7C9A62), Color(0xFF2F5C45)];
        final tints = groveOn ? groveTints : _tints;
        if (notes.isEmpty) {
          return Padding(
            key: const ValueKey('ultra-notes-section'),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: SizedBox(
              height: 132,
              child: _NoteOrbCard(
                title: 'My Notes',
                subtitle: 'Tap to write the first one.',
                variant: OrbSlots.notes.first,
                tint: tints.first,
                plant: groveOn ? kGrovePlants[0] : null,
                onTap: widget.onOpenPage,
              ),
            ),
          );
        }
        return Padding(
          key: const ValueKey('ultra-notes-section'),
          padding: const EdgeInsets.fromLTRB(28, 0, 16, 0),
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            clipBehavior: Clip.none,
            itemCount: notes.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.48,
            ),
            itemBuilder: (context, i) {
              final note = notes[i];
              return _NoteOrbCard(
                key: i == 0 ? const ValueKey('home-notes-add') : ValueKey('home-note-${note.id}'),
                title: note.title,
                subtitle: note.checklist.isNotEmpty
                    ? note.checklist.first.text
                    : note.body,
                variant: OrbSlots.notes[i % OrbSlots.notes.length],
                tint: tints[i % tints.length],
                clip: kNoteCardClips[i % kNoteCardClips.length],
                plant: groveOn ? kGrovePlants[i % kGrovePlants.length] : null,
                onTap: () => _openFace(note),
              );
            },
          ),
        );
      },
    );
  }
}

class _NoteOrbCard extends StatelessWidget {
  const _NoteOrbCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.variant,
    required this.tint,
    this.clip,
    this.plant,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final OrbVariant variant;
  final Color tint;
  final CardClip? clip;
  final String? plant;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final plantAsset = plant;
    if (plantAsset != null) {
      return GestureDetector(
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: kGroveSage,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: kGroveCream,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          height: 1.15,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Color(0xCCEBE5B9), fontSize: 12, height: 1.25),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Open',
                        style: TextStyle(
                          color: kGroveCream,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                GrovePlant(asset: plantAsset, size: 64),
              ],
            ),
          ),
        ),
      );
    }
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.white.withValues(alpha: 0.62),
                        tint.withValues(alpha: 0.46),
                        tint.withValues(alpha: 0.28),
                      ],
                    ),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.7), width: 1.1),
                  ),
                ),
              ),
            ),
          ),
          if (clip != null)
            Positioned.fill(
              child: ClipRRect(
                key: ValueKey('note-card-3d-${clip!.name}'),
                borderRadius: BorderRadius.circular(22),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: FractionallySizedBox(
                    widthFactor: 0.72,
                    heightFactor: 1,
                    child: ShaderMask(
                      blendMode: BlendMode.dstIn,
                      shaderCallback: (r) => const LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: [Color(0x00000000), Color(0xB0000000), Color(0xFF000000)],
                        stops: [0, 0.42, 0.8],
                      ).createShader(r),
                      child: CardLoopVideo(clip: clip!, alignment: Alignment.center),
                    ),
                  ),
                ),
              ),
            ),
          Positioned(
            left: -10,
            top: 0,
            bottom: 0,
            child: Center(
              child: Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: tint.withValues(alpha: 0.45),
                      blurRadius: 16,
                      offset: const Offset(6, 4),
                    ),
                  ],
                ),
                child: ClipOval(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      UniqueOrb(variant: variant),
                    ],
                  ),
                ),
              ),
            ),
          ),
          MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.1,
            child: Padding(
            padding: const EdgeInsets.fromLTRB(64, 10, 10, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    height: 1.15,
                    letterSpacing: -0.2,
                    shadows: [Shadow(color: Color(0x59000000), blurRadius: 8, offset: Offset(0, 1))],
                  ),
                ),
                const Spacer(),
                Flexible(
                  flex: 4,
                  child: Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xF2FFFFFF),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    height: 1.25,
                    shadows: [Shadow(color: Color(0x59000000), blurRadius: 8, offset: Offset(0, 1))],
                  ),
                ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Open',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    shadows: [Shadow(color: Color(0x59000000), blurRadius: 6)],
                  ),
                ),
              ],
            ),
          ),
          ),
        ],
      ),
    );
  }
}

// ── Full Notes Page (Phone 1 — Dot-for-Dot) ─────────────────────────────────

class UltraNotesPage extends StatefulWidget {
  const UltraNotesPage({super.key, this.now, this.initialListMode = false});

  /// Optional clock override for deterministic tests.
  final DateTime? now;

  /// Opens straight in the list view instead of the bento grid.
  final bool initialListMode;

  @override
  State<UltraNotesPage> createState() => _UltraNotesPageState();
}

class _UltraNotesPageState extends State<UltraNotesPage> {
  final _quickCtrl = TextEditingController();
  String _filter = 'All';
  String _search = '';
  late bool _listMode = widget.initialListMode;

  static const _filters = [
    'All',
    'Favorites',
    'Plans',
    'Images',
    'Reflections'
  ];

  @override
  void initState() {
    super.initState();
    NotesStore.instance.load(now: widget.now);
  }

  @override
  void dispose() {
    _quickCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitQuick() async {
    final text = _quickCtrl.text.trim();
    if (text.isEmpty) return;
    await NotesStore.instance.quickRecord(text);
    _quickCtrl.clear();
    if (!mounted) return;
    FocusScope.of(context).unfocus();
  }

  void _openDetail(NowssbNote note) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
          builder: (_) => UltraNoteDetailPage(noteId: note.id)),
    );
  }

  Future<void> _openCreateEditor() async {
    final created = await Navigator.of(context).push<NowssbNote>(
      MaterialPageRoute<NowssbNote>(
          builder: (_) => const UltraNoteEditorPage()),
    );
    if (created != null && mounted) {
      _openDetail(created);
    }
  }

  void _openCalendar() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const NotesCalendarPage()),
    );
  }

  void _openPagesSheet(List<NowssbNote> notes) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFE4E4E7),
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 14, 20, 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Pages inside NowssB',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1A1A1E),
                  ),
                ),
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final note in notes)
                    ListTile(
                      key: ValueKey('notes-page-option-${note.id}'),
                      title: Text(
                        note.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1A1A1E),
                        ),
                      ),
                      subtitle: Text(
                        note.kind.label,
                        style: const TextStyle(color: Color(0xFF6B7280)),
                      ),
                      trailing: const Text(
                        'Open',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1A1A1E),
                        ),
                      ),
                      onTap: () {
                        Navigator.of(ctx).pop();
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(builder: (_) => pageForNote(note)),
                        );
                      },
                    ),
                  if (notes.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'No pages yet. Tap + to write the first one.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openFilterSheet() {
    final searchCtrl = TextEditingController(text: _search);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: _GlassBox(
          radius: 32,
          blur: 24,
          tint: const Color(0xCC0D1610),
          borderColor: const Color(0x33FFFFFF),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          child: StatefulBuilder(
            builder: (ctx, setSheet) => Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text('Filter & Search Notes',
                    style: _outfit(18, weight: FontWeight.w500)),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(999),
                    border:
                        Border.all(color: Colors.white.withValues(alpha: 0.18)),
                  ),
                  child: TextField(
                    key: const ValueKey('notes-search-input'),
                    controller: searchCtrl,
                    style: _outfit(14.5),
                    onChanged: (v) {
                      setState(() => _search = v);
                      setSheet(() {});
                    },
                    decoration: InputDecoration(
                      icon: Icon(Icons.search_rounded,
                          size: 19,
                          color: Colors.white.withValues(alpha: 0.65)),
                      hintText: 'Search titles, thoughts, words...',
                      hintStyle: _outfit(14,
                          color: Colors.white.withValues(alpha: 0.45)),
                      border: InputBorder.none,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final f in _filters)
                      GestureDetector(
                        key: ValueKey('notes-filter-$f'),
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _filter = f);
                          Navigator.of(ctx).pop();
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 9),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            color: _filter == f
                                ? Colors.white
                                : Colors.white.withValues(alpha: 0.10),
                            border: Border.all(
                                color: Colors.white.withValues(alpha: 0.22)),
                          ),
                          child: Text(
                            f,
                            style: _outfit(
                              13.5,
                              weight: FontWeight.w500,
                              color: _filter == f ? _kObsidian : Colors.white,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openQuickVoiceSheet() {
    final ctrl = TextEditingController();
    var pickedTag = 'Ananda';
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: _GlassBox(
          radius: 32,
          blur: 24,
          tint: const Color(0xD90B140E),
          borderColor: const Color(0x38FFFFFF),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          child: StatefulBuilder(
            builder: (ctx, setSheet) => Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _kSageAccent.withValues(alpha: 0.32),
                        border: Border.all(
                            color: _kSageAccent.withValues(alpha: 0.7)),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(Icons.mic_none_rounded,
                          size: 20, color: Colors.white),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Quick Reflection',
                              style: _outfit(17, weight: FontWeight.w500)),
                          Text(
                            'Capture a thought right after practice',
                            style: _outfit(12.5,
                                color: Colors.white.withValues(alpha: 0.62)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(20),
                    border:
                        Border.all(color: Colors.white.withValues(alpha: 0.16)),
                  ),
                  child: TextField(
                    key: const ValueKey('notes-voice-input'),
                    controller: ctrl,
                    maxLines: 3,
                    autofocus: true,
                    style: _outfit(15, height: 1.4),
                    decoration: InputDecoration(
                      hintText: 'Write or dictate your reflection...',
                      hintStyle: _outfit(14.5,
                          color: Colors.white.withValues(alpha: 0.42)),
                      border: InputBorder.none,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 34,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _kNowssbWordTags.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final w = _kNowssbWordTags[i];
                      final active = w == pickedTag;
                      return GestureDetector(
                        onTap: () => setSheet(() => pickedTag = w),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 13, vertical: 6),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            color: active
                                ? Colors.white
                                : Colors.white.withValues(alpha: 0.10),
                          ),
                          child: Text(
                            w,
                            style: _outfit(
                              12.5,
                              weight: FontWeight.w500,
                              color: active ? _kObsidian : Colors.white,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),
                GestureDetector(
                  key: const ValueKey('notes-voice-save'),
                  onTap: () async {
                    final txt = ctrl.text.trim();
                    if (txt.isEmpty) return;
                    final firstLine = txt.split('\n').first.trim();
                    await NotesStore.instance.addNote(
                      title: firstLine.length > 32
                          ? '${firstLine.substring(0, 32)}...'
                          : firstLine,
                      body: txt,
                      kind: NoteKind.reflection,
                      mood: NoteMood.forest,
                      wordTag: pickedTag,
                    );
                    if (ctx.mounted) Navigator.of(ctx).pop();
                  },
                  child: Container(
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      'Save Reflection',
                      style: _outfit(15,
                          weight: FontWeight.w600, color: _kObsidian),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final (dayStr, monthStr) = formatNotesHeaderDate(widget.now);
    final canPop = Navigator.of(context).canPop();
    return Scaffold(
      key: const ValueKey('ultra-notes-page'),
      backgroundColor: groveOn ? const Color(0xFFF7F6F2) : _kObsidian,
      body: ListenableBuilder(
        listenable: Listenable.merge([NotesStore.instance, Settings.instance]),
        builder: (context, _) {
          final visible =
              NotesStore.instance.filtered(filter: _filter, query: _search);
          final planNote = !_listMode && visible.isNotEmpty
              ? (visible
                      .where((n) =>
                          n.kind == NoteKind.plan || n.checklist.isNotEmpty)
                      .firstOrNull ??
                  visible.first)
              : null;
          final imageNote = !_listMode && visible.length > 1
              ? visible
                      .where((n) =>
                          n.id != planNote?.id && n.kind == NoteKind.image)
                      .firstOrNull ??
                  visible
                      .where((n) => n.id != planNote?.id && n.images.isNotEmpty)
                      .firstOrNull
              : null;
          final lectureNote = !_listMode && visible.length > 2
              ? visible
                  .where((n) => n.id != planNote?.id && n.id != imageNote?.id)
                  .firstOrNull
              : null;
          final bentoIds = {
            if (planNote != null) planNote.id,
            if (imageNote != null) imageNote.id,
            if (lectureNote != null) lectureNote.id,
          };
          final rest = _listMode
              ? visible
              : visible.where((n) => !bentoIds.contains(n.id)).toList();
          final bottomPad = MediaQuery.of(context).padding.bottom;

          final fabPair = Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _GlassCircleButton(
                key: const ValueKey('notes-fab-add'),
                icon: Icons.add_rounded,
                size: 60,
                iconSize: 28,
                filledWhite: true,
                tooltip: 'New note',
                onTap: _openCreateEditor,
              ),
              const SizedBox(width: 14),
              _GlassCircleButton(
                key: const ValueKey('notes-fab-mic'),
                icon: Icons.mic_none_rounded,
                size: 60,
                iconSize: 26,
                tint: const Color(0x2EFFFFFF),
                borderColor: const Color(0x66FFFFFF),
                tooltip: 'Quick reflection',
                onTap: _openQuickVoiceSheet,
              ),
            ],
          );

          return Stack(
            children: [
              const Positioned.fill(
                child: _Atmosphere(
                    stops: _kHubStops, colors: _kHubColors, bokeh: _kHubBokeh),
              ),
              SafeArea(
                bottom: false,
                child: ListView(
                  padding: EdgeInsets.fromLTRB(18, 8, 18, 28 + bottomPad),
                  children: [
                    // Top bar: "All N" frosted capsule left, 4-dot frosted circle right.
                    Row(
                      children: [
                        if (canPop) ...[
                          _GlassCircleButton(
                            key: const ValueKey('notes-back'),
                            icon: Icons.chevron_left_rounded,
                            size: 44,
                            iconSize: 24,
                            tooltip: 'Back',
                            onTap: () => Navigator.of(context).pop(),
                          ),
                          const SizedBox(width: 8),
                        ],
                        GestureDetector(
                          key: const ValueKey('notes-filter-pill'),
                          onTap: _openFilterSheet,
                          child: _GlassBox(
                            radius: 999,
                            blur: 16,
                            tint: const Color(0x1FFFFFFF),
                            borderColor: const Color(0x2BFFFFFF),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 12),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(_filter,
                                    style:
                                        _outfit(16, weight: FontWeight.w500)),
                                const SizedBox(width: 8),
                                Text(
                                  '${visible.length}',
                                  style: _outfit(15,
                                      color:
                                          Colors.white.withValues(alpha: 0.55)),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const Spacer(),
                        _GlassCircleButton(
                          key: const ValueKey('notes-open-pages'),
                          icon: Icons.menu_rounded,
                          size: 46,
                          iconSize: 20,
                          tooltip: 'Pages inside NowssB',
                          onTap: () => _openPagesSheet(NotesStore.instance.notes),
                        ),
                        const SizedBox(width: 8),
                        _GlassCircleButton(
                          key: const ValueKey('notes-open-calendar'),
                          icon: Icons.calendar_month_outlined,
                          size: 46,
                          iconSize: 20,
                          tooltip: 'Notes calendar',
                          onTap: _openCalendar,
                        ),
                        const SizedBox(width: 8),
                        GestureDetector(
                          key: const ValueKey('notes-layout-toggle'),
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => _listMode = !_listMode);
                          },
                          child: Semantics(
                            button: true,
                            label: _listMode ? 'Bento grid' : 'List view',
                            child: ClipOval(
                              child: BackdropFilter(
                                filter:
                                    ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                                child: Container(
                                  width: 46,
                                  height: 46,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: groveOn
                                        ? kGroveSage
                                        : const Color(0x1FFFFFFF),
                                    border: Border.all(
                                        color: groveOn
                                            ? const Color(0x66EBE5B9)
                                            : const Color(0x2BFFFFFF)),
                                  ),
                                  alignment: Alignment.center,
                                  child: _listMode
                                      ? Icon(Icons.grid_view_rounded,
                                          size: 18,
                                          color: groveOn
                                              ? kGroveCream
                                              : Colors.white)
                                      : _FourDots(
                                          color: groveOn
                                              ? kGroveCream
                                              : Colors.white),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 26),
                    Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'My Notes',
                          style: _outfit(64,
                              weight: FontWeight.w300,
                              color: groveOn ? kGroveInk : _kHeaderInk,
                              height: 1.02,
                              spacing: -0.5),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Padding(
                        padding: const EdgeInsets.only(right: 14),
                        child: GestureDetector(
                          key: const ValueKey('notes-date-calendar'),
                          behavior: HitTestBehavior.opaque,
                          onTap: _openCalendar,
                          child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: '$dayStr ',
                                style: _outfit(14,
                                    weight: FontWeight.w600,
                                    color: groveOn
                                        ? kGroveInk
                                        : Colors.white.withValues(alpha: 0.78)),
                              ),
                              TextSpan(
                                text: monthStr,
                                style: _outfit(14,
                                    weight: FontWeight.w300,
                                    color: groveOn
                                        ? kGroveDeep
                                        : Colors.white.withValues(alpha: 0.62)),
                              ),
                              TextSpan(
                                text: '  ·  Calendar',
                                style: _outfit(14,
                                    weight: FontWeight.w700,
                                    color: groveOn
                                        ? kGroveInk
                                        : Colors.white),
                              ),
                            ],
                          ),
                        ),
                        ),
                      ),
                    ),
                    if (_search.trim().isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          _GlassBox(
                            radius: 999,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text('Search: "$_search"',
                                    style: _outfit(12.5)),
                                const SizedBox(width: 6),
                                GestureDetector(
                                  onTap: () => setState(() => _search = ''),
                                  child: const Icon(Icons.close_rounded,
                                      size: 15, color: Colors.white),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 18),

                    if (visible.isEmpty) ...[
                      _GlassBox(
                        radius: 32,
                        padding: const EdgeInsets.all(28),
                        child: Column(
                          children: [
                            Icon(Icons.note_alt_outlined,
                                size: 36,
                                color: Colors.white.withValues(alpha: 0.7)),
                            const SizedBox(height: 10),
                            Text('No notes here yet',
                                style: _outfit(18, weight: FontWeight.w500)),
                            const SizedBox(height: 4),
                            Text(
                              'Record a quick thought below or tap + to write.',
                              textAlign: TextAlign.center,
                              style: _outfit(13.5,
                                  color: Colors.white.withValues(alpha: 0.72)),
                            ),
                          ],
                        ),
                      ),
                    ] else if (!_listMode && planNote != null) ...[
                      SizedBox(
                        height: 384,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              flex: 11,
                              child: _BentoPlanCard(
                                note: planNote,
                                onTap: () => _openDetail(planNote),
                                onToggleFavorite: () => NotesStore.instance
                                    .toggleFavorite(planNote.id),
                                onToggleItem: (itemId) => NotesStore.instance
                                    .toggleChecklistItem(planNote.id, itemId),
                              ),
                            ),
                            if (imageNote != null || lectureNote != null) ...[
                              const SizedBox(width: 14),
                              Expanded(
                                flex: 10,
                                child: Column(
                                  children: [
                                    if (imageNote != null)
                                      Expanded(
                                        flex: 11,
                                        child: _BentoImageCard(
                                          note: imageNote,
                                          onTap: () => _openDetail(imageNote),
                                          onToggleFavorite: () => NotesStore
                                              .instance
                                              .toggleFavorite(imageNote.id),
                                        ),
                                      ),
                                    if (imageNote != null &&
                                        lectureNote != null)
                                      const SizedBox(height: 14),
                                    if (lectureNote != null)
                                      Expanded(
                                        flex: 10,
                                        child: _BentoFolderCard(
                                          note: lectureNote,
                                          onTap: () => _openDetail(lectureNote),
                                          onToggleFavorite: () => NotesStore
                                              .instance
                                              .toggleFavorite(lectureNote.id),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 16),
                    _QuickCaptureBar(
                      controller: _quickCtrl,
                      onSubmit: _submitQuick,
                    ),

                    if (rest.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      _WideAtmosphericNoteCard(
                        note: rest.first,
                        minHeight: 176,
                        onTap: () => _openDetail(rest.first),
                        onToggleFavorite: () =>
                            NotesStore.instance.toggleFavorite(rest.first.id),
                        // In the list view the + and mic sit under the list
                        // instead of over the first note's title.
                        overlay: _listMode ? null : Center(child: fabPair),
                      ),
                      for (var i = 1; i < rest.length; i++) ...[
                        const SizedBox(height: 12),
                        _WideAtmosphericNoteCard(
                          note: rest[i],
                          minHeight: 130,
                          onTap: () => _openDetail(rest[i]),
                          onToggleFavorite: () =>
                              NotesStore.instance.toggleFavorite(rest[i].id),
                        ),
                      ],
                      if (_listMode) ...[
                        const SizedBox(height: 22),
                        Center(child: fabPair),
                      ],
                    ] else ...[
                      const SizedBox(height: 22),
                      Center(child: fabPair),
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ── Note Detail / Canvas Page (Phone 2 — Dot-for-Dot) ───────────────────────

class UltraNoteDetailPage extends StatefulWidget {
  const UltraNoteDetailPage({super.key, required this.noteId});
  final String noteId;

  @override
  State<UltraNoteDetailPage> createState() => _UltraNoteDetailPageState();
}

class _UltraNoteDetailPageState extends State<UltraNoteDetailPage> {
  Future<void> _openEditor(NowssbNote note) async {
    await Navigator.of(context).push<NowssbNote>(
      MaterialPageRoute<NowssbNote>(
          builder: (_) => UltraNoteEditorPage(existing: note)),
    );
  }

  Future<void> _addChecklistDialog(NowssbNote note) async {
    final ctrl = TextEditingController();
    final text = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: _GlassBox(
          radius: 28,
          blur: 24,
          tint: const Color(0xE00B140E),
          borderColor: const Color(0x38FFFFFF),
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 26),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Add Checklist Step',
                  style: _outfit(17, weight: FontWeight.w500)),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(999),
                  border:
                      Border.all(color: Colors.white.withValues(alpha: 0.18)),
                ),
                child: TextField(
                  key: const ValueKey('notes-checklist-input'),
                  controller: ctrl,
                  autofocus: true,
                  style: _outfit(15),
                  onSubmitted: (v) => Navigator.of(ctx).pop(v),
                  decoration: InputDecoration(
                    hintText: 'e.g. 10 min morning breath',
                    hintStyle: _outfit(14,
                        color: Colors.white.withValues(alpha: 0.45)),
                    border: InputBorder.none,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              GestureDetector(
                key: const ValueKey('notes-checklist-confirm'),
                onTap: () => Navigator.of(ctx).pop(ctrl.text),
                child: Container(
                  height: 46,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  alignment: Alignment.center,
                  child: Text('Add Step',
                      style: _outfit(14.5,
                          weight: FontWeight.w600, color: _kObsidian)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (text != null && text.trim().isNotEmpty) {
      await NotesStore.instance.addChecklistItem(note.id, text);
    }
  }

  Future<void> _pickImageSheet(NowssbNote note) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _GlassBox(
        radius: 30,
        blur: 24,
        tint: const Color(0xE60B140E),
        borderColor: const Color(0x38FFFFFF),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text('Add Image to Note',
                style: _outfit(17, weight: FontWeight.w500)),
            const SizedBox(height: 12),
            SizedBox(
              height: 92,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: kNotesCuratedImages.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (_, i) {
                  final path = kNotesCuratedImages[i];
                  return GestureDetector(
                    key: ValueKey('notes-curated-img-$i'),
                    onTap: () async {
                      await NotesStore.instance.addImageToNote(note.id, path);
                      if (ctx.mounted) Navigator.of(ctx).pop();
                    },
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: SizedBox(
                        width: 92,
                        height: 92,
                        child: _NotePhoto(path),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 14),
            GestureDetector(
              onTap: () async {
                Navigator.of(ctx).pop();
                try {
                  final picked = await ImagePicker()
                      .pickImage(source: ImageSource.gallery, imageQuality: 85);
                  if (picked != null) {
                    await NotesStore.instance
                        .addImageToNote(note.id, picked.path);
                  }
                } catch (_) {
                  // Gallery unavailable in headless/test environments.
                }
              },
              child: Container(
                height: 46,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                  border:
                      Border.all(color: Colors.white.withValues(alpha: 0.24)),
                ),
                alignment: Alignment.center,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.photo_library_outlined,
                        size: 18, color: Colors.white),
                    const SizedBox(width: 8),
                    Text('Choose from Photo Library',
                        style: _outfit(14, weight: FontWeight.w500)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _shareNote(NowssbNote note) async {
    final buf = StringBuffer()..writeln(note.title);
    if (note.body.isNotEmpty) buf.writeln('\n${note.body}');
    if (note.checklist.isNotEmpty) {
      buf.writeln();
      for (final c in note.checklist) {
        buf.writeln('${c.done ? "[x]" : "[ ]"} ${c.text}');
      }
    }
    final text = buf.toString().trim();
    try {
      await SharePlus.instance.share(ShareParams(text: text));
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: text));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Note copied to clipboard', style: _outfit(13.5)),
          backgroundColor: const Color(0xFF1A2E1A),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _deleteNote(NowssbNote note) async {
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final removed = await NotesStore.instance.deleteNote(note.id);
    if (mounted) nav.pop();
    if (removed != null) {
      final (deletedNote, idx) = removed;
      messenger.showSnackBar(
        SnackBar(
          content: Text('Deleted "${deletedNote.title}"', style: _outfit(13.5)),
          backgroundColor: const Color(0xFF1A2E1A),
          behavior: SnackBarBehavior.floating,
          action: SnackBarAction(
            label: 'Undo',
            textColor: Colors.white,
            onPressed: () => NotesStore.instance.restoreNote(deletedNote, idx),
          ),
        ),
      );
    }
  }

  Future<void> _openActions(NowssbNote note) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _GlassBox(
        radius: 30,
        blur: 24,
        tint: const Color(0xE60B140E),
        borderColor: const Color(0x38FFFFFF),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 16),
            _ActionRow(
              key: const ValueKey('detail-share'),
              icon: Icons.ios_share_rounded,
              label: 'Share note',
              onTap: () {
                Navigator.of(ctx).pop();
                _shareNote(note);
              },
            ),
            const SizedBox(height: 8),
            _ActionRow(
              key: const ValueKey('detail-favorite'),
              icon: note.favorite
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              label:
                  note.favorite ? 'Remove from favorites' : 'Add to favorites',
              onTap: () {
                Navigator.of(ctx).pop();
                NotesStore.instance.toggleFavorite(note.id);
              },
            ),
            const SizedBox(height: 8),
            _ActionRow(
              icon: Icons.edit_outlined,
              label: 'Edit note',
              onTap: () {
                Navigator.of(ctx).pop();
                _openEditor(note);
              },
            ),
            const SizedBox(height: 8),
            _ActionRow(
              key: const ValueKey('detail-delete'),
              icon: Icons.delete_outline_rounded,
              label: 'Delete note',
              onTap: () {
                Navigator.of(ctx).pop();
                _deleteNote(note);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([NotesStore.instance, Settings.instance]),
      builder: (context, _) {
        final note = NotesStore.instance.byId(widget.noteId);
        if (note == null) {
          return Scaffold(
            backgroundColor: groveOn ? const Color(0xFFF7F6F2) : _kObsidian,
            body: Center(
              child: Text('Note removed',
                  style: _outfit(16, color: groveOn ? kGroveInk : Colors.white70)),
            ),
          );
        }
        final leftImg = note.images.length > 1 ? note.images[1] : _kImgMist;
        final rightImg = note.images.length > 2 ? note.images[2] : _kImgPrism;
        final glow = note.mood == NoteMood.forest
            ? const Color(0xFF5C8450)
            : note.mood.mid;
        final glowTop = note.mood == NoteMood.forest
            ? const Color(0xFF6E9A64)
            : note.mood.top;

        return Scaffold(
          key: const ValueKey('ultra-note-detail-page'),
          backgroundColor: groveOn ? const Color(0xFFF7F6F2) : _kObsidian,
          body: Stack(
            children: [
              Positioned.fill(
                child: _Atmosphere(
                  stops: const [0.0, 0.10, 0.22, 0.36, 0.52, 0.70, 1.0],
                  colors: [
                    glowTop,
                    glow,
                    Color.lerp(glow, _kObsidian, 0.45)!,
                    Color.lerp(glow, _kObsidian, 0.75)!,
                    Color.lerp(glow, _kObsidian, 0.92)!,
                    _kObsidian,
                    _kObsidian,
                  ],
                  bokeh: [
                    _Bokeh(
                        0.55, 0.02, 0.55, glowTop.withValues(alpha: 0.55), 1.6),
                    const _Bokeh(0.9, 0.2, 0.4, Color(0x223E6A38), 1.0),
                  ],
                ),
              ),
              SafeArea(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(22, 10, 22, 40),
                  children: [
                    // Top bar: frosted < circle left; portrait mood orb + frosted share circle right.
                    Row(
                      children: [
                        _GlassCircleButton(
                          key: const ValueKey('detail-back'),
                          icon: Icons.chevron_left_rounded,
                          size: 46,
                          iconSize: 24,
                          tint: const Color(0x1AFFFFFF),
                          borderColor: const Color(0x26FFFFFF),
                          tooltip: 'Back',
                          onTap: () => Navigator.of(context).pop(),
                        ),
                        const Spacer(),
                        GestureDetector(
                          key: const ValueKey('detail-mood-shift'),
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            NotesStore.instance.updateNote(
                                note.copyWith(mood: note.mood.next));
                          },
                          child: Semantics(
                            button: true,
                            label: 'Change background mood',
                            child: Container(
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.28),
                                    width: 1),
                              ),
                              child: ClipOval(
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    const _NotePhoto(
                                        'assets/notes/notes_sunlit_reflection.jpg',
                                        alignment: Alignment(0, -0.4)),
                                    if (note.mood != NoteMood.forest)
                                      ColoredBox(
                                          color: note.mood.mid
                                              .withValues(alpha: 0.45)),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        _GlassCircleButton(
                          key: const ValueKey('detail-actions'),
                          icon: Icons.ios_share_rounded,
                          size: 46,
                          iconSize: 20,
                          tint: const Color(0x1AFFFFFF),
                          borderColor: const Color(0x26FFFFFF),
                          tooltip: 'Share and more',
                          onTap: () => _openActions(note),
                        ),
                      ],
                    ),
                    const SizedBox(height: 30),

                    // Giant thin editorial title with the compact toolbar floating over its lower half.
                    SizedBox(
                      height: 124,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Positioned(
                            left: 0,
                            right: 0,
                            top: 0,
                            child: GestureDetector(
                              onTap: () => _openEditor(note),
                              child: Text(
                                note.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: _outfit(
                                  46,
                                  weight: FontWeight.w300,
                                  color: groveOn
                                      ? kGroveInk
                                      : const Color(0xFFA9C2B0)
                                          .withValues(alpha: 0.92),
                                  height: 1.04,
                                  spacing: -0.6,
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            left: 0,
                            bottom: 0,
                            child: _EditorToolbarPill(
                              onAdd: () => _addChecklistDialog(note),
                              onMiddle: () => _pickImageSheet(note),
                              middleIcon: Icons.checklist_rounded,
                              middleLabel: 'Add checklist step',
                              onEdit: () => _openEditor(note),
                              addKey: const ValueKey('detail-title-add'),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),

                    if (note.body.isNotEmpty)
                      GestureDetector(
                        onTap: () => _openEditor(note),
                        child: Text(
                          note.body,
                          textAlign: note.textAlign,
                          style: _outfit(
                            note.fontSize < 15 ? 15 : note.fontSize,
                            weight: note.fontWeight,
                            color: groveOn
                                ? kGroveInk
                                : Colors.white.withValues(alpha: 0.94),
                            height: 1.42,
                          ),
                        ),
                      ),
                    const SizedBox(height: 22),

                    GestureDetector(
                      key: const ValueKey('detail-tap-continue'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _openEditor(note),
                      child: Row(
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                                color: groveOn ? kGroveInk : Colors.white,
                                shape: BoxShape.circle),
                          ),
                          Container(
                              width: 1.6,
                              height: 22,
                              color: groveOn
                                  ? kGroveInk
                                  : Colors.white.withValues(alpha: 0.9)),
                          const SizedBox(width: 6),
                          Text(
                            'Tap here to continue...',
                            style: _outfit(16,
                                color: groveOn
                                    ? kGroveDeep
                                    : Colors.white.withValues(alpha: 0.42)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    Align(
                      alignment: Alignment.centerLeft,
                      child: _EditorToolbarPill(
                        onAdd: () => _addChecklistDialog(note),
                        onMiddle: () => _pickImageSheet(note),
                        middleIcon: Icons.camera_alt_outlined,
                        middleLabel: 'Add image',
                        onEdit: () => _openEditor(note),
                        addKey: const ValueKey('detail-add-step'),
                        middleKey: const ValueKey('detail-add-image'),
                        editKey: const ValueKey('detail-edit-pencil'),
                      ),
                    ),
                    const SizedBox(height: 26),

                    // 3-card overlapping media strip.
                    LayoutBuilder(
                      builder: (context, c) {
                        final w = c.maxWidth;
                        final unit = w / 350;
                        return SizedBox(
                          height: 232 * unit,
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              // Left: soft blurred icy pale-blue glass card.
                              Positioned(
                                left: 0,
                                top: 34 * unit,
                                width: 104 * unit,
                                height: 138 * unit,
                                child: Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(24),
                                    boxShadow: [
                                      BoxShadow(
                                        color: const Color(0xFF8FC4E6)
                                            .withValues(alpha: 0.18),
                                        blurRadius: 24,
                                      ),
                                    ],
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(24),
                                    child: Stack(
                                      fit: StackFit.expand,
                                      children: [
                                        _NotePhoto(leftImg, blur: 7),
                                        DecoratedBox(
                                          decoration: BoxDecoration(
                                            gradient: LinearGradient(
                                              begin: Alignment.topLeft,
                                              end: Alignment.bottomRight,
                                              colors: [
                                                const Color(0xFF6FA8CC)
                                                    .withValues(alpha: 0.55),
                                                const Color(0xFFB9D8EA)
                                                    .withValues(alpha: 0.35),
                                                const Color(0xFFEAF4FA)
                                                    .withValues(alpha: 0.55),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              // Middle: dark translucent "+ Add Image" tucked behind the right card.
                              Positioned(
                                left: 116 * unit,
                                top: 30 * unit,
                                width: 104 * unit,
                                height: 142 * unit,
                                child: GestureDetector(
                                  key: const ValueKey('detail-add-image-card'),
                                  onTap: () => _pickImageSheet(note),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(24),
                                    child: BackdropFilter(
                                      filter: ImageFilter.blur(
                                          sigmaX: 14, sigmaY: 14),
                                      child: Container(
                                        decoration: BoxDecoration(
                                          borderRadius:
                                              BorderRadius.circular(24),
                                          gradient: LinearGradient(
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight,
                                            colors: [
                                              Colors.white
                                                  .withValues(alpha: 0.10),
                                              Colors.white
                                                  .withValues(alpha: 0.03),
                                            ],
                                          ),
                                          border: Border.all(
                                              color: Colors.white
                                                  .withValues(alpha: 0.10)),
                                        ),
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Icon(Icons.add_rounded,
                                                size: 18,
                                                color: Colors.white
                                                    .withValues(alpha: 0.55)),
                                            const SizedBox(height: 6),
                                            Text('Add Image',
                                                style: _outfit(13,
                                                    color: Colors.white
                                                        .withValues(
                                                            alpha: 0.55))),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              // Right: larger tilted holographic prism card overlapping the middle card.
                              Positioned(
                                left: 186 * unit,
                                top: 4 * unit,
                                width: 172 * unit,
                                height: 200 * unit,
                                child: Transform.rotate(
                                  angle: 0.12,
                                  child: GestureDetector(
                                    onTap: () => _pickImageSheet(note),
                                    child: Container(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(28),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.white
                                                .withValues(alpha: 0.22),
                                            blurRadius: 26,
                                          ),
                                          BoxShadow(
                                            color: const Color(0xFFFF7BC8)
                                                .withValues(alpha: 0.22),
                                            blurRadius: 34,
                                            offset: const Offset(-6, 6),
                                          ),
                                        ],
                                      ),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(28),
                                        child: Stack(
                                          fit: StackFit.expand,
                                          children: [
                                            ColorFiltered(
                                              colorFilter:
                                                  const ColorFilter.matrix([
                                                1.25, 0, 0, 0, 28, //
                                                0, 1.25, 0, 0, 28, //
                                                0, 0, 1.25, 0, 34, //
                                                0, 0, 0, 1, 0,
                                              ]),
                                              child: _NotePhoto(rightImg),
                                            ),
                                            // Lift the dark prism photo into
                                            // the reference's luminous
                                            // holographic blue / pink look.
                                            const DecoratedBox(
                                              decoration: BoxDecoration(
                                                gradient: LinearGradient(
                                                  begin: Alignment.topRight,
                                                  end: Alignment.bottomLeft,
                                                  colors: [
                                                    Color(0x8C7FA8F0),
                                                    Color(0x59C9B8FF),
                                                    Color(0x40FF9AD5),
                                                    Color(0x1AFFFFFF),
                                                  ],
                                                ),
                                              ),
                                            ),
                                            const DecoratedBox(
                                              decoration: BoxDecoration(
                                                gradient: LinearGradient(
                                                  begin: Alignment.topCenter,
                                                  end: Alignment.bottomCenter,
                                                  stops: [0.42, 0.78, 1.0],
                                                  colors: [
                                                    Colors.transparent,
                                                    Color(0x99F4F6FB),
                                                    Color(0xF2FFFFFF)
                                                  ],
                                                ),
                                              ),
                                            ),
                                            DecoratedBox(
                                              decoration: BoxDecoration(
                                                borderRadius:
                                                    BorderRadius.circular(28),
                                                border: Border.all(
                                                    color: Colors.white
                                                        .withValues(
                                                            alpha: 0.55),
                                                    width: 1.2),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),

                    const SizedBox(height: 8),
                    Text(
                      'Practice Steps',
                      style: _outfit(22,
                          weight: FontWeight.w400,
                          color: Colors.white.withValues(alpha: 0.62)),
                    ),
                    if (note.checklist.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      for (final item in note.checklist) ...[
                        Row(
                          children: [
                            Expanded(
                              child: _ChecklistGlassPill(
                                item: item,
                                onToggle: () => NotesStore.instance
                                    .toggleChecklistItem(note.id, item.id),
                              ),
                            ),
                            const SizedBox(width: 6),
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => NotesStore.instance
                                  .removeChecklistItem(note.id, item.id),
                              child: SizedBox(
                                width: 32,
                                height: 32,
                                child: Icon(Icons.close_rounded,
                                    size: 16,
                                    color:
                                        Colors.white.withValues(alpha: 0.45)),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                      ],
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow(
      {super.key,
      required this.icon,
      required this.label,
      required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Container(
          height: 50,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
          ),
          child: Row(
            children: [
              Icon(icon, size: 19, color: Colors.white),
              const SizedBox(width: 12),
              Text(label, style: _outfit(15, weight: FontWeight.w500)),
            ],
          ),
        ),
      );
}

/// Compact frosted toolbar pill: [white + circle] [middle icon] [pencil].
class _EditorToolbarPill extends StatelessWidget {
  const _EditorToolbarPill({
    required this.onAdd,
    required this.onMiddle,
    required this.middleIcon,
    required this.middleLabel,
    required this.onEdit,
    this.addKey,
    this.middleKey,
    this.editKey,
  });

  final VoidCallback onAdd;
  final VoidCallback onMiddle;
  final IconData middleIcon;
  final String middleLabel;
  final VoidCallback onEdit;
  final Key? addKey;
  final Key? middleKey;
  final Key? editKey;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            padding: const EdgeInsets.fromLTRB(4, 4, 10, 4),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              color: groveOn ? kGroveSage : Colors.white.withValues(alpha: 0.06),
              border: Border.all(
                  color: groveOn
                      ? const Color(0x66EBE5B9)
                      : Colors.white.withValues(alpha: 0.12)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _GlassCircleButton(
                  key: addKey,
                  icon: Icons.add_rounded,
                  size: 46,
                  iconSize: 24,
                  filledWhite: true,
                  iconColor: const Color(0xFF1E4A4A),
                  tooltip: 'Add',
                  onTap: onAdd,
                ),
                const SizedBox(width: 6),
                GestureDetector(
                  key: middleKey,
                  behavior: HitTestBehavior.opaque,
                  onTap: onMiddle,
                  child: Semantics(
                    button: true,
                    label: middleLabel,
                    child: SizedBox(
                      width: 44,
                      height: 44,
                      child: Icon(middleIcon,
                          size: 22,
                          color: Colors.white.withValues(alpha: 0.92)),
                    ),
                  ),
                ),
                GestureDetector(
                  key: editKey,
                  behavior: HitTestBehavior.opaque,
                  onTap: onEdit,
                  child: Semantics(
                    button: true,
                    label: 'Edit note',
                    child: SizedBox(
                      width: 44,
                      height: 44,
                      child: Icon(Icons.edit_outlined,
                          size: 22,
                          color: Colors.white.withValues(alpha: 0.92)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}

// ── Focused Text Editor Page (Phone 3 — Dot-for-Dot) ────────────────────────

class UltraNoteEditorPage extends StatefulWidget {
  const UltraNoteEditorPage({super.key, this.existing});
  final NowssbNote? existing;

  @override
  State<UltraNoteEditorPage> createState() => _UltraNoteEditorPageState();
}

class _UltraNoteEditorPageState extends State<UltraNoteEditorPage> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _bodyCtrl;
  late NoteMood _mood;
  late NoteKind _kind;
  late double _fontSize;
  late int _alignIdx;
  late int _weightIdx;
  late String _wordTag;
  final FocusNode _titleFocus = FocusNode();

  static const _fontSizes = [14.0, 16.0, 18.0, 20.0];

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleCtrl = TextEditingController(text: e?.title ?? '');
    _bodyCtrl = TextEditingController(text: e?.body ?? '');
    _mood = e?.mood ?? NoteMood.forest;
    _kind = e?.kind ?? NoteKind.reflection;
    _fontSize = e?.fontSize ?? 16;
    _alignIdx = e?.textAlignIndex ?? 0;
    _weightIdx = e?.fontWeightIndex ?? 0;
    _wordTag = e?.wordTag ?? '';
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _bodyCtrl.dispose();
    _titleFocus.dispose();
    super.dispose();
  }

  TextAlign get _textAlign => switch (_alignIdx) {
        1 => TextAlign.center,
        2 => TextAlign.right,
        _ => TextAlign.left,
      };

  FontWeight get _fontWeight => switch (_weightIdx) {
        1 => FontWeight.w500,
        2 => FontWeight.w700,
        _ => FontWeight.w400,
      };

  Future<void> _save() async {
    HapticFeedback.selectionClick();
    final title = _titleCtrl.text.trim();
    final body = _bodyCtrl.text.trim();
    if (title.isEmpty && body.isEmpty) {
      Navigator.of(context).pop();
      return;
    }
    if (widget.existing != null) {
      final updated = widget.existing!.copyWith(
        title: title.isEmpty ? 'Untitled Note' : title,
        body: body,
        mood: _mood,
        kind: _kind,
        wordTag: _wordTag,
        fontSize: _fontSize,
        textAlignIndex: _alignIdx,
        fontWeightIndex: _weightIdx,
      );
      await NotesStore.instance.updateNote(updated);
      if (mounted) Navigator.of(context).pop(updated);
    } else {
      final created = await NotesStore.instance.addNote(
        title: title.isEmpty ? 'Untitled Note' : title,
        body: body,
        mood: _mood,
        kind: _kind,
        wordTag: _wordTag,
        fontSize: _fontSize,
        textAlignIndex: _alignIdx,
        fontWeightIndex: _weightIdx,
      );
      if (mounted) Navigator.of(context).pop(created);
    }
  }

  void _cycleFontSize() {
    final idx = _fontSizes.indexOf(_fontSize);
    setState(() => _fontSize = _fontSizes[(idx + 1) % _fontSizes.length]);
  }

  @override
  Widget build(BuildContext context) {
    final ghost = widget.existing?.title ?? '';
    final keyboard = MediaQuery.of(context).viewInsets.bottom;
    final sizes = <double>[_fontSize - 1, _fontSize, _fontSize + 1];
    return Scaffold(
      key: const ValueKey('ultra-note-editor-page'),
      backgroundColor:
          groveOn ? const Color(0xFFF7F6F2) : const Color(0xFF070808),
      resizeToAvoidBottomInset: true,
      body: Stack(
        children: [
          const Positioned.fill(
            child: _Atmosphere(
              stops: [0.0, 0.36, 0.48, 0.58, 0.68, 1.0],
              colors: [
                Color(0xFF070707),
                Color(0xFF080909),
                Color(0xFF0C1518),
                Color(0xFF122227),
                Color(0xFF0B100D),
                Color(0xFF090C0A),
              ],
              bokeh: [
                _Bokeh(0.02, 0.53, 0.42, Color(0x66355F6B), 1.0),
                _Bokeh(0.30, 0.50, 0.30, Color(0x333E6470), 1.2),
              ],
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                  child: Row(
                    children: [
                      _GlassCircleButton(
                        key: const ValueKey('editor-back'),
                        icon: Icons.chevron_left_rounded,
                        size: 52,
                        iconSize: 26,
                        tint: const Color(0x14FFFFFF),
                        borderColor: const Color(0x14FFFFFF),
                        tooltip: 'Cancel',
                        onTap: () => Navigator.of(context).pop(),
                      ),
                      const Spacer(),
                      GestureDetector(
                        key: const ValueKey('editor-save'),
                        onTap: _save,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                            child: Container(
                              height: 52,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 26),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(999),
                                color: Colors.white.withValues(alpha: 0.12),
                                border: Border.all(
                                    color:
                                        Colors.white.withValues(alpha: 0.08)),
                              ),
                              alignment: Alignment.center,
                              child: Text('Save',
                                  style: _outfit(17, weight: FontWeight.w400)),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(22, 10, 22, 16),
                    children: [
                      // Soft blurred title ghost at the top, like the reference.
                      SizedBox(
                        height: 64,
                        child: ghost.isEmpty
                            ? null
                            : ImageFiltered(
                                imageFilter:
                                    ImageFilter.blur(sigmaX: 9, sigmaY: 9),
                                child: Opacity(
                                  opacity: 0.42,
                                  child: Text(
                                    ghost,
                                    maxLines: 2,
                                    overflow: TextOverflow.clip,
                                    style: _outfit(40,
                                        weight: FontWeight.w300, height: 1.05),
                                  ),
                                ),
                              ),
                      ),
                      const SizedBox(height: 18),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: _EditorToolbarPill(
                          onAdd: () {
                            final cur = _bodyCtrl.text;
                            final prefix = cur.isEmpty || cur.endsWith('\n')
                                ? '• '
                                : '\n• ';
                            _bodyCtrl.text = '$cur$prefix';
                            _bodyCtrl.selection = TextSelection.collapsed(
                                offset: _bodyCtrl.text.length);
                          },
                          onMiddle: () => setState(() => _kind =
                              _kind == NoteKind.plan
                                  ? NoteKind.reflection
                                  : NoteKind.plan),
                          middleIcon: Icons.checklist_rounded,
                          middleLabel: 'Checklist note',
                          onEdit: () =>
                              FocusScope.of(context).requestFocus(FocusNode()),
                        ),
                      ),
                      const SizedBox(height: 12),
                      // Title reads as a soft blurred line until tapped, like
                      // the reference; it sharpens while being edited.
                      ListenableBuilder(
                        listenable: _titleFocus,
                        builder: (context, child) => GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _titleFocus.requestFocus(),
                          child: ImageFiltered(
                            enabled: !_titleFocus.hasFocus,
                            imageFilter:
                                ImageFilter.blur(sigmaX: 3.2, sigmaY: 3.2),
                            child: Opacity(
                              opacity: _titleFocus.hasFocus ? 1 : 0.55,
                              child: child,
                            ),
                          ),
                        ),
                        child: TextField(
                          key: const ValueKey('editor-title-input'),
                          controller: _titleCtrl,
                          focusNode: _titleFocus,
                          style: _outfit(24,
                              weight: FontWeight.w300,
                              color: groveOn
                                  ? kGroveInk
                                  : Colors.white.withValues(alpha: 0.92)),
                          decoration: InputDecoration(
                            hintText: 'Note title...',
                            hintStyle: _outfit(24,
                                weight: FontWeight.w300,
                                color: groveOn
                                    ? kGroveDeep
                                    : Colors.white.withValues(alpha: 0.30)),
                            border: InputBorder.none,
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      // Luminous translucent highlighted text block with selection handles.
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
                            decoration: BoxDecoration(
                              color: const Color(0xFFB9C6CC)
                                  .withValues(alpha: 0.16),
                            ),
                            child: TextField(
                              key: const ValueKey('editor-body-input'),
                              controller: _bodyCtrl,
                              maxLines: null,
                              minLines: 4,
                              textAlign: _textAlign,
                              cursorColor: groveOn ? kGroveInk : Colors.white,
                              style: _outfit(_fontSize + 1,
                                  weight: _fontWeight,
                                  height: 1.38,
                                  color: groveOn ? kGroveInk : Colors.white),
                              decoration: const InputDecoration(
                                hintText: '',
                                border: InputBorder.none,
                                isDense: true,
                                contentPadding: EdgeInsets.zero,
                              ),
                            ),
                          ),
                          Positioned(
                            left: -4,
                            top: -5,
                            child: Container(
                              width: 9,
                              height: 9,
                              decoration: const BoxDecoration(
                                  color: Colors.white, shape: BoxShape.circle),
                            ),
                          ),
                          Positioned(
                            right: -4,
                            bottom: -5,
                            child: Container(
                              width: 9,
                              height: 9,
                              decoration: const BoxDecoration(
                                  color: Colors.white, shape: BoxShape.circle),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'Tap here to continue...',
                        style: _outfit(17,
                            color: groveOn
                                ? kGroveDeep
                                : Colors.white.withValues(alpha: 0.40)),
                      ),
                    ],
                  ),
                ),

                // Dark frosted formatting bar: Aa | mood dot | align | 15 16 17
                Padding(
                  padding: EdgeInsets.fromLTRB(8, 4, 8, keyboard > 0 ? 8 : 14),
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(34), bottom: Radius.circular(28)),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                        decoration: BoxDecoration(
                          color:
                              const Color(0xFF0E1410).withValues(alpha: 0.78),
                          borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(34),
                              bottom: Radius.circular(28)),
                          border: Border.all(
                              color: Colors.white.withValues(alpha: 0.08)),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 10,
                              child: _FormatCell(
                                key: const ValueKey('editor-fmt-weight'),
                                onTap: () => setState(
                                    () => _weightIdx = (_weightIdx + 1) % 3),
                                child: Text('Aa',
                                    style: _outfit(16, weight: _fontWeight)),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 10,
                              child: _FormatCell(
                                key: const ValueKey('editor-fmt-mood'),
                                onTap: () => setState(() => _mood = _mood.next),
                                child: Container(
                                  width: 18,
                                  height: 18,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                        color: Colors.white, width: 2.4),
                                  ),
                                  padding: const EdgeInsets.all(2.6),
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color:
                                            _mood.mid.withValues(alpha: 0.55)),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 10,
                              child: _FormatCell(
                                key: const ValueKey('editor-fmt-align'),
                                onTap: () => setState(
                                    () => _alignIdx = (_alignIdx + 1) % 3),
                                child: Icon(
                                  switch (_alignIdx) {
                                    1 => Icons.format_align_center_rounded,
                                    2 => Icons.format_align_right_rounded,
                                    _ => Icons.format_align_left_rounded,
                                  },
                                  size: 20,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 13,
                              child: GestureDetector(
                                key: const ValueKey('editor-fmt-size'),
                                behavior: HitTestBehavior.opaque,
                                onTap: _cycleFontSize,
                                child: Container(
                                  height: 44,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                        color: Colors.white
                                            .withValues(alpha: 0.16)),
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceEvenly,
                                    children: [
                                      for (var i = 0; i < sizes.length; i++)
                                        Text(
                                          '${sizes[i].toInt()}',
                                          style: _outfit(
                                            i == 1 ? 16 : 13,
                                            weight: i == 1
                                                ? FontWeight.w500
                                                : FontWeight.w400,
                                            color: Colors.white.withValues(
                                                alpha: i == 1 ? 1 : 0.32),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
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
      ),
    );
  }
}

class _FormatCell extends StatelessWidget {
  const _FormatCell({super.key, required this.onTap, required this.child});
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Container(
          height: 44,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
          ),
          alignment: Alignment.center,
          child: child,
        ),
      );
}

/// Month view of NowssB notes. Every day that has a note can be opened,
/// and every note page has an Open button.
class NotesCalendarPage extends StatefulWidget {
  const NotesCalendarPage({super.key});

  @override
  State<NotesCalendarPage> createState() => _NotesCalendarPageState();
}

class _NotesCalendarPageState extends State<NotesCalendarPage> {
  late DateTime _month;
  late DateTime _day;

  static const _months = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];
  static const _week = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month);
    _day = DateTime(now.year, now.month, now.day);
    NotesStore.instance.load();
  }

  bool _same(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  void _open(NowssbNote note) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => pageForNote(note)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const ValueKey('notes-calendar-page'),
      backgroundColor: Colors.white,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: NotesStore.instance,
          builder: (context, _) {
            final notes = NotesStore.instance.notes;
            final onDay = notes.where((n) {
              final c = n.createdAt.toLocal();
              final u = n.updatedAt.toLocal();
              return _same(c, _day) || _same(u, _day);
            }).toList();
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: [
                Row(
                  children: [
                    _plainCircle(
                      Icons.chevron_left_rounded,
                      'Back',
                      () => Navigator.of(context).maybePop(),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Notes calendar',
                        style: TextStyle(
                          color: Color(0xFF1A1A1E),
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    _plainCircle(Icons.chevron_left_rounded, 'Previous month', () {
                      setState(() => _month = DateTime(_month.year, _month.month - 1));
                    }),
                    Expanded(
                      child: Text(
                        '${_months[_month.month - 1]} ${_month.year}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFF1A1A1E),
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    _plainCircle(Icons.chevron_right_rounded, 'Next month', () {
                      setState(() => _month = DateTime(_month.year, _month.month + 1));
                    }),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    for (final d in _week)
                      Expanded(
                        child: Text(
                          d,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Color(0xFF8A8F98),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                _monthGrid(notes),
                const SizedBox(height: 22),
                Text(
                  'On ${_day.day} ${_months[_day.month - 1]}',
                  style: const TextStyle(
                    color: Color(0xFF1A1A1E),
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                if (onDay.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      'No note on this day.',
                      style: TextStyle(color: Color(0xFF6B7280)),
                    ),
                  )
                else
                  for (final note in onDay) _noteRow(note),
                const SizedBox(height: 18),
                const Text(
                  'Pages inside NowssB',
                  style: TextStyle(
                    color: Color(0xFF1A1A1E),
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Every note is its own page. Open is the way in.',
                  style: TextStyle(color: Color(0xFF6B7280), fontSize: 13),
                ),
                const SizedBox(height: 8),
                for (final note in notes) _noteRow(note),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _monthGrid(List<NowssbNote> notes) {
    final first = DateTime(_month.year, _month.month, 1);
    final count = DateUtils.getDaysInMonth(_month.year, _month.month);
    final lead = first.weekday - 1;
    final rows = ((lead + count) / 7).ceil();
    final marked = <int>{
      for (final n in notes)
        if (n.createdAt.toLocal().year == _month.year &&
            n.createdAt.toLocal().month == _month.month)
          n.createdAt.toLocal().day,
      for (final n in notes)
        if (n.updatedAt.toLocal().year == _month.year &&
            n.updatedAt.toLocal().month == _month.month)
          n.updatedAt.toLocal().day,
    };
    return Column(
      children: [
        for (var r = 0; r < rows; r++)
          Row(
            children: [
              for (var c = 0; c < 7; c++)
                Expanded(child: _dayCell(r * 7 + c - lead, count, marked)),
            ],
          ),
      ],
    );
  }

  Widget _dayCell(int index, int count, Set<int> marked) {
    if (index < 0 || index >= count) return const SizedBox(height: 42);
    final day = index + 1;
    final date = DateTime(_month.year, _month.month, day);
    final on = _same(date, _day);
    final has = marked.contains(day);
    return GestureDetector(
      key: ValueKey('notes-cal-$day'),
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _day = date),
      child: SizedBox(
        height: 42,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: on ? const Color(0xFF1A1A1E) : Colors.transparent,
                shape: BoxShape.circle,
              ),
              child: Text(
                '$day',
                style: TextStyle(
                  color: on ? Colors.white : const Color(0xFF1A1A1E),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Container(
              width: 4,
              height: 4,
              decoration: BoxDecoration(
                color: has
                    ? (on ? const Color(0xFF1A1A1E) : const Color(0xFF7A6CC4))
                    : Colors.transparent,
                shape: BoxShape.circle,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _noteRow(NowssbNote note) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE6E6EA)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    note.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF1A1A1E),
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    note.kind.label,
                    style: const TextStyle(color: Color(0xFF6B7280), fontSize: 12),
                  ),
                ],
              ),
            ),
            TextButton(
              key: ValueKey('notes-cal-open-${note.id}'),
              onPressed: () => _open(note),
              child: const Text(
                'Open',
                style: TextStyle(
                  color: Color(0xFF1A1A1E),
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _plainCircle(IconData icon, String tip, VoidCallback onTap) {
    return IconButton(
      tooltip: tip,
      onPressed: onTap,
      icon: Icon(icon, color: const Color(0xFF1A1A1E)),
    );
  }
}
