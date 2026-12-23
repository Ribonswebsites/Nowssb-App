/// The Menu / Settings card: a dark translucent glass card with a subtle
/// border, a white circular badge, a small muted overline over a large white
/// title, then black rounded tile rows (circle icon · divider · title, muted
/// subtitle · arrow). Every Menu and Settings screen is built from it.
library;

import 'package:nowssb/widgets/nowssb_icon.dart';
import '../theme/fashion_trending.dart';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import '../admin/template/editable.dart';

/// Settings and the hamburger are clean white pages (Ribon, Dec 18): under
/// this scope the Menu / Settings cards draw as light rounded cards with
/// dark text and soft sage accents instead of dark glass.
class SettingsLightScope extends InheritedWidget {
  const SettingsLightScope({super.key, required super.child});

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SettingsLightScope>() != null;

  @override
  bool updateShouldNotify(SettingsLightScope oldWidget) => false;
}

/// Settings, the hamburger menu and the Settings sub-pages use the clean
/// white, neutral grey and crisp black look of Profile and NowssB Earn
/// (Ribon, Dec 18: "why it's Green??"). Inside this scope the light cards
/// draw with no sage green at all. Zen Plus keeps its own look.
class SettingsNeutralScope extends InheritedWidget {
  const SettingsNeutralScope({super.key, required super.child});

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SettingsNeutralScope>() != null;

  @override
  bool updateShouldNotify(SettingsNeutralScope oldWidget) => false;
}

const kNeutralCard = Color(0xFFF6F7F8);
const kNeutralInk = Color(0xFF111111);
const kNeutralMuted = Color(0xFF55555B);
const kNeutralLine = Color(0xFFE6E6EA);
const kNeutralIconBg = Color(0xFFEFEFF2);
const kNeutralPill = Color(0xFF111111);

const kLightCard = Color(0xFFF6F7F5);
const kLightInk = Color(0xFF1B1F1C);
const kLightMuted = Color(0xFF5F6B61);
const kLightSage = Color(0xFF6F8A74);
const kLightSageSoft = Color(0xFFE3EAE1);
const kLightLine = Color(0xFFE4E8E2);

const kGlassMuted = Color(0x8CFFFFFF);
const kGlassTile = Color(0xF2050507);

class GlassListCard extends StatelessWidget {
  const GlassListCard({
    super.key,
    required this.icon,
    required this.overline,
    required this.title,
    this.subtitle,
    this.children = const [],
    this.margin = const EdgeInsets.only(bottom: 16),
    this.trailing,
    this.squareBadge = false,
  });

  /// The Earn pages' white rounded square instead of the round badge.
  final bool squareBadge;

  final IconData icon;
  final String overline;
  final String title;
  final String? subtitle;
  final List<Widget> children;
  final EdgeInsets margin;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    if (SettingsNeutralScope.of(context)) return _neutral();
    if (SettingsLightScope.of(context)) return _light();
    if (FashionTrendingScope.of(context)) return _trending(context);
    return Padding(
      padding: margin,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
            decoration: BoxDecoration(
              color: const Color(0x8C14141C),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: const Color(0x26FFFFFF)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: squareBadge
                        ? BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14))
                        : const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                    child: IconlyIcon(icon, size: 22, color: const Color(0xFF0B0B10)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(overline.toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: kGlassMuted, fontSize: 10.5, fontWeight: FontWeight.w700, letterSpacing: 1.4)),
                      const SizedBox(height: 2),
                      EditableLabel('glass_list_card.GlassListCard', title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800, height: 1.15)),
                      if (subtitle != null) ...[
                        const SizedBox(height: 3),
                        Text(subtitle!, maxLines: 2, overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: kGlassMuted, fontSize: 12, height: 1.3)),
                      ],
                    ]),
                  ),
                  if (trailing != null) trailing!,
                ]),
                if (children.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  for (var i = 0; i < children.length; i++) ...[
                    if (i > 0) const SizedBox(height: 8),
                    children[i],
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Clean white / neutral grey card: no coloured header band.
  /// Trending style: matte frame, the action-strip head, then the rows.
  Widget _trending(BuildContext context) {
    return TrendFrame(
      margin: margin,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TrendActionBar(
            title: title,
            subtitle: subtitle ?? overline,
            icon: icon,
            trailing: trailing ?? const SizedBox.shrink(),
          ),
          if (children.isNotEmpty) ...[
            const SizedBox(height: 12),
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) const SizedBox(height: 8),
              children[i],
            ],
          ],
        ],
      ),
    );
  }

  Widget _neutral() {
    return Padding(
      padding: margin,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: kNeutralCard,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: kNeutralLine),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 4),
              child: Row(children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(color: kNeutralIconBg, shape: BoxShape.circle),
                  child: IconlyIcon(icon, size: 20, color: kNeutralInk),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(overline.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: kNeutralMuted, fontSize: 10.5, fontWeight: FontWeight.w700, letterSpacing: 1.4)),
                    const SizedBox(height: 2),
                    EditableLabel('glass_list_card.GlassListCard', title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: kNeutralInk, fontSize: 20, fontWeight: FontWeight.w800, height: 1.15)),
                    if (subtitle != null) ...[
                      const SizedBox(height: 3),
                      Text(subtitle!, maxLines: 2, overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: kNeutralMuted, fontSize: 12, height: 1.3)),
                    ],
                  ]),
                ),
                if (trailing != null) trailing!,
              ]),
            ),
            if (children.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < children.length; i++) ...[
                      if (i > 0) const SizedBox(height: 8),
                      children[i],
                    ],
                  ],
                ),
              )
            else
              const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  Widget _light() {
    return Padding(
      padding: margin,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: kLightCard,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: kLightLine),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Sage header band, like the "Focus today" card.
            Container(
              color: kLightSage,
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Row(children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  child: IconlyIcon(icon, size: 20, color: kLightInk),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(overline.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Color(0xE6FFFFFF), fontSize: 10.5, fontWeight: FontWeight.w700, letterSpacing: 1.4)),
                    const SizedBox(height: 2),
                    EditableLabel('glass_list_card.GlassListCard', title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800, height: 1.15)),
                    if (subtitle != null) ...[
                      const SizedBox(height: 3),
                      Text(subtitle!, maxLines: 2, overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Color(0xE6FFFFFF), fontSize: 12, height: 1.3)),
                    ],
                  ]),
                ),
                if (trailing != null) trailing!,
              ]),
            ),
            if (children.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < children.length; i++) ...[
                      if (i > 0) const SizedBox(height: 8),
                      children[i],
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// One black row inside a [GlassListCard].
class GlassTile extends StatelessWidget {
  const GlassTile({
    super.key,
    required this.icon,
    required this.title,
    this.sub,
    this.onTap,
    this.trailing,
    this.danger = false,
  });

  final IconData icon;
  final String title;
  final String? sub;
  final VoidCallback? onTap;

  /// Replaces the arrow (a switch, a value pill).
  final Widget? trailing;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    if (SettingsNeutralScope.of(context)) return _neutral();
    if (SettingsLightScope.of(context)) return _light();
    final ink = danger ? const Color(0xFFF87171) : Colors.white;
    return Material(
      color: kGlassTile,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 10, 12, 10),
          child: Row(children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: const Color(0x1AFFFFFF),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0x1FFFFFFF)),
              ),
              child: IconlyIcon(icon, size: 18, color: ink),
            ),
            Container(width: 1, height: 28, margin: const EdgeInsets.symmetric(horizontal: 12), color: const Color(0x26FFFFFF)),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                EditableLabel('glass_list_card.GlassTile', title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: ink, fontSize: 15, fontWeight: FontWeight.w700)),
                if (sub != null && sub!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(sub!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: kGlassMuted, fontSize: 12, height: 1.25)),
                ],
              ]),
            ),
            const SizedBox(width: 8),
            trailing ?? IconlyIcon(Icons.arrow_forward_ios_rounded, size: 14, color: danger ? const Color(0x99F87171) : kGlassMuted),
          ]),
        ),
      ),
    );
  }


  Widget _neutral() {
    final ink = danger ? const Color(0xFFB3261E) : kNeutralInk;
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: kNeutralLine),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 10, 12, 10),
          child: Row(children: [
            Container(
              width: 38,
              height: 38,
              decoration: const BoxDecoration(color: kNeutralIconBg, shape: BoxShape.circle),
              child: IconlyIcon(icon, size: 18, color: danger ? const Color(0xFFB3261E) : kNeutralInk),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                EditableLabel('glass_list_card.GlassTile', title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: ink, fontSize: 15, fontWeight: FontWeight.w700)),
                if (sub != null && sub!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(sub!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: kNeutralMuted, fontSize: 12, height: 1.25)),
                ],
              ]),
            ),
            const SizedBox(width: 8),
            trailing ?? IconlyIcon(Icons.arrow_forward_ios_rounded, size: 14, color: danger ? const Color(0x99B3261E) : kNeutralMuted),
          ]),
        ),
      ),
    );
  }

  Widget _light() {
    final ink = danger ? const Color(0xFFB3261E) : kLightInk;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 10, 12, 10),
          child: Row(children: [
            Container(
              width: 38,
              height: 38,
              decoration: const BoxDecoration(color: kLightSageSoft, shape: BoxShape.circle),
              child: IconlyIcon(icon, size: 18, color: danger ? const Color(0xFFB3261E) : kLightSage),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                EditableLabel('glass_list_card.GlassTile', title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: ink, fontSize: 15, fontWeight: FontWeight.w700)),
                if (sub != null && sub!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(sub!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: kLightMuted, fontSize: 12, height: 1.25)),
                ],
              ]),
            ),
            const SizedBox(width: 8),
            trailing ?? IconlyIcon(Icons.arrow_forward_ios_rounded, size: 14, color: danger ? const Color(0x99B3261E) : kLightMuted),
          ]),
        ),
      ),
    );
  }
}

/// One item, one card — the "NowssB Reference / Your links" look: its own
/// glass pane, white circle icon, small label over a big title, and a single
/// black pill row (subtitle · arrow). Menu and Settings use one per item so
/// nothing is stacked into a grouped list.
class GlassItemCard extends StatelessWidget {
  const GlassItemCard({
    super.key,
    required this.icon,
    required this.overline,
    required this.title,
    required this.pill,
    this.pillSub,
    this.pillIcon,
    this.onTap,
    this.trailing,
    this.danger = false,
    this.margin = const EdgeInsets.only(bottom: 14),
  });

  final IconData icon;
  final String overline;
  final String title;
  final String pill;
  final String? pillSub;
  final IconData? pillIcon;
  final VoidCallback? onTap;
  final Widget? trailing;
  final bool danger;
  final EdgeInsets margin;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: GlassListCard(
        margin: margin,
        icon: icon,
        overline: overline,
        title: title,
        children: [
          GlassTile(
            icon: pillIcon ?? icon,
            title: pill,
            sub: pillSub,
            onTap: onTap,
            trailing: trailing,
            danger: danger,
          ),
        ],
      ),
    );
  }
}

/// The glass search field at the top of Menu and Settings.
class GlassSearchField extends StatelessWidget {
  const GlassSearchField({
    super.key,
    required this.controller,
    this.hint = 'Search settings and pages',
  });

  final TextEditingController controller;
  final String hint;

  @override
  Widget build(BuildContext context) {
    if (SettingsNeutralScope.of(context)) {
      return Container(
        height: 50,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          color: kNeutralCard,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: kNeutralLine),
        ),
        child: Row(children: [
          Container(
            width: 38,
            height: 38,
            decoration: const BoxDecoration(color: kNeutralIconBg, shape: BoxShape.circle),
            child: const IconlyIcon(Icons.search_rounded, size: 20, color: kNeutralInk),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              key: const ValueKey('glass-search'),
              controller: controller,
              style: const TextStyle(color: kNeutralInk, fontSize: 15),
              cursorColor: kNeutralInk,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: hint,
                hintStyle: const TextStyle(color: kNeutralMuted, fontSize: 14),
              ),
            ),
          ),
          ListenableBuilder(
            listenable: controller,
            builder: (_, __) => controller.text.isEmpty
                ? const SizedBox(width: 8)
                : IconButton(
                    onPressed: controller.clear,
                    icon: const IconlyIcon(Icons.close_rounded, color: kNeutralMuted, size: 18),
                  ),
          ),
        ]),
      );
    }
    if (SettingsLightScope.of(context)) {
      return Container(
        height: 50,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          color: kLightCard,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: kLightLine),
        ),
        child: Row(children: [
          Container(
            width: 38,
            height: 38,
            decoration: const BoxDecoration(color: kLightSage, shape: BoxShape.circle),
            child: const IconlyIcon(Icons.search_rounded, size: 20, color: Colors.white),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              key: const ValueKey('glass-search'),
              controller: controller,
              style: const TextStyle(color: kLightInk, fontSize: 15),
              cursorColor: kLightSage,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: hint,
                hintStyle: const TextStyle(color: kLightMuted, fontSize: 14),
              ),
            ),
          ),
          ListenableBuilder(
            listenable: controller,
            builder: (_, __) => controller.text.isEmpty
                ? const SizedBox(width: 8)
                : IconButton(
                    onPressed: controller.clear,
                    icon: const IconlyIcon(Icons.close_rounded, color: kLightMuted, size: 18),
                  ),
          ),
        ]),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          height: 50,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: const Color(0xB30B0B10),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0x26FFFFFF)),
          ),
          child: Row(children: [
            Container(
              width: 38,
              height: 38,
              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
              child: const IconlyIcon(Icons.search_rounded, size: 20, color: Color(0xFF0B0B10)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                key: const ValueKey('glass-search'),
                controller: controller,
                style: const TextStyle(color: Colors.white, fontSize: 15),
                cursorColor: Colors.white,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  isDense: true,
                  border: InputBorder.none,
                  hintText: hint,
                  hintStyle: const TextStyle(color: kGlassMuted, fontSize: 14),
                ),
              ),
            ),
            ListenableBuilder(
              listenable: controller,
              builder: (_, __) => controller.text.isEmpty
                  ? const SizedBox(width: 8)
                  : IconButton(
                      onPressed: controller.clear,
                      icon: const IconlyIcon(Icons.close_rounded, color: kGlassMuted, size: 18),
                    ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// A darker veil laid over the purple film behind Menu and Settings so the
/// video sits quietly under the cards.
class QuietFilmVeil extends StatelessWidget {
  const QuietFilmVeil({super.key});

  @override
  Widget build(BuildContext context) {
    return const IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xC7060C18), Color(0xB3060C18), Color(0xD9060C18)],
          ),
        ),
      ),
    );
  }
}
