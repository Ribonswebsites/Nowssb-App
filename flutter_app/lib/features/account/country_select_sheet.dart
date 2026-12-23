// Select country (Ribon, Dec 23 2026 — Instagram DhIx9P6FAUU "Simply
// sliders", slide 1): a light frosted sheet with a round back button, the
// centred "Select country" title and a round ••• button; the countries sit
// on a vertical slider, round flag + big bold name. The middle row is sharp
// and black with an arrow and a soft band behind it; rows above and below
// fade and blur away. A floating pill under the slider shows the middle
// country's currency (flag, name, "Currency · BRL", symbol). ••• opens the
// search; tapping a row or the black bar picks it.
import 'package:nowssb/widgets/nowssb_icon.dart';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'countries.dart';
import 'country_currency.dart';

const _ink = Color(0xFF0E0E12);
const _grey = Color(0xFF9C9CA3);
const _muted = Color(0xFF8A8A92);
const _btn = Color(0xFFEFEFF2);

/// Emoji flag fonts: the system one on phones, Noto Color Emoji in tests.
const _emojiFallback = ['Noto Color Emoji', 'Apple Color Emoji', 'Segoe UI Emoji'];

class CountrySelectSheet extends StatefulWidget {
  const CountrySelectSheet({super.key, this.selected, this.flags = true});
  final String? selected;

  /// false: the calling-code list (the circle shows +code, the pill the code).
  final bool flags;

  @override
  State<CountrySelectSheet> createState() => _CountrySelectSheetState();
}

class _CountrySelectSheetState extends State<CountrySelectSheet> {
  static const _extent = 62.0;
  final _search = TextEditingController();
  final _searchFocus = FocusNode();
  late FixedExtentScrollController _wheel;
  List<NwsbCountry> _list = kNwsbCountries;
  int _center = 0;
  bool _searching = false;
  bool _picking = false;

  @override
  void initState() {
    super.initState();
    _center = _indexOf(widget.selected, _list);
    _wheel = FixedExtentScrollController(initialItem: _center);
    _search.addListener(_filter);
  }

  int _indexOf(String? code, List<NwsbCountry> list) {
    final i = list.indexWhere((c) => c.code == code);
    if (i >= 0) return i;
    // No pick yet: start on the phone's own region when it is in the list.
    final region = WidgetsBinding.instance.platformDispatcher.locale.countryCode;
    final r = list.indexWhere((c) => c.code == region);
    return r >= 0 ? r : 0;
  }

  void _filter() {
    final q = _search.text.trim().toLowerCase();
    final list = kNwsbCountries
        .where((c) => q.isEmpty || c.name.toLowerCase().contains(q) || c.code.toLowerCase() == q || '+${c.dial}'.startsWith(q.startsWith('+') ? q : '+$q'))
        .toList();
    final keep = _list.isEmpty || _center >= _list.length ? widget.selected : _list[_center].code;
    final old = _wheel;
    setState(() {
      _list = list;
      _center = list.isEmpty ? 0 : (q.isEmpty ? _indexOf(keep, list) : 0);
      _wheel = FixedExtentScrollController(initialItem: _center);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
  }

  @override
  void dispose() {
    _search.dispose();
    _searchFocus.dispose();
    _wheel.dispose();
    super.dispose();
  }

  void _toggleSearch() {
    HapticFeedback.selectionClick();
    setState(() => _searching = !_searching);
    if (_searching) {
      _searchFocus.requestFocus();
    } else {
      _search.clear();
      _searchFocus.unfocus();
    }
  }

  Future<void> _pick(int i) async {
    if (_picking || i < 0 || i >= _list.length) return;
    _picking = true;
    HapticFeedback.selectionClick();
    final c = _list[i];
    if (i != _center && _wheel.hasClients) {
      await _wheel.animateToItem(i, duration: const Duration(milliseconds: 240), curve: Curves.easeOutCubic);
    }
    if (mounted) Navigator.pop(context, c);
  }

  @override
  Widget build(BuildContext context) {
    final current = _list.isEmpty ? null : _list[_center.clamp(0, _list.length - 1)];
    return ClipRRect(
      key: const Key('country-sheet'),
      borderRadius: BorderRadius.circular(32),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFCFAFAFB),
            borderRadius: BorderRadius.circular(32),
            border: Border.all(color: const Color(0xCCFFFFFF)),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const SizedBox(height: 10),
            Center(child: Container(width: 38, height: 4, decoration: BoxDecoration(color: const Color(0x1F000000), borderRadius: BorderRadius.circular(2)))),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
              child: Row(children: [
                _RoundButton(key: const Key('country-back'), icon: Icons.arrow_back_ios_new_rounded, size: 15, onTap: () => Navigator.maybePop(context)),
                Expanded(
                  child: Text(widget.flags ? 'Select country' : 'Select country code',
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: _ink, fontSize: 17, fontWeight: FontWeight.w700, letterSpacing: -0.2)),
                ),
                _RoundButton(
                    key: const Key('country-search-toggle'),
                    icon: _searching ? Icons.close_rounded : Icons.more_horiz_rounded,
                    size: 20,
                    onTap: _toggleSearch),
              ]),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              child: _searching ? Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 0), child: _searchField()) : const SizedBox(width: double.infinity),
            ),
            Expanded(
              child: _list.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Text('No country called "${_search.text.trim()}".',
                            textAlign: TextAlign.center, style: const TextStyle(color: _muted, fontSize: 14, fontWeight: FontWeight.w500)),
                      ),
                    )
                  : _slider(),
            ),
            if (current != null) ...[
              Center(child: _CurrencyPill(country: current, flags: widget.flags)),
              const SizedBox(height: 14),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: _DoneBar(label: current.name.length > 16 ? (widget.flags ? 'Select country' : 'Select code') : 'Select ${current.name}', onTap: () => _pick(_center)),
              ),
            ],
            SizedBox(height: 16 + MediaQuery.paddingOf(context).bottom * 0),
          ]),
        ),
      ),
    );
  }

  Widget _searchField() {
    return KeyedSubtree(
      key: const Key('country-search'),
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0x14000000)),
          boxShadow: const [BoxShadow(color: Color(0x0F000000), blurRadius: 14, offset: Offset(0, 4))],
        ),
        child: Row(children: [
          const IconlyIcon(Icons.search_rounded, size: 20, color: _muted),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _search,
              focusNode: _searchFocus,
              cursorColor: _ink,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _searchFocus.unfocus(),
              style: const TextStyle(color: _ink, fontSize: 15, fontWeight: FontWeight.w600),
              decoration: const InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: 'Search country or +code',
                hintStyle: TextStyle(color: _grey, fontSize: 15, fontWeight: FontWeight.w500),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _slider() {
    return LayoutBuilder(builder: (context, box) {
      return Stack(children: [
        // The soft band behind the middle row.
        Positioned(
          left: 10,
          right: 10,
          top: (box.maxHeight - _extent) / 2,
          height: _extent,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: const LinearGradient(colors: [Color(0x00000000), Color(0x09000000), Color(0x09000000), Color(0x00000000)], stops: [0, 0.2, 0.8, 1]),
              ),
            ),
          ),
        ),
        // The arrow at the middle row.
        Positioned(
          left: 22,
          top: (box.maxHeight - 26) / 2,
          child: const IgnorePointer(child: IconlyIcon(Icons.arrow_forward_rounded, key: Key('country-arrow'), size: 26, color: _ink)),
        ),
        ShaderMask(
          shaderCallback: (r) => const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x00FFFFFF), Color(0xFFFFFFFF), Color(0xFFFFFFFF), Color(0x00FFFFFF)],
            stops: [0, 0.22, 0.78, 1],
          ).createShader(r),
          blendMode: BlendMode.dstIn,
          child: ListWheelScrollView.useDelegate(
            key: const Key('country-wheel'),
            controller: _wheel,
            itemExtent: _extent,
            diameterRatio: 3.2,
            perspective: 0.0015,
            squeeze: 1.0,
            physics: const FixedExtentScrollPhysics(),
            onSelectedItemChanged: (i) => setState(() => _center = i),
            childDelegate: ListWheelChildBuilderDelegate(
              childCount: _list.length,
              builder: (context, i) => _row(i),
            ),
          ),
        ),
      ]);
    });
  }

  Widget _row(int i) {
    final c = _list[i];
    return AnimatedBuilder(
      key: Key('country-${c.code}'),
      animation: _wheel,
      builder: (context, _) {
        final pos = _wheel.hasClients && _wheel.position.hasContentDimensions ? _wheel.offset / _extent : _center.toDouble();
        final d = (i - pos).abs();
        final t = d.clamp(0.0, 1.0);
        final size = ui.lerpDouble(32, 27, t)!;
        final color = Color.lerp(_ink, _grey, t)!;
        final opacity = (1.0 - t * 0.35 - (d - 1).clamp(0.0, 3.0) * 0.2).clamp(0.1, 1.0);
        final sigma = (d * 1.1 - 0.1).clamp(0.0, 3.6);
        // Long names (Bosnia and Herzegovina, the Congos…) step down to a
        // smaller face on up to two lines instead of shrinking to nothing.
        final long = c.name.length > 13;
        final huge = c.name.length > 24;
        final fs = huge ? size * 0.5 : (long ? size * 0.66 : size);
        Widget row = Padding(
          padding: const EdgeInsets.only(left: 62, right: 18),
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.15,
            child: Row(children: [
              _FlagDot(country: c, flags: widget.flags, size: 36 - t * 4, faded: t),
              const SizedBox(width: 12),
              Flexible(
                child: Text(c.name,
                    maxLines: huge ? 3 : (long ? 2 : 1),
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: color, fontSize: fs, fontWeight: FontWeight.w800, letterSpacing: long ? -0.3 : -0.8, height: long ? 1.04 : 1.1)),
              ),
            ]),
          ),
        );
        if (sigma > 0.05) row = ImageFiltered(imageFilter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma), child: row);
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _pick(i),
          child: Opacity(opacity: opacity, child: row),
        );
      },
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({super.key, required this.icon, required this.onTap, this.size = 18});
  final IconData icon;
  final VoidCallback onTap;
  final double size;
  @override
  Widget build(BuildContext context) {
    return Material(
      color: _btn,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(width: 44, height: 44, child: IconlyIcon(icon, size: size, color: _ink)),
      ),
    );
  }
}

/// A round flag (the emoji clipped to a circle) or, for calling codes, the
/// +code in a soft circle.
class _FlagDot extends StatelessWidget {
  const _FlagDot({required this.country, required this.flags, required this.size, this.faded = 0});
  final NwsbCountry country;
  final bool flags;
  final double size;
  final double faded;
  @override
  Widget build(BuildContext context) {
    if (!flags) {
      return Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: Color.lerp(_ink, const Color(0xFFDADAE0), faded), shape: BoxShape.circle),
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: FittedBox(
            child: Text('+${country.dial}', style: TextStyle(color: Color.lerp(Colors.white, _ink, faded), fontWeight: FontWeight.w800, fontSize: 14)),
          ),
        ),
      );
    }
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFFE9E9EE)),
      child: ClipOval(
        child: OverflowBox(
          maxWidth: size * 2,
          maxHeight: size * 2,
          child: Text(country.flag,
              textScaler: TextScaler.noScaling,
              style: TextStyle(fontSize: size * 1.25, height: 1, fontFamilyFallback: _emojiFallback)),
        ),
      ),
    );
  }
}

class _CurrencyPill extends StatelessWidget {
  const _CurrencyPill({required this.country, required this.flags});
  final NwsbCountry country;
  final bool flags;
  @override
  Widget build(BuildContext context) {
    final cur = currencyOfCountryCode(country.code);
    final title = flags ? (cur?.name ?? country.name) : country.name;
    final sub = flags ? 'Currency · ${cur?.code ?? country.code}' : 'Calling code';
    final trail = flags ? (cur?.symbol ?? '') : '+${country.dial}';
    return Container(
      key: const Key('country-currency-pill'),
      constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width - 72),
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: const Color(0x0F000000)),
        boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 22, offset: Offset(0, 8))],
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        _FlagDot(country: country, flags: flags, size: 38),
        const SizedBox(width: 10),
        Flexible(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: _ink, fontSize: 15, fontWeight: FontWeight.w700, height: 1.2)),
            const SizedBox(height: 2),
            Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: _muted, fontSize: 12, fontWeight: FontWeight.w500, height: 1.2)),
          ]),
        ),
        if (trail.isNotEmpty) ...[
          Container(width: 1, height: 28, margin: const EdgeInsets.symmetric(horizontal: 12), color: const Color(0x1A000000)),
          Text(trail, maxLines: 1, style: const TextStyle(color: _ink, fontSize: 16, fontWeight: FontWeight.w800)),
        ],
      ]),
    );
  }
}

class _DoneBar extends StatelessWidget {
  const _DoneBar({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return Material(
      key: const Key('country-done'),
      color: _ink,
      borderRadius: BorderRadius.circular(28),
      child: InkWell(
        borderRadius: BorderRadius.circular(28),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 54),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          child: Text(label,
              maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
        ),
      ),
    );
  }
}
