/// NowssB Trending v2 — Profile (Fashion #2).
/// Dot-to-dot rebuild on Instagram DgnJNzVGDZZ slide 1 RIGHT ("Golden Gate & Presidio Loop"):
/// * Rounded frosted profile card with real NowssB logo, soft tag pills, and edit trigger.
/// * Pure-black 4-column stat strip (Streak, Today, Saved, Coins).
/// * Frosted weekly activity bar chart card with warm orange active bars.
/// * Grouped frosted settings/action cards + bottom warm orange CTA pill.
library;

import 'package:flutter/material.dart';
import 'weather/weather_screen.dart';
import 'package:nowssb/widgets/nowssb_icon.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/entitlements.dart';
import '../data/practice_progress.dart';
import '../features/coins/coins_screen.dart';
import '../features/economy/economy_api.dart';
import '../shell/nav_shell.dart' show NavClearance;
import '../shell/nwsb_links.dart';
import 'app_settings.dart';
import 'fashion_v2/trend_v2_kit.dart';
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
  final WidgetBuilder fullProfile;

  void _push(BuildContext context, Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  static Future<int> _savedCount() async {
    final p = await SharedPreferences.getInstance();
    return (p.getStringList('nwsb_liked_words') ?? const <String>[]).length;
  }

  @override
  Widget build(BuildContext context) {
    final bottom = NavClearance.of(context) > 0
        ? NavClearance.of(context)
        : MediaQuery.paddingOf(context).bottom + 48;
    final tier = Entitlements.instance.activeTier;
    final plan = (tier == null || tier.isEmpty) ? 'Free edition' : '${tier[0].toUpperCase()}${tier.substring(1)} plan';

    return Scaffold(
      key: const ValueKey('profile-trending-scaffold'),
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const Positioned.fill(child: TrendV2Backdrop()),
          SafeArea(
            bottom: false,
            child: ListView(
              physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
              padding: EdgeInsets.fromLTRB(16, 10, 16, bottom),
              children: [
                // Profile header card with tag pills (DgnJNzVGDZZ slide 1 right)
                T2Box(
                  key: const ValueKey('f2-profile-header'),
                  radius: 26,
                  padding: const EdgeInsets.all(16),
                  onTap: onEditName,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 36,
                          height: 4,
                          decoration: BoxDecoration(
                            color: const Color(0x33FFFFFF),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          Container(
                            key: const ValueKey('f2-profile-plan'),
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(999),
                              color: const Color(0x28FF8F24),
                              border: Border.all(color: const Color(0x4DFF8F24)),
                            ),
                            child: Text(plan, style: const TextStyle(color: T2.orange, fontSize: 11, fontWeight: FontWeight.w700)),
                          ),
                          const T2Tag('Shabdapathy'),
                          const T2Tag('Daily'),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          const T2BrandAvatar(size: 54),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  displayName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: T2.h1,
                                ),
                                const SizedBox(height: 3),
                                const Text('NowssB member · Tap to edit', style: T2.body, maxLines: 1, overflow: TextOverflow.ellipsis),
                              ],
                            ),
                          ),
                          const IconlyIcon(Icons.edit_outlined, color: T2.sub, size: 19),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                // Pure-black 4-column stat strip (exact DgnJNzVGDZZ slide 1 right)
                ListenableBuilder(
                  listenable: Listenable.merge([PracticeProgress.instance, EconomyMirror.instance]),
                  builder: (context, _) => FutureBuilder<int>(
                    future: _savedCount(),
                    builder: (context, snap) => Container(
                      key: const ValueKey('f2-profile-stats'),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        color: const Color(0xFF0B0B0E),
                        border: Border.all(color: T2.line),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _DarkStat(
                              icon: Icons.local_fire_department_rounded,
                              value: '${PracticeProgress.instance.streak}d',
                              label: 'Streak',
                              onTap: () => _push(context, const MyRoutineScreen()),
                            ),
                          ),
                          Expanded(
                            child: _DarkStat(
                              icon: Icons.check_circle_outline_rounded,
                              value: '${PracticeProgress.instance.todaySessions}/${PracticeProgress.dailyPracticeGoal}',
                              label: 'Today',
                              onTap: () => _push(context, const MyRoutineScreen()),
                            ),
                          ),
                          Expanded(
                            child: _DarkStat(
                              icon: Icons.favorite_border_rounded,
                              value: '${snap.data ?? 0}',
                              label: 'Saved',
                              onTap: () => NwsbLinks.saved(context),
                            ),
                          ),
                          Expanded(
                            child: _DarkStat(
                              icon: Icons.toll_rounded,
                              value: '${EconomyMirror.instance.coins}',
                              label: 'Coins',
                              onTap: () => _push(context, const CoinsScreen()),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                // Frosted weekly activity bar chart card (exact DgnJNzVGDZZ slide 1 right)
                const _ActivityChartCard(),
                const SizedBox(height: 20),
                const Padding(padding: EdgeInsets.fromLTRB(4, 0, 4, 8), child: Text('PRACTICE', style: T2.eyebrow)),
                _Group(
                  key: const ValueKey('f2-profile-group-practice'),
                  rows: [
                    T2Row(
                      icon: Icons.wb_twilight_rounded,
                      tint: T2.orange,
                      title: 'My routine',
                      subtitle: 'Daily sessions & progress',
                      onTap: () => _push(context, const MyRoutineScreen()),
                    ),
                    T2Row(
                      key: const ValueKey('profile-weather-row-trending'),
                      icon: Icons.cloud_outlined,
                      tint: T2.orange,
                      title: 'Weather',
                      subtitle: 'Routine and words for today',
                      onTap: () => _push(context, const WeatherScreen()),
                    ),
                    T2Row(
                      icon: Icons.notifications_none_rounded,
                      tint: T2.violet,
                      title: 'Daily reminder',
                      subtitle: reminderText,
                      onTap: onPickReminder,
                    ),
                    T2Row(
                      icon: Icons.favorite_border_rounded,
                      tint: T2.ember,
                      title: 'Saved words',
                      subtitle: 'Your bookmarks',
                      onTap: () => NwsbLinks.saved(context),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const Padding(padding: EdgeInsets.fromLTRB(4, 0, 4, 8), child: Text('STORE & PLAN', style: T2.eyebrow)),
                _Group(
                  key: const ValueKey('f2-profile-group-store'),
                  rows: [
                    T2Row(
                      icon: Icons.workspace_premium_outlined,
                      tint: T2.gold,
                      title: 'Plans & membership',
                      subtitle: plan,
                      onTap: () => NwsbLinks.subscription(context),
                    ),
                    T2Row(
                      icon: Icons.toll_rounded,
                      tint: T2.gold,
                      title: 'Coins & Earn',
                      subtitle: 'Balance, referrals and rewards',
                      onTap: () => _push(context, const CoinsScreen()),
                    ),
                    T2Row(
                      icon: Icons.receipt_long_outlined,
                      tint: T2.mint,
                      title: 'Orders & downloads',
                      subtitle: 'Words, meanings and e-books',
                      onTap: () => NwsbLinks.cart(context),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const Padding(padding: EdgeInsets.fromLTRB(4, 0, 4, 8), child: Text('ACCOUNT', style: T2.eyebrow)),
                _Group(
                  key: const ValueKey('f2-profile-group-account'),
                  rows: [
                    T2Row(
                      icon: Icons.settings_outlined,
                      title: 'Settings',
                      subtitle: 'Home style, sound and playback',
                      onTap: () => _push(context, const AppSettingsScreen()),
                    ),
                    T2Row(
                      icon: Icons.help_outline_rounded,
                      title: 'Help & support',
                      subtitle: 'Questions and feedback',
                      onTap: () => _push(context, fullProfile(context)),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                T2OrangePill(
                  key: const ValueKey('f2-profile-full'),
                  label: 'Full account & sign-in',
                  icon: Icons.person_outline_rounded,
                  height: 48,
                  expand: true,
                  onTap: () => _push(context, fullProfile(context)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DarkStat extends StatelessWidget {
  const _DarkStat({required this.icon, required this.value, required this.label, required this.onTap});
  final IconData icon;
  final String value;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconlyIcon(icon, size: 15, color: T2.muted),
            const SizedBox(height: 6),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white, fontSize: 15.5, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 2),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: T2.muted, fontSize: 10.5)),
          ],
        ),
      );
}

class _ActivityChartCard extends StatelessWidget {
  const _ActivityChartCard();

  @override
  Widget build(BuildContext context) {
    const heights = [0.16, 0.22, 0.28, 0.36, 0.48, 0.42, 0.54, 0.60, 0.52, 0.66, 0.78, 0.92, 0.86, 0.96, 0.82, 0.74, 0.88, 0.64, 0.46, 0.34, 0.24, 0.18];
    return T2Box(
      radius: 22,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Weekly rhythm', style: T2.title),
                    SizedBox(height: 2),
                    Text('Daily word sessions', style: T2.body),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  color: const Color(0x24FF8F24),
                ),
                child: const Text('Active', style: TextStyle(color: T2.orange, fontSize: 11, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 44,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < heights.length; i++) ...[
                  if (i > 0) const SizedBox(width: 4),
                  Expanded(
                    child: Container(
                      height: 44 * heights[i],
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        color: (i >= 11 && i <= 16) ? T2.orange : const Color(0x26FFFFFF),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({super.key, required this.rows});
  final List<T2Row> rows;

  @override
  Widget build(BuildContext context) => T2Box(
        radius: 22,
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) const T2Divider(indent: 62),
              rows[i],
            ],
          ],
        ),
      );
}
