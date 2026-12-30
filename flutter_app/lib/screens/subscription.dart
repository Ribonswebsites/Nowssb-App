import 'package:nowssb/widgets/nowssb_icon.dart';
import 'ultra/ultra_kit.dart';
import 'dart:async';
import '../shell/tablet.dart';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import '../theme/grove.dart';

import '../theme/tokens.dart';
import '../widgets/glass_wrap.dart';
import '../admin/template/editable.dart';
import '../admin/layout/layout_sections.dart';
import '../data/billing_config.dart';
import '../data/play_subscriptions.dart';
import 'store/store_terms_sheet.dart';
import '../features/programs/store_extras.dart';

class SubscriptionScreen extends StatefulWidget {
  const SubscriptionScreen({super.key, this.initialTier});

  /// Billing tier id (e.g. 'frequency') to open on; null keeps the first plan.
  final String? initialTier;

  /// Index into the plan pager for a billing tier id; 0 when unknown or null.
  static int indexForTier(String? tier) {
    if (tier == null) return 0;
    final i = _SubscriptionScreenState.plans.indexWhere((p) => tierForPlanName(p.name) == tier);
    return i < 0 ? 0 : i;
  }

  /// Plan name shown at [indexForTier] (for tests and logs).
  static String planNameAt(int i) => _SubscriptionScreenState.plans[i].name;
  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen> {
  bool yearly = false;
  late int selected = SubscriptionScreen.indexForTier(widget.initialTier);
  late final PageController planController;

  @override
  void initState() {
    super.initState();
    planController = PageController(viewportFraction: 0.88, initialPage: selected);
    PlaySubscriptions.instance.addListener(_billingChanged);
    PlaySubscriptions.instance.start();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      askStoreTerms(
        context,
        which: 'subscription',
        head: 'Before you subscribe',
      );
    });
  }

  @override
  void dispose() {
    PlaySubscriptions.instance.removeListener(_billingChanged);
    planController.dispose();
    super.dispose();
  }

  void _billingChanged() {
    if (mounted) setState(() {});
  }

  static const plans = <_Plan>[
    _Plan(
      name: 'Free',
      detail: 'NowssB Edition',
      monthly: '30 days free',
      yearly: '30 days free',
      accent: Color(0xFFF1F1F4),
      front: 'assets/store/nowssb-store-mark.png',
      back: 'assets/store/nowssb-store-mark.png',
      benefits: [
        '30-day free trial',
        'Daily word discovery',
        'Essential meanings',
        'Try every frequency',
      ],
    ),
    _Plan(
      name: 'Resonance',
      detail: 'A deeper daily practice',
      monthly: '₹249 / month',
      yearly: '₹2,090 / year',
      accent: NwsbColors.mist,
      front: 'assets/store/nowssb-store-mark.png',
      back: 'assets/store/nowssb-store-mark.png',
      benefits: [
        'Unlimited word practice',
        'Resonance sound sessions',
        'Pronunciation scoring',
        'Personal practice history',
      ],
    ),
    _Plan(
      name: 'Frequency',
      detail: 'Every word and frequency',
      monthly: '₹499 / month',
      yearly: '₹4,190 / year',
      accent: Colors.white,
      front: 'assets/store/nowssb-store-mark.png',
      back: 'assets/store/nowssb-store-mark.png',
      benefits: [
        'Everything in Resonance',
        'Full frequency library',
        'Custom practice routines',
        'Advanced word meanings',
      ],
    ),
    _Plan(
      name: 'Frequency X',
      detail: 'The complete NowssB experience',
      monthly: '₹999 / month',
      yearly: '₹8,390 / year',
      accent: Color(0xFFF1F1F4),
      front: 'assets/store/nowssb-store-mark.png',
      back: 'assets/store/nowssb-store-mark.png',
      benefits: [
        'Everything in Frequency',
        'Priority Personal Coach',
        'Exclusive signature words',
        'Complete NowssB access',
      ],
    ),
  ];

  /// Google Play Billing only. The plan unlocks after /api/play/verify
  /// confirms the purchase with Google (lib/data/play_subscriptions.dart).
  Future<void> _subscribe(_Plan plan) async {
    final tier = tierForPlanName(plan.name);
    if (tier == null) {
      _say('The Free plan doesn\'t need a purchase.');
      return;
    }
    // The tier this account already has never starts a purchase, on either
    // billing period (Ribon, 16 Dec: a subscribed person still saw Subscribe).
    if (PlaySubscriptions.instance.holdsTier(tier)) {
      _say(PlaySubscriptions.instance.isActivePlan(tier, yearly: yearly)
          ? '${plan.name} is already your plan. Manage it in your device’s Subscriptions settings.'
          : '${plan.name} is already your plan. To change between monthly and yearly, use your device’s Subscriptions settings.');
      return;
    }
    final r = await PlaySubscriptions.instance.buy(tier, yearly: yearly);
    _say(r.message);
  }

  Future<void> _restore() async {
    final r = await PlaySubscriptions.instance.restore();
    _say(r.message);
  }

  // Runtime status messages are plain Text, not template copy (an
  // EditableLabel here made every message its own editor slot).
  void _say(String message) {
    if (!mounted || message.isEmpty) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// Price on the card. Play's price wins when it is actually different
  /// for the year. If Play sent the monthly amount for both, the yearly
  /// figure below is shown so the two switches are not the same number.
  String _shownPrice(_Plan plan) {
    final fallback = yearly ? plan.yearly : plan.monthly;
    final tier = tierForPlanName(plan.name);
    final play = _playPrice(plan);
    if (tier == null || play == null || play.isEmpty) return fallback;
    if (yearly) {
      final monthId = playPlanFor(tier, yearly: false)?.productId;
      final yearId = playPlanFor(tier, yearly: true)?.productId;
      final month = monthId == null ? null : PlaySubscriptions.instance.priceFor(monthId);
      final year = yearId == null ? null : PlaySubscriptions.instance.priceFor(yearId);
      if (month != null && year != null && month == year) return fallback;
    }
    return play;
  }

  /// Play's price for this card, in the buyer's currency, when Play gave one.
  String? _playPrice(_Plan plan) {
    final tier = tierForPlanName(plan.name);
    final p = tier == null ? null : playPlanFor(tier, yearly: yearly);
    if (p == null) return null;
    final price = PlaySubscriptions.instance.priceFor(p.productId);
    return price == null ? null : '$price / ${yearly ? 'year' : 'month'}';
  }

  Widget _playFooter() {
    final billing = PlaySubscriptions.instance;
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
      child: Column(
        children: [
          // Friend offer badge only. The link and share buttons live in Profile
          // (Earn → Reference), never on this page.
          const Padding(
            padding: EdgeInsets.only(bottom: 10),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              FriendDiscountBadge(kind: 'subscription'),
            ]),
          ),
          TextButton(
            onPressed: billing.busy ? null : _restore,
            child: Text(
              billing.busy ? 'Working…' : 'Restore purchases',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (ultraSimpleOn) return _ultraPlans(context);
    return _defaultPlans(context);
  }

  /// Normal #2 — Ultra Simple plans: light page, pill switch for monthly /
  /// yearly, one plain card per plan with a black pill Buy / Subscribe.
  Widget _ultraPlans(BuildContext context) {
    return Scaffold(
      key: const ValueKey('ultra-plans'),
      backgroundColor: groveOn ? const Color(0xFFF7F6F2) : U.bg,
      body: Stack(
        children: [
          if (groveOn) const Positioned.fill(child: SculptTreeBackdrop()),
          if (groveOn) const Positioned.fill(child: GroveCornerFoliage()),
          SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: PlaySubscriptions.instance,
          builder: (context, _) {
            final billing = PlaySubscriptions.instance;
            return ListView(
              padding: EdgeInsets.fromLTRB(
                  0, 0, 0, 28 + MediaQuery.paddingOf(context).bottom),
              children: [
                UTopBar(
                  title: 'Plans',
                  onBack: () => Navigator.of(context).maybePop(),
                ),
                const SizedBox(height: 8),
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: U.chip,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final o in const [(false, 'Monthly'), (true, 'Yearly')])
                          GestureDetector(
                            onTap: () => setState(() => yearly = o.$1),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 20, vertical: 9),
                              decoration: BoxDecoration(
                                color: yearly == o.$1
                                    ? U.chipInk
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(o.$2,
                                  style: uText(13.5, FontWeight.w600,
                                      color: yearly == o.$1
                                          ? Colors.white
                                          : U.ink2)),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                for (final plan in plans)
                  Builder(builder: (context) {
                    final tier = tierForPlanName(plan.name);
                    final current = tier != null && billing.holdsTier(tier);
                    final price = _shownPrice(plan);
                    return Container(
                      margin: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                            color: current ? U.chipInk : U.line,
                            width: current ? 1.6 : 1),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(plan.name,
                                    style: uText(19, FontWeight.w700)),
                              ),
                              if (current)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: U.chipInk,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text('Current',
                                      style: uText(11.5, FontWeight.w700,
                                          color: Colors.white)),
                                ),
                            ],
                          ),
                          Text(plan.detail,
                              style: uText(13, FontWeight.w500, color: U.muted)),
                          if (price.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(price, style: uText(16, FontWeight.w700)),
                          ],
                          const SizedBox(height: 10),
                          for (final b in plan.benefits)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const IconlyIcon(Icons.check_rounded,
                                      size: 17, color: U.ink),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(b,
                                        style: uText(13.5, FontWeight.w500,
                                            color: U.ink2)),
                                  ),
                                ],
                              ),
                            ),
                          if (tier != null && !current) ...[
                            const SizedBox(height: 8),
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: billing.busy ? null : () => _subscribe(plan),
                              child: Container(
                                height: 48,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: U.chipInk,
                                  borderRadius: BorderRadius.circular(24),
                                ),
                                child: Text('Subscribe',
                                    style: uText(15, FontWeight.w700,
                                        color: Colors.white)),
                              ),
                            ),
                          ],
                        ],
                      ),
                    );
                  }),
                const SizedBox(height: 14),
                Center(
                  child: TextButton(
                    onPressed: billing.busy ? null : _restore,
                    child: Text(
                        billing.busy ? 'Working…' : 'Restore purchases',
                        style: uText(13.5, FontWeight.w700)),
                  ),
                ),
                Center(
                  child: TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                          builder: (_) => const SubscriptionTermsScreen()),
                    ),
                    child: Text('Subscription terms',
                        style: uText(13, FontWeight.w600, color: U.muted)),
                  ),
                ),
              ],
            );
          },
        ),
          ),
        ],
      ),
    );
  }

  Widget _defaultPlans(BuildContext context) => Scaffold(
        backgroundColor: Colors.transparent,
        body: Stack(
          fit: StackFit.expand,
          children: [
            // No background video (Ribon, Dec 18): a plain dark background.
            if (groveOn) ...[
              const Positioned.fill(child: ColoredBox(color: Color(0xFFF7F6F2))),
              const Positioned.fill(child: SculptTreeBackdrop()),
              const Positioned.fill(child: GroveCornerFoliage()),
            ] else ...[
            const Positioned.fill(child: ColoredBox(color: Color(0xFF060C18))),
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xB0060C18),
                      Color(0x66060C18),
                      Color(0xF0060C18),
                    ],
                  ),
                ),
              ),
            ),
            ],
            SafeArea(
              child: CustomScrollView(slivers: [
                SliverAppBar(
                  pinned: true,
                  // Near-opaque so plan headings scrolling under the pinned
                  // title don't print on top of it.
                  backgroundColor: groveOn ? const Color(0xFFF7F6F2) : const Color(0xF2060C18),
                  surfaceTintColor: Colors.transparent,
                  leading: IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: IconlyIcon(Icons.arrow_back_rounded,
                        color: groveOn ? kGroveInk : Colors.white),
                  ),
                  title: EditableLabel('subscription.SubscriptionScreen', 'Subscription',
                      style: TextStyle(
                          color: groveOn ? kGroveInk : Colors.white, fontWeight: FontWeight.w800)),
                  centerTitle: true,
                ),
                // Server-driven order (Admin → UI Editor); bundled order by default.
                for (final w in layoutChildren(context, 'subscription', [
                  LSection('billing', 'Monthly / yearly switch', _billing()),
                  LSection('plans', 'Plans', _horizontalPlans()),
                ]))
                  SliverToBoxAdapter(child: w),
              ]),
            ),
          ],
        ),
      );

  Widget _billing() => Padding(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
      child: Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
              color: const Color(0xFF151D2B),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: Colors.white12)),
          child: Row(children: [
            _billingButton('Monthly', false),
            _billingButton('Yearly · Save 30%', true)
          ])));

  Widget _billingButton(String label, bool value) => Expanded(
      child: GestureDetector(
          onTap: () => setState(() => yearly = value),
          child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                  color: yearly == value
                      ? Colors.white
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(999)),
              child: EditableLabel('subscription.SubscriptionScreen', label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: yearly == value ? NwsbColors.deep : Colors.white70,
                      fontWeight: FontWeight.w800,
                      fontSize: 11)))));

  Widget _horizontalPlans() => Column(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(18, 20, 18, 10),
            child: Align(
              alignment: Alignment.centerLeft,
              child: EditableLabel('subscription.SubscriptionScreen', 'Choose your frequency',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w900)),
            ),
          ),
          SizedBox(
            height: 468,
            child: PageView.builder(
              controller: planController,
              itemCount: plans.length,
              onPageChanged: (i) => setState(() => selected = i),
              itemBuilder: (_, i) => Padding(
                padding: const EdgeInsets.fromLTRB(6, 0, 10, 0),
                child: _TierCard(
                  plan: plans[i],
                  yearly: yearly,
                  active: selected == i,
                  playPrice: _shownPrice(plans[i]),
                  current: tierForPlanName(plans[i].name) != null &&
                      PlaySubscriptions.instance.holdsTier(tierForPlanName(plans[i].name)!),
                  heldTier: PlaySubscriptions.instance.activeTier,
                  onSubscribe: () => _subscribe(plans[i]),
                ),
              ),
            ),
          ),
          const SizedBox.shrink(),
          _playFooter(),
          _legalBlock(context),
        ],
      );

  Widget _legalBlock(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(18, 22, 18, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GestureDetector(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const SubscriptionTermsScreen(),
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: BackdropFilter(
                  filter: ImageFilter.blur(
                    sigmaX: GlassWrap.blurSigma,
                    sigmaY: GlassWrap.blurSigma,
                  ),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
                    decoration: BoxDecoration(
                      color: GlassWrap.fill,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: GlassWrap.line),
                    ),
                    child: const Row(
                      children: [
                        IconlyIcon(Icons.description_outlined,
                            size: 16, color: Colors.white),
                        SizedBox(width: 10),
                        Expanded(
                          child: EditableLabel('subscription.SubscriptionScreen',
                            'Terms & Conditions',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        IconlyIcon(Icons.chevron_right_rounded,
                            size: 18, color: Color(0x99FFFFFF)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 22),
            const Center(
              child: EditableLabel('subscription.SubscriptionScreen',
                'NowssB\n© 2026 Adv. Sanjaykumar Gadge · Shabdapathy',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  height: 1.6,
                  color: Color(0x73FFFFFF),
                ),
              ),
            ),
          ],
        ),
      );
}

class _Plan {
  const _Plan({
    required this.name,
    required this.detail,
    required this.monthly,
    required this.yearly,
    required this.accent,
    required this.front,
    required this.back,
    required this.benefits,
  });

  final String name, detail, monthly, yearly, front, back;
  final Color accent;
  final List<String> benefits;
}

class _TierCard extends StatelessWidget {
  const _TierCard({
    required this.plan,
    required this.yearly,
    required this.active,
    required this.onSubscribe,
    this.playPrice,
    this.current = false,
    this.heldTier,
  });

  final _Plan plan;
  final bool yearly;
  final bool active;
  final VoidCallback onSubscribe;
  final String? playPrice;
  final bool current;

  /// The tier this account has now (null when none), so other tiers can say
  /// Upgrade or Switch plan instead of Subscribe.
  final String? heldTier;

  @override
  Widget build(BuildContext context) {
    final price = playPrice ?? (yearly ? plan.yearly : plan.monthly);
    final radius = BorderRadius.circular(kGlassRadius);
    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: GlassWrap.blurSigma,
          sigmaY: GlassWrap.blurSigma,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: GlassWrap.fill,
            borderRadius: radius,
            border: Border.all(
              color: active ? plan.accent.withValues(alpha: 0.55) : GlassWrap.line,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x57000000),
                blurRadius: 40,
                offset: Offset(0, 16),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 2, 4, 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Text(
                          plan.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            height: 1.05,
                            letterSpacing: -0.4,
                          ),
                        ),
                      ),
                      if (price.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        Text(
                          price,
                          style: TextStyle(
                            color: plan.accent,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Expanded(
                  child: Row(
                    children: [
                      Expanded(
                        flex: 11,
                        child: _FlipPhoto(
                          front: plan.front,
                          back: plan.back,
                          title: plan.name,
                          price: price,
                          active: active,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 13,
                        child: _Included(
                          plan: plan,
                          price: price,
                          current: current,
                          heldTier: heldTier,
                          onSubscribe: onSubscribe,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Included extends StatelessWidget {
  const _Included({
    required this.plan,
    required this.price,
    required this.onSubscribe,
    this.current = false,
    this.heldTier,
  });

  final _Plan plan;
  final String price;
  final VoidCallback onSubscribe;
  final bool current;
  final String? heldTier;

  /// Button words for this tier.
  String get _cta {
    if (current) return 'Your current plan';
    if (plan.name == 'Free') return 'Start free trial';
    final held = heldTier;
    final mine = tierForPlanName(plan.name);
    if (held == null || mine == null) return 'Subscribe';
    const rank = {'resonance': 1, 'frequency': 2, 'frequencyX': 3};
    return (rank[mine] ?? 0) > (rank[held] ?? 0) ? 'Upgrade' : 'Switch plan';
  }

  @override
  Widget build(BuildContext context) {
    final cta = _cta;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          plan.detail,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Color(0xB8FFFFFF),
            fontSize: 12,
            height: 1.3,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: GlassWrap.fill,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: GlassWrap.line),
          ),
          child: const EditableLabel('subscription.Included',
            "What's Included",
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.3,
            ),
          ),
        ),
        const SizedBox(height: 8),
        for (final f in plan.benefits)
          Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: IconlyIcon(Icons.check_circle, size: 14, color: plan.accent),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    f,
                    style: const TextStyle(
                      color: Color(0xF2FFFFFF),
                      fontSize: 11.5,
                      height: 1.25,
                    ),
                  ),
                ),
              ],
            ),
          ),
        const Spacer(),
        if (plan.name == 'Free' || price.isNotEmpty) ...[
          Text(
            plan.name == 'Free'
                ? 'No card required to start'
                : price,
            style: const TextStyle(
              color: Color(0x8CFFFFFF),
              fontSize: 10,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 8),
        ],
        if (current)
          // The tier this account already has: no Subscribe button at all,
          // just a plain badge (Ribon, Dec 18).
          Container(
            key: const ValueKey('subscription-current-plan'),
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: Colors.white54),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconlyIcon(Icons.check_rounded, size: 15, color: Colors.white),
                SizedBox(width: 6),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'Your current plan',
                      maxLines: 1,
                      softWrap: false,
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 11.5),
                    ),
                  ),
                ),
              ],
            ),
          )
        else
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: onSubscribe,
            style: ElevatedButton.styleFrom(
              backgroundColor: plan.accent,
              foregroundColor: NwsbColors.deep,
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: EditableLabel('subscription.Included',
                    cta,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontWeight: FontWeight.w900, fontSize: 11.5),
                  ),
                ),
                const SizedBox(width: 4),
                const IconlyIcon(Icons.arrow_forward_rounded, size: 15),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _FlipPhoto extends StatefulWidget {
  const _FlipPhoto({
    required this.front,
    required this.back,
    required this.title,
    required this.price,
    required this.active,
  });

  final String front, back, title, price;
  final bool active;

  @override
  State<_FlipPhoto> createState() => _FlipPhotoState();
}

class _FlipPhotoState extends State<_FlipPhoto>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  Timer? _auto;
  bool _back = false;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 720),
    );
    if (widget.active) _schedule();
  }

  @override
  void didUpdateWidget(covariant _FlipPhoto old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) _schedule();
    if (!widget.active && old.active && _back) _flip();
  }

  void _schedule() {
    _auto?.cancel();
    _auto = Timer(const Duration(milliseconds: 700), () {
      if (mounted && widget.active && !_back) _flip();
    });
  }

  void _flip() {
    if (_back) {
      _c.reverse();
    } else {
      _c.forward();
    }
    _back = !_back;
  }

  @override
  void dispose() {
    _auto?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _flip,
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, __) {
          final t = Curves.easeInOutCubic.transform(_c.value);
          final ang = t * math.pi;
          final showBack = t > 0.5;
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0014)
              ..rotateY(ang),
            child: showBack
                ? Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.rotationY(math.pi),
                    child: _face(widget.back),
                  )
                : _face(widget.front),
          );
        },
      ),
    );
  }

  Widget _face(String asset) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Stack(
        fit: StackFit.expand,
        children: [
          EditableImage.asset(
            asset,
            fit: BoxFit.cover,
            alignment: Alignment.centerLeft,
            errorBuilder: (_, __, ___) => const ColoredBox(color: Colors.black),
            slot: 'subscription.FlipPhoto',
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xB3000000),
                  Color(0x00000000),
                  Color(0x00000000),
                  Color(0xCC000000),
                ],
                stops: [0, 0.28, 0.55, 1],
              ),
            ),
          ),
          Positioned(
            left: 10,
            right: 10,
            top: 10,
            child: EditableLabel('subscription.FlipPhoto',
              widget.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w800,
                height: 1.1,
              ),
            ),
          ),
          if (widget.price.isNotEmpty)
            Positioned(
              left: 10,
              right: 10,
              bottom: 12,
              child: Text(
                widget.price,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class SubscriptionTermsScreen extends StatelessWidget {
  const SubscriptionTermsScreen({super.key});

  static const _sections = <(String, String)>[
    (
      'Plans and access',
      'NowssB offers Free, Resonance, Frequency and Frequency X. Each plan unlocks the word practice, player and library features listed on its card. Access lasts for the billing period you choose — monthly or yearly.',
    ),
    (
      'Free trial',
      'The Free plan includes a 30-day trial of NowssB. Unless you cancel before the trial ends, it converts to a paid plan at the then-current price. We will not charge you during the trial window.',
    ),
    (
      'Billing and renewal',
      'Paid plans renew automatically at the end of each month or year until you cancel. Subscriptions are billed in your local currency at the price shown at checkout. Taxes may apply where required.',
    ),
    (
      'Cancellation',
      'Cancel anytime in your device’s Subscriptions settings. Cancellation stops the next renewal. You keep access until the period you already paid for ends. Purchases are final once a period has started, except where local law says otherwise.',
    ),
    (
      'Language practice only',
      'Words, meanings and sound sessions in NowssB are for language, pronunciation and listening practice only.',
    ),
    (
      'Confidentiality',
      'Any information you share with us — practice history, requests, profile details — is kept strictly confidential and is never sold or shared with third parties.',
    ),
    (
      'Changes',
      'We may update these terms or plan features. Continued use after an update means you accept the new terms. The current version always lives on this page.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NwsbColors.deep,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // No background video (Ribon, Dec 18).
          const Positioned.fill(child: ColoredBox(color: Color(0xFF060C18))),
          const Positioned.fill(
            child: ColoredBox(color: Color(0xE0060C18)),
          ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 4, 16, 8),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const IconlyIcon(Icons.arrow_back_rounded,
                            color: Colors.white),
                      ),
                      const Expanded(
                        child: EditableLabel('subscription.SubscriptionTermsScreen',
                          'Terms & Conditions',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 48),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(kGlassRadius),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(
                            sigmaX: GlassWrap.blurSigma,
                            sigmaY: GlassWrap.blurSigma,
                          ),
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
                            decoration: BoxDecoration(
                              color: GlassWrap.fill,
                              borderRadius:
                                  BorderRadius.circular(kGlassRadius),
                              border: Border.all(color: GlassWrap.line),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                for (final s in _sections) ...[
                                  Text(
                                    s.$1,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    s.$2,
                                    style: const TextStyle(
                                      color: Color(0xC7FFFFFF),
                                      fontSize: 13,
                                      height: 1.55,
                                    ),
                                  ),
                                  const SizedBox(height: 18),
                                ],
                                const EditableLabel('subscription.SubscriptionTermsScreen',
                                  'NowssB · © 2026 Adv. Sanjaykumar Gadge · Shabdapathy',
                                  style: TextStyle(
                                    color: Color(0x73FFFFFF),
                                    fontSize: 11,
                                    height: 1.5,
                                  ),
                                ),
                                const SizedBox(height: 10),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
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

