/// The pane every Fashion-home section sits on.
///
/// Lifted value for value from `:is(#home, .stw-prev-stage) .glass-wrap` in
/// nowssb-nm.css:7904.
///
///     padding   12
///     fill      rgba(255,255,255,0.055)
///     border    1px rgba(255,255,255,0.13)
///     radius    18           ← see below
///     blur      blur(18px) saturate(1.25)
///     shadow    0 16px 40px rgba(0,0,0,0.34)
///     box       width: calc(100% - 32px); margin: 18px 16px
///
/// THE CORNERS ARE ROUNDED. This read `0` for a while, from the stylesheet's
/// `border-radius: 0 !important` — but that rule is app/app.css's blanket
/// `* { border-radius: 0 !important }` reset, which the page then puts back
/// per element. The Fashion home's own default is rounded: `savedFashCorner()`
/// returns `rounded` unless somebody chose otherwise (app/js/part059.js:70),
/// and `body.fashcorner-rounded` is 18px. Square was the corner setting the
/// reader has to go and pick.
///
/// The blur is a real BackdropFilter. CSS blur(18px) is a Gaussian standard
/// deviation of about 9, not 18 — the CSS number is the diameter and
/// ImageFilter takes the sigma, so halving it is what makes the two match
/// rather than a guess.
library;

import '../theme/fashion_trending.dart';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'glass_list_card.dart';

import 'hero_glass.dart';

import 'nwsb_icon.dart';
import '../admin/template/editable.dart';

/// `body.fashcorner-rounded` — 18px, the Fashion home's default corner.
const double kGlassRadius = 18;

class GlassWrap extends StatelessWidget {
  const GlassWrap({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(12),
    this.margin = const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
    this.radius = kGlassRadius,
  });

  final Widget child;
  final EdgeInsets padding;
  final EdgeInsets margin;
  final double radius;

  /// Same glass as the hero header (HeroGlassRecipe): sigma 10, 8% white
  /// fill, 10% white hairline, so every glass card matches the hero.
  static const double blurSigma = HeroGlassRecipe.blurSigma;

  static const fill = HeroGlassRecipe.fill;
  static const line = HeroGlassRecipe.line;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    if (FashionTrendingScope.of(context)) {
      return TrendFrame(padding: padding, margin: margin, child: child);
    }
    if (SettingsNeutralScope.of(context)) {
      return Padding(
        padding: margin,
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: kNeutralCard,
            borderRadius: r,
            border: Border.all(color: kNeutralLine),
          ),
          child: child,
        ),
      );
    }
    if (SettingsLightScope.of(context)) {
      return Padding(
        padding: margin,
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: kLightCard,
            borderRadius: r,
            border: Border.all(color: kLightLine),
          ),
          child: child,
        ),
      );
    }
    return Padding(
      padding: margin,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: r,
          boxShadow: const [
            BoxShadow(
              color: Color(0x57000000), // rgba(0,0,0,0.34)
              offset: Offset(0, 16),
              blurRadius: 40,
            ),
          ],
        ),
        // The clip is what stops the backdrop filter bleeding past the pane,
        // and it has to be the SAME shape as the border or the blur squares
        // off the corners the border rounds.
        child: ClipRRect(
          borderRadius: r,
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
            child: Container(
              padding: padding,
              decoration: BoxDecoration(
                color: fill,
                borderRadius: r,
                border: Border.all(color: line),
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}


/// The head that introduces a section — `.qa-tv-head` and its siblings.
///
/// `display:flex; align-items:center; gap:14px; padding:0 2px 14px`, a round
/// white mark, then a light eyebrow over a heavy title. Every wrapped block
/// on this home opens with one.
class SectionHead extends StatelessWidget {
  const SectionHead({
    super.key,
    required this.eyebrow,
    required this.title,
    this.mark,
    this.markViewBox = 24,
    this.art,
  });

  final String eyebrow;
  final String title;

  /// The section's own SVG path — one of [NwsbMarks].
  final String? mark;

  /// The box that path was drawn in.
  final double markViewBox;

  /// Where the head's mark is a picture rather than a path, this is it.
  final Widget? art;

  @override
  Widget build(BuildContext context) {
    if (FashionTrendingScope.of(context)) {
      // Trending style: the section opens with the Today's Trending hero.
      return Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: TrendHero(
          title: title,
          eyebrow: eyebrow,
          aspectRatio: 16 / 7.4,
          art: art ??
              Center(
                child: NwsbIcon(mark ?? NwsbMarks.arrow,
                    size: 15, viewBox: markViewBox, color: Colors.white),
              ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 0, 2, 14),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            clipBehavior: Clip.antiAlias,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: art ??
                Center(
                  child: NwsbIcon(mark ?? NwsbMarks.arrow,
                      size: 22,
                      viewBox: markViewBox,
                      color: const Color(0xFF1A1A2E)),
                ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                EditableLabel('glass_wrap.SectionHead',
                  eyebrow,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w400,
                    color: Color(0xA6FFFFFF),
                    height: 1.35,
                  ),
                ),
                EditableLabel('glass_wrap.SectionHead',
                  title,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    height: 1.25,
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
