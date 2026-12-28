/// NowssB Earn setup — the payout country step (Ribon, Dec 28: "in the
/// set-up Page of NowssB earn i want exactly like this for the country
/// section page it's not only India it Global").
///
/// Styled like Instagram reel DXzxKD9qUVt:
///  * warm off-white paper with a fine dot grid;
///  * small monospace labels stacked on the left (PAYOUT / COUNTRY, the
///    chosen country's ISO code and dial code, NowssB / EARN);
///  * a vertical column of big rounded tiles down the middle — circles that
///    turn into rounded squircles as they reach the middle — each holding
///    the country's flag on a soft tinted disc, with the country name under;
///  * a black vertical pill on the right edge with the chosen flag in a
///    circle on top and a white round arrow button under it (continue);
///  * a white rounded bar at the bottom: menu lines, SEARCH, a slider that
///    follows the list, the position in %, and a small dotted grip.
///
/// Every ISO country is listed (worldwide, searchable), not only India.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../data/app_haptics.dart';
import 'countries.dart';

const _paper = Color(0xFFF1F0EE);
const _ink = Color(0xFF141414);
const _monoInk = Color(0xFF2A2A2A);
const _emojiFallback = ['Noto Color Emoji', 'Apple Color Emoji', 'Segoe UI Emoji'];

TextStyle _mono(double size, {Color color = _monoInk, FontWeight w = FontWeight.w400, double spacing = 0.2, double height = 1.25}) =>
    GoogleFonts.spaceMono(fontSize: size, color: color, fontWeight: w, letterSpacing: spacing, height: height);

/// Soft tile tints, cycled so neighbours never share one.
const _tints = <Color>[
  Color(0xFFE3E7EC),
  Color(0xFFECE4DA),
  Color(0xFFE1E8E1),
  Color(0xFFE9E2EA),
  Color(0xFFEDE8D8),
  Color(0xFFDFE6EA),
];

class EarnCountryStep extends StatefulWidget {
  const EarnCountryStep({
    super.key,
    required this.selected,
    required this.onContinue,
    required this.onSkip,
    this.onBack,
  });

  /// ISO code currently chosen.
  final String selected;
  final ValueChanged<String> onContinue;
  final VoidCallback onSkip;
  final VoidCallback? onBack;

  @override
  State<EarnCountryStep> createState() => _EarnCountryStepState();
}

class _EarnCountryStepState extends State<EarnCountryStep> {
  final _scroll = ScrollController();
  final _search = TextEditingController();
  final _searchFocus = FocusNode();
  List<NwsbCountry> _list = kNwsbCountries;
  late String _picked;
  int _center = 0;
  bool _searching = false;
  double _extent = 170;
  bool _placed = false;

  @override
  void initState() {
    super.initState();
    _picked = widget.selected.toUpperCase();
    _center = math.max(0, _list.indexWhere((c) => c.code == _picked));
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scroll.dispose();
    _search.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  void _jumpTo(int i) {
    if (!_scroll.hasClients) return;
    _scroll.jumpTo((i * _extent).clamp(0.0, _scroll.position.maxScrollExtent));
  }

  void _onScroll() {
    if (!_scroll.hasClients || _list.isEmpty) return;
    final c = (_scroll.offset / _extent).round().clamp(0, _list.length - 1);
    if (c != _center) {
      setState(() => _center = c);
    } else {
      setState(() {});
    }
  }

  void _filter(String q) {
    final t = q.trim().toLowerCase();
    final dial = t.startsWith('+') ? t : '+$t';
    setState(() {
      _list = kNwsbCountries
          .where((c) => t.isEmpty || c.name.toLowerCase().contains(t) || c.code.toLowerCase() == t || '+${c.dial}' == dial)
          .toList();
      _center = 0;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _toggleSearch() {
    AppHaptics.selection();
    setState(() => _searching = !_searching);
    if (_searching) {
      _searchFocus.requestFocus();
    } else {
      _search.clear();
      _filter('');
      _searchFocus.unfocus();
      final i = _list.indexWhere((c) => c.code == _picked);
      if (i >= 0) WidgetsBinding.instance.addPostFrameCallback((_) => _jumpTo(i));
    }
  }

  void _pick(int i) {
    if (i < 0 || i >= _list.length) return;
    AppHaptics.selection();
    setState(() => _picked = _list[i].code);
    if (_scroll.hasClients) {
      _scroll.animateTo((i * _extent).clamp(0.0, _scroll.position.maxScrollExtent),
          duration: const Duration(milliseconds: 320), curve: Curves.easeOutCubic);
    }
  }

  void _continue() {
    AppHaptics.selection();
    widget.onContinue(_picked);
  }

  NwsbCountry? get _pickedCountry => countryByCode(_picked);

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent, systemNavigationBarColor: _paper),
      child: Scaffold(
        key: const Key('earn-country-page'),
        backgroundColor: _paper,
        body: CustomPaint(
          painter: const _DotGrid(),
          child: SafeArea(
            child: LayoutBuilder(builder: (context, box) {
              final w = box.maxWidth;
              final h = box.maxHeight;
              final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
              final tile = math.min(w * 0.40, h * 0.19).clamp(96.0, 168.0).toDouble();
              _extent = tile + 34 * math.min(scale, 1.3) + 14;
              if (!_placed) {
                _placed = true;
                WidgetsBinding.instance.addPostFrameCallback((_) => _jumpTo(_center));
              }
              final railW = (w * 0.15).clamp(48.0, 62.0).toDouble();
              final progress = _list.length <= 1 ? 0.0 : (_center / (_list.length - 1)).clamp(0.0, 1.0).toDouble();
              final shown = _pickedCountry;
              return Stack(children: [
                Positioned.fill(
                  child: _list.isEmpty
                      ? Center(child: Text('NO COUNTRY FOUND', style: _mono(13)))
                      : ListView.builder(
                          key: const Key('earn-country-list'),
                          controller: _scroll,
                          padding: EdgeInsets.only(top: h * 0.17, bottom: h * 0.34),
                          itemExtent: _extent,
                          itemCount: _list.length,
                          itemBuilder: (context, i) => _tileAt(i, tile),
                        ),
                ),
                Positioned(
                  left: w * 0.06,
                  top: h * 0.06,
                  child: _LeftLabel(onBack: widget.onBack, onSkip: widget.onSkip),
                ),
                Positioned(
                  left: w * 0.06,
                  top: h * 0.46,
                  child: IgnorePointer(
                    child: Text('${shown?.code ?? '--'}\n+${shown?.dial ?? ''}',
                        key: const Key('earn-country-code'), style: _mono(w < 370 ? 19 : 22, spacing: 1.5, height: 1.2)),
                  ),
                ),
                Positioned(
                  left: w * 0.06,
                  top: h * 0.66,
                  child: IgnorePointer(
                    child: Text('NowssB\nEARN\n${kNwsbCountries.length} WORLDWIDE', style: _mono(10.5, spacing: 0.6)),
                  ),
                ),
                Positioned(
                  right: 0,
                  top: h * 0.035,
                  child: _RightRail(width: railW, country: shown, onContinue: _continue),
                ),
                Positioned(
                  left: w * 0.045,
                  right: w * 0.045,
                  bottom: 14,
                  child: _BottomBar(
                    searching: _searching,
                    controller: _search,
                    focus: _searchFocus,
                    onToggleSearch: _toggleSearch,
                    onChanged: _filter,
                    progress: progress,
                    onSlide: (v) {
                      if (!_scroll.hasClients) return;
                      _scroll.jumpTo(v * _scroll.position.maxScrollExtent);
                    },
                  ),
                ),
              ]);
            }),
          ),
        ),
      ),
    );
  }

  Widget _tileAt(int i, double tile) {
    final c = _list[i];
    return AnimatedBuilder(
      animation: _scroll,
      builder: (context, _) {
        final offset = _scroll.hasClients ? _scroll.offset : _center * _extent;
        final d = (i - offset / _extent).abs().clamp(0.0, 2.0);
        final t = (d / 1.6).clamp(0.0, 1.0); // 0 = middle (squircle), 1 = away (circle)
        final selected = c.code == _picked;
        final size = tile * (1 - 0.06 * t);
        final radius = size * (0.5 - 0.17 * (1 - t));
        return Center(
          child: Semantics(
            button: true,
            selected: selected,
            label: c.name,
            child: GestureDetector(
              key: Key('earn-country-${c.code}'),
              behavior: HitTestBehavior.opaque,
              onTap: () => _pick(i),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    color: _tints[i % _tints.length],
                    borderRadius: BorderRadius.circular(radius),
                    border: Border.all(color: selected ? _ink : Colors.white.withValues(alpha: 0.7), width: selected ? 3 : 1),
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black.withValues(alpha: selected ? 0.16 : 0.07),
                          blurRadius: selected ? 22 : 14,
                          offset: const Offset(0, 8)),
                    ],
                  ),
                  child: Stack(alignment: Alignment.center, children: [
                    Text(c.flag, style: TextStyle(fontSize: size * 0.46, fontFamilyFallback: _emojiFallback)),
                    if (selected)
                      Positioned(
                        right: size * 0.1,
                        bottom: size * 0.1,
                        child: Container(
                          width: 26,
                          height: 26,
                          decoration: const BoxDecoration(color: _ink, shape: BoxShape.circle),
                          child: const Icon(Icons.check_rounded, size: 17, color: Colors.white),
                        ),
                      ),
                  ]),
                ),
                const SizedBox(height: 6),
                SizedBox(
                  width: tile * 1.45,
                  child: Text(
                    c.name.toUpperCase(),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _mono(11, w: selected ? FontWeight.w700 : FontWeight.w400, spacing: 0.8),
                  ),
                ),
              ]),
            ),
          ),
        );
      },
    );
  }
}

class _LeftLabel extends StatelessWidget {
  const _LeftLabel({required this.onSkip, this.onBack});
  final VoidCallback onSkip;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('PAYOUT', style: _mono(11.5, w: FontWeight.w700, spacing: 0.8)),
      Text('COUNTRY', style: _mono(11.5, w: FontWeight.w700, spacing: 0.8)),
      const SizedBox(height: 12),
      GestureDetector(
        key: const Key('earn-register-skip'),
        behavior: HitTestBehavior.opaque,
        onTap: onSkip,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Text('× SKIP', style: _mono(11, spacing: 0.8)),
        ),
      ),
      if (onBack != null)
        GestureDetector(
          key: const ValueKey('earn-register-back'),
          behavior: HitTestBehavior.opaque,
          onTap: onBack,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Text('← BACK', style: _mono(11, spacing: 0.8)),
          ),
        ),
    ]);
  }
}

class _RightRail extends StatelessWidget {
  const _RightRail({required this.width, required this.country, required this.onContinue});
  final double width;
  final NwsbCountry? country;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final inner = width - 12;
    return Container(
      width: width,
      padding: const EdgeInsets.fromLTRB(6, 8, 6, 6),
      decoration: const BoxDecoration(
        color: Color(0xFF0B0B0B),
        borderRadius: BorderRadius.horizontal(left: Radius.circular(40)),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: inner,
          height: inner,
          alignment: Alignment.center,
          decoration: const BoxDecoration(color: Color(0xFF2B2F36), shape: BoxShape.circle),
          child: Text(country?.flag ?? '🌐', style: TextStyle(fontSize: inner * 0.5, fontFamilyFallback: _emojiFallback)),
        ),
        const SizedBox(height: 6),
        Text(country?.code ?? '--', style: _mono(9.5, color: Colors.white, spacing: 1)),
        const SizedBox(height: 8),
        Semantics(
          button: true,
          label: 'Continue with ${country?.name ?? 'this country'}',
          child: GestureDetector(
            key: const ValueKey('earn-register-next'),
            onTap: onContinue,
            child: Container(
              width: inner,
              height: inner,
              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
              child: Icon(Icons.arrow_forward_rounded, color: _ink, size: inner * 0.46),
            ),
          ),
        ),
      ]),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.searching,
    required this.controller,
    required this.focus,
    required this.onToggleSearch,
    required this.onChanged,
    required this.progress,
    required this.onSlide,
  });
  final bool searching;
  final TextEditingController controller;
  final FocusNode focus;
  final VoidCallback onToggleSearch;
  final ValueChanged<String> onChanged;
  final double progress;
  final ValueChanged<double> onSlide;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('earn-country-bar'),
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 18, offset: const Offset(0, 6))],
      ),
      child: Row(children: [
        GestureDetector(
          key: const Key('earn-country-search-toggle'),
          behavior: HitTestBehavior.opaque,
          onTap: onToggleSearch,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(children: [
              Icon(searching ? Icons.close_rounded : Icons.menu_rounded, size: 20, color: _ink),
              const SizedBox(width: 12),
              if (!searching) Text('SEARCH', style: _mono(11, spacing: 0.6)),
            ]),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: searching
              ? TextField(
                  key: const Key('earn-country-search'),
                  controller: controller,
                  focusNode: focus,
                  onChanged: onChanged,
                  cursorColor: _ink,
                  textInputAction: TextInputAction.search,
                  style: _mono(13),
                  decoration: InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                    hintText: 'Country',
                    hintStyle: _mono(12, color: const Color(0xFF9A9A9A)),
                  ),
                )
              : LayoutBuilder(builder: (context, b) {
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onHorizontalDragUpdate: (d) => onSlide((d.localPosition.dx / b.maxWidth).clamp(0.0, 1.0)),
                    onTapDown: (d) => onSlide((d.localPosition.dx / b.maxWidth).clamp(0.0, 1.0)),
                    child: SizedBox(height: 40, child: CustomPaint(painter: _SliderLine(progress))),
                  );
                }),
        ),
        const SizedBox(width: 12),
        Text('${(progress * 100).round()} %', style: _mono(10.5)),
        const SizedBox(width: 10),
        SizedBox(width: 8, height: 16, child: CustomPaint(painter: const _Grip())),
      ]),
    );
  }
}

class _SliderLine extends CustomPainter {
  const _SliderLine(this.progress);
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height / 2;
    final line = Paint()
      ..color = const Color(0xFF1A1A1A)
      ..strokeWidth = 1.4;
    canvas.drawLine(Offset(4, y), Offset(size.width - 4, y), line);
    final dot = Paint()..color = const Color(0xFF1A1A1A);
    canvas.drawCircle(Offset(4, y), 3, dot);
    canvas.drawCircle(Offset(size.width - 4, y), 3, dot);
    final x = 4 + (size.width - 8) * progress;
    canvas.drawRect(Rect.fromCenter(center: Offset(x, y), width: 4, height: 22), dot);
  }

  @override
  bool shouldRepaint(_SliderLine old) => old.progress != progress;
}

class _Grip extends CustomPainter {
  const _Grip();
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = const Color(0xFF1A1A1A);
    for (var r = 0; r < 3; r++) {
      for (var c = 0; c < 2; c++) {
        canvas.drawCircle(Offset(2.0 + c * 4, 2.0 + r * 6), 1.2, p);
      }
    }
  }

  @override
  bool shouldRepaint(_Grip old) => false;
}

class _DotGrid extends CustomPainter {
  const _DotGrid();
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = const Color(0xFFCFCDC9);
    const step = 15.0;
    for (var y = step / 2; y < size.height; y += step) {
      for (var x = step / 2; x < size.width; x += step) {
        canvas.drawCircle(Offset(x, y), 0.9, p);
      }
    }
  }

  @override
  bool shouldRepaint(_DotGrid old) => false;
}
