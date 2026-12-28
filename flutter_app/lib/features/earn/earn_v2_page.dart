/// NowssB Earn v2 — rebuilt dot-for-dot from ALL 7 slides of Instagram carousel
/// DgxiSmYCIRQ:
///  - Tab 0 ("Earn"): Slide 3 exact 2x2 soft-white bento grid + truly
///    overlapping luminous canary-gold/lavender-pink/peach-amber frosted hero
///    card with the white oval 3D studio capsule render.
///  - Tab 1 ("Score"): Slides 1 & 2 green-amber frosted score dashboard with
///    LED dot-matrix numerals, equalizer wave, nested glass cards, white 3D
///    card-stack referral tile, and hot-pink concentric target payout tile.
///  - Tab 2 ("Records"): Live sales, team commissions, and payouts ledger.
///  - Tapping any bento card opens its full-screen DgxiSmYCIRQ sub-page
///    (Slide 2 Sales, Slide 5/6 Targets, Slide 6/7 Referral, Slide 4 Payout).
library;

import '../../theme/grove.dart';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/earn_wallet.dart';
import '../../data/firebase.dart';
import '../../screens/nwsb_sign_in_sheet.dart';
import '../../widgets/nwsb_icon.dart';
import '../account/earn_register_page.dart' show EarnRegisterBelow;
import '../account/payout_details_page.dart';
import '../economy/economy_api.dart';
import '../economy/money.dart';
import 'earn_performance.dart' show EarnDailyBuilder;
import 'earn_start.dart' show shareEarnInvite;
import 'earn_team_page.dart';
import 'earn_v2_subpages.dart';
import 'earnings_screen.dart' show EarnHistory;

const _kCanvas = Color(0xFFECECEC);
const _kCard = Color(0xFFF6F6F6);
const _kWhite = Color(0xFFFFFFFF);
const _kInk = Color(0xFF1D1D1D);
const _kInkSoft = Color(0xFF262626);
const _kMuted = Color(0xFFB3B3B3);
const _kPillBg = Color(0xFFF0F0F0);
const _kPillBorder = Color(0xFFE3E3E3);
const _kPillText = Color(0xFF6B6B6B);
const _kHeroAsset = 'assets/images/earn_hero_capsule.jpg';

class NowssbEarnV2Page extends StatefulWidget {
  const NowssbEarnV2Page({
    super.key,
    this.initialTab,
    this.onRequestPayout,
    this.onOpenAccount,
  });

  final String? initialTab;
  final VoidCallback? onRequestPayout;
  final VoidCallback? onOpenAccount;

  @override
  State<NowssbEarnV2Page> createState() => _NowssbEarnV2PageState();
}

class _NowssbEarnV2PageState extends State<NowssbEarnV2Page> {
  late int _tabIndex = _initialTabIndex(widget.initialTab);
  String _earnFilter = 'all';
  String _recordsFilter = 'all';
  bool _heroCollapsed = false;

  static int _initialTabIndex(String? tab) {
    if (tab == 'score' || tab == 'overview') return 1;
    if (tab == 'sales' || tab == 'payouts' || tab == 'records') return 2;
    return 0;
  }

  void _push(Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  String _referralUrl(EconomyMirror w) {
    final code = w.code.trim();
    return code.isEmpty ? 'https://nowssb.com' : 'https://nowssb.com/?ref=$code';
  }

  Future<void> _copyReferral(EconomyMirror w) async {
    final link = _referralUrl(w);
    await Clipboard.setData(ClipboardData(text: link));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          w.code.isEmpty
              ? 'NowssB link copied. Sign in to attach your personal referral code.'
              : 'Referral link copied (${w.code}).',
        ),
      ),
    );
  }

  Future<void> _openFilterSheet() async {
    final isRecords = _tabIndex == 2;
    final options = isRecords
        ? const [
            ('all', 'All Records'),
            ('sale', 'Word Sales'),
            ('circle', 'Team Commission'),
            ('payout', 'Payouts'),
          ]
        : const [
            ('all', 'All Earnings'),
            ('sales', 'Word Sales'),
            ('promotion', 'Target & Promotion'),
            ('referrals', 'Referral & Payouts'),
          ];
    final current = isRecords ? _recordsFilter : _earnFilter;
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: _kWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD5D5D5),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                isRecords ? 'Filter records' : 'Filter Earn view',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w500,
                  color: groveOn ? kSculptInk : _kInk,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 12),
              for (final (id, label) in options)
                ListTile(
                  key: ValueKey('earn-v2-filter-opt-$id'),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  title: Text(
                    label,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight:
                          id == current ? FontWeight.w600 : FontWeight.w400,
                      color: groveOn ? kSculptInk : _kInk,
                    ),
                  ),
                  trailing: id == current
                      ? const Icon(Icons.check_rounded, size: 18, color: _kInk)
                      : null,
                  onTap: () => Navigator.of(ctx).pop(id),
                ),
            ],
          ),
        ),
      ),
    );
    if (picked != null && mounted) {
      setState(() {
        if (isRecords) {
          _recordsFilter = picked;
        } else {
          _earnFilter = picked;
        }
      });
    }
  }

  String _activeFilterLabel() {
    if (_tabIndex == 2) {
      return switch (_recordsFilter) {
        'sale' => 'Word Sales',
        'circle' => 'Team Commission',
        'payout' => 'Payouts',
        _ => 'All Records',
      };
    }
    return switch (_earnFilter) {
      'sales' => 'Word Sales',
      'promotion' => 'Target & Promotion',
      'referrals' => 'Referral & Payouts',
      _ => 'All Earnings',
    };
  }

  void _openPayoutDetail() {
    _push(
      EarnPayoutDetailPage(
        onRequestPayout: widget.onRequestPayout,
        onOpenAccount: widget.onOpenAccount,
      ),
    );
  }

  void _onHeroPrimaryTap(EconomyMirror w) {
    if (w.cash > 0 && w.payoutRail.isNotEmpty && widget.onRequestPayout != null) {
      widget.onRequestPayout!();
      return;
    }
    _openPayoutDetail();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const ValueKey('nowssb-earn-v2'),
      backgroundColor: _kCanvas,
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: Listenable.merge([
            EconomyMirror.instance,
            EarnWallet.instance,
          ]),
          builder: (context, _) {
            final w = EconomyMirror.instance;
            final wallet = EarnWallet.instance;
            final target = math.max(1, w.nextSellerTarget);
            final sold = w.wordsSold;
            final progress = (sold / target).clamp(0.0, 1.0);
            final ratePct = wallet.commissionPercent;
            final showFloatingHero = _tabIndex == 0 && !_heroCollapsed;

            return LayoutBuilder(
              builder: (context, constraints) {
                final maxW = constraints.maxWidth > 560
                    ? 520.0
                    : constraints.maxWidth;
                return Center(
                  child: SizedBox(
                    width: maxW,
                    height: constraints.maxHeight,
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: ListView(
                            padding: EdgeInsets.fromLTRB(
                              16,
                              8,
                              16,
                              showFloatingHero ? 290 : 88,
                            ),
                            children: [
                              _TopTabs(
                                activeIndex: _tabIndex,
                                onSelect: (i) => setState(() => _tabIndex = i),
                              ),
                              const SizedBox(height: 16),
                              _FilterAndCloseRow(
                                label: _tabIndex == 1
                                    ? 'Earn Score'
                                    : _activeFilterLabel(),
                                onFilterTap: _tabIndex == 1
                                    ? () => _push(const EarnTargetsDetailPage())
                                    : _openFilterSheet,
                                onCloseTap: () =>
                                    Navigator.of(context).maybePop(),
                              ),
                              const SizedBox(height: 14),
                              if (_tabIndex == 0)
                                _buildEarnBentoBody(
                                  context,
                                  w: w,
                                  sold: sold,
                                  target: target,
                                  ratePct: ratePct,
                                )
                              else if (_tabIndex == 1)
                                EarnScoreDashboardView(
                                  w: w,
                                  ratePct: ratePct,
                                  onOpenReferral: () =>
                                      _push(const EarnReferralDetailPage()),
                                  onOpenPayout: _openPayoutDetail,
                                  onOpenTargets: () =>
                                      _push(const EarnTargetsDetailPage()),
                                )
                              else
                                _buildRecordsBody(context, w),
                              // Register card sits BELOW the Earn content,
                              // never above the Earn / Score / Records header.
                              EarnRegisterBelow(bottomSpace: showFloatingHero ? 280 : 0),
                            ],
                          ),
                        ),
                        if (showFloatingHero)
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            height: math.max(
                              20,
                              MediaQuery.paddingOf(context).bottom + 14,
                            ),
                            child: const IgnorePointer(
                              child: ColoredBox(color: _kCanvas),
                            ),
                          ),
                        if (showFloatingHero)
                          Positioned(
                            left: 10,
                            right: 10,
                            bottom: math.max(
                              10,
                              MediaQuery.paddingOf(context).bottom + 6,
                            ),
                            child: _GlowingEarnHeroCard(
                              w: w,
                              sold: sold,
                              target: target,
                              progress: progress,
                              onTap: () => _onHeroPrimaryTap(w),
                              onDismiss: () =>
                                  setState(() => _heroCollapsed = true),
                            ),
                          )
                        else if (_tabIndex == 0 && _heroCollapsed)
                          Positioned(
                            right: 16,
                            bottom: math.max(
                              16,
                              MediaQuery.paddingOf(context).bottom + 10,
                            ),
                            child: _RestoreHeroPill(
                              onTap: () =>
                                  setState(() => _heroCollapsed = false),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildEarnBentoBody(
    BuildContext context, {
    required EconomyMirror w,
    required int sold,
    required int target,
    required int ratePct,
  }) {
    final allCards = <_BentoMetricSpec>[
      _BentoMetricSpec(
        key: const ValueKey('earn-card-sales'),
        group: 'sales',
        orb: 'assets/player_entry/orb_calm.png',
        mark: NwsbMarks.word,
        badge: ratePct > 0 ? '$ratePct% rate' : '$sold sold',
        title: 'Word Sales\nRates',
        onTap: () => _push(const EarnSalesDetailPage()),
      ),
      _BentoMetricSpec(
        key: const ValueKey('earn-card-target'),
        group: 'promotion',
        orb: 'assets/player_entry/orb_clarity.png',
        mark: NwsbMarks.crown,
        badge: '$sold/$target',
        title: 'Target &\nRank',
        onTap: () => _push(const EarnTargetsDetailPage()),
      ),
      _BentoMetricSpec(
        key: const ValueKey('earn-card-referral'),
        group: 'referrals',
        orb: 'assets/player_entry/orb_evening.png',
        mark: NwsbMarks.people,
        badge: w.code.isNotEmpty ? w.code : 'Share',
        title: 'Referral\nLink',
        onTap: () => _push(const EarnReferralDetailPage()),
      ),
      _BentoMetricSpec(
        key: const ValueKey('earn-card-payout'),
        group: 'referrals',
        orb: 'assets/images/earn_orb_amber.jpg',
        mark: NwsbMarks.piggy,
        badge: w.payoutRail.isNotEmpty
            ? FxBook.instance.formatCents(w.cash)
            : 'Setup',
        title: 'Payout\nAccount',
        onTap: _openPayoutDetail,
      ),
    ];

    final visibleCards = _earnFilter == 'all'
        ? allCards
        : allCards.where((c) => c.group == _earnFilter).toList();

    final rows = <Widget>[];
    for (var i = 0; i < visibleCards.length; i += 2) {
      final left = visibleCards[i];
      final right = i + 1 < visibleCards.length ? visibleCards[i + 1] : null;
      if (i > 0) rows.add(const SizedBox(height: 10));
      rows.add(
        Row(
          children: [
            Expanded(child: _BentoMetricCard(spec: left)),
            const SizedBox(width: 10),
            Expanded(
              child: right != null
                  ? _BentoMetricCard(spec: right)
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _LifetimeOrbCard(w: w, sold: sold, target: target),
        const SizedBox(height: 12),
        ...rows,
        const SizedBox(height: 24),
        _SoftActionCard(
          key: const ValueKey('earn-v2-referral-bar'),
          title: 'Your referral link',
          subtitle: w.code.isNotEmpty
              ? 'Code ${w.code} · Friends get a discount, you earn commission on word sales'
              : 'Share your link to earn commission when friends buy words',
          actions: [
            _MiniActionPill(
              key: const ValueKey('earn-v2-copy-link'),
              icon: Icons.copy_rounded,
              label: 'Copy link',
              onTap: () => _copyReferral(w),
            ),
            _MiniActionPill(
              key: const ValueKey('earn-v2-share-link'),
              icon: Icons.ios_share_rounded,
              label: 'Share',
              filled: true,
              onTap: () => shareEarnInvite(context),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _SoftActionCard(
          key: const ValueKey('earn-v2-team-bar'),
          title: 'Team & payout details',
          subtitle:
              '${w.sellerTier} · ${w.teamCount} team member${w.teamCount == 1 ? '' : 's'} · Lifetime ${FxBook.instance.formatCents(w.lifetimeCents)}',
          actions: [
            _MiniActionPill(
              key: const ValueKey('earn-v2-open-team'),
              icon: Icons.group_outlined,
              label: 'Your team',
              onTap: () => EarnTeamPage.open(context),
            ),
            _MiniActionPill(
              key: const ValueKey('earn-v2-open-bank'),
              icon: Icons.account_balance_outlined,
              label: 'Bank details',
              onTap: () => PayoutDetailsPage.open(context),
            ),
          ],
        ),
        const SizedBox(height: 12),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 6),
          child: Text(
            'Commission is paid only on completed word purchases by other people. Earnings are not guaranteed.',
            key: ValueKey('earn-disclaimer'),
            style: TextStyle(
              fontSize: 11.5,
              color: Color(0xFF7A7A7A),
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRecordsBody(BuildContext context, EconomyMirror w) {
    final user = NwsbFirebase.ready ? FirebaseAuth.instance.currentUser : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: _BentoMetricCard(
                spec: _BentoMetricSpec(
                  key: const ValueKey('earn-rec-lifetime'),
                  group: 'sales',
                  orb: 'assets/player_entry/orb_calm.png',
                  mark: NwsbMarks.trending,
                  badge: '${w.unitsSold} units',
                  title: 'Lifetime\n${FxBook.instance.formatCents(w.lifetimeCents)}',
                  onTap: () => _push(const EarnSalesDetailPage()),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _BentoMetricCard(
                spec: _BentoMetricSpec(
                  key: const ValueKey('earn-rec-available'),
                  group: 'payout',
                  orb: 'assets/images/earn_orb_amber.jpg',
                  mark: NwsbMarks.piggy,
                  badge: w.holds > 0 ? '${w.holds} held' : 'Ready',
                  title: 'Available\n${FxBook.instance.formatCents(w.cash)}',
                  onTap: _openPayoutDetail,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.62),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: Colors.white.withValues(alpha: 0.8)),
          ),
          child: user != null
              ? EarnHistory(uid: user.uid, filter: _recordsFilter, onLight: true)
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                     Text(
                      'Sign in to view records',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: groveOn ? kGroveCream : _kInk,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Completed word sales, referral commissions, and payout transfers appear here.',
                      style: TextStyle(
                        fontSize: 13.5,
                        color: _kPillText,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 14),
                    _MiniActionPill(
                      key: const ValueKey('earn-v2-signin'),
                      icon: Icons.login_rounded,
                      label: 'Sign in',
                      filled: true,
                      onTap: () => NwsbSignInPage.open(context),
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _LifetimeOrbCard extends StatelessWidget {
  const _LifetimeOrbCard({
    required this.w,
    required this.sold,
    required this.target,
  });

  final EconomyMirror w;
  final int sold;
  final int target;

  @override
  Widget build(BuildContext context) {
    final progress = (sold / target).clamp(0.0, 1.0);
    final team = w.teamCount;
    final amount = FxBook.instance.formatCents(w.lifetimeCents);
    final card = ClipRRect(
      key: const ValueKey('earn-lifetime-orb'),
      borderRadius: BorderRadius.circular(32),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          constraints: const BoxConstraints(minHeight: 234),
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
          decoration: groveOn
              ? sculptCardDecoration(radius: 32)
              : BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.58),
                  borderRadius: BorderRadius.circular(32),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.82)),
                ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.16),
                          blurRadius: 12,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: ClipOval(
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.asset(
                            'assets/player_entry/orb_evening.png',
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFFE8E8EE)),
                          ),
                          const Center(
                            child: NwsbIcon(NwsbMarks.trending, size: 20, color: Colors.white, strokeWidth: 1.6),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.85), width: 0.85),
                        ),
                        child: Text(
                          '$sold of $target',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w300,
                            color: Color(0xFF888888),
                            letterSpacing: -0.1,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
               Text(
                'NowssB Earn',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: groveOn ? kGroveCream.withValues(alpha: 0.85) : Color(0xFF8A8498),
                  letterSpacing: -0.1,
                ),
              ),
              const SizedBox(height: 6),
               Text(
                'Lifetime',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: groveOn ? kGroveCream : Color(0xFF3A3A42),
                ),
              ),
              Text(
                amount,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w600,
                  color: groveOn ? kGroveCream : _kInk,
                  letterSpacing: -0.8,
                  height: 1.05,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                team == 1 ? 'Your team · 1 person' : 'Your team · $team people',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: groveOn ? kGroveCream : _kInk,
                ),
              ),
              const SizedBox(height: 12),
              EarnDailyBuilder(
                builder: (context, daily) => Text(
                  'This month ${FxBook.instance.formatCents(daily.monthCents)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: groveOn ? Colors.white.withValues(alpha: 0.8) : Color(0xFF6A6578),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 6,
                  backgroundColor: const Color(0xFFE7E2F2),
                  color: const Color(0xFF7A6BB5),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (!groveOn) return card;
    // Sculpt: the 3D plant overhangs the right edge like the Top Picks cards.
    return Stack(
      clipBehavior: Clip.none,
      children: [
        card,
        Positioned(
          right: -10,
          top: 66,
          child: IgnorePointer(
            child: GrovePlant(key: const ValueKey('earn-sculpt-plant'), asset: kGroveCalathea, size: 96),
          ),
        ),
      ],
    );
  }
}

class _TopTabs extends StatelessWidget {
  const _TopTabs({required this.activeIndex, required this.onSelect});

  final int activeIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _TabWord(
              key: const ValueKey('earn-v2-tab-earn'),
              label: 'Earn',
              active: activeIndex == 0,
              onTap: () => onSelect(0),
            ),
            const SizedBox(width: 20),
            _TabWord(
              key: const ValueKey('earn-v2-tab-score'),
              label: 'Score',
              active: activeIndex == 1,
              onTap: () => onSelect(1),
            ),
            const SizedBox(width: 20),
            _TabWord(
              key: const ValueKey('earn-v2-tab-records'),
              label: 'Records',
              active: activeIndex == 2,
              onTap: () => onSelect(2),
            ),
          ],
        ),
      ),
    );
  }
}

class _TabWord extends StatelessWidget {
  const _TabWord({
    super.key,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: active,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 33,
              fontWeight: FontWeight.w300,
              letterSpacing: -1.1,
              height: 1.02,
              color: active ? _kInk : _kMuted,
            ),
          ),
        ),
      ),
    );
  }
}

class _FilterAndCloseRow extends StatelessWidget {
  const _FilterAndCloseRow({
    required this.label,
    required this.onFilterTap,
    required this.onCloseTap,
  });

  final String label;
  final VoidCallback onFilterTap;
  final VoidCallback onCloseTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(26),
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: Material(
                color: Colors.white.withValues(alpha: 0.62),
                borderRadius: BorderRadius.circular(26),
                child: InkWell(
                  key: const ValueKey('earn-v2-filter-pill'),
                  borderRadius: BorderRadius.circular(26),
                  onTap: onFilterTap,
                  child: Container(
                    height: 50,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    alignment: Alignment.centerLeft,
                    decoration: groveOn
                        ? sculptWhiteDecoration(radius: 26)
                        : BoxDecoration(
                            borderRadius: BorderRadius.circular(26),
                            border: Border.all(color: Colors.white.withValues(alpha: 0.82)),
                          ),
                    child: Row(
                      children: [
                        ClipOval(
                          child: SizedBox(
                            width: 28,
                            height: 28,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                Image.asset(
                                  'assets/player_entry/orb_calm.png',
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFFE8E8EE)),
                                ),
                                const Center(
                                  child: NwsbIcon(NwsbMarks.features, size: 14, color: Colors.white, strokeWidth: 1.6),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w400,
                              color: groveOn ? kSculptInk : _kInk,
                              letterSpacing: -0.2,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        ClipOval(
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: Material(
              color: Colors.white.withValues(alpha: 0.62),
              shape: const CircleBorder(),
              child: InkWell(
                key: const ValueKey('earn-v2-close-btn'),
                customBorder: const CircleBorder(),
                onTap: onCloseTap,
                child: const SizedBox(
                  width: 50,
                  height: 50,
                  child: Center(
                    child: Icon(
                      Icons.close_rounded,
                      size: 19,
                      color: _kInkSoft,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _BentoMetricSpec {
  const _BentoMetricSpec({
    required this.key,
    required this.group,
    required this.orb,
    required this.mark,
    required this.badge,
    required this.title,
    required this.onTap,
  });

  final Key key;
  final String group;
  final String orb;
  final String mark;
  final String badge;
  final String title;
  final VoidCallback onTap;
}

class _BentoMetricCard extends StatelessWidget {
  const _BentoMetricCard({required this.spec});

  final _BentoMetricSpec spec;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(32),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Material(
          color: groveOn ? kGroveSage : Colors.white.withValues(alpha: 0.58),
          child: InkWell(
            key: spec.key,
            onTap: spec.onTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: 234),
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(32),
                border: groveOn ? null : Border.all(color: Colors.white.withValues(alpha: 0.82)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.16),
                              blurRadius: 12,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: ClipOval(
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.asset(
                                spec.orb,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFFE8E8EE)),
                              ),
                              Center(
                                child: NwsbIcon(spec.mark, size: 20, color: Colors.white, strokeWidth: 1.6),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.55),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.85),
                                width: 0.85,
                              ),
                            ),
                            child: Text(
                              spec.badge,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w300,
                                color: Color(0xFF888888),
                                letterSpacing: -0.1,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 66),
                  Text(
                    spec.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w300,
                      height: 1.18,
                      letterSpacing: -0.5,
                      color: groveOn ? kGroveCream : Color(0xFF2B2B2B),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GlowingEarnHeroCard extends StatelessWidget {
  const _GlowingEarnHeroCard({
    required this.w,
    required this.sold,
    required this.target,
    required this.progress,
    required this.onTap,
    required this.onDismiss,
  });

  final EconomyMirror w;
  final int sold;
  final int target;
  final double progress;
  final VoidCallback onTap;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final hasCash = w.cash > 0;
    final hasHolds = !hasCash && w.holds > 0;

    final headline = hasCash
        ? 'Available to withdraw'
        : hasHolds
            ? 'Commission clearing'
            : 'Your earnings progress';

    final bigValue = hasCash
        ? FxBook.instance.formatCents(w.cash)
        : hasHolds
            ? '30'
            : '$sold–$target';

    final unitLabel = hasCash
        ? 'Ready'
        : hasHolds
            ? 'Days'
            : 'Words';

    final caption = hasCash
        ? 'Tap to send cleared commission\nto your saved payout account.'
        : 'Share your referral link to earn\ncommission & unlock promotion.';

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(34),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFF5A93B).withValues(alpha: 0.22),
            blurRadius: 32,
            offset: const Offset(0, 12),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(34),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 28, sigmaY: 28),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              key: const ValueKey('earn-v2-hero-card'),
              onTap: onTap,
              child: Container(
                constraints: const BoxConstraints(minHeight: 266),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(34),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.62),
                    width: 1.25,
                  ),
                ),
              child: CustomPaint(
                painter: groveOn ? const _SculptHeroPainter() : const _EarnMeshGradientPainter(),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 22, 18, 24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              headline,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style:  TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w300,
                                letterSpacing: -0.4,
                                color: groveOn ? kGroveCream : Color(0xFF2A241C),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Material(
                            color: Colors.white.withValues(alpha: 0.9),
                            shape: const CircleBorder(),
                            child: InkWell(
                              key: const ValueKey('earn-v2-hero-dismiss'),
                              customBorder: const CircleBorder(),
                              onTap: onDismiss,
                              child: const SizedBox(
                                width: 44,
                                height: 44,
                                child: Center(
                                  child: Icon(
                                    Icons.close_rounded,
                                    size: 18,
                                    color: _kInkSoft,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        bigValue,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style:  TextStyle(
                                          fontSize: 35,
                                          fontWeight: FontWeight.w300,
                                          letterSpacing: -1.1,
                                          height: 1.05,
                                          color: groveOn ? kGroveCream : Color(0xFF26211B),
                                          fontFeatures: [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.only(
                                        top: 4,
                                        left: 6,
                                      ),
                                      child: Text(
                                        unitLabel,
                                        style:  TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w400,
                                          color: groveOn ? Colors.white.withValues(alpha: 0.82) : Color(0xFF7D6D47),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 18),
                                SizedBox(
                                  height: 18,
                                  width: double.infinity,
                                  child: CustomPaint(
                                    painter: _EarnTargetTrackPainter(
                                      progress: progress,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 26),
                                Text(
                                  caption,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style:  TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w400,
                                    height: 1.35,
                                    color: groveOn ? kGroveCream.withValues(alpha: 0.85) : Color(0xFF7A633E),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          ClipOval(
                            child: Container(
                              width: 126,
                              height: 156,
                              color: const Color(0xFFFBFBFB),
                              padding: const EdgeInsets.all(14),
                              child: Image.asset(
                                _kHeroAsset,
                                fit: BoxFit.contain,
                                alignment: Alignment.center,
                                errorBuilder: (_, __, ___) => const Center(
                                  child: Icon(
                                    Icons.toll_rounded,
                                    size: 36,
                                    color: Color(0xFFDF7242),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      ),
    );
  }
}

class _RestoreHeroPill extends StatelessWidget {
  const _RestoreHeroPill({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: groveOn ? kGroveCream : _kInk,
      borderRadius: BorderRadius.circular(24),
      elevation: 4,
      child: InkWell(
        key: const ValueKey('earn-v2-hero-restore'),
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.auto_awesome_rounded,
                size: 15,
                color: Color(0xFFFFE31A),
              ),
              SizedBox(width: 8),
              Text(
                'Earn progress',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                  color: _kWhite,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Exact Slide 3 mesh gradient: luminous canary-yellow center (#FFE31A),
/// pastel lavender-pink frosted top corners (#EED0F6), and warm peach-amber
/// bottom (#F7A048).
class _EarnMeshGradientPainter extends CustomPainter {
  const _EarnMeshGradientPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // True translucent liquid-glass base so blurred bento cards softly bleed through!
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0x94EFE2FA),
            Color(0xBDFFEA1A),
            Color(0xCCFFE126),
            Color(0xD4F8A44B),
          ],
          stops: [0.0, 0.38, 0.70, 1.0],
        ).createShader(rect),
    );

    void blob(Alignment center, double radiusFactor, List<Color> colors) {
      final c = center.alongSize(size);
      final r = size.longestSide * radiusFactor;
      canvas.drawRect(
        rect,
        Paint()
          ..shader = RadialGradient(
            colors: colors,
          ).createShader(Rect.fromCircle(center: c, radius: r)),
      );
    }

    // Translucent icy lavender-white left/top-left glass frost
    blob(const Alignment(-1.02, -0.58), 0.64, const [
      Color(0xB8F1E3FC),
      Color(0x88EFE0F8),
      Color(0x00EFE0F8),
    ]);

    // Translucent icy lavender-pink top-right glass frost
    blob(const Alignment(1.02, -0.62), 0.58, const [
      Color(0xB0EEDAF9),
      Color(0x78F2E2F8),
      Color(0x00F2E2F8),
    ]);

    // Luminous backlit canary-yellow center glow (translucent so glass feels deep!)
    blob(const Alignment(-0.02, 0.06), 0.64, const [
      Color(0xD6FFEC18),
      Color(0x99FFE51F),
      Color(0x00FFE51F),
    ]);

    // Warm translucent apricot-tangerine bottom refraction
    blob(const Alignment(0.0, 1.24), 0.70, const [
      Color(0xC8F79C3E),
      Color(0x88F8AE52),
      Color(0x00F8AE52),
    ]);

    // Top-edge liquid-glass specular sheen highlight
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment(0.0, -0.55),
          colors: [
            Color(0x52FFFFFF),
            Color(0x00FFFFFF),
          ],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _EarnTargetTrackPainter extends CustomPainter {
  const _EarnTargetTrackPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final cy = size.height / 2;
    const leftR = 6.5;
    const startX = leftR + 1;
    final endX = math.max(startX + 40, size.width - 26);

    canvas.drawLine(
      Offset(startX + leftR, cy),
      Offset(endX - 9, cy),
      Paint()
        ..color = const Color(0xFFA99155).withValues(alpha: 0.65)
        ..strokeWidth = 1.1,
    );

    if (progress > 0) {
      final fillEnd = startX + leftR + (endX - 9 - (startX + leftR)) * progress;
      canvas.drawLine(
        Offset(startX + leftR, cy),
        Offset(fillEnd, cy),
        Paint()
          ..color = const Color(0xFF8C7A65)
          ..strokeWidth = 1.6,
      );
    }

    canvas.drawCircle(
      Offset(startX, cy),
      leftR,
      Paint()..color = const Color(0xFF9C8872),
    );

    canvas.drawCircle(
      Offset(endX, cy),
      8.5,
      Paint()
        ..color = const Color(0xFFA89050)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
    );
    canvas.drawCircle(
      Offset(endX, cy),
      5.0,
      Paint()..color = const Color(0xFFBFA13A),
    );

    final dotPaint = Paint()..color = const Color(0xFFA89050);
    canvas.drawCircle(Offset(endX + 13, cy - 3.6), 1.4, dotPaint);
    canvas.drawCircle(Offset(endX + 13, cy + 3.6), 1.4, dotPaint);
    canvas.drawCircle(
      Offset(endX + 19.5, cy),
      3.0,
      Paint()
        ..color = const Color(0xFFA89050)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
  }

  @override
  bool shouldRepaint(covariant _EarnTargetTrackPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _SoftActionCard extends StatelessWidget {
  const _SoftActionCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.actions,
  });

  final String title;
  final String subtitle;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.58),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: Colors.white.withValues(alpha: 0.82)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w500,
                  letterSpacing: -0.3,
                  color: _kInkSoft,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: _kPillText,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: actions,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniActionPill extends StatelessWidget {
  const _MiniActionPill({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.filled = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: filled ? _kInk : _kWhite,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: filled
              ? null
              : BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: _kPillBorder),
                ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: filled ? _kWhite : _kInkSoft),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: filled ? _kWhite : _kInk,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


/// Sculpt theme: the Earn hero wears the matte sage of the Top Picks cards.
class _SculptHeroPainter extends CustomPainter {
  const _SculptHeroPainter();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = kGroveSage);
  }

  @override
  bool shouldRepaint(covariant _SculptHeroPainter oldDelegate) => false;
}
