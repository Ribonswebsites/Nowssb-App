/// NowssB Earn — restyled dot-to-dot from Instagram carousel Da8Eg6WDEM0
/// (rondesignlab "Kvant"): near-black dot-grid canvas with an ember glow,
/// smoked and ember frosted-glass tiles (18 radius, hairline white borders),
/// the "Train New Avatar" wide row (filter), the 2x2 avatar tiles with a
/// square check and a frosted folder holding two cards, the orange node card
/// with port dots (Lifetime), the stacked prompt tabs + voice-bars card
/// (earnings progress) and the dark pill / square icon toolbar.
///  - Tab 0 ("Earn"): live lifetime, team, month, 2x2 tiles, link and team bars.
///  - Tab 1 ("Score"): score dashboard on the dark backdrop.
///  - Tab 2 ("Records"): live sales, team commissions and payouts ledger.
library;

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../screens/intro_guide.dart';
import 'package:flutter/services.dart';

import '../../data/earn_wallet.dart';
import '../../data/settings.dart';
import '../../theme/grove.dart';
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

// Da8Eg6WDEM0 palette.
const _kBg = Color(0xFF111111);
const _kText = Color(0xFFF4F1EC);
const _kSub = Color(0x8CF4F1EC); // 55% warm white, the "High Fashion" grey
const _kFaint = Color(0x52F4F1EC);
const _kEmber = Color(0xFFEE4E26);
const _kEmberDeep = Color(0xFFB9301A);
const _kFont = 'Outfit';

TextStyle _t(double size,
        {FontWeight w = FontWeight.w400,
        Color c = _kText,
        double h = 1.2,
        double ls = -0.1}) =>
    TextStyle(
        fontFamily: _kFont,
        fontSize: size,
        fontWeight: w,
        color: c,
        height: h,
        letterSpacing: ls);

enum _Tint { smoke, ember }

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
    return code.isEmpty
        ? 'https://nowssb.com'
        : 'https://nowssb.com/?ref=$code';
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
      backgroundColor: const Color(0xFF1A1A1A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: Color(0x1FFFFFFF)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(isRecords ? 'Filter records' : 'Filter Earn view',
                  style: _t(18, w: FontWeight.w500)),
              const SizedBox(height: 12),
              for (final (id, label) in options)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _GlassTap(
                    key: ValueKey('earn-v2-filter-opt-$id'),
                    tint: id == current ? _Tint.ember : _Tint.smoke,
                    radius: 16,
                    onTap: () => Navigator.of(ctx).pop(id),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
                      child: Row(children: [
                        Expanded(
                            child: Text(label,
                                style: _t(15,
                                    w: id == current
                                        ? FontWeight.w500
                                        : FontWeight.w400))),
                        _CheckSquare(checked: id == current),
                      ]),
                    ),
                  ),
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
    if (w.cash > 0 &&
        w.payoutRail.isNotEmpty &&
        widget.onRequestPayout != null) {
      widget.onRequestPayout!();
      return;
    }
    _openPayoutDetail();
  }

  @override
  Widget build(BuildContext context) {
    return EarnGuideGate(
      child: AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        key: const ValueKey('nowssb-earn-v2'),
        backgroundColor: groveOn ? const Color(0xFFF7F6F2) : _kBg,
        body: Stack(
          children: [
            if (groveOn) ...[
              const Positioned.fill(child: ColoredBox(color: Color(0xFFF7F6F2))),
              const Positioned.fill(child: SculptTreeBackdrop()),
              const Positioned.fill(child: GroveCornerFoliage()),
            ] else
              const Positioned.fill(child: _EmberBackdrop()),
            SafeArea(
              bottom: false,
              child: ListenableBuilder(
                listenable: Listenable.merge([
                  EconomyMirror.instance,
                  EarnWallet.instance,
                  Settings.instance,
                ]),
                builder: (context, _) {
                  final w = EconomyMirror.instance;
                  final wallet = EarnWallet.instance;
                  final target = math.max(1, w.nextSellerTarget);
                  final sold = w.wordsSold;
                  final progress = (sold / target).clamp(0.0, 1.0);
                  final ratePct = wallet.commissionPercent;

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
                                  padding: const EdgeInsets.fromLTRB(0, 10, 0, 88),
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 16),
                                      child: _TopTabs(
                                        activeIndex: _tabIndex,
                                        onSelect: (i) =>
                                            setState(() => _tabIndex = i),
                                      ),
                                    ),
                                    const SizedBox(height: 18),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 16),
                                      child: _FilterRow(
                                        label: _tabIndex == 1
                                            ? 'Earn Score'
                                            : _activeFilterLabel(),
                                        sub: _tabIndex == 1
                                            ? 'Rank targets'
                                            : _tabIndex == 2
                                                ? 'Tap to filter'
                                                : 'Tap to filter',
                                        onFilterTap: _tabIndex == 1
                                            ? () => _push(
                                                const EarnTargetsDetailPage())
                                            : _openFilterSheet,
                                        onCloseTap: () =>
                                            Navigator.of(context).maybePop(),
                                      ),
                                    ),
                                    // Room for the Lifetime card shadow so it
                                    // does not paint over the filter bar.
                                    const SizedBox(height: 16),
                                    if (_tabIndex == 0)
                                      _buildEarnBody(context,
                                          w: w,
                                          sold: sold,
                                          target: target,
                                          ratePct: ratePct)
                                    else if (_tabIndex == 1)
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 16),
                                        child: EarnScoreDashboardView(
                                          w: w,
                                          ratePct: ratePct,
                                          darkBackdrop: true,
                                          onOpenReferral: () => _push(
                                              const EarnReferralDetailPage()),
                                          onOpenPayout: _openPayoutDetail,
                                          onOpenTargets: () => _push(
                                              const EarnTargetsDetailPage()),
                                        ),
                                      )
                                    else
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 16),
                                        child: _buildRecordsBody(context, w),
                                      ),
                                    // Register card sits BELOW the Earn content,
                                    // never above the Earn / Score / Records header,
                                    // and only while not signed up for NowssB Earn.
                                    if (_tabIndex != 0)
                                      const Padding(
                                        padding: EdgeInsets.symmetric(horizontal: 16),
                                        child: EarnRegisterBelow(dark: true),
                                      ),
                                  ],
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
          ],
        ),
      ),
    ),
    );
  }

  Widget _buildEarnBody(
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

    final visible = _earnFilter == 'all'
        ? allCards
        : allCards.where((c) => c.group == _earnFilter).toList();

    final rows = <Widget>[];
    for (var i = 0; i < visible.length; i += 2) {
      final left = visible[i];
      final right = i + 1 < visible.length ? visible[i + 1] : null;
      if (i > 0) rows.add(const SizedBox(height: 10));
      rows.add(Row(
        children: [
          Expanded(child: _BentoMetricCard(spec: left)),
          const SizedBox(width: 10),
          Expanded(
              child: right != null
                  ? _BentoMetricCard(spec: right)
                  : const SizedBox.shrink()),
        ],
      ));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _LifetimeNodeCard(w: w, sold: sold, target: target),
        ),
        const SizedBox(height: 20),
        // 25 Dec canvas behind the restored cards and everything under them.
        Container(
          key: const ValueKey('earn-dec25-canvas'),
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
          decoration: const BoxDecoration(
            color: Color(0xFFECECEC),
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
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
              const EarnRegisterBelow(dark: false),
            ],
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
              child: _PrevBentoCard(
                spec: _TileSpec(
                  key: const ValueKey('earn-rec-lifetime'),
                  group: 'sales',
                  marks: const [NwsbMarks.trending, NwsbMarks.word],
                  title:
                      'Lifetime\n${FxBook.instance.formatCents(w.lifetimeCents)}',
                  sub: '${w.unitsSold} units',
                  checked: w.lifetimeCents > 0,
                  onTap: () => _push(const EarnSalesDetailPage()),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _PrevBentoCard(
                tint: _Tint.ember,
                spec: _TileSpec(
                  key: const ValueKey('earn-rec-available'),
                  group: 'payout',
                  marks: const [NwsbMarks.piggy, NwsbMarks.earn],
                  title: 'Available\n${FxBook.instance.formatCents(w.cash)}',
                  sub: w.holds > 0 ? '${w.holds} held' : 'Ready',
                  checked: w.cash > 0,
                  onTap: _openPayoutDetail,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _Glass(
          tint: _Tint.smoke,
          radius: 28,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: user != null
                ? EarnHistory(uid: user.uid, filter: _recordsFilter)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Sign in to view records',
                          style: _t(16, w: FontWeight.w500)),
                      const SizedBox(height: 6),
                      Text(
                        'Completed word sales, referral commissions, and payout transfers appear here.',
                        style: _t(13.5, c: _kSub, h: 1.4, ls: 0),
                      ),
                      const SizedBox(height: 14),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: _DarkPill(
                          key: const ValueKey('earn-v2-signin'),
                          icon: Icons.login_rounded,
                          label: 'Sign in',
                          filled: true,
                          onTap: () => NwsbSignInPage.open(context),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}

// ───────────────────────────── surfaces ─────────────────────────────

/// The Da8Eg6WDEM0 canvas: near-black with the faint dot grid of the app
/// screens, and the blurred ember glow the glass tiles float on (slides 1, 7).
class _EmberBackdrop extends StatelessWidget {
  const _EmberBackdrop();

  @override
  Widget build(BuildContext context) {
    return const RepaintBoundary(child: CustomPaint(painter: _EmberPainter()));
  }
}

class _EmberPainter extends CustomPainter {
  const _EmberPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    canvas.drawRect(Offset.zero & size, Paint()..color = _kBg);

    void blob(Offset c, double rx, double ry, Color color, double blur) {
      canvas.drawOval(
        Rect.fromCenter(center: c, width: rx * 2, height: ry * 2),
        Paint()
          ..color = color
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur),
      );
    }

    blob(Offset(w * 0.55, 250), w * 0.78, 250, const Color(0xFFE2401C), 70);
    blob(Offset(w * 0.12, 360), w * 0.42, 190, const Color(0xFFC72A14), 60);
    blob(Offset(w * 0.92, 120), w * 0.34, 150,
        const Color(0xFFFF8A3D).withValues(alpha: 0.85), 60);
    blob(Offset(w * 0.5, 40), w * 0.5, 90,
        const Color(0xFFF0A070).withValues(alpha: 0.55), 50);
    // The motion-blurred dark figure crossing the glow.
    blob(Offset(w * 0.66, 120), w * 0.12, 62,
        const Color(0xFF140603).withValues(alpha: 0.85), 22);
    blob(Offset(w * 0.6, 200), w * 0.24, 46,
        const Color(0xFF140603).withValues(alpha: 0.6), 30);
    blob(Offset(w * 0.6, 340), w * 0.2, 210,
        const Color(0xFF1A0905).withValues(alpha: 0.62), 40);
    blob(Offset(w * 0.2, 540), w * 0.5, 160,
        const Color(0xFF120806).withValues(alpha: 0.7), 60);

    final fade = Rect.fromLTWH(0, 330, w, 420);
    canvas.drawRect(
      fade,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x00111111), Color(0xFF111111)],
        ).createShader(fade),
    );
    canvas.drawRect(Rect.fromLTWH(0, 750, w, math.max(0, size.height - 750)),
        Paint()..color = _kBg);

    // Dot grid (app screens, slides 9-10).
    final dot = Paint()..color = Colors.white.withValues(alpha: 0.055);
    const step = 16.0;
    for (double y = 8; y < size.height; y += step) {
      for (double x = 8; x < w; x += step) {
        canvas.drawCircle(Offset(x, y), 0.8, dot);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _EmberPainter oldDelegate) => false;
}

BoxDecoration _glassDecoration(_Tint tint, double radius) {
  final ember = tint == _Tint.ember;
  return BoxDecoration(
    borderRadius: BorderRadius.circular(radius),
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: groveOn
          ? const [kGroveSage, kGroveDeep]
          : ember
          ? [
              const Color(0xFFF2592F).withValues(alpha: 0.66),
              const Color(0xFFB72E18).withValues(alpha: 0.52)
            ]
          : [
              const Color(0xFF2B2B2B).withValues(alpha: 0.66),
              const Color(0xFF151515).withValues(alpha: 0.74)
            ],
    ),
    border: Border.all(
        color: Colors.white.withValues(alpha: ember ? 0.17 : 0.09), width: 1),
  );
}

/// Frosted glass panel: blur + smoked or ember tint + hairline border + a soft
/// top sheen, exactly the tiles of Da8Eg6WDEM0.
class _Glass extends StatelessWidget {
  const _Glass({required this.tint, required this.child, this.radius = 18});
  final _Tint tint;
  final double radius;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.28),
              blurRadius: 26,
              offset: const Offset(0, 12)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 22, sigmaY: 22),
          child: DecoratedBox(
            decoration: _glassDecoration(tint, radius),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(radius),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.center,
                  colors: [
                    Colors.white.withValues(alpha: 0.07),
                    Colors.white.withValues(alpha: 0)
                  ],
                ),
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassTap extends StatelessWidget {
  const _GlassTap(
      {super.key,
      required this.tint,
      required this.child,
      required this.onTap,
      this.radius = 18});
  final _Tint tint;
  final double radius;
  final Widget child;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _Glass(
      tint: tint,
      radius: radius,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(radius),
          splashColor: Colors.white.withValues(alpha: 0.06),
          highlightColor: Colors.white.withValues(alpha: 0.04),
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: child,
        ),
      ),
    );
  }
}

/// The square check of the avatar tiles: empty smoked square, or white with a
/// black tick (Kori Theme).
class _CheckSquare extends StatelessWidget {
  const _CheckSquare({required this.checked});
  final bool checked;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        color: checked ? Colors.white : Colors.white.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(7),
        border: checked
            ? null
            : Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: checked
          ? const Icon(Icons.check_rounded, size: 16, color: Color(0xFF111111))
          : null,
    );
  }
}

// ───────────────────────────── header ─────────────────────────────

class _TopTabs extends StatelessWidget {
  const _TopTabs({required this.activeIndex, required this.onSelect});
  final int activeIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    const labels = ['Earn', 'Score', 'Records'];
    const keys = [
      'earn-v2-tab-earn',
      'earn-v2-tab-score',
      'earn-v2-tab-records'
    ];
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          for (var i = 0; i < labels.length; i++) ...[
            if (i > 0) const SizedBox(width: 22),
            GestureDetector(
              key: ValueKey(keys[i]),
              behavior: HitTestBehavior.opaque,
              onTap: () {
                HapticFeedback.selectionClick();
                onSelect(i);
              },
              child: AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 180),
                style: _t(36,
                    c: i == activeIndex
                        ? (groveOn ? kGroveInk : _kText)
                        : (groveOn ? kGroveDeep.withValues(alpha: 0.55) : _kText.withValues(alpha: 0.34)),
                    h: 1.1,
                    ls: -0.9),
                child: Text(labels[i]),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// "Train New Avatar / From custom dataset" wide row → the filter, with the
/// smoked square close button beside it.
class _FilterRow extends StatelessWidget {
  const _FilterRow(
      {required this.label,
      required this.sub,
      required this.onFilterTap,
      required this.onCloseTap});
  final String label;
  final String sub;
  final VoidCallback onFilterTap;
  final VoidCallback onCloseTap;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _GlassTap(
              key: const ValueKey('earn-v2-filter-pill'),
              tint: _Tint.smoke,
              radius: 18,
              onTap: onFilterTap,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                child: Row(
                  children: [
                    const SizedBox(
                        width: 30,
                        height: 24,
                        child: CustomPaint(painter: _FolderPainter())),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(label, style: _t(15.5, w: FontWeight.w500)),
                          const SizedBox(height: 2),
                          Text(sub,
                              style: _t(13.5, c: _kSub, w: FontWeight.w300)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(Icons.add_rounded,
                        size: 22, color: _kText.withValues(alpha: 0.72)),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 58,
            child: _GlassTap(
              key: const ValueKey('earn-v2-close-btn'),
              tint: _Tint.smoke,
              radius: 18,
              onTap: onCloseTap,
              child: Center(
                  child: Icon(Icons.close_rounded,
                      size: 20, color: _kText.withValues(alpha: 0.85))),
            ),
          ),
        ],
      ),
    );
  }
}

/// The white folder icon of the "Train New Avatar" row.
class _FolderPainter extends CustomPainter {
  const _FolderPainter();

  @override
  void paint(Canvas canvas, Size s) {
    final back = Path()
      ..moveTo(0, 3)
      ..quadraticBezierTo(0, 0, 3, 0)
      ..lineTo(s.width * 0.36, 0)
      ..lineTo(s.width * 0.46, s.height * 0.16)
      ..lineTo(s.width - 3, s.height * 0.16)
      ..quadraticBezierTo(
          s.width, s.height * 0.16, s.width, s.height * 0.16 + 3)
      ..lineTo(s.width, s.height - 3)
      ..quadraticBezierTo(s.width, s.height, s.width - 3, s.height)
      ..lineTo(3, s.height)
      ..quadraticBezierTo(0, s.height, 0, s.height - 3)
      ..close();
    canvas.drawPath(back, Paint()..color = const Color(0xFFBDBDBD));
    final front = RRect.fromRectAndRadius(
        Rect.fromLTWH(0, s.height * 0.3, s.width, s.height * 0.7),
        const Radius.circular(3));
    canvas.drawRRect(
      front,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFFFFF), Color(0xFFE2E2E2)],
        ).createShader(front.outerRect),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ───────────────────────────── lifetime node card ─────────────────────────────

/// The orange "VAE Decode" node card (slide 10): ember-to-brown gradient,
/// dot + title, hairline divider, rows with white / orange port dots.
class _LifetimeNodeCard extends StatelessWidget {
  const _LifetimeNodeCard(
      {required this.w, required this.sold, required this.target});
  final EconomyMirror w;
  final int sold;
  final int target;

  @override
  Widget build(BuildContext context) {
    final progress = (sold / target).clamp(0.0, 1.0);
    final team = w.teamCount;
    final amount = FxBook.instance.formatCents(w.lifetimeCents);
    return Container(
      key: const ValueKey('earn-lifetime-orb'),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
              color: const Color(0xFF6A1A0A).withValues(alpha: 0.45),
              blurRadius: 34,
              offset: const Offset(0, 16)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 22, sigmaY: 22),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: groveOn
                    ? const [kGroveSage, kGroveDeep, Color(0xFF4B7556)]
                    : [
                  const Color(0xFFC8401F).withValues(alpha: 0.86),
                  const Color(0xFF8E2C16).withValues(alpha: 0.82),
                  const Color(0xFFD9733E).withValues(alpha: 0.80),
                ],
                stops: const [0, 0.55, 1],
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.42),
                            shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                          child: Text('NowssB Earn',
                              style: _t(15.5, w: FontWeight.w500))),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                              color: Colors.white.withValues(alpha: 0.12)),
                        ),
                        child: Text('$sold of $target',
                            style: _t(12.5, c: _kText.withValues(alpha: 0.9))),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                      height: 1, color: Colors.white.withValues(alpha: 0.28)),
                  const SizedBox(height: 14),
                  Text('Lifetime',
                      style: _t(13.5, c: _kText.withValues(alpha: 0.78))),
                  const SizedBox(height: 2),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(amount, style: _t(38, h: 1.05, ls: -1.2)),
                  ),
                  const SizedBox(height: 14),
                  _PortRow(
                      color: Colors.white,
                      label: team == 1
                          ? 'Your team · 1 person'
                          : 'Your team · $team people'),
                  const SizedBox(height: 8),
                  EarnDailyBuilder(
                    builder: (context, daily) => _PortRow(
                      color: const Color(0xFFFF6A33),
                      label:
                          'This month ${FxBook.instance.formatCents(daily.monthCents)}',
                    ),
                  ),
                  const SizedBox(height: 14),
                  _ScrubTrack(progress: progress),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PortRow extends StatelessWidget {
  const _PortRow({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(
                color: Colors.black.withValues(alpha: 0.25), width: 2),
            boxShadow: [
              BoxShadow(color: color.withValues(alpha: 0.55), blurRadius: 10)
            ],
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
            child: Text(label,
                style: _t(14.5, c: _kText.withValues(alpha: 0.92)))),
      ],
    );
  }
}

/// The preview player's scrubbable timeline: thin white line, filled to the
/// live progress, with the white knob.
class _ScrubTrack extends StatelessWidget {
  const _ScrubTrack({required this.progress});
  final double progress;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 14,
      child: LayoutBuilder(builder: (context, c) {
        final x = (c.maxWidth - 14) * progress;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: 0,
              right: 0,
              top: 6,
              child: Container(
                  height: 2,
                  decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.24),
                      borderRadius: BorderRadius.circular(1))),
            ),
            Positioned(
              left: 0,
              width: x + 7,
              top: 6,
              child: Container(
                  height: 2,
                  decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(1))),
            ),
            Positioned(
              left: x,
              top: 0,
              child: Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withValues(alpha: 0.3),
                        blurRadius: 6)
                  ],
                ),
              ),
            ),
          ],
        );
      }),
    );
  }
}

// ───────────────────────────── avatar tiles ─────────────────────────────

class _TileSpec {
  const _TileSpec({
    required this.key,
    required this.group,
    required this.marks,
    required this.title,
    required this.sub,
    required this.checked,
    required this.onTap,
  });

  final Key key;
  final String group;
  final List<String> marks;
  final String title;
  final String sub;
  final bool checked;
  final VoidCallback onTap;
}

/// "Elena / High Fashion" tile: name, grey subtitle, square check top-right
/// and the frosted folder holding two white cards at the bottom.
class _AvatarTile extends StatelessWidget {
  const _AvatarTile({required this.spec, required this.tint});
  final _TileSpec spec;
  final _Tint tint;

  @override
  Widget build(BuildContext context) {
    return _GlassTap(
      key: spec.key,
      tint: tint,
      radius: 18,
      onTap: spec.onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 15, 12, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(spec.title,
                            maxLines: 1, style: _t(15.5, w: FontWeight.w500)),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        spec.sub,
                        style: _t(13.5,
                            w: FontWeight.w300,
                            c: tint == _Tint.ember
                                ? _kText.withValues(alpha: 0.62)
                                : _kSub),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                _CheckSquare(checked: spec.checked),
              ],
            ),
            const SizedBox(height: 18),
            const SizedBox(height: 14),
            Center(child: _FolderStack(marks: spec.marks)),
          ],
        ),
      ),
    );
  }
}

/// The frosted folder with two white cards peeking out, the cards carrying the
/// NowssB marks instead of portraits.
class _FolderStack extends StatelessWidget {
  const _FolderStack({required this.marks});
  final List<String> marks;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 100,
      height: 64,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 6,
            right: 6,
            top: 18,
            bottom: 0,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.28),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(6)),
              ),
            ),
          ),
          Positioned(
              left: 20,
              top: 4,
              child: Transform.rotate(
                  angle: -0.07, child: _MiniCard(mark: marks.first))),
          Positioned(
              right: 20,
              top: 2,
              child: Transform.rotate(
                  angle: 0.06, child: _MiniCard(mark: marks.last, dark: true))),
          Positioned(
            left: 0,
            right: 0,
            top: 28,
            bottom: 0,
            child: ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(6)),
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border(
                        top: BorderSide(
                            color: Colors.white.withValues(alpha: 0.9),
                            width: 1)),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.white.withValues(alpha: 0.34),
                        Colors.white.withValues(alpha: 0.58)
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniCard extends StatelessWidget {
  const _MiniCard({required this.mark, this.dark = false});
  final String mark;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 34,
      height: 44,
      decoration: BoxDecoration(
        color: const Color(0xFFF7F7F7),
        borderRadius: BorderRadius.circular(6),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.25),
              blurRadius: 6,
              offset: const Offset(0, 2))
        ],
      ),
      alignment: const Alignment(0, -0.62),
      child: NwsbIcon(mark,
          size: 15,
          color: dark ? const Color(0xFF111111) : const Color(0xFF555555),
          strokeWidth: 1.8),
    );
  }
}

// ───────────────────────────── toolbar cards ─────────────────────────────

/// Smoked glass card with the preview player's toolbar: dark pills with icon
/// + label, the primary one in white.
class _ToolbarCard extends StatelessWidget {
  const _ToolbarCard(
      {super.key,
      required this.title,
      required this.sub,
      required this.children});
  final String title;
  final String sub;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return _Glass(
      tint: _Tint.smoke,
      radius: 18,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 15, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Container(
                  width: 7,
                  height: 7,
                  decoration: const BoxDecoration(
                      color: _kEmber, shape: BoxShape.circle)),
              const SizedBox(width: 9),
              Expanded(child: Text(title, style: _t(15, w: FontWeight.w500))),
            ]),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.only(left: 16),
              child: Text(sub,
                  style: _t(13, c: _kSub, w: FontWeight.w300, h: 1.35, ls: 0)),
            ),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: children),
          ],
        ),
      ),
    );
  }
}

class _DarkPill extends StatelessWidget {
  const _DarkPill(
      {super.key,
      required this.icon,
      required this.label,
      required this.onTap,
      this.filled = false});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final fg = filled ? const Color(0xFF111111) : _kText;
    return Material(
      color: filled
          ? const Color(0xFFF2F0EC)
          : Colors.white.withValues(alpha: 0.07),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: filled
            ? BorderSide.none
            : BorderSide(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: fg),
              const SizedBox(width: 7),
              Flexible(
                  child:
                      Text(label, style: _t(13.5, c: fg, w: FontWeight.w500))),
            ],
          ),
        ),
      ),
    );
  }
}

// ───────────────────────────── prompt hero ─────────────────────────────

/// The floating earnings progress card, built from the prompt builder of
/// Da8Eg6WDEM0 (slides 4, 8, 9): stacked tabs behind (Target / Referral /
/// Team / Payout, the second in ember), the red-smoke glass card with the
/// headline, the voice-bars progress glyph and square glass buttons.
class _PromptHeroCard extends StatelessWidget {
  const _PromptHeroCard({
    required this.w,
    required this.sold,
    required this.target,
    required this.progress,
    required this.onTap,
    required this.onDismiss,
    required this.onOpenTargets,
    required this.onOpenReferral,
    required this.onOpenTeam,
    required this.onOpenPayout,
  });

  final EconomyMirror w;
  final int sold;
  final int target;
  final double progress;
  final VoidCallback onTap;
  final VoidCallback onDismiss;
  final VoidCallback onOpenTargets;
  final VoidCallback onOpenReferral;
  final VoidCallback onOpenTeam;
  final VoidCallback onOpenPayout;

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
        ? 'Tap to send cleared commission to your saved payout account.'
        : 'Share your referral link to earn commission & unlock promotion.';

    final tabs = <(String, String, VoidCallback)>[
      ('Target', '$sold of $target', onOpenTargets),
      ('Referral', w.code.isNotEmpty ? w.code : 'Share', onOpenReferral),
      ('Team', '${w.teamCount} in team', onOpenTeam),
      ('Payout', w.payoutRail.isNotEmpty ? 'Saved' : 'Set up', onOpenPayout),
    ];

    // Stacked prompt tabs peek out from behind the top of the card.
    return Stack(
      children: [
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          height: 70,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < tabs.length; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(top: i == 1 ? 0 : 7),
                    child: _PromptTab(
                        title: tabs[i].$1,
                        sub: tabs[i].$2,
                        ember: i == 1,
                        onTap: tabs[i].$3),
                  ),
                ),
              ],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 44),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withValues(alpha: 0.5),
                    blurRadius: 30,
                    offset: const Offset(0, 14)),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 26, sigmaY: 26),
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    key: const ValueKey('earn-v2-hero-card'),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      onTap();
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                            color: Colors.white.withValues(alpha: 0.14)),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            const Color(0xFF3A1A12).withValues(alpha: 0.9),
                            _kEmberDeep.withValues(alpha: 0.88),
                            const Color(0xFF2A1410).withValues(alpha: 0.92),
                          ],
                          stops: const [0, 0.48, 1],
                        ),
                      ),
                      padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(headline,
                                        style: _t(15, w: FontWeight.w500)),
                                    const SizedBox(height: 4),
                                    Text(caption,
                                        style: _t(12.5,
                                            c: _kSub,
                                            w: FontWeight.w300,
                                            h: 1.35,
                                            ls: 0)),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              _SquareGlassButton(
                                key: const ValueKey('earn-v2-hero-dismiss'),
                                icon: Icons.close_rounded,
                                size: 34,
                                onTap: onDismiss,
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              const _SquareGlassIcon(
                                  icon: Icons.chat_bubble_outline_rounded),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  children: [
                                    SizedBox(
                                      height: 22,
                                      width: double.infinity,
                                      child: CustomPaint(
                                          painter: _VoiceBarsPainter(
                                              progress: progress)),
                                    ),
                                    const SizedBox(height: 6),
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text.rich(
                                        TextSpan(children: [
                                          TextSpan(
                                              text: bigValue,
                                              style:
                                                  _t(15, w: FontWeight.w500)),
                                          TextSpan(
                                              text: '  $unitLabel',
                                              style: _t(12.5, c: _kSub)),
                                        ]),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              const _SquareGlassIcon(
                                  icon: Icons.arrow_outward_rounded),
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
      ],
    );
  }
}

class _PromptTab extends StatelessWidget {
  const _PromptTab(
      {required this.title,
      required this.sub,
      required this.ember,
      required this.onTap});
  final String title;
  final String sub;
  final bool ember;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 7, 6, 0),
        alignment: Alignment.topLeft,
        decoration: BoxDecoration(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: ember
                ? [const Color(0xFFB0563A), const Color(0xFF6E2C1C)]
                : [const Color(0xFF2E2E2E), const Color(0xFF222222)],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(title,
                    maxLines: 1, style: _t(12, w: FontWeight.w500))),
            FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(sub,
                    maxLines: 1, style: _t(10, c: _kSub, w: FontWeight.w300))),
          ],
        ),
      ),
    );
  }
}

class _SquareGlassIcon extends StatelessWidget {
  const _SquareGlassIcon({required this.icon});
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Icon(icon, size: 19, color: _kText.withValues(alpha: 0.85)),
    );
  }
}

class _SquareGlassButton extends StatelessWidget {
  const _SquareGlassButton(
      {super.key, required this.icon, required this.onTap, this.size = 44});
  final IconData icon;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.08),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(11),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(11),
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: SizedBox(
            width: size,
            height: size,
            child: Icon(icon, size: 17, color: _kText.withValues(alpha: 0.85))),
      ),
    );
  }
}

/// "Voice dialing…" glyph: rows of rounded dashes, the filled share in white
/// for the live progress, the rest faint.
class _VoiceBarsPainter extends CustomPainter {
  const _VoiceBarsPainter({required this.progress});
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    const rows = [
      [0.30, 0.70],
      [0.18, 0.56, 0.62, 0.86],
      [0.24, 0.48, 0.53, 0.60, 0.66, 0.80],
      [0.36, 0.64],
    ];
    final rowH = size.height / rows.length;
    final cut = size.width * progress;
    final on = Paint()
      ..color = Colors.white.withValues(alpha: 0.92)
      ..strokeWidth = rowH * 0.62
      ..strokeCap = StrokeCap.round;
    final off = Paint()
      ..color = Colors.white.withValues(alpha: 0.22)
      ..strokeWidth = rowH * 0.62
      ..strokeCap = StrokeCap.round;
    for (var r = 0; r < rows.length; r++) {
      final y = rowH * r + rowH / 2;
      final xs = rows[r];
      for (var i = 0; i + 1 < xs.length; i += 2) {
        final a = size.width * xs[i];
        final b = size.width * xs[i + 1];
        if (cut <= a) {
          canvas.drawLine(Offset(a, y), Offset(b, y), off);
        } else if (cut >= b) {
          canvas.drawLine(Offset(a, y), Offset(b, y), on);
        } else {
          canvas.drawLine(Offset(a, y), Offset(cut, y), on);
          canvas.drawLine(Offset(cut, y), Offset(b, y), off);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _VoiceBarsPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _RestoreHeroPill extends StatelessWidget {
  const _RestoreHeroPill({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _GlassTap(
      key: const ValueKey('earn-v2-hero-restore'),
      tint: _Tint.ember,
      radius: 14,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.graphic_eq_rounded, size: 16, color: _kText),
          const SizedBox(width: 7),
          Text('Progress', style: _t(13.5, w: FontWeight.w500)),
        ]),
      ),
    );
  }
}

// ───────────────────────────── score tab ─────────────────────────────

/// Score tab in the Da8Eg6WDEM0 language: the ember node card with the live
/// score, tier, scrub track and voice bars, then the 2x2 avatar tiles.
class _ScoreView extends StatelessWidget {
  const _ScoreView({
    required this.w,
    required this.ratePct,
    required this.onOpenReferral,
    required this.onOpenPayout,
    required this.onOpenTargets,
    required this.onOpenSales,
  });

  final EconomyMirror w;
  final int ratePct;
  final VoidCallback onOpenReferral;
  final VoidCallback onOpenPayout;
  final VoidCallback onOpenTargets;
  final VoidCallback onOpenSales;

  @override
  Widget build(BuildContext context) {
    final target = math.max(1, w.nextSellerTarget);
    final sold = w.wordsSold;
    final progress = (sold / target).clamp(0.0, 1.0);
    final score = (progress * 100).round();
    final status =
        sold >= target ? 'Target reached' : '${w.sellerTier} · On track';
    Widget pair(_TileSpec a, _TileSpec b) => IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(child: _AvatarTile(spec: a, tint: _Tint.smoke)),
            const SizedBox(width: 8),
            Expanded(child: _AvatarTile(spec: b, tint: _Tint.ember)),
          ]),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _GlassTap(
          key: const ValueKey('earn-score-hero'),
          tint: _Tint.ember,
          radius: 20,
          onTap: onOpenTargets,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(children: [
                  Container(
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.42),
                          shape: BoxShape.circle)),
                  const SizedBox(width: 10),
                  Expanded(
                      child: Text('NowssB Earn Score',
                          style: _t(15.5, w: FontWeight.w500))),
                  Text('SCORE',
                      style:
                          _t(12, c: _kText.withValues(alpha: 0.85), ls: 0.6)),
                ]),
                const SizedBox(height: 12),
                Container(
                    height: 1, color: Colors.white.withValues(alpha: 0.28)),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('$score',
                        style: _t(64, w: FontWeight.w300, h: 1.0, ls: -2.5)),
                    const SizedBox(width: 6),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 9),
                      child: Text('/ 100',
                          style: _t(15, c: _kText.withValues(alpha: 0.7))),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(status, style: _t(14, c: _kText.withValues(alpha: 0.85))),
                const SizedBox(height: 14),
                SizedBox(
                    height: 22,
                    child: CustomPaint(
                        painter: _VoiceBarsPainter(progress: progress))),
                const SizedBox(height: 14),
                _ScrubTrack(progress: progress),
                const SizedBox(height: 8),
                Row(children: [
                  Text('$sold words',
                      style: _t(12, c: _kText.withValues(alpha: 0.75))),
                  const SizedBox(height: 14),
                  Text('Goal $target',
                      style: _t(12, c: _kText.withValues(alpha: 0.75))),
                ]),
              ],
            ),
          ),
        ),
        const SizedBox(height: 22),
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 10),
          child: Text('Score details',
              style: _t(14, c: _kText.withValues(alpha: 0.82))),
        ),
        pair(
          _TileSpec(
            key: const ValueKey('earn-score-words'),
            group: 'sales',
            marks: const [NwsbMarks.word, NwsbMarks.bars],
            title: 'Words Sold',
            sub:
                '$sold words · Lifetime ${FxBook.instance.formatCents(w.lifetimeCents)}',
            checked: sold > 0,
            onTap: onOpenSales,
          ),
          _TileSpec(
            key: const ValueKey('earn-score-commission'),
            group: 'sales',
            marks: const [NwsbMarks.trending, NwsbMarks.crown],
            title: 'Commission',
            sub: '$ratePct% · Goal $target words',
            checked: ratePct > 0,
            onTap: onOpenTargets,
          ),
        ),
        const SizedBox(height: 8),
        pair(
          _TileSpec(
            key: const ValueKey('earn-score-referral'),
            group: 'referrals',
            marks: const [NwsbMarks.people, NwsbMarks.connectPair],
            title: 'Share Referral',
            sub: w.code.isNotEmpty
                ? 'Your code ${w.code}'
                : 'Sign in for your code',
            checked: w.code.isNotEmpty,
            onTap: onOpenReferral,
          ),
          _TileSpec(
            key: const ValueKey('earn-score-payout'),
            group: 'payout',
            marks: const [NwsbMarks.piggy, NwsbMarks.earn],
            title: 'Payout Account',
            sub: w.payoutRail.isNotEmpty
                ? '${FxBook.instance.formatCents(w.cash)} available'
                : 'Not set up',
            checked: w.payoutRail.isNotEmpty,
            onTap: onOpenPayout,
          ),
        ),
      ],
    );
  }
}

// ───────────────── previous Earn layout (before the Da8Eg6WDEM0 rewrite) ─────────────────
// Same boxes, grid, gaps and sizes as the previous NowssB Earn page
// (radius-32 bento boxes, min height 234, 10pt gaps, radius-28 action cards),
// drawn on the dark ember canvas, with the frosted folder holding the two
// tucked icon cards placed inside each box.

/// Previous bento box: badge pill top-right, the frosted folder in the open
/// middle, and the light two-line title at the bottom.
class _PrevBentoCard extends StatelessWidget {
  const _PrevBentoCard({required this.spec, this.tint = _Tint.smoke});
  final _TileSpec spec;
  final _Tint tint;

  @override
  Widget build(BuildContext context) {
    return _GlassTap(
      key: spec.key,
      tint: tint,
      radius: 32,
      onTap: spec.onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 234),
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                      color: Colors.white.withValues(alpha: 0.18), width: 0.85),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    spec.sub,
                    maxLines: 1,
                    style: _t(11.5,
                        w: FontWeight.w300,
                        c: _kText.withValues(alpha: 0.8),
                        ls: -0.1),
                  ),
                ),
              ),
            ),
            SizedBox(
              height: 104,
              child: Center(
                child: Transform.scale(
                    scale: 1.25, child: _FolderStack(marks: spec.marks)),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              spec.title,
              style: _t(21, w: FontWeight.w300, h: 1.18, ls: -0.5),
            ),
          ],
        ),
      ),
    );
  }
}

/// 25 Dec 2026 Earn card (`9a871aba`): milky glass, orb with a mark, badge.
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
          color: Colors.white.withValues(alpha: 0.92),
          child: InkWell(
            key: spec.key,
            onTap: spec.onTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: 234),
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(32),
                border: Border.all(color: Colors.white.withValues(alpha: 0.82)),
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
                                errorBuilder: (_, __, ___) =>
                                    const ColoredBox(color: Color(0xFFE8E8EE)),
                              ),
                              Center(
                                child: NwsbIcon(spec.mark,
                                    size: 20,
                                    color: Colors.white,
                                    strokeWidth: 1.6),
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
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w300,
                      height: 1.18,
                      letterSpacing: -0.5,
                      color: Color(0xFF2B2B2B),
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

/// 25 Dec 2026 referral / team card.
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
            color: Colors.white.withValues(alpha: 0.92),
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
                  color: Color(0xFF262626),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: Color(0xFF6B6B6B),
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 8, children: actions),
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
      color: filled ? const Color(0xFF1D1D1D) : Colors.white,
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
                  border: Border.all(color: const Color(0xFFE4E4E4)),
                ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon,
                  size: 15,
                  color: filled ? Colors.white : const Color(0xFF262626)),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: filled ? Colors.white : const Color(0xFF1D1D1D),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
