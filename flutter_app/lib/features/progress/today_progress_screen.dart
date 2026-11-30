/// My progress — kept simple (Ribon, Nov 30), in the CliniQ layout he sent
/// and NowssB's black glass and white:
///
///  * a tall card with your own profile photo, its background taken out so
///    you stand on the card ([PhotoCutout]), your name and one line on
///    today, and an arrow to Profile;
///  * "Your progress today" with Start practice and Daily tasks;
///  * four boxes: Streak, Time today, Words today (lit in white) and Coins,
///    each with an arrow to its page.
///
/// Soft white neumorphism on the cards and round buttons. Every number is
/// real ([PracticeProgress], [ProgressCenter], [EconomyMirror]).
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/app_haptics.dart';
import '../../data/content.dart';
import '../../data/firebase.dart';
import '../../data/photo_cutout.dart';
import '../../data/practice_progress.dart';
import '../../screens/daily_tasks.dart';
import '../../screens/practice_player.dart';
import '../../shell/open_profile.dart';
import '../../widgets/page_shell.dart';
import '../../widgets/user_avatar.dart';
import '../coins/coins_screen.dart';
import '../economy/economy_api.dart';
import 'my_progress_kit.dart' show dayKey;
import 'progress_center.dart';
import 'progress_kit.dart';
import 'progress_sources.dart';

String goalMark(ProgressKind k) => switch (k) {
      ProgressKind.tasks => GoalMarks.tasks,
      ProgressKind.routine => GoalMarks.practice,
      ProgressKind.coins => GoalMarks.coins,
      ProgressKind.quest => GoalMarks.quest,
      ProgressKind.checkin => GoalMarks.checkin,
    };

const _muted = Color(0xA6FFFFFF);
const _ink = Color(0xFF0B0B0D);

/// Soft white neumorphism: a faint white light top-left, a deep shadow
/// bottom-right.
const List<BoxShadow> _neo = [
  BoxShadow(color: Color(0x1AFFFFFF), offset: Offset(-3, -3), blurRadius: 10),
  BoxShadow(color: Color(0xE6000000), offset: Offset(6, 8), blurRadius: 18),
];
const List<BoxShadow> _neoSm = [
  BoxShadow(color: Color(0x22FFFFFF), offset: Offset(-2, -2), blurRadius: 6),
  BoxShadow(color: Color(0xCC000000), offset: Offset(3, 4), blurRadius: 9),
];

class TodayProgressScreen extends StatefulWidget {
  const TodayProgressScreen({super.key, this.center});
  final ProgressCenter? center;

  static Future<void> open(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const TodayProgressScreen()));

  @override
  State<TodayProgressScreen> createState() => _TodayProgressScreenState();
}

class _TodayProgressScreenState extends State<TodayProgressScreen> {
  @override
  void initState() {
    super.initState();
    ProgressSources.instance.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return PageShell(
      eyebrow: '',
      title: 'My progress',
      film: '',
      background: const ProgressBlackBackdrop(),
      onBack: () => Navigator.of(context).maybePop(),
      actions: [
        NeoRoundButton(
          key: const ValueKey('progress-how'),
          icon: Icons.question_mark_rounded,
          label: 'How this page works',
          onTap: () => showProgressHowItWorks(context),
        ),
        const SizedBox(width: 8),
        const DecoratedBox(
          decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: _neoSm),
          child: UserAvatar(size: 40, border: Border.fromBorderSide(BorderSide(color: Color(0x40FFFFFF), width: 1.2))),
        ),
      ],
      slivers: [
        SliverPadding(
          padding: EdgeInsets.only(bottom: 40 + bottom),
          sliver: SliverToBoxAdapter(child: TodayProgressBody(center: widget.center)),
        ),
      ],
    );
  }
}

/// Plain black with a soft white light near the top.
class ProgressBlackBackdrop extends StatelessWidget {
  const ProgressBlackBackdrop({super.key});
  @override
  Widget build(BuildContext context) => const DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.75),
            radius: 1.1,
            colors: [Color(0xFF1E1E21), Color(0xFF0A0A0B), Color(0xFF000000)],
            stops: [0, 0.55, 1],
          ),
        ),
      );
}

/// "How this page works", in plain words. Closes on an outside tap, a
/// swipe down and back.
Future<void> showProgressHowItWorks(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      isDismissible: true,
      enableDrag: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0x99000000),
      builder: (context) {
        final bottom = MediaQuery.paddingOf(context).bottom;
        const rows = [
          ('Your photo', 'Your Profile photo, with the background taken out. Tap the arrow to open Profile and change it.'),
          ('Streak', 'Days in a row you finished at least one word.'),
          ('Time today', 'Minutes you spent practising in the player today.'),
          ('Words today', 'Words you finished today. Finish 3 to complete today\u2019s practice.'),
          ('Coins', 'Your NowssB coins. Tap the arrow to see how to earn and spend them.'),
        ];
        return ClipRRect(
          key: const ValueKey('progress-how-sheet'),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 24, sigmaY: 24),
            child: Container(
              padding: EdgeInsets.fromLTRB(22, 10, 22, 22 + bottom),
              decoration: const BoxDecoration(
                color: Color(0xE60E0E10),
                border: Border(top: BorderSide(color: Color(0x33FFFFFF))),
              ),
              child: SingleChildScrollView(
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: const Color(0x66FFFFFF), borderRadius: BorderRadius.circular(2)))),
                  const SizedBox(height: 16),
                  const Text('How this page works', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  const Text('Your day at a glance. The numbers fill in by themselves as you practise.', style: TextStyle(color: _muted, fontSize: 13, height: 1.4)),
                  const SizedBox(height: 10),
                  for (final r in rows)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(r.$1, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 3),
                        Text(r.$2, style: const TextStyle(color: _muted, fontSize: 13, height: 1.4)),
                      ]),
                    ),
                ]),
              ),
            ),
          ),
        );
      },
    );

/// The page content (split out so tests can render it without the shell).
class TodayProgressBody extends StatefulWidget {
  const TodayProgressBody({super.key, this.center, this.clock});
  final ProgressCenter? center;

  /// Tests: a fixed "now".
  final DateTime Function()? clock;

  @override
  State<TodayProgressBody> createState() => _TodayProgressBodyState();
}

class _TodayProgressBodyState extends State<TodayProgressBody> {
  DateTime get _now => (widget.clock ?? DateTime.now)();
  String _name = 'Practitioner';

  @override
  void initState() {
    super.initState();
    ProfilePhoto.instance.refresh();
    _loadName();
  }

  Future<void> _loadName() async {
    String? name;
    try {
      final p = await SharedPreferences.getInstance();
      name = p.getString('nowssb_name')?.trim();
    } catch (_) {}
    if (name == null || name.isEmpty) {
      try {
        name = NwsbFirebase.ready ? FirebaseAuth.instance.currentUser?.displayName?.trim() : null;
      } catch (_) {}
    }
    if (mounted && name != null && name.isNotEmpty) setState(() => _name = name!);
  }

  Future<void> _startSession() async {
    final nav = Navigator.of(context);
    final lib = ContentStore.instance.library;
    if (lib.isEmpty) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(const SnackBar(content: Text('Pick a few words for your routine first.')));
      ProgressRoutes.goTab(context, 1);
      return;
    }
    // Start on the first word not finished today, so a session moves on.
    final today = dayKey(_now);
    final doneToday = {
      for (final s in PracticeProgress.instance.sessionsSnapshot)
        if (s['date'] == today) '${s['word']}',
    };
    final at = lib.indexWhere((w) => !doneToday.contains(w.word));
    final i = at < 0 ? 0 : at;
    await nav.push(MaterialPageRoute<void>(builder: (_) => PracticePlayerScreen(words: [...lib.skip(i), ...lib.take(i)], title: 'Practice')));
    await ProgressSources.instance.refresh();
  }

  void _open(Widget page) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final c = widget.center ?? ProgressCenter.instance;
    return ListenableBuilder(
      listenable: Listenable.merge([c, PracticeProgress.instance, EconomyMirror.instance, ProfilePhoto.instance]),
      builder: (context, _) {
        final pp = PracticeProgress.instance;
        final items = c.items;
        final done = items.where((e) => e.complete).length;
        final today = dayKey(_now);
        var seconds = 0;
        var words = 0;
        for (final s in pp.sessionsSnapshot) {
          if (s['date'] != today) continue;
          words++;
          final d = s['durationSec'];
          if (d is num && d > 0) seconds += d.round();
        }
        final minutes = (seconds / 60).round();
        final streak = pp.streak;
        const goal = PracticeProgress.dailyPracticeGoal;
        final m = EconomyMirror.instance;
        final signedIn = m.uid != null;

        final status = done == items.length
            ? 'All ${items.length} done today'
            : '$done of ${items.length} done today';

        final hero = ProgressHeroCard(
          name: _name,
          status: status,
          onOpen: () => openUserProfile(context),
        );

        final heading = Row(children: [
          const Expanded(
            child: Text('Your progress today',
                key: ValueKey('progress-heading'),
                style: TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w800, height: 1.2)),
          ),
          const SizedBox(width: 10),
          NeoRoundButton(
            key: const ValueKey('progress-start'),
            icon: Icons.play_arrow_rounded,
            label: 'Start practice',
            onTap: _startSession,
          ),
          const SizedBox(width: 10),
          NeoRoundButton(
            key: const ValueKey('progress-tasks'),
            icon: Icons.checklist_rounded,
            label: 'Daily tasks',
            onTap: () => _open(const DailyTasksPage()),
          ),
        ]);

        final grid = Column(children: [
          IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(
                child: ProgressStatTile(
                  key: const ValueKey('progress-tile-streak'),
                  title: 'Streak',
                  value: '$streak',
                  caption: streak == 1 ? 'day in a row' : 'days in a row',
                  onTap: () => ProgressRoutes.goTab(context, 1),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ProgressStatTile(
                  key: const ValueKey('progress-tile-time'),
                  title: 'Time today',
                  value: '${minutes}m',
                  caption: 'of practice',
                  onTap: _startSession,
                ),
              ),
            ]),
          ),
          const SizedBox(height: 12),
          IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(
                child: ProgressStatTile(
                  key: const ValueKey('progress-tile-words'),
                  title: 'Words today',
                  value: '$words/$goal',
                  caption: words >= goal ? 'today\u2019s practice done' : 'finish $goal a day',
                  lit: true,
                  onTap: () => ProgressRoutes.goTab(context, 1),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ProgressStatTile(
                  key: const ValueKey('progress-tile-coins'),
                  title: 'Coins',
                  value: '${m.coins}',
                  caption: signedIn ? 'your balance' : 'sign in to collect',
                  coin: true,
                  onTap: () => _open(const CoinsScreen()),
                ),
              ),
            ]),
          ),
        ]);

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            hero,
            const SizedBox(height: 26),
            heading,
            const SizedBox(height: 16),
            grid,
          ]),
        );
      },
    );
  }
}

/// The tall photo card: you, cut out, standing on soft tinted glass.
class ProgressHeroCard extends StatelessWidget {
  const ProgressHeroCard({super.key, required this.name, required this.status, required this.onOpen});
  final String name;
  final String status;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(32);
    return LayoutBuilder(builder: (context, box) {
      final h = (box.maxWidth * 1.08).clamp(320.0, 470.0);
      return Container(
        key: const ValueKey('progress-hero'),
        height: h,
        decoration: BoxDecoration(borderRadius: r, boxShadow: _neo),
        child: ClipRRect(
          borderRadius: r,
          child: Stack(fit: StackFit.expand, children: [
            // Single soft tone, lit from the top.
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF3A3A3E), Color(0xFF232326), Color(0xFF141416)],
                ),
              ),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0, -0.15),
                  radius: 0.75,
                  colors: [Color(0x38FFFFFF), Color(0x00FFFFFF)],
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: h * 0.07,
              bottom: 0,
              child: const ProgressCutoutPhoto(),
            ),
            DecoratedBox(
              decoration: BoxDecoration(borderRadius: r, border: Border.all(color: const Color(0x2EFFFFFF))),
            ),
            Positioned(
              left: 16,
              top: 16,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0x33000000),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: const Color(0x33FFFFFF)),
                ),
                child: const Text('Today', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
              ),
            ),
            Positioned(
              left: 10,
              right: 10,
              bottom: 10,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: BackdropFilter(
                  filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(16, 12, 10, 12),
                    decoration: BoxDecoration(
                      color: const Color(0x59101012),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: const Color(0x2EFFFFFF)),
                    ),
                    child: Row(children: [
                      Expanded(
                        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(name,
                              key: const ValueKey('progress-name'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800, height: 1.2)),
                          const SizedBox(height: 3),
                          Text(status,
                              key: const ValueKey('progress-status'),
                              maxLines: 2,
                              style: const TextStyle(color: Color(0xCCFFFFFF), fontSize: 12.5, fontWeight: FontWeight.w600, height: 1.3)),
                        ]),
                      ),
                      const SizedBox(width: 10),
                      NeoRoundButton(
                        key: const ValueKey('progress-open-profile'),
                        icon: Icons.arrow_outward_rounded,
                        label: 'Open Profile',
                        size: 46,
                        dark: true,
                        onTap: onOpen,
                      ),
                    ]),
                  ),
                ),
              ),
            ),
          ]),
        ),
      );
    });
  }
}

/// The profile photo with its background removed; while it is being cut, or
/// when it cannot be, the photo sits in a soft round fade.
class ProgressCutoutPhoto extends StatefulWidget {
  const ProgressCutoutPhoto({super.key});
  @override
  State<ProgressCutoutPhoto> createState() => _ProgressCutoutPhotoState();
}

class _ProgressCutoutPhotoState extends State<ProgressCutoutPhoto> {
  CutoutSource? _source;
  String? _cut;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    ProfilePhoto.instance.addListener(_sync);
    _sync();
  }

  @override
  void dispose() {
    ProfilePhoto.instance.removeListener(_sync);
    super.dispose();
  }

  bool _same(CutoutSource? a, CutoutSource b) => switch ((a, b)) {
        (CutoutDefault(), CutoutDefault()) => true,
        (CutoutPhoto(filePath: final p1, url: final u1), CutoutPhoto(filePath: final p2, url: final u2)) => p1 == p2 && u1 == u2,
        _ => false,
      };

  void _sync() {
    final s = currentCutoutSource();
    if (_same(_source, s)) return;
    setState(() {
      _source = s;
      _cut = null;
      _failed = false;
    });
    if (s is CutoutPhoto) {
      PhotoCutout.instance.cutout(filePath: s.filePath, url: s.url).then((path) {
        if (!mounted || !_same(_source, s)) return;
        setState(() {
          _cut = path;
          _failed = path == null;
        });
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _source;
    if (s == null || s is CutoutDefault) {
      return Image.asset(
        kDefaultAvatarCutAsset,
        key: const ValueKey('progress-cutout-default'),
        fit: BoxFit.contain,
        alignment: Alignment.bottomCenter,
        errorBuilder: (_, __, ___) => _fade(const AssetImage(kDefaultAvatarAsset)),
      );
    }
    final p = s as CutoutPhoto;
    final cut = _cut;
    if (cut != null) {
      return Image.file(
        File(cut),
        key: const ValueKey('progress-cutout-photo'),
        fit: BoxFit.contain,
        alignment: Alignment.bottomCenter,
        errorBuilder: (_, __, ___) => _fade(_original(p)),
      );
    }
    return KeyedSubtree(
      key: ValueKey(_failed ? 'progress-cutout-fade' : 'progress-cutout-wait'),
      child: _fade(_original(p)),
    );
  }

  ImageProvider _original(CutoutPhoto p) {
    final f = p.filePath;
    if (f != null) return f.startsWith('assets/') ? AssetImage(f) : FileImage(File(f)) as ImageProvider;
    return NetworkImage(p.url!);
  }

  /// Fallback: the photo in a soft circle that fades into the card.
  Widget _fade(ImageProvider image) => Align(
        alignment: const Alignment(0, -0.25),
        child: FractionallySizedBox(
          widthFactor: 0.78,
          child: AspectRatio(
            aspectRatio: 1,
            child: ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (rect) => const RadialGradient(
                colors: [Colors.white, Colors.white, Color(0x00FFFFFF)],
                stops: [0, 0.62, 1],
              ).createShader(rect),
              child: ClipOval(child: Image(image: image, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Image.asset(kDefaultAvatarAsset, fit: BoxFit.cover))),
            ),
          ),
        ),
      );
}

/// One of the four boxes: title top-left, value + caption bottom-left, a
/// round arrow bottom-right. [lit] is the white one.
class ProgressStatTile extends StatelessWidget {
  const ProgressStatTile({
    super.key,
    required this.title,
    required this.value,
    required this.caption,
    required this.onTap,
    this.lit = false,
    this.coin = false,
  });
  final String title;
  final String value;
  final String caption;
  final VoidCallback onTap;
  final bool lit;
  final bool coin;

  @override
  Widget build(BuildContext context) {
    final fg = lit ? _ink : Colors.white;
    final sub = lit ? const Color(0x990B0B0D) : _muted;
    return Semantics(
      button: true,
      label: '$title, $value $caption',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          AppHaptics.light();
          onTap();
        },
        child: Container(
          constraints: const BoxConstraints(minHeight: 140),
          padding: const EdgeInsets.fromLTRB(16, 16, 12, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            gradient: lit
                ? const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFFFFFFF), Color(0xFFE4E4E7)])
                : const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF242427), Color(0xFF121214)]),
            border: Border.all(color: lit ? const Color(0xFFFFFFFF) : const Color(0x24FFFFFF)),
            boxShadow: _neo,
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                child: Text(title, maxLines: 2, style: TextStyle(color: fg, fontSize: 14.5, fontWeight: FontWeight.w700, height: 1.2)),
              ),
              if (coin) ...[
                const SizedBox(width: 6),
                Image.asset('assets/icons/nwsb-coin.webp', width: 22, height: 22),
              ],
            ]),
            const SizedBox(height: 18),
            const Spacer(),
            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(value, maxLines: 1, style: TextStyle(color: fg, fontSize: 30, fontWeight: FontWeight.w800, height: 1.05)),
                  ),
                  const SizedBox(height: 2),
                  Text(caption, maxLines: 3, style: TextStyle(color: sub, fontSize: 11.5, fontWeight: FontWeight.w600, height: 1.25)),
                ]),
              ),
              const SizedBox(width: 6),
              IgnorePointer(
                child: NeoRoundButton(icon: Icons.arrow_outward_rounded, label: title, size: 36, dark: lit, onTap: () {}),
              ),
            ]),
          ]),
        ),
      ),
    );
  }
}

/// Round button with the soft white neumorphic light. [dark] is a black disc
/// with a white arrow (on white or on frosted glass).
class NeoRoundButton extends StatefulWidget {
  const NeoRoundButton({super.key, required this.icon, required this.label, required this.onTap, this.size = 42, this.dark = false});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final double size;
  final bool dark;

  @override
  State<NeoRoundButton> createState() => _NeoRoundButtonState();
}

class _NeoRoundButtonState extends State<NeoRoundButton> {
  var _down = false;
  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return Semantics(
      button: true,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _set(true),
        onTapCancel: () => _set(false),
        onTapUp: (_) => _set(false),
        onTap: () {
          AppHaptics.light();
          widget.onTap();
        },
        child: AnimatedScale(
          scale: _down ? 0.92 : 1,
          duration: const Duration(milliseconds: 110),
          child: Container(
            width: s,
            height: s,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: widget.dark
                  ? const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF2A2A2D), Color(0xFF050506)])
                  : const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF2E2E31), Color(0xFF151517)]),
              border: Border.all(color: const Color(0x33FFFFFF)),
              boxShadow: _neoSm,
            ),
            child: Icon(widget.icon, size: s * 0.46, color: Colors.white),
          ),
        ),
      ),
    );
  }
}
