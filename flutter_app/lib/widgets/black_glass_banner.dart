/// Black glass banner row — Notifications-level blur language.
///
/// Layout: title/sub on the left, thin vertical divider, then an SVG (or
/// child) icon inside a **white circle** on the **right**. Used by the
/// My routine page and anywhere a NowssB black/white glass action row
/// is needed. No emoji — SVG only.
library;

import 'package:nowssb/widgets/nowssb_icon.dart';
import 'dart:math' as math;

import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'home_parts.dart';
import 'nwsb_icon.dart';
import '../admin/template/editable.dart';
import 'package:nowssb/data/app_haptics.dart';

/// Notifications-sheet blur (CSS blur(26px) → sigma ≈ 13).
const double kNotifGlassSigma = 13;

class BlackGlassBanner extends StatelessWidget {
  const BlackGlassBanner({
    super.key,
    required this.title,
    this.subtitle,
    this.mark,
    this.markViewBox = 24,
    this.icon,
    this.onTap,
    this.margin = const EdgeInsets.only(bottom: 10),
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
  });

  final String title;
  final String? subtitle;
  final String? mark;
  final double markViewBox;
  final Widget? icon;
  final VoidCallback? onTap;
  final EdgeInsets margin;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(22);
    final body = Padding(
      padding: margin,
      child: ClipRRect(
        borderRadius: r,
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(
            sigmaX: kNotifGlassSigma,
            sigmaY: kNotifGlassSigma,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0xB8000000),
              borderRadius: r,
              border: Border.all(color: const Color(0x24FFFFFF)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x73000000),
                  blurRadius: 32,
                  offset: Offset(0, 14),
                ),
              ],
            ),
            child: Padding(
              padding: padding,
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        EditableLabel('black_glass_banner.BlackGlassBanner',
                          title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.2,
                          ),
                        ),
                        if (subtitle != null && subtitle!.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            subtitle!,
                            style: const TextStyle(
                              color: Color(0x9EFFFFFF),
                              fontSize: 12,
                              fontWeight: FontWeight.w400,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 36,
                    margin: const EdgeInsets.symmetric(horizontal: 14),
                    color: const Color(0x33FFFFFF),
                  ),
                  Container(
                    width: 46,
                    height: 46,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: icon ??
                        NwsbIcon(
                          mark ?? NwsbMarks.arrow,
                          size: 20,
                          viewBox: markViewBox,
                          color: const Color(0xFF0A0A12),
                        ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (onTap == null) return body;
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        borderRadius: r,
        onTap: () {
          AppHaptics.selection();
          onTap!();
        },
        child: body,
      ),
    );
  }
}

/// Frosted glass panel — Notifications sheet fill/blur/radius.
class NotifGlassPanel extends StatelessWidget {
  const NotifGlassPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.margin = EdgeInsets.zero,
    this.radius = 22,
  });

  final Widget child;
  final EdgeInsets padding;
  final EdgeInsets margin;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    return Padding(
      padding: margin,
      child: ClipRRect(
        borderRadius: r,
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(
            sigmaX: kNotifGlassSigma,
            sigmaY: kNotifGlassSigma,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0x0FFFFFFF),
              borderRadius: r,
              border: Border.all(color: const Color(0x24FFFFFF)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x8C000000),
                  blurRadius: 40,
                  offset: Offset(0, 16),
                ),
              ],
            ),
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}

/// Customized-panel heavy frost (CSS blur ~40px → sigma ≈ 22).
const double kHeavyGlassSigma = 22;

/// Large glass card matching the Customize panel language.
class HeavyGlassPanel extends StatelessWidget {
  const HeavyGlassPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(12, 14, 12, 16),
    this.margin = EdgeInsets.zero,
    this.radius = 28,
  });

  final Widget child;
  final EdgeInsets padding;
  final EdgeInsets margin;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    return Padding(
      padding: margin,
      child: ClipRRect(
        borderRadius: r,
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(
            sigmaX: kHeavyGlassSigma,
            sigmaY: kHeavyGlassSigma,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0x12FFFFFF),
              borderRadius: r,
              border: Border.all(color: const Color(0x2EFFFFFF)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0xA6000000),
                  blurRadius: 48,
                  offset: Offset(0, 18),
                ),
              ],
            ),
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}

/// Solid dark nested row wrapper — Customize `.cust-row` on Fashion.
class NestedDarkWrap extends StatelessWidget {
  const NestedDarkWrap({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    this.margin = const EdgeInsets.only(bottom: 10),
    this.radius = 16,
    this.onTap,
  });

  final Widget child;
  final EdgeInsets padding;
  final EdgeInsets margin;
  final double radius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    final body = Container(
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        color: const Color(0xFF000000),
        borderRadius: r,
        border: Border.all(color: const Color(0x24FFFFFF)),
      ),
      child: child,
    );
    if (onTap == null) return body;
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        borderRadius: r,
        onTap: () {
          AppHaptics.selection();
          onTap!();
        },
        child: body,
      ),
    );
  }
}

/// Black top banner — Customize experience (`#customizeExperienceBanner`).
class CustomizeBlackBanner extends StatelessWidget {
  const CustomizeBlackBanner({
    super.key,
    required this.title,
    this.subtitle,
    this.onTap,
    this.margin = const EdgeInsets.only(bottom: 14),
    this.scrollSubtitle = true,
  });

  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final EdgeInsets margin;

  /// False: the subtitle sits still and wraps onto a second line if needed.
  final bool scrollSubtitle;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(20);
    final body = Container(
      margin: margin,
      constraints: const BoxConstraints(minHeight: 96),
      padding: const EdgeInsets.fromLTRB(22, 18, 18, 18),
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: r,
        border: Border.all(color: const Color(0x29FFFFFF)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                EditableLabel('black_glass_banner.CustomizeBlackBanner',
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    height: 1.15,
                    letterSpacing: -0.4,
                  ),
                ),
                if (subtitle != null && subtitle!.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  if (!scrollSubtitle)
                    Text(
                      subtitle!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0x99FFFFFF),
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        height: 1.35,
                      ),
                    )
                  else
                  GentleMarqueeText(
                    subtitle!,
                    style: const TextStyle(
                      color: Color(0x99FFFFFF),
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      height: 1.35,
                    ),
                    duration: const Duration(milliseconds: 11000),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 46,
            height: 46,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: NwsbIcon(
              NwsbMarks.enterArrow,
              size: 16,
              viewBox: 12,
              color: const Color(0xFF060C18),
              strokeWidth: 1.9,
              cap: 'square',
            ),
          ),
        ],
      ),
    );
    if (onTap == null) return body;
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        borderRadius: r,
        onTap: () {
          AppHaptics.selection();
          onTap!();
        },
        child: body,
      ),
    );
  }
}

/// Fashion My Routine black banner — title + subtitle + white circle arrow.
/// Lives OUTSIDE glass/white section wrappers.
class RoutineStyleBlackBanner extends StatelessWidget {
  const RoutineStyleBlackBanner({
    super.key,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.heavy = false,
  });

  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  /// Fashion home: the heavy greeting weight (header name line), not the
  /// default w700.
  final bool heavy;

  /// Default height for a two-line banner. Taller copy (or a larger text
  /// scale) grows the plate so the last line is not clipped; short copy
  /// stays this size, so the look does not change.
  static const double minHeight = 96;

  static const double _padL = 22;
  static const double _padR = 18;
  static const double _padV = 18;
  static const double _arrow = 44;

  static TextStyle copyStyle({required bool heavy, TextStyle? base}) {
    return (base ?? const TextStyle()).copyWith(
      color: Colors.white,
      fontSize: 22,
      height: 1.08,
      fontWeight: heavy ? FontWeight.w800 : FontWeight.w700,
      letterSpacing: heavy ? -.5 : -.3,
    );
  }

  /// Height needed for [title] / [subtitle] at [maxWidth] (the plate's
  /// outer width, before padding and the arrow).
  static double heightFor({
    required String title,
    required String subtitle,
    required double maxWidth,
    required TextScaler scaler,
    TextStyle? base,
    bool heavy = false,
  }) {
    final textWidth = (maxWidth - _padL - _padR - _arrow).clamp(1.0, double.infinity);
    final tp = TextPainter(
      text: TextSpan(text: '$title\n$subtitle', style: copyStyle(heavy: heavy, base: base)),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
    )..layout(maxWidth: textWidth);
    return math.max(minHeight, tp.height + _padV * 2 + 1);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        constraints: const BoxConstraints(minHeight: minHeight),
        padding: const EdgeInsets.fromLTRB(_padL, _padV, _padR, _padV),
        decoration: BoxDecoration(
          color: Colors.black,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0x29FFFFFF)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                '$title\n$subtitle',
                style: copyStyle(heavy: heavy),
              ),
            ),
            Container(
              width: _arrow,
              height: _arrow,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: const IconlyIcon(Icons.arrow_forward,
                  color: Color(0xFF060C18), size: 22),
            ),
          ],
        ),
      ),
    );
  }
}
