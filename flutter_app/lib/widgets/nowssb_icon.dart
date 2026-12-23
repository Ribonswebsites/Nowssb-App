/// NowssB's icon set — Iconly-style outline marks.
///
/// Every icon is a monoline outline on a 24x24 box (stroke 1.75, round caps
/// and joins, `fill="none"`, `stroke="currentColor"`), drawn to match the
/// Iconly Pro outline set Ribon picked. The source files live in
/// `assets/ui_svgs/`; [kNowssbIconSvgs] carries the same bytes so the marks
/// paint on the first frame without a bundle round trip.
///
/// * [NowssbIcon] draws one mark by name.
/// * [IconlyIcon] is a drop-in for Flutter's [Icon]: it keeps the Material
///   [IconData] API (so `find.byIcon` and every `Icon(Icons.x)` call keep
///   working) but paints the matching Iconly-style outline instead of the
///   Material glyph. An icon with no outline in the set falls back to the
///   Material glyph so nothing ever goes blank.
///
/// Earn's own marks (`assets/earn_svgs/`, `EarnTierSvg`) are NOT part of this
/// set and are never swapped.
library;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

part 'nowssb_icon_svgs.g.dart';

/// Asset folder for the outline set.
const String kNowssbIconDir = 'assets/ui_svgs';

/// Names of every outline in the set.
Iterable<String> get nowssbIconNames => kNowssbIconSvgs.keys;

/// The outline name used for a Material icon, or null when the set has none.
String? nowssbIconNameFor(IconData? icon) {
  if (icon == null || icon.fontFamily != 'MaterialIcons') return null;
  return _kMaterialToIconly[icon.codePoint];
}

Widget _paint(String svg, double size, Color color) => SvgPicture.string(
      svg,
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    );

/// One Iconly-style outline mark, by name (see `assets/ui_svgs/`).
class NowssbIcon extends StatelessWidget {
  const NowssbIcon(
    this.name, {
    super.key,
    this.size,
    this.color,
    this.semanticLabel,
  });

  final String name;
  final double? size;
  final Color? color;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final s = size ?? theme.size ?? 24;
    var c = color ?? theme.color ?? const Color(0xFF111111);
    final o = theme.opacity ?? 1.0;
    if (o != 1.0) c = c.withValues(alpha: c.a * o);
    final svg = kNowssbIconSvgs[name];
    final child = svg == null
        ? SizedBox(width: s, height: s)
        : _paint(svg, s, c);
    return Semantics(
      label: semanticLabel,
      child: ExcludeSemantics(child: SizedBox(width: s, height: s, child: child)),
    );
  }
}

/// Drop-in replacement for [Icon] that paints the Iconly-style outline.
class IconlyIcon extends Icon {
  const IconlyIcon(
    super.icon, {
    super.key,
    super.size,
    super.fill,
    super.weight,
    super.grade,
    super.opticalSize,
    super.color,
    super.shadows,
    super.semanticLabel,
    super.textDirection,
    super.applyTextScaling,
    super.blendMode,
    super.fontWeight,
  });

  @override
  Widget build(BuildContext context) {
    final name = nowssbIconNameFor(icon);
    final svg = name == null ? null : kNowssbIconSvgs[name];
    if (svg == null) return super.build(context);
    final dir = textDirection ?? Directionality.maybeOf(context) ?? TextDirection.ltr;
    final theme = IconTheme.of(context);
    final scale = applyTextScaling ?? theme.applyTextScaling ?? false;
    final tentative = size ?? theme.size ?? kDefaultFontSize;
    final s = scale ? MediaQuery.textScalerOf(context).scale(tentative) : tentative;
    var c = color ?? theme.color ?? const Color(0xFF111111);
    final o = theme.opacity ?? 1.0;
    if (o != 1.0) c = c.withValues(alpha: c.a * o);
    Widget child = _paint(svg, s, c);
    if (icon!.matchTextDirection && dir == TextDirection.rtl) {
      child = Transform.flip(flipX: true, child: child);
    }
    return Semantics(
      label: semanticLabel,
      child: ExcludeSemantics(
        child: SizedBox(width: s, height: s, child: Center(child: child)),
      ),
    );
  }
}
