/// Profile in the NowssB "Trending" style (Ribon, Dec 23): the same Today's
/// Trending card grammar as every other page, over the shared page film.
/// Every card opens something real; "Profile & Earn" opens the full profile
/// with all of its controls (in its Classic look) so nothing is lost.
library;

import 'package:flutter/material.dart';

import '../features/coins/coins_screen.dart';
import '../shell/nav_shell.dart' show NavClearance;
import '../shell/nwsb_links.dart';
import '../theme/fashion_trending.dart';
import '../widgets/app_backdrop.dart';
import 'app_settings.dart';
import 'my_routine.dart';

class ProfileTrendingBody extends StatelessWidget {
  const ProfileTrendingBody({
    super.key,
    required this.displayName,
    required this.reminderText,
    required this.onEditName,
    required this.onPickReminder,
    required this.fullProfile,
  });

  final String displayName;
  final String reminderText;
  final VoidCallback onEditName;
  final VoidCallback onPickReminder;

  /// The full profile page, built with the Trending look switched off.
  final WidgetBuilder fullProfile;

  void _push(BuildContext context, Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final bottom = NavClearance.of(context) > 0
        ? NavClearance.of(context)
        : MediaQuery.paddingOf(context).bottom + 48;
    return Scaffold(
      key: const ValueKey('profile-trending-scaffold'),
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const Positioned.fill(child: AppBackdrop()),
          const Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x55000000), Color(0x22000000), Color(0x77000000)],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: ListView(
              padding: EdgeInsets.fromLTRB(0, 8, 0, bottom + 24),
              children: [
                TrendCard(
                  key: const ValueKey('trend-page-profile'),
                  title: 'Your Profile',
                  hue: TrendHue.platinum,
                  eyebrow: 'NowssB',
                  word: displayName,
                  action: displayName,
                  actionSub: 'Tap to change your name',
                  actionIcon: Icons.person_outline_rounded,
                  onTap: onEditName,
                ),
                TrendCard(
                  key: const ValueKey('trend-profile-earn'),
                  title: 'Profile & Earn',
                  hue: TrendHue.platinum,
                  eyebrow: 'Rank · photo · payouts',
                  action: 'Open your full profile',
                  actionSub: 'Earn, rank, photo, sound and every setting',
                  actionIcon: Icons.toll_rounded,
                  onTap: () => _push(context, Builder(builder: fullProfile)),
                ),
                TrendCard(
                  key: const ValueKey('trend-profile-coins'),
                  title: 'NowssB Coins',
                  hue: TrendHue.amber,
                  eyebrow: 'Rewards',
                  action: 'Your coins',
                  actionSub: 'Collect, spend and see what you earned',
                  actionIcon: Icons.monetization_on_outlined,
                  onTap: () => _push(context, const CoinsScreen()),
                ),
                TrendCard(
                  key: const ValueKey('trend-profile-routine'),
                  title: 'My Routine',
                  hue: TrendHue.ember,
                  eyebrow: 'Reminder',
                  action: 'Daily reminder',
                  actionSub: reminderText.trim().isEmpty ? 'Pick a time' : reminderText,
                  actionIcon: Icons.alarm_rounded,
                  onTap: onPickReminder,
                ),
                TrendCard(
                  key: const ValueKey('trend-profile-sessions'),
                  title: 'Routine Sessions',
                  hue: TrendHue.cobalt,
                  eyebrow: 'Morning · Night',
                  action: 'Open my routine',
                  actionSub: 'Your sessions for every part of the day',
                  actionIcon: Icons.wb_twilight_rounded,
                  onTap: () => _push(context, const MyRoutineScreen()),
                ),
                TrendCard(
                  key: const ValueKey('trend-profile-saved'),
                  title: 'Saved Words',
                  hue: TrendHue.violet,
                  eyebrow: 'Yours',
                  action: 'Saved words',
                  actionSub: 'Every word you kept for later',
                  actionIcon: Icons.bookmark_outline_rounded,
                  onTap: () => NwsbLinks.saved(context),
                ),
                TrendCard(
                  key: const ValueKey('trend-profile-orders'),
                  title: 'Orders & Cart',
                  hue: TrendHue.emerald,
                  eyebrow: 'Store',
                  action: 'Your cart',
                  actionSub: 'What you saved to buy, and checkout',
                  actionIcon: Icons.shopping_bag_outlined,
                  onTap: () => NwsbLinks.cart(context),
                ),
                TrendCard(
                  key: const ValueKey('trend-profile-plans'),
                  title: 'Your Plan',
                  hue: TrendHue.rose,
                  eyebrow: 'All-Access',
                  action: 'Plans and editions',
                  actionSub: 'See or change what you have',
                  actionIcon: Icons.workspace_premium_outlined,
                  onTap: () => NwsbLinks.subscription(context),
                ),
                TrendCard(
                  key: const ValueKey('trend-profile-settings'),
                  title: 'App Settings',
                  hue: TrendHue.platinum,
                  eyebrow: 'Look · alerts',
                  action: 'Settings',
                  actionSub: 'Home, NowssB style, notifications and more',
                  actionIcon: Icons.settings_outlined,
                  onTap: () => _push(context, const AppSettingsScreen()),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
