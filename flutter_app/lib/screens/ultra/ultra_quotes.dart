/// Ultra Simple — Quotes section card on home, the Quotes page and the
/// full-screen reading view.
///
/// Same language as the rest of Ultra Simple: near-white canvas, white
/// cards with a hairline border and 26 px corners, DM Sans labels and pill
/// filters, with the bundled Instrument Serif for the quote lines.
library;

import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/nowssb_quotes.dart';
import 'ultra_kit.dart';

const _serif = 'InstrumentSerif';

TextStyle _serifText(double size, {Color color = U.ink, double height = 1.18, FontStyle? style}) =>
    TextStyle(
      fontFamily: _serif,
      fontSize: size,
      color: color,
      height: height,
      fontStyle: style,
      letterSpacing: -0.2,
    );

String _longDate(DateTime d) {
  const months = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];
  const days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
  return '${days[d.weekday - 1]}, ${d.day} ${months[d.month - 1]}';
}

BoxDecoration _whiteCard({double radius = 26}) => BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: U.line),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.04),
          blurRadius: 18,
          offset: const Offset(0, 8),
        ),
      ],
    );

void _openQuotesPage(BuildContext context, {DateTime? now}) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => UltraQuotesPage(nowOverride: now)),
  );
}

// ─────────────────────────────────────────────────────────────────────────
// Shared small pieces
// ─────────────────────────────────────────────────────────────────────────

class _QuoteGlyph extends StatelessWidget {
  const _QuoteGlyph({this.size = 44, this.color});
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: size * 0.62,
        child: Text(
          '\u201C',
          style: TextStyle(
            fontFamily: _serif,
            fontSize: size * 1.5,
            height: 1.0,
            color: color ?? U.ink.withValues(alpha: 0.85),
          ),
        ),
      );
}

class _ThemePill extends StatelessWidget {
  const _ThemePill(this.label, {this.dark = false});
  final String label;
  final bool dark;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
        decoration: BoxDecoration(
          color: dark ? U.ink : U.chip,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: uText(11.5, FontWeight.w500, color: dark ? Colors.white : U.ink2),
        ),
      );
}

class _RoundAction extends StatelessWidget {
  const _RoundAction({
    super.key,
    required this.icon,
    required this.onTap,
    required this.tooltip,
    this.active = false,
    this.size = 38,
    this.filled = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String tooltip;
  final bool active;
  final double size;
  final bool filled;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: tooltip,
        child: Tooltip(
          message: tooltip,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: filled || active ? U.ink : U.field,
              ),
              child: Icon(
                icon,
                size: size * 0.48,
                color: filled || active ? Colors.white : U.ink,
              ),
            ),
          ),
        ),
      );
}

/// Copies [q] and shows a small confirmation pill above the bottom edge.
Future<void> copyQuote(BuildContext context, NowssbQuote q) async {
  await Clipboard.setData(ClipboardData(text: q.text));
  if (!context.mounted) return;
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => const _CopiedPill(),
  );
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
              child: Container(
                key: const ValueKey('quotes-copied-pill'),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: U.ink,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.18),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.check_rounded, size: 16, color: Colors.white),
                    const SizedBox(width: 7),
                    Text('Copied', style: uText(13, FontWeight.w500, color: Colors.white)),
                  ],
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

// ─────────────────────────────────────────────────────────────────────────
// Home section card
// ─────────────────────────────────────────────────────────────────────────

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
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: Stack(
              children: [
                // Soft monochrome wash behind the frosted glass.
                const Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFFF4F3F6), Color(0xFFE7E6EC), Color(0xFFF6F5F8)],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: -40,
                  top: -50,
                  width: 190,
                  height: 190,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(colors: [
                        Colors.white.withValues(alpha: 0.95),
                        Colors.white.withValues(alpha: 0.0),
                      ]),
                    ),
                  ),
                ),
                Positioned(
                  left: -50,
                  bottom: -60,
                  width: 200,
                  height: 200,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(colors: [
                        const Color(0xFFD9D8E2).withValues(alpha: 0.7),
                        const Color(0xFFD9D8E2).withValues(alpha: 0.0),
                      ]),
                    ),
                  ),
                ),
                BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(20, 18, 18, 16),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.52),
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.9)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                                decoration: BoxDecoration(
                                  color: U.ink,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text('Quote of the day',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: uText(11.5, FontWeight.w500, color: Colors.white)),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            _RoundAction(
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
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const _QuoteGlyph(size: 40),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                q.text,
                                key: const ValueKey('ultra-quotes-card-text'),
                                style: _serifText(25, height: 1.16),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Flexible(child: _ThemePill(q.theme.label)),
                            const Spacer(),
                            Text('Read all', style: uText(13.5, FontWeight.w500, color: U.ink2)),
                            const SizedBox(width: 8),
                            Container(
                              width: 34,
                              height: 34,
                              decoration: const BoxDecoration(color: U.ink, shape: BoxShape.circle),
                              child: const Icon(Icons.chevron_right_rounded, color: Colors.white, size: 19),
                            ),
                          ],
                        ),
                      ],
                    ),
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

// ─────────────────────────────────────────────────────────────────────────
// Quotes page
// ─────────────────────────────────────────────────────────────────────────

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
      backgroundColor: U.bg,
      body: SafeArea(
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
                    URoundIcon(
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
                          style: uText(22, FontWeight.w700, spacing: -0.3)),
                    ),
                    GestureDetector(
                      key: const ValueKey('quotes-saved-count'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => setState(() => _filter = 'Saved'),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: U.chip,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.bookmark_rounded, size: 15, color: U.ink),
                            const SizedBox(width: 6),
                            Text('${saved.length} saved',
                                style: uText(12.5, FontWeight.w500, color: U.ink2)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(side, 8, side, 32 + MediaQuery.paddingOf(context).bottom),
                  children: [
                    // Featured — Today's reflection
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: GestureDetector(
                        key: const ValueKey('quotes-featured'),
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _openFocus(kNowssbQuotes, featured),
                        child: Container(
                          decoration: _whiteCard(radius: 28),
                          padding: const EdgeInsets.fromLTRB(22, 20, 18, 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(_featuredOffset == 0 ? "TODAY'S REFLECTION" : 'ANOTHER REFLECTION',
                                            style: uText(11, FontWeight.w600, color: U.muted, spacing: 1.4)),
                                        const SizedBox(height: 3),
                                        Text(_longDate(_now),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: uText(13, FontWeight.w400, color: U.ink2)),
                                      ],
                                    ),
                                  ),
                                  _ThemePill(featured.theme.label, dark: true),
                                ],
                              ),
                              const SizedBox(height: 18),
                              const _QuoteGlyph(size: 46),
                              const SizedBox(height: 4),
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 260),
                                child: Text(
                                  featured.text,
                                  key: ValueKey('featured-${featured.id}'),
                                  style: _serifText(30, height: 1.14),
                                ),
                              ),
                              const SizedBox(height: 20),
                              Container(height: 1, color: U.line),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  _RoundAction(
                                    key: const ValueKey('quotes-featured-save'),
                                    icon: featuredSaved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                                    tooltip: featuredSaved ? 'Remove from saved' : 'Save quote',
                                    active: featuredSaved,
                                    onTap: () => SavedQuotes.instance.toggle(featured.id),
                                  ),
                                  const SizedBox(width: 8),
                                  _RoundAction(
                                    key: const ValueKey('quotes-featured-copy'),
                                    icon: Icons.content_copy_rounded,
                                    tooltip: 'Copy quote',
                                    onTap: () => copyQuote(context, featured),
                                  ),
                                  const Spacer(),
                                  GestureDetector(
                                      key: const ValueKey('quotes-next-reflection'),
                                      behavior: HitTestBehavior.opaque,
                                      onTap: () => setState(() => _featuredOffset++),
                                      child: Container(
                                        padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
                                        decoration: BoxDecoration(
                                          color: U.ink,
                                          borderRadius: BorderRadius.circular(24),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text('Next reflection',
                                                maxLines: 1,
                                                style: uText(13, FontWeight.w500, color: Colors.white)),
                                            const SizedBox(width: 6),
                                            const Icon(Icons.arrow_forward_rounded, size: 16, color: Colors.white),
                                          ],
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
                          return KeyedSubtree(
                            key: ValueKey('quotes-filter-$f'),
                            child: UChip(
                              label: f,
                              selected: f == _filter,
                              onTap: () => setState(() => _filter = f),
                            ),
                          );
                        },
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              _filter == 'All' ? 'All reflections' : _filter == 'Saved' ? 'Saved reflections' : _filter,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: uText(18, FontWeight.w700, spacing: -0.2),
                            ),
                          ),
                          Text('${list.length}', style: uText(14, FontWeight.w500, color: U.muted)),
                        ],
                      ),
                    ),
                    if (list.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Container(
                          key: const ValueKey('quotes-saved-empty'),
                          padding: const EdgeInsets.fromLTRB(22, 28, 22, 28),
                          decoration: _whiteCard(),
                          child: Column(
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: const BoxDecoration(color: U.field, shape: BoxShape.circle),
                                child: const Icon(Icons.bookmark_border_rounded, color: U.ink, size: 22),
                              ),
                              const SizedBox(height: 12),
                              Text('No saved quotes yet', style: uText(16, FontWeight.w600)),
                              const SizedBox(height: 4),
                              Text(
                                'Tap the bookmark on any quote to keep it here.',
                                textAlign: TextAlign.center,
                                style: uText(13.5, FontWeight.w400, color: U.muted, height: 1.35),
                              ),
                            ],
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
    );
  }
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
        child: Container(
          decoration: _whiteCard(radius: 24),
          padding: const EdgeInsets.fromLTRB(18, 16, 14, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: _QuoteGlyph(size: 30),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(quote.text, style: _serifText(22, height: 1.2)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Flexible(child: _ThemePill(quote.theme.label)),
                  const Spacer(),
                  _RoundAction(
                    key: ValueKey('quote-copy-${quote.id}'),
                    icon: Icons.content_copy_rounded,
                    tooltip: 'Copy quote',
                    size: 34,
                    onTap: () => copyQuote(context, quote),
                  ),
                  const SizedBox(width: 8),
                  _RoundAction(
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
      );
}

// ─────────────────────────────────────────────────────────────────────────
// Full-screen reading view
// ─────────────────────────────────────────────────────────────────────────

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
      backgroundColor: const Color(0xFF141417),
      body: SafeArea(
        child: LayoutBuilder(builder: (context, c) {
          final wide = c.maxWidth >= 700;
          final side = wide ? ((c.maxWidth - 640) / 2).clamp(16.0, 400.0) : 16.0;
          return Column(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(side, 10, side, 0),
                child: Row(
                  children: [
                    _GlassRound(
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
                          style: uText(13, FontWeight.w500, color: Colors.white.withValues(alpha: 0.7)),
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
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.fromLTRB(26, 30, 26, 28),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(32),
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [Color(0xFF232328), Color(0xFF1A1A1E)],
                              ),
                              border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _QuoteGlyph(size: 60, color: Colors.white.withValues(alpha: 0.55)),
                                const SizedBox(height: 14),
                                Text(
                                  item.text,
                                  key: ValueKey('quote-focus-text-${item.id}'),
                                  style: _serifText(36, color: Colors.white, height: 1.16),
                                ),
                                const SizedBox(height: 26),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.08),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                                  ),
                                  child: Text(item.theme.label,
                                      style: uText(12, FontWeight.w500, color: Colors.white.withValues(alpha: 0.85))),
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
                padding: EdgeInsets.fromLTRB(side, 0, side, 18),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _GlassRound(
                      key: const ValueKey('quote-focus-prev'),
                      icon: Icons.chevron_left_rounded,
                      tooltip: 'Previous quote',
                      dim: _index == 0,
                      onTap: () => _go(-1),
                    ),
                    const SizedBox(width: 14),
                    _GlassRound(
                      key: const ValueKey('quote-focus-copy'),
                      icon: Icons.content_copy_rounded,
                      tooltip: 'Copy quote',
                      onTap: () => copyQuote(context, q),
                    ),
                    const SizedBox(width: 14),
                    _GlassRound(
                      key: const ValueKey('quote-focus-save'),
                      icon: saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                      tooltip: saved ? 'Remove from saved' : 'Save quote',
                      active: saved,
                      onTap: () => SavedQuotes.instance.toggle(q.id),
                    ),
                    const SizedBox(width: 14),
                    _GlassRound(
                      key: const ValueKey('quote-focus-next'),
                      icon: Icons.chevron_right_rounded,
                      tooltip: 'Next quote',
                      dim: _index == n - 1,
                      onTap: () => _go(1),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text('Swipe to read the next one',
                    style: uText(12, FontWeight.w400, color: Colors.white.withValues(alpha: 0.4))),
              ),
            ],
          );
        }),
      ),
    );
  }
}

class _GlassRound extends StatelessWidget {
  const _GlassRound({
    super.key,
    required this.icon,
    required this.onTap,
    required this.tooltip,
    this.active = false,
    this.dim = false,
  });
  final IconData icon;
  final VoidCallback onTap;
  final String tooltip;
  final bool active;
  final bool dim;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: tooltip,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: ClipOval(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: active ? Colors.white : Colors.white.withValues(alpha: 0.10),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
                ),
                child: Icon(
                  icon,
                  size: 21,
                  color: active
                      ? U.ink
                      : Colors.white.withValues(alpha: dim ? 0.3 : 0.92),
                ),
              ),
            ),
          ),
        ),
      );
}
