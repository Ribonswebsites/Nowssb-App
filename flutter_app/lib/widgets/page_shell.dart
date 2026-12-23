/// The shell every destination other than the homes wears.
///
/// A film behind, a scrim over it so white type stays readable, a title row,
/// and the page's own content on top. Written once because four screens want
/// exactly this and four hand-built copies is four things to keep in step —
/// which is the mistake the website's stylesheet is still paying for.
library;

import 'package:nowssb/widgets/nowssb_icon.dart';
import '../theme/fashion_trending.dart';
import '../data/fashion_bg_dim.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../shell/tablet.dart' show isTablet;
import '../shell/nav_shell.dart';

import '../data/settings.dart';
import '../theme/tokens.dart';
import '../media/nwsb_video.dart';
import '../media/video_pool.dart';
import 'app_backdrop.dart';
import '../screens/store/bag_ui.dart';
import '../admin/template/editable.dart';
import 'glass_list_card.dart';

class PageShell extends StatefulWidget {
  const PageShell({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.film,
    required this.slivers,
    this.subtitle,
    this.onBack,
    this.usePageFilm = false,
    this.onStorePicker,
    this.background,
    this.actions = const [],
    this.fashionDim = false,
    this.quietFilm = false,
    this.light = false,
    this.neutral = false,
  });

  /// Settings pages: plain white background, no video, dark title, and the
  /// light card scope for everything inside (Ribon, Dec 18).
  final bool light;

  /// Settings and its sub-pages: the clean white, neutral grey and black look
  /// with no sage green (Ribon, Dec 18). Implies [light].
  final bool neutral;

  /// Menu and Settings: a darker veil so the film sits quietly behind cards.
  final bool quietFilm;

  /// Lay the saved [FashionBgDim] overlay over the background video.
  final bool fashionDim;

  /// Extra controls at the end of the title row (e.g. Quick access Reset).
  final List<Widget> actions;

  /// Optional page-specific backdrop in place of [AppBackdrop] (same scrim
  /// and header on top) — e.g. Widgets keeps its Fashion photo.
  final Widget? background;

  final String eyebrow;
  final String title;

  /// Optional secondary line under [title] (e.g. Word Atelier under NowssB Store).
  final String? subtitle;

  /// The page's own film. When [usePageFilm] is true the film loops behind
  /// the page (Store / Meaning / Ebooks). Otherwise AppBackdrop stays
  /// (Fashion-home film via Settings).
  final String film;

  /// Store pages set this so the looping NwsbVideo page film is visible
  /// again under a light scrim — never wipe store films for a flat backdrop.
  final bool usePageFilm;

  final List<Widget> slivers;
  final VoidCallback? onBack;

  /// Top button — opens AJIO-style “Please select the store” sheet.
  final VoidCallback? onStorePicker;

  @override
  State<PageShell> createState() => _PageShellState();
}

class _PageShellState extends State<PageShell> {
  @override
  void initState() {
    super.initState();
    Settings.instance.addListener(_onSettings);
  }

  @override
  void dispose() {
    Settings.instance.removeListener(_onSettings);
    super.dispose();
  }

  void _onSettings() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final trending = !(widget.light || widget.neutral) &&
        FashionTrendingScope.of(context);
    final page = Scaffold(
      backgroundColor: (widget.light || widget.neutral) ? Colors.white : NwsbColors.deep,
      body: Stack(
        children: [
          if (widget.light || widget.neutral)
            const Positioned.fill(child: ColoredBox(color: Colors.white))
          else
          Positioned.fill(
            child: widget.usePageFilm && widget.film.isNotEmpty && !trending
                ? NwsbVideo(
                    asset: widget.film,
                    priority: ClipPriority.decoration,
                    autoplay: true,
                    loop: true,
                    obeyMotion: true,
                    slot: 'page_shell.PageShell',
                  )
                : (widget.background ?? const AppBackdrop()),
          ),
          if (widget.quietFilm && !(widget.light || widget.neutral))
            const Positioned.fill(child: QuietFilmVeil()),
          if (widget.fashionDim && !(widget.light || widget.neutral))
            const Positioned.fill(child: FashionBgDimOverlay()),
          // Fashion-home #fpBgVeil language so AppBackdrop / page film reads
          // clearly — never the old solid lid that hid the video.
          if (widget.light || widget.neutral)
            const SizedBox.shrink()
          else if (widget.usePageFilm)
            const Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0x66060C18),
                        Color(0x88060C18),
                        Color(0xAA060C18),
                      ],
                    ),
                  ),
                ),
              ),
            )
          else ...[
            const Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment(0, -0.1),
                      radius: 0.88,
                      colors: [
                        Color(0x00000000),
                        Color(0x24000000),
                        Color(0x57000000),
                        Color(0x94000000),
                      ],
                      stops: [0.30, 0.58, 0.80, 1.0],
                    ),
                  ),
                ),
              ),
            ),
            const Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0x42000000),
                        Color(0x00000000),
                        Color(0x00000000),
                        Color(0x57000000),
                      ],
                      stops: [0, 0.20, 0.76, 1.0],
                    ),
                  ),
                ),
              ),
            ),
          ],
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                // Tablet: fill the width beside the side menu (Ribon, Dec 1);
                // phones are narrower than 860 anyway.
                constraints: BoxConstraints(
                    maxWidth: isTablet(context) ? double.infinity : 860),
                child: CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                        child: Row(
                          children: [
                            if (widget.onBack != null) ...[
                              GestureDetector(
                                onTap: widget.onBack,
                                behavior: HitTestBehavior.opaque,
                                child: Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: widget.neutral ? kNeutralCard : widget.light ? kLightCard : Colors.white,
                                    shape: BoxShape.circle,
                                    border: widget.neutral
                                        ? Border.all(color: kNeutralLine)
                                        : widget.light
                                        ? Border.all(color: kLightLine)
                                        : null,
                                  ),
                                  child: const IconlyIcon(Icons.arrow_back,
                                      size: 19, color: NwsbColors.ink),
                                ),
                              ),
                              const SizedBox(width: 14),
                            ],
                            if (trending)
                              const Spacer()
                            else
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (widget.eyebrow.trim().isNotEmpty) ...[
                                    Text(
                                      widget.eyebrow.toUpperCase(),
                                      style: TextStyle(
                                        fontSize: 10,
                                        letterSpacing: 3,
                                        fontWeight: FontWeight.w700,
                                        color: widget.neutral
                                            ? kNeutralMuted
                                            : widget.light
                                            ? kLightSage
                                            : NwsbColors.gold,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                  ],
                                  // One line, shrunk to fit: "NowssB Store" must
                                  // not break into "Nows / sB Store" at 390.
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: EditableLabel(
                                      'page_shell.PageShell',
                                      widget.title,
                                      maxLines: widget.title.contains('\n')
                                          ? null
                                          : 1,
                                      softWrap: false,
                                      style: TextStyle(
                                        fontSize: 28,
                                        fontWeight: FontWeight.w800,
                                        color: widget.neutral
                                            ? kNeutralInk
                                            : widget.light
                                            ? kLightInk
                                            : Colors.white,
                                        height: 1.1,
                                      ),
                                    ),
                                  ),
                                  if (widget.subtitle != null &&
                                      widget.subtitle!.trim().isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      widget.subtitle!,
                                      maxLines: 1,
                                      softWrap: false,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                        color: widget.neutral
                                            ? kNeutralMuted
                                            : widget.light
                                            ? kLightMuted
                                            : const Color(0xCCFFFFFF),
                                        height: 1.2,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            if (widget.actions.isNotEmpty ||
                                widget.onStorePicker != null)
                              // Trailing controls shrink to fit on narrow phones
                              // (320 wide) instead of overflowing the row.
                              ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxWidth: math.max(
                                    0,
                                    math.min(860.0,
                                            MediaQuery.sizeOf(context).width) -
                                        40 -
                                        (widget.onBack != null ? 56 : 0) -
                                        120,
                                  ),
                                ),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerRight,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (widget.actions.isNotEmpty) ...[
                                        const SizedBox(width: 8),
                                        ...widget.actions,
                                      ],
                                      if (widget.onStorePicker != null) ...[
                                        const SizedBox(width: 8),
                                        const StoreBagBar(),
                                        const SizedBox(width: 8),
                                        GestureDetector(
                                          onTap: widget.onStorePicker,
                                          behavior: HitTestBehavior.opaque,
                                          child: Container(
                                            height: 42,
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 12),
                                            decoration: BoxDecoration(
                                              borderRadius:
                                                  BorderRadius.circular(21),
                                              color: const Color(0x33FFFFFF),
                                              border: Border.all(
                                                  color:
                                                      const Color(0x44FFFFFF)),
                                            ),
                                            child: const Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                IconlyIcon(Icons.storefront_outlined,
                                                    size: 18,
                                                    color: Colors.white),
                                                SizedBox(width: 6),
                                                EditableLabel(
                                                  'page_shell.PageShell',
                                                  'Stores',
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w700,
                                                    color: Colors.white,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    // Trending style: the page title IS a Today's
                    // Trending card — hero over the page's own line.
                    if (trending)
                      SliverToBoxAdapter(
                        child: TrendFrame(
                          margin: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              TrendHero(
                                key: const ValueKey('page-trend-hero'),
                                title: widget.title.replaceAll('\n', ' '),
                                eyebrow: widget.eyebrow,
                              ),
                              if (widget.subtitle != null &&
                                  widget.subtitle!.trim().isNotEmpty) ...[
                                const SizedBox(height: 12),
                                TrendActionBar(
                                  title: widget.subtitle!,
                                  subtitle: widget.eyebrow,
                                  icon: Icons.auto_awesome_outlined,
                                  hue: TrendHue.forTitle(widget.title,
                                      fallback: TrendHueScope.of(context)),
                                  trailing: const SizedBox.shrink(),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ...widget.slivers,
                    // Clear of the bottom nav.
                    // 108 on pushed pages; nav + pill + safe area inside the shell.
                    SliverToBoxAdapter(child: Builder(builder: (c) => SizedBox(height: NavClearance.of(c) > 108 ? NavClearance.of(c) : 108))),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
    if (widget.neutral) {
      return SettingsLightScope(child: SettingsNeutralScope(child: page));
    }
    return widget.light ? SettingsLightScope(child: page) : page;
  }
}

/// The row of white-disc + two lines that introduces a block on a dark page.
class DarkHead extends StatelessWidget {
  const DarkHead({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.icon,
  });

  final String eyebrow;
  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: const BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
          ),
          child: IconlyIcon(icon, size: 20, color: NwsbColors.ink),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              EditableLabel(
                'page_shell.DarkHead',
                eyebrow,
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0x99FFFFFF),
                ),
              ),
              EditableLabel(
                'page_shell.DarkHead',
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A word, as a row you can press. Used by Practice, Library and the Store,
/// so the same word looks the same wherever it turns up.
class WordRow extends StatelessWidget {
  const WordRow({
    super.key,
    required this.word,
    required this.deva,
    required this.sub,
    this.trailing,
    this.onTap,
  });

  final String word;
  final String deva;
  final String sub;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.black,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0x14FFFFFF)),
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFF14141C),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                deva.isNotEmpty ? deva.characters.first : word.characters.first,
                style: const TextStyle(
                  fontSize: 20,
                  color: NwsbColors.goldLight,
                  height: 1.2,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    word,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  if (sub.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    EditableLabel(
                      'page_shell.WordRow',
                      sub,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0x8CFFFFFF),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            trailing ??
                const IconlyIcon(Icons.arrow_forward,
                    size: 17, color: Color(0xB3FFFFFF)),
          ],
        ),
      ),
    );
  }
}
