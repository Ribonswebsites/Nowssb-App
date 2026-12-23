/// Profile in NowssB Trending v2 (Ribon, Dec 23): its own layout — a
/// minimal obsidian header card, a three-stat bento and grouped hairline
/// tools — over the static editorial backdrop (no background video). "Full
/// Profile & Earn" opens the full profile with all of its controls.
library;

import 'package:nowssb/widgets/nowssb_icon.dart';
import 'package:flutter/material.dart';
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

  /// The full profile page, built with the Trending look switched off.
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
    final initials = displayName.trim().isEmpty
        ? 'N'
        : displayName.trim().split(RegExp(r'\s+')).take(2).map((s) => s[0].toUpperCase()).join();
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
              padding: EdgeInsets.fromLTRB(16, 10, 16, bottom + 24),
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(4, 0, 4, 14),
                  child: Text('PROFILE', style: T2.eyebrow),
                ),
                // Header card.
                T2Box(
                  key: const ValueKey('f2-profile-header'),
                  color: const Color(0xF20A0A0D),
                  radius: 26,
                  padding: const EdgeInsets.all(18),
                  glow: const Color(0xFFD9DCE3),
                  glowAt: Alignment.topRight,
                  onTap: onEditName,
                  child: Row(children: [
                    Container(
                      width: 64,
                      height: 64,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(colors: [Color(0xFF2A2B31), Color(0xFF0E0F12)]),
                        border: Border.all(color: const Color(0x4DFFFFFF)),
                      ),
                      child: Text(initials, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700)),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(displayName, style: T2.h2, maxLines: 1, overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 8),
                        Container(
                          key: const ValueKey('f2-profile-plan'),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                          child: Text(plan, style: const TextStyle(color: Colors.black, fontSize: 11, fontWeight: FontWeight.w700)),
                        ),
                      ]),
                    ),
                    const IconlyIcon(Icons.edit_outlined, color: T2.sub, size: 20),
                  ]),
                ),
                const SizedBox(height: 14),
                // Three-stat bento.
                ListenableBuilder(
                  listenable: Listenable.merge([PracticeProgress.instance, EconomyMirror.instance]),
                  builder: (context, _) => FutureBuilder<int>(
                    future: _savedCount(),
                    builder: (context, snap) => Row(
                      key: const ValueKey('f2-profile-stats'),
                      children: [
                        Expanded(child: _Stat(icon: Icons.local_fire_department_rounded, tint: T2.ember, value: '${PracticeProgress.instance.streak}', label: 'Streak', onTap: () => _push(context, const MyRoutineScreen()))),
                        const SizedBox(width: 10),
                        Expanded(child: _Stat(icon: Icons.toll_rounded, tint: T2.gold, value: '${EconomyMirror.instance.coins}', label: 'Coins', onTap: () => _push(context, const CoinsScreen()))),
                        const SizedBox(width: 10),
                        Expanded(child: _Stat(icon: Icons.bookmark_rounded, tint: const Color(0xFF9C7BFF), value: '${snap.data ?? 0}', label: 'Saved', onTap: () => NwsbLinks.saved(context))),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                const Padding(padding: EdgeInsets.fromLTRB(4, 0, 4, 10), child: Text('PRACTICE', style: T2.eyebrow)),
                _Group(key: const ValueKey('f2-profile-group-practice'), rows: [
                  T2Row(icon: Icons.wb_twilight_rounded, title: 'Routine', sub: 'Morning, afternoon, evening, night', onTap: () => _push(context, const MyRoutineScreen())),
                  T2Row(icon: Icons.alarm_rounded, title: 'Reminder', sub: reminderText.trim().isEmpty ? 'Pick a time' : reminderText, onTap: onPickReminder),
                ]),
                const SizedBox(height: 22),
                const Padding(padding: EdgeInsets.fromLTRB(4, 0, 4, 10), child: Text('STORE & PLAN', style: T2.eyebrow)),
                _Group(key: const ValueKey('f2-profile-group-store'), rows: [
                  T2Row(icon: Icons.shopping_bag_outlined, title: 'Cart', sub: 'What you saved to buy', onTap: () => NwsbLinks.cart(context)),
                  T2Row(icon: Icons.workspace_premium_outlined, title: 'Plans', sub: 'Editions and All-Access', dot: const Color(0xFFFF4F8B), onTap: () => NwsbLinks.subscription(context)),
                ]),
                const SizedBox(height: 22),
                const Padding(padding: EdgeInsets.fromLTRB(4, 0, 4, 10), child: Text('ACCOUNT', style: T2.eyebrow)),
                _Group(key: const ValueKey('f2-profile-group-account'), rows: [
                  T2Row(
                    key: const ValueKey('f2-profile-full'),
                    icon: Icons.person_outline_rounded,
                    title: 'Full Profile & Earn',
                    sub: 'Rank, photo, payouts and every control',
                    onTap: () => _push(context, Builder(builder: fullProfile)),
                  ),
                  T2Row(icon: Icons.settings_outlined, title: 'Settings', sub: 'Themes, notifications and more', onTap: () => _push(context, const AppSettingsScreen())),
                ]),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.tint, required this.value, required this.label, required this.onTap});
  final IconData icon;
  final Color tint;
  final String value;
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => T2Box(
        radius: 20,
        color: const Color(0xEB111216),
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
        onTap: onTap,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          IconlyIcon(icon, color: tint, size: 20),
          const SizedBox(height: 14),
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700), maxLines: 1, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 2),
          Text(label, style: T2.body, maxLines: 1, overflow: TextOverflow.ellipsis),
        ]),
      );
}

class _Group extends StatelessWidget {
  const _Group({super.key, required this.rows});
  final List<Widget> rows;
  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: const Color(0xEB0D0E11),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: T2.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: Material(
          color: Colors.transparent,
          child: Column(children: [
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) const T2Divider(indent: 50),
              rows[i],
            ],
          ]),
        ),
      );
}
