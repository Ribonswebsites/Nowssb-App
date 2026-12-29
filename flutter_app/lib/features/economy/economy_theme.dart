import 'package:nowssb/widgets/nowssb_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_thinking_orbs/flutter_thinking_orbs.dart';

import '../../screens/nwsb_sign_in_sheet.dart';
import '../../screens/ultra/ultra_kit.dart';
import '../../widgets/app_thinking_loader.dart';
import '../../widgets/glass_system.dart';
import '../../widgets/glass_wrap.dart';
import '../coins/coins_screen.dart';
import '../../widgets/nwsb_coin_fly.dart';
import '../../widgets/nwsb_icon.dart';
import '../../widgets/program_shelf.dart';
import '../../theme/tokens.dart';
import '../../theme/grove.dart';
import 'economy_api.dart';
import 'money.dart';
import 'reward_fx.dart';
import 'reward_overlay.dart';
import '../../admin/template/editable.dart';

/// The shell every NowssB program page shares (PDF-2 §9): the app's
/// backdrop and brand back control, the page title, and the coin balance in
/// the bar — tap it to open Rewards · Wallet. [goodToKnow] adds the
/// "Good to know" line at the bottom of pages that are not tabbed programs.
class EconomyPage extends StatelessWidget {
  const EconomyPage({
    super.key,
    required this.title,
    required this.child,
    this.mark = NwsbMarks.word,
    this.action,
    this.banner,
    this.header,
    this.goodToKnow,
    this.goodToKnowLine,
    this.showBalance = true,
  });

  /// The one short line the Good to know bar shows; the full [goodToKnow]
  /// opens on tap. Empty: the first sentence of [goodToKnow].
  final String? goodToKnowLine;

  final String title;
  final Widget child;
  final String mark;
  final Widget? action;
  final Widget? banner;

  /// Replaces the default title row (coupons uses the home / title / avatar bar).
  final Widget? header;
  final String? goodToKnow;
  final bool showBalance;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: groveOn ? const Color(0xFFF7F6F2) : const Color(0xFFF7F7F7),
      body: Stack(
        children: [
          if (groveOn) const Positioned.fill(child: SculptTreeBackdrop()),
          if (groveOn) const Positioned.fill(child: GroveCornerFoliage()),
          SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 10),
              child: header ??
                  Row(
                    children: [
                      Semantics(
                        button: true,
                        label: 'Back',
                        child: GestureDetector(
                          onTap: () => Navigator.of(context).maybePop(),
                          behavior: HitTestBehavior.opaque,
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white,
                              boxShadow: [
                                BoxShadow(
                                  color: Color(0x12000000),
                                  blurRadius: 12,
                                  offset: Offset(0, 4),
                                ),
                              ],
                            ),
                            alignment: Alignment.center,
                            child: const IconlyIcon(
                              Icons.arrow_back_rounded,
                              size: 19,
                              color: Color(0xFF111111),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: EditableLabel(
                          'economy_theme.EconomyPage',
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: uText(
                            20,
                            FontWeight.w700,
                            color: const Color(0xFF111111),
                            spacing: -0.3,
                          ),
                        ),
                      ),
                      if (action != null) action!,
                      if (showBalance) const CoinBalancePill(),
                    ],
                  ),
            ),
            if (banner != null) banner!,
            Expanded(child: child),
            if (goodToKnow != null) _GoodToKnowBar(goodToKnow!, line: goodToKnowLine),
          ],
        ),
          ),
        ],
      ),
    );
  }
}

/// Live coin balance from the server wallet. Tap → Coins.
class CoinBalancePill extends StatefulWidget {
  const CoinBalancePill({super.key, this.onRewardsPage = false});

  /// On the Rewards page itself the pill doesn't link to it again.
  final bool onRewardsPage;

  @override
  State<CoinBalancePill> createState() => _CoinBalancePillState();
}

class _CoinBalancePillState extends State<CoinBalancePill> {
  // Coins from a win fly into this pill (reward_overlay.dart).
  final _anchor = GlobalKey();

  @override
  void initState() {
    super.initState();
    CoinPillAnchor.add(_anchor);
  }

  @override
  void dispose() {
    CoinPillAnchor.remove(_anchor);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: EconomyMirror.instance,
      builder: (context, _) {
        final m = EconomyMirror.instance;
        return GestureDetector(
          onTap: widget.onRewardsPage
              ? null
              : () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const CoinsScreen())),
          behavior: HitTestBehavior.opaque,
          child: Container(
            key: _anchor,
            margin: const EdgeInsets.only(left: 8),
            padding: const EdgeInsets.fromLTRB(6, 5, 12, 5),
            decoration: BoxDecoration(
              color: const Color(0x26000000),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: const Color(0x66E4C56A)),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const EditableImage.asset(NwsbCoinFly.disc, width: 22, height: 22, fit: BoxFit.contain, slot: 'economy_theme.CoinBalancePill'),
              const SizedBox(width: 6),
              Text(m.uid == null ? '\u2014' : '${m.coins}', style: const TextStyle(color: Color(0xFFE4C56A), fontWeight: FontWeight.w800, fontSize: 14)),
            ]),
          ),
        );
      },
    );
  }
}

class _GoodToKnowBar extends StatelessWidget {
  const _GoodToKnowBar(this.text, {this.line});
  final String text;
  final String? line;

  /// One short line: [line], else the first sentence of [text].
  String get short {
    if (line != null && line!.isNotEmpty) return line!;
    final i = text.indexOf('. ');
    return i < 0 ? text : text.substring(0, i + 1);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => showModalBottomSheet<void>(
        context: context,
        isDismissible: true,
        enableDrag: true,
        backgroundColor: const Color(0xFF0B0F16),
        builder: (context) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const EditableLabel('economy_theme.GoodToKnow', 'GOOD TO KNOW', style: TextStyle(color: Color(0xFFE4C56A), letterSpacing: 1.6, fontWeight: FontWeight.w800, fontSize: 12)),
              const SizedBox(height: 10),
              EditableLabel('economy_theme.GoodToKnowBar', text, style: const TextStyle(color: Color(0xCCFFFFFF), height: 1.5, fontSize: 13)),
            ]),
          ),
        ),
      ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 9, 16, 9),
        decoration: const BoxDecoration(color: Color(0xCC05070B), border: Border(top: BorderSide(color: Color(0x22FFFFFF)))),
        child: Row(children: [
          const IconlyIcon(Icons.info_outline_rounded, size: 15, color: Color(0xB3FFFFFF)),
          const SizedBox(width: 8),
          Expanded(child: Text('Good to know · $short', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xB3FFFFFF), fontSize: 12))),
          const IconlyIcon(Icons.chevron_right_rounded, size: 16, color: Color(0x8CFFFFFF)),
        ]),
      ),
    );
  }
}

class _Mark extends StatelessWidget {
  const _Mark(this.mark);
  final String mark;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      alignment: Alignment.center,
      decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
      child: NwsbIcon(mark, size: 20, color: Colors.black, strokeWidth: 1.6),
    );
  }
}

class BlackOffer extends StatelessWidget {
  const BlackOffer({
    super.key,
    required this.title,
    required this.mark,
    required this.line,
    this.progress = 0,
    this.onTap,
    this.selected = false,
  });

  final String title;
  final String mark;
  final String line;
  final double progress;
  final VoidCallback? onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final value = progress.clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GlassWrap(
        margin: EdgeInsets.zero,
        padding: const EdgeInsets.all(6),
        child: Material(
          color: Colors.black,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: selected ? const Color(0xFFE4C56A) : Colors.transparent,
                  width: 1.4,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      WhiteCircleOrb(size: 16, mark: mark),
                      const SizedBox(width: 10),
                      Expanded(
                        child: EditableLabel('economy_theme.BlackOffer',
                          title,
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: value),
                      duration: const Duration(milliseconds: 700),
                      curve: Curves.easeOutCubic,
                      builder: (context, v, _) => LinearProgressIndicator(
                        value: v,
                        minHeight: 4,
                        color: const Color(0xFFE4C56A),
                        backgroundColor: const Color(0x33FFFFFF),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Text(
                          line,
                          style: const TextStyle(color: Color(0xB3FFFFFF), fontSize: 12, height: 1.3),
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
    );
  }
}

class EconomyMessage extends StatelessWidget {
  const EconomyMessage({super.key, required this.title, required this.body, this.action, this.onAction, this.onLight = false});
  final String title;
  final String body;
  final String? action;
  final VoidCallback? onAction;

  /// Dark ink for pages that sit on white. The default stays light-on-dark.
  final bool onLight;

  @override
  Widget build(BuildContext context) {
    final titleColor = onLight ? const Color(0xFF1D1D1D) : Colors.white;
    final bodyColor = onLight ? const Color(0xFF4A4A52) : NwsbColors.mist;
    final iconColor = onLight ? const Color(0xFF1D1D1D) : NwsbColors.gold;
    return Padding(
        padding: const EdgeInsets.fromLTRB(8, 20, 8, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            NwsbIcon(NwsbMarks.word, color: iconColor, size: 36),
            const SizedBox(height: 14),
            EditableLabel('economy_theme.EconomyMessage', title, textAlign: TextAlign.center, style: TextStyle(color: titleColor, fontSize: 20, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            EditableLabel('economy_theme.EconomyMessage', body, textAlign: TextAlign.center, style: TextStyle(color: bodyColor, fontSize: 14.5, height: 1.45)),
            if (action != null) ...[
              const SizedBox(height: 16),
              GoldButton(label: action!, onTap: onAction),
            ],
          ],
        ),
    );
  }
}

class EconomySkeleton extends StatelessWidget {
  const EconomySkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (var i = 0; i < 4; i++)
          Container(
            height: 72,
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: const Color(0x18FFFFFF),
              borderRadius: BorderRadius.circular(18),
            ),
          ),
      ],
    );
  }
}

class CoinCount extends StatelessWidget {
  const CoinCount({super.key, required this.value, this.style});
  final int value;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const NwsbCoinDisc(size: 42),
        const SizedBox(width: 8),
        TweenAnimationBuilder<double>(
          tween: Tween(end: value.toDouble()),
          duration: const Duration(milliseconds: 650),
          curve: Curves.easeOutCubic,
          builder: (context, v, _) => Text(
            '${v.round()}',
            style: style ?? const TextStyle(fontSize: 42, color: Color(0xFF111111), fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

class MoneyCount extends StatelessWidget {
  const MoneyCount({super.key, required this.cents, this.style});
  final int cents;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: FxBook.instance,
      builder: (context, _) => Text(
        FxBook.instance.formatCents(cents),
        style: style ?? const TextStyle(color: Color(0xFF111111), fontSize: 22, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class GoldButton extends StatelessWidget {
  const GoldButton({
    super.key,
    required this.label,
    required this.onTap,
    this.filled = true,
  });

  final String label;
  final VoidCallback? onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          backgroundColor: filled ? const Color(0xFF111111) : const Color(0xFFF2F2F4),
          foregroundColor: filled ? Colors.white : const Color(0xFF111111),
          disabledForegroundColor: const Color(0xFF9A9AA2),
          padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
        ),
        child: EditableLabel(
          'economy_theme.GoldButton',
          label,
          style: uText(
            14.5,
            FontWeight.w700,
            color: filled ? Colors.white : const Color(0xFF111111),
            spacing: -0.1,
          ),
        ),
      ),
    );
  }
}

class EconomyNote extends StatelessWidget {
  const EconomyNote(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    return EditableLabel('economy_theme.EconomyNote', text, style: const TextStyle(color: Color(0xFF66666E), fontSize: 13, height: 1.4));
  }
}

Future<void> runPrivate(BuildContext context, Future<void> Function() action) async {
  final ok = await NwsbSignInPage.open(context);
  if (!ok || !context.mounted) return;
  await runEconomy(context, action);
}

Future<void> runEconomy(BuildContext context, Future<void> Function() action) async {
  try {
    await action();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: EditableLabel('economy_theme.shared', 'Done.')),
      );
    }
  } on EconomyException catch (e) {
    if (context.mounted) {
      final raw = e.message.toUpperCase();
      final text = EconomyApi.isMissing(e) || raw.contains('NOT_FOUND') || raw.contains('NOT FOUND')
          ? EconomyApi.switchingOnMessage
          : e.message;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: EditableLabel('economy_theme.shared', text),
          action: SnackBarAction(label: 'Retry', onPressed: () => runEconomy(context, action)),
        ),
      );
    }
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: EditableLabel('economy_theme.shared', 'That did not go through. Try again.')),
      );
    }
  }
}

/// Tap to take this page's coins. Nothing plays until the tap.
class CoinCollectCard extends StatefulWidget {
  const CoinCollectCard({super.key, required this.pageKey, required this.amount, required this.title});

  final String pageKey;
  final int amount;
  final String title;

  @override
  State<CoinCollectCard> createState() => _CoinCollectCardState();
}

class _CoinCollectCardState extends State<CoinCollectCard> {
  var _busy = false;
  String? _note;

  Future<void> _take() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      // Server-owned: one "visit a program page" credit per page per day.
      final r = await EconomyApi.call('reportAction', {'action': 'explore', 'key': widget.pageKey});
      final gained = coinsIn(r);
      if (!mounted) return;
      setState(() => _note = gained > 0 ? '+$gained coins' : (r['limit'] != null ? 'Today\u2019s page coins are all collected.' : 'Already collected today.'));
      if (gained > 0) await playCoins(context, gained, balanceAfter: balanceIn(r));
    } on EconomyException catch (e) {
      if (mounted) setState(() => _note = EconomyApi.isMissing(e) ? 'Switching on soon' : e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  int? get _serverAmount {
    final acts = ((EconomyMirror.instance.summary['today'] as Map?)?['actions'] as List?) ?? const [];
    for (final a in acts) {
      if (a is Map && a['id'] == 'explore') return (a['coins'] as num?)?.toInt();
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return GlassWrap(
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.all(6),
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
        decoration: BoxDecoration(
          color: Colors.black,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            const NwsbCoinDisc(size: 46),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  EditableLabel('economy_theme.CoinCollectCard', widget.title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                  Text(
                    _note ?? (_serverAmount == null ? 'Page coins' : '+$_serverAmount coins'),
                    style: const TextStyle(color: Color(0xFFE4C56A), fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
            FilledButton(
              onPressed: _busy ? null : _take,
              style: FilledButton.styleFrom(backgroundColor: const Color(0xFFE4C56A), foregroundColor: Colors.black),
              child: Text(_busy ? '…' : 'Collect'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Daily gift. The card lifts when tapped, then the coins fly. Nothing plays on open.
class GiftOpenCard extends StatefulWidget {
  const GiftOpenCard({super.key, this.pageKey = 'gift', this.amount = 10, this.title = 'Daily gift'});

  final String pageKey;
  final int amount;
  final String title;

  @override
  State<GiftOpenCard> createState() => _GiftOpenCardState();
}

class _GiftOpenCardState extends State<GiftOpenCard> with SingleTickerProviderStateMixin {
  late final AnimationController _lift;
  var _busy = false;
  String? _note;

  @override
  void initState() {
    super.initState();
    _lift = AnimationController(vsync: this, duration: const Duration(milliseconds: 720));
  }

  @override
  void dispose() {
    _lift.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    if (_busy) return;
    setState(() => _busy = true);
    RewardHaptics.tick();
    await _lift.forward(from: 0);
    if (!mounted) return;
    try {
      // Today's free gift box: the best box your minutes reached (server draw).
      final r = await EconomyApi.call('openDailyBox', {});
      if (!mounted) return;
      setState(() => _note = 'Opened. A new box comes tomorrow.');
      await celebrate(context, r, title: '${r['title'] ?? widget.title}');
    } on EconomyException catch (e) {
      if (mounted) setState(() => _note = EconomyApi.isMissing(e) ? 'Switching on soon' : e.message);
      _lift.reverse();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _busy ? null : _open,
      child: AnimatedBuilder(
        animation: _lift,
        builder: (context, _) {
          final t = _lift.value;
          final scale = t < 0.4 ? 1 - t * 0.15 : 1 + (t - 0.4) * 0.12;
          return Transform.translate(
            offset: Offset(0, -10 * t),
            child: Transform.scale(
              scale: scale.clamp(0.92, 1.08),
              child: GlassWrap(
                margin: EdgeInsets.zero,
                padding: const EdgeInsets.all(6),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                  decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                            alignment: Alignment.center,
                            child: const NwsbIcon(NwsbMarks.gift, size: 24, color: Colors.black),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                EditableLabel('economy_theme.GiftOpenCard', widget.title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                                Text(
                                  _note ?? 'Tap to open. Coins fly after it opens.',
                                  style: const TextStyle(color: Color(0xFFE4C56A), fontWeight: FontWeight.w700),
                                ),
                              ],
                            ),
                          ),
                          const NwsbCoinDisc(size: 36),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          value: t == 0 ? 0.08 : t,
                          minHeight: 3,
                          color: const Color(0xFFE4C56A),
                          backgroundColor: const Color(0x22FFFFFF),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
