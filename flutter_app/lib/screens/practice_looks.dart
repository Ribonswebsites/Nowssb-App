/// Practice for the Simple (Normal #1) and NowssB Trending (Fashion #2)
/// looks. Each look has its own Practice page (Ribon, Dec 23: "this Page all
/// 4 have different"): Simple is a soft light page with white cards and the
/// coral accent of the Simple profile; Trending sits on a still dark picture
/// (no film) with an editorial two-line title, a numbered session and a
/// white Start strip. Ultra Simple is in ultra/ultra_tabs.dart and NowssB
/// Classic keeps the glass page in practice.dart.
library;

import 'package:flutter/material.dart';

import '../data/content.dart';
import '../data/models.dart';
import '../data/practice_progress.dart';
import '../shell/nav_shell.dart' show NavClearanceSpacer;
import 'practice.dart' show nwsbSlot;
import 'practice_player.dart';
import 'ultra/ultra_art.dart';
import 'word_detail.dart';

const _titles = {
  'morning': ('Morning', 'Ritual'),
  'afternoon': ('Afternoon', 'Session'),
  'evening': ('Evening', 'Practice'),
  'night': ('Night', 'Restoration'),
};

TextStyle _dm(double size, FontWeight w, {Color color = const Color(0xFF17171C), double? height, double? spacing}) =>
    // Family comes from the app theme (DM Sans), so offstage tabs never fetch fonts.
    TextStyle(fontSize: size, fontWeight: w, color: color, height: height, letterSpacing: spacing);

/// Shared session state for both pages.
mixin _Session<T extends StatefulWidget> on State<T> {
  var selected = 0;

  @override
  void initState() {
    super.initState();
    ContentStore.instance.addListener(_refresh);
    PracticeProgress.instance.addListener(_refresh);
  }

  @override
  void dispose() {
    ContentStore.instance.removeListener(_refresh);
    PracticeProgress.instance.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  ({String slot, List<Word> now, List<Word> rest, List<Word> session}) words() {
    final slot = nwsbSlot();
    final all = ContentStore.instance.library;
    final now = all.where((w) => w.time == slot || w.time == 'any').toList();
    final rest = all.where((w) => !now.contains(w)).toList();
    return (slot: slot, now: now, rest: rest, session: now.isEmpty ? rest : now);
  }

  void start(List<Word> words, String title) {
    if (words.isEmpty) return;
    Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => PracticePlayerScreen(words: words, title: title)));
  }

  void open(Word w) => Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => WordDetail(word: w)));
}

// ─────────────────────────── Simple (Normal #1) ───────────────────────────

const _sBg = Color(0xFFF5F5F7);
const _sInk = Color(0xFF17171C);
const _sMuted = Color(0xFF8A8D96);
const _sLine = Color(0xFFE9E9EE);
const _sCoral = Color(0xFFFF6D3F);

class SimplePractice extends StatefulWidget {
  const SimplePractice({super.key});

  @override
  State<SimplePractice> createState() => _SimplePracticeState();
}

class _SimplePracticeState extends State<SimplePractice> with _Session {
  @override
  Widget build(BuildContext context) {
    final d = words();
    final t = _titles[d.slot] ?? ('Today', 'Practice');
    final title = '${t.$1} ${t.$2}';
    final session = d.session;
    final sel = session.isEmpty ? 0 : selected.clamp(0, session.length - 1);
    final lead = session.isEmpty ? null : session[sel];
    final pics = UltraPics(23);
    final leadPic = lead == null ? '' : pics.forWord(lead.word);
    final list = d.now.isEmpty ? session : d.now;
    final listPics = [for (final w in list) pics.forWord(w.word)];
    final restPics = [for (final w in d.rest) pics.forWord(w.word)];

    Widget card({required Widget child, EdgeInsets padding = const EdgeInsets.all(16)}) => Container(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          padding: padding,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: const [BoxShadow(color: Color(0x0F000000), blurRadius: 16, offset: Offset(0, 6))],
          ),
          child: child,
        );

    Widget row(Word w, String pic, {bool first = false}) => InkWell(
          onTap: () => open(w),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              border: first ? null : const Border(top: BorderSide(color: _sLine)),
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: SizedBox(width: 50, height: 50, child: Image.asset(pic, fit: BoxFit.cover)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(w.word, maxLines: 1, overflow: TextOverflow.ellipsis, style: _dm(15.5, FontWeight.w700)),
                      Text(w.meaning,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _dm(12.5, FontWeight.w500, color: _sMuted)),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: _sMuted),
              ],
            ),
          ),
        );

    return ColoredBox(
      key: const ValueKey('simple-practice'),
      color: _sBg,
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('TODAY', style: _dm(11.5, FontWeight.w700, color: _sCoral, spacing: 1.6)),
                  const SizedBox(height: 4),
                  Text(title, style: _dm(28, FontWeight.w800, spacing: -0.5)),
                ],
              ),
            ),
            if (lead != null)
              card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(18),
                          child: SizedBox(
                            width: 116,
                            height: 116,
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 250),
                              child: Image.asset(leadPic, key: ValueKey(leadPic), fit: BoxFit.cover, width: 116, height: 116),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('READY TO PLAY', style: _dm(11, FontWeight.w700, color: _sMuted, spacing: 1.2)),
                              const SizedBox(height: 4),
                              Text('${session.length} ${session.length == 1 ? 'word' : 'words'}',
                                  style: _dm(26, FontWeight.w800, spacing: -0.5)),
                              const SizedBox(height: 4),
                              Text('Say each one on the exhale, and hold the last sound.',
                                  maxLines: 3,
                                  style: _dm(12.5, FontWeight.w500, color: _sMuted, height: 1.35)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (session.length > 1) ...[
                      const SizedBox(height: 14),
                      SizedBox(
                        height: 36,
                        child: ListView.separated(
                          key: const ValueKey('simple-practice-chips'),
                          scrollDirection: Axis.horizontal,
                          itemCount: session.length.clamp(0, 8),
                          separatorBuilder: (_, __) => const SizedBox(width: 8),
                          itemBuilder: (_, i) {
                            final on = i == sel;
                            return GestureDetector(
                              onTap: () => setState(() => selected = i),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 16),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: on ? _sInk : Colors.white,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(color: on ? _sInk : _sLine),
                                ),
                                child: Text(session[i].word,
                                    style: _dm(13, FontWeight.w700, color: on ? Colors.white : _sInk)),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    GestureDetector(
                      key: const ValueKey('simple-practice-start'),
                      onTap: () => start(session, title),
                      child: Container(
                        height: 52,
                        decoration: BoxDecoration(color: _sCoral, borderRadius: BorderRadius.circular(26)),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.play_arrow_rounded, color: Colors.white),
                            const SizedBox(width: 6),
                            Text('Start Player', style: _dm(15.5, FontWeight.w700, color: Colors.white)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            if (list.isNotEmpty)
              card(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text('This session', style: _dm(17, FontWeight.w800))),
                        GestureDetector(
                          onTap: () => start(session, title),
                          child: Text('Play all', style: _dm(13.5, FontWeight.w700, color: _sCoral)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    for (var i = 0; i < list.length; i++) row(list[i], listPics[i], first: i == 0),
                  ],
                ),
              ),
            if (d.now.isNotEmpty && d.rest.isNotEmpty)
              card(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Also today', style: _dm(17, FontWeight.w800)),
                    const SizedBox(height: 6),
                    for (var i = 0; i < d.rest.length; i++) row(d.rest[i], restPics[i], first: i == 0),
                  ],
                ),
              ),
            const NavClearanceSpacer(extra: 8),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────── NowssB Trending (Fashion #2) ───────────────────────

const _tMuted = Color(0x99FFFFFF);
const _tLine = Color(0x26FFFFFF);
const _tMatte = Color(0xCC0B0B0E);

Widget _cover(String path) {
  Widget err(BuildContext _, Object __, StackTrace? ___) =>
      const ColoredBox(color: Color(0xFF111111));
  return path.startsWith('http')
      ? Image.network(path, fit: BoxFit.cover, alignment: Alignment.topCenter, errorBuilder: err)
      : Image.asset(path, fit: BoxFit.cover, alignment: Alignment.topCenter, errorBuilder: err);
}
