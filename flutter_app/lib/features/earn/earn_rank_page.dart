import 'dart:ui' show ImageFilter;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../data/app_haptics.dart';
import '../../data/firebase.dart';
import '../../data/live_cache.dart';
import '../../widgets/earn_tier_svg.dart';
import '../economy/economy_api.dart';
import '../programs/reference_program.dart' show monthKeyIst;
import 'earn_start.dart' show shareEarnInvite;
import 'earn_team_page.dart';

const _kBg = Color(0xFF161616);
const _kYellow = Color(0xFFF5C518);
const _kCharcoal = Color(0xFF2A2A2C);
const _kLime = Color(0xFFC8F542);
const _kFont = 'Outfit';

const _kYellowArt = <String>[
  'assets/earn_rank/pearl_yellow.jpg',
  'assets/earn_rank/bronze_yellow.jpg',
  'assets/earn_rank/silver_yellow.jpg',
  'assets/earn_rank/gold_yellow.jpg',
  'assets/earn_rank/ice_yellow.jpg',
  'assets/earn_rank/platinum_yellow.jpg',
];

const _kDarkArt = <String>[
  'assets/earn_rank/pearl_dark.jpg',
  'assets/earn_rank/bronze_dark.jpg',
  'assets/earn_rank/silver_dark.jpg',
  'assets/earn_rank/gold_dark.jpg',
  'assets/earn_rank/ice_dark.jpg',
  'assets/earn_rank/platinum_dark.jpg',
];

class _RankRow {
  const _RankRow({
    required this.index,
    required this.title,
    required this.minWords,
    required this.ratePct,
  });
  final int index;
  final String title;
  final int minWords;
  final num ratePct;
}

List<_RankRow> _liveRanks(EconomyMirror m) {
  final earn = m.summary['earn'];
  final raw = earn is Map ? earn['ranks'] : null;
  if (raw is List && raw.isNotEmpty) {
    final out = <_RankRow>[];
    for (var i = 0; i < raw.length; i++) {
      final r = raw[i];
      if (r is! Map) continue;
      out.add(_RankRow(
        index: i,
        title: '${r['title'] ?? kEarnTierSpecs[i.clamp(0, 5)].title}',
        minWords: (r['minWords'] as num?)?.toInt() ??
            kEarnTierSpecs[i.clamp(0, 5)].minWords,
        ratePct: (r['ratePct'] as num?) ?? kEarnTierSpecs[i.clamp(0, 5)].ratePct,
      ));
    }
    if (out.isNotEmpty) return out;
  }
  return [
    for (final s in kEarnTierSpecs)
      _RankRow(
        index: s.index,
        title: s.title,
        minWords: s.minWords,
        ratePct: s.ratePct,
      ),
  ];
}

int _currentIndex(EconomyMirror m, List<_RankRow> ranks) {
  final title = m.sellerTier.trim().toLowerCase();
  for (final r in ranks) {
    if (r.title.toLowerCase() == title) return r.index;
  }
  return earnTierIndexFor(title: m.sellerTier, wordsSold: m.wordsSold)
      .clamp(0, ranks.length - 1);
}

String _fmtRate(num v) =>
    v == v.roundToDouble() ? '${v.round()}%' : '$v%';

Stream<DocumentSnapshot<Map<String, dynamic>>> _board(String month) =>
    LiveCache.of(
      'board:$month',
      () => FirebaseFirestore.instance
          .doc('leaderboards/sellers_$month')
          .snapshots(),
    );

(int, int)? _placeOf(Map<String, dynamic>? doc, String uid) {
  final raw = doc?['entries'];
  if (raw is! Map) return null;
  int words(Object? v) => v is Map ? ((v['words'] as num?)?.toInt() ?? 0) : 0;
  final ids = raw.keys.map((e) => '$e').toList()
    ..sort((a, b) => words(raw[b]).compareTo(words(raw[a])));
  final i = ids.indexOf(uid);
  return i < 0 ? null : (i + 1, ids.length);
}

/// Earn rank / position page, matched to the RonDesignLab helmet picker:
/// near-black canvas, stacked rounded cards, current rank in warm yellow.
class EarnRankPage extends StatelessWidget {
  const EarnRankPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const ValueKey('earn-targets-detail'),
      backgroundColor: _kBg,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: EconomyMirror.instance,
          builder: (context, _) {
            final m = EconomyMirror.instance;
            final ranks = _liveRanks(m);
            final current = m.uid == null ? 0 : _currentIndex(m, ranks);
            final ordered = [
              ranks[current.clamp(0, ranks.length - 1)],
              ...ranks.where((r) => r.index != current),
            ];
            final uid = m.uid;
            Widget body((int, int)? place) => _RankBody(
                  ranks: ordered,
                  current: current,
                  sold: m.uid == null ? 0 : m.wordsSold,
                  signedIn: m.uid != null,
                  place: place,
                );
            if (!NwsbFirebase.ready || uid == null) return body(null);
            return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              stream: _board(monthKeyIst()),
              initialData: LiveCache.latest<
                  DocumentSnapshot<Map<String, dynamic>>>('board:${monthKeyIst()}'),
              builder: (context, snap) =>
                  body(_placeOf(snap.data?.data(), uid)),
            );
          },
        ),
      ),
    );
  }
}

class _RankBody extends StatelessWidget {
  const _RankBody({
    required this.ranks,
    required this.current,
    required this.sold,
    required this.signedIn,
    required this.place,
  });

  final List<_RankRow> ranks;
  final int current;
  final int sold;
  final bool signedIn;
  final (int, int)? place;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Row(
            children: [
              _RoundBtn(
                key: const ValueKey('earn-sub-close'),
                icon: Icons.arrow_back_rounded,
                label: 'Back',
                onTap: () => Navigator.of(context).maybePop(),
              ),
              const Spacer(),
              _RoundBtn(
                key: const ValueKey('earn-rank-team'),
                icon: Icons.add_rounded,
                label: 'Your team',
                onTap: () => EarnTeamPage.open(context),
              ),
            ],
          ),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(22, 18, 22, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Your',
                style: TextStyle(
                  fontFamily: _kFont,
                  fontSize: 34,
                  height: 0.95,
                  fontWeight: FontWeight.w300,
                  color: Colors.white,
                  letterSpacing: -0.6,
                ),
              ),
              Text(
                'Rank',
                style: TextStyle(
                  fontFamily: _kFont,
                  fontSize: 36,
                  height: 1.02,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  letterSpacing: -0.8,
                ),
              ),
            ],
          ),
        ),
        if (place != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 8),
            child: Text(
              'This month · #${place!.$1} of ${place!.$2}',
              style: const TextStyle(
                fontFamily: _kFont,
                fontSize: 13,
                color: Color(0x99FFFFFF),
              ),
            ),
          )
        else if (!signedIn)
          const Padding(
            padding: EdgeInsets.fromLTRB(22, 0, 22, 8),
            child: Text(
              'Sign in to see your rank and this month\'s place.',
              style: TextStyle(
                fontFamily: _kFont,
                fontSize: 13,
                color: Color(0x99FFFFFF),
              ),
            ),
          ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            itemCount: ranks.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, i) {
              final rank = ranks[i];
              final featured = rank.index == current;
              return _RankCard(
                rank: rank,
                featured: featured,
                sold: sold,
                signedIn: signedIn,
                unlocked: sold >= rank.minWords,
              );
            },
          ),
        ),
      ],
    );
  }
}

class _RoundBtn extends StatelessWidget {
  const _RoundBtn({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: const Color(0xFF2C2C2E),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () {
            AppHaptics.medium();
            onTap();
          },
          child: SizedBox(
            width: 42,
            height: 42,
            child: Icon(icon, color: Colors.white, size: 20),
          ),
        ),
      ),
    );
  }
}

class _RankCard extends StatelessWidget {
  const _RankCard({
    required this.rank,
    required this.featured,
    required this.sold,
    required this.signedIn,
    required this.unlocked,
  });

  final _RankRow rank;
  final bool featured;
  final int sold;
  final bool signedIn;
  final bool unlocked;

  @override
  Widget build(BuildContext context) {
    final artIndex = rank.index.clamp(0, _kYellowArt.length - 1);
    final art = featured ? _kYellowArt[artIndex] : _kDarkArt[artIndex];
    final left = featured
        ? (signedIn ? '$sold words' : '0 words')
        : '${rank.minWords}+';
    final right = _fmtRate(rank.ratePct);
    final status = !signedIn
        ? 'Sign in'
        : featured
            ? 'Current rank'
            : unlocked
                ? 'Unlocked'
                : 'Locked';
    return Container(
      key: ValueKey('earn-rank-card-${rank.index}'),
      height: 292,
      decoration: BoxDecoration(
        color: featured ? _kYellow : _kCharcoal,
        borderRadius: BorderRadius.circular(32),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              art,
              fit: BoxFit.cover,
              alignment: const Alignment(0, -0.04),
              filterQuality: FilterQuality.high,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
          ),
          Positioned(
            left: 14,
            top: 14,
            child: _StatPill(
              icon: Icons.stacked_bar_chart_rounded,
              label: left,
              dark: featured,
            ),
          ),
          Positioned(
            right: 14,
            top: 14,
            child: _StatPill(
              icon: Icons.percent_rounded,
              label: right,
              dark: featured,
            ),
          ),
          Positioned(
            left: 14,
            right: 14,
            bottom: 14,
            child: Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(22),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                      child: Container(
                        height: 52,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: featured
                              ? const Color(0x66FFFFFF)
                              : const Color(0x66222224),
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              rank.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: _kFont,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: featured
                                    ? const Color(0xFF1A1A1A)
                                    : Colors.white,
                              ),
                            ),
                            Text(
                              status,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: _kFont,
                                fontSize: 11,
                                color: featured
                                    ? const Color(0x991A1A1A)
                                    : const Color(0x99FFFFFF),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Material(
                  color: _kLime,
                  shape: const CircleBorder(),
                  child: InkWell(
                    key: ValueKey('earn-rank-share-${rank.index}'),
                    customBorder: const CircleBorder(),
                    onTap: () => shareEarnInvite(context),
                    child: const SizedBox(
                      width: 52,
                      height: 52,
                      child: Icon(Icons.north_east_rounded,
                          color: Color(0xFF1A1A1A), size: 22),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({
    required this.icon,
    required this.label,
    required this.dark,
  });
  final IconData icon;
  final String label;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: dark ? const Color(0x33000000) : const Color(0x33FFFFFF),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon,
              size: 13,
              color: dark ? const Color(0xCC1A1A1A) : const Color(0xCCFFFFFF)),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontFamily: _kFont,
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: dark ? const Color(0xFF1A1A1A) : Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
