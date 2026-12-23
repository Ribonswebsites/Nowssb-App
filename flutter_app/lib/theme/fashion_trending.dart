/// Zen style #2 — "Trending". Every section and page wears the grammar of
/// the home's Today's Trending card (Ribon, Dec 23):
///
///   * a matte, translucent dark outer frame (rgba(22,13,14,.80), radius 24,
///     1px warm hairline) sitting over the page film;
///   * a pure-black split hero: brand/section emblem + two-line editorial
///     title on the left, a crisp 1px white hairline, and a glowing silk
///     wave film on the right whose hue changes a little per section/page;
///   * a separate #0B0B0E action strip: round dark badge, white title, muted
///     line, and a minimal arrow.
///
/// Style #1 ("Classic") is untouched: everything here is only drawn when
/// [FashionTrendingScope.of] says the Trending style is on.
library;

import 'package:nowssb/widgets/nowssb_icon.dart';
import 'package:flutter/material.dart';

import '../data/settings.dart';
import '../media/nwsb_video.dart';
import '../widgets/glass_list_card.dart'
    show SettingsLightScope, SettingsNeutralScope;

/// True while the NowssB (Zen) home is on and its style is "Trending".
///
/// Set once above the navigator (main.dart) from [Settings]; a widget built
/// without it (a test, a preview) reads [Settings] directly.
class FashionTrendingScope extends InheritedWidget {
  const FashionTrendingScope({super.key, required this.on, required super.child});

  final bool on;

  /// Whether the Trending look applies here. Light/neutral (Settings) pages
  /// keep their own white look, always.
  static bool of(BuildContext context) {
    if (SettingsNeutralScope.of(context) || SettingsLightScope.of(context)) {
      return false;
    }
    final scope =
        context.dependOnInheritedWidgetOfExactType<FashionTrendingScope>();
    return scope?.on ?? Settings.instance.zenTrendingActive;
  }

  @override
  bool updateShouldNotify(FashionTrendingScope old) => old.on != on;
}

/// Keeps [FashionTrendingScope] in step with [Settings] without rebuilding
/// the app for every unrelated setting change.
class FashionTrendingHost extends StatelessWidget {
  const FashionTrendingHost({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Settings.instance,
        builder: (context, child) => FashionTrendingScope(
          on: Settings.instance.zenTrendingActive,
          child: child!,
        ),
        child: child,
      );
}

/// The per-section / per-page accent of the silk wave.
enum TrendHue {
  violet(Color(0xFF7B4DFF), 'Trending'),
  ember(Color(0xFFFF4A2E), 'Home'),
  cobalt(Color(0xFF2F8BFF), 'Practice'),
  amber(Color(0xFFFFB02E), 'Library'),
  emerald(Color(0xFF18C29C), 'Store'),
  platinum(Color(0xFFD9DCE3), 'Profile'),
  rose(Color(0xFFFF4F8B), 'Plans');

  const TrendHue(this.color, this.label);
  final Color color;
  final String label;

  /// The hue a section title asks for — the same words always get the same
  /// colour, so a section looks like itself on every page.
  static TrendHue forTitle(String title, {TrendHue fallback = TrendHue.violet}) {
    final t = title.toLowerCase();
    if (t.contains('trend')) return TrendHue.violet;
    if (t.contains('store') || t.contains('shop') || t.contains('cart') ||
        t.contains('atelier') || t.contains('meaning')) {
      return TrendHue.emerald;
    }
    if (t.contains('practice') || t.contains('coach') || t.contains('speak') ||
        t.contains('search')) {
      return TrendHue.cobalt;
    }
    if (t.contains('library') || t.contains('book') || t.contains('sound') ||
        t.contains('shabda') || t.contains('quote')) {
      return TrendHue.amber;
    }
    if (t.contains('earn') || t.contains('coin') || t.contains('profile') ||
        t.contains('progress')) {
      return TrendHue.platinum;
    }
    if (t.contains('plan') || t.contains('edition') || t.contains('subscri') ||
        t.contains('offer')) {
      return TrendHue.rose;
    }
    if (t.contains('streak') || t.contains('routine') || t.contains('today')) {
      return TrendHue.ember;
    }
    return fallback;
  }
}

/// The page's own hue, for sections that don't name one.
class TrendHueScope extends InheritedWidget {
  const TrendHueScope({super.key, required this.hue, required super.child});
  final TrendHue hue;
  static TrendHue of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TrendHueScope>()?.hue ??
      TrendHue.violet;
  @override
  bool updateShouldNotify(TrendHueScope old) => old.hue != hue;
}

/// Colours of the grammar, in one place.
abstract final class TrendInk {
  static const frame = Color(0xCC160D0E); // rgba(22,13,14,.80)
  static const frameLine = Color(0x17FFFFFF); // rgba(255,255,255,.09)
  static const hero = Color(0xFF000000);
  static const bar = Color(0xFF0B0B0E);
  static const barLine = Color(0x14FFFFFF);
  static const badge = Color(0xFF17171C);
  static const muted = Color(0x7AFFFFFF); // rgba(255,255,255,.48)
  static const sub = Color(0x99FFFFFF);
  static const hairline = Color(0xE6FFFFFF);
}

/// The matte outer shell.
class TrendFrame extends StatelessWidget {
  const TrendFrame({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.margin = const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
    this.radius = 24,
  });

  final Widget child;
  final EdgeInsets padding;
  final EdgeInsets margin;
  final double radius;

  @override
  Widget build(BuildContext context) => Padding(
        padding: margin,
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: TrendInk.frame,
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: TrendInk.frameLine),
            boxShadow: const [
              BoxShadow(
                color: Color(0x59000000),
                offset: Offset(0, 14),
                blurRadius: 34,
              ),
            ],
          ),
          child: child,
        ),
      );
}

/// Splits "Today's Trending" into "Today's" / "Trending" — the bright word
/// first, the soft word under it — at the space nearest the middle.
(String, String) trendSplitTitle(String title) {
  final t = title.replaceAll('\n', ' ').trim();
  final spaces = <int>[
    for (var i = 0; i < t.length; i++)
      if (t[i] == ' ') i
  ];
  if (spaces.isEmpty) return (t, '');
  final mid = t.length / 2;
  var best = spaces.first;
  for (final s in spaces) {
    if ((s - mid).abs() <= (best - mid).abs()) best = s;
  }
  return (t.substring(0, best), t.substring(best + 1));
}

/// The silk-wave film on the right of the hero: the Today's Trending wave
/// film itself, re-coloured per section/page (BlendMode.color keeps the
/// film's light and shade and swaps only its hue). Platinum is the same
/// film in silver.
class TrendWaveArt extends StatelessWidget {
  const TrendWaveArt({super.key, required this.hue});
  final TrendHue hue;

  static const wave =
      'assets/video/7e4d709136dc254a_grok_video_2026-07-18-15-53-02_ubjx5b.mp4';
  static const wavePoster =
      'assets/video/7e4d709136dc254a_grok_video_2026-07-18-15-53-02_ubjx5b-poster.webp';

  @override
  Widget build(BuildContext context) {
    final film = ColorFiltered(
      colorFilter: hue == TrendHue.platinum
          ? const ColorFilter.matrix(<double>[
              0.30, 0.59, 0.11, 0, 6, //
              0.30, 0.59, 0.11, 0, 8, //
              0.30, 0.59, 0.11, 0, 12, //
              0, 0, 0, 1, 0,
            ])
          : ColorFilter.mode(hue.color, BlendMode.color),
      child: const NwsbVideo(
        asset: wave,
        poster: wavePoster,
        fit: BoxFit.cover,
        // The film's own wave lives in its right half; the left half (its
        // baked-in title) is never shown.
        alignment: Alignment.centerRight,
        autoplay: true,
        loop: true,
        obeyMotion: true,
      ),
    );
    return ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: Colors.black),
          // Scale a touch past the box so the film's own divider never
          // peeks in at the left edge.
          Transform.scale(
            scale: 1.12,
            alignment: Alignment.centerRight,
            child: film,
          ),
          // A soft glow so the hue reads even on the film's first frame.
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0.2, 0),
                  radius: 0.9,
                  colors: [
                    hue.color.withValues(alpha: 0.18),
                    hue.color.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The round emblem above the title: the NowssB disc, or a section icon.
class TrendEmblem extends StatelessWidget {
  const TrendEmblem({super.key, this.icon, this.art, this.size = 34});
  final IconData? icon;
  final Widget? art;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: icon == null && art == null ? Colors.white : TrendInk.badge,
          border: Border.all(color: const Color(0x33FFFFFF)),
        ),
        child: art ??
            (icon != null
                ? IconlyIcon(icon, size: size * .5, color: Colors.white)
                : Image.asset('assets/icons/logo-disc.webp',
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const SizedBox())),
      );
}

/// The pure-black split hero.
class TrendHero extends StatelessWidget {
  const TrendHero({
    super.key,
    required this.title,
    this.hue,
    this.eyebrow,
    this.icon,
    this.art,
    this.word,
    this.aspectRatio = 16 / 8.6,
    this.onTap,
  });

  final String title;
  final TrendHue? hue;

  /// A small line above the title — the section's own eyebrow.
  final String? eyebrow;
  final IconData? icon;
  final Widget? art;

  /// Optional lockup over the wave — the NowssB disc and a word, as the
  /// Today's Trending film shows the trending word.
  final String? word;
  final double aspectRatio;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final h = hue ?? TrendHue.forTitle(title, fallback: TrendHueScope.of(context));
    final (a, b) = trendSplitTitle(title);
    final hero = MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.15,
      child: AspectRatio(
      aspectRatio: aspectRatio,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: ColoredBox(
          color: TrendInk.hero,
          child: LayoutBuilder(builder: (context, k) {
            final small = k.maxHeight < 150;
            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: 50,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(16, small ? 12 : 18, 12, small ? 12 : 18),
                    // The whole lockup shrinks as one when the hero is short
                    // (narrow phones, large text) — never clipped, never
                    // overflowing.
                    child: LayoutBuilder(builder: (context, kk) => FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: SizedBox(
                    width: kk.maxWidth,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TrendEmblem(icon: icon, art: art, size: small ? 28 : 34),
                        SizedBox(height: small ? 8 : 12),
                        if (eyebrow != null && eyebrow!.trim().isNotEmpty) ...[
                          Text(
                            eyebrow!.toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: h == TrendHue.platinum
                                  ? const Color(0xB3FFFFFF)
                                  : Color.lerp(h.color, Colors.white, .45),
                              fontSize: 9.5,
                              letterSpacing: 1.6,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                        ],
                        _Line(a, color: Colors.white, weight: FontWeight.w600, size: small ? 22 : 28),
                        if (b.isNotEmpty)
                          _Line(b, color: TrendInk.muted, weight: FontWeight.w500, size: small ? 22 : 28),
                      ],
                    ),
                  ))),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.symmetric(vertical: k.maxHeight * .1),
                  child: const SizedBox(width: 1, child: ColoredBox(color: TrendInk.hairline)),
                ),
                Expanded(
                  flex: 50,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      TrendWaveArt(hue: h),
                      if (word != null && word!.trim().isNotEmpty)
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(mainAxisSize: MainAxisSize.min, children: [
                                const TrendEmblem(size: 24),
                                const SizedBox(width: 8),
                                Text(
                                  word!.toUpperCase(),
                                  maxLines: 1,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    shadows: [Shadow(color: Color(0x99000000), blurRadius: 10)],
                                  ),
                                ),
                              ]),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            );
          }),
        ),
      ),
    ));
    if (onTap == null) return hero;
    return GestureDetector(onTap: onTap, behavior: HitTestBehavior.opaque, child: hero);
  }
}

class _Line extends StatelessWidget {
  const _Line(this.text, {required this.color, required this.weight, required this.size});
  final String text;
  final Color color;
  final FontWeight weight;
  final double size;

  @override
  Widget build(BuildContext context) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(
          text,
          maxLines: 1,
          softWrap: false,
          style: TextStyle(
            color: color,
            fontSize: size,
            fontWeight: weight,
            height: 1.08,
            letterSpacing: -0.6,
          ),
        ),
      );
}

/// The #0B0B0E action strip under the hero.
class TrendActionBar extends StatelessWidget {
  const TrendActionBar({
    super.key,
    required this.title,
    this.subtitle,
    this.icon = Icons.trending_up_rounded,
    this.hue,
    this.onTap,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final IconData icon;
  final TrendHue? hue;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final h = hue ?? TrendHue.forTitle(title, fallback: TrendHueScope.of(context));
    final tint = h == TrendHue.platinum
        ? const Color(0xFFE9EBF0)
        : Color.lerp(h.color, Colors.white, .25)!;
    return Semantics(
      button: onTap != null,
      label: title,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 14, 16, 14),
          decoration: BoxDecoration(
            color: TrendInk.bar,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: TrendInk.barLine),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(color: TrendInk.badge, shape: BoxShape.circle),
                child: IconlyIcon(icon, size: 19, color: tint),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        height: 1.2,
                      ),
                    ),
                    if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        subtitle!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: TrendInk.sub, fontSize: 12.5, height: 1.35),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 10),
              trailing ?? const IconlyIcon(Icons.arrow_forward_rounded, size: 20, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }
}

/// The whole card: frame, hero, optional content, action strip.
class TrendCard extends StatelessWidget {
  const TrendCard({
    super.key,
    required this.title,
    this.hue,
    this.eyebrow,
    this.icon,
    this.emblem,
    this.word,
    this.action,
    this.actionSub,
    this.actionIcon = Icons.trending_up_rounded,
    this.onTap,
    this.child,
    this.heroAspect = 16 / 8.6,
    this.margin = const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
  });

  final String title;
  final TrendHue? hue;
  final String? eyebrow;

  /// Icon in the hero's round emblem; null shows the NowssB disc.
  final IconData? icon;
  final Widget? emblem;
  final String? word;

  /// Action strip title; defaults to [title].
  final String? action;
  final String? actionSub;
  final IconData actionIcon;
  final VoidCallback? onTap;
  final Widget? child;
  final double heroAspect;
  final EdgeInsets margin;

  @override
  Widget build(BuildContext context) {
    final h = hue ?? TrendHue.forTitle(title, fallback: TrendHueScope.of(context));
    return TrendFrame(
      margin: margin,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TrendHero(
            title: title,
            hue: h,
            eyebrow: eyebrow,
            icon: icon,
            art: emblem,
            word: word,
            aspectRatio: heroAspect,
            onTap: onTap,
          ),
          if (child != null) ...[
            const SizedBox(height: 12),
            child!,
          ],
          const SizedBox(height: 12),
          TrendActionBar(
            title: action ?? title,
            subtitle: actionSub,
            icon: actionIcon,
            hue: h,
            onTap: onTap,
          ),
        ],
      ),
    );
  }
}
