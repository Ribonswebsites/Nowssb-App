import 'package:flutter/material.dart';
import '../../shell/tablet.dart' show isTablet;

import '../../screens/nwsb_sign_in_sheet.dart';
import '../../widgets/app_backdrop.dart';
import '../../widgets/nwsb_icon.dart';
import '../../data/app_haptics.dart';
import '../economy/economy_api.dart';
import '../programs/program_kit.dart';
import '../programs/earn_program.dart';
import '../coins/coins_screen.dart';
import '../earn/earn_kit.dart';
import '../earn/earn_start.dart';
import '../earn/earnings_screen.dart';
import '../account/account_kit.dart' show WhiteCircleBadges;
import '../economy/money.dart';

/// The NowssB Earn home (Ribon, Nov 30): your cash and coins, Payout and
/// Invite, one big "How Earn works" button, then one picture card per
/// section. Each card opens its own simple page ([EarnTabsPage]).
class CircleScreen extends StatefulWidget {
  const CircleScreen({super.key, this.initialTab});

  /// Opens one section on top (e.g. 'payouts'); back returns here.
  final String? initialTab;

  @override
  State<CircleScreen> createState() => _CircleScreenState();
}

class _CircleScreenState extends State<CircleScreen> {
  @override
  void initState() {
    super.initState();
    EarnData.prefetch();
    if (EconomyMirror.instance.summary.isEmpty && EconomyMirror.instance.uid != null) {
      EconomyMirror.instance.refresh().catchError((Object _) {});
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final id = widget.initialTab;
      if (id != null) {
        _open(id);
      } else {
        EarnIntro.once(context, 'earn');
      }
    });
  }

  void _open(String id) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => EarnTabsPage(initialTab: id)));

  void _how() => EarnIntro.show(context, 'earn', onGuide: () => _open('start'));

  @override
  Widget build(BuildContext context) {
    return EarnShell(
      header: EarnHey(onBack: () => Navigator.of(context).maybePop(), onHelp: _how),
      children: [
        const SizedBox(height: 20),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            LayoutBuilder(builder: (context, c) {
              final actions = EarnActions(onPayout: () => showEarnPayoutSheet(context), onInvite: () => shareEarnInvite(context));
              final how = EarnHowButton(onTap: () => _open('start'));
              // Tablet with room: balances beside the actions, one row.
              if (isTablet(context) && c.maxWidth >= 860) {
                return Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                  const Expanded(flex: 5, child: EarnBalances()),
                  const SizedBox(width: 16),
                  Expanded(
                    flex: 4,
                    child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [actions, const SizedBox(height: 12), how]),
                  ),
                ]);
              }
              return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const EarnBalances(),
                const SizedBox(height: 12),
                actions,
                const SizedBox(height: 12),
                how,
              ]);
            }),
            const SizedBox(height: 24),
            const Text('Explore Earn', style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800, letterSpacing: -0.3)),
          ]),
        ),
        const SizedBox(height: 4),
        if (isTablet(context))
          // Tablet: a grid of picture cards at the photos' own near-square
          // shape (they are square or portrait), so each shows its subject
          // instead of a thin strip cropped from the middle.
          LayoutBuilder(builder: (context, c) {
            final w = c.maxWidth - 32;
            final cols = w >= 1300 ? 4 : w >= 860 ? 3 : 2;
            const gap = 14.0;
            final tile = (w - gap * (cols - 1)) / cols;
            return Padding(
              key: const ValueKey('earn-grid'),
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Wrap(spacing: gap, runSpacing: gap, children: [
                for (final s in kEarnSections)
                  SizedBox(
                    width: tile,
                    height: tile * 1.05,
                    child: EarnImageCard(key: ValueKey('earn-card-${s.id}'), section: s, onTap: () => _open(s.id), inGrid: true),
                  ),
              ]),
            );
          })
        else
          for (final s in kEarnSections)
            EarnImageCard(key: ValueKey('earn-card-${s.id}'), section: s, onTap: () => _open(s.id)),
      ],
    );
  }
}

/// The Earn page frame: black, the app film, a soft dark wash, the header
/// and a scroll of [children].
class EarnShell extends StatelessWidget {
  const EarnShell({super.key, required this.header, required this.children});
  final Widget header;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return WhiteCircleBadges(
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(fit: StackFit.expand, children: [
          const Positioned.fill(child: AppBackdrop()),
          const Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xB3000000), Color(0xD1000000), Color(0xE6000000)],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(0, 12, 0, 40),
              children: [
                Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: header),
                ...children,
              ],
            ),
          ),
        ]),
      ),
    );
  }
}

/// The white card with cash you can withdraw and your coins.
class EarnBalances extends StatelessWidget {
  const EarnBalances({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([EconomyMirror.instance, FxBook.instance]),
        builder: (context, _) {
          final m = EconomyMirror.instance;
          final live = m.live && m.uid != null;
          return EarnBalanceCard(
            left: EarnBalance(
              key: const ValueKey('earn-balance-cash'),
              label: 'Cash',
              mark: NwsbMarks.earn,
              value: Text(FxBook.instance.formatCents(live ? m.cash : 0), maxLines: 1, style: kEarnInkBig),
              sub: live ? 'Ready to withdraw' : 'Sign in to see',
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const EarningsScreen())),
            ),
            right: EarnBalance(
              key: const ValueKey('earn-balance-coins'),
              label: 'Coins',
              coin: true,
              value: Text('${live ? m.coins : 0}', maxLines: 1, style: kEarnInkBig),
              sub: live ? 'Use them on words' : 'Sign in to see',
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const CoinsScreen())),
            ),
          );
        },
      );
}

/// One Earn section on its own page: back, the section's picture and name,
/// then its one idea and one main button. Opens instantly from the kept
/// data; the first open shows that section's intro cards once.
class EarnTabsPage extends StatefulWidget {
  const EarnTabsPage({super.key, required this.initialTab});
  final String initialTab;

  @override
  State<EarnTabsPage> createState() => _EarnTabsPageState();
}

class _EarnTabsPageState extends State<EarnTabsPage> {
  @override
  void initState() {
    super.initState();
    EarnData.prefetch();
    if (EconomyMirror.instance.summary.isEmpty && EconomyMirror.instance.uid != null) {
      EconomyMirror.instance.refresh().catchError((Object _) {});
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) EarnIntro.once(context, _tab.id);
    });
  }

  ProgramTab get _tab => kEarnSpec.tabs[earnTabIndex(widget.initialTab)];

  void _go(String id) {
    if (id == _tab.id) return;
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => EarnTabsPage(initialTab: id)));
  }

  @override
  Widget build(BuildContext context) {
    final tab = _tab;
    final sec = earnSection(tab.id);
    return ProgramTabsScope(
      go: _go,
      child: EarnShell(
        header: Row(children: [
          EarnBackSquare(onTap: () => Navigator.of(context).maybePop()),
          const SizedBox(width: 12),
          Expanded(
            child: Text(sec.title, key: const ValueKey('earn-page-title'), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800, height: 1.15, letterSpacing: -0.3)),
          ),
          const SizedBox(width: 8),
          EarnCircleButton(key: const ValueKey('earn-help'), icon: Icons.question_mark_rounded, label: 'How this works', onTap: () => EarnIntro.show(context, tab.id), glass: true, size: 40),
        ]),
        children: [
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: SizedBox(
                  height: isTablet(context) ? 280 : 150,
                  child: Stack(fit: StackFit.expand, children: [
                    isTablet(context) ? Image.asset(sec.art, fit: BoxFit.cover, alignment: const Alignment(0, -0.3), errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFF1A1A1E))) : earnArt(sec.art),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x00000000), Color(0xCC000000)]),
                      ),
                    ),
                    Positioned(
                      left: 16,
                      right: 16,
                      bottom: 14,
                      child: Text(sec.line, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700, height: 1.3)),
                    ),
                  ]),
                ),
              ),
              const SizedBox(height: 16),
              ListenableBuilder(
                listenable: EconomyMirror.instance,
                builder: (context, _) {
                  final m = EconomyMirror.instance;
                  if (m.uid == null && tab.id != 'start' && tab.id != 'rules') {
                    return PCard(children: [
                      const Text('Sign in to see your Earn account.', style: TextStyle(color: kEarnSoft, height: 1.4)),
                      const SizedBox(height: 10),
                      EarnActionButton(key: const ValueKey('earn-page-signin'), label: 'Sign in', icon: Icons.login_rounded, onTap: () => NwsbSignInPage.open(context)),
                    ]);
                  }
                  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: tab.build(context, m.summary));
                },
              ),
            ]),
          ),
        ],
      ),
    );
  }
}

/// One big picture card on the Earn home: the section's photo across the
/// card, its name and one plain line over a dark fade, a white arrow.
class EarnImageCard extends StatelessWidget {
  const EarnImageCard({super.key, required this.section, required this.onTap, this.inGrid = false});
  final EarnSection section;
  final VoidCallback onTap;

  /// A tablet grid tile: fills its cell, no own margin.
  final bool inGrid;

  @override
  Widget build(BuildContext context) => Padding(
        padding: inGrid ? EdgeInsets.zero : const EdgeInsets.fromLTRB(16, 6, 16, 6),
        child: Semantics(
          button: true,
          label: section.title,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              AppHaptics.selection();
              onTap();
            },
            child: Container(
              constraints: const BoxConstraints(minHeight: 150),
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: const Color(0xF0111114),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: const Color(0x33FFFFFF)),
              ),
              child: Stack(children: [
                // Tablet tiles are near-square: keep the subject (upper
                // middle of these photos) in frame.
                Positioned.fill(child: inGrid ? Image.asset(section.art, fit: BoxFit.cover, alignment: const Alignment(0, -0.2), errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFF1A1A1E))) : earnArt(section.art)),
                const Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x1A000000), Color(0x8C000000), Color(0xE6000000)],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 64, 12, 14),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                        Text(section.title, style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w900, height: 1.1)),
                        const SizedBox(height: 4),
                        Text(section.line, style: const TextStyle(color: Color(0xD9FFFFFF), fontSize: 13.5, height: 1.3)),
                      ]),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      width: 44,
                      height: 44,
                      decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                      child: const Icon(Icons.arrow_forward_rounded, color: kEarnInk, size: 22),
                    ),
                  ]),
                ),
              ]),
            ),
          ),
        ),
      );
}
