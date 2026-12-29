/// Normal #2 — Ultra Simple. Shared pieces.
///
/// Matched to slide 4 of Ribon's Instagram reference (NFT marketplace
/// concept, @webdesignssphere): a near-white page, a bold dark title with a
/// bell and a menu at the top, a flat light-grey search pill, a row of pill
/// filters (the chosen one near-black with white text), rounded image cards
/// with translucent dark stat pills and a white + dark button pair laid on
/// the picture, and a white bottom bar with line icons. Detail pages flip to
/// a deep navy sheet with rounded top corners, a big rounded picture, three
/// dark info tiles and a white pill + dark pill button pair. The welcome
/// page is white with a centred two-line heading and a dark rounded panel at
/// the bottom holding a dark pill button with a white round icon.
library;

import 'package:nowssb/widgets/nowssb_icon.dart';
import 'package:nowssb/widgets/nwsb_icon.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../data/settings.dart';
import '../../theme/grove.dart';
import '../../widgets/top_picks_3d_pages.dart' show TopPicks3dPalette;
import '../../shell/nav_shell.dart' show NavClearance;
import '../../data/word_posters.dart';
import '../../widgets/word_poster_art.dart';

/// True while Normal #2 (Ultra Simple) is the chosen look.
bool get ultraSimpleOn => Settings.instance.ultraSimple;

abstract final class U {
  static const bg = Color(0xFFFBFBFC);
  static const ink = Color(0xFF17171C);
  static const ink2 = Color(0xFF3A3A42);
  static const muted = Color(0xFF8E8E96);
  static const field = Color(0xFFF3F3F5);
  static const chip = Color(0xFFF2F2F4);
  static const chipInk = Color(0xFF1C1C22);
  static const line = Color(0xFFECECEF);
  static const badge = Color(0xFFE8336D);

  /// Detail sheet.
  static const dark = Color(0xFF171722);
  static const darkTop = Color(0xFF1E1E2B);
  static const darkTile = Color(0xFF20202C);
  static const darkTileLine = Color(0xFF2C2C3A);
  static const darkPill = Color(0xFF2A2A36);
  static const darkMuted = Color(0xFF9A9AA8);

  static const cardRadius = 26.0;
}

TextStyle uText(
  double size,
  FontWeight weight, {
  Color color = U.ink,
  double? height,
  double? spacing,
}) =>
    GoogleFonts.dmSans(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      letterSpacing: spacing,
    );

/// A picture from an asset, a URL or a live-drawn word poster.
class UImage extends StatelessWidget {
  const UImage(this.src, {super.key, this.fit = BoxFit.cover, this.word});
  final String src;
  final BoxFit fit;
  final String? word;

  @override
  Widget build(BuildContext context) {
    if (src.isEmpty) {
      if (word != null && word!.isNotEmpty) return WordPosterArt(word: word!);
      return const ColoredBox(color: Color(0xFFE9E9EE));
    }
    if (isLivePoster(src)) return WordPosterArt(word: livePosterWord(src));
    Widget err(BuildContext _, Object __, StackTrace? ___) =>
        word != null ? WordPosterArt(word: word!) : const ColoredBox(color: Color(0xFFE9E9EE));
    if (src.startsWith('http')) {
      return Image.network(src, fit: fit, alignment: Alignment.topCenter, errorBuilder: err);
    }
    return Image.asset(src, fit: fit, alignment: Alignment.topCenter, errorBuilder: err);
  }
}

/// Round icon button used for back / bell / heart.
class URoundIcon extends StatelessWidget {
  const URoundIcon({
    super.key,
    required this.icon,
    required this.onTap,
    this.dark = false,
    this.badge,
    this.tooltip,
    this.size = 40,
  });

  final IconData icon;
  final VoidCallback onTap;
  final bool dark;
  final int? badge;
  final String? tooltip;
  final double size;

  @override
  Widget build(BuildContext context) {
    final b = badge ?? 0;
    Widget w = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            if (dark)
              Container(
                decoration: const BoxDecoration(
                  color: Color(0xFF26263A),
                  shape: BoxShape.circle,
                ),
              ),
            IconlyIcon(icon, size: 24, color: dark ? Colors.white : U.ink),
            if (b > 0)
              Positioned(
                right: 2,
                top: 2,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                  decoration: BoxDecoration(
                    color: U.badge,
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(color: dark ? U.darkTop : U.bg, width: 1.5),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    b > 9 ? '9+' : '$b',
                    style: uText(9, FontWeight.w700, color: Colors.white),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
    if (tooltip != null) w = Tooltip(message: tooltip!, child: w);
    return w;
  }
}

/// Top row of a light page: bold title on the left, actions on the right.
class UTopBar extends StatelessWidget {
  const UTopBar({
    super.key,
    this.title = '',
    this.titleWidget,
    this.onBack,
    this.actions = const [],
    this.center = false,
  });

  final String title;
  final Widget? titleWidget;
  final VoidCallback? onBack;
  final List<Widget> actions;
  final bool center;

  @override
  Widget build(BuildContext context) {
    final t = titleWidget ??
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: uText(21, FontWeight.w700, spacing: -0.3),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 14, 6),
      child: Row(
        children: [
          if (onBack != null) ...[
            URoundIcon(
              icon: Icons.arrow_back_rounded,
              tooltip: 'Back',
              onTap: onBack!,
            ),
            const SizedBox(width: 4),
          ],
          Expanded(
            child: center
                ? Center(child: t)
                : Align(alignment: Alignment.centerLeft, child: t),
          ),
          ...actions,
        ],
      ),
    );
  }
}

/// Flat light-grey search pill.
class USearch extends StatelessWidget {
  const USearch({
    super.key,
    this.controller,
    this.hint = 'Search',
    this.onChanged,
    this.onTap,
    this.readOnly = false,
  });

  final TextEditingController? controller;
  final String hint;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onTap;
  final bool readOnly;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
      child: Container(
        height: 50,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.78),
          borderRadius: BorderRadius.circular(25),
          border: Border.all(color: Colors.white),
        ),
        child: Row(
          children: [
            const IconlyIcon(Icons.search_rounded, size: 21, color: U.muted),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: controller,
                readOnly: readOnly,
                onTap: onTap,
                onChanged: onChanged,
                textInputAction: TextInputAction.search,
                style: uText(14.5, FontWeight.w500),
                cursorColor: U.ink,
                decoration: InputDecoration(
                  isDense: true,
                  border: InputBorder.none,
                  hintText: hint,
                  hintStyle: uText(14.5, FontWeight.w500, color: U.muted),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One pill filter.
class UChip extends StatelessWidget {
  const UChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: groveOn
          // Sculpt: white only. Active = white with a dark border and bold ink.
          ? AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: const EdgeInsets.symmetric(horizontal: 18),
              alignment: Alignment.center,
              decoration: sculptWhiteDecoration(radius: 22, active: selected),
              child: Text(
                label,
                maxLines: 1,
                style: uText(13.5, selected ? FontWeight.w800 : FontWeight.w600, color: kSculptInk),
              ),
            )
          : AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? U.chipInk : Colors.white.withValues(alpha: 0.78),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: selected ? U.chipInk : Colors.white),
        ),
        child: Text(
          label,
          style: uText(13.5, FontWeight.w600,
              color: selected ? Colors.white : U.ink2),
        ),
      ),
    );
  }
}

/// Sideways row of pill filters.
class UChipRow extends StatelessWidget {
  const UChipRow({
    super.key,
    required this.labels,
    required this.selected,
    required this.onPick,
  });
  final List<String> labels;
  final String selected;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: labels.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) => UChip(
          label: labels[i],
          selected: labels[i] == selected,
          onTap: () => onPick(labels[i]),
        ),
      ),
    );
  }
}

/// Section heading with an optional grey "See all" on the right.
class USectionHead extends StatelessWidget {
  const USectionHead(this.title, {super.key, this.onSeeAll, this.seeAll = 'See all', this.extra, this.onExtra});
  final String title;
  final VoidCallback? onSeeAll;
  final String seeAll;

  /// A second action, shown before [seeAll]. Used for Calendar next to See all.
  final String? extra;
  final VoidCallback? onExtra;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 12),
      child: Row(
        children: [
          Expanded(
            child: Text(title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: uText(18, FontWeight.w700, spacing: -0.2)),
          ),
          if (onExtra != null && extra != null)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onExtra,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                child: Text(extra!, style: uText(14, FontWeight.w700, color: U.ink)),
              ),
            ),
          if (onSeeAll != null)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onSeeAll,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                child: Text(seeAll, style: uText(14, FontWeight.w500, color: U.muted)),
              ),
            ),
        ],
      ),
    );
  }
}

/// Translucent dark stat pill laid on a picture.
class UStatPill extends StatelessWidget {
  const UStatPill({super.key, required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0x73000000),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconlyIcon(icon, size: 12, color: Colors.white),
          const SizedBox(width: 4),
          Flexible(
            child: Text(text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: uText(11, FontWeight.w600, color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

/// Pill button laid on a picture or used as a page action.
class UPillButton extends StatelessWidget {
  const UPillButton({
    super.key,
    required this.label,
    required this.onTap,
    this.light = true,
    this.icon,
    this.height = 40,
    this.solid = false,
    this.expand = false,
  });

  final String label;
  final VoidCallback? onTap;

  /// White pill with dark text (primary) or dark translucent pill with white
  /// text (secondary).
  final bool light;
  final IconData? icon;
  final double height;
  final bool expand;

  /// Solid black (on white cards) instead of the see-through dark pill used
  /// over photographs.
  final bool solid;

  @override
  Widget build(BuildContext context) {
    final fg = light ? U.ink : Colors.white;
    final child = Container(
      height: height,
      padding: EdgeInsets.symmetric(horizontal: height * 0.42),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: light
            ? Colors.white
            : solid
                ? U.chipInk
                : const Color(0xB32B2B33),
        borderRadius: BorderRadius.circular(height / 2),
      ),
      child: Row(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(label,
                  maxLines: 1,
                  style: uText(height >= 50 ? 15.5 : 13, FontWeight.w700, color: fg)),
            ),
          ),
          if (icon != null) ...[
            const SizedBox(width: 5),
            IconlyIcon(icon, size: height >= 50 ? 18 : 15, color: fg),
          ],
        ],
      ),
    );
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Opacity(opacity: onTap == null ? 0.55 : 1, child: child),
    );
  }
}

/// Dark pill button used on the dark detail sheet (secondary).
class UDarkPillButton extends StatelessWidget {
  const UDarkPillButton({super.key, required this.label, required this.onTap, this.height = 54});
  final String label;
  final VoidCallback? onTap;
  final double height;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: height,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: U.darkPill,
          borderRadius: BorderRadius.circular(height / 2),
        ),
        child: Text(label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: uText(15, FontWeight.w600, color: Colors.white)),
      ),
    );
  }
}

/// White pill button used on the dark detail sheet (primary).
class UWhitePillButton extends StatelessWidget {
  const UWhitePillButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon = Icons.arrow_outward_rounded,
    this.height = 54,
  });
  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final double height;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Opacity(
        opacity: onTap == null ? 0.55 : 1,
        child: Container(
          height: height,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(height / 2),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: uText(15, FontWeight.w700)),
              ),
              if (icon != null) ...[
                const SizedBox(width: 6),
                IconlyIcon(icon, size: 18, color: U.ink),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A featured image card: picture, stat pills at the top, a white and a dark
/// pill button along the bottom, and the name under it.
class UFeatureCard extends StatelessWidget {
  const UFeatureCard({
    super.key,
    required this.image,
    required this.onTap,
    this.word,
    this.mark,
    this.stats = const [],
    this.primaryLabel,
    this.onPrimary,
    this.secondaryLabel,
    this.onSecondary,
    this.heart,
    this.onHeart,
    this.radius = U.cardRadius,
    this.title,
    this.subtitle,
  });

  final String image;
  final String? word;

  /// Drawn SVG that replaces the store photograph. Words and meanings
  /// pass different marks.
  final String? mark;

  /// Optional big white title (and one line under it) set on the picture —
  /// the Ultra Simple artwork carries no word of its own.
  final String? title;
  final String? subtitle;
  final VoidCallback onTap;
  final List<(IconData, String)> stats;
  final String? primaryLabel;
  final VoidCallback? onPrimary;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;
  final bool? heart;
  final VoidCallback? onHeart;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (mark != null)
              Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    MarkOrb.orbs[(word ?? title ?? image).hashCode.abs() % MarkOrb.orbs.length],
                    fit: BoxFit.cover,
                  ),
                  Center(child: NwsbIcon(mark!, size: 64, color: Colors.white)),
                ],
              )
            else
              UImage(image, word: word),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: title != null ? 170 : 90,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: title != null ? 0.55 : 0.35)
                    ],
                  ),
                ),
              ),
            ),
            if (title != null)
              Positioned(
                left: 14,
                right: 14,
                bottom: primaryLabel != null || secondaryLabel != null ? 62 : 14,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(title!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: uText(21, FontWeight.w800,
                            color: Colors.white, spacing: -0.3, height: 1.1)),
                    if (subtitle != null && subtitle!.isNotEmpty)
                      Text(subtitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: uText(12, FontWeight.w500,
                              color: Colors.white.withValues(alpha: 0.86))),
                  ],
                ),
              ),
            if (stats.isNotEmpty || heart != null)
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: 64,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.38),
                        Colors.transparent
                      ],
                    ),
                  ),
                ),
              ),
            if (stats.isNotEmpty)
              Positioned(
                left: 10,
                right: 10,
                top: 10,
                child: Row(
                  children: [
                    for (var i = 0; i < stats.length; i++) ...[
                      if (i > 0) const SizedBox(width: 6),
                      Flexible(child: UStatPill(icon: stats[i].$1, text: stats[i].$2)),
                    ],
                  ],
                ),
              ),
            if (heart != null)
              Positioned(
                left: 12,
                top: 12,
                child: GestureDetector(
                  onTap: onHeart,
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: const BoxDecoration(
                      color: Color(0x40FFFFFF),
                      shape: BoxShape.circle,
                    ),
                    child: IconlyIcon(
                      heart! ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                      size: 19,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            if (primaryLabel != null || secondaryLabel != null)
              Positioned(
                left: 10,
                right: 10,
                bottom: 10,
                child: Row(
                  children: [
                    if (primaryLabel != null)
                      Expanded(
                        flex: 11,
                        child: UPillButton(
                          label: primaryLabel!,
                          icon: Icons.arrow_outward_rounded,
                          onTap: onPrimary ?? onTap,
                        ),
                      ),
                    if (primaryLabel != null && secondaryLabel != null)
                      const SizedBox(width: 6),
                    if (secondaryLabel != null)
                      Expanded(
                        flex: 10,
                        child: UPillButton(
                          label: secondaryLabel!,
                          light: false,
                          onTap: onSecondary ?? onTap,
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
}

/// Plain list row on the light page: small rounded picture, title, subtitle,
/// trailing text or widget.
class URow extends StatelessWidget {
  const URow({
    super.key,
    required this.title,
    this.subtitle,
    this.image,
    this.word,
    this.mark,
    this.icon,
    this.trailing,
    this.onTap,
    this.dark = false,
    this.titleWidget,
    this.supplement,
    this.fullText = false,
  });

  final String title;
  final String? subtitle;
  final String? image;
  final String? word;
  final String? mark;
  final IconData? icon;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool dark;

  /// Optional content used by rows that need to show their full description.
  final Widget? titleWidget;
  final Widget? supplement;
  final bool fullText;

  @override
  Widget build(BuildContext context) {
    final sculpt = !dark && groveOn;
    final ink =
        dark ? Colors.white : (sculpt ? TopPicks3dPalette.creamSoft : U.ink);
    final muted = dark
        ? U.darkMuted
        : (sculpt
            ? Colors.white.withValues(alpha: fullText ? 1 : 0.78)
            : (fullText ? const Color(0xFF55555E) : U.muted));
    if (sculpt) {
      return SculptRowCard(
        plant: sculptPlantFor(title),
        onTap: onTap,
        child: Row(
          children: [
            if (image != null)
              sculpt
                  ? GroveOrbReplacement(seedSlot: title, size: 46)
                  : MarkOrb(mark: mark ?? NwsbMarks.word, seed: title, size: 46)
            else if (icon != null && (trailing == null || fullText))
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(13),
                ),
                child:
                    IconlyIcon(icon, size: 20, color: TopPicks3dPalette.cream),
              ),
            if (image != null ||
                (icon != null && (trailing == null || fullText)))
              const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  titleWidget ??
                      Text(title,
                          maxLines: fullText ? null : 2,
                          overflow: fullText ? null : TextOverflow.ellipsis,
                          style: uText(16, FontWeight.w600,
                              color: ink, spacing: -0.2)),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(subtitle!,
                        maxLines: fullText ? null : 3,
                        overflow: fullText ? null : TextOverflow.ellipsis,
                        style: uText(12.5, FontWeight.w500,
                            color: muted, height: 1.3)),
                  ],
                  if (supplement != null) supplement!,
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 10),
              IconTheme(
                data: const IconThemeData(color: TopPicks3dPalette.cream),
                child: DefaultTextStyle.merge(
                  style: const TextStyle(color: TopPicks3dPalette.creamSoft),
                  child: trailing!,
                ),
              ),
            ] else if (onTap != null) ...[
              const SizedBox(width: 10),
              SculptActionTile(
                size: 40,
                child: Icon(Icons.chevron_right_rounded,
                    color: TopPicks3dPalette.ink, size: 22),
              ),
            ],
          ],
        ),
      );
    }
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            if (image != null)
              groveOn
                  ? GroveOrbReplacement(seedSlot: title, size: 54)
                  : MarkOrb(mark: mark ?? NwsbMarks.word, seed: title, size: 54)
            else if (icon != null)
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: dark ? U.darkTile : U.chip,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: IconlyIcon(icon, size: 21, color: ink),
              ),
            if (image != null || icon != null) const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  titleWidget ??
                      Text(title,
                          maxLines: fullText ? null : 1,
                          overflow: fullText ? null : TextOverflow.ellipsis,
                          style: uText(15.5, FontWeight.w600, color: ink)),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(subtitle!,
                        maxLines: fullText ? null : 2,
                        overflow: fullText ? null : TextOverflow.ellipsis,
                        style: uText(12.5, FontWeight.w500,
                            color: muted, height: 1.3)),
                  ],
                  if (supplement != null) supplement!,
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 10),
              trailing!
            ] else if (onTap != null)
              IconlyIcon(Icons.chevron_right_rounded, color: muted),
          ],
        ),
      ),
    );
  }
}

/// English only. Devanagari letters are removed from anything shown on a card.
String nwsbPlain(String s) {
  final out = s.replaceAll(RegExp(r'[\u0900-\u097F]+'), ' ');
  return out
      .replaceAll(RegExp(r'[ \t]{2,}'), ' ')
      .replaceAll(RegExp(r' *\n *'), '\n')
      .replaceAll(RegExp(r'\n{2,}'), '\n')
      .trim();
}

/// Light page scaffold with the ultra-simple canvas.
class UPage extends StatelessWidget {
  const UPage({super.key, required this.child, this.bottom, this.dark = false});
  final Widget child;
  final Widget? bottom;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: dark ? U.dark : U.bg,
      body: SafeArea(bottom: false, child: child),
      bottomNavigationBar: bottom,
    );
  }
}

/// Space under a tab page so content clears the bottom bar.
class UNavGap extends StatelessWidget {
  const UNavGap({super.key, this.extra = 0});
  final double extra;
  @override
  Widget build(BuildContext context) {
    // Clear the bottom nav AND the floating mini-player row above it, so the
    // last sections can scroll fully clear of the mini player.
    final base = 96 + MediaQuery.paddingOf(context).bottom;
    final clearance = NavClearance.of(context);
    final needed = clearance > 0 ? clearance + 24 : base;
    return SizedBox(height: (needed > base ? needed : base) + extra);
  }
}
