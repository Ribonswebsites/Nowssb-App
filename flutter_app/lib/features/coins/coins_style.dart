/// Coins uses the same plain white page, header and rows as Settings and Profile.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../screens/ultra/ultra_kit.dart';
import '../../theme/grove.dart';
import '../../widgets/top_picks_3d_pages.dart' show TopPicks3dPalette;

Color get coinsText => groveOn ? TopPicks3dPalette.creamSoft : U.ink;
Color get coinsSubtext => groveOn ? Colors.white : const Color(0xFF55555E);

class CoinsPage extends StatelessWidget {
  const CoinsPage({super.key, required this.header, required this.child});
  final Widget header;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Scaffold(
          backgroundColor: Colors.white,
          body: SafeArea(
            bottom: false,
            child: Column(children: [header, Expanded(child: child)]),
          ),
        ),
      );
}

class CoinsSection extends StatelessWidget {
  const CoinsSection({super.key, required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          USectionHead(title),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children),
          ),
        ],
      );
}

class CoinsRow extends StatelessWidget {
  const CoinsRow({
    super.key,
    this.icon,
    required this.title,
    this.titleWidget,
    this.subtitle,
    this.supplement,
    this.trailing,
    this.onTap,
  });

  final String? icon;
  final String title;
  final Widget? titleWidget;
  final String? subtitle;
  final Widget? supplement;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final scale = MediaQuery.textScalerOf(context).scale(15) / 15;
        final narrow =
            (groveOn ? box.maxWidth - 88 : box.maxWidth) < 245 * scale;
        final moveTrailing = narrow && trailing != null;
        Widget? below = supplement;
        if (moveTrailing) {
          below = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (supplement != null) supplement!,
              Padding(padding: const EdgeInsets.only(top: 6), child: trailing!),
            ],
          );
        }
        // As in Grove Settings and Profile, a trailing control takes the
        // place of the leading icon so the text has room.
        final hideIcon =
            groveOn && (trailing != null || (narrow && onTap != null));
        return URow(
          title: title,
          titleWidget: titleWidget,
          subtitle: subtitle,
          icon: icon == null || hideIcon ? null : coinsIcon(icon!),
          trailing: moveTrailing
              ? (onTap != null ? const SizedBox.shrink() : null)
              : trailing,
          supplement: below,
          onTap: onTap,
          fullText: true,
        );
      });
}

/// A simple card for the signed-out state, in the Profile's colours.
class CoinsCard extends StatelessWidget {
  const CoinsCard({super.key, required this.seed, required this.child});
  final String seed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (groveOn)
      return SculptRowCard(plant: sculptPlantFor(seed), child: child);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: U.field, borderRadius: BorderRadius.circular(18)),
      child: child,
    );
  }
}

class CoinsButton extends StatelessWidget {
  const CoinsButton(this.label,
      {super.key,
      required this.onTap,
      this.expand = false,
      this.white = false});
  final String label;
  final VoidCallback onTap;
  final bool expand;
  final bool white;

  @override
  Widget build(BuildContext context) {
    final ink = groveOn ? kGroveInk : U.ink;
    return TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        backgroundColor: white || groveOn ? Colors.white : U.chip,
        foregroundColor: ink,
        minimumSize: Size(expand ? double.infinity : 0, expand ? 48 : 36),
        padding: EdgeInsets.symmetric(
            horizontal: expand ? 20 : 14, vertical: expand ? 12 : 8),
        tapTargetSize: MaterialTapTargetSize.padded,
        shape: StadiumBorder(
          side: white
              ? BorderSide(color: groveOn ? U.line : U.ink, width: 1)
              : BorderSide.none,
        ),
      ),
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: uText(expand ? 15.5 : 12.5, FontWeight.w600, color: ink),
      ),
    );
  }
}

const _coinIcons = <String, IconData>{
  'wallet': Icons.savings_rounded,
  'swap': Icons.swap_horiz_rounded,
  'store': Icons.shop_rounded,
  'trending_up': Icons.trending_up_rounded,
  'chart': Icons.insights_rounded,
  'inbox': Icons.inbox_rounded,
  'meditate': Icons.spa_rounded,
  'add_circle': Icons.add_circle_rounded,
  'cart': Icons.shopping_cart_rounded,
  'tag': Icons.sell_rounded,
  'translate': Icons.translate_rounded,
  'book': Icons.book_rounded,
  'ticket': Icons.local_activity_rounded,
  'trophy': Icons.emoji_events_rounded,
  'calendar': Icons.event_rounded,
  'headphones': Icons.headset_rounded,
  'mic': Icons.mic_rounded,
  'sun': Icons.wb_sunny_rounded,
  'target': Icons.adjust_rounded,
  'quote': Icons.format_quote_rounded,
  'share': Icons.share_rounded,
  'profile': Icons.face_rounded,
  'bell': Icons.notifications_rounded,
  'chat': Icons.sms_rounded,
  'clock': Icons.schedule_rounded,
  'timer': Icons.alarm_rounded,
  'hourglass': Icons.hourglass_top_rounded,
  'fire': Icons.whatshot_rounded,
  'lightning': Icons.bolt_rounded,
  'star': Icons.star_border_rounded,
  'moon': Icons.dark_mode_rounded,
  'flag': Icons.flag_rounded,
  'history': Icons.history_rounded,
  'plus': Icons.add_rounded,
  'minus': Icons.remove_rounded,
  'login': Icons.login_rounded,
  'info': Icons.info_rounded,
  'check_circle': Icons.task_alt_rounded,
  'coin': Icons.paid_rounded,
  'globe': Icons.public_rounded,
  'users': Icons.group_rounded,
  'megaphone': Icons.campaign_rounded,
  'bookmark': Icons.bookmark_border_rounded,
  'refresh': Icons.sync_rounded,
  'lock': Icons.lock_rounded,
  'arrow_down': Icons.south_rounded,
};

IconData coinsIcon(String name) => _coinIcons[name] ?? Icons.circle;
