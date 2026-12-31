/// Practice home in the air-taxi layout: script wordmark, bell, avatar,
/// two-line title, sound-meditation hero, round view button, and two stat cards.
library;

import 'dart:io';

import 'package:flutter/material.dart';

import '../../data/app_haptics.dart';
import '../../data/practice_progress.dart';
import '../../data/profile_photo.dart';
import '../../screens/notifications_settings.dart';
import '../../screens/profile.dart';
import '../../shell/open_profile.dart';
import '../routine/routine_store.dart';
import 'progress_look.dart';
import 'progress_practice.dart';
import 'progress_schedule.dart';
import 'progress_stats_screen.dart';
import 'today_schedule_screen.dart';

class ProgressPracticeHome extends StatefulWidget {
  const ProgressPracticeHome({super.key});

  @override
  State<ProgressPracticeHome> createState() => _ProgressPracticeHomeState();
}

class _ProgressPracticeHomeState extends State<ProgressPracticeHome> {
  @override
  void initState() {
    super.initState();
    RoutineStore.instance.addListener(_tick);
    PracticeProgress.instance.addListener(_tick);
    ProfilePhoto.instance.addListener(_tick);
    ProfilePhoto.instance.refresh();
  }

  @override
  void dispose() {
    RoutineStore.instance.removeListener(_tick);
    PracticeProgress.instance.removeListener(_tick);
    ProfilePhoto.instance.removeListener(_tick);
    super.dispose();
  }

  void _tick() {
    if (mounted) setState(() {});
  }

  void _push(Widget page) {
    AppHaptics.selection();
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  void _openProfile() {
    AppHaptics.selection();
    if (kOpenUserProfile != null) {
      openUserProfile(context);
      return;
    }
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ProfileScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    final slots = todaySchedule();
    final done = todayDoneCount(slots);
    final left = (slots.length - done).clamp(0, slots.length);
    final streak = PracticeProgress.instance.streak;
    final next = nextOpenSlot(slots);

    return Scaffold(
      backgroundColor: ProgressLook.practicePage,
      body: Padding(
        padding: EdgeInsets.fromLTRB(18, pad.top + 6, 18, pad.bottom + 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                GestureDetector(
                  key: const ValueKey('practice-home-back'),
                  onTap: () => Navigator.of(context).maybePop(),
                  child: Text('NowssB', style: progressScript(size: 38)),
                ),
                const Spacer(),
                _IconRound(
                  key: const ValueKey('practice-home-bell'),
                  icon: Icons.notifications_none_rounded,
                  onTap: () => _push(const NotificationsSettingsPage()),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  key: const ValueKey('practice-home-avatar'),
                  onTap: _openProfile,
                  child: const _Avatar(),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text('Sound\nPractice', style: ProgressLook.text(size: 36, weight: FontWeight.w700, height: 0.96)),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(color: ProgressLook.yellow, borderRadius: BorderRadius.circular(16)),
                  child: Text(
                    slots.isEmpty ? 'Today' : '$left left',
                    style: ProgressLook.text(size: 12, weight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            Expanded(
              child: GestureDetector(
                key: const ValueKey('practice-home-hero'),
                onTap: () {
                  if (next == null) {
                    _push(const TodayScheduleScreen());
                  } else {
                    startSchedulePractice(context, next);
                  }
                },
                child: Image.asset('assets/images/update_orb_teal.png', fit: BoxFit.contain),
              ),
            ),
            Center(
              child: GestureDetector(
                key: const ValueKey('practice-home-360'),
                onTap: () => _push(const TodayScheduleScreen()),
                child: Container(
                  width: 52,
                  height: 52,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(color: ProgressLook.ink, shape: BoxShape.circle),
                  child: Text('360', style: ProgressLook.text(size: 13, weight: FontWeight.w700, color: Colors.white)),
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 124,
              child: Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      key: const ValueKey('practice-home-words'),
                      color: ProgressLook.yellow,
                      value: '$done',
                      label: 'Words done',
                      onTap: () => _push(const TodayScheduleScreen()),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _StatCard(
                      key: const ValueKey('practice-home-streak'),
                      color: Colors.white,
                      value: '$streak',
                      label: 'Day streak',
                      onTap: () => _push(const ProgressStatsScreen()),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({super.key, required this.color, required this.value, required this.label, required this.onTap});
  final Color color;
  final String value;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 22, 16, 14),
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(28)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Spacer(),
                Text(value, style: ProgressLook.text(size: 34, weight: FontWeight.w700, height: 1)),
                Text(label, style: ProgressLook.text(size: 13, weight: FontWeight.w500)),
              ],
            ),
          ),
          Positioned(
            right: 8,
            top: -10,
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: ProgressLook.ink,
                shape: BoxShape.circle,
                border: Border.all(color: ProgressLook.practicePage, width: 4),
              ),
              child: const Icon(Icons.north_east_rounded, color: Colors.white, size: 16),
            ),
          ),
        ],
      ),
    );
  }
}

class _IconRound extends StatelessWidget {
  const _IconRound({super.key, required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
        child: Icon(icon, size: 20, color: ProgressLook.ink),
      ),
    );
  }
}

/// Profile photo when one is set. Otherwise a sound-meditation portrait,
/// so this page never falls back to the headphone figurine.
class _Avatar extends StatelessWidget {
  const _Avatar();

  @override
  Widget build(BuildContext context) {
    final path = ProfilePhoto.instance.filePath;
    final url = ProfilePhoto.instance.networkUrl;
    Widget child;
    if (path != null && path.startsWith('assets/') && !path.contains('figurine_headphones')) {
      child = Image.asset(path, fit: BoxFit.cover);
    } else if (path != null && !path.startsWith('assets/')) {
      child = Image.file(File(path), fit: BoxFit.cover);
    } else if (url != null) {
      child = Image.network(url, fit: BoxFit.cover);
    } else {
      child = Image.asset('assets/images/earn_orb_pearl.jpg', fit: BoxFit.cover);
    }
    return ClipOval(child: SizedBox(width: 40, height: 40, child: child));
  }
}
