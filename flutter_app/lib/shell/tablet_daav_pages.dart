/// Tablet pages laid out from Instagram DaAvTqiDEq5 (slide 7 is the full
/// landscape dashboard): light dotted canvas, large thin greeting, dotted
/// figures, two soft gradient feature cards, a right-hand stack of pale
/// cards, and a bottom row of small white cards.
///
/// Content is NowssB practice data only: words, routines, streak, library,
/// store and profile. No health or benefit claims.
library;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/app_haptics.dart';
import '../data/content.dart';
import '../data/models.dart';
import '../data/playback_session.dart';
import '../data/practice_progress.dart';
import '../screens/app_settings.dart';
import '../screens/my_routine.dart';
import '../screens/practice_player.dart';
import '../screens/weather/weather_screen.dart';
import '../screens/word_detail.dart';
import '../widgets/user_avatar.dart';
import 'nav_shell.dart';
import 'tablet_dashboard.dart' show DotMatrixText;

const _ink = Color(0xFF1C1D21);
const _muted = Color(0xFF8B8E96);
const _card = Color(0xF2F7F8F9);
const _lime = Color(0xFFD6F25C);

class TabletDaavPages extends StatefulWidget {
  const TabletDaavPages({super.key, required this.tab});
  final int tab;

  @override
  State<TabletDaavPages> createState() => _TabletDaavPagesState();
}

class _TabletDaavPagesState extends State<TabletDaavPages> {
  String _name = 'Practitioner';

  @override
  void initState() {
    super.initState();
    ContentStore.instance.addListener(_tick);
    PracticeProgress.instance.addListener(_tick);
    PlaybackSession.instance.addListener(_tick);
    _loadName();
  }

  @override
  void dispose() {
    ContentStore.instance.removeListener(_tick);
    PracticeProgress.instance.removeListener(_tick);
    PlaybackSession.instance.removeListener(_tick);
    super.dispose();
  }

  void _tick() {
    if (mounted) setState(() {});
  }

  Future<void> _loadName() async {
    final p = await SharedPreferences.getInstance();
    final n = p.getString('nowssb_name')?.trim() ?? '';
    if (!mounted || n.isEmpty) return;
    setState(() => _name = n.split(' ').first);
  }

  List<Word> get _words => ContentStore.instance.library;

  void _push(Widget page) {
    AppHaptics.selection();
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  void _openWord(Word w) => _push(WordDetail(word: w));

  void _play(List<Word> words, String title) {
    if (words.isEmpty) {
      NavScope.goTo(context, 1);
      return;
    }
    _push(PracticePlayerScreen(words: words, title: title, showIntro: false));
  }

  List<Word> _slot(String slot) {
    final all = _words;
    final hit = all.where((w) => w.time == slot || w.time == 'any').toList();
    return hit.isEmpty ? all : hit;
  }

  @override
  Widget build(BuildContext context) {
    final body = switch (widget.tab) {
      1 => _practice(),
      2 => _library(),
      3 => _store(),
      4 => _profile(),
      _ => _home(),
    };
    return Material(
      color: Colors.transparent,
      child: body,
    );
  }

  Widget _home() {
    final words = _words;
    final progress = PracticeProgress.instance;
    final streak = progress.streak;
    final sessions = progress.totalSessions;
    final minutes = progress.totalMinutes;
    final featured = words.take(6).toList();
    final current = PlaybackSession.instance.word ?? (words.isEmpty ? null : words.first);

    return LayoutBuilder(builder: (context, c) {
      final wide = c.maxWidth >= 780;
      return SingleChildScrollView(
        key: const ValueKey('tablet-daav-home'),
        padding: const EdgeInsets.fromLTRB(22, 8, 22, 96),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const UserAvatar(size: 42, openProfile: true),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Hello, $_name',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontFamily: 'DM Sans', 
                              color: _muted, fontSize: 14, fontWeight: FontWeight.w500)),
                      const SizedBox(height: 2),
                      Text(_name == 'Practitioner' ? 'Your practice' : _name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontFamily: 'DM Sans', 
                              color: _ink,
                              fontSize: 40,
                              height: 1.05,
                              fontWeight: FontWeight.w300,
                              letterSpacing: -0.8)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _StatRow(items: [
              _StatItem('$streak', 'Day streak', lime: true),
              _StatItem('${words.length}', 'Words'),
              _StatItem('$sessions', 'Sessions'),
              _StatItem('$minutes', 'Minutes'),
            ]),
            const SizedBox(height: 14),
            _DaypartStrip(
              onSlot: (slot, label) => _play(_slot(slot), label),
            ),
            const SizedBox(height: 16),
            if (wide)
              SizedBox(
                height: 248,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      flex: 5,
                      child: _GradientFeature(
                        key: const ValueKey('tablet-daav-streak-card'),
                        eyebrow: 'Your streak',
                        value: '$streak',
                        caption: streak == 1 ? '1 day' : '$streak days',
                        colors: const [Color(0xFFF3C98A), Color(0xFF7ED08A), Color(0xFF2F9E62)],
                        onTap: () => NavScope.goTo(context, 1),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 5,
                      child: _GradientFeature(
                        key: const ValueKey('tablet-daav-session-card'),
                        eyebrow: current?.word ?? 'Today',
                        value: '${_slot('morning').length}',
                        caption: 'Words for this practice',
                        colors: const [Color(0xFFD5DCE6), Color(0xFFF0C27A), Color(0xFFE07A45)],
                        onTap: () => _play(
                          current == null ? words.take(8).toList() : [current, ...words.take(6)],
                          current?.word ?? 'Practice',
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 4,
                      child: Column(
                        children: [
                          Expanded(
                            child: _PaleActionCard(
                              title: 'My routine',
                              subtitle: 'Morning, afternoon, evening, night',
                              action: Icons.add_rounded,
                              onTap: () => _push(const MyRoutineScreen()),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Expanded(
                            child: _PaleActionCard(
                              title: 'Weather routine',
                              subtitle: 'Routine and words for today',
                              action: Icons.chevron_right_rounded,
                              tint: const Color(0xFFFFD6E4),
                              onTap: () => _push(const WeatherScreen()),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              )
            else ...[
              SizedBox(
                height: 210,
                child: Row(children: [
                  Expanded(
                    child: _GradientFeature(
                      key: const ValueKey('tablet-daav-streak-card'),
                      eyebrow: 'Your streak',
                      value: '$streak',
                      caption: streak == 1 ? '1 day' : '$streak days',
                      colors: const [Color(0xFFF3C98A), Color(0xFF7ED08A), Color(0xFF2F9E62)],
                      onTap: () => NavScope.goTo(context, 1),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _GradientFeature(
                      key: const ValueKey('tablet-daav-session-card'),
                      eyebrow: current?.word ?? 'Today',
                      value: '${_slot('morning').length}',
                      caption: 'Words for this practice',
                      colors: const [Color(0xFFD5DCE6), Color(0xFFF0C27A), Color(0xFFE07A45)],
                      onTap: () => _play(words.take(8).toList(), 'Practice'),
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 120,
                child: Row(children: [
                  Expanded(
                    child: _PaleActionCard(
                      title: 'My routine',
                      subtitle: 'Set your practice times',
                      action: Icons.add_rounded,
                      onTap: () => _push(const MyRoutineScreen()),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _PaleActionCard(
                      title: 'Weather routine',
                      subtitle: 'Routine and words for today',
                      action: Icons.chevron_right_rounded,
                      tint: const Color(0xFFFFD6E4),
                      onTap: () => _push(const WeatherScreen()),
                    ),
                  ),
                ]),
              ),
            ],
            const SizedBox(height: 22),
            _SectionHead(
              title: 'Your words',
              subtitle: 'From your NowssB library',
              onSeeAll: () => NavScope.goTo(context, 2),
            ),
            const SizedBox(height: 10),
            _WordCardRow(words: featured, onOpen: _openWord),
          ],
        ),
      );
    });
  }

  Widget _practice() {
    const slots = [
      ('morning', 'Morning', 'Morning Ritual'),
      ('afternoon', 'Afternoon', 'Afternoon Ritual'),
      ('evening', 'Evening', 'Evening Ritual'),
      ('night', 'Night', 'Night Ritual'),
    ];
    return LayoutBuilder(builder: (context, c) {
      final cols = c.maxWidth >= 860 ? 4 : 2;
      return SingleChildScrollView(
        key: const ValueKey('tablet-daav-practice'),
        padding: const EdgeInsets.fromLTRB(22, 8, 22, 96),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              const UserAvatar(size: 42),
              const SizedBox(width: 12),
              Expanded(
                child: Text('Hello, $_name',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontFamily: 'DM Sans', color: _muted, fontSize: 14)),
              ),
            ]),
            const SizedBox(height: 6),
            const Text('Your Practice Plan',
                style: TextStyle(fontFamily: 'DM Sans', 
                    color: _ink,
                    fontSize: 40,
                    height: 1.05,
                    fontWeight: FontWeight.w300,
                    letterSpacing: -0.8)),
            const SizedBox(height: 16),
            GridView.count(
              crossAxisCount: cols,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: cols == 4 ? 1.15 : 1.7,
              children: [
                for (final s in slots)
                  _SlotCard(
                    label: s.$2,
                    count: _slot(s.$1).length,
                    words: _slot(s.$1),
                    onTap: () => _play(_slot(s.$1), s.$3),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            _SectionHead(
              title: 'Rituals',
              subtitle: 'Start a session from the words for that time',
              onSeeAll: () => _push(const MyRoutineScreen()),
            ),
            const SizedBox(height: 10),
            LayoutBuilder(builder: (context, box) {
              final two = box.maxWidth >= 720;
              final cards = [
                for (final s in slots)
                  _RitualCard(
                    title: s.$3,
                    words: _slot(s.$1).length,
                    onTap: () => _play(_slot(s.$1), s.$3),
                  ),
              ];
              if (!two) {
                return Column(children: [
                  for (final card in cards) ...[card, const SizedBox(height: 10)],
                ]);
              }
              return Column(children: [
                for (var i = 0; i < cards.length; i += 2) ...[
                  if (i > 0) const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: cards[i]),
                      const SizedBox(width: 12),
                      Expanded(child: i + 1 < cards.length ? cards[i + 1] : const SizedBox()),
                    ],
                  ),
                ],
              ]);
            }),
            const SizedBox(height: 18),
            _SectionHead(
              title: 'Your words',
              subtitle: 'Open a word to practise it',
              onSeeAll: () => NavScope.goTo(context, 2),
            ),
            const SizedBox(height: 10),
            _WordCardRow(words: _words.take(6).toList(), onOpen: _openWord),
          ],
        ),
      );
    });
  }

  Widget _library() {
    final words = _words;
    return LayoutBuilder(builder: (context, c) {
      final cols = c.maxWidth >= 980 ? 4 : c.maxWidth >= 680 ? 3 : 2;
      return CustomScrollView(
        key: const ValueKey('tablet-daav-library'),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(22, 8, 22, 8),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Library',
                      style: TextStyle(fontFamily: 'DM Sans', 
                          color: _ink,
                          fontSize: 40,
                          height: 1.05,
                          fontWeight: FontWeight.w300,
                          letterSpacing: -0.8)),
                  const SizedBox(height: 6),
                  Text('${words.length} words in your library',
                      style: const TextStyle(fontFamily: 'DM Sans', color: _muted, fontSize: 14)),
                  const SizedBox(height: 14),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 96),
            sliver: SliverGrid(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: cols,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.92,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, i) => _WordTile(word: words[i], index: i, onTap: () => _openWord(words[i])),
                childCount: words.length,
              ),
            ),
          ),
        ],
      );
    });
  }

  Widget _store() {
    final words = _words;
    return LayoutBuilder(builder: (context, c) {
      final cols = c.maxWidth >= 980 ? 4 : c.maxWidth >= 680 ? 3 : 2;
      return CustomScrollView(
        key: const ValueKey('tablet-daav-store'),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(22, 8, 22, 8),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Store',
                      style: TextStyle(fontFamily: 'DM Sans', 
                          color: _ink,
                          fontSize: 40,
                          height: 1.05,
                          fontWeight: FontWeight.w300,
                          letterSpacing: -0.8)),
                  const SizedBox(height: 6),
                  const Text('Words from the NowssB Store',
                      style: TextStyle(fontFamily: 'DM Sans', color: _muted, fontSize: 14)),
                  const SizedBox(height: 14),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 96),
            sliver: SliverGrid(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: cols,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.78,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, i) {
                  final w = words[i];
                  return _StoreTile(word: w, index: i, onTap: () => _openWord(w));
                },
                childCount: words.length,
              ),
            ),
          ),
        ],
      );
    });
  }

  Widget _profile() {
    final progress = PracticeProgress.instance;
    return SingleChildScrollView(
      key: const ValueKey('tablet-daav-profile'),
      padding: const EdgeInsets.fromLTRB(22, 8, 22, 96),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            const UserAvatar(size: 64, openProfile: true),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Hello, $_name',
                      style: const TextStyle(fontFamily: 'DM Sans', color: _muted, fontSize: 14)),
                  Text(_name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontFamily: 'DM Sans', 
                          color: _ink,
                          fontSize: 40,
                          height: 1.05,
                          fontWeight: FontWeight.w300,
                          letterSpacing: -0.8)),
                ],
              ),
            ),
          ]),
          const SizedBox(height: 16),
          _StatRow(items: [
            _StatItem('${progress.streak}', 'Day streak', lime: true),
            _StatItem('${_words.length}', 'Words'),
            _StatItem('${progress.totalSessions}', 'Sessions'),
            _StatItem('${progress.totalMinutes}', 'Minutes'),
          ]),
          const SizedBox(height: 16),
          LayoutBuilder(builder: (context, c) {
            final two = c.maxWidth >= 700;
            final tiles = [
              _PaleActionCard(
                title: 'My routine',
                subtitle: 'Your practice times',
                action: Icons.chevron_right_rounded,
                onTap: () => _push(const MyRoutineScreen()),
              ),
              _PaleActionCard(
                title: 'Weather',
                subtitle: 'Routine and words for today',
                action: Icons.chevron_right_rounded,
                tint: const Color(0xFFFFD6E4),
                onTap: () => _push(const WeatherScreen()),
              ),
              _PaleActionCard(
                title: 'Library',
                subtitle: 'Every word in your library',
                action: Icons.chevron_right_rounded,
                onTap: () => NavScope.goTo(context, 2),
              ),
              _PaleActionCard(
                title: 'Settings',
                subtitle: 'Account and app settings',
                action: Icons.chevron_right_rounded,
                onTap: () => _push(const AppSettingsScreen()),
              ),
            ];
            if (!two) {
              return Column(children: [
                for (final t in tiles) ...[SizedBox(height: 118, child: t), const SizedBox(height: 10)],
              ]);
            }
            return Column(children: [
              SizedBox(
                height: 128,
                child: Row(children: [
                  Expanded(child: tiles[0]),
                  const SizedBox(width: 12),
                  Expanded(child: tiles[1]),
                ]),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 128,
                child: Row(children: [
                  Expanded(child: tiles[2]),
                  const SizedBox(width: 12),
                  Expanded(child: tiles[3]),
                ]),
              ),
            ]);
          }),
        ],
      ),
    );
  }
}

class _StatItem {
  const _StatItem(this.value, this.label, {this.lime = false});
  final String value;
  final String label;
  final bool lime;
}

class _StatRow extends StatelessWidget {
  const _StatRow({required this.items});
  final List<_StatItem> items;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 14,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (var i = 0; i < items.length; i++)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              DotMatrixText(
                items[i].value,
                dotSize: 3.1,
                spacing: 1.5,
                color: const Color(0xFF2A2C31),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: items[i].lime ? _lime : const Color(0x66FFFFFF),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  items[i].label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontFamily: 'DM Sans', 
                      color: _ink, fontSize: 11, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
      ],
    );
  }
}

class _DaypartStrip extends StatelessWidget {
  const _DaypartStrip({required this.onSlot});
  final void Function(String slot, String label) onSlot;

  @override
  Widget build(BuildContext context) {
    const slots = [
      ('morning', 'Morning'),
      ('afternoon', 'Afternoon'),
      ('evening', 'Evening'),
      ('night', 'Night'),
    ];
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      decoration: BoxDecoration(
        color: const Color(0x66FFFFFF),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Row(
        children: [
          for (final s in slots)
            Expanded(
              child: InkWell(
                onTap: () => onSlot(s.$1, s.$2),
                borderRadius: BorderRadius.circular(18),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: s.$1 == 'morning' ? _lime : const Color(0xFFB7BBC3),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(s.$2,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontFamily: 'DM Sans', color: _ink, fontSize: 12, fontWeight: FontWeight.w500)),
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

class _GradientFeature extends StatelessWidget {
  const _GradientFeature({
    super.key,
    required this.eyebrow,
    required this.value,
    required this.caption,
    required this.colors,
    required this.onTap,
  });

  final String eyebrow;
  final String value;
  final String caption;
  final List<Color> colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: colors,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(eyebrow,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.right,
                    style: const TextStyle(fontFamily: 'DM Sans', 
                        color: Color(0xE6FFFFFF),
                        fontSize: 14,
                        fontWeight: FontWeight.w500)),
                const Spacer(),
                Align(
                  alignment: Alignment.centerRight,
                  child: DotMatrixText(value, dotSize: 5.2, spacing: 2.4, color: Colors.white),
                ),
                const SizedBox(height: 8),
                Text(caption,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.right,
                    style: const TextStyle(fontFamily: 'DM Sans', color: Colors.white, fontSize: 13)),
                const Spacer(),
                const _DotTrail(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DotTrail extends StatelessWidget {
  const _DotTrail();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 16,
      child: CustomPaint(painter: _TrailPainter()),
    );
  }
}

class _TrailPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0x66FFFFFF);
    final bright = Paint()..color = const Color(0xF2FFFFFF);
    const n = 28;
    for (var i = 0; i < n; i++) {
      final x = size.width * i / (n - 1);
      final p = i > n - 8 ? bright : paint;
      canvas.drawCircle(Offset(x, size.height * 0.35), 1.3, p);
      canvas.drawCircle(Offset(x, size.height * 0.7), 1.3, p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _PaleActionCard extends StatelessWidget {
  const _PaleActionCard({
    required this.title,
    required this.subtitle,
    required this.action,
    required this.onTap,
    this.tint,
  });

  final String title;
  final String subtitle;
  final IconData action;
  final VoidCallback onTap;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
        decoration: BoxDecoration(
          color: tint ?? _card,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: const Color(0xCCFFFFFF)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontFamily: 'DM Sans', 
                          color: _ink, fontSize: 16, fontWeight: FontWeight.w500)),
                ),
                Container(
                  width: 28,
                  height: 28,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(action, size: 16, color: _ink),
                ),
              ],
            ),
            const Spacer(),
            Text(subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontFamily: 'DM Sans', color: _muted, fontSize: 12, height: 1.25)),
          ],
        ),
      ),
    );
  }
}

class _SectionHead extends StatelessWidget {
  const _SectionHead({required this.title, required this.subtitle, required this.onSeeAll});
  final String title;
  final String subtitle;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: const TextStyle(fontFamily: 'DM Sans', 
                      color: _ink, fontSize: 26, fontWeight: FontWeight.w400, letterSpacing: -0.4)),
              Text(subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontFamily: 'DM Sans', color: _muted, fontSize: 13)),
            ],
          ),
        ),
        GestureDetector(
          onTap: onSeeAll,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Text('See All',
                style: TextStyle(fontFamily: 'DM Sans', color: _ink, fontSize: 12, fontWeight: FontWeight.w600)),
          ),
        ),
      ],
    );
  }
}

class _WordCardRow extends StatelessWidget {
  const _WordCardRow({required this.words, required this.onOpen});
  final List<Word> words;
  final void Function(Word) onOpen;

  @override
  Widget build(BuildContext context) {
    if (words.isEmpty) {
      return const Text('Your words are loading.', style: TextStyle(fontFamily: 'DM Sans', color: _muted));
    }
    return SizedBox(
      height: 168,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: words.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, i) => SizedBox(
          width: 148,
          child: _WordTile(word: words[i], index: i, onTap: () => onOpen(words[i])),
        ),
      ),
    );
  }
}

class _WordTile extends StatelessWidget {
  const _WordTile({required this.word, required this.index, required this.onTap});
  final Word word;
  final int index;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
        decoration: BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xE6FFFFFF)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(word.origin.isEmpty ? 'NowssB' : word.origin,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontFamily: 'DM Sans', color: _muted, fontSize: 11)),
            const SizedBox(height: 8),
            Expanded(
              child: Center(
                child: ClipOval(
                  child: SizedBox(
                    width: 64,
                    height: 64,
                    child: _WordArt(playerCoverArtFor(word, index)),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(word.word,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontFamily: 'DM Sans', 
                    color: _ink, fontSize: 18, fontWeight: FontWeight.w400)),
            Text(word.meaning,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontFamily: 'DM Sans', color: _muted, fontSize: 11)),
          ],
        ),
      ),
    );
  }
}

class _StoreTile extends StatelessWidget {
  const _StoreTile({required this.word, required this.index, required this.onTap});
  final Word word;
  final int index;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final price = word.price;
    final label = price == 0 ? 'Included' : '₹$price';
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
        decoration: BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xE6FFFFFF)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _lime,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text('NowssB',
                    style: TextStyle(fontFamily: 'DM Sans', color: _ink, fontSize: 10, fontWeight: FontWeight.w700)),
              ),
            ),
            Expanded(
              child: Center(
                child: ClipOval(
                  child: SizedBox(
                    width: 72,
                    height: 72,
                    child: _WordArt(playerCoverArtFor(word, index)),
                  ),
                ),
              ),
            ),
            Text(word.word,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontFamily: 'DM Sans', color: _ink, fontSize: 18, fontWeight: FontWeight.w400)),
            const SizedBox(height: 2),
            Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontFamily: 'DM Sans', color: _ink, fontSize: 14, fontWeight: FontWeight.w500)),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 7),
              decoration: BoxDecoration(
                color: const Color(0xFF1C1D21),
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: const Text('Buy',
                  style: TextStyle(fontFamily: 'DM Sans', color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      ),
    );
  }
}

class _SlotCard extends StatelessWidget {
  const _SlotCard({
    required this.label,
    required this.count,
    required this.words,
    required this.onTap,
  });
  final String label;
  final int count;
  final List<Word> words;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final art = words.isEmpty ? null : words.first;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: const Color(0xE6FFFFFF)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ClipOval(
              child: SizedBox(
                width: 54,
                height: 54,
                child: art == null
                    ? const ColoredBox(color: Color(0xFFE4E6EA))
                    : _WordArt(playerCoverArtFor(art, 0)),
              ),
            ),
            const SizedBox(height: 8),
            Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontFamily: 'DM Sans', color: _ink, fontSize: 14, fontWeight: FontWeight.w500)),
            Text('$count words',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontFamily: 'DM Sans', color: _muted, fontSize: 11)),
          ],
        ),
      ),
    );
  }
}

class _RitualCard extends StatelessWidget {
  const _RitualCard({required this.title, required this.words, required this.onTap});
  final String title;
  final int words;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        decoration: BoxDecoration(
          color: const Color(0xCCFFFFFF),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: const Color(0xE6FFFFFF)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontFamily: 'DM Sans', color: _ink, fontSize: 22, fontWeight: FontWeight.w400)),
            const SizedBox(height: 4),
            const Text('Listen to your words and say them back.',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontFamily: 'DM Sans', color: _muted, fontSize: 13)),
            const SizedBox(height: 12),
            Row(
              children: [
                DotMatrixText('$words', dotSize: 3.2, spacing: 1.5, color: _ink),
                const SizedBox(width: 8),
                const Text('Words', style: TextStyle(fontFamily: 'DM Sans', color: _muted, fontSize: 12)),
                const Spacer(),
                Container(
                  width: 36,
                  height: 36,
                  decoration: const BoxDecoration(color: Color(0xFF1C1D21), shape: BoxShape.circle),
                  child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 20),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _WordArt extends StatelessWidget {
  const _WordArt(this.path);
  final String path;

  @override
  Widget build(BuildContext context) {
    if (path.isEmpty) return const ColoredBox(color: Color(0xFFE4E6EA));
    if (path.startsWith('http')) {
      return Image.network(path, fit: BoxFit.cover, alignment: Alignment.center,
          errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFFE4E6EA)));
    }
    return Image.asset(path, fit: BoxFit.cover, alignment: Alignment.center,
        errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFFE4E6EA)));
  }
}
