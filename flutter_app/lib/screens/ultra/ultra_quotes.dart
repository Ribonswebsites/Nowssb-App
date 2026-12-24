/// Ultra Simple — Quotes section card on home, the Quotes page and the
/// full-screen reading view.
///
/// Restyled to Ribon's reference (Instagram Dfpb3nBjAY5, Dec 24): soft
/// gradient glass cards — slate blue at the top melting into lavender and a
/// warm coral glow at the bottom — with a small light label at the top left,
/// a large light italic quote, a small caption underneath, a dotted waveform
/// and a frosted-glass pill button. The Quotes page sits on the dark, blurred
/// light-beam backdrop from the same reference, with dusty-rose frosted
/// glass quote cards.
library;

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/nowssb_quotes.dart';
import 'ultra_kit.dart';

const String kQuotesSunsetAsset = 'assets/images/quotes_sunset_bg.jpg';
const String kQuotesNightAsset = 'assets/images/quotes_night_bg.jpg';

const _white = Colors.white;
final _whiteSoft = Colors.white.withValues(alpha: 0.72);
final _whiteFaint = Colors.white.withValues(alpha: 0.55);

TextStyle _qSans(
  double size,
  FontWeight weight, {
  Color color = _white,
  double? height,
  double? spacing,
  bool italic = false,
}) =>
    uText(size, weight, color: color, height: height, spacing: spacing)
        .copyWith(fontStyle: italic ? FontStyle.italic : FontStyle.normal);

String _longDate(DateTime d) {
  const months = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];
  const days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
  return '${days[d.weekday - 1]}, ${d.day} ${months[d.month - 1]}';
}

void _openQuotesPage(BuildContext context, {DateTime? now}) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => UltraQuotesPage(nowOverride: now)),
  );
}

class _SunsetArt extends StatelessWidget {
  const _SunsetArt();

  @override
  Widget build(BuildContext context) => Image.asset(
        kQuotesSunsetAsset,
        fit: BoxFit.cover,
        alignment: Alignment.center,
        errorBuilder: (_, __, ___) => const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF2E3F66), Color(0xFF8C7FA8), Color(0xFFE39A86), Color(0xFFF08A55)],
            ),
          ),
        ),
      );
}

class _NightBackdrop extends StatelessWidget {
  const _NightBackdrop();

  @override
  Widget build(BuildContext context) => Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: Color(0xFF0B0D12)),
          Image.asset(
            kQuotesNightAsset,
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
            errorBuilder: (_, __, ___) => const SizedBox.shrink(),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.10),
                  Colors.black.withValues(alpha: 0.35),
                  Colors.black.withValues(alpha: 0.55),
                ],
              ),
            ),
          ),
        ],
      );
}

class _GlassCircle extends StatelessWidget {
  const _GlassCircle({
    super.key,
    required this.icon,
    required this.onTap,
    required this.tooltip,
    this.size = 40,
    this.active = false,
    this.dim = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String tooltip;
  final double size;
  final bool active;
  final bool dim;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: tooltip,
        child: Tooltip(
          message: tooltip,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: ClipOval(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: active ? Colors.white.withValues(alpha: 0.92) : Colors.white.withValues(alpha: 0.12),
                    border: Border.all(color: Colors.white.withValues(alpha: active ? 0.9 : 0.30)),
                  ),
                  child: Icon(
                    icon,
                    size: size * 0.48,
                    color: active
                        ? const Color(0xFF2A2326)
                        : Colors.white.withValues(alpha: dim ? 0.35 : 0.95),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

class _GlassPill extends StatelessWidget {
  const _GlassPill({
    super.key,
    required this.label,
    required this.onTap,
    this.trailing,
  });

  final String label;
  final VoidCallback onTap;
  final IconData? trailing;

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(30),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(30),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withValues(alpha: 0.26),
                    Colors.white.withValues(alpha: 0.10),
                  ],
                ),
                border: Border.all(color: Colors.white.withValues(alpha: 0.42)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _qSans(13.5, FontWeight.w500)),
                  ),
                  if (trailing != null) ...[
                    const SizedBox(width: 6),
                    Icon(trailing, size: 16, color: _white),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
}

class _DotWave extends StatelessWidget {
  const _DotWave({this.width = 150, this.height = 22, this.seed = 3});
  final double width;
  final double height;
  final int seed;

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size(width, height),
        painter: _DotWavePainter(seed),
      );
}

class _DotWavePainter extends CustomPainter {
  _DotWavePainter(this.seed);
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    const cols = 44;
    const rows = 7;
    final dx = size.width / (cols - 1);
    final dy = size.height / (rows - 1);
    final p = Paint()..color = Colors.white.withValues(alpha: 0.78);
    final mid = (rows - 1) / 2;
    for (var c = 0; c < cols; c++) {
      final t = c / cols;
      final env = 0.25 +
          0.75 *
              (0.5 + 0.5 * math.sin(t * math.pi * 3.1 + seed)) *
              (0.55 + 0.45 * math.sin(t * math.pi * 7.3 + seed * 1.7)).abs();
      final half = (env * mid).clamp(0.0, mid);
      for (var r = 0; r < rows; r++) {
        if ((r - mid).abs() <= half + 0.01) {
          canvas.drawCircle(Offset(c * dx, r * dy), 1.15, p);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DotWavePainter old) => old.seed != seed;
}

Future<void> copyQuote(BuildContext context, NowssbQuote q) async {
  await Clipboard.setData(ClipboardData(text: q.text));
  if (!context.mounted) return;
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  late final OverlayEntry entry;
  entry = OverlayEntry(builder: (_) => const _CopiedPill());
  overlay.insert(entry);
  Timer(const Duration(milliseconds: 1600), () {
    if (entry.mounted) entry.remove();
  });
}

class _CopiedPill extends StatelessWidget {
  const _CopiedPill();

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Positioned(
      left: 0,
      right: 0,
      bottom: bottom + 36,
      child: IgnorePointer(
        child: Center(
          child: Material(
            color: Colors.transparent,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              builder: (_, v, child) => Opacity(
                opacity: v,
                child: Transform.translate(offset: Offset(0, 8 * (1 - v)), child: child),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                  child: Container(
                    key: const ValueKey('quotes-copied-pill'),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.check_rounded, size: 16, color: Color(0xFF2A2326)),
                        const SizedBox(width: 7),
                        Text('Copied', style: uText(13, FontWeight.w500, color: const Color(0xFF2A2326))),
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

mixin _SavedListener<T extends StatefulWidget> on State<T> {
  void initSaved() {
    SavedQuotes.instance.addListener(_savedChanged);
    SavedQuotes.instance.ensureLoaded();
  }

  void disposeSaved() => SavedQuotes.instance.removeListener(_savedChanged);

  void _savedChanged() {
    if (mounted) setState(() {});
  }
}

class UltraQuotesCard extends StatefulWidget {
  const UltraQuotesCard({super.key, this.nowOverride});
  final DateTime? nowOverride;

  @override
  State<UltraQuotesCard> createState() => _UltraQuotesCardState();
}

class _UltraQuotesCardState extends State<UltraQuotesCard> with _SavedListener {
  @override
  void initState() {
    super.initState();
    initSaved();
  }

  @override
  void dispose() {
    disposeSaved();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = widget.nowOverride ?? DateTime.now();
    final q = quoteOfDay(widget.nowOverride);
    final saved = SavedQuotes.instance.isSaved(q.id);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: GestureDetector(
        key: const ValueKey('ultra-quotes-card'),
        behavior: HitTestBehavior.opaque,
        onTap: () => _openQuotesPage(context, now: widget.nowOverride),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(40),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF3A3F6B).withValues(alpha: 0.22),
                blurRadius: 28,
                offset: const Offset(0, 14),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(40),
            child: Stack(
              children: [
                const Positioned.fill(child: _SunsetArt()),
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(40),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 22, 18, 22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text('Quote of the day',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: _qSans(13.5, FontWeight.w400, color: _whiteSoft)),
                          ),
                          const SizedBox(width: 8),
                          _GlassCircle(
                            key: const ValueKey('ultra-quotes-card-save'),
                            icon: saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                            tooltip: saved ? 'Remove from saved' : 'Save quote',
                            active: saved,
                            size: 36,
                            onTap: () => SavedQuotes.instance.toggle(q.id),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        q.text,
                        key: const ValueKey('ultra-quotes-card-text'),
                        style: _qSans(30, FontWeight.w400, italic: true, height: 1.16, spacing: -0.4),
                      ),
                      const SizedBox(height: 12),
                      Text('${q.theme.label} · ${_longDate(now)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _qSans(12.5, FontWeight.w400, color: _whiteSoft)),
                      const SizedBox(height: 22),
                      Center(child: _DotWave(width: 160, height: 22, seed: q.id.length)),
                      const SizedBox(height: 22),
                      Center(
                        child: _GlassPill(
                          label: 'Read all quotes',
                          trailing: Icons.arrow_forward_rounded,
                          onTap: () => _openQuotesPage(context, now: widget.nowOverride),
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

class UltraQuotesPage extends StatefulWidget {
  const UltraQuotesPage({super.key, this.nowOverride});
  final DateTime? nowOverride;

  @override
  State<UltraQuotesPage> createState() => _UltraQuotesPageState();
}

class _UltraQuotesPageState extends State<UltraQuotesPage> with _SavedListener {
  String _filter = 'All';
  int _featuredOffset = 0;

  DateTime get _now => widget.nowOverride ?? DateTime.now();

  @override
  void initState() {
    super.initState();
    initSaved();
  }

  @override
  void dispose() {
    disposeSaved();
    super.dispose();
  }

  NowssbQuote get _featured =>
      kNowssbQuotes[(quoteOfDayIndex(_now) + _featuredOffset) % kNowssbQuotes.length];

  void _openFocus(List<NowssbQuote> list, NowssbQuote q) {
    final i = list.indexWhere((e) => e.id == q.id);
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 320),
        reverseTransitionDuration: const Duration(milliseconds: 240),
        pageBuilder: (_, __, ___) =>
            UltraQuoteFocusPage(quotes: list.isEmpty ? [q] : list, initialIndex: i < 0 ? 0 : i),
        transitionsBuilder: (_, a, __, child) => FadeTransition(
          opacity: CurvedAnimation(parent: a, curve: Curves.easeOut),
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final saved = SavedQuotes.instance.ids;
    final list = quotesForFilter(_filter, saved);
    final featured = _featured;
    final featuredSaved = saved.contains(featured.id);

    return Scaffold(
      key: const ValueKey('ultra-quotes-page'),
      backgroundColor: const Color(0xFF0B0D12),
      body: Stack(
        fit: StackFit.expand,
        children: [
          const _NightBackdrop(),
          SafeArea(
            bottom: false,
            child: LayoutBuilder(builder: (context, c) {
              final wide = c.maxWidth >= 700;
              final side = wide ? ((c.maxWidth - 640) / 2).clamp(20.0, 400.0) : 0.0;
              return Column(
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(16 + side, 10, 16 + side, 6),
                    child: Row(
                      children: [
                        _GlassCircle(
                          key: const ValueKey('quotes-back-btn'),
                          icon: Icons.chevron_left_rounded,
                          tooltip: 'Back',
                          onTap: () => Navigator.of(context).maybePop(),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text('Quotes',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: _qSans(24, FontWeight.w400, italic: true, spacing: -0.3)),
                        ),
                        GestureDetector(
                          key: const ValueKey('quotes-saved-count'),
                          behavior: HitTestBehavior.opaque,
                          onTap: () => setState(() => _filter = 'Saved'),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(20),
                            child: BackdropFilter(
                              filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.bookmark_rounded, size: 15, color: _white),
                                    const SizedBox(width: 6),
                                    Text('${saved.length} saved',
                                        style: _qSans(12.5, FontWeight.w500)),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      padding: EdgeInsets.fromLTRB(side, 10, side, 32 + MediaQuery.paddingOf(context).bottom),
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: GestureDetector(
                            key: const ValueKey('quotes-featured'),
                            behavior: HitTestBehavior.opaque,
                            onTap: () => _openFocus(kNowssbQuotes, featured),
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(40),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.35),
                                    blurRadius: 30,
                                    offset: const Offset(0, 16),
                                  ),
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(40),
                                child: Stack(
                                  children: [
                                    const Positioned.fill(child: _SunsetArt()),
                                    Positioned.fill(
                                      child: IgnorePointer(
                                        child: DecoratedBox(
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(40),
                                            border: Border.all(color: Colors.white.withValues(alpha: 0.32)),
                                          ),
                                        ),
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.fromLTRB(24, 24, 20, 20),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  _featuredOffset == 0 ? "Today's Reflection" : 'Another Reflection',
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: _qSans(13.5, FontWeight.w400, color: _whiteSoft),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Text(featured.theme.label,
                                                  style: _qSans(12.5, FontWeight.w400, color: _whiteSoft)),
                                            ],
                                          ),
                                          const SizedBox(height: 14),
                                          AnimatedSwitcher(
                                            duration: const Duration(milliseconds: 260),
                                            child: Align(
                                              alignment: Alignment.centerLeft,
                                              child: Text(
                                                featured.text,
                                                key: ValueKey('featured-${featured.id}'),
                                                style: _qSans(32, FontWeight.w400,
                                                    italic: true, height: 1.14, spacing: -0.5),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 12),
                                          Text(_longDate(_now),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: _qSans(12.5, FontWeight.w400, color: _whiteSoft)),
                                          const SizedBox(height: 20),
                                          Center(child: _DotWave(width: 160, height: 22, seed: featured.id.length)),
                                          const SizedBox(height: 20),
                                          Row(
                                            children: [
                                              _GlassCircle(
                                                key: const ValueKey('quotes-featured-save'),
                                                icon: featuredSaved
                                                    ? Icons.bookmark_rounded
                                                    : Icons.bookmark_border_rounded,
                                                tooltip: featuredSaved ? 'Remove from saved' : 'Save quote',
                                                active: featuredSaved,
                                                size: 42,
                                                onTap: () => SavedQuotes.instance.toggle(featured.id),
                                              ),
                                              const SizedBox(width: 8),
                                              _GlassCircle(
                                                key: const ValueKey('quotes-featured-copy'),
                                                icon: Icons.content_copy_rounded,
                                                tooltip: 'Copy quote',
                                                size: 42,
                                                onTap: () => copyQuote(context, featured),
                                              ),
                                              const Spacer(),
                                              const SizedBox(width: 8),
                                              Flexible(
                                                child: FittedBox(
                                                  fit: BoxFit.scaleDown,
                                                  alignment: Alignment.centerRight,
                                                  child: _GlassPill(
                                                    key: const ValueKey('quotes-next-reflection'),
                                                    label: 'Next reflection',
                                                    trailing: Icons.arrow_forward_rounded,
                                                    onTap: () => setState(() => _featuredOffset++),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 22),
                        SizedBox(
                          height: 40,
                          child: ListView.separated(
                            key: const ValueKey('quotes-filter-row'),
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            itemCount: kQuoteFilters.length,
                            separatorBuilder: (_, __) => const SizedBox(width: 8),
                            itemBuilder: (_, i) {
                              final f = kQuoteFilters[i];
                              final on = f == _filter;
                              return GestureDetector(
                                key: ValueKey('quotes-filter-$f'),
                                behavior: HitTestBehavior.opaque,
                                onTap: () => setState(() => _filter = f),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(22),
                                  child: BackdropFilter(
                                    filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                                    child: AnimatedContainer(
                                      duration: const Duration(milliseconds: 180),
                                      alignment: Alignment.center,
                                      padding: const EdgeInsets.symmetric(horizontal: 18),
                                      decoration: BoxDecoration(
                                        color: on ? Colors.white.withValues(alpha: 0.92) : Colors.white.withValues(alpha: 0.10),
                                        borderRadius: BorderRadius.circular(22),
                                        border: Border.all(
                                            color: Colors.white.withValues(alpha: on ? 0.92 : 0.26)),
                                      ),
                                      child: Text(
                                        f,
                                        style: _qSans(13.5, FontWeight.w500,
                                            color: on ? const Color(0xFF2A2326) : _white),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(22, 20, 22, 12),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _filter == 'All'
                                      ? 'All reflections'
                                      : _filter == 'Saved'
                                          ? 'Saved reflections'
                                          : _filter,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: _qSans(19, FontWeight.w400, italic: true, spacing: -0.2),
                                ),
                              ),
                              Text('${list.length}', style: _qSans(14, FontWeight.w400, color: _whiteSoft)),
                            ],
                          ),
                        ),
                        if (list.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: _RoseGlass(
                              key: const ValueKey('quotes-saved-empty'),
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(22, 28, 22, 28),
                                child: Column(
                                  children: [
                                    _GlassCircle(
                                      icon: Icons.bookmark_border_rounded,
                                      tooltip: 'Saved quotes',
                                      onTap: () {},
                                      size: 48,
                                    ),
                                    const SizedBox(height: 12),
                                    Text('No saved quotes yet', style: _qSans(17, FontWeight.w400, italic: true)),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Tap the bookmark on any quote to keep it here.',
                                      textAlign: TextAlign.center,
                                      style: _qSans(13.5, FontWeight.w400, color: _whiteSoft, height: 1.35),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          )
                        else
                          for (final q in list)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                              child: _QuoteListCard(
                                quote: q,
                                saved: saved.contains(q.id),
                                onOpen: () => _openFocus(list, q),
                              ),
                            ),
                      ],
                    ),
                  ),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _RoseGlass extends StatelessWidget {
  const _RoseGlass({super.key, required this.child, this.radius = 32});
  final Widget child;
  final double radius;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  const Color(0xFF3B2724).withValues(alpha: 0.70),
                  const Color(0xFFA8756A).withValues(alpha: 0.66),
                  const Color(0xFFC79C92).withValues(alpha: 0.62),
                ],
              ),
              border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
            ),
            child: child,
          ),
        ),
      );
}

class _QuoteListCard extends StatelessWidget {
  const _QuoteListCard({required this.quote, required this.saved, required this.onOpen});
  final NowssbQuote quote;
  final bool saved;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => GestureDetector(
        key: ValueKey('quote-card-${quote.id}'),
        behavior: HitTestBehavior.opaque,
        onTap: onOpen,
        child: _RoseGlass(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 18, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(quote.theme.label, style: _qSans(13, FontWeight.w400, italic: true, color: _whiteSoft)),
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Text(quote.text,
                      style: _qSans(24, FontWeight.w400, italic: true, height: 1.18, spacing: -0.3)),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Spacer(),
                    _GlassCircle(
                      key: ValueKey('quote-copy-${quote.id}'),
                      icon: Icons.content_copy_rounded,
                      tooltip: 'Copy quote',
                      size: 34,
                      onTap: () => copyQuote(context, quote),
                    ),
                    const SizedBox(width: 8),
                    _GlassCircle(
                      key: ValueKey('quote-save-${quote.id}'),
                      icon: saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                      tooltip: saved ? 'Remove from saved' : 'Save quote',
                      active: saved,
                      size: 34,
                      onTap: () => SavedQuotes.instance.toggle(quote.id),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
}

class UltraQuoteFocusPage extends StatefulWidget {
  const UltraQuoteFocusPage({super.key, required this.quotes, this.initialIndex = 0});
  final List<NowssbQuote> quotes;
  final int initialIndex;

  @override
  State<UltraQuoteFocusPage> createState() => _UltraQuoteFocusPageState();
}

class _UltraQuoteFocusPageState extends State<UltraQuoteFocusPage> with _SavedListener {
  late final PageController _pc = PageController(initialPage: widget.initialIndex);
  late int _index = widget.initialIndex.clamp(0, widget.quotes.length - 1);

  @override
  void initState() {
    super.initState();
    initSaved();
  }

  @override
  void dispose() {
    disposeSaved();
    _pc.dispose();
    super.dispose();
  }

  void _go(int delta) {
    final next = (_index + delta).clamp(0, widget.quotes.length - 1);
    if (next == _index) return;
    _pc.animateToPage(next, duration: const Duration(milliseconds: 320), curve: Curves.easeOutCubic);
  }

  @override
  Widget build(BuildContext context) {
    final q = widget.quotes[_index];
    final saved = SavedQuotes.instance.isSaved(q.id);
    final n = widget.quotes.length;
    return Scaffold(
      key: const ValueKey('ultra-quote-focus'),
      backgroundColor: const Color(0xFF0B0D12),
      body: Stack(
        fit: StackFit.expand,
        children: [
          const _NightBackdrop(),
          SafeArea(
            child: LayoutBuilder(builder: (context, c) {
              final wide = c.maxWidth >= 700;
              final side = wide ? ((c.maxWidth - 640) / 2).clamp(16.0, 400.0) : 16.0;
              return Column(
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(side, 10, side, 0),
                    child: Row(
                      children: [
                        _GlassCircle(
                          key: const ValueKey('quote-focus-close'),
                          icon: Icons.close_rounded,
                          tooltip: 'Close',
                          onTap: () => Navigator.of(context).maybePop(),
                        ),
                        Expanded(
                          child: Center(
                            child: Text(
                              '${_index + 1} of $n',
                              key: const ValueKey('quote-focus-counter'),
                              style: _qSans(13, FontWeight.w500, color: _whiteSoft),
                            ),
                          ),
                        ),
                        const SizedBox(width: 40),
                      ],
                    ),
                  ),
                  Expanded(
                    child: PageView.builder(
                      key: const ValueKey('quote-focus-pager'),
                      controller: _pc,
                      itemCount: n,
                      onPageChanged: (i) => setState(() => _index = i),
                      itemBuilder: (_, i) {
                        final item = widget.quotes[i];
                        return Padding(
                          padding: EdgeInsets.symmetric(horizontal: side + 6, vertical: 18),
                          child: Center(
                            child: SingleChildScrollView(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(44),
                                child: Stack(
                                  children: [
                                    const Positioned.fill(child: _SunsetArt()),
                                    Positioned.fill(
                                      child: IgnorePointer(
                                        child: DecoratedBox(
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(44),
                                            border: Border.all(color: Colors.white.withValues(alpha: 0.32)),
                                          ),
                                        ),
                                      ),
                                    ),
                                    Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.fromLTRB(28, 30, 28, 28),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(item.theme.label,
                                              style: _qSans(14, FontWeight.w400, color: _whiteSoft)),
                                          const SizedBox(height: 18),
                                          Text(
                                            item.text,
                                            key: ValueKey('quote-focus-text-${item.id}'),
                                            style: _qSans(38, FontWeight.w400,
                                                italic: true, height: 1.14, spacing: -0.6),
                                          ),
                                          const SizedBox(height: 14),
                                          Text('NowssB reflection',
                                              style: _qSans(13, FontWeight.w400, color: _whiteSoft)),
                                          const SizedBox(height: 26),
                                          Center(child: _DotWave(width: 170, height: 24, seed: item.id.length)),
                                        ],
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
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(side, 0, side, 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _GlassCircle(
                          key: const ValueKey('quote-focus-prev'),
                          icon: Icons.chevron_left_rounded,
                          tooltip: 'Previous quote',
                          dim: _index == 0,
                          size: 46,
                          onTap: () => _go(-1),
                        ),
                        const SizedBox(width: 14),
                        _GlassCircle(
                          key: const ValueKey('quote-focus-copy'),
                          icon: Icons.content_copy_rounded,
                          tooltip: 'Copy quote',
                          size: 46,
                          onTap: () => copyQuote(context, q),
                        ),
                        const SizedBox(width: 14),
                        _GlassCircle(
                          key: const ValueKey('quote-focus-save'),
                          icon: saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                          tooltip: saved ? 'Remove from saved' : 'Save quote',
                          active: saved,
                          size: 46,
                          onTap: () => SavedQuotes.instance.toggle(q.id),
                        ),
                        const SizedBox(width: 14),
                        _GlassCircle(
                          key: const ValueKey('quote-focus-next'),
                          icon: Icons.chevron_right_rounded,
                          tooltip: 'Next quote',
                          dim: _index == n - 1,
                          size: 46,
                          onTap: () => _go(1),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text('Swipe to read the next one',
                        style: _qSans(12, FontWeight.w400, color: _whiteFaint)),
                  ),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }
}
